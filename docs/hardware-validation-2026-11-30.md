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

## Phase 2 — controlled reboot test (PENDING, appended below after the boot)

The module cannot be replaced in memory: the project does not rmmod or
unbind/rebind the S30 (the vendor core oopses on reload,
[root-cause-rebind](root-cause-rebind-2026-11-16.md)). The one-shot
`musa-boot-verify.service` runs the full gate at the next boot; its result
is appended below.

## Post-reboot evidence

(To be filled in with actual boot results; see
`/var/log/musa-fedora/compute-mode-boot-latest.log` for the machine record.)
