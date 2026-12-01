#!/usr/bin/env bash
# s30-soak-repro.sh — controlled reproducer soak for the intermittent MTT S30
# compute page fault (docs/root-cause-gpu-page-fault-2026-11-30.md).
#
# What it does, in the order the root-cause doc recommends:
#   1. builds the Q8_0 GEMV bench once (tests/musa-infer/gemv-bench.sh path),
#   2. starts a kernel-log fault watcher (journalctl -k -f) plus an
#      xid_records/new-meta-log watcher, sampling free RAM and load into a
#      timeline every 5 s so any fault is captured WITH its resource state,
#   3. optionally adds bounded anonymous-memory pressure (tests/soak/memhog)
#      inside a dedicated systemd user scope with MemoryMax/MemoryHigh — the
#      historical faults clustered under host memory pressure, and the
#      pressure arm is the part the 21 prior controlled runs did not cover.
#   4. drives gemv_bench waves: sequential, then 6-way concurrent, repeatedly,
#      until the time budget is spent.
#
# Safety envelope (unchanged from the root-cause doc):
#   * never unbinds, blacklists, reloads or resets the device;
#   * stops everything on the FIRST fault and captures the state, because
#     post-fault device state is exactly what we want to examine;
#   * the pressure arm refuses to start unless MemAvailable has a hard floor,
#     and is capped by its own scope so oomd can only ever kill the pressure
#     scope, never the session or unrelated applications;
#   * everything is bounded by a wall-clock budget (default 20 min).
#
# Usage:
#   scripts/s30-soak-repro.sh [--minutes N] [--concurrency N] [--pressure MiB|off]
#                             [--rows R] [--cols C]
# Env: SOAK_MEM_FLOOR_MIB (default 2500 — min MemAvailable to arm pressure).
set -uo pipefail

HERE="$(cd -- "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT="$(cd -- "$HERE/.." && pwd)"
LOGDIR="${LOGDIR:-$PROJECT/.logs}"
STAMP="$(date -u +%Y%m%dT%H%M%SZ)"
WORK="$(mktemp -d "${TMPDIR:-/tmp}/musa-soak.XXXXXX")"
trap 'rm -rf "$WORK"' EXIT

MINUTES=20
CONCURRENCY=6
PRESSURE="auto"          # MiB number | auto | off
ROWS=5632
COLS=2048
ITERS=30
MEM_FLOOR="${SOAK_MEM_FLOOR_MIB:-2500}"
CONC_CAP=8               # hard cap: never more than 8 GPU processes

while (($#)); do
    case "$1" in
        --minutes)     MINUTES="$2"; shift 2 ;;
        --concurrency) CONCURRENCY="$2"; shift 2 ;;
        --pressure)    PRESSURE="$2"; shift 2 ;;
        --rows)        ROWS="$2"; shift 2 ;;
        --cols)        COLS="$2"; shift 2 ;;
        -h|--help)     sed -n '2,40p' "${BASH_SOURCE[0]}"; exit 0 ;;
        *) echo "unknown option: $1" >&2; exit 2 ;;
    esac
done
((CONCURRENCY > CONC_CAP)) && CONCURRENCY=$CONC_CAP

DEADLINE=$(( $(date +%s) + MINUTES * 60 ))
TIMELINE="$WORK/timeline.log"
FAULTS="$WORK/faults.log"
JMLOG="$WORK/journal-faults.log"

say() { printf '[%s] %s\n' "$(date -u +%H:%M:%S)" "$*"; }

# ------------------------------------------------------------------ preflight --
say "=== preflight ==="
if ! musaInfo >/dev/null 2>&1; then
    echo "SOAK_STATUS: BLOCKED (musaInfo rc!=0 — device not usable; nothing started)" >&2
    exit 2
fi
avail_mib=$(free -m | awk '/Mem:/{print $7}')
say "device OK; MemAvailable=${avail_mib}MiB (pressure floor ${MEM_FLOOR}MiB)"
baseline_faults=$(journalctl -b -k --no-pager 2>/dev/null \
    | grep -cE 'PAGE FAULT|gpu_memory_page_fault|FW_PANIC') || baseline_faults=0
say "kernel fault baseline this boot: $baseline_faults"

# ------------------------------------------------------------------- watcher --
(
    journalctl -k -f --no-pager 2>/dev/null \
        | stdbuf -oL grep -E 'PAGE FAULT|gpu_memory_page_fault|FW_PANIC|Purging GPU memory|Oops|BUG:' \
        >> "$JMLOG"
) &
WATCHER_PID=$!
trap 'kill $WATCHER_PID 2>/dev/null; rm -rf "$WORK"' EXIT

(
    xdir=/var/log/mtgpu/event_report
    seen=$(find "$xdir" -name 'xid_records' 2>/dev/null | sort | md5sum)
    while sleep 5; do
        now=$(find "$xdir" -name 'xid_records' 2>/dev/null | sort | md5sum)
        if [[ "$now" != "$seen" ]]; then
            echo "$(date -u +%H:%M:%S) xid_records set changed" >> "$FAULTS"
            seen=$now
        fi
    done
) &
XID_PID=$!

sampler() {
    while sleep 5; do
        printf '%s avail=%s load=%s faults=%s\n' \
            "$(date -u +%H:%M:%S)" \
            "$(free -m | awk '/Mem:/{print $7}')" \
            "$(cut -d' ' -f1 /proc/loadavg)" \
            "$(journalctl -b -k --since '-7s' --no-pager 2>/dev/null \
                | grep -cE 'PAGE FAULT|gpu_memory_page_fault' )"
    done
}
sampler >> "$TIMELINE" &
SAMPLE_PID=$!

check_fault() { # returns 0 and prints context when a NEW fault appeared
    local n now
    n=$(grep -cE 'PAGE FAULT|gpu_memory_page_fault|FW_PANIC' "$JMLOG" 2>/dev/null || true)
    now=$(date -u +%Y-%m-%dT%H:%M:%SZ)
    if (( n > 0 )); then
        {
            echo "FAULT EVENT at $now"
            echo "fault lines: $n"
            echo "free/load: $(free -m | awk '/Mem:/{print $7}')MiB avail, load $(cut -d' ' -f1-3 /proc/loadavg)"
            echo "--- journal fault tail ---"
            tail -12 "$JMLOG"
            echo "--- timeline tail ---"
            tail -6 "$TIMELINE"
        } >> "$FAULTS"
        return 0
    fi
    return 1
}

# ---------------------------------------------------------------- pressure ----
HOG_PID=""
arm_pressure() {
    local want=0
    case "$PRESSURE" in
        off) say "pressure arm disabled (--pressure off)"; return 0 ;;
        auto) want=$(( avail_mib - MEM_FLOOR ));;
        *) want=$PRESSURE;;
    esac
    if (( want < 128 )); then
        say "pressure arm: NOT armed (budget ${want}MiB < 128MiB; MemAvailable too low)"
        return 0
    fi
    if (( want > 1024 )); then want=1024; fi   # absolute cap
    cc -O2 -o "$WORK/memhog" "$PROJECT/tests/soak/memhog.c" || {
        say "pressure arm: memhog build failed — continuing without pressure"
        return 0
    }
    say "pressure arm: ${want}MiB in a dedicated scope (MemoryMax=$((want+64))MiB)"
    systemd-run --user --unit="musa-soak-memhog-$STAMP" --scope \
        -p "MemoryMax=$((want+64))M" -p "MemoryHigh=$((want+32))M" \
        "$WORK/memhog" "$want" 5000 > "$WORK/memhog.out" 2>&1 &
    HOG_PID=$!
    sleep 1
    if ! kill -0 $HOG_PID 2>/dev/null; then
        say "pressure arm: scope failed to start ($(tail -1 "$WORK/memhog.out")); continuing without"
        HOG_PID=""
    fi
}
arm_pressure

# ------------------------------------------------------------------- waves ----
say "=== building gemv bench once ==="
# Built standalone (not through gemv-bench.sh) so the binary outlives that
# script's own mktemp scratch dir.
MCC=/usr/local/musa-5.2/bin/mcc
"$MCC" -O2 --offload-arch=mp_10 \
    -I/usr/local/musa-5.2/include -I"$PROJECT/packaging/cuda-compat/include" \
    -include musa_rt154_names.h \
    -L/usr/local/musa/lib -lmusart -Wl,-rpath,/usr/local/musa/lib \
    -o "$WORK/gemv-bench" "$PROJECT/tests/musa-infer/gemv-bench.mu" || {
        echo "SOAK_STATUS: BLOCKED (bench build failed; see $WORK/build.log)" >&2
        exit 2
    }

say "=== soak: ${MINUTES}min budget, seq + ${CONCURRENCY}-way waves, rows=$ROWS cols=$COLS iters=$ITERS ==="
runs=0; bench_fails=0; fault_stop=0
pids=()
while (( $(date +%s) < DEADLINE )); do
    # sequential wave
    "$WORK/gemv-bench" "$ROWS" "$COLS" "$ITERS" >"$WORK/seq-$runs.log" 2>&1
    rc=$?; runs=$((runs+1))
    ((rc != 0)) && { bench_fails=$((bench_fails+1)); say "seq run $runs rc=$rc (logged)"; }
    check_fault && { fault_stop=1; break; }
    # concurrent wave: launch, wait for every worker, then grade the logs
    pids=()
    for ((i=0; i<CONCURRENCY; i++)); do
        "$WORK/gemv-bench" "$ROWS" "$COLS" "$ITERS" >"$WORK/conc-$runs-$i.log" 2>&1 &
        pids+=("$!")
    done
    for pid in "${pids[@]}"; do wait "$pid"; done
    for f in "$WORK"/conc-$runs-*.log; do
        if ! grep -q 'PASS' "$f"; then
            bench_fails=$((bench_fails+1))
            say "concurrent wave $runs: $(basename "$f") without PASS line (contention or failure; logged)"
        fi
    done
    runs=$((runs+1))
    check_fault && { fault_stop=1; break; }
done

# ------------------------------------------------------------------- teardown --
[[ -n "$HOG_PID" ]] && kill $HOG_PID 2>/dev/null
kill $XID_PID $SAMPLE_PID 2>/dev/null
wait $XID_PID $SAMPLE_PID 2>/dev/null

final_faults=$(journalctl -b -k --no-pager 2>/dev/null \
    | grep -cE 'PAGE FAULT|gpu_memory_page_fault|FW_PANIC') || final_faults=0
new_faults=$((final_faults - baseline_faults))
musaInfo >/dev/null 2>&1; dev_rc=$?

say "=== result ==="
say "runs=$runs bench_failures=$bench_fails new_faults=$new_faults musaInfo_rc=$dev_rc"
if [[ -s "$FAULTS" ]]; then cp "$FAULTS" "$LOGDIR/soak-faults-$STAMP.log"; fi
cp "$JMLOG" "$LOGDIR/soak-journal-$STAMP.log" 2>/dev/null
cp "$TIMELINE" "$LOGDIR/soak-timeline-$STAMP.log" 2>/dev/null

if ((fault_stop)); then
    echo "SOAK_STATUS: FAULT (evidence in $LOGDIR/soak-faults-$STAMP.log)"
    exit 1
elif ((dev_rc != 0)); then
    echo "SOAK_STATUS: DEGRADED (device query failed after soak, no fault line captured)"
    exit 2
elif ((new_faults > 0)); then
    echo "SOAK_STATUS: FAULT"
    exit 1
else
    echo "SOAK_STATUS: PASS ($runs runs, $bench_fails bench failures, $new_faults new faults)"
    exit 0
fi
