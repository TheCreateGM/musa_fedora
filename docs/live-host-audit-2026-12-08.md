# MUSA Fedora / MTT S30 audit — 2026-12-08 (kernel 7.3.8 first boot)

## Scope

Baseline inspection + diagnosis of the first boot into
`7.3.8-300.fc45.x86_64` on the existing MUSA stack, followed by the minimal
boot-configuration repair and full non-GPU packaging verification. No
driver, firmware, display-stack, or package change; no blacklisting. No
force-push. One commit pushed to `TheCreateGM/musa_fedora` (`e58cb5d`).

## Host (unchanged from 2026-12-07 except kernel)

- Fedora Linux 45 Workstation, kernel `7.3.8-300.fc45.x86_64` (new since the
  2026-12-07 audit which ran on `7.3.7`), x86_64; Dell OptiPlex Tower 7010,
  i5-13500 (20 threads, 7.4 GiB RAM; this audit ran with ~1.0 GiB available,
  3 GiB swap in use)
- Intel iGPU `8086:4680` (i915) `card1` drives the desktop; MTT S30
  `1ed5:0102` at `01:00.0` is `card0` bound to `mtgpu` (compute mode)
- `dkms status`: `mtgpu/3.1.0` installed for 7.3.6/7.3.7/**7.3.8**;
  `mvgal/0.7.52` installed for 7.3.6/7.3.7/7.3.8 (the `7.3.6`
  "Original modules exist" line is the known stale-object note, unchanged)

## Installed stack (verified)

- `mtgpu-dkms-3.1.0-21`, `mtgpu-firmware-3.1.0-5`, `musa-runtime-1.5.4-8`
  (+`-va`), `musa-sdk-5.2.0-7`, `musa-toolkit-3.1.0-6`,
  `musa-cuda-compat-1.0.0-4`, `mvgal-0.7.52-1`
  (`/usr/local/musa` = 1.5.4 runtime; `/usr/local/musa-5.2` = 5.2 SDK/compiler)
- Driver: `modinfo mtgpu` → build `b0e8209-dirty`, Dual MIT/GPL, firmware
  set under `/usr/lib/firmware/mthreads/` (`mtfw-gen1/2/3.bin`,
  `mtvpu-00/01/02-1.0.bin`, `musa.fw.*`); module file
  `/lib/modules/7.3.8-300.fc45.x86_64/extra/mtgpu.ko.xz`
- Devices: `/dev/mtgpu.0`, `/dev/dri/renderD128/129`,
  `/sys/class/drm/card0 (1ed5:0102) → mtgpu`
- `mthreads-gmi 2.0.0 / Driver 3.1.0`: S30 `262MiB(4096MiB), 44C, NO MPC`,
  no processes
- Git remotes in sync at start (`aac9bd0`); `gh auth` = `nnsupermax`
  (`repo` scope); `copr-cli` = `axogm` (expires 2027-04-20)
- Kernel journal (`pkexec journalctl -k -b`): only known non-fatal
  `irq:172 affinity has changed` churn; no page-allocation failure, XID,
  `FW_PANIC`, `BUG:`, `Oops`, or OOM. Unrelated `iwlwifi` + `evm` lines
  noted, untouched

## Finding: IOMMU flags lost on the new kernel (root cause)

`scripts/verify-musa.sh` on this boot: **10 passed, 6 failed, 1 skipped**.
Every failure is a compute path returning **801 `operation not supported`**
(`musaInfo`, `muMemcpyTest`, `musart-smoke`, `musa-vector-add`,
`test-compute.sh`); Vulkan (`mvgal`) still enumerates the S30 and the CUDA-13
clean-refusal gate still passes (`rc=35`). The single driver-layer failure
identifies the cause: **no IOMMU groups**; `/proc/cmdline` lacks
`intel_iommu=on iommu=pt`. The BLS entry for `7.3.8` was generated from
`/etc/default/grub` (`GRUB_CMDLINE_LINUX` without the IOMMU flags), so the
BLS-only repair on older kernels did not carry over. This is a
boot-configuration propagation defect. Details (symptom → cause → evidence):
[docs/root-cause-iommu-loss-2026-12-08.md](root-cause-iommu-loss-2026-12-08.md).

## Repair applied (backed up, reversible)

- Snapshots: `musa-data/host-backups/pre-kernel738-iommu-diagnose-20261208-051421/`
  and `pre-kernel738-iommu-fix-applied-20261208-051905/`
- `pkexec ./scripts/enable-iommu.sh` → BLS args for `7.3.8` now end
  `… $tuned_params intel_iommu=on iommu=pt` (entries backed up to
  `/var/backups/musa-fedora/bls-20261208-051436/`)
- `/etc/default/grub` hardened (backup
  `/var/backups/musa-fedora/grub-20261208-051436.bak`) to
  `GRUB_CMDLINE_LINUX="rhgb quiet intel_iommu=on iommu=pt console=ttyS0,115200n8"`
  + `grub2-mkconfig`; `intel_iommu=on iommu=pt` also added to the `7.3.6` /
  `7.3.7` / rescue BLS entries (verified: exactly one occurrence each).
  Revert: `scripts/disable-iommu.sh` and restore from the BLS backup.

## Verification results

| Gate | Result (this boot, pre-reboot) |
|---|---|
| `scripts/check-musa-env.sh` | **PASS** (`MUSA_ENV_STATUS: PASS`) |
| `scripts/verify-musa.sh` | 10 passed, **6 failed**, 1 skipped — all 801/IOMMU; 801 is the reproduced fault, not a new regression |
| `scripts/verify-copr-chroots.sh` | **24 passed, 0 failed** — 8 packages `succeeded` in all five x86_64 chroots (fedora-43/44/45/eln/rawhide), both COPR projects; newest published versions match installed set |
| `tests/cuda-compat/run.sh` | `10 passed, 8 failed` — all GPU-dependent lanes `801/no device`; CUDA-13 refusal (`rc=35`) and ABI audit lanes pass (proves the env guard, not a shim break) |
| `scripts/test-container-install.sh` | FAIL at dependency resolution (only `musa-cuda-compat` staged in `packaging/rpm/local-build/RPMS`; its `musa-runtime`/`musa-sdk` deps absent) — staging artifact, not a COPR/packaging defect; COPR repodata proof above stands |
| `copr-cli` (both projects) | `succeeded` everywhere; latest builds `11419389/11419390` (mtgpu-dkms 3.1.0-21), `11419912/11419914` (cuda-compat 1.0.0-4) |

Packaging: build artifacts and spec SRPMs are present under
`packaging/rpm/{SPECS,SOURCES}` (6 specs: mtgpu-dkms, mtgpu-firmware,
musa-runtime, musa-sdk, musa-toolkit, musa-cuda-compat). No new COPR build
was triggered: there is no spec/source change requiring one, and the latest
published builds are green in every chroot; a rebuild would only re-prove the
same closure at full cost.

## Commits & pushes

- `e58cb5d` (`fix(boot): restore IOMMU kernel args lost on 7.3.8 install;
  copr resumable fetch`): commits the previously-uncommitted outage
  appendix + `test-vm-install.sh` resumable-sync work + new
  `scripts/copr-fetch-verified.sh` + the IOMMU root-cause doc. Pushed to
  `https://github.com/TheCreateGM/musa_fedora.git` (`main`).
- `musa-data` working tree clean (snapshots are git-ignored); nothing new
  to push to `TheCreateGM/musa_data.git`.

## Constraints / not claimed

- **GPU compute is NOT verified on 7.3.8 yet**: it requires a reboot to
  pick up the IOMMU args, which this audit did not perform. After reboot,
  re-run the 2026-12-07 ladder (`verify-musa.sh`, `s30-perf.sh`,
  `tests/cuda-compat/run.sh`, `test-toolchain.sh`, VA-API, `musa-infer`) and
  only then claim 7.3.8 compute parity.
- Not vendor-qualified Fedora/S30 support. No OpenCL ICD (skipped; the
  historical probe faulted). CUDA compatibility is API/shim mapping; CUDA 13
  execution refused cleanly, not supported.
- Open root-cause item unchanged: deterministic compute page fault under
  memory pressure (soak without pressure arm was clean).
- The `mvgal-dkms` `preun` stale-tree sweep candidate noted 2026-12-07
  (package lives outside this repo) is not addressed here.
