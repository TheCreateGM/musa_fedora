#!/bin/bash
# dracut module 90mtgpu-logdir — make /var/log/mtgpu resolvable from the
# initramfs root.
#
# The Moore Threads mtgpu driver creates its event-report tree from a kernel
# workqueue. Kernel threads resolve absolute paths against `init_fs`, whose
# root is the initramfs rootfs superblock (sb_dev of the tmpfs, root inode 1);
# switch_root() changes PID 1's root but not init_fs. So the driver's
# /var/log/mtgpu lookup lands in the initramfs — where the directory does not
# exist — instead of on the real filesystem, and the XID record file is never
# created. Proven with the project's own probe module (tests/xid-ctx-probe):
#
#   XIDCTX process: comm=kmod      fs_root=/ sb_dev=0x26 -> EEXIST (success)
#   XIDCTX kworker: comm=kworker/X fs_root=/ sb_dev=0x4  -> ENOENT (failure)
#
# This module bind-mounts the real root's /var/log/mtgpu over the same path in
# the initramfs before the switch, so both contexts reach the same directory
# and the vendor record file is written to the real filesystem.
#
# See docs/root-cause-mtgpu-xid-initramfs-2026-11-27.md.

check() {
    # Needed on every system, whether or not the GPU is present at build time.
    return 0
}

depends() {
    return 0
}

install() {
    # moddir is supplied by dracut's module-setup.sh runtime.
    # shellcheck disable=SC2154
    inst_simple "$moddir/mtgpulog.sh" /usr/libexec/mtgpulog
    inst_hook pre-pivot 50 "$moddir/mtgpulog.sh"
    inst_multiple mkdir mount || :
}
