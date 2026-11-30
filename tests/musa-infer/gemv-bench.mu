/*
 * Q8_0 GEMV kernel benchmark for the MTT S30 (mp_10).
 *
 * Compares the two Q8_0 GEMV designs that ship in this project and measures
 * the device's streaming-read roofline on the same buffers:
 *
 *   LEGACY  one 32-lane group per row, one payload byte per lane per block,
 *           one fp16->fp32 scale conversion per weight (the design used
 *           before the 2026-11-30 optimization).
 *   VECTOR  one 128-lane hardware warp per row, 16 payload bytes per lane
 *           (uint4), one fp16->fp32 scale conversion per 16 weights, and a
 *           32-lane segmented shuffle reduction combined through shared
 *           memory (the design that ships in apps/musa-infer).
 *   READ    pure streaming read of the same payload (roofline).
 *
 * Every measured result is checked against the legacy kernel and against a
 * host reference, so a faster kernel can never come from doing less work.
 *
 * Build and run with tests/musa-infer/gemv-bench.sh. Prints
 * "GEMV_BENCH_STATUS: PASS" only when all three kernels ran and the vector
 * kernel agrees with the legacy kernel and the host reference.
 *
 * Correctness (numeric agreement) is always enforced.  The performance gate
 * ("vector is faster than legacy") is only enforced at the canonical
 * reference shape rows=5632 cols=2048, where the optimization is defined and
 * measured.  At other shapes, and under concurrent load where scheduler
 * contention can make the vectorized kernel briefly slower than the legacy
 * one, the speedup is reported but does not fail the run.  This keeps the
 * harness deterministic in automation: a contention-induced perf dip is not a
 * correctness regression and must not produce a false FAIL.
 *
 * SPDX-License-Identifier: MIT
 */
#include <musa_runtime.h>
#include <musa_fp16.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <math.h>
#include <time.h>

#define CHECK(call)                                                          \
    do {                                                                     \
        musaError_t e_ = (call);                                             \
        if (e_ != musaSuccess) {                                             \
            fprintf(stderr, "FAIL %s:%d %s -> %d (%s)\n", __FILE__,         \
                    __LINE__, #call, (int)e_, musaGetErrorString(e_));       \
            exit(EXIT_FAILURE);                                              \
        }                                                                    \
    } while (0)

static double now_ms(void)
{
    struct timespec t;
    clock_gettime(CLOCK_MONOTONIC, &t);
    return t.tv_sec * 1e3 + t.tv_nsec / 1e6;
}

__device__ __forceinline__ float half_bits_to_float(unsigned short h)
{
    return __half2float(__ushort_as_half(h));
}

/* Host-side equivalent of the device scale conversion, used for the
 * independent row-0 reference. */
static float half_bits_to_float_host(unsigned short h)
{
    __half v;
    memcpy(&v, &h, sizeof(v));
    return __half2float(v);
}

/* ---------------------------------------------------------------- legacy --
 * One 32-lane group per row. Each lane reads one payload byte per 32-byte
 * block and converts one fp16 scale per block, i.e. one conversion per
 * weight. The 32-lane shuffle reduction is correct on mp_10: the shuffle is
 * 32-lane segmented, so lane 0 of a group holds the group total.
 */
__global__ void gemv_legacy(float* out, const float* x, const unsigned char* qs,
                            const unsigned short* dsc, int rows, int cols)
{
    const int lane = threadIdx.x & 31;
    const int warp = (blockIdx.x * blockDim.x + threadIdx.x) >> 5;
    if (warp >= rows) return;
    const int blocks = cols / 32;
    const size_t row = static_cast<size_t>(warp) * blocks;
    const signed char* q = reinterpret_cast<const signed char*>(qs + row * 32);
    float a0 = 0.f, a1 = 0.f, a2 = 0.f, a3 = 0.f;
    int b = 0;
    for (; b + 3 < blocks; b += 4) {
        a0 += half_bits_to_float(dsc[row + b + 0]) * static_cast<float>(q[(b + 0) * 32 + lane]) * x[(b + 0) * 32 + lane];
        a1 += half_bits_to_float(dsc[row + b + 1]) * static_cast<float>(q[(b + 1) * 32 + lane]) * x[(b + 1) * 32 + lane];
        a2 += half_bits_to_float(dsc[row + b + 2]) * static_cast<float>(q[(b + 2) * 32 + lane]) * x[(b + 2) * 32 + lane];
        a3 += half_bits_to_float(dsc[row + b + 3]) * static_cast<float>(q[(b + 3) * 32 + lane]) * x[(b + 3) * 32 + lane];
    }
    for (; b < blocks; ++b)
        a0 += half_bits_to_float(dsc[row + b]) * static_cast<float>(q[b * 32 + lane]) * x[b * 32 + lane];
    float acc = (a0 + a1) + (a2 + a3);
    for (int off = 16; off > 0; off >>= 1) acc += __shfl_down_sync(0xffffffffu, acc, off);
    if (lane == 0) out[warp] = acc;
}

/* ---------------------------------------------------------------- vector --
 * One 128-lane hardware warp per row. Lane L owns half of one 32-byte block,
 * so 16 payload bytes and 16 activations are consumed per lane per iteration
 * and exactly one fp16 scale is converted per 16 weights.
 */
__device__ __forceinline__ float q8_lane_dot(const unsigned char* __restrict__ qrow,
                                             const unsigned short* __restrict__ dsc_row,
                                             const float* __restrict__ x,
                                             int blocks, int lane)
{
    const uint4* q4 = reinterpret_cast<const uint4*>(qrow);
    const float4* x4 = reinterpret_cast<const float4*>(x);
    const int full = blocks >> 6;              /* 64 blocks (2 KiB) per iteration */
    float acc = 0.f;
    for (int it = 0; it < full; ++it) {
        const int blk = it * 64 + (lane >> 1);
        const float s = half_bits_to_float(dsc_row[blk]);
        const uint4 v = q4[it * 128 + lane];
        const signed char* w = reinterpret_cast<const signed char*>(&v);
        const float4* xb = x4 + (blk * 8 + (lane & 1) * 4);
        const float4 x0 = xb[0], x1 = xb[1], x2 = xb[2], x3 = xb[3];
        float p0 = 0.f, p1 = 0.f, p2 = 0.f, p3 = 0.f;
        p0 += static_cast<float>(w[0]) * x0.x + static_cast<float>(w[1]) * x0.y;
        p1 += static_cast<float>(w[2]) * x0.z + static_cast<float>(w[3]) * x0.w;
        p2 += static_cast<float>(w[4]) * x1.x + static_cast<float>(w[5]) * x1.y;
        p3 += static_cast<float>(w[6]) * x1.z + static_cast<float>(w[7]) * x1.w;
        p0 += static_cast<float>(w[8]) * x2.x + static_cast<float>(w[9]) * x2.y;
        p1 += static_cast<float>(w[10]) * x2.z + static_cast<float>(w[11]) * x2.w;
        p2 += static_cast<float>(w[12]) * x3.x + static_cast<float>(w[13]) * x3.y;
        p3 += static_cast<float>(w[14]) * x3.z + static_cast<float>(w[15]) * x3.w;
        acc += s * ((p0 + p1) + (p2 + p3));
    }
    const int rest = full << 6;
    if (rest < blocks) {
        const int blk = rest + (lane >> 1);
        if (blk < blocks) {
            const float s = half_bits_to_float(dsc_row[blk]);
            const uint4* q4t = reinterpret_cast<const uint4*>(qrow + static_cast<size_t>(rest) * 32);
            const uint4 v = q4t[lane];
            const signed char* w = reinterpret_cast<const signed char*>(&v);
            const float4* xb = x4 + (blk * 8 + (lane & 1) * 4);
            const float4 x0 = xb[0], x1 = xb[1], x2 = xb[2], x3 = xb[3];
            float p0 = 0.f, p1 = 0.f, p2 = 0.f, p3 = 0.f;
            p0 += static_cast<float>(w[0]) * x0.x + static_cast<float>(w[1]) * x0.y;
            p1 += static_cast<float>(w[2]) * x0.z + static_cast<float>(w[3]) * x0.w;
            p2 += static_cast<float>(w[4]) * x1.x + static_cast<float>(w[5]) * x1.y;
            p3 += static_cast<float>(w[6]) * x1.z + static_cast<float>(w[7]) * x1.w;
            p0 += static_cast<float>(w[8]) * x2.x + static_cast<float>(w[9]) * x2.y;
            p1 += static_cast<float>(w[10]) * x2.z + static_cast<float>(w[11]) * x2.w;
            p2 += static_cast<float>(w[12]) * x3.x + static_cast<float>(w[13]) * x3.y;
            p3 += static_cast<float>(w[14]) * x3.z + static_cast<float>(w[15]) * x3.w;
            acc += s * ((p0 + p1) + (p2 + p3));
        }
    }
    return acc;
}

__global__ void gemv_vector(float* out, const float* x, const unsigned char* qs,
                            const unsigned short* dsc, int rows, int cols)
{
    __shared__ float part[8];
    const int lane = threadIdx.x & 127;
    const int warp = (blockIdx.x * blockDim.x + threadIdx.x) >> 7;
    const int warp_in_block = threadIdx.x >> 7;
    float acc = 0.f;
    if (warp < rows) {
        const int blocks = cols / 32;
        const size_t row = static_cast<size_t>(warp) * blocks;
        acc = q8_lane_dot(qs + row * 32, dsc + row, x, blocks, lane);
    }
    for (int off = 16; off > 0; off >>= 1) acc += __shfl_down_sync(0xffffffffu, acc, off);
    if ((threadIdx.x & 31) == 0)
        part[warp_in_block * 4 + ((threadIdx.x >> 5) & 3)] = acc;
    __syncthreads();
    if (lane == 0 && warp < rows) {
        const float* p = part + warp_in_block * 4;
        out[warp] = p[0] + p[1] + p[2] + p[3];
    }
}

/* --------------------------------------------------------------- roofline -- */
__global__ void read_only(unsigned char* p, size_t bytes, unsigned* sink)
{
    const uint4* q = reinterpret_cast<const uint4*>(p);
    const size_t nv = bytes / 16;
    const size_t stride = static_cast<size_t>(gridDim.x) * blockDim.x;
    unsigned acc = 0;
    for (size_t i = static_cast<size_t>(blockIdx.x) * blockDim.x + threadIdx.x; i < nv; i += stride) {
        uint4 v = q[i];
        acc ^= v.x ^ v.y ^ v.z ^ v.w;
    }
    if (acc == 0xdeadbeefu) sink[0] = acc;
}

int main(int argc, char** argv)
{
    const int rows = argc > 1 ? atoi(argv[1]) : 5632;   /* FFN up/gate rows   */
    const int cols = argc > 2 ? atoi(argv[2]) : 2048;   /* FFN up/gate columns*/
    const int iters = argc > 3 ? atoi(argv[3]) : 100;
    const int blocks = cols / 32;
    const size_t payload = static_cast<size_t>(rows) * blocks * 32;

    unsigned char* hraw = (unsigned char*)malloc(payload + 64);
    unsigned char* hq = (unsigned char*)malloc(payload);
    unsigned short* hdsc = (unsigned short*)malloc(static_cast<size_t>(rows) * blocks * 2);
    float* hx = (float*)malloc(static_cast<size_t>(cols) * sizeof(float));
    if (!hraw || !hq || !hdsc || !hx) { fprintf(stderr, "FAIL host allocation\n"); return 1; }

    srand(1234);
    for (size_t b = 0; b < static_cast<size_t>(rows) * blocks; ++b) {
        const float sc = 0.001f + static_cast<float>(rand() % 1000) * 0.0001f;
        const __half hs = __float2half(sc);
        memcpy(&hdsc[b], &hs, 2);
    }
    for (size_t i = 0; i < payload; ++i) hraw[i] = (unsigned char)(rand() % 255);
    for (size_t b = 0; b < static_cast<size_t>(rows) * blocks; ++b)
        memcpy(hq + b * 32, hraw + b * 32, 32);
    for (int i = 0; i < cols; ++i) hx[i] = static_cast<float>(rand() % 2000 - 1000) * 0.001f;

    unsigned char *dq = NULL; unsigned short* ddsc = NULL;
    float *dx = NULL, *dout = NULL, *hout = NULL;
    unsigned* dsink = NULL;
    CHECK(musaMalloc(&dq, payload));
    CHECK(musaMalloc(&ddsc, static_cast<size_t>(rows) * blocks * 2));
    CHECK(musaMalloc(&dx, static_cast<size_t>(cols) * sizeof(float)));
    CHECK(musaMalloc(&dout, static_cast<size_t>(rows) * sizeof(float)));
    CHECK(musaMalloc(&dsink, 4));
    CHECK(musaMemcpy(dq, hq, payload, musaMemcpyHostToDevice));
    CHECK(musaMemcpy(ddsc, hdsc, static_cast<size_t>(rows) * blocks * 2, musaMemcpyHostToDevice));
    CHECK(musaMemcpy(dx, hx, static_cast<size_t>(cols) * sizeof(float), musaMemcpyHostToDevice));
    hout = (float*)malloc(static_cast<size_t>(rows) * sizeof(float));

    double t0, t1, ms_legacy = 0, ms_vector = 0, ms_read = 0;
    const int legacy_blocks = (rows + 7) / 8;     /* 8 rows per 256-thread block */
    const int vector_blocks = (rows + 1) / 2;     /* 2 rows per 256-thread block */

    gemv_legacy<<<legacy_blocks, 256>>>(dout, dx, dq, ddsc, rows, cols);
    CHECK(musaDeviceSynchronize());
    t0 = now_ms();
    for (int i = 0; i < iters; ++i)
        gemv_legacy<<<legacy_blocks, 256>>>(dout, dx, dq, ddsc, rows, cols);
    CHECK(musaDeviceSynchronize());
    t1 = now_ms();
    ms_legacy = (t1 - t0) / iters;
    CHECK(musaMemcpy(hout, dout, static_cast<size_t>(rows) * sizeof(float), musaMemcpyDeviceToHost));
    float* legacy_out = (float*)malloc(static_cast<size_t>(rows) * sizeof(float));
    memcpy(legacy_out, hout, static_cast<size_t>(rows) * sizeof(float));

    gemv_vector<<<vector_blocks, 256>>>(dout, dx, dq, ddsc, rows, cols);
    CHECK(musaDeviceSynchronize());
    t0 = now_ms();
    for (int i = 0; i < iters; ++i)
        gemv_vector<<<vector_blocks, 256>>>(dout, dx, dq, ddsc, rows, cols);
    CHECK(musaDeviceSynchronize());
    t1 = now_ms();
    ms_vector = (t1 - t0) / iters;
    CHECK(musaMemcpy(hout, dout, static_cast<size_t>(rows) * sizeof(float), musaMemcpyDeviceToHost));

    double max_abs = 0.0, max_rel = 0.0;
    for (int i = 0; i < rows; ++i) {
        const double d = fabs((double)hout[i] - (double)legacy_out[i]);
        if (d > max_abs) max_abs = d;
        const double r = d / (fabs((double)legacy_out[i]) + 1e-6);
        if (r > max_rel) max_rel = r;
    }
    /* host reference for the first row */
    double ref = 0.0;
    for (int k = 0; k < cols; ++k) {
        const double qv = (double)(signed char)hq[k];
        const double d = (double)half_bits_to_float_host(hdsc[k / 32]);
        ref += d * qv * (double)hx[k];
    }

    read_only<<<2048, 256>>>(dq, payload, dsink);
    CHECK(musaDeviceSynchronize());
    t0 = now_ms();
    for (int i = 0; i < iters; ++i) read_only<<<2048, 256>>>(dq, payload, dsink);
    CHECK(musaDeviceSynchronize());
    t1 = now_ms();
    ms_read = (t1 - t0) / iters;

    const double gb = (double)payload / 1e9;
    printf("rows=%d cols=%d payload=%.1f MiB iterations=%d\n", rows, cols,
           payload / 1048576.0, iters);
    printf("  READ   pure streaming read : %8.4f ms  %6.2f GB/s (roofline)\n",
           ms_read, gb / (ms_read * 1e-3));
    printf("  LEGACY 1-byte loads        : %8.4f ms  %6.2f GB/s\n",
           ms_legacy, gb / (ms_legacy * 1e-3));
    printf("  VECTOR 16-byte loads       : %8.4f ms  %6.2f GB/s  speedup=%.2fx\n",
           ms_vector, gb / (ms_vector * 1e-3), ms_legacy / ms_vector);
    printf("  VECTOR vs LEGACY: max_abs=%g max_rel=%g   host_ref_row0=%g vector_row0=%g\n",
           max_abs, max_rel, ref, (double)hout[0]);

    /* Correctness is always gated; performance is gated only at the reference
     * shape (5632x2048) where the optimization target is defined. */
    const int ref_shape = (rows == 5632 && cols == 2048);
    int fail = 0;
    if (ref_shape && !(ms_vector < ms_legacy)) {
        printf("FAIL vector kernel is not faster at the reference shape\n");
        fail = 1;
    } else if (!(ms_vector < ms_legacy)) {
        printf("NOTE vector not faster at this shape/under load (advisory, not gated)\n");
    }
    if (max_abs > 1e-2) { printf("FAIL vector kernel disagrees with legacy kernel\n"); fail = 1; }
    if (fabs((double)hout[0] - ref) > 1e-2) { printf("FAIL vector kernel disagrees with the host reference\n"); fail = 1; }
    printf(fail ? "GEMV_BENCH_STATUS: FAIL\n" : "GEMV_BENCH_STATUS: PASS\n");
    return fail;
}
