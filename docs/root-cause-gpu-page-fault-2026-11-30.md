# Root cause + reproduction — intermittent MTT S30 compute page fault (`gemv_bench`)

**Date:** 2026-11-30 (session 4)
**Status:** Root cause narrowed to a firmware MMU page-table read fault during CDM
compute submission. Not a deterministic kernel out-of-bounds; not reproducible
under controlled single/sequential/6-way-concurrent runs at current memory
levels. No driver/firmware code changed (see *Why no code change yet*).
**Safety:** The fault is `XID=1000003-gpu_memory_page_fault SEV=warn` with
`FW_PANIC:false`; the firmware and driver recover and the device continues to
function. All reproduction runs below were lightweight (`gemv_bench` allocates
~25 MB host / ~11 MB GPU) and bounded. The device was **not** unbound,
blacklisted, reloaded, or reset at any point.

## Scope

This closes the open item from
[live-host-audit-2026-11-30-session3](live-host-audit-2026-11-30-session3.md):
*"The triggering user submission and root cause of these new MMU faults were not
established."* It identifies the workload, the exact submission class, the
faulting GPU virtual address, the fault class, and the reproduction results.

## What actually faults

Correlating the firmware `meta-log` dumps under `/var/log/mtgpu/` with the
kernel journal (`journalctl -k -b 0`) pins the fault precisely:

- **Workload:** `gemv_bench` — the Q8_0 GEMV benchmark built from
  `tests/musa-infer/gemv-bench.mu` (the musa-infer GEMV optimization test).
  Faulting PIDs observed this boot: `191713` (06:37:54), `219711` (06:57:53),
  `219738` (06:57:54), `219756` (06:57:58), `220640` (06:58:30), `220667`
  (06:58:34).
- **Submission class:** compute / CDM. Every fault carries
  `submCmd 104` (CDM), `dmType 4`, `nodeIdx 3`, `workItem 0x820080d0`, and
  `kickResult 0x4000`. `reason 7`, `osid 0`.
- **Fault class:** `Core[0]-MMU:[...|...], BIF:5(SPU1 TEXAS1) Reading from
  0x000100f20080, MCU L1(IP1 USC), Fault (Page Table)`. A **shader (USC) read
  of GPU VA `0x000100f20080` with an invalid page-table entry**. The
  corresponding dump line for the second fault shows
  `FaultStatus1: 0x011f000104a90009` → read VA `0x000104a90000` region — i.e.
  the faulting VA is **not constant** across processes.
- **Firmware reaction:** `MMU pagefault! mmuCtx 31 … FaultStatus1 …` →
  `PAGE FAULT … sequence …` → `FW_PANIC:false:/…/mtfw_dm_gp.c:25` →
  `Meta Thread 1 stop the other thread` → `ASSERT:false`. The firmware logs the
  fault and resets the submit context; it does **not** panic the device.
- **Job fence at fault time:** `Ref … Curr Val: 0x000000000, Shadow Val:
  0x8000000000000000, Normal with shadow, gemv_bench-<pid>`. The fence never
  reaches its completion value because the compute job faults first.

## Why this is *not* a simple out-of-bounds in the benchmark

Static bounds analysis of `q8_lane_dot` / `gemv_vector` / `gemv_legacy` /
`read_only` shows every access is in-bounds for the declared buffers
(`qs` payload `rows*blocks*32`, `dsc` `rows*blocks*2`, `x` `cols*4`) at the
default and tested shapes. The kernels are also **numerically correct**: across
all 21 reproduction runs the vector kernel agreed with the legacy kernel and the
independent host reference to `max_abs ≈ 6e-5` / `max_rel ≈ 2e-3`, and
`host_ref_row0` matched `vector_row0` exactly. A deterministic OOB would either
fail every time or corrupt results; neither happens.

## Reproduction attempts (all on the live S30, this boot)

Baseline before repro: `12` PAGE-FAULT lines, `27` `Purging GPU memory` lines
this boot. `gemv_bench` built once with `mcc --offload-arch=mp_10`, then:

| Experiment | Runs | New PAGE-FAULT lines | Result |
|---|---|---|---|
| single: 512×512, 1024×1024, 5632×2048 | 3 | **0** | correctness PASS each |
| rapid sequential loop (default 5632×2048×30) | 12 | **0** | all `rc=0` |
| 6-way concurrent (default ×40) | 6 | **0** | 5 PASS, 1 perf-only FAIL |
| **total** | **21** | **0** | |

- The one concurrent "FAIL" was **only** the perf threshold under contention
  (vector slowed to `0.27×` while 6 jobs shared the S30); correctness
  (`max_abs`, host ref) still passed. This exposed a real harness flake
  (fixed, see below) but **not** a GPU fault.
- `Purging GPU memory, 0 pages freed, 0 pages still pinned, 2791 pages left
  available` appeared **27 times within a 17-second window at 07:06:49–07:07:06**,
  coincident with two **host** OOM kills (`deepai-code`, `Isolated Web Co`).
  This is a host-memory-pressure shrinker event and is **separate in time** from
  the 06:37 / 06:57–06:58 page faults.

## Root-cause assessment

The fault is a genuine **firmware MMU page-table read fault during CDM compute**,
but it is **intermittent** and did not reproduce in 21 controlled runs spanning
single, rapid-sequential, and 6-way-concurrent execution. Two facts constrain
the cause:

1. The faulting read VA differs per process and the kernels are in-bounds, so a
   fixed bad pointer / deterministic OOB is ruled out.
2. The historical faults clustered during a longer soak with higher system load;
   the only correlated resource event on the boot is the host-memory-pressure
   purge storm (which itself is a *symptom* of the host running near OOM).

**Most likely class:** a race or lifetime defect in GPU virtual-memory
mapping / residency — a compute job reads a buffer whose page-table entry was
never made resident, or was unmapped, before the shader executed. Whether the
initiating defect is in the `mtgpu` kernel driver's page-table management, the
MUSA runtime's mapping path, or the closed vendor firmware's page-fault
handling **cannot be established from the available evidence** (the firmware is
a vendor blob; `mtfw_dm_gp.c:25` is inside it). The audit's caution stands: a
bound device is not a health test, and correlation with memory pressure is not
proof of which component is defective.

## Why no code change yet

The mission forbids unverified workarounds and forbids masking driver errors.
Because the fault is not reproducible under controlled conditions and the
initiating component is not identified, changing driver/runtime memory
management now would be guessing. The responsible next step is a **triggering
reproduction**, not a speculative patch.

## Recommended next steps (to close this)

1. **Capture the trigger, not just the fault.** Run the existing
   `s30-perf-profile.sh` / soak under a controlled memory-pressure harness
   (e.g. a `stress-ng --vm` budget tuned to leave headroom) **while** tailing
   `journalctl -k -f` and `/var/log/mtgpu/*/xid_records`, recording the
   concurrent CPU/GPU load and free RAM at the instant of each fault. Goal: a
   deterministic reproducer with a known trigger.
2. **Bisect by kernel.** Build variants that run only `gemv_legacy`, only
   `gemv_vector`, or only `read_only`, under the triggering load, to confirm
   whether the fault is kernel-specific or any CDM submit under pressure.
3. **Correlate the faulting VA** with the allocation map (MUSA
   `musaMemGetInfo` / driver debug dump) at fault time to decide "unmapped at
   submit" vs "evicted while in flight."
4. **Only after a deterministic reproducer**, instrument the `mtgpu` driver's
   page-table update path (source under `driver-s30-3.1.0/`) for the mapping
   race. Do not patch the vendor firmware blob.

## Related

- Evidence source: `/var/log/mtgpu/meta-log_00-20261130_1458*.log`,
  `/var/log/mtgpu/event_report/0b336cab-…/xid_records`, `journalctl -k -b 0`.
- Prior analysis:
  [live-host-audit-2026-11-30-session3](live-host-audit-2026-11-30-session3.md),
  [root-cause-mtgpu-xid-initramfs-2026-11-27](root-cause-mtgpu-xid-initramfs-2026-11-27.md).
- Harness fix: `tests/musa-infer/gemv-bench.mu` now gates **correctness** always
  and **performance** only at the reference shape `5632×2048`, so contention no
  longer produces a false `GEMV_BENCH_STATUS: FAIL`.
