/* Hand-written driver-API shim entry points.
 *
 * Everything else in libcuda.so.1 is a generated ABI-identical tail call onto
 * libmusa (see gen-cuda-compat.py). The functions here need real logic because
 * the MUSA implementation is not a drop-in for the CUDA ABI.
 *
 * cuGetExportTable
 * ----------------
 * CUDA's export tables are arrays of function pointers:
 *
 *     CUresult cuGetExportTable(const void **ppExportTable, const CUuuid *id);
 *     table[i] is a callable function pointer
 *
 * MUSA 1.5.4's muGetExportTable ignores the table id entirely (verified: four
 * different UUIDs return the same table, always MUresult 0) and returns an
 * array of pointers to MUPTI accessor *structs*:
 *
 *     tbl[i]              -> a .data object, not callable
 *     tbl[i][0..n]        -> the real entry points
 *
 * A CUDA client that calls tbl[i] as a function therefore jumps into libmusa's
 * .data section and takes SIGSEGV(SEGV_ACCERR) on the instruction fetch. That
 * is exactly what CUDA 13's libcudart does during device discovery
 * (cudaGetDeviceCount -> init_once -> cuGetExportTable, then call tbl[1]); the
 * crash killed every `ollama` runner on this host.
 *
 * The shim therefore validates the table it got before publishing it: every
 * non-NULL entry of a CUDA-ABI table must point into an executable mapping.
 * MUSA's MUPTI table fails that test, so CUDA clients get
 * CUDA_ERROR_NOT_SUPPORTED with *ppExportTable set to NULL - the optional
 * interface is reported unavailable instead of handing out callable-looking
 * data pointers. A future driver that returns genuine function pointers is
 * forwarded unchanged.
 *
 * MUPTI clients are unaffected: they link libmusa directly and never see this
 * shim.
 *
 * SPDX-License-Identifier: MIT
 */
#define _GNU_SOURCE
#include <stdio.h>
#include <string.h>
#include <stdint.h>
#include <stdlib.h>

typedef struct { unsigned char bytes[16]; } compat_uuid;

/* CUDA driver API result codes used here. */
#define CUDA_SUCCESS               0
#define CUDA_ERROR_INVALID_VALUE   1
#define CUDA_ERROR_NOT_SUPPORTED 801

/* Number of leading entries validated. MUSA 1.5.4 publishes eight MUPTI
 * accessor groups; a CUDA-ABI table is an array of function pointers, so
 * checking the same window is enough to tell the two layouts apart. */
#define EXPORT_TABLE_WINDOW 8

extern int muGetExportTable(const void **ppExportTable, const compat_uuid *id);

/* Largest mapping base seen while parsing /proc/self/maps; used to reject
 * addresses that are not inside any mapping before the containment test. */
static int address_is_executable(uintptr_t addr)
{
    FILE *fp = fopen("/proc/self/maps", "r");
    if (!fp)
        return 0;
    char line[512];
    int found = 0;
    while (!found && fgets(line, sizeof(line), fp)) {
        unsigned long lo = 0, hi = 0;
        char perms[8];
        /* "start-end perms offset dev inode path" */
        if (sscanf(line, "%lx-%lx %7s", &lo, &hi, perms) != 3)
            continue;
        if (addr < lo || addr >= hi)
            continue;
        found = (perms[2] == 'x');
    }
    fclose(fp);
    return found;
}

/* A table is CUDA-ABI compatible when its entries are functions. */
static int table_is_cuda_abi(const void *const *tbl)
{
    int checked = 0;
    for (int i = 0; i < EXPORT_TABLE_WINDOW; i++) {
        uintptr_t entry = (uintptr_t)tbl[i];
        if (entry == 0)
            continue;
        if (!address_is_executable(entry))
            return 0;
        checked++;
    }
    return checked > 0;
}

int cuGetExportTable(const void **ppExportTable, const compat_uuid *pExportTableId)
{
    if (!ppExportTable)
        return CUDA_ERROR_INVALID_VALUE;
    *ppExportTable = NULL;

    const void *musa_table = NULL;
    int rc = muGetExportTable(&musa_table, pExportTableId);
    if (rc != CUDA_SUCCESS)
        return rc;                     /* propagate the MUSA driver's code */
    if (!musa_table)
        return CUDA_ERROR_NOT_SUPPORTED;
    if (!table_is_cuda_abi((const void *const *)musa_table))
        return CUDA_ERROR_NOT_SUPPORTED;
    *ppExportTable = musa_table;
    return CUDA_SUCCESS;
}
