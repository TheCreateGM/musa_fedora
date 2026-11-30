# MTT S30 Q8_0 GEMV optimization (2026-11-30)

Date: 2026-11-30. Host: Fedora 45, kernel `7.3.6-300.fc45.x86_64`, MTT S30
(`1ed5:0102`, `mp_10`, 8 SMs, 128-lane hardware warp, 4 069 MiB), `mtgpu`
3.1.0-20, `musa-runtime` 1.5.4-8, `musa-sdk` 5.2.0-7, `mcc` 5.2.0.

This records an end-to-end **1.99× inference speedup** on the real S30, the
measurements that justify it, the two designs that were tried and rejected,
and the methodology error that had to be corrected first.

Everything below was produced by commands on the physical S30. The
reproduction artifacts are `tests/musa-infer/gemv-bench.mu` (kernel A/B plus
roofline) and `tests/musa-infer/gemv-bench.sh` (build + run + checks).

## Result

| Measurement | Before | After | Evidence |
|---|---|---|---|
| TinyLlama-1.1B Q8_0 generation | 12.40 tok/s | **24.68 tok/s** | `apps/musa-infer/musa-infer --bench` |
| Prompt processing | 12.42 tok/s | **25.14 tok/s** | same run |
| Q8_0 GEMV (5 632 × 2 048) | 0.7764 ms (14.9 GB/s) | **0.4063 ms (28.4 GB/s)** | `tests/musa-infer/gemv-bench.sh` |
| Generated text | — | **byte-identical** | `tests/musa-infer/run.sh` |
| GPU vs CPU logits | — | `max_abs=8.9e-05`, `top1_same=10/10` | `--backend compare` |

The optimization changes **only the Q8_0 GEMV kernel** in
`apps/musa-infer/musa_backend.cu`. No model, quantization, output, driver,
firmware, or system configuration changed.

## Why the old kernel was slow

The legacy kernel assigned one 32-lane group to one output row and, for every
32-byte Q8_0 block, had each lane load **one payload byte**:

```c
a0 += half_bits_to_float(dsc[b]) * (float)q[b * 32 + lane] * x[b * 32 + lane];
```

Per weight that is one byte load, one int8→float conversion, one fp16→float
scale conversion, one float load and two FMAs — roughly eight instructions per
weight, and one scale conversion per *weight* rather than per block. The
measured result was 14.9 GB/s on a device whose streaming-read roofline is
57 GB/s, i.e. the kernel used a quarter of the available bandwidth.

The scale conversion was pure overhead: a Q8_0 block has one fp16 scale for 32
weights, so the old code converted the same scale 32 times per block (once per
lane) and then multiplied the converted value into the accumulator.

## The shipped design

One **128-lane hardware warp** now handles one output row:

- Each lane loads **16 contiguous payload bytes** (`uint4`). Lane `L` owns
  half of one 32-byte block, so a warp iteration covers 64 blocks (2 KiB) of a
  row and every sector is fully consumed.
- The activation vector is read with `float4` loads from the same block
  offsets.
- The fp16 block scale is converted **once per 16 weights** instead of once
  per weight.
- Four independent accumulator chains keep several loads in flight.
- The row total is produced by a 32-lane segmented shuffle reduction plus a
  shared-memory combine of the four segments (see the warp semantics below).

Measured: **28.4–29.9 GB/s**, i.e. **~1.9–2.0×** the legacy kernel and ~50 %
of the measured read roofline.

### mp_10 warp semantics (measured, not assumed)

The optimization depends on the S30's shuffle behaviour, so it was measured
directly (`__shfl_down_sync` with distinct lane values, 256-thread block):

* The hardware warp is **128 lanes** (`musaInfo`: `warpSize 128`).
* The shuffle is **32-lane segmented**: with `k = 16`, lanes 0–15 receive
  lane+16, lanes 16–31 receive their own value, lanes 32–47 receive lane+16,
  and so on. A source outside the 32-lane segment returns the lane's own
  value.
* Consequently a 5-step reduction (`16, 8, 4, 2, 1`) sums exactly the 32
  lanes of one segment, and **lane 0 of each segment holds the segment sum**.
  This is why the legacy kernel was correct and why the 128-lane reduction
  needs shared memory to add the four segment sums.
* `__MUSA_ARCH__` is **100** for `mp_10`. The SDK's `crt/mma.h` matrix-multiply
  intrinsics are guarded by `__MUSA_ARCH__ >= 800`, so tensor-core MMA paths
  are **not reachable** for this architecture; the speedup comes from memory
  behaviour, not from tensor cores. `mp_ext_61_intrinsics.h` (which exposes
  `__dp4a`) *is* enabled at `__MUSA_ARCH__ >= 100`, but the Q8_0 payload is
  int8 while the activations are fp32, so `__dp4a` cannot be used without
  changing the numerics of the model.

## Methodology error that was found and corrected

An intermediate benchmark reported 55–60 GB/s for the 128-lane kernel and
"87 % of roofline". That was wrong: the benchmark launched the 128-lane
kernels with `(rows + 3) / 4` blocks of 256 threads, i.e. **half the blocks
needed** — each block covers two rows, so `(rows + 1) / 2` is required. The
kernel therefore computed only half of the rows, the untouched half kept the
values of an earlier kernel, and the comparison against that earlier kernel
still "passed" because both were correct on the rows they had computed.

The false number was found by cross-checking the standalone benchmark against
the application: the application, which launches the same kernel with the
correct grid, was consistently ~2× slower than the benchmark claimed. After
the grid was corrected, the benchmark and the application agree
(28–30 GB/s in both), and the speedup is the honest 1.9–2.0×.

The corrected benchmark checks the vector kernel against **both** the legacy
kernel and an independent host reference, and fails if the grid is ever wrong
again (`GEMV_BENCH_STATUS: FAIL` when the kernels disagree).

## Rejected variants (measured, kept out of the tree)

| Variant | Idea | Result |
|---|---|---|
| 4 rows per lane | reuse each activation for four weight rows (register blocking) | **13.5 GB/s**, 2.1× *slower* than the shipped kernel; the extra live registers spill |
| 2 rows per lane | same idea with less pressure | **12.5–13.8 GB/s**, also slower |
| fp16 activations | halve the activation traffic | not pursued: it changes the model numerics (currently `max_abs 8.9e-05` against the CPU reference) for an unproven gain |
| `__dp4a` with int8 activations | 4 MACs per instruction | not possible without quantizing the activations, i.e. a numerics change |
| fp32 block scales | avoid the fp16 conversion | no measurable difference (28.75 vs 28.73 GB/s) once the grid was correct, and it would double the scale memory |

The two register-blocked variants are the interesting negative result: on this
architecture the kernel is limited by memory *transactions*, and holding more
weights per lane costs more (spilled local memory traffic) than the reused
activations save.

## Where the remaining time goes

Per generated token the engine moves ~1.03 GiB of Q8_0 weights. At the
measured 57 GB/s streaming-read roofline that is ~18 ms; the engine spends
~40 ms per token in total, of which ~34 ms is in the GEMV kernels and ~6 ms in
the attention/RMSNorm kernels, rope, KV-cache writes and launch overhead
(201 launches per token, ~7.4 µs of host-side launch cost each, measured
independently of the number of device allocations).

So the GEMV still runs at ~50 % of the read roofline. The obvious remaining
lever — reusing activations across rows — was measured and is slower on this
compiler. Closing that gap needs a different data layout (for example
pre-interleaved fp16 activations) or a compiler that can keep the blocked
registers in hardware; it is left open rather than claimed.

## Reproduction

```bash
# kernel A/B + roofline (needs the S30 present)
tests/musa-infer/gemv-bench.sh

# end-to-end inference throughput
apps/musa-infer/musa-infer --model \
    ../musa-data/models/tinyllama-1.1b-chat-q8_0/tinyllama-1.1b-chat-v1.0.Q8_0.gguf \
    --backend gpu --tokens 32 --bench

# correctness gates
tests/musa-infer/run.sh
```

See also: [`musa-infer.md`](musa-infer.md),
[`performance-tuning.md`](performance-tuning.md),
[`supported-features.md`](supported-features.md).
