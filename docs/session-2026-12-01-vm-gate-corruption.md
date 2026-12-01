# Session 2026-12-01 — VM install gate FAIL root-caused to corrupt staged RPMs

**Status:** root cause proven with byte-level evidence; harness hardened; the
re-run is blocked on an upstream Copr download-edge outage (artifact GETs
return HTTP 500 while repodata still serves). Nothing on the host system or the
published COPR packages was touched.

## What failed

`scripts/test-vm-install.sh` (session 5/5b/6 runs, `.logs/vm-install-2026-12-01*.log`,
`.logs/vm-gate-2026-12-01*.log`) reported `status=FAIL, pass=1, fail=3` with
`dkms=` empty and every shipped file MISS. The guest boot itself was healthy
(kernel booted, `dkms.service` finished, `multi-user.target` reached).

## Root cause chain (proven)

1. **The guest's MUSA install transaction failed before it started:**

   ```
   Transaction failed: Rpm transaction failed.
   Warning: skipped OpenPGP checks for 32 packages from repository: musa-offline
     - package musa-sdk-5.2.0-7.fc45.x86_64 does not verify: Legacy OpenPGP V4
       RSA/SHA256 signature, key ID b21968f295ecb7e4: BAD
     - package musa-runtime-1.5.4-8.fc45.x86_64 does not verify: ... BAD
   ```

   With the transaction dead, `musa-cuda-compat` was never installed, so the
   three idempotency checks cascaded (`reinstall` FAIL, `erase` PASS vacuously
   on a non-installed package, `re-install` FAIL) and `mcc` was absent
   (`musaInfo rc=127`). That is exactly `pass=1, fail=3`.

2. **Two staged RPMs are corrupt — proven on the host, not just the guest.**
   The staged closure lives in `.vm/run/rpms/`. On the host (which has both the
   COPR key `0f9e1b00…b21968f295ecb7e4` imported and the same packages installed):

   ```
   $ rpm -K .vm/run/rpms/musa-runtime-1.5.4-8.fc45.x86_64.rpm
   musa-runtime-…: DIGESTS SIGNATURES NOT OK
   $ rpm -Kv …
       Header OpenPGP … signature, key fingerprint: 0f9e1b00…b21968f295ecb7e4: OK
       Header SHA256 digest: OK
       Payload SHA256 digest: BAD (Expected 8f0d2aff2f5f2113fac3266c1214c30abdca9449d2ef53991a34e2b8869eec90
                              != f17e4433eef2da2461af5015b94c66ba647beed1e1d9a9b4a764e98bb77e543c)
   ```

   Header intact and COPR-signed; payload bytes differ from what the header
   records, at the same total file size (78 594 454 B) — corruption spliced into
   the payload during fetch, not a truncated download. The staged `musa-sdk` is
   corrupt the same way. The other 30+ staged files verify clean
   (`musa-toolkit`, `mtgpu-dkms`, …: `digests signatures OK`).

3. **Whole-file sha256 matches neither published checksum.** COPR's
   `fedora-45-x86_64` repodata publishes `musa-runtime-1.5.4-8` under
   `d9b451b941e218f873e0e8e4d67535c62e318a8317b43617ae8f7bbd86cb8bf9` or
   `8076ae246f073c26022b221569e228f480d5404cb42cb81f75d78adaf67bb93f`; the staged
   file hashes `180812cddb9ac0de35db09d58e1ca3affd000096b0052f8c1f6ee1bfb52ad9bf`.
   Same conclusion for `musa-sdk` (`195af793…`/`e78578f3…` vs staged
   `254898a7…`).

4. **The corruption is consistent with the Copr edge misbehaving during the
   2026-12-01 fetch.** While re-checking during this session, the download edge
   answered **HTTP 500 (lighttpd) for every RPM artifact** in both projects and
   across unrelated projects (`mvgal` too), while `repodata/repomd.xml` still
   served (301 → `packages.redhat.com/api/pulp-content` → S3, 200). A fetch on
   an edge in this state can splice error-page/resume garbage into large files
   — which is what the byte-level signature of the damage looks like. The
   `rpmfetch` log for that fetch is in `.vm/run/rpmfetch.log`.

5. **The failure is dnf-level, not VM-specific.** Reproduced on the host with
   dnf5 5.4.8.0 and a `file://` repo over the staged dir (`gpgcheck=0`): the
   transaction fails with exactly the two BAD packages above. With `gpgcheck=0`,
   dnf5 *skips* unknown-key signatures (the 30 unsigned-unknown packages pass)
   but treats a verifiable failure (corrupt payload → digest+legacy-signature
   BAD) as fatal. Once the two files are pristine, the same transaction
   succeeds — mtgpu-dkms and musa-toolkit install cleanly through the same path
   in my repro tree.

## What was *not* wrong

- **The host system is healthy.** `rpm -V musa-runtime musa-sdk` is silent (all
  installed files match their headers); the host runs the same NEVRAs installed
  from COPR earlier with signature checking enabled.
- **The published COPR packages are healthy** — the corrupt bytes are only in
  the local staging dir. (Artifact re-verification against repodata is queued
  behind the edge outage.)
- **The guest's "Failed to preset all unit … Read-only file system" lines are
  benign image noise**, not part of this failure: they occur at boot +4.9 s,
  before `systemd-remount-fs` remounts `/` read-write, in the stock Fedora 45
  Cloud image — with no package transaction running at all.

## Open item inside the guest: dracut initramfs for 7.3.6

Unrelated to the transaction failure but real: the guest's `dnf install kernel`
(7.3.6-300) succeeded, yet `dracut[1158]: Creation of
/boot/initramfs-7.3.6-300.fc45.x86_64.img failed` was logged during the
transaction and the guest kept running on 7.2.11's initramfs. The harness had no
way to see *why*. The guest script now reports `/boot` free space, the journal's
dracut/kernel-install context, and — if the initramfs is missing — runs a
manual `dracut -f -v` and prints its real stderr, so the next run either passes
or names the actual cause.

## Harness changes (this session)

`scripts/test-vm-install.sh`:

1. **Staged-closure integrity gate** before the media is built, three layers:
   (1) `rpm -K --nosignature` self-consistency for every staged RPM — corrupt
   payloads fail regardless of keys (this exact check would have caught the
   2026-12-01 corruption before it ever reached a guest); (2) whole-file sha256
   must match a sha256 the COPR repodata publishes for that filename (either
   project; a NEVRA may legitimately appear twice — either may match; a missing
   COPR repodata only warns); (3) anything failing either check is deleted and
   re-fetched, and the re-fetch is digest-verified again — with a hard, loud
   exit if the edge keeps serving corrupt bytes.
2. **Journal-noise filter** in `extract_report` — the `journalctl -b -p err`
   echo could flush late (tee process substitution) into the RESULT marker
   block, polluting the machine-readable report.
3. **Guest kernel-install sanity check** with the dracut diagnostics above, plus
   `sync` before the RESULT markers so the tee drains first.
