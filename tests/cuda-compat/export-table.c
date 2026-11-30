/* export-table.c — CUDA export-table ABI contract of the compat shims.
 *
 * Not a CUDA source file: this is a plain C probe that loads the built shims
 * directly and checks the CUDA-ABI guarantees they must keep, because the MUSA
 * implementations of the export tables are shaped differently (see
 * packaging/cuda-compat/src/cuda_overrides.c).
 *
 * Why it matters: CUDA 13's libcudart calls cuGetExportTable during device
 * discovery and calls entry 1 of the returned table as a function if the call
 * succeeded. Before the shim translated the table, that call jumped into
 * libmusa's .data and took SIGSEGV(SEGV_ACCERR) - every CUDA-13 client died.
 *
 * Checks:
 *   1. cuGetExportTable never publishes a table whose entries are not callable.
 *   2. cudaGetExportTable leaves the caller's pointer cleared on failure.
 *   3. Invoking table entry 1 the way CUDA 13 does cannot fault.
 *   4. The ordinary device path through the shim still works (cuInit,
 *      cuDeviceGetCount, cudaGetDeviceCount), so the override did not break the
 *      shim itself.
 *
 * Usage: export-table <compat-root-lib64>
 * Exit 0 when every check passed.
 *
 * SPDX-License-Identifier: MIT
 */
#define _GNU_SOURCE
#include <dlfcn.h>
#include <stdint.h>
#include <stdio.h>
#include <string.h>

typedef struct { unsigned char bytes[16]; } uuid_t;

typedef int (*cuGetExportTable_t)(const void **, const uuid_t *);
typedef int (*cudaGetExportTable_t)(const void **, const uuid_t *);
typedef int (*int_fn)(void);
typedef int (*count_fn)(int *);
typedef int (*cuCount_fn)(int *);

static int failures;

static void check(int cond, const char *what)
{
    printf("  %s  %s\n", cond ? "PASS" : "FAIL", what);
    if (!cond)
        failures++;
}

/* CUDA 13's libcudart queries this id during cudaGetDeviceCount; MUSA 1.5.4
 * returns its MUPTI accessor table for every id it is given. */
static const uuid_t mupti_table_id = {{
    0xf8, 0xcf, 0xf9, 0x51, 0x21, 0x46, 0x8b, 0x4e,
    0xb9, 0xe2, 0xfb, 0x46, 0x9e, 0x7c, 0x0d, 0xd9
}};

static int address_is_executable(uintptr_t addr)
{
    FILE *fp = fopen("/proc/self/maps", "r");
    if (!fp)
        return 0;
    char line[512];
    int found = 0;
    while (!found && fgets(line, sizeof(line), fp)) {
        unsigned long lo, hi;
        char perms[8];
        if (sscanf(line, "%lx-%lx %7s", &lo, &hi, perms) != 3)
            continue;
        if (addr >= lo && addr < hi)
            found = perms[2] == 'x';
    }
    fclose(fp);
    return found;
}

static int table_entries_callable(const void *const *tbl, int n)
{
    int seen = 0;
    for (int i = 0; i < n; i++) {
        if (!tbl[i])
            continue;
        if (!address_is_executable((uintptr_t)tbl[i]))
            return 0;
        seen++;
    }
    return seen > 0;
}

int main(int argc, char **argv)
{
    if (argc != 2) {
        fprintf(stderr, "usage: %s <compat-root-lib64>\n", argv[0]);
        return 2;
    }
    char path[4096];
    snprintf(path, sizeof(path), "%s/libcuda.so.1", argv[1]);
    void *cuda = dlopen(path, RTLD_NOW | RTLD_LOCAL);
    if (!cuda) {
        fprintf(stderr, "dlopen %s: %s\n", path, dlerror());
        return 2;
    }
    snprintf(path, sizeof(path), "%s/libcudart.so.11.0", argv[1]);
    void *cudart = dlopen(path, RTLD_NOW | RTLD_LOCAL);
    if (!cudart) {
        fprintf(stderr, "dlopen %s: %s\n", path, dlerror());
        return 2;
    }

    cuGetExportTable_t cu_get = (cuGetExportTable_t)dlsym(cuda, "cuGetExportTable");
    cudaGetExportTable_t rt_get = (cudaGetExportTable_t)dlsym(cudart, "cudaGetExportTable");
    check(cu_get && rt_get, "both shims export their export-table entry point");
    if (!cu_get || !rt_get)
        return 1;

    /* 1. Driver-side table must be either NULL or an array of functions. */
    const void *tbl = (const void *)0x1;
    int rc = cu_get(&tbl, &mupti_table_id);
    printf("        cuGetExportTable(mupti id) -> ret=%d table=%p\n", rc, tbl);
    check(rc != 0 && tbl == NULL, "cuGetExportTable reports the MUSA table as unsupported");
    check(tbl == NULL || table_entries_callable(tbl, 8),
          "cuGetExportTable publishes only callable entries");

    /* 2. Runtime-side table must be cleared on failure. */
    const void *rt_tbl = (const void *)0x1;
    int rt_rc = rt_get(&rt_tbl, &mupti_table_id);
    printf("        cudaGetExportTable(mupti id) -> ret=%d table=%p\n", rt_rc, rt_tbl);
    check(rt_rc != 0 && rt_tbl == NULL,
          "cudaGetExportTable clears the table pointer on failure");

    /* 3. Replay the CUDA 13 call pattern: call entry 1 when a table came back. */
    const void *tbl2 = (const void *)0x1;
    int rc2 = cu_get(&tbl2, &mupti_table_id);
    if (rc2 == 0 && tbl2) {
        int_fn entry1 = (int_fn)((const void *const *)tbl2)[1];
        if (entry1) {
            entry1();
            check(1, "table entry 1 is callable (CUDA 13 discovery path)");
        } else {
            check(1, "table entry 1 is NULL (CUDA 13 discovery path skips it)");
        }
    } else {
        check(1, "no table published, so CUDA 13 never calls an entry");
    }

    /* 4. The normal device path through the shim must still work. */
    int cu_init = ((int (*)(unsigned))dlsym(cuda, "cuInit"))(0);
    int cu_count = -1;
    cuCount_fn cu_get_count = (cuCount_fn)dlsym(cuda, "cuDeviceGetCount");
    cu_get_count(&cu_count);
    check(cu_init == 0 && cu_count == 1,
          "cuInit + cuDeviceGetCount through the shim report the S30");
    int count = -1;
    count_fn get_count = (count_fn)dlsym(cudart, "cudaGetDeviceCount");
    int gcr = get_count(&count);
    printf("        cudaGetDeviceCount -> ret=%d n=%d\n", gcr, count);
    check(gcr == 0 && count == 1,
          "cudaGetDeviceCount through the shim reports the S30");

    printf("EXPORT_TABLE_STATUS: %s\n", failures ? "FAIL" : "PASS");
    return failures ? 1 : 0;
}
