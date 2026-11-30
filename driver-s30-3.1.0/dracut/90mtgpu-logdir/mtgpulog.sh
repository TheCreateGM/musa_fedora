#!/bin/sh
# pre-pivot hook of dracut module 90mtgpu-logdir.
#
# Runs with the real root mounted at $NEWROOT, before switch_root. Binds the
# real /var/log/mtgpu over the initramfs path so the mtgpu driver's workqueue
# (which resolves against init_fs, i.e. this initramfs root) writes its XID
# records to the real filesystem.
#
# Everything here is best-effort: a failure must never prevent the boot, so
# each step is guarded and the hook always exits 0.

NEWROOT="${NEWROOT:-/sysroot}"
src="${NEWROOT}/var/log/mtgpu"

# The real directory normally exists: systemd-tmpfiles creates it (mtgpu-dkms
# ships the tmpfiles entry) and the package post-install creates it too. If the
# root is still mounted read-only, this mkdir fails harmlessly.
[ -d "$src" ] || mkdir -p "$src" 2>/dev/null

if [ ! -d "$src" ]; then
    # No real directory to bind to. Create the tree here instead, so the
    # driver finds its directories; the record file then lives in the
    # initramfs (memory) until the driver's create-or-exist mkdir can make it
    # on the real root at the next opportunity.
    mkdir -p /var/log/mtgpu/event_report 2>/dev/null
    exit 0
fi

mkdir -p /var/log/mtgpu 2>/dev/null
mount --bind "$src" /var/log/mtgpu 2>/dev/null

exit 0
