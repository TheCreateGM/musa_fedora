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
