# MUSA Fedora / MTT S30 audit — 2026-12-04

## Scope

Read-only baseline inspection plus controlled verification on the live host.
No kernel, bootloader, firmware, display-stack, driver or package change was
made in this pass. No force-push. The only source change is the new CUDA 13
clean-failure gate in `tests/cuda-compat/run.sh` and its probe source.

## Host

- Fedora Linux 45 Workstation, kernel `7.3.6-300.fc45.x86_64`, x86_64
- Dell OptiPlex Tower 7010, BIOS 1.40.1
- Intel iGPU `8086:4680` (i915) drives the desktop
- Moore Threads MTT S30 `1ed5:0102` + audio `1ed5:01ff`
- IOMMU enabled: `intel_iommu=on iommu=pt`; S30 in its own IOMMU group
- Secure Boot remains disabled (recorded previously, not changed)

## Installed MUSA stack

- `mtgpu-dkms-3.1.0-21.fc45.noarch`
- `mtgpu-firmware-3.1.0-5.fc45.x86_64`
- `musa-runtime-1.5.4-8.fc45.x86_64`
- `musa-runtime-va-1.5.4-8.fc45.x86_64`
- `musa-sdk-5.2.0-7.fc45.x86_64`
- `musa-toolkit-3.1.0-6.fc45.x86_64`
- `musa-cuda-compat-1.0.0-4.fc45.x86_64`

## Live device and kernel state (this boot)

- `lspci` shows the S30 at `01:00.0` bound to `mtgpu`; audio is bound to
  `mtsnd`.
- `mtgpu` is loaded with
  `display=none disable_fbdev=1 mtgpu_drm_major=2`; init state `live`,
  build `b0e8209-dirty`.
- `/dev/mtgpu.0` and the S30 DRM render node `/dev/dri/renderD129` exist.
- `mthreads-gmi`: driver 3.1.0, MTT S30, 4096 MiB, 0% GPU, 44 C, no compute
  process.
- `musaInfo` (runtime 1.5.4): one MTT S30, 8 SMs, warp 128, 3.97 GiB.
- Kernel journal scan for this boot:
  `page allocation failure|warn_alloc|XID|FW_PANIC|BUG:|Oops|OOM`:
  **zero matches**. Only the known non-fatal `irq:N affinity has changed`
  messages are present.

## Controlled verification results

| Gate | Result |
|---|---|
| `scripts/check-musa-env.sh` | **PASS** (1.5.4 runtime first, `mcc` 5.2.0, `musaInfo` links `libmusart.so.1.5`) |
| `scripts/verify-musa.sh --skip-memcpy` | **15 passed, 0 failed, 2 skipped** (vendor memcpy skipped by request; no MT OpenCL ICD) |
| `tests/cuda-compat/run.sh` | **18 passed, 0 failed, 0 skipped**, `CUDA_COMPAT_STATUS: PASS` |
| CUDA 13 discovery gate (new) | **PASS** — real Ollama `cuda_v13` libcudart: `rc=35 n=-1` (`cudaErrorInsufficientDriver`), no SIGSEGV |
| `scripts/s30-perf.sh` | **PERF_STATUS: PASS (1 skipped)**; no new mtgpu fault, allocation failure or Oops |
| `scripts/test-toolchain.sh` | **COMPILE_ONLY_STATUS: PASS** (`mp_10` target; no GPU run in this script) |
| `scripts/hardware/test-vaapi.sh` | **14 passed, 0 failed, 0 skipped**, `VAAPI_STATUS: PASS` |
| `tests/musa-infer/run.sh` | **MUSA_INFER_TEST: PASS** (CPU/GPU compare, tokenizer, greedy decode, chat) |
| `scripts/verify-copr-chroots.sh` | **24 passed, 0 failed** across fedora-43/44/45/eln/rawhide x86_64 |

Performance highlights from this boot: pinned H2D 6.4 GB/s, D2H 6.5 GB/s,
no-op launch 2.7 us, best triad 52.1 GB/s at `blockDim=1024`, two-stream
overlap 1.12x. The cache-config test remains skipped because the mp_10
runtime returns `musaErrorNotSupported` (801) for a shared/L1 carveout.

## CUDA 13 clean-failure gate

CUDA 13's libcudart calls entry 1 of the table returned by
`cuGetExportTable`. MUSA 1.5.4 returns a MUPTI-shaped table (pointers to
accessor structs, not function pointers); before 1.0.0-3 this killed CUDA-13
processes with `SIGSEGV(SEGV_ACCERR)` inside libmusa's `.data`. The shim
now validates the table and returns `CUDA_ERROR_NOT_SUPPORTED` instead of
publishing it.

This pass ran the real client in an isolated process instead of relying only
on the synthetic export-table contract:

```
CUDA13_DISCOVERY: rc=35 n=-1
````

`rc=35` is `cudaErrorInsufficientDriver`: the 1.5.4 driver API is older
than CUDA 13 requires. This is a clean, correct refusal — not a crash — and
CUDA 13 execution is still **not claimed**. The gate is skipped on hosts
without a CUDA 13 libcudart or when `CUDA13_RT` does not point at one.

## COPR / authentication

- `gh auth status`: logged in as `nnsupermax` (keyring, `repo` scope).
- `copr-cli whoami`: `axogm`.
- Both projects' latest package builds report `succeeded` in all five
  enabled chroots; artifact sets and newest published versions match
  (`verify-copr-chroots.sh`, 24/24).
- COPR RPM download edge: the artifact 500/corruption window documented on
  2026-12-01 was not re-tested in this pass.

## Constraints / not claimed

- Not vendor-qualified Fedora/S30 support.
- No Moore Threads OpenCL ICD in the default loader; the archived MT OpenCL
  ICD probe previously caused a kernel Oops and was not repeated.
- CUDA compatibility is source/API mapping plus shims, not CUDA ISA or
  emulation; CUDA 13 device execution is refused cleanly (`rc=35`).
- No display rendering, no hardware video decode, and no general
  framework/`torch_musa` support claimed.
- The deterministic compute page-fault reproducer under memory pressure
  remains open; absence of a fault this boot is not proof of elimination.
- The VM-first clean-install gate requires a libvirt guest image that is not
  present on this host; the disposable-container gate is the available
  isolation substitute.

## Evidence

- Command output captured in this session; no files outside the two project
  repositories were modified.
- The CUDA 13 probe source is
  `tests/cuda-compat/cuda13-discovery.c`.
