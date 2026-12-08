#!/usr/bin/env bash
# copr-fetch-verified.sh — fetch a COPR artifact so that the bytes on disk are
# provably the published bytes.
#
# Why this exists
# ---------------
# The Copr download edge (download.copr.fedorainfracloud.org) has been observed
# in a degraded state since the 2026-12 Pulp migration.  Three distinct failure
# modes were measured on 2026-12-07 against axogm/musa-mtt-s30 and
# axogm/musa-fedora:
#
#   1. HTTP 500 on the artifact GET (intermittent, per URL, seconds to minutes
#      apart).  The same URL returned 500 five times in a row and then 200.
#   2. HTTP 200 but the body transfer *stalls*: the connection delivers a few
#      hundred KiB and then stops until the client gives up.  A client with a
#      900 s budget received 6,858,184 of 173,126,008 bytes.
#   3. HTTP 200 and a *complete* transfer, but occasionally with bytes that
#      match neither the RPM header digest nor the published checksum.
#
# Consequence: a plain HTTP status check is not evidence that a downloaded
# artifact is usable, and a from-scratch re-download (what dnf5 does) restarts
# hundreds of megabytes against an edge that stalls at single-digit kB/s.
#
# What this does
# --------------
#   * resolves the expected sha256 from the project's own published repodata
#     (primary.xml), so the verification key is the publisher's, not ours;
#   * downloads with HTTP Range resume (curl -C -), so a stalled or aborted
#     transfer continues where it stopped instead of restarting;
#   * verifies sha256 after every round and only reports success on a match;
#   * treats HTTP 500, a stalled body, and a short body as retryable, and
#     never leaves an unverified file in place of a good one.
#
# Usage
#   copr-fetch-verified.sh --project P --chroot C --name NEVRA --dest FILE
#   copr-fetch-verified.sh --url URL --sha256 HEX --dest FILE
#
# Options
#   --max-rounds N   maximum transfer rounds (default 40)
#   --round-time S   seconds per transfer round before resuming (default 45)
#   --quiet          only print the final verdict
#
# Exit status: 0 = verified intact copy on disk, 1 = no intact copy obtained.
#
# SPDX-License-Identifier: MIT
set -uo pipefail

DL_BASE="${COPR_DL_BASE:-https://download.copr.fedorainfracloud.org/results}"
OWNER="${COPR_OWNER:-axogm}"
PROJECT=""; CHROOT=""; NAME=""; URL=""; SHA=""
DEST=""; MAX_ROUNDS=120; ROUND_TIME=45; QUIET=0

while (($#)); do
    case "$1" in
        --project)   PROJECT="$2"; shift 2 ;;
        --chroot)    CHROOT="$2"; shift 2 ;;
        --name)      NAME="$2"; shift 2 ;;
        --url)       URL="$2"; shift 2 ;;
        --sha256)    SHA="$2"; shift 2 ;;
        --dest)      DEST="$2"; shift 2 ;;
        --max-rounds) MAX_ROUNDS="$2"; shift 2 ;;
        --round-time) ROUND_TIME="$2"; shift 2 ;;
        --quiet)     QUIET=1; shift ;;
        -h|--help)   sed -n '2,45p' "${BASH_SOURCE[0]}"; exit 0 ;;
        *) echo "unknown option: $1" >&2; exit 2 ;;
    esac
done

[[ -n "$DEST" ]] || { echo "ERROR: --dest is required" >&2; exit 2; }
[[ -n "$URL" || -n "$PROJECT" ]] || { echo "ERROR: --url or --project/--chroot/--name required" >&2; exit 2; }

say() { ((QUIET)) || echo "$*"; }

# ------------------------------------------------------------- resolve target --
# Look the artifact up in the project's published repodata to obtain both the
# download location and the sha256 the publisher advertises for it.
resolve_from_repodata() {
    local base="$DL_BASE/$OWNER/$PROJECT/$CHROOT"
    local tmp href
    tmp="$(mktemp)" || return 1
    if ! curl -fsSL --max-time 120 "$base/repodata/repomd.xml" -o "$tmp"; then
        rm -f "$tmp"; return 1
    fi
    href=$(grep -oE 'repodata/[a-f0-9]+-primary\.xml\.gz' "$tmp" | head -1)
    rm -f "$tmp"
    [[ -n "$href" ]] || return 1
    local prim; prim="$(mktemp)"
    if ! curl -fsSL --max-time 300 "$base/$href" | gzip -d > "$prim" 2>/dev/null; then
        rm -f "$prim"; return 1
    fi
    local out
    out=$(python3 - "$prim" "$NAME" <<'PYEOF'
import sys, xml.etree.ElementTree as ET
from pathlib import Path
ns = {'r': 'http://linux.duke.edu/metadata/common'}
want = sys.argv[2]
hits = []
for pkg in ET.parse(sys.argv[1]).getroot().findall('r:package', ns):
    loc = pkg.find('r:location', ns)
    if loc is None:
        continue
    name = Path(loc.get('href')).name
    if name != want:
        continue
    for c in pkg.findall('r:checksum', ns):
        if c.get('type') == 'sha256':
            hits.append((loc.get('href'), c.text))
if not hits:
    sys.exit(1)
href, sha = hits[-1]
print(f"{href}\t{sha}")
PYEOF
)
    rm -f "$prim"
    [[ -n "$out" ]] || return 1
    URL="$base/$(printf '%s' "$out" | cut -f1)"
    SHA="$(printf '%s' "$out" | cut -f2)"
    return 0
}

if [[ -z "$URL" || -z "$SHA" ]]; then
    if ! resolve_from_repodata; then
        echo "ERROR: could not resolve $NAME in $OWNER/$PROJECT/$CHROOT repodata" >&2
        exit 1
    fi
fi

say "target    : $(basename "$DEST")"
say "url       : $URL"
say "expected  : sha256 ${SHA:0:16}…"

# Fast path: a file that is already on disk and already matches the published
# checksum needs no transfer.  This makes the tool idempotent, so a staging
# step can call it for every artifact on every run without re-downloading
# hundreds of megabytes against a degraded edge.
if [[ -f "$DEST" ]]; then
    have=$(sha256sum "$DEST" | cut -d' ' -f1)
    if [[ "$have" == "$SHA" ]]; then
        say "already present and matching the published checksum"
        echo "COPR_FETCH_STATUS: VERIFIED"
        exit 0
    fi
    say "present but does not match the published checksum — refetching"
    rm -f "$DEST"
fi

# -------------------------------------------------------------- resumable fetch --
# curl -C - asks the server to continue from the current file size.  The edge
# answers 206 for that; a server that ignores Range answers 200 and curl exits
# 33 ("server does not support byte ranges"), in which case the partial file is
# discarded and the round starts over.  416 means the file is already complete.
mkdir -p "$(dirname "$DEST")"
# The partial transfer is keyed by the expected checksum: the two Copr
# projects publish the same package names with different bytes, so a partial
# file that belongs to a different artifact must never be resumed into this
# one (the digest would then never match, and every round would be wasted).
part="${DEST}.${SHA:0:16}.part"

round=0
while ((round < MAX_ROUNDS)); do
    round=$((round + 1))
    have=$(stat -c%s "$part" 2>/dev/null || echo 0)
    code=$(curl -s --max-time "$ROUND_TIME" -C - -L -o "$part" -w '%{http_code}' "$URL" 2>/dev/null)
    rc=$?
    now=$(stat -c%s "$part" 2>/dev/null || echo 0)

    case "$code" in
        500|502|503|504)
            say "round $round: HTTP $code (edge error) — retrying"
            sleep 3; continue ;;
        416)
            : ;;   # already complete
        200|206) : ;;
        000)
            say "round $round: no response (rc=$rc) — retrying"
            sleep 3; continue ;;
        *)
            say "round $round: unexpected HTTP $code — retrying"
            sleep 3; continue ;;
    esac

    if ((rc == 33)); then
        # Range not supported on this response: restart the file from scratch.
        say "round $round: server ignored Range — restarting from 0"
        rm -f "$part"; continue
    fi

    if [[ -f "$part" ]]; then
        got=$(sha256sum "$part" | cut -d' ' -f1)
        if [[ "$got" == "$SHA" ]]; then
            mv -f "$part" "$DEST"
            say "round $round: verified intact (${now} bytes, sha256 match) after $round round(s)"
            echo "COPR_FETCH_STATUS: VERIFIED"
            exit 0
        fi
        say "round $round: HTTP $code, $have -> $now bytes, digest not yet matching"
        sleep 2
        continue
    fi
    say "round $round: HTTP $code, no payload"
    sleep 3
done

# Keep the partial transfer: the next invocation resumes it from the current
# offset instead of paying the stall penalty again from byte 0.  The partial
# file is never mistaken for a finished artifact — only a sha256 match against
# the published checksum promotes it to $DEST.
if [[ -f "$part" ]]; then
    say "no intact copy obtained after $MAX_ROUNDS rounds; partial transfer kept:"
    say "  $part ($(stat -c%s "$part") bytes) will be resumed on the next run"
else
    say "no intact copy obtained after $MAX_ROUNDS rounds"
fi
echo "COPR_FETCH_STATUS: FAILED"
exit 1
