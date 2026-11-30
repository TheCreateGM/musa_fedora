// SPDX-License-Identifier: GPL-2.0-only
/*
 * Root-relative path resolution for the mtgpu driver's workqueue file
 * operations. See inc/common/mt-root-path.h for the rationale.
 */
#include <linux/module.h>
#include <linux/namei.h>
#include <linux/fs.h>
#include <linux/file.h>
#include <linux/fdtable.h>
#include <linux/dcache.h>
#include <linux/mount.h>
#include <linux/sched.h>
#include <linux/cred.h>
#include <linux/string.h>

#include "common/mt-root-path.h"

static struct path mt_real_root;
static bool mt_real_root_valid;

/*
 * The initramfs root is a tmpfs-like anonymous superblock. Capturing it would
 * reproduce the very failure this code exists to avoid, so refuse it and stay
 * on the original (unmodified) path resolution.
 */
static bool mt_root_is_initramfs(const struct path *root)
{
	const char *type = root->mnt->mnt_sb->s_type->name;

	return !strcmp(type, "rootfs") || !strcmp(type, "nullfs") ||
	       !strcmp(type, "tmpfs");
}

static int mt_root_capture(void)
{
	struct path root;
	int err;

	err = kern_path("/", LOOKUP_FOLLOW, &root);
	if (err)
		return err;

	if (mt_root_is_initramfs(&root)) {
		path_put(&root);
		pr_info("mtgpu: real root not captured yet (initramfs root), will retry\n");
		return -EAGAIN;
	}

	mt_real_root = root;
	mt_real_root_valid = true;
	pr_info("mtgpu: captured real root for workqueue path resolution (sb_dev=0x%lx)\n",
		(unsigned long)root.dentry->d_sb->s_dev);
	return 0;
}

int mt_root_path_init(void)
{
	if (mt_real_root_valid)
		return 0;

	/* Module init runs in the loading process' context. */
	if (current->flags & PF_KTHREAD)
		return -EAGAIN;

	return mt_root_capture();
}

void mt_root_path_fini(void)
{
	if (!mt_real_root_valid)
		return;

	path_put(&mt_real_root);
	memset(&mt_real_root, 0, sizeof(mt_real_root));
	mt_real_root_valid = false;
}

static bool mt_root_ensure(void)
{
	if (mt_real_root_valid)
		return true;

	/* Retry from any later process-context caller (e.g. a sysfs write). */
	if (current->flags & PF_KTHREAD)
		return false;

	return mt_root_capture() == 0;
}

bool mt_root_path_from_kthread(void)
{
	return (current->flags & PF_KTHREAD) && mt_root_ensure();
}

struct dentry *mt_root_path_create(const char *name, struct path *path,
				   unsigned int flags)
{
	struct file *root_file;
	struct dentry *dentry;
	int fd;

	if (!name || name[0] != '/')
		return ERR_PTR(-EINVAL);
	if (!mt_root_path_from_kthread())
		return ERR_PTR(-EAGAIN);

	root_file = dentry_open(&mt_real_root, O_PATH | O_DIRECTORY | O_CLOEXEC,
				current_cred());
	if (IS_ERR(root_file))
		return ERR_CAST(root_file);

	fd = get_unused_fd_flags(O_CLOEXEC);
	if (fd < 0) {
		fput(root_file);
		return ERR_PTR(fd);
	}
	fd_install(fd, root_file);

	/* Skip the leading '/': the lookup is relative to the captured root fd. */
	dentry = start_creating_path(fd, name + 1, path, flags);

	close_fd(fd);
	return dentry;
}

struct file *mt_root_path_open(const char *name, int flags, umode_t mode)
{
	if (!name || name[0] != '/')
		return ERR_PTR(-EINVAL);
	if (!mt_root_path_from_kthread())
		return ERR_PTR(-EAGAIN);

	return file_open_root(&mt_real_root, name, flags, mode);
}
