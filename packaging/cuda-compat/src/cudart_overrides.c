/* Hand-written runtime-API shim entry points (see cuda_overrides.c for the
 * rationale of why this file exists at all).
 *
 * cudaGetExportTable
 * ------------------
 * MUSA 1.5.4's musaGetExportTable returns MUSA_ERROR_NOT_SUPPORTED (801) for
 * every table id and leaves the caller's pointer untouched (verified with an
 * all-zero, all-0xff, random and the MUPTI id). CUDA's contract on failure is
 * that the table pointer is not usable, so the shim only differs from the
 * generated tail call by clearing *ppExportTable first: a client that ignores
 * the return code then sees NULL ("no table") instead of a stale pointer.
 *
 * SPDX-License-Identifier: MIT
 */
#define _GNU_SOURCE
#include <stddef.h>

typedef struct { unsigned char bytes[16]; } compat_uuid;

#define CUDA_SUCCESS               0
#define CUDA_ERROR_INVALID_VALUE   1
#define CUDA_ERROR_NOT_SUPPORTED 801

extern int musaGetExportTable(const void **ppExportTable, const compat_uuid *id);

int cudaGetExportTable(const void **ppExportTable, const compat_uuid *pExportTableId)
{
    if (!ppExportTable)
        return CUDA_ERROR_INVALID_VALUE;
    *ppExportTable = NULL;

    const void *musa_table = NULL;
    int rc = musaGetExportTable(&musa_table, pExportTableId);
    if (rc != CUDA_SUCCESS)
        return rc;
    *ppExportTable = musa_table;
    return CUDA_SUCCESS;
}
