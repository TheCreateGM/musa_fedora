# Hardware validation — 2026-11-30 (mtgpu-dkms 3.1.0-20, mt-root-path)

Host: Fedora Linux 45 Workstation, kernel `7.3.6-300.fc45.x86_64`, Moore
Threads MTT S30 (`0000:01:00.0`, PCI `1ed5:0102`), MUSA runtime 1.5.4-8,
musa-sdk 5.2.0-7, musa-cuda-compat 1.0.0-3.

Purpose: close out the vendor XID record-file fix. `mtgpu-dkms` 3.1.0-19
(LOOKUP_CREATE + dracut bind-mount) **did not** fix it on this host — see
[root-cause](root-cause-mtgpu-xid-initramfs-2026-11-27.md). 3.1.0-20 adds the
in-driver root capture (`mt-root-path`).

## Phase 1 — static evidence (before the controlled reboot)

### Module build and install

* Isolated build of `src/` + `driver-s30-3.1.0/` with `mt-root-path` on
  kernel 7.3.6: `BUILD_STATUS: SUCCESS`
  (`musa-data/research/builds/mtgpu-7.3.6-300.fc45.x86_64-uQ7i1r/build.log`,
  vermagic verified, S30 PCI alias verified, vendor core hash pinned).
* `packaging/rpm/SOURCES/mtgpu-dkms-3.1.0.tar.gz` regenerated with
  `create-sources.sh`: contains `src/common/mt-root-path.c`,
  `inc/common/mt-root-path.h`; vendor core sha256 still
  `d0fdaceab37bce7387d376f8a87a2e9dbf210eeccf4f4f7c67f8dee83f4e8200`.
* `mtgpu-dkms-3.1.0-20.fc45.noarch.rpm` built locally
  (`packaging/rpm/local-build20/`), `rpm -K --nosignature`: digests OK.
* Installed with `pkexec dnf install` (upgrade 19 → 20). The DKMS `%post`
  rebuilt and reinstalled the module for the running kernel
  (`Installing /lib/modules/7.3.6-300.fc45.x86_64/extra/mtgpu.ko.xz`).
* On-disk module verified: `mt_root_path_init` symbol present
  (`xz -dc mtgpu.ko.xz | nm`); signed by the DKMS MOK as before.
* Rollback material kept:
  `/var/backups/musa-fedora/mtgpu-ko-preinstall-20261130-xid20/`
  (previous `mtgpu.ko.xz` + full `/usr/src/mtgpu-3.1.0` tree of -19).

### Probe evidence (already on record)

* `tests/xid-root-probe` (kernel module, self-cleaning, 2026-11-30 this
  kernel): a kworker resolved an absolute mkdir and a `file_open_root()` open
  through a captured real-root fd; both landed on the real btrfs root:
  `XIDROOT mkdir(var/tmp/xidroot-probe): created via root fd (real root)`,
  `XIDROOT kworker: file_open_root OK, wrote 46 bytes`.
* Mechanism proof: `tests/xid-ctx-probe` — kworker `sb_dev=0x4` (initramfs
  nullfs) vs process `sb_dev=0x26` (btrfs).

### Pre-reboot boot-verify dry run (old module still in memory)

`scripts/compute-mode-boot-verify.sh --wait 5` on the 01:47 boot
(`.logs/verify-2026-11-30.log`):

* 16 passed — driver loaded/bound, render node, GDM/GNOME alive, no mtgpu
  kernel fault this boot, packages current, musaInfo detects the S30.
* The new section 6b honestly reports the current boot's defect (old module):
  `[FAIL] XID record directory creation failed this boot` and
  `[WARN] no 'captured real root' line`. This is the expected pre-reboot
  state; the loaded module in memory is still 3.1.0-19 until the reboot.

### Boot verification automation

`musa-boot-verify.service` (one-shot, enabled under `graphical.target.wants`)
runs `scripts/compute-mode-boot-verify.sh --wait 90 --with-suite
--skip-memcpy --systemd` at the next boot and removes itself after writing
the evidence to `/var/log/musa-fedora/compute-mode-boot-latest.log`. The
script gained section 6b (XID record evidence: `captured real root` dmesg
line, absence of `Failed to create directory` / `xid_record file create fd
failed`, `event_report` tree and `xid_records` file state).

## Phase 1b — COPR publication and container install

* `mtgpu-dkms-3.1.0-20.fc45.src.rpm` submitted to COPR:
  * `axogm/musa-fedora` build **11408418** — succeeded (fedora-43/44/45/eln/rawhide x86_64).
  * `axogm/musa-mtt-s30` build **11408426** — succeeded (same five chroots).
* `scripts/verify-copr-chroots.sh` (expected set `mtgpu-dkms:3.1.0-20`):
  **24/24 PASS** — newest published version equals the expected set for all
  8 packages in every enabled chroot of both projects
  (`.logs/copr-chroots-2026-11-30-session2.log`).
* Isolated container install of the -20 set (`RPMDIR=.tmp/rpmstage20`,
  `--skip-memcpy`): **13 passed, 0 failed** — runtime discovery, host-runtime
  API smoke, and the packaged `mcc` 5.2.0 mp_10 vector-add all executed on
  the physical S30 (`.logs/container-install-2026-11-30.log`).

## Phase 2 — controlled reboot (boot 2026-11-30 04:46:03 UTC, `0d86c2ff-0c32-428a-86dd-a8f1c6485552`)

The module cannot be replaced in memory: the project does not rmmod or
unbind/rebind the S30 (the vendor core oopses on reload,
[root-cause-rebind](root-cause-rebind-2026-11-16.md)). The one-shot
`musa-boot-verify.service` ran the full gate at this boot; machine record:
`/var/log/musa-fedora/compute-mode-boot-20261130T044617Z.log`.

### The `mt-root-path` fix works on real hardware

Kernel log, first seconds of the boot (event B below is 3 s after A):

```
04:46:10  MTGPU Driver Version: b0e8209-dirty release build for Desktop
04:46:10  mtgpu: captured real root for workqueue path resolution (sb_dev=0x26)
04:46:10  mtgpu 0000:01:00.0: Matched GPU device id is: 0x0102
```

* **(A)** the line added by `src/common/mt-root-path.c` is printed at module
  init, and `sb_dev=0x26` is the **real btrfs root** (the device the
  process-context probes identified), not the initramfs `rootfs` (`sb_dev=0x4`)
  the vendor kworker used to resolve against. An initramfs-era capture would
  have been refused by that check.
* **(B)** `/var/log/mtgpu/event_report/0b336cab-1977-ccbe-4e9a-a18ef71961cc/
  xid_records` was written **during this boot**: `Modify`/`Change` =
  `2026-11-30 04:46:13`, 32 bytes, header `XID\0` + record count 1 + the
  device UUID. Before the fix the record file was *never opened for writing*.
* The four failure lines that appeared **every** boot before
  (`Failed to create directory: /var/log/mtgpu[, /event_report[, <uuid>]],
  ret = -2` and `xid_record file create fd failed`) are **absent** from the
  1385-line kernel log of this boot.
* No `mtgpu` BUG/Oops/NULL-dereference this boot; `mtgpu` autoloaded and
  bound `0000:01:00.0`, `/dev/mtgpu.0` + `renderD129` present, desktop
  unaffected (GDM at 04:46:18, session at 04:46:20), `musaInfo` detects the
  S30.

*(Evidence note: this btrfs reports near-identical `Birth` times for the
record file and its directory, so btime is not used above; mtime/ctime plus
the absence of the `-ENOENT` journal lines are the load-bearing facts.)*

### The gate reported 17/1/1 — both misses were harness defects

The run ended `passed: 17 failed: 1 warnings: 1` with `[FAIL]
graphical.target is not active within 90s` and `[WARN] no 'captured real
root' line this boot`. Neither reflects the machine: the journal line above
was already 97 s old when the check ran, and `graphical.target` could not
activate until the service's own `WantedBy=multi-user.target` job finished
(which it did, 4 s after the timeout). Root causes, proofs and fixes:
[root-cause-verify-harness-2026-11-30](root-cause-verify-harness-2026-11-30.md)
— (1) `producer | grep -q` under `set -o pipefail` returns 141 on a *match*,
inverting the check (and, for `modprobe -c`/`journalctl`, failing *open* on
the blacklist and `Invalid cmd_type` scans); (2) the `graphical.target` wait
deadlocks against the job running it, so that check never passed in any
systemd run (11-24, 11-26, 11-30).

### Re-verification after the harness fixes (same session, this boot)

| gate | result |
|---|---|
| `compute-mode-boot-verify.sh` live replay | **18 passed, 0 failed, 0 warnings** — 6b now `[ OK ] driver captured the real root at module init` |
| …and again against a stubbed boot state (gdm up, `graphical.target` down, our job in `list-jobs`) | **18 passed, 0 failed, 0 warnings** (self-exclusion branch) |
| `scripts/verify-musa.sh --skip-memcpy` | **15 passed, 0 failed, 2 skipped** (unchanged baseline) |
| `tests/cuda-compat/run.sh` | **17 passed, 0 failed, 0 skipped** |
| `scripts/verify-copr-chroots.sh` | **24 passed, 0 failed** (8 package versions × 5 chroots × both projects; `.logs/copr-chroots-2026-11-30-session3.log`) |
| `scripts/check-musa-env.sh` | **MUSA_ENV_STATUS: PASS** (1.5.4 runtime ahead of the 5.2 SDK dirs) |
| `scripts/s30-perf.sh` | **PERF_STATUS: PASS (1 skipped)** — first perf run with the -20 module loaded: pinned H2D 6.3 / D2H 6.5 GB/s, 2.7 µs/launch over 2000 launches, 52.0 GB/s triad at `blockDim=1024`, 1.14× two-stream overlap, `PreferShared` still `notSupported` (801), **no new mtgpu kernel message** during the run |
| `tests/musa-infer/run.sh` | **MUSA_INFER_TEST: PASS** — TinyLlama-1.1B Q8 CPU-vs-GPU compare, greedy decode and chat template all match on the S30 |
| `scripts/hardware/test-vaapi.sh` | **14 passed, 0 failed, 0 skipped** — `vaInitialize` on the S30, 20 profiles, `h264_vaapi` round trip (425503-byte stream decodes cleanly), no fault in the kernel log |
| isolated container install of the -20 set (Phase 1b) | 13 passed, 0 failed |

No package, kernel, firmware, module or display configuration was changed by
the harness fix — three read-only scripts only.

## Post-reboot evidence

Everything in the table above ran on the 04:46 boot carrying `mtgpu-dkms`
3.1.0-20 — GPU detection, driver init, memory/compute execution, VA encode,
LLM inference, performance and a fault-free kernel log. One clean *systemd*
run of the corrected gate is still outstanding: the one-shot unit is
re-armed (`systemctl status musa-boot-verify.service` shows `enabled`) and its
result at the next reboot is appended here.
