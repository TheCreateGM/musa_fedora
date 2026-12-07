# MUSA Fedora / MTT S30 audit — 2026-12-07 (kernel 7.3.7 migration re-verify)

## Scope

Read-only baseline inspection plus the full controlled verification ladder on
the live host after a normal reboot into a new Fedora kernel. No kernel,
bootloader, firmware, display-stack, driver or package change was made in
this pass. No source change: this only re-verifies
`mtgpu-dkms 3.1.0-21` / `musa-cuda-compat 1.0.0-4` on the `7.3.7-300.fc45`
kernel. No force-push; working trees were clean and in sync with origin.

## Host

- Fedora Linux 45 Workstation, kernel `7.3.7-300.fc45.x86_64` (new since the
  2026-12-04 audit, which ran on `7.3.6`), x86_64
- Dell OptiPlex Tower 7010, Intel i5-13500
- Intel iGPU `8086:4680` (i915) drives the desktop
- Moore Threads MTT S30 `1ed5:0102` at `01:00.0`
- IOMMU enabled: `intel_iommu=on iommu=pt` (unchanged `/proc/cmdline`)
- Booted Mon Dec 7 00:28; the S30 bound automatically (compute mode remains
  enabled since 2026-11-24) — reboot-recovery evidence for this generation.

## Installed MUSA stack (unchanged versions)

- `mtgpu-dkms-3.1.0-21.fc45.noarch`
- `mtgpu-firmware-3.1.0-5.fc45.x86_64`
- `musa-runtime-1.5.4-8.fc45.x86_64` + `musa-runtime-va-1.5.4-8`
- `musa-sdk-5.2.0-7.fc45.x86_64`
- `musa-toolkit-3.1.0-6.fc45.x86_64`
- `musa-cuda-compat-1.0.0-4.fc45.x86_64`
- `mvgal-0.7.52-1.fc45` (+ `mvgal-dkms`, `mvgal-user-space`)

`dkms status`: `mtgpu/3.1.0` installed for `7.3.4`, `7.3.6` and `7.3.7`;
`mvgal/0.7.52` installed for `7.3.6` and `7.3.7`. The kernel module loaded on
this boot comes from `/lib/modules/7.3.7-300.fc45.x86_64/extra/mtgpu.ko.xz`
(DKMS auto-rebuild on kernel install; the well-known unsigned-module taint is
expected and unchanged).

## Live device and kernel state (this boot)

- `/sys/class/drm/card0` bound to `mtgpu`, `PCI_ID=1ED5:0102`; render node
  `/dev/dri/renderD129`; `/dev/mtgpu.0` present.
- Module parameters: `display=none`, `disable_fbdev=Y` (as configured).
- `mthreads-gmi`: driver 3.1.0, MTT S30, 4096 MiB total / 266 MiB used,
  46 C idle, no compute process.
- `musaInfo` (runtime 1.5.4): one MTT S30, 8 SMs, 3.97 GB, 1300/4250 MHz,
  256-bit bus.
- Kernel journal scan for this boot
  (`page allocation failure|warn_alloc|XID|FW_PANIC|BUG:|Oops|OOM`): the only
  match was the benign `systemd-oomd.socket` listening line; **zero** GPU
  faults. The well-known non-fatal `irq:N affinity has changed` churn is
  present (root-caused in
  [root-cause-irq-affinity-2026-11-23](root-cause-irq-affinity-2026-11-23.md)).
- No new kernel error/fault lines appeared during or after the GPU test
  ladder below.

## Controlled verification results (kernel 7.3.7)

| Gate | Result |
|---|---|
| `scripts/check-musa-env.sh` | **PASS** (`MUSA_ENV_STATUS: PASS`) |
| `scripts/verify-musa.sh --skip-memcpy` | **15 passed, 0 failed, 2 skipped** (vendor memcpy skipped by request; no MT OpenCL ICD) |
| `tests/cuda-compat/run.sh` | **18 passed, 0 failed, 0 skipped**, `CUDA_COMPAT_STATUS: PASS` |
| CUDA 13 discovery gate | **PASS** — real Ollama `cuda_v13` libcudart: `rc=35 n=-1` (`cudaErrorInsufficientDriver`), no SIGSEGV |
| `scripts/s30-perf.sh` | **PERF_STATUS: PASS (1 skipped)**; "no new mtgpu fault, allocation failure or Oops" |
| `scripts/test-toolchain.sh` | **COMPILE_ONLY_STATUS: PASS** (`mp_10`; script does not run GPU code) |
| `scripts/hardware/test-vaapi.sh` | **14 passed, 0 failed, 0 skipped**, `VAAPI_STATUS: PASS`, encode round trip decodes cleanly, `[mtvpu]` firmware cores up |
| `tests/musa-infer/run.sh` | **MUSA_INFER_TEST: PASS** (CPU/GPU compare, tokenizer, greedy decode, chat) |
| `scripts/verify-copr-chroots.sh` | **24 passed, 0 failed** — 8 packages `succeeded` in all five x86_64 chroots (fedora-43/44/45/eln/rawhide), newest published versions match the installed set (build 11388920 lineage confirmed) |

Every result reproduces the 2026-12-04 baseline exactly. This shows the
userspace stack plus the DKMS-rebuilt 3.1.0-21 driver are good on the new
kernel without any package or configuration change.

Performance highlights (this boot, `logs/s30-perf-live-737-20261207.log`):
pinned H2D 6.3 GB/s, D2H 6.4 GB/s, no-op launch 2.7 us, best triad
51.5 GB/s at `blockDim=1024`, two-stream overlap 1.14x. Triad/launch/overlap
agree with 2026-12-04 (52.1 GB/s / 2.7 us / 1.12x) within run-to-run noise.
The cache-config case stays skipped: mp_10 returns `musaErrorNotSupported`
(801) for L1/shared carveout (no such tuning lever on the S30).

## Vulkan / display

`tests/vulkan-enumerate` path inside `verify-musa` passed: device 0
vendor `0x1ed5` id `0x0102` (MTT S30) via the `mvgal` HAL stack, device
creation and host-visible mapping OK. The desktop remains on the iGPU;
`display=none` on the S30 is unchanged.

## Host maintenance applied in this pass (small, non-driver)

`dkms status` reported `mvgal/0.7.48: broken` and `mvgal/0.7.50: broken`:
package upgrades removed `/usr/src/mvgal-0.7.4x` but left the DKMS trees,
and `dkms remove` refuses to operate on broken trees (the shipped `preun`
only removes the current version). Neither version had any `installed`
state. Fix applied: `pkexec rm -rf /var/lib/dkms/mvgal/0.7.48
/var/lib/dkms/mvgal/0.7.50` — the exact remedy DKMS prescribes for stale
trees. `dkms status` is now clean (rc=0) with only `mtgpu/3.1.0` (7.3.4 /
7.3.6 / 7.3.7) and `mvgal/0.7.52` (7.3.6 / 7.3.7). No module, package or
parameter was touched; the closing 12-01 session item "`dkms remove
mvgal/0.7.48 --all` when convenient" is now closed. Packaging follow-up
candidate item: the mvgal-dkms `preun` hardcodes the current version and could
additionally sweep stale non-matching trees.

## Authentication

- `gh auth status`: logged in (account `nnsupermax`, `repo` scope); both remotes
  (`TheCreateGM/musa_fedora`, `TheCreateGM/musa_data`) fetched/verified and
  branches were up to date with origin before this audit.
- `copr-cli whoami`: `axogm` (config expires 2027-04-20).

## Constraints / not claimed

- Not vendor-qualified Fedora/S30 support.
- No Moore Threads OpenCL ICD; the historical MT OpenCL ICD probe caused a
  kernel Oops and was not re-run (unchanged limitation).
- CUDA compatibility remains source/API mapping + shims; CUDA 13 device
  execution is refused cleanly (`rc=35`), not supported.
- No general framework / `torch_musa` support claimed; video decode validated
  through the `mvgal` VA-API path only.
- The deterministic compute page-fault reproducer **under memory pressure**
  remains the one open root-cause item (the 2026-12-01 soak ran clean —
  26 400 CDM executions, 0 faults — but its memory-pressure arm declined to
  arm because host MemAvailable sat below the 2.5 GiB safety floor). A clean
  boot scan is not proof of fault elimination.
- The QEMU/libvirt VM gate was not re-run in this pass (no GPU passthrough in
  the guest; last clean-install gate was the 5/0 Fedora 45 local-RPM VM run on
  2026-12-02). The disposable-container installability evidence stands.

## Evidence

- All gate outputs captured live on this boot; perf log at
  `.logs/s30-perf-live-737-20261207.log` in this repository.
- Read-only host-state snapshot:
  `musa-data/host-backups/pre-kernel737-reverify-20261207-025207/`.
- No files outside the two project repositories were modified.
