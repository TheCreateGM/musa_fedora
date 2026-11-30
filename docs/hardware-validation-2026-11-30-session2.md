# Hardware validation — 2026-11-30 (session 2)

Date: 2026-11-30, 06:28–07:4x UTC. Host: Fedora 45 Workstation, kernel
`7.3.6-300.fc45.x86_64`, x86_64, 20 CPUs, 7 GiB RAM, Intel i5-13500, Intel
UHD 770 + **Moore Threads MTT S30** (`1ed5:0102`) at `0000:01:00.0`.

Everything below was produced on the physical S30. No figure is extrapolated.

## Baseline re-inspection

* OS: Fedora Linux 45 (Workstation), kernel `7.3.6-300.fc45.x86_64`.
* GPU: `01:00.0 VGA compatible controller: Moore Threads Technology Co.,Ltd
  MTT S30 [1ed5:0102]`, driver `mtgpu` in use; audio function `1ed5:01ff`.
* Driver: `mtgpu` out-of-tree module, `MTGPU Driver Version: b0e8209-dirty`,
  from `mtgpu-dkms-3.1.0-20.fc45` (vermagic matches the running kernel).
* Firmware present: `/usr/lib/firmware/mthreads/musa.fw.{1.0.0.0,1.1.0.0,
  1.1.1.0,2.0.0.0}` and `musa.sh.1.0.0.0`.
* Installed stack: `musa-runtime-1.5.4-8`, `musa-runtime-va-1.5.4-8`,
  `musa-sdk-5.2.0-7`, `musa-toolkit-3.1.0-6`, `mtgpu-firmware-3.1.0-5`,
  `mtgpu-dkms-3.1.0-20`, `musa-cuda-compat-1.0.0-3`, plus
  `mvgal{,-dkms,-user-space}-0.7.50`.
* Authentication: `gh auth status` → logged in as `nnsupermax` with
  `repo`/`workflow`/`read:org`/`gist` scopes; COPR API token present
  (`copr-cli` 2.9, project `axogm/musa-fedora` and `axogm/musa-mtt-s30`).
* `pkexec` works non-interactively on this host, so every privileged step in
  this session used it.

## The outstanding boot gate is closed

The 2026-11-30 morning boot still ran the *pre-fix* gate script and reported
`17 passed, 1 failed, 1 warning` (the `graphical.target` self-block plus the
`grep -q`/SIGPIPE false warning). The corrected script was therefore run
under **real systemd** in this session, by starting the installed one-shot
unit directly:

```text
$ pkexec systemctl start musa-boot-verify.service
$ journalctl -u musa-boot-verify.service -b --no-pager
06:30:32Z   [ OK ] mtgpu loaded automatically (initstate=live)
06:30:32Z   [ OK ] S30 1ed5:0102 present on the PCI bus
06:30:32Z   [ OK ] 0000:01:00.0 bound to driver 'mtgpu'
06:30:32Z   [ OK ] /dev/mtgpu.0 present
06:30:32Z   [ OK ] mtgpu render node: /dev/dri/renderD129
06:30:32Z   [ OK ] gdm is active
06:30:32Z   [ OK ] graphical.target is active
06:30:32Z   [ OK ] gnome-shell running (2 process(es))
06:30:32Z   [ OK ] modprobe carries no blacklist for mtgpu
06:30:32Z   [ OK ] no /etc/modprobe.d file blacklists mtgpu
06:30:32Z   [ OK ] 90-mtgpu-headless.conf present
06:30:33Z   [ OK ] no mtgpu BUG/Oops/NULL-dereference in the kernel log this boot
06:30:33Z   [ OK ] no 'Invalid cmd_type' entry this boot
06:30:33Z   [ OK ] driver captured the real root at module init
06:30:33Z   [ OK ] no 'Failed to create directory: /var/log/mtgpu' and no 'xid_record file create fd failed' this boot
06:30:33Z   [ OK ] event_report per-device directory present: /var/log/mtgpu/event_report/0b336cab-...
06:30:33Z   [ OK ] XID record file present: .../xid_records
06:30:33Z   [ OK ] musaInfo detected the MTT S30
06:30:36Z   [ OK ] verify-musa.sh reported success
06:30:36Z   passed: 19   failed: 0   warnings: 0
06:30:36Z   RESULT: PASS — MUSA compute mode survived the reboot
```

Evidence file: `/var/log/musa-fedora/compute-mode-boot-20261130T063032Z.log`
(copied to `compute-mode-boot-latest.log`). The unit removed itself after the
run, as designed for a one-shot.

## Full gate battery on this boot

| Gate | Result |
|---|---|
| `scripts/verify-musa.sh --skip-memcpy` | **15 passed, 0 failed, 2 skipped** |
| `tests/cuda-compat/run.sh` | **17 passed, 0 failed, 0 skipped** (`CUDA_COMPAT_STATUS: PASS`) |
| `tests/musa-infer/run.sh` | **PASS** (compare, prompt ids, top-1, greedy text, chat template) |
| `scripts/s30-perf.sh` | **PERF_STATUS: PASS** (1 skipped: cache carveout unsupported on `mp_10`) |
| `scripts/hardware/test-vaapi.sh` | **14 passed, 0 failed** (H.264 encode round trip) |
| `scripts/verify-copr-chroots.sh` | **24/24** — all eight packages present, current and `state=succeeded` in all five chroots (f43/f44/f45/rawhide/eln) of both COPR projects |

## New work: 1.99× faster LLM inference on the S30

The Q8_0 GEMV kernel in `apps/musa-infer/musa_backend.cu` was rewritten and is
documented in full in
[s30-gemv-optimization.md](s30-gemv-optimization.md).

| Measurement | Before | After |
|---|---|---|
| TinyLlama-1.1B Q8_0 generation | 12.40 tok/s | **24.68 tok/s** |
| Prompt processing | 12.42 tok/s | **25.14 tok/s** |
| GEMV 5 632 × 2 048 | 0.7764 ms (14.9 GB/s) | **0.4063 ms (28.4 GB/s)** |

Correctness after the change:

```text
MUSA_INFER_COMPARE: steps=10 values=320000 max_abs=8.87513e-05 mean_abs=5.98349e-06 top1_same=10/10
MUSA_INFER_COMPARE_STATUS: PASS
```

and `tests/musa-infer/run.sh` passes with the byte-identical greedy
continuation and chat answer.

New repository artifacts:

* `tests/musa-infer/gemv-bench.mu` — legacy vs vectorized GEMV plus a pure
  streaming-read roofline, with the vector kernel checked against both the
  legacy kernel and an independent host reference.
* `tests/musa-infer/gemv-bench.sh` — build + run + checks; prints
  `GEMV_BENCH_STATUS: PASS` and exits non-zero on any disagreement.

Measured facts that were established in this session and are now part of the
project's knowledge:

* The S30's hardware warp is **128 lanes** and `__shfl_down_sync` is
  **32-lane segmented** (measured with distinct lane values, not assumed).
* `__MUSA_ARCH__` is **100** for `mp_10`; the SDK's tensor-core MMA
  intrinsics (`crt/mma.h`) require `>= 800` and are therefore **not**
  reachable on this GPU, while `__dp4a` (`mp_ext_61_intrinsics.h`) is enabled
  at `>= 100` but cannot be used against fp32 activations.
* The device's usable streaming-read bandwidth is **54.6–58.6 GB/s** from
  64 MiB up to 2 GiB (not the 272 GB/s theoretical figure); the GEMV now runs
  at ~50 % of it.
* Host-side kernel launch cost on this host is **~7.4 µs** and is independent
  of the number of live device allocations.

Negative results (measured, documented, not shipped): register-blocking the
GEMV over 2 or 4 rows per lane is **2× slower** (12.5–13.8 GB/s) because the
extra live registers spill; fp32 block scales make no measurable difference
once the launch geometry is correct.

An intermediate benchmark figure (55–60 GB/s for the vectorized kernel) was
**wrong** — the benchmark launched half the required blocks, so it computed
half the rows. The error was found by cross-checking the benchmark against the
application, the grid was corrected, and the benchmark now fails loudly if the
two kernels ever disagree.

## What is still open

* The GEMV reaches ~50 % of the measured read roofline; the remaining gap
  needs a different activation layout or a compiler that can keep blocked
  registers in hardware.
* Moore Threads OpenCL remains absent (the only ICDs are MVGAL, which
  currently exposes the Intel device, and Intel's own); no OpenCL compute
  path is claimed for the S30.
* `mthreads-gmi` reports the S30 (`0% 262MiB(4096MiB)`) in this session; the
  earlier `EINVAL` failure documented on 2026-11-24 did not reproduce.
* `scripts/test-container-install.sh` (disposable Fedora 45 container with the
  S30 passed through) was not re-run in this session; the last run is the
  13/0 record from 2026-11-26.
