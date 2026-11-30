// SPDX-License-Identifier: MIT
/*
 * xidroot - prove a kworker can create/open the mtgpu XID paths on the REAL
 * root by resolving through an explicit root instead of AT_FDCWD.
 *
 * Background (docs/root-cause-mtgpu-xid-initramfs-2026-11-27.md): the vendor
 * mtgpu_drv_mkdir() runs in a workqueue, and kernel threads resolve absolute
 * paths against init_fs, whose root is the initramfs rootfs. /var/log/mtgpu
 * therefore does not resolve, and the XID record file is never created.
 *
 * This probe runs the candidate fix in the same kworker context:
 *   1. capture the real root in module_init (process context),
 *   2. open an O_PATH fd on that root,
 *   3. resolve each path level with start_creating_path(root_fd, relpath, ...)
 *      instead of start_creating_path(AT_FDCWD, abspath, ...),
 *   4. open the record file with file_open_root(&real_root, abspath, ...).
 * Everything is confined to /var/tmp/xidroot-probe.
 *
 *   make
 *   pkexec insmod ./xidroot.ko
 *   dmesg | grep XIDROOT
 *   ls -lR /var/tmp/xidroot-probe
 *   pkexec rmmod xidroot
 */
#include <linux/module.h>
#include <linux/namei.h>
#include <linux/fs.h>
#include <linux/file.h>
#include <linux/err.h>
#include <linux/workqueue.h>
#include <linux/dcache.h>
#include <linux/sched.h>
#include <linux/cred.h>
#include <linux/mount.h>
#include <linux/fs_struct.h>
#include <linux/fdtable.h>

#define XIDROOT_DIR "var/tmp/xidroot-probe/sub"

static struct path real_root;
static bool have_root;
static struct work_struct wq;

static void describe(const char *who, const struct path *p)
{
	char *buf = kmalloc(256, GFP_KERNEL);
	char *s = buf ? d_path(p, buf, 256) : ERR_PTR(-ENOMEM);

	pr_err("XIDROOT %s: pid=%d comm=%s root=%s sb_dev=0x%lx type=%s\n",
	       who, current->pid, current->comm,
	       IS_ERR(s) ? "(err)" : s,
	       (unsigned long)p->dentry->d_sb->s_dev,
	       p->mnt->mnt_sb->s_type->name);
	kfree(buf);
}

/* Open an O_PATH fd on the saved real root so start_creating_path() can
 * resolve a relative name against it from any task context. */
static int real_root_fd(void)
{
	struct file *f;
	int fd;

	f = dentry_open(&real_root, O_PATH | O_DIRECTORY | O_CLOEXEC, current_cred());
	if (IS_ERR(f))
		return PTR_ERR(f);

	fd = get_unused_fd_flags(O_CLOEXEC);
	if (fd < 0) {
		fput(f);
		return fd;
	}
	fd_install(fd, f);
	return fd;
}

/* Exactly what mtgpu_drv_mkdir() should do: create the directory if missing,
 * succeed if it already exists. Mirrors do_mkdirat()'s use of the new API. */
static int mkdir_at_fd(int dfd, const char *rel, umode_t mode)
{
	struct path p;
	struct dentry *d, *res;
	int err = 0;

	d = start_creating_path(dfd, rel, &p, LOOKUP_DIRECTORY | LOOKUP_CREATE);
	if (IS_ERR(d)) {
		err = PTR_ERR(d);
		pr_err("XIDROOT mkdir(%s): start_creating_path -> %d\n", rel, err);
		return err;
	}
	if (d_is_positive(d)) {
		pr_err("XIDROOT mkdir(%s): already present on the real root\n", rel);
		end_creating_path(&p, d);
		return 0;
	}
	res = vfs_mkdir(mnt_idmap(p.mnt), d_inode(p.dentry), d, mode, NULL);
	if (IS_ERR(res)) {
		err = PTR_ERR(res);
		pr_err("XIDROOT mkdir(%s): vfs_mkdir -> %d\n", rel, err);
		end_creating_path(&p, d);
		return err;
	}
	pr_err("XIDROOT mkdir(%s): created via root fd (real root)\n", rel);
	end_creating_path(&p, res);
	return 0;
}

static void wq_func(struct work_struct *work)
{
	const char *record = "/var/tmp/xidroot-probe/sub/record.txt";
	struct file *f;
	int fd, err;
	loff_t pos = 0;
	const char *msg = "written by a kworker through an explicit root\n";

	describe("kworker", &current->fs->root);

	fd = real_root_fd();
	if (fd < 0) {
		pr_err("XIDROOT kworker: real_root_fd -> %d\n", fd);
		return;
	}
	pr_err("XIDROOT kworker: real root fd = %d\n", fd);

	err = mkdir_at_fd(fd, "var/tmp/xidroot-probe", 0755);
	if (!err)
		err = mkdir_at_fd(fd, XIDROOT_DIR, 0755);

	/* The record file itself: file_open_root() resolves against a path, not
	 * against current->fs, so it is root-aware too. */
	f = file_open_root(&real_root, record, O_CREAT | O_WRONLY | O_TRUNC, 0600);
	if (IS_ERR(f)) {
		pr_err("XIDROOT kworker: file_open_root(%s) -> %ld\n", record, PTR_ERR(f));
	} else {
		ssize_t n = kernel_write(f, msg, strlen(msg), &pos);

		pr_err("XIDROOT kworker: file_open_root OK, wrote %zd bytes\n", n);
		filp_close(f, NULL);
	}

	close_fd(fd);
	pr_err("XIDROOT kworker: done\n");
}

static int __init xidroot_init(void)
{
	int err;

	pr_err("XIDROOT init\n");
	err = kern_path("/", LOOKUP_FOLLOW, &real_root);
	if (err) {
		pr_err("XIDROOT init: kern_path(/) -> %d\n", err);
		return 0;
	}
	describe("init", &real_root);
	if (!strcmp(real_root.mnt->mnt_sb->s_type->name, "rootfs") ||
	    !strcmp(real_root.mnt->mnt_sb->s_type->name, "tmpfs")) {
		pr_err("XIDROOT init: captured root is the initramfs, refusing\n");
		path_put(&real_root);
		return 0;
	}
	have_root = true;

	INIT_WORK(&wq, wq_func);
	schedule_work(&wq);
	flush_work(&wq);
	return 0;
}
module_init(xidroot_init);

static void __exit xidroot_exit(void)
{
	if (have_root) {
		path_put(&real_root);
		have_root = false;
	}
	pr_err("XIDROOT exit\n");
}
module_exit(xidroot_exit);

MODULE_LICENSE("GPL");
MODULE_DESCRIPTION("Prove root-relative path creation/open for mtgpu XID logging from a kworker");
