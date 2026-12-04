/* CUDA 13 device-discovery probe for the MUSA compatibility layer.
 *
 * A CUDA 13 libcudart used to call entry 1 of the export table returned by
 * cuGetExportTable and take SIGSEGV inside libmusa's .data. The issuer is
 * that the MUSA table is MUPTI-shaped, not CUDA-shaped. This probe loads a
 * real CUDA 13 libcudart (if the host has one) and calls cudaGetDeviceCount
 * so the compatibility layer is checked against the actual client, not only
 * against the synthetic export-table contract in export-table.c.
 *
 * The probe deliberately accepts any clean CUDA error: CUDA 13 requires a
 * newer driver API than MUSA 1.5.4 reports, so cudaErrorInsufficientDriver
 * (35) is the expected, correct answer. The only failure is a crash.
 *
 * SPDX-License-Identifier: MIT
 */
#define _GNU_SOURCE
#include <dlfcn.h>
#include <stdio.h>

typedef int (*cuda_get_device_count_fn)(int *);

int main(int argc, char **argv)
{
    const char *lib = argc > 1 ? argv[1] : "libcudart.so.13";
    void *h = dlopen(lib, RTLD_NOW | RTLD_LOCAL);
    if (!h) {
        printf("CUDA13_DISCOVERY: LOAD_FAILED %s\n", dlerror());
        return 3;
    }
    cuda_get_device_count_fn get_count =
        (cuda_get_device_count_fn)dlsym(h, "cudaGetDeviceCount");
    if (!get_count) {
        printf("CUDA13_DISCOVERY: SYMBOL_MISSING %s\n", dlerror());
        return 4;
    }
    int n = -1;
    int rc = get_count(&n);
    printf("CUDA13_DISCOVERY: rc=%d n=%d\n", rc, n);
    return 0;
}