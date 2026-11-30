/* SPDX-License-Identifier: GPL-2.0-only */
/*
 * Root-relative path resolution for the mtgpu driver's kernel-workqueue file
 * operations.
 *
 * The vendor core creates its event-report tree and opens the per-device XID
 * record file from a workqueue. Kernel threads resolve absolute paths against
 * init_fs, whose root is the initramfs filesystem, so "/var/log/mtgpu" is
 * looked up in the (by then discarded) initramfs instead of the real root and
 * the XID record file is never created:
 *
 *   mtgpu 0000:01:00.0: Failed to create directory: /var/log/mtgpu, ret = -2
 *   mtgpu 0000:01:00.0: xid_record file create fd failed
 *
 * These helpers capture the real root once, in process context, and resolve
 * absolute paths against it for callers that run in a kernel thread:
 * start_creating_path() through an O_PATH fd on the captured root, and
 * file_open_root() for file opens. Both are exported kernel interfaces that
 * take an explicit root, so no VFS locking or dcache internals are touched.
 *
 * Evidence: tests/xid-root-probe (mechanism), docs/root-cause-mtgpu-xid-
 * initramfs-2026-11-27.md (root cause).
 */
#ifndef MT_ROOT_PATH_H
#define MT_ROOT_PATH_H

#include <linux/types.h>
#include <linux/fs.h>
#include <linux/namei.h>

/* Capture the real root (idempotent). Safe in process context only. */
int mt_root_path_init(void);
void mt_root_path_fini(void);

/* True when a valid real root is captured and the caller is a kthread. */
bool mt_root_path_from_kthread(void);

/*
 * start_creating_path() for an absolute @name resolved against the real root.
 * Fills @path with the parent and returns the last component's dentry exactly
 * like the kernel helper; the caller must pair it with end_creating_path().
 */
struct dentry *mt_root_path_create(const char *name, struct path *path,
				   unsigned int flags);

/* filp_open() for an absolute @name resolved against the real root. */
struct file *mt_root_path_open(const char *name, int flags, umode_t mode);

#endif /* MT_ROOT_PATH_H */
