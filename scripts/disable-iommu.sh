#!/usr/bin/env bash
# disable-iommu.sh — remove the MUSA IOMMU boot arguments again.
set -euo pipefail

KVER="${KVER:-$(uname -r)}"
KERNEL="/boot/vmlinuz-${KVER}"

sudo_cmd() { if [[ $EUID -eq 0 ]]; then "$@"; else pkexec "$@"; fi; }

echo "== before =="
sudo_cmd grubby --info="$KERNEL" | grep -E '^args=' || true

sudo_cmd grubby --update-kernel="$KERNEL" --remove-args="intel_iommu=on,iommu=pt"

echo "== removing the flags from /etc/default/grub as well =="
if [[ -f /etc/default/grub ]]; then
    # shellcheck disable=SC2016 # inner script must not expand in this shell
    sudo_cmd bash -c '
        set -euo pipefail
        mkdir -p /var/backups/musa-fedora
        bk="/var/backups/musa-fedora/grub-$(date +%Y%m%d-%H%M%S).bak"
        cp -a /etc/default/grub "$bk"
        sed -i "/^GRUB_CMDLINE_LINUX=/ { s/intel_iommu=on //; s/iommu=pt //; s/ intel_iommu=on//; s/ iommu=pt//; }" /etc/default/grub
        echo "backup: $bk"
    '
    grep '^GRUB_CMDLINE_LINUX=' /etc/default/grub || true
fi

echo "== after =="
sudo_cmd grubby --info="$KERNEL" | grep -E '^args=' || true
echo "Reboot required for the change to take effect."
