# Root cause: MUSA 801 on kernel 7.3.8 — BLS entries lost `intel_iommu=on iommu=pt` (2026-12-08)

## Symptom

On the first boot into `7.3.8-300.fc45.x86_64` (Fedora 45 Workstation, Dell
OptiPlex 7010, i5-13500):

- `lspci`: `01:00.0 MTT S30 [1ed5:0102] — driver in use: mtgpu` ✓
- `/sys/module/mtgpu/initstate = live`, `/dev/mtgpu.0` present,
  `card0 (1ed5:0102) bound to mtgpu`, render node `/dev/dri/renderD129` ✓
- `mthreads-gmi 2.0.0 / Driver 3.1.0`: S30 `262MiB(4096MiB), 44C, no process` ✓
- **All MUSA compute paths failed with 801 `operation not supported`**:
  `musaInfo (1.5.4)`, `muMemcpyTest`, `musart-smoke`
  (`MUSA_GET_DEVICE_COUNT → 801`), `musa-vector-add` (`musaGetDeviceCount → 801`),
  `test-compute.sh`, and the GPU-dependent `tests/cuda-compat/run.sh` gates
  (`vector-add`, `streams`, `fp16`, `driver-api`, musified runs, `cmstream`,
  `EXPORT_TABLE_STATUS`) — while the CUDA-13 clean-refusal gate still passed
  (`rc=35`) and Vulkan via mvgal still enumerated the S30
  (`vendor=0x1ed5 id=0x0102`).
- `verify-musa.sh`: 10 passed, **6 failed**, 1 skipped. The sole driver-layer
  failure was **IOMMU: `no IOMMU groups`**; `/proc/cmdline` was
  `BOOT_IMAGE=…/vmlinuz-7.3.8-300.fc45.x86_64 … rhgb quiet
  console=ttyS0,115200n8` with **no** `intel_iommu=on iommu=pt`.

## Root cause

The MUSA runtime (libmusart 1.5.4) refuses to initialise the S30 unless the
device is guaranteed safe host-memory access — i.e. it requires IOMMU
(`mu-ERR: There is no guarantee that the device has capability to access
system memory please enable IOMMU…` → `muInit ret=801`). On this kernel
`CONFIG_INTEL_IOMMU=y` but `CONFIG_INTEL_IOMMU_DEFAULT_ON` is not set, so the
default boot has no IOMMU groups. The supported configuration since
2026-11-16 has therefore booted with `intel_iommu=on iommu=pt`, delivered via
BLS kernel args added by `scripts/enable-iommu.sh`.

When kernel `7.3.8-300.fc45` was installed, its BLS entry was created from
`/etc/default/grub`'s `GRUB_CMDLINE_LINUX`, which did **not** contain the IOMMU
flags (`GRUB_CMDLINE_LINUX="rhgb quiet console=ttyS0,115200n8"`). The BLS-only
edit on the previous kernels did not propagate to the new entry, so the new
kernel booted without IOMMU and every compute path returned 801. This is a
configuration-propagation failure, not a driver, firmware, or kernel
regression. Corroborating evidence: `modinfo mtgpu` (build `b0e8209-dirty`,
Dual MIT/GPL), the loaded module
(`/lib/modules/7.3.8-300.fc45.x86_64/extra/mtgpu.ko.xz`, DKMS-built),
`mthreads-gmi`, and `vulkan-enumerate` all succeeded — only the paths gated
on IOMMU failed. The kernel journal shows only the long-known benign
`irq:172 affinity has changed` churn; no page-allocation failure, XID,
`BUG:`, `Oops`, or OOM (checked via `pkexec journalctl -k -b`).

## Fix applied (with backup; reversible)

1. Read-only baseline snapshot per `scripts/snapshot-host-state.sh`:
   `musa-data/host-backups/pre-kernel738-iommu-diagnose-20261208-051421/`.
2. `scripts/enable-iommu.sh` (uses `pkexec`/`grubby --update-kernel --args`)
   added `intel_iommu=on iommu=pt` to the
   `7.3.8-300.fc45.x86_64` BLS entry and backed up the entries to
   `/var/backups/musa-fedora/bls-20261208-051436/`. After:
   `args="ro rootflags=subvol=root rhgb quiet console=ttyS0,115200n8
   $tuned_params intel_iommu=on iommu=pt"`.
3. Root-cause hardening so the next kernel install cannot re-drop the flags:
   `GRUB_CMDLINE_LINUX` in `/etc/default/grub` was updated (backup at
   `/var/backups/musa-fedora/grub-20261208-051436.bak`) to
   `GRUB_CMDLINE_LINUX="rhgb quiet intel_iommu=on iommu=pt
   console=ttyS0,115200n8"` and `grub2-mkconfig -o /boot/grub2/grub.cfg`
   regenerated. The IOMMU args were also added to the
   `7.3.6` and `7.3.7` BLS entries via `grubby` (verified: exactly one
   occurrence per entry, including rescue).
4. No driver, firmware, display-stack, or package change. No blacklisting;
   the device remained bound throughout.

## Verification (pre-reboot vs post-reboot)

- Pre-reboot (this session): `scripts/check-musa-env.sh` → `MUSA_ENV_STATUS:
  PASS`; `scripts/verify-copr-chroots.sh` → **24 passed, 0 failed** (8
  packages `succeeded` in all five x86_64 chroots: fedora-43/44/45/eln/rawhide,
  both `axogm/musa-fedora` and `axogm/musa-mtt-s30`).
- Pre-reboot GPU gates report 801 exactly as expected (IOPMU not yet active):
  `verify-musa.sh --skip-memcpy` behaviour on this diagnostic subset and
  `tests/cuda-compat/run.sh` (`CUDA_COMPAT_STATUS: FAIL` with
  `10 passed, 8 failed`, all failures `801/no device`). These are the
  reproduce-half of the diagnosis, not new failures.
- Post-reboot acceptance (must still be run): reboot → confirm
  `/proc/cmdline` and `ls /sys/kernel/iommu_groups`, then
  `scripts/verify-musa.sh`, `scripts/s30-perf.sh`,
  `tests/cuda-compat/run.sh`, `scripts/test-toolchain.sh`,
  `scripts/hardware/test-vaapi.sh`, and `tests/musa-infer/run.sh` per the
  2026-12-07 audit ladder. The fix is not claimed working on hardware until
  that ladder passes after reboot.

## Follow-ups

- Any future `scripts/enable-iommu.sh` extension should update
  `/etc/default/grub` in the same step (step 3 above was manual) so the two
  sources of kernel args cannot drift apart again.
- `docs/copr-outage-report-draft-2026-12-01.md`'s third-edge-failure append
  and the `test-vm-install.sh` resumable-sync work (committed in this change)
  remain the Copr edge mitigation.
- Open item unchanged: deterministic compute page fault under memory pressure
  (see `docs/live-host-audit-2026-12-07.md`); a clean boot scan is not proof
  of elimination.

## Evidence

- Pre-fix logs: `scripts/verify-musa.sh` output (10 passed, 6 failed, 1
  skipped) captured this session; `lspci -nnk`, `modinfo mtgpu`,
  `mthreads-gmi` output, `pkexec journalctl -k -b` (affinity churn only).
- Post-fix BLS state: `pkexec grubby --info=ALL` and
  `/boot/loader/entries/*.conf` `options` lines for all four entries.
- Backups: `musa-data/host-backups/pre-kernel738-iommu-diagnose-20261208-051421/`,
  `/var/backups/musa-fedora/bls-20261208-051436/`,
  `/var/backups/musa-fedora/grub-20261208-051436.bak`.
