#!/usr/bin/env bash
# gemv-bench.sh — build and run the Q8_0 GEMV kernel benchmark on the MTT S30.
#
# Measures the legacy and vectorized Q8_0 GEMV designs used by
# apps/musa-infer plus the device's streaming-read roofline on the same
# payload, and checks that the vectorized kernel agrees with both the legacy
# kernel and an independent host reference.
#
# Usage: gemv-bench.sh [ROWS] [COLS] [ITERATIONS]
# Exit: 0 pass, 1 benchmark failure, 2 environment problem.
#
# SPDX-License-Identifier: MIT
set -uo pipefail

HERE="$(cd -- "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT="$(cd -- "$HERE/../.." && pwd)"

MUSA_SDK="${MUSA_SDK:-/usr/local/musa-5.2}"
MUSA_RT="${MUSA_RT:-/usr/local/musa}"
MCC="${MCC:-$MUSA_SDK/bin/mcc}"
COMPAT_INCLUDE="$PROJECT/packaging/cuda-compat/include"

ROWS="${1:-5632}"
COLS="${2:-2048}"
ITERS="${3:-100}"

for tool in "$MCC"; do
    [[ -x "$tool" ]] || { echo "GEMV_BENCH_STATUS: FAIL (missing $tool)" >&2; exit 2; }
done
[[ -d "$COMPAT_INCLUDE" ]] || { echo "GEMV_BENCH_STATUS: FAIL (missing $COMPAT_INCLUDE)" >&2; exit 2; }

WORK="$(mktemp -d "${TMPDIR:-/tmp}/musa-gemv-bench.XXXXXX")"
trap 'rm -rf "$WORK"' EXIT

echo "== build =="
"$MCC" -O2 --offload-arch=mp_10 \
    -I"$MUSA_SDK/include" -I"$COMPAT_INCLUDE" -include musa_rt154_names.h \
    -L"$MUSA_RT/lib" -lmusart -Wl,-rpath,"$MUSA_RT/lib" \
    -o "$WORK/gemv-bench" "$HERE/gemv-bench.mu" || {
        echo "GEMV_BENCH_STATUS: FAIL (build error)" >&2
        exit 2
    }

echo "== run (rows=$ROWS cols=$COLS iterations=$ITERS) =="
"$WORK/gemv-bench" "$ROWS" "$COLS" "$ITERS"
status=$?

if [[ $status -eq 0 ]]; then
    echo "GEMV_BENCH_RUN: PASS"
else
    echo "GEMV_BENCH_RUN: FAIL"
fi
exit $status
