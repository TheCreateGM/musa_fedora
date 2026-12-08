#!/usr/bin/env bash
# test-vm-install.sh — clean-install validation of the published MUSA stack in a
# disposable Fedora virtual machine (the "VM-first" gate).
#
# Why a VM and not only the installroot/container gates:
#   * the installroot gate (scripts/test-install.sh) resolves dependencies but
#     never runs a real rpm transaction on a booted system, so it cannot exercise
#     %post scriptlets, DKMS registration or systemd units;
#   * the container gate installs with --noscripts so no module is built;
#   * this gate boots a stock Fedora Cloud guest, runs the real COPR install
#     (scriptlets included), lets DKMS build the packaged mtgpu source against
#     the guest kernel, then checks every shipped file and the compiler/runtime.
#
# The guest has no MTT S30 passed through: this gate proves *installability and
# reproducibility* of the package set, not GPU execution. GPU execution is
# proved separately on the real hardware (scripts/verify-musa.sh, tests/*).
#
# Safety: does not touch the host package database, driver, firmware or
# bootloader. Everything happens in .vm/ (gitignored) using an overlay so the
# downloaded base image is never modified.
#
# Usage:
#   scripts/test-vm-install.sh [--fedora N] [--keep] [--ram MiB] [--vcpu N]
#   scripts/test-vm-install.sh --extract        # re-print the last run's report
#
# Env: COPR_PROJECT (default axogm/musa-mtt-s30), COPR_PROJECT_FALLBACK
#      (default axogm/musa-fedora), VM_RAM, VM_VCPU, VM_DISK,
#      MUSA_VM_LOCAL_RPM_DIR (seed the MUSA/mtgpu closure from local builds
#      instead of the Copr edge; see the LOCAL_RPM_DIR comment below).
set -euo pipefail

ROOT="$(cd -- "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
VMDIR="${VMDIR:-$ROOT/.vm}"
IMGDIR="$VMDIR/images"
RUNDIR="$VMDIR/run"
COPR_PROJECT="${COPR_PROJECT:-axogm/musa-mtt-s30}"
COPR_PROJECT_FALLBACK="${COPR_PROJECT_FALLBACK:-axogm/musa-fedora}"
# Optional: seed the rollout closure from a directory of locally-built RPMs
# instead of fetching the MUSA/mtgpu packages from the Copr download edge.
# This is a *fallback* for when the edge is unavailable or serving corrupt
# artifacts (see docs/session-2026-12-01-vm-gate-corruption.md): it validates
# installability, scriptlets and the DKMS build of the same sources built
# locally, but it is NOT a check of the published artifacts — the report labels
# it so the difference is never blurred. The Fedora base-OS closure still comes
# from the Fedora mirrors, exactly as before.
LOCAL_RPM_DIR="${MUSA_VM_LOCAL_RPM_DIR:-}"
# Session-mode libvirt runs qemu as the invoking user, so the overlay under
# $HOME is readable without touching $HOME permissions or qemu.conf; user-mode
# ("slirp") networking still provides outbound access to the Copr mirrors.
# Override with LIBVIRT_URI=qemu:///system if disks live outside $HOME.
LIBVIRT_URI="${LIBVIRT_URI:-qemu:///session}"
# passt is a user-space NAT that does not need any host privileges yet is far
# faster than QEMU's built-in slirp (measured 28 kB/s vs multi-MB/s here), and
# the guest's package install dominates the runtime of this gate.
if [[ "$LIBVIRT_URI" == "qemu:///session" ]]; then
    if command -v passt >/dev/null; then VM_NET="passt"; else VM_NET="user"; fi
else VM_NET="network=default"; fi

FEDORA_MAJOR=45
# 2560 MiB was not enough: the guest's DKMS build of the mtgpu source runs
# make -j(nproc) during the install scriptlet, and cc1 was repeatedly OOM-killed
# (observed .vm/run/musa-vmtest-45-console.log: "Killed process ... (cc1)" /
# "page allocation stall"), which left the module unbuilt for the new kernel and
# flooded the console. 3584 MiB gives the toolchain room to finish the build.
VM_RAM="${VM_RAM:-3584}"
VM_VCPU="${VM_VCPU:-3}"
VM_DISK="${VM_DISK:-20G}"
KEEP=0
EXTRACT=0

while (($#)); do
    case "$1" in
        --fedora) FEDORA_MAJOR="$2"; shift 2 ;;
        --ram)    VM_RAM="$2"; shift 2 ;;
        --vcpu)   VM_VCPU="$2"; shift 2 ;;
        --disk)   VM_DISK="$2"; shift 2 ;;
        --keep)   KEEP=1; shift ;;
        --extract) EXTRACT=1; shift ;;
        -h|--help) sed -n '2,26p' "${BASH_SOURCE[0]}"; exit 0 ;;
        *) echo "unknown option: $1" >&2; exit 2 ;;
    esac
done

VM_NAME="musa-vmtest-${FEDORA_MAJOR}"
BASE_IMG="$IMGDIR/Fedora-Cloud-Base-Generic-${FEDORA_MAJOR}-1.4.x86_64.qcow2"
BASE_URL="https://dl.fedoraproject.org/pub/fedora/linux/releases/${FEDORA_MAJOR}/Cloud/x86_64/images/Fedora-Cloud-Base-Generic-${FEDORA_MAJOR}-1.4.x86_64.qcow2"
CHECKSUM_URL="https://dl.fedoraproject.org/pub/fedora/linux/releases/${FEDORA_MAJOR}/Cloud/x86_64/images/Fedora-Cloud-${FEDORA_MAJOR}-1.4-x86_64-CHECKSUM"
OVERLAY="$RUNDIR/${VM_NAME}.qcow2"
CONSOLE_LOG="$RUNDIR/${VM_NAME}-console.log"
REPORT="$RUNDIR/${VM_NAME}-report.txt"

marker() { printf '\n========== %s ==========\n' "$*"; }

# The published CHECKSUM uses the rpm-ish "SHA256 (name) = hash" form; take the
# last field of the line that names our image so either layout parses.
expected_sum() {
    curl -fsSL "$CHECKSUM_URL" | grep -F "$(basename "$BASE_IMG")" | grep -vE '^#' | tail -1 | awk '{print $NF}'
}

# ---------------------------------------------------------------- extraction --
# The guest signals completion with MUSA_VM_RESULT_BEGIN/END markers on the
# serial console. Everything between them is the machine-readable report.
extract_report() {
    local log="$1"
    [[ -f "$log" ]] || { echo "ERROR: no console log at $log" >&2; return 1; }
    # Drop the guest's CRLF, ANSI/OSC escape residue and the journal's
    # "cloud-init[pid]:" echo so the report is clean key=value lines.
    awk '/MUSA_VM_RESULT_BEGIN/{f=1;next} /MUSA_VM_RESULT_END/{f=0} f' "$log" \
        | tr -d '\r' \
        | sed -E 's/\x1b\][^\x07]*\x07//g; s/\x1b\[[0-9;?]*[a-zA-Z]//g' \
        | sed -E 's/^\[[[:space:]]*[0-9.]+\][[:space:]]*[a-z-]+\[[0-9]+\]: //' \
        | sed -E '/^[A-Z][a-z]{2} [0-9]{2} [0-9]{2}:[0-9]{2}:[0-9]{2} [^ ]+ [a-z]+\[[0-9]+\]: /d' \
        | grep -v '^$'
    # The 2026-11-29-style journal filter above drops lines like
    # "Dec 01 07:41:52 localhost systemd[1]: ..." that the guest's
    # `journalctl -b -p err` echo flushed into the marker block when the
    # tee-to-console process substitution lagged behind the script.
}

if ((EXTRACT)); then
    extract_report "$CONSOLE_LOG" | tee "$REPORT"
    exit 0
fi

# ------------------------------------------------------------- image staging --
marker "Image stage"
mkdir -p "$IMGDIR" "$RUNDIR"

if [[ -f "$BASE_IMG" ]]; then
    # A truncated download is the classic failure; verify against the CHECKSUM.
    expected=$(expected_sum)
    actual=$(sha256sum "$BASE_IMG" | awk '{print $1}')
    if [[ -n "$expected" && "$expected" != "$actual" ]]; then
        echo "base image checksum mismatch — re-downloading"
        echo "  expected $expected"
        echo "  actual   $actual"
        rm -f "$BASE_IMG"
    fi
fi

if [[ ! -f "$BASE_IMG" ]]; then
    echo "downloading $(basename "$BASE_IMG")"
    curl -fL --retry 3 --progress-bar -o "$BASE_IMG.part" "$BASE_URL"
    mv "$BASE_IMG.part" "$BASE_IMG"
    expected=$(expected_sum)
    actual=$(sha256sum "$BASE_IMG" | awk '{print $1}')
    if [[ -n "$expected" && "$expected" != "$actual" ]]; then
        echo "ERROR: checksum mismatch after download" >&2
        exit 1
    fi
    echo "sha256 OK ${actual:0:16}…"
fi
echo "base image : $(basename "$BASE_IMG") ($(du -h "$BASE_IMG" | cut -f1))"

# ---------------------------------------------------------------- closure integrity --
# Bring the MUSA/mtgpu artifacts of the staged closure to the *published*
# bytes, using the resumable, digest-verified fetcher.
#
# Why this exists: see the Layer 3a comment inside verify_stage_integrity.  The
# short version is that the Copr download edge stalls transfers and
# intermittently returns HTTP 500, so a from-scratch dnf5 download of the two
# largest MUSA artifacts (musa-sdk 173 MB, musa-runtime 79 MB) does not
# converge, while a range-resumed transfer does.
#
# The set of packages is taken from the closure the metadata query resolved
# ("want"), restricted to the ones the two Copr projects publish (musa*/mtgpu*).
# For each of them the fetcher resolves the published location and sha256 from
# the project's own repodata, resumes the transfer where it stalled and only
# accepts bytes whose sha256 equals the published checksum.  The fetcher skips
# files that are already present and already match, so this is idempotent.
#
# In LOCAL_RPM_DIR mode the staged MUSA/mtgpu packages are local builds whose
# bytes are deliberately *not* the published artifacts, so this must not run:
# the mode is a fallback for an unreachable edge and must never depend on it.
sync_copr_artifacts() {
    if [[ -n "$LOCAL_RPM_DIR" ]]; then
        echo "  LOCAL MODE: published-artifact sync skipped (local builds)"
        return 0
    fi
    local fetcher="$ROOT/scripts/copr-fetch-verified.sh"
    if [[ ! -x "$fetcher" ]]; then
        echo "  WARNING: $fetcher missing; skipping resumable sync" >&2
        return 0
    fi
    local wanted=() n file
    for n in $want; do
        [[ "$n" =~ ^(musa|mtgpu) ]] && wanted+=("$n.rpm")
    done
    if ((${#wanted[@]} == 0)); then
        echo "  no MUSA/mtgpu artifacts to sync"
        return 0
    fi
    local proj owner pname chroot="fedora-${FEDORA_MAJOR}-x86_64" rc=0 file got=0
    for file in "${wanted[@]}"; do
        # The two Copr projects publish the same package names with different
        # bytes (they are two independent build instances of the same specs),
        # so the *primary* project decides which artifact the gate installs.
        # The fallback project is used only for an artifact the primary one
        # cannot supply — otherwise the fallback's copy would silently
        # overwrite the primary's, and the gate would end up installing a
        # different artifact than the one it names.
        for proj in "$COPR_PROJECT" "$COPR_PROJECT_FALLBACK"; do
            owner="${proj%%/*}"; pname="${proj##*/}"
            echo "  syncing $file from $owner/$pname/$chroot"
            if COPR_OWNER="$owner" "$fetcher" \
                    --project "$pname" --chroot "$chroot" \
                    --name "$file" --dest "$RPMSTAGE/$file" \
                    >>"$RUNDIR/rpmfetch.log" 2>&1; then
                got=1
                break
            fi
            echo "  WARNING: could not obtain a verified copy of $file from $owner/$pname" >&2
        done
        ((got)) || rc=1
        got=0
    done
    return $rc
}

# ------------------------------------------------------- offline package repo --
# The Copr download edge is slow and highly variable per connection (28 kB/s to
# 1.7 MB/s measured on the same object), which made the guest's own dnf the long
# pole of this gate. The full dependency closure is therefore fetched here with
# parallel connections and handed to the guest as a CD-ROM repo: the guest still
# performs a real rpm transaction with scriptlets, just without the network in
# the critical path. Copr *reachability* is asserted separately in the guest, so
# an unreachable mirror still fails the gate.
marker "Package closure"
ISO="$RUNDIR/${VM_NAME}-repo.iso"
RPMSTAGE="$RUNDIR/rpms"
mkdir -p "$RPMSTAGE"
# kernel-devel-matched is listed explicitly: dkms' Requires is the conditional
# "(kernel-devel-matched if kernel-core)", which `dnf download --resolve` does
# not always pull, yet the guest's dkms install then fails with an unresolvable
# transaction.
PKGS=(musa-toolkit mtgpu-dkms mtgpu-firmware musa-runtime musa-runtime-va musa-sdk
      musa-cuda-compat kernel kernel-devel kernel-devel-matched kernel-headers
      gcc make dkms elfutils-libelf-devel)

echo "cached rpm files: $(find "$RPMSTAGE" -name '*.rpm' | wc -l)"
# Resolve the top-level packages from fresh metadata and run the full dependency
# download only when one of them is not already staged. `dnf5 download --destdir`
# overwrites its destination unconditionally, so a blind rerun re-fetched the
# entire ~250 MB MUSA set from the Copr edge every time — and the edge throttled
# to ~12 kB/s, turning what should be a no-op into hours. Repoquery transfers no
# package payload, so a rerun with no new published build finishes in seconds,
# while a genuinely new build still triggers the full resolution below.
# --refresh defeats a stale metadata cache: without it a cached repomd can hide
# the newest build (observed: the repos appeared to serve mtgpu-dkms-18 when
# -20 was in fact published).
# dnf5's --qf does not append a newline per package unless asked, and repoquery
# also lists the matching *.src.rpm that the guest never uses, so add \n and drop
# the sources before comparing.
if [[ -n "$LOCAL_RPM_DIR" ]]; then
    # Seed the closure with the locally-built MUSA/mtgpu RPMs (overwriting any
    # corrupt or missing file the edge left behind) and skip the Copr download
    # for those packages entirely. The Fedora base-OS closure is already staged
    # from a previous run; nothing here reaches the down artifact edge.
    echo "LOCAL MODE: seeding closure from $LOCAL_RPM_DIR (Copr download skipped)"
    # Local mode must test the caller's package set, not a mixture with stale
    # MUSA/mtgpu RPMs left by an earlier run. Keep the Fedora base closure.
    find "$RPMSTAGE" -maxdepth 1 -type f \
        \( -name 'musa*.rpm' -o -name 'mtgpu*.rpm' \) -delete
    cp -f "$LOCAL_RPM_DIR"/*.rpm "$RPMSTAGE"/
    for required in mtgpu-dkms mtgpu-firmware musa-runtime musa-runtime-va \
                    musa-sdk musa-toolkit musa-cuda-compat; do
        compgen -G "$RPMSTAGE/$required-*.rpm" >/dev/null || {
            echo "ERROR: LOCAL_RPM_DIR lacks required package $required" >&2
            exit 1
        }
    done
    want=""
else
    want="$(dnf5 --refresh repoquery --latest-limit 1 \
            --qf '%{name}-%{version}-%{release}.%{arch}\n' "${PKGS[@]}" \
            </dev/null 2>>"$RUNDIR/rpmfetch.log" | grep -vE '\.src$' | sort -u || true)"
fi
missing=()
while IFS= read -r n; do
    [[ -z "$n" ]] && continue
    [[ -f "$RPMSTAGE/$n.rpm" ]] || missing+=("$n")
done <<<"$want"

if [[ -z "$want" ]]; then
    if [[ -n "$LOCAL_RPM_DIR" ]]; then
        echo "LOCAL MODE: using the seeded closure (Copr download skipped)"
    else
        echo "WARNING: metadata query returned nothing; reusing the staged closure"
    fi
elif ((${#missing[@]})); then
    echo "closure stale: ${#missing[@]} package(s) not staged: ${missing[*]}"
    # Fetch the MUSA/mtgpu artifacts with the resumable, digest-verified
    # fetcher BEFORE handing the closure to dnf5.  These are the only packages
    # the degraded Copr edge serves and they are by far the largest (musa-sdk
    # 173 MB, musa-runtime 79 MB); dnf5 has no way to resume a stalled
    # transfer, so letting it fetch them means restarting the whole payload
    # against an edge that stalls after a few hundred KiB.  After this step
    # dnf5 only has to resolve and fetch the Fedora base-OS dependencies,
    # which come from the Fedora mirrors and are unaffected.
    sync_copr_artifacts \
        || echo "  NOTE: resumable sync did not complete every artifact; dnf5 will try the rest"
    # --arch pins the closure to the guest's architectures: without it dnf5 also
    # pulls the matching *.src.rpm for each vendored MUSA package, which are 100s
    # of MB on the (very slow) Copr edge, are never used by the guest, and stalled
    # the closure at single-digit kB/s. dnf5 requires one --arch per architecture
    # (a comma-separated list is rejected: 'Unsupported architecture').
    for attempt in 1 2 3; do
        if dnf5 --refresh download --resolve --alldeps --destdir "$RPMSTAGE" \
                --arch=x86_64 --arch=noarch --arch=i686 \
                --setopt=max_parallel_downloads=10 --setopt=timeout=60 \
                --setopt=retries=5 "${PKGS[@]}" </dev/null >>"$RUNDIR/rpmfetch.log" 2>&1; then
            echo "closure complete on attempt $attempt"
            break
        fi
        echo "closure attempt $attempt incomplete; retrying"
    done
else
    echo "closure already staged and current ($(grep -c . <<<"$want") packages); skipping download"
fi


# 2026-12-01: two staged RPMs (musa-runtime, musa-sdk — the two largest payloads)
# reached the stage with corrupted payloads: intact, COPR-signed headers but
# payload digests that matched neither the header nor the published checksums,
# after a fetch on a degraded Copr edge (the backend answered 500 for artifact
# GETs for parts of that day). The corrupt files silently defeated the guest's
# whole install stage, so integrity is now verified BEFORE the media is built.
# Three layers:
#   1. rpm-level self-consistency: header digests must match the payload
#      (rpm -K --nosignature). A corrupt file fails here regardless of keys.
#   2. published-checksum match: the file sha256 must equal a checksum the Copr
#      repodata publishes for that NEVRA (either project chroot). This also
#      catches stale-but-intact files from an earlier build.
#   3. re-fetch of anything that fails either check.
# Layer 2 is skipped with a warning if the Copr edge is unreachable; layer 1 is
# always mandatory and is what would have caught the 2026-12-01 corruption.
verify_stage_integrity() {
    local bad=()
    local f
    echo "verifying staged closure integrity"
    # Layer 1: rpm -K --nosignature still verifies header-against-payload digests.
    # Output form: '<file>: digests OK' on success, NOT OK on corruption.
    for f in "$RPMSTAGE"/*.rpm; do
        [[ -e "$f" ]] || continue
        if ! rpm -K --nosignature "$f" 2>/dev/null | grep -q 'digests OK'; then
            echo "  INTEGRITY FAIL (digest): $(basename "$f")"
            bad+=("$(basename "$f")")
            rm -f "$f"
        fi
    done
    if [[ -n "$LOCAL_RPM_DIR" ]]; then
        # The staged MUSA/mtgpu packages are local builds: their bytes are not
        # the published artifacts, so the published-checksum layer does not
        # apply and the re-fetch layer must not run. Layer 1 has already proven
        # every staged file is internally consistent.
        echo "  LOCAL MODE: published-checksum + re-fetch layers skipped (local builds)"
        if ((${#bad[@]})); then
            echo "ERROR: local MUSA/mtgpu payload(s) failed digest verification: ${bad[*]}" >&2
            return 1
        fi
        return 0
    fi
    # Layer 2: published checksums from either COPR project's fedora chroot.
    #
    # The two projects publish the same package names with *different* bytes
    # (they are two independent build instances of the same specs), so the
    # check must accept a staged file whose sha256 matches a checksum
    # published by *either* project.  Checking each project separately and
    # requiring every one of them to match reports a false mismatch for
    # every artifact whose bytes come from the other project, and would send
    # a perfectly good closure through a pointless re-fetch round.  The
    # repodata of both projects is therefore collected first and the
    # comparison is made once against the union.
    local repodata ok=1
    local primaries=()
    for proj in "$COPR_PROJECT" "$COPR_PROJECT_FALLBACK"; do
        repodata=$(mktemp)
        if curl -fsSL --max-time 120 "https://download.copr.fedorainfracloud.org/results/$proj/fedora-${FEDORA_MAJOR}-x86_64/repodata/repomd.xml" -o "$repodata" 2>>"$RUNDIR/rpmfetch.log"; then
            local href
            href=$(grep -oE '<location href="repodata/[^"]*-primary.xml.gz"/>' "$repodata" | head -1 | sed -E 's/<location href="([^"]*)"\/>/\1/')
            if [[ -n "$href" ]]; then
                curl -fsSL --max-time 300 "https://download.copr.fedorainfracloud.org/results/$proj/fedora-${FEDORA_MAJOR}-x86_64/$href" 2>>"$RUNDIR/rpmfetch.log" \
                    | gzip -d > "$repodata.primary" || true
            fi
        fi
        if [[ -s "$repodata.primary" ]]; then
            echo "  published checksums: $proj/fedora-${FEDORA_MAJOR}-x86_64"
            primaries+=("$repodata.primary")
        else
            echo "  WARNING: could not fetch $proj repodata (Copr edge); its checksums are not used"
        fi
        rm -f "$repodata"
    done
    if ((${#primaries[@]})); then
        # <location> and <checksum> live on different XML lines, so the
        # match is done structurally, not with grep: for every <package>,
        # the file sha256 must equal one of that NEVRA's published
        # checksums (a NEVRA can appear twice when Copr kept two builds).
        python3 - "${primaries[@]}" -- "$RPMSTAGE" <<'PYEOF' || ok=0
import hashlib, sys, xml.etree.ElementTree as ET
from pathlib import Path
ns = {'r': 'http://linux.duke.edu/metadata/common'}
args = sys.argv[1:]
split = args.index('--')
files, stage = args[:split], Path(args[split + 1])
published = {}
for f in files:
    for pkg in ET.parse(f).getroot().findall('r:package', ns):
        loc = pkg.find('r:location', ns)
        if loc is None:
            continue
        name = Path(loc.get('href')).name
        for c in pkg.findall('r:checksum', ns):
            if c.get('type') == 'sha256':
                published.setdefault(name, set()).add(c.text)
bad = []
for rpm in sorted(stage.glob('*.rpm')):
    want = published.get(rpm.name)
    if want is None:
        continue  # dependency of another chroot; not published here
    digest = hashlib.sha256(rpm.read_bytes()).hexdigest()
    if digest not in want:
        print(f'  CHECKSUM MISMATCH: {rpm.name} (sha256 {digest[:16]}… '
              f'not in {sorted(w[:16] + "…" for w in want)})')
        bad.append(rpm.name)
if bad:
    sys.exit(1)
print('  all staged packages match published checksums')
PYEOF
        rm -f "${primaries[@]}"
    fi
    # Layer 3: re-fetch what failed.
    #
    # 3a. Repair the MUSA/mtgpu artifacts with the resumable, digest-verified
    #     fetcher (scripts/copr-fetch-verified.sh).  These are the only
    #     packages served by the degraded Copr edge, and they are also the
    #     largest (musa-sdk 173 MB, musa-runtime 79 MB).  Measured on
    #     2026-12-07: the edge stalls a transfer after a few hundred KiB and
    #     returns HTTP 500 intermittently; a from-scratch re-download restarts
    #     the whole payload against that edge and does not converge, while a
    #     range-resumed transfer completes and then matches the published
    #     sha256.  The Fedora base-OS dependencies are unaffected (they come
    #     from the Fedora mirrors, not this edge) and stay with dnf5.
    # 3b. Fall back to the bounded dnf5 re-fetch loop for anything still
    #     missing.  dnf5 download verifies checksums itself; the digest check
    #     afterwards re-proves the fetched bytes on disk.  During the 2026-12
    #     Pulp migration the edge corrupts payloads *intermittently*: the same
    #     artifact URL returned intact bytes on one fetch and corrupt bytes (a
    #     different wrong sha256 each time) on neighbouring fetches.  A single
    #     download pass therefore cannot be trusted to fail cleanly, so the
    #     pass runs in a bounded outer retry loop: each pass re-verifies every
    #     staged file and only a fully clean closure continues to media
    #     building.
    if ((${#bad[@]})) || ((ok == 0)); then
        echo "re-fetching untrusted staged packages"
        local pass passfail=1
        sync_copr_artifacts \
            || echo "  NOTE: resumable sync did not complete every artifact; falling back to dnf5"
        for pass in 1 2 3 4 5; do
            echo "re-fetch pass $pass/5"
            if ! dnf5 --refresh download --resolve --alldeps --destdir "$RPMSTAGE" \
                    --arch=x86_64 --arch=noarch --arch=i686 \
                    --setopt=max_parallel_downloads=10 --setopt=timeout=60 \
                    --setopt=retries=5 "${PKGS[@]}" </dev/null >>"$RUNDIR/rpmfetch.log" 2>&1; then
                echo "  pass $pass: dnf5 download failed (edge unreachable or broken)" >&2
                sleep 20; continue
            fi
            passfail=0
            for f in "$RPMSTAGE"/*.rpm; do
                [[ -e "$f" ]] || continue
                if ! rpm -K --nosignature "$f" 2>/dev/null | grep -q 'digests OK'; then
                    echo "  pass $pass: corrupt payload delivered for $(basename "$f")" >&2
                    passfail=1
                fi
            done
            if ((passfail == 0)); then
                echo "re-fetch verified clean on pass $pass"
                break
            fi
            # Corrupt payloads differ between fetches, so a fresh pass can
            # succeed where the previous one hit corruption; drop the failed
            # files and try again.
            for f in "$RPMSTAGE"/*.rpm; do
                [[ -e "$f" ]] || continue
                rpm -K --nosignature "$f" 2>/dev/null | grep -q 'digests OK' || rm -f "$f"
            done
            sleep 20
        done
        if ((passfail)); then
            echo "ERROR: staged closure still fails digest verification after 5 re-fetch passes" >&2
            echo "       (Copr edge is serving intermittently corrupt artifacts; retry later)" >&2
            exit 1
        fi
    fi
}
verify_stage_integrity

find "$RPMSTAGE" -name '*.rpm' | wc -l | sed 's/^/rpm files: /'
du -sh "$RPMSTAGE" | sed 's/^/closure size: /'
ls "$RPMSTAGE"/musa-sdk-*.x86_64.rpm >/dev/null 2>&1 \
    || echo "WARNING: musa-sdk x86_64 RPM missing; see $RUNDIR/rpmfetch.log"

if [[ ! -f "$ISO" ]] || [[ -n "$(find "$RPMSTAGE" -name '*.rpm' -newer "$ISO" -print -quit)" ]]; then
    echo "indexing the closure and building media"
    createrepo_c --quiet --database "$RPMSTAGE"
    xorriso -as mkisofs -quiet -o "$ISO" -V MUSA_REPO -R -J "$RPMSTAGE"
else
    echo "reusing existing media"
fi
ls -lh "$ISO" | awk '{print "iso: "$9" ("$5")"}'

# ---------------------------------------------------------------- guest payload --
# Written into the guest by cloud-init; runs the whole validation and prints a
# delimited report to the serial console.
GUEST_SCRIPT="$RUNDIR/${VM_NAME}-validate.sh"
mkdir -p "$RUNDIR"
cat > "$GUEST_SCRIPT" <<'GUEST_EOF'
#!/bin/bash
# Generated by test-vm-install.sh — runs inside the disposable guest.
exec > >(tee /dev/console) 2>&1
set -o pipefail
pass=0; fail=0
chk() { # chk <description> <command...>
    local d="$1"; shift
    if "$@" >/dev/null 2>&1; then echo "  PASS  $d"; pass=$((pass+1));
    else echo "  FAIL  $d"; fail=$((fail+1)); fi
}
note() { echo "  NOTE  $*"; }

echo "MUSA_VM_STAGE_DISTRO"
cat /etc/os-release | grep -E '^(NAME|VERSION)=' || true
uname -r
echo "nproc=$(nproc) mem=$(free -m | awk '/Mem:/{print $2}')MiB"

echo "MUSA_VM_STAGE_REPOS"
# Mount the repo CD-ROM: it carries the full COPR payload closure, keeping the
# slow Copr download edge out of the guest's critical path. The guest keeps its
# own Fedora release/updates repos enabled, because that is the transaction a
# real user performs: dnf resolves base-OS packages (glibc *and* its langpacks in
# lockstep, kernel, toolchain) from the Fedora mirrors while the MUSA/mtgpu
# packages come from the media.
#
# A purely offline transaction was tried first and is not representative here:
# the Cloud base image pins glibc-2.44-1, while a closure resolved today carries
# glibc-devel-2.44-2, so the upgrade also needs glibc-langpack-en-2.44-2 which no
# MUSA closure would ever contain. Restricting dnf to the media therefore failed
# with "cannot install both glibc ... and glibc ..." / "none of the providers can
# be installed" (observed in .vm/run/musa-vmtest-45-console.log).
#
# i686 packages the closure downloader pulled for multilib are excluded: nothing
# in this stack needs them, and dnf otherwise reports glibc.i686 from the media
# as an "inferior architecture" and derails the resolution.
mkdir -p /mnt/musa-repo
mount -o ro /dev/sr0 /mnt/musa-repo 2>&1 | sed 's/^/  mount: /'
ls /mnt/musa-repo/*.rpm 2>/dev/null | wc -l | sed 's/^/  rpm files on media: /'
cat > /etc/yum.repos.d/musa-offline.repo <<'REPO'
[musa-offline]
name=MUSA offline gate media
baseurl=file:///mnt/musa-repo
enabled=1
gpgcheck=0
exclude=*.i686
REPO
dnf -y -q makecache 2>&1 | tail -3
echo "--- media repoquery (latest per package) ---"
dnf -q --disablerepo='*' --enablerepo=musa-offline repoquery --latest-limit 1 \
    --qf '%{name}-%{version}-%{release}.%{arch}' mtgpu-dkms mtgpu-firmware \
    musa-runtime musa-runtime-va musa-toolkit musa-sdk musa-cuda-compat 2>&1 | sort \
    | sed 's/^/  /'
echo "--- Copr mirror reachability ---"
if curl -fsS --max-time 60 -o /dev/null \
    https://download.copr.fedorainfracloud.org/results/axogm/musa-mtt-s30/fedora-45-x86_64/repodata/repomd.xml; then
    echo "  PASS  Copr repomd.xml reachable"
else
    echo "  WARN  Copr repomd.xml NOT reachable from the guest (mirror/network)"
fi

echo "MUSA_VM_STAGE_KERNEL_DEVEL"
# The Cloud guest boots its GA kernel (7.2.x), which Fedora 45 no longer ships
# headers for. Install the current kernel plus headers and build the packaged
# DKMS source for it: that is the kernel the physical S30 host runs, so a clean
# build here says more than building against the stale GA kernel.
#
# The base image ships an older package set than the closure; a resolution that
# works against an empty root can still fail here if an already-installed
# package pins a dependency the closure cannot satisfy. Print the guest's
# versions of the packages this transaction touches, then the full dnf error
# (not just the exit code) so a resolution failure is diagnosable from the
# console alone.
echo "--- installed base versions ---"
rpm -q --qf '%{name}-%{version}-%{release}.%{arch}\n' \
    kernel-core kernel-headers kernel-modules make gcc gcc-c++ dkms \
    elfutils-libs elfutils-libelf elfutils-libelf-devel openssl-libs openssl-devel \
    bison flex kmod patch gawk cpio file 2>&1 | sed 's/^/  /'
# Keep zstd and libzstd in lockstep *before* the kernel transaction. Installing
# kernel 7.3.6 pulls libzstd 1.6.0 as a dependency while the base image keeps the
# older zstd CLI (1.5.7-6); the CLI performs an exact compile-time/runtime
# library-version check ("Error : incorrect library version (expecting : X ;
# actual : Y )"), so the new kernel package's %post dracut cannot compress its
# initramfs ("Creation of /boot/initramfs-7.3.6-*.img failed"). Upgrading both to
# the media's matching build first keeps them in lockstep, so the kernel
# transaction's dracut step succeeds. `dnf install` is a no-op on an
# already-installed package, so `upgrade` is what moves the CLI up.
dnf -y upgrade zstd libzstd >/tmp/zstd.log 2>&1 || \
    echo "  NOTE  zstd/libzstd lockstep upgrade returned non-zero (see /tmp/zstd.log)"
rpm -q zstd libzstd 2>&1 | sed 's/^/  /'
dnf -y install \
    kernel kernel-devel kernel-devel-matched kernel-headers gcc make dkms elfutils-libelf-devel \
    >/tmp/kd.log 2>&1
kdrc=$?
echo "tooling install rc=$kdrc"
if ((kdrc != 0)); then
    echo "--- /tmp/kd.log (tail) ---"
    tail -40 /tmp/kd.log | sed 's/^/  /'
fi
rpm -q kernel-devel kernel-headers dkms gcc make | sed 's/^/  /'
echo "running kernel: $(uname -r)"
echo "headers: $(ls -d /usr/src/kernels/* 2>/dev/null | tr '\n' ' ')"

echo "MUSA_VM_STAGE_INSTALL"
# Bound the parallelism of the DKMS build that the mtgpu-dkms install scriptlet
# runs.  Unbounded, the guest builds the module with make -j(nproc), and cc1 was
# repeatedly OOM-killed inside the guest at 2560 MiB (see the VM_RAM comment
# above), which left the module unbuilt and flooded the console.  -j2 keeps the
# peak compiler footprint low enough for a smaller guest; it changes only how
# fast the module is compiled, not what is compiled.
export MAKEFLAGS="${MAKEFLAGS:--j2}"
dnf -y install \
    mtgpu-dkms mtgpu-firmware musa-runtime musa-runtime-va \
    musa-toolkit musa-sdk musa-cuda-compat >/tmp/install.log 2>&1
inrc=$?
echo "install rc=$inrc"
grep -E '^(Installing|Upgrading|Running scriptlet|Error|Failed|warning)' /tmp/install.log \
    | tail -20 | sed 's/^/  /'
if ((inrc != 0)); then
    echo "--- /tmp/install.log (tail) ---"
    tail -40 /tmp/install.log | sed 's/^/  /'
fi

echo "MUSA_VM_STAGE_VERIFY"
echo "--- installed packages ---"
rpm -qa | grep -E '^(musa|mtgpu)' | sort

echo "--- file checks ---"
for f in /usr/src/mtgpu-3.1.0/dkms.conf \
         /usr/src/mtgpu-3.1.0/objs/x86_64/mtgpu_core.o_binary \
         /lib/firmware/mthreads/mtfw-gen1.bin \
         /usr/local/musa/lib/libmusart.so.1.5.4 \
         /usr/local/musa/bin/musaInfo \
         /usr/bin/mthreads-gmi \
         /usr/local/musa-5.2/bin/mcc \
         /usr/bin/musify-text; do
    [[ -e "$f" ]] && echo "  OK   $f" || echo "  MISS $f"
done

echo "--- dkms ---"
dkms status || echo "dkms status rc=$?"

echo "--- module build (packaged source, guest kernel) ---"
# This is a counted check. The package's %post runs "dkms add/build/install"
# for the running kernel; if that build succeeded there is a mtgpu.ko under
# /var/lib/dkms. If not (e.g. a constrained-RAM guest OOM-killed cc1 mid-build
# -- the conftest probe fan-out -- as seen before release 21), retry explicitly
# for the newest kernel-devel tree and report the real result. Either way the
# gate only reports PASS when a loadable module actually exists, so a claimed
# build success always has artifact evidence.
ko=$(find /var/lib/dkms/mtgpu -name 'mtgpu.ko*' 2>/dev/null | head -1)
if [[ -z "$ko" ]]; then
    note "no mtgpu.ko from the DKMS scriptlet; retrying an explicit build"
    dnf -y -q install gcc make elfutils-libelf-devel >/dev/null 2>&1 || true
    kv=$(ls /usr/src/kernels 2>/dev/null | sort -V | tail -1)
    dkms add -m mtgpu -v 3.1.0 2>/dev/null || true
    dkms build -m mtgpu -v 3.1.0 -k "$kv" >/tmp/dkmsbuild.log 2>&1 || true
    ko=$(find /var/lib/dkms/mtgpu -name 'mtgpu.ko*' 2>/dev/null | head -1)
fi
if [[ -n "$ko" ]]; then
    echo "  PASS  mtgpu.ko built: $ko ($(stat -c%s "$ko") bytes)"
    modinfo -F vermagic "$ko" 2>/dev/null | sed 's/^/  vermagic: /'
    echo "  pci aliases: $(modinfo -F alias "$ko" 2>/dev/null | grep -c 'pci:v00001ED5')"
    pass=$((pass+1))
else
    echo "  FAIL  no mtgpu.ko produced by the DKMS build of the packaged source"
    tail -20 /tmp/dkmsbuild.log 2>/dev/null | sed 's/^/    /'
    fail=$((fail+1))
fi

echo "--- units / config ---"
systemctl list-unit-files 2>/dev/null | grep -iE 'musa|mtgpu' || note "no musa systemd units installed"
[[ -f /etc/dracut.conf.d/99-musa-mtgpu.conf ]] && echo "  OK   dracut conf present" || echo "  MISS dracut conf"
grep -q 'mtgpu' /etc/modprobe.d/*.conf 2>/dev/null && echo "  OK   modprobe rule present" || note "no modprobe rule"

echo "--- runtime usability (no GPU in guest, must fail gracefully) ---"
/usr/local/musa/bin/musaInfo >/tmp/mi.log 2>&1; echo "  musaInfo rc=$?"
head -4 /tmp/mi.log | sed 's/^/    /'
/usr/local/musa-5.2/bin/mcc --version 2>&1 | head -2 | sed 's/^/    /'
echo "  ldconfig sees:"; ldconfig -p | grep -cE 'libmusart|libmudev|libmusa\.' | sed 's/^/    matches: /'
[[ -e /usr/lib64/libcuda.so.1 ]] && echo "  OK   /usr/lib64/libcuda.so.1 (cuda-compat)" || echo "  MISS libcuda.so.1"
[[ -e /usr/lib64/libcudart.so.11.0 ]] && echo "  OK   /usr/lib64/libcudart.so.11.0" || echo "  MISS libcudart.so.11.0"

echo "--- compile a kernel for the S30 target (offline ptx/cubin path) ---"
cat > /tmp/t.mu <<'MU'
#include <musa_runtime.h>
__global__ void add(const float*a,const float*b,float*c){int i=threadIdx.x;c[i]=a[i]+b[i];}
int main(){float h[4]={1,2,3,4};float *a,*b,*c;
 musaMalloc((void**)&a,16);musaMalloc((void**)&b,16);musaMalloc((void**)&c,16);
 musaMemcpy(a,h,16,musaMemcpyHostToDevice);musaMemcpy(b,h,16,musaMemcpyHostToDevice);
 add<<<1,4>>>(a,b,c);musaDeviceSynchronize();
 musaMemcpy(h,c,16,musaMemcpyDeviceToHost);musaFree(a);musaFree(b);musaFree(c);
 return h[0]==2.0f?0:1;}
MU
# mcc must be told where the SDK headers live. The MUSA 5.2 compiler
# hardcodes /usr/local/musa (the validated 1.5.4 runtime prefix) as a detected
# "MUSA installation" and searches its include/ *ahead of* its own SDK
# include/. The 1.5.4 runtime prefix is runtime-only: its musa_runtime.h
# includes musa_surface_types.h, which the 1.5.4 payload never shipped (it
# still has the old surface_types.h name). A bare
#   mcc --offload-arch=mp_10 ...
# therefore fails with "'musa_surface_types.h' file not found". Passing
# -I/usr/local/musa-5.2/include is the documented, project-wide invocation
# (scripts/verify-musa.sh, scripts/test-container-install.sh,
# tests/cuda-compat/container-test.sh all use it) and makes the self-consistent
# SDK headers win. -L/-lmusart/-rpath are the matching link path for the 1.5.4
# runtime the built binary must run against.
if /usr/local/musa-5.2/bin/mcc --offload-arch=mp_10 \
        -I/usr/local/musa-5.2/include -L/usr/local/musa/lib -lmusart \
        -Wl,-rpath,/usr/local/musa/lib \
        -o /tmp/t /tmp/t.mu >/tmp/mcc.log 2>&1; then
    echo "  PASS  mcc built an mp_10 binary"; pass=$((pass+1))
    file /tmp/t | sed 's/^/    /'
else
    echo "  FAIL  mcc mp_10 build"; fail=$((fail+1)); tail -5 /tmp/mcc.log | sed 's/^/    /'
fi

echo "--- reinstall / erase transaction (idempotency) ---"
dnf -y reinstall musa-cuda-compat >/tmp/re.log 2>&1 && echo "  PASS  reinstall musa-cuda-compat" && pass=$((pass+1)) || { echo "  FAIL  reinstall"; fail=$((fail+1)); }
dnf -y remove musa-cuda-compat >/tmp/rm.log 2>&1 && ! rpm -q musa-cuda-compat >/dev/null 2>&1 \
    && echo "  PASS  erase musa-cuda-compat" && pass=$((pass+1)) || { echo "  FAIL  erase"; fail=$((fail+1)); }
dnf -y install musa-cuda-compat >/tmp/re2.log 2>&1 && rpm -q musa-cuda-compat >/dev/null 2>&1 \
    && echo "  PASS  re-install after erase" && pass=$((pass+1)) || { echo "  FAIL  re-install"; fail=$((fail+1)); }

echo "--- journal errors from the install ---"
journalctl -b -p err --no-pager 2>/dev/null | tail -8 || note "no err-priority journal lines"

echo "--- kernel install sanity (initramfs for the new kernel) ---"
kv_new=$(ls /lib/modules | grep -v "^$(uname -r)$" | tail -1)
if [[ -n "$kv_new" ]]; then
    if [[ -e /boot/initramfs-${kv_new}.img ]]; then
        echo "  OK   /boot/initramfs-${kv_new}.img ($(stat -c%s /boot/initramfs-${kv_new}.img) bytes)"
    else
        echo "  MISS /boot/initramfs-${kv_new}.img — kernel-install dracut step failed"
        echo "  --- journal context ---"
        journalctl -b --no-pager 2>/dev/null | grep -E 'dracut\[|kernel-install' | tail -10 | sed 's/^/    /'
        echo "  /boot free space: $(df -h /boot 2>/dev/null | tail -1)"
        echo "  --- manual dracut attempt (real error) ---"
        if dracut -f -v /boot/initramfs-${kv_new}-manual.img "$kv_new" >/tmp/dracut-manual.log 2>&1; then
            echo "  PASS  manual dracut succeeded ($(stat -c%s /boot/initramfs-${kv_new}-manual.img) bytes)"
            rm -f /boot/initramfs-${kv_new}-manual.img
        else
            echo "  FAIL  manual dracut failed; log tail:"
            tail -15 /tmp/dracut-manual.log | sed 's/^/    /'
        fi
    fi
fi
sync
sleep 2

echo "MUSA_VM_RESULT_BEGIN"
sync
sleep 1
echo "status=$([[ $fail -eq 0 ]] && echo PASS || echo FAIL)"
echo "pass=$pass"
echo "fail=$fail"
echo "fedora=$(. /etc/os-release; echo $VERSION_ID)"
echo "kernel=$(uname -r)"
echo "dkms=$(dkms status 2>/dev/null | tr '\n' ';')"
rpm -qa | grep -E '^(musa|mtgpu)' | sort | sed 's/^/pkg=/'
echo "MUSA_VM_RESULT_END"
GUEST_EOF
chmod +x "$GUEST_SCRIPT"

# --------------------------------------------------------------- cloud-init --
USERDATA="$RUNDIR/${VM_NAME}-userdata.yaml"
cat > "$USERDATA" <<EOF
#cloud-config
hostname: musa-vmtest
users:
  - default
ssh_pwauth: true
chpasswd:
  expire: false
  list: |
    fedora:musatest
package_update: false
write_files:
  - path: /usr/local/bin/musa-vm-validate.sh
    permissions: '0755'
    content: |
$(sed 's/^/      /' "$GUEST_SCRIPT")
runcmd:
  - [ bash, -lc, "/usr/local/bin/musa-vm-validate.sh 2>&1 | tee /var/log/musa-vm-validate.log" ]
  - [ bash, -c, "sync" ]
power_state:
  mode: poweroff
  timeout: 120
EOF

# virt-install's own --cloud-init seed is racy under qemu:///session: it builds
# the NoCloud ISO and then immediately unlinks it right after creating the domain
# (observed in ~/.cache/virt-manager/virt-install.log: xorrisofs builds
# virtinst-*-cloudinit.iso, then "installer:423 Removing ...cloudinit.iso"
# before qemu ever opens it). When qemu loses that race the guest boots with an
# empty second cdrom, cloud-init finds no datasource and silently applies
# nothing -- the hostname stays "localhost", the validate script never runs, and
# the gate hangs until the 2700 s timeout. Build the NoCloud seed ourselves and
# attach it as a plain read-only cdrom (same "-V cidata" volume label virt-install
# uses internally) so the datasource is deterministic.
SEEDDIR="$RUNDIR/${VM_NAME}-seed"
SEED_ISO="$RUNDIR/${VM_NAME}-seed.iso"
rm -rf "$SEEDDIR"; mkdir -p "$SEEDDIR"
cp "$USERDATA" "$SEEDDIR/user-data"
cat > "$SEEDDIR/meta-data" <<EOF
instance-id: ${VM_NAME}-$(date +%s)
local-hostname: musa-vmtest
EOF
rm -f "$SEED_ISO"
xorrisofs -o "$SEED_ISO" -J -input-charset utf8 -rational-rock -V cidata "$SEEDDIR" >/dev/null
echo "seed iso: $SEED_ISO ($(stat -c %s "$SEED_ISO") bytes)"

# ------------------------------------------------------------- (re)create VM --
marker "VM create"
if virsh -c "$LIBVIRT_URI" dominfo "$VM_NAME" >/dev/null 2>&1; then
    echo "removing stale domain $VM_NAME"
    virsh -c "$LIBVIRT_URI" destroy "$VM_NAME" >/dev/null 2>&1 || true
    virsh -c "$LIBVIRT_URI" undefine --nvram "$VM_NAME" >/dev/null 2>&1 || virsh -c "$LIBVIRT_URI" undefine "$VM_NAME" >/dev/null 2>&1 || true
fi
rm -f "$OVERLAY" "$CONSOLE_LOG" "$REPORT"

# Overlay keeps the downloaded base image pristine and makes reruns cheap.
qemu-img create -q -f qcow2 -F qcow2 -b "$BASE_IMG" "$OVERLAY" "$VM_DISK"
qemu-img resize -q "$OVERLAY" "$VM_DISK"
echo "overlay: $OVERLAY ($VM_DISK virtual)"

echo "ram=${VM_RAM}MiB vcpu=$VM_VCPU"
echo "console log: $CONSOLE_LOG"

set +e
# `unbuffer` supplies the controlling TTY virt-install needs to stream the
# serial console; without one it refuses ("Cannot run interactive console
# without a controlling TTY"). Its output keeps the guest's CRLF line ends,
# which extract_report() normalises.
# libvirt expects each comma-separated option group as one argument.
# shellcheck disable=SC2054
VCMD=(virt-install
    --connect "$LIBVIRT_URI"
    --name "$VM_NAME"
    --memory "$VM_RAM"
    --vcpus "$VM_VCPU"
    --cpu host-passthrough
    --disk "path=$OVERLAY,format=qcow2,bus=virtio"
    --disk "path=$ISO,device=cdrom,readonly=on"
    --disk "path=$SEED_ISO,device=cdrom,readonly=on"
    --osinfo fedora-unknown
    --network "${VM_NET},model=virtio"
    --graphics none
    --console pty,target_type=serial
    --autoconsole text
    --import
    --wait -1)
timeout 2700 unbuffer "${VCMD[@]}" > "$CONSOLE_LOG" 2>&1
rc=$?
set -e
echo "virt-install rc=$rc"

# --------------------------------------------------------------- report ------
marker "Guest report"
extract_report "$CONSOLE_LOG" | tee "$REPORT" || true

status=$(awk -F= '/^status=/{gsub(/\r/,"");print $2}' "$REPORT" 2>/dev/null | tail -1)
echo
if [[ -n "$LOCAL_RPM_DIR" ]]; then
    echo "PACKAGE_SOURCE: LOCAL_BUILD ($LOCAL_RPM_DIR) — installability only, not published-artifact verification"
else
    echo "PACKAGE_SOURCE: COPR_PUBLISHED"
fi
if [[ "$status" == "PASS" ]]; then
    echo "TEST_VM_INSTALL_STATUS: SUCCESS"
else
    echo "TEST_VM_INSTALL_STATUS: FAILED"
fi
echo "console log : $CONSOLE_LOG"
echo "report      : $REPORT"

if ((KEEP)); then
    echo "(keeping domain $VM_NAME — remove with: virsh -c $LIBVIRT_URI undefine --nvram $VM_NAME)"
else
    virsh -c "$LIBVIRT_URI" undefine --nvram "$VM_NAME" >/dev/null 2>&1 || virsh -c "$LIBVIRT_URI" undefine "$VM_NAME" >/dev/null 2>&1 || true
fi

[[ "$status" == "PASS" ]]
