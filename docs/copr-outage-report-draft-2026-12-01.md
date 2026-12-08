# Draft — COPR upstream issue: artifact downloads 500 / corrupt during Pulp migration

**Status:** drafted, not submitted. Submitting publicly under the maintainer's
GitHub account needs explicit confirmation; the evidence is complete and
reproducible if it should be filed later.

---

**Title:** Download edge serves HTTP 500 and corrupted RPM artifacts during Pulp
migration window (2026-12-01)

**Body:**

While the Pulp/F45 migration is in progress, RPM artifact downloads from
`https://download.copr.fedorainfracloud.org/results/...` are broken in two
independent ways (both reproduced across unrelated projects, so this is not
specific to our packages):

1. **HTTP 500** — most artifact GETs return a 182-byte lighttpd
   `500 Internal Server Error` page. `repodata/repomd.xml` still serves
   correctly through the same redirect chain
   (`301 → https://packages.redhat.com/api/pulp-content/... → 302 →
   copr-pulp-prod.s3.amazonaws.com → 200`). Directory indexes also still serve
   (HTTP 200 HTML). So only the artifact objects are affected.
2. **Corrupted payloads with a complete HTTP transfer** — at least one artifact
   that *did* download (HTTP 200, full expected byte count) had a payload that
   fails `rpm -K` digest verification against its own intact, correctly signed
   header:
   `Payload SHA256 digest: BAD (Expected <header-recorded> != <actual>)`.
   The file size matches the expected size exactly, i.e. the corruption is
   spliced into the payload during transfer, not truncation. This same
   corruption signature was observed on two packages fetched earlier the same
   day (`musa-runtime`, `musa-sdk`), which silently broke a downstream dnf
   transaction (`dnf5` correctly refuses packages whose digest verification
   fails, even with `gpgcheck=0`).

Reproduction:

```
curl -sL -o t.rpm \
  https://download.copr.fedorainfracloud.org/results/axogm/musa-mtt-s30/fedora-45-x86_64/musa-cuda-compat-1.0.0-3.fc45.x86_64.rpm
# → code=500 size=182 (HTML error page)

# When a 200 does come back, verify:
rpm -Kv t.rpm
# → Header SHA256 digest: OK, but Payload SHA256 digest: BAD
```

Additional observations:

- `copr-cli` (frontend API) works normally throughout; only the artifact edge
  is affected. `copr-cli download-build` retrieves logs and the src.rpm but
  hangs/times out on binary RPMs.
- The **published primary.xml checksums churn between fetches minutes apart**
  for the same filename, suggesting republishing in progress; the project
  signing key (`pubkey.gpg`) is unchanged.
- https://status.fedoraproject.org shows no ongoing outage for this, which is
  why this report.

Impact: any host `dnf` operation against COPR during this window either fails
or (worse) can pull corrupted artifacts; dnf5's digest verification catches
them, but the failure surfaces as a confusing transaction error far from the
cause.

We have a staged-closure integrity gate (rpm digest + published-checksum match)
that detects both modes; happy to share more diagnostics if useful.

---

**Update 2026-12-02 ~18:00 UTC — edge structurally recovered; corruption now
intermittent (still live)**

The migration has landed under a new Pulp layout and most downloads are
healthy again, but one defect from the outage window persists:

- **Old flat URLs are dead with the wrong status code**: a direct GET of a
  legacy path (`.../fedora-45-x86_64/<name>.rpm`) returns **HTTP 500**
  (lighttpd, no redirect) instead of 404 or a redirect. Binary RPMs and
  repodata now live under `Packages/<letter>/<name>.rpm`, and the authoritative
  `href`s are the `Packages/...` entries in each chroot's `primary.xml` —
  which is what dnf consumes, so dnf installs work; only hand-built flat URLs
  break.
- **Intermittent payload corruption is still happening on the new path.**
  Repeated fetches of the same URL alternate between intact and corrupt
  bytes, each corrupt copy with a *different* sha256 (not a cached bad
  object). Measured on `axogm/musa-mtt-s30/fedora-45-x86_64`:

  | artifact | fetches | intact (digests OK + published sha256 match) |
  |---|---|---|
  | `musa-sdk-5.2.0-7.fc45.x86_64.rpm` | 5 | 1 of 5 (corrupt shas `98f77be4…`, `15f3d193…`, `7c3c26c1…`, `4355ef49…`) |
  | `musa-runtime-1.5.4-8.fc45.x86_64.rpm` | 2 | 1 of 2 (`b1ec276c…` corrupt, then `8076ae24…` = published) |
  | `musa-runtime-1.5.4-8.fc45.src.rpm` | 1 | 0 of 1 (`3d9f501c…`) |
  | `musa-sdk-5.2.0-7.fc45.src.rpm` | 1 | 1 of 1 (`e78578f3…` = published) |
  | `mtgpu-dkms-3.1.0-20/-21`, `musa-toolkit-3.1.0-6`, `musa-cuda-compat-1.0.0-3/-4`, `mtgpu-firmware-3.1.0-5` | 1 each | all intact and matching |

  When a fetch lands intact, the bytes exactly match the published
  `primary.xml` checksum (e.g. `musa-cuda-compat-1.0.0-4` sha256
  `25954025cd5513e1…` = published), so repodata is correct and the corruption
  happens between the backend object store and the client.
- Practical impact: any client that does not verify digests gets randomly
  corrupted packages; even verifying clients (dnf5) burn retries. A verify +
  bounded-retry fetch loop converges (3–5 attempts observed).

---

**Update 2026-12-07 06:45 UTC — a third failure mode: transfers that stall
mid-body, and the range-resume workaround**

Re-measuring the same artifact URLs on 2026-12-07 (12+ hours after the
migration landed) shows the edge is still degraded, in a way that is *not*
covered by the two modes above.  A third mode appears:

3. **HTTP 200 headers, then a stalled body.** The response starts normally
   (status 200, `content-type`/`content-length` as expected) and then delivers
   only part of the payload and stops. The client sees no error at all: it
   simply blocks until its own timeout expires. Measured:

   | artifact | intended size | delivered | notes |
   |---|---|---|---|
   | `musa-sdk-5.2.0-7.fc45.x86_64.rpm` | 173,126,008 | 6,858,184 | stalled for the full 900 s budget |
   | `musa-sdk-5.2.0-7.fc45.x86_64.rpm` | 173,126,008 | 417,224 | stalled for 60 s at 6.9 kB/s |
   | `musa-runtime-1.5.4-8.fc45.x86_64.rpm` | 78,594,542 | 4,751,813 / 904,645 / 782,789 / 852,421 / 1,132,630 | 5 consecutive from-scratch fetches all stalled |

   The truncated result is *self*-inconsistent in a way worth noting:
   `rpm -K` reports `Header SHA256 digest: OK` but
   `Payload SHA3-256 digest: NOTFOUND`, i.e. the signed header survived and
   only the payload is short.  A client that checks the HTTP status code sees
   `200` and no error at all.

   Throughput for the *same* URL varies over four orders of magnitude between
   requests (6.9 kB/s … 1.3 MB/s observed on
   `musa-sdk-5.2.0-7.fc45.x86_64.rpm`), and the metadata edge
   (`repodata/*`) is consistently fast throughout — so the defect is confined
   to the binary artifact objects.

**Workaround that converges: HTTP Range resume + digest verification.**

Because the stall happens *mid-transfer* rather than at the start, the partial
bytes already received are reusable.  Resuming with a Range request
(`curl -C -`) continues the transfer instead of restarting it, and the
verification key is the publisher's own checksum from `primary.xml`:

```
# musa-runtime-1.5.4-8.fc45.x86_64.rpm, 78,594,542 bytes
round 1: HTTP 200, 0 -> 225,733 bytes          (stalled)
round 2: HTTP 206, 225,733 -> 62,640,638 bytes (stalled)
round 3: HTTP 206, 62,640,638 -> 78,594,542 bytes
         sha256 8076ae246f073c26… == published checksum  ✓
```

The same technique recovered `musa-sdk-5.2.0-7.fc45.x86_64.rpm`
(173,126,008 bytes, sha256 `195af793…` = published) and every other artifact
of the published closure, including the ones that failed five consecutive
from-scratch attempts.

Why this matters upstream: a plain "does it return 200?" health check is not a
usable signal for this edge, and neither is a bounded retry loop that restarts
each transfer from byte 0 — the two largest artifacts of our closure
(173 MB and 79 MB) do not converge that way, because each restart pays the
full stall penalty again.  The edge needs to either complete a transfer or
support (and honour) Range requests reliably; today it does the former only
sometimes and the latter only when the client asks per-request.

We have put the resume+verify fetcher into our own repository
(`scripts/copr-fetch-verified.sh`) and wired it into our clean-install gate,
so our validation is no longer blocked by this.  Happy to share it if it is
useful to other COPR consumers during the migration.
