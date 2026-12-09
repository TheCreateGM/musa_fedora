# MUSA Fedora / MTT S30 audit — 2026-12-09 (kernel 7.3.8 post-reboot verification)

## Scope

Post-reboot acceptance run for the 2026-12-08 IOMMU repair
([root-cause-iommu-loss-2026-12-08](root-cause-iommu-loss-2026-12-08.md)):
the host rebooted into `7.3.8-300.fc45.x86_64` on 2026-12-09 00:00 UTC with
`intel_iommu=on iommu=pt` on the kernel command line, and the full
controlled gate ladder from the 2026-12-07 audit was re-run on real
hardware. One preventive script hardening was made
(`scripts/enable-iommu.sh` / `scripts/disable-iommu.sh` now also keep
`/etc/default/grub` in sync). No driver, firmware, package, or
boot-configuration change was made in this pass; no blacklisting; no
force-push.

## Host

- Fedora Linux 45 Workstation, kernel `7.3.8-300.fc45.x86_64`, x86_64;
  Dell OptiPlex Tower 7010, i5-13500 (20 threads, 7.4 GiB RAM,
  ~2.6 GiB available at audit start)
- Boot: 2026-12-09 00:00 UTC (uptime ~5 h 55 m at audit start);
  `/proc/cmdline` contains `intel_iommu=on iommu=pt`;
  `/sys/kernel/iommu_groups` has 13 groups
- MTT S30 `1ed5:0102` at `01:00.0` bound to `mtgpu` (compute mode);
  `/dev/mtgpu.0`, `/dev/dri/renderD128/129` present;
  `modinfo mtgpu` → build `b0e8209-dirty`, Dual MIT/GPL,
  `/lib/modules/7.3.8-300.fc45.x86_64/extra/mtgpu.ko.xz`
- `dkms status`: `mtgpu/3.1.0` installed for 7.3.6/7.3.7/7.3.8;
  `mvgal/0.7.52` installed for 7.3.6/7.3.7/7.3.8 (7.3.6
  "Original modules exist" line is the known stale-object note)
- Installed stack unchanged: `mtgpu-dkms-3.1.0-21`,
  `mtgpu-firmware-3.1.0-5`, `musa-runtime-1.5.4-8` (+`-va`),
  `musa-sdk-5.2.0-7`, `musa-toolkit-3.1.0-6`,
  `musa-cuda-compat-1.0.0-4`, `mvgal-0.7.52-1`
- `mthreads-gmi 2.0.0 / Driver 3.1.0`: S30 `266MiB(4096MiB), 44C, NO MPC`,
  no processes (before and after the ladder)
- Baseline snapshot:
  `musa-data/host-backups/pre-kernel738-postreboot-verify-20261209-20261209-055622/`
- Boot journal scan (`journalctl -k -b`): no
  `gpu_memory_page_fault`, XID, `FW_PANIC`, `Oops`, `BUG:`, OOM, or
  allocation-failure lines before or after the ladder; only the known
  benign mtgpu init lines and the out-of-tree taint notice

## Verification results (this boot, real hardware)

| Gate | Result |
|---|---|
| `scripts/check-musa-env.sh` | **PASS** (`MUSA_ENV_STATUS: PASS`) |
| `scripts/verify-musa.sh --skip-memcpy` | **15 passed, 0 failed, 2 skipped** — identical to 2026-12-07 |
| `scripts/verify-musa.sh` (full, incl. `muMemcpyTest`) | PASS lanes incl. vendor memcpy self-test, `musart-smoke`, vector-add (1 048 576 floats verified), compute features, Vulkan |
| `tests/cuda-compat/run.sh` | **18 passed, 0 failed, 0 skipped**; CUDA 13 discovery `rc=35 n=-1` clean refusal, no SIGSEGV |
| `scripts/s30-perf.sh` | **PASS (1 skipped)** — best blockDim=1024 at 52.4 GB/s; two-stream overlap 1.14x; no new kernel faults during run |
| `scripts/test-toolchain.sh` | **COMPILE_ONLY_STATUS: PASS** (explicit `mp_10` compile PASS) |
| `scripts/hardware/test-vaapi.sh` | **14 passed, 0 failed, 0 skipped** — H.264 encode round trip on S30 |
| `tests/musa-infer/run.sh` | **PASS** (`MUSA_INFER_TEST: PASS`) |
| `scripts/verify-copr-chroots.sh` | **24 passed, 0 failed** — 8 packages `succeeded` in all five x86_64 chroots (fedora-43/44/45/eln/rawhide), both COPR projects |

This closes the open item from the 2026-12-08 audit: **GPU compute is
now verified on kernel 7.3.8 after reboot**, at parity with the
2026-12-04 (7.3.6) and 2026-12-07 (7.3.7) baselines. The 801 failures
seen pre-reboot on 7.3.8 were the lost-IOMMU-flags configuration defect,
not a driver/kernel regression.

## Script hardening (this pass)

`scripts/enable-iommu.sh` previously edited only the running kernel's
BLS entry; the 2026-12-08 loss happened because the next kernel's BLS
entry is generated from `/etc/default/grub`. The script now also adds
any missing `intel_iommu=on` / `iommu=pt` tokens to
`GRUB_CMDLINE_LINUX` in `/etc/default/grub` (backed up to
`/var/backups/musa-fedora/grub-<timestamp>.bak`, idempotent), and
`scripts/disable-iommu.sh` removes them from both places symmetrically.
Validated with `bash -n`, ShellCheck (clean), and a simulated
`/etc/default/grub` edit (insert + idempotence check). The host's
current `/etc/default/grub` and all four BLS entries already carry the
flags, so no host boot change was needed or made. These scripts are
not shipped in any RPM (checked against `packaging/rpm/SPECS/`), so no
COPR rebuild is required for this change; the published builds remain
green in every chroot per the table above.

## Constraints / not claimed

- Not vendor-qualified Fedora/S30 support. No OpenCL ICD (skipped; the
  historical probe faulted). CUDA compatibility is API/shim mapping;
  CUDA 13 execution refused cleanly (`rc=35`), not supported.
- The VM install gate was not re-run in this pass (~2.6 GiB RAM
  available; the gate's last blockers were the upstream Copr edge
  corruption/outage, mitigated by `scripts/copr-fetch-verified.sh`).
  COPR chroot verification (24/24) and the installed-package ladder
  above are the packaging evidence for this pass.
- Open root-cause item unchanged: deterministic compute page fault
  under memory pressure (2026-12-01 soak without the pressure arm was
  clean; a clean boot scan is not proof of elimination).
- The `mvgal-dkms` `preun` stale-tree sweep candidate noted 2026-12-07
  (package lives outside this repo) is not addressed here.
