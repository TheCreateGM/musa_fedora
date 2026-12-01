# Session 2026-12-01 — controlled fault-reproducer soak: PASS, 0 faults

**Status:** the recommended step 1 from
[root-cause-gpu-page-fault-2026-11-30](root-cause-gpu-page-fault-2026-11-30.md)
("capture the trigger under controlled memory pressure") now has a permanent,
bounded harness, and its first compute-only run — the deepest CDM-submit soak
to date — completed with **zero new faults**.

## Harness: `scripts/s30-soak-repro.sh` + `tests/soak/memhog.c`

Implements the root-cause doc's repro plan with the same safety envelope:

- **Fault watcher** — `journalctl -k -f` tail (`PAGE FAULT`,
  `gpu_memory_page_fault`, `FW_PANIC`, `Purging GPU memory`, `Oops`, `BUG:`)
  plus an `/var/log/mtgpu/event_report` xid_records-change watcher, and a 5 s
  resource sampler (MemAvailable, loadavg, fault count) so any fault is stored
  *with* its memory-pressure state, which is exactly the missing evidence from
  the historical faults.
- **Memory-pressure arm** — `tests/soak/memhog.c` allocates exactly the
  requested MiB, faults every page, then cycles one write per page to keep the
  RSS real. It runs inside `systemd-run --user --scope` with
  `MemoryMax`/`MemoryHigh`, so systemd-oomd can only ever kill the pressure
  scope — never the session, the desktop, or unrelated applications. The arm
  refuses to start unless `MemAvailable` exceeds a hard floor
  (`SOAK_MEM_FLOOR_MIB`, default 2500 MiB) and is absolutely capped at 1024 MiB.
- **Workload** — standalone build of the Q8_0 GEMV bench (`mcc
  --offload-arch=mp_10`), then waves of one sequential run plus a 6-way
  concurrent wave (hard cap 8 GPU processes) until the wall-clock budget
  (default 20 min) is spent. Concurrent workers that lose the perf race under
  contention are logged as failures but do not stop the soak — the reference
  shape's perf gate is contention-sensitive by design (fixed 2026-11-30);
  correctness is checked on every log.
- **Stopping rule** — the first fault freezes the soak, captures journal +
  timeline + fault context into `.logs/soak-faults-*`, and exits 1. All other
  paths end with a device-query recheck (`musaInfo` rc).

## Run 1 — 2026-12-01, this boot (`SOAK_STATUS: PASS`)

| Metric | Value |
|---|---|
| Waves (seq + 6-way conc each) | 3776 |
| Total bench executions | ≈ 26 400 (3776 seq + 22 656 concurrent) |
| Contention perf-race losses (expected) | 3283 of 22 656 concurrent workers |
| **New kernel faults** | **0** (baseline 0, final 0) |
| Device query after soak | `musaInfo rc=0` |
| MemAvailable band during run | 978–1104 MiB (desktop load; pressure floor 2500 MiB) |

The pressure arm correctly *declined to arm* — MemAvailable (1104 MiB at
preflight) is far below the 2500 MiB memory-pressure floor, so this run
strengthened the CDM-submit-under-load evidence but did **not** exercise the
memory-pressure trigger the historical faults clustered near. The open item is
therefore narrowed precisely: a future run needs MemAvailable ≥ ~2.5 GiB
(idle desktop) to arm the pressure phase; the harness will state why if not.
Evidence: `.logs/soak-2026-12-01-run1.log`,
`.logs/soak-timeline-2026-12-01-*.log`, `.logs/soak-journal-2026-12-01-*.log`.

## Reproduction matrix update

| Campaign (all this boot: 2026-11-30 / 2026-12-01) | Runs | New faults |
|---|---|---|
| single shapes (512×512, 1024², 5632×2048) | 3 | 0 |
| rapid sequential (reference shape ×30) | 12 | 0 |
| 6-way concurrent ×40 | 6 | 0 |
| **20-min wave soak (this run)** | **3776 waves ≈ 26 400** | **0** |

The fault remains unreproduced under CPU load at current memory levels; the
distinguishing uncovered variable remains sustained host memory pressure.
