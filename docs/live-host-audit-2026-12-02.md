# Live host audit — 2026-12-02

This read-only follow-up records the observed host, package, VM, and COPR state
for the MTT S30. It supersedes older descriptions of the live state only;
historical GPU test results remain dated evidence. No host packages, kernel
modules, firmware, boot settings, graphics configuration, or COPR build
configuration were changed during this audit. A read-only configuration/log
snapshot is stored outside this repository at
`/home/axogm/Documents/project/musa-data/host-backups/pre-musa-task-baseline-20261202/`
(the directory is ignored by Git).

## Host and hardware

- Fedora Linux 45 Workstation, x86_64; kernel
  `7.3.6-300.fc45.x86_64`; Secure Boot disabled; kernel command line includes
  `intel_iommu=on iommu=pt`.
- Moore Threads MTT S30 at `0000:01:00.0`, PCI ID `1ed5:0102`, bound to
  `mtgpu`; audio function `1ed5:01ff` is also present. Intel UHD Graphics 770
  (`i915`) is present. Device node `/dev/mtgpu.0` and DRM nodes exist.
- Installed packages: `mtgpu-dkms 3.1.0-21`, `mtgpu-firmware 3.1.0-5`,
  `musa-runtime 1.5.4-8`, `musa-runtime-va 1.5.4-8`, `musa-sdk 5.2.0-7`,
  `musa-toolkit 3.1.0-6`, `musa-cuda-compat 1.0.0-3`.
- Matching firmware images are present under `/lib/firmware/mthreads/`.
  The runtime and SDK/compiler binaries are installed under `/usr/local/musa`
  and `/usr/local/musa-5.2`, respectively.
- Both Git worktrees were clean and synchronized with `origin` before this
  documentation update. Remotes target `TheCreateGM/musa_fedora` and
  `TheCreateGM/musa_data`. `gh auth status` succeeded; `copr-cli whoami`
  returned `axogm`.

## GPU/runtime observations

The existing runtime was queried during the initial inventory:

- MUSA runtime 1.5.4 `musaInfo` detected one MTT S30, reported 8 multiprocessors,
  128-lane warp size, and 3.97 GiB global memory.
- Vendor `muMemcpyTest` completed its 1 GiB test and printed `SUCCESS`.
- MUSA SDK 5.2.0 `musaInfo` returned vendor API error 36 (“API call is not
  supported in the installed MUSA driver”). This is consistent with the
  documented driver/runtime ABI split; it is not evidence that the separate
  5.2.0 runtime should replace the validated 1.5.4 runtime.

These are observations from this session, not a broad stability or feature
qualification. Subsequent full journal inspection found memory pressure/OOM
events, so do not repeat device workloads as part of this audit.

## Current-boot safety findings

Full `journalctl -k -b` inspection showed, during this boot:

- 29 `Purging GPU memory, 0 pages freed, 0 pages still pinned, 2791 pages
  left available` messages, all logged at 03:14:12.
- Two OOM kill events: a `cc1` process killed inside
  `conftest-oldcap1200.scope` at 02:26:27 and a `qemu-system-x86` process killed
  by a global OOM event at 03:14:12. The journal correlates these with memory
  pressure; it does not establish that the GPU driver caused either event.
- No `GPU Page fault`, `XID=1000003`, `BUG:`, or `Oops:` kernel-log lines in
  this boot. The six historical S30 XID/meta-log files on disk are dated
  2026-11-30; they are not new current-boot XIDs.

A bound device and absence of current page-fault lines do not establish GPU
health. Do not unbind/reload/replace `mtgpu`, launch GPU compute/inference/video
workloads, or start a memory-heavy VM/build until after a clean boot and a
reviewed resource/recovery plan. Do not blacklist or hide the device.

## Build, VM, and COPR verification

- RPM spec parse (`rpmspec -P`) succeeded for all specs; all staged source
  archives passed `gzip -t`; maintained shell scripts passed `bash -n`; and
  `git diff --check` passed.
- The locally built `musa-cuda-compat-1.0.0-4.fc45.x86_64.rpm` passed
  `rpm -K --nosignature` (`digests OK`).
- The Fedora 45 clean-install VM gate used the local build closure and reported
  `status=PASS`, `pass=5`, `fail=0`, on guest kernel
  `7.2.11-300.fc45.x86_64`. The installed guest set included
  `musa-cuda-compat-1.0.0-4`. This validates the tested local RPM install and
  DKMS build path in a guest without an S30; it is not GPU execution or
  published-COPR-artifact verification. The VM was powered off at audit time.
- Authenticated COPR build records show `mtgpu-dkms 3.1.0-21` and
  `musa-cuda-compat 1.0.0-4` succeeded in all five configured x86_64 chroots
  (Fedora 43, 44, 45, ELN, Rawhide) in both `musa-fedora` and `musa-mtt-s30`.
  `scripts/verify-copr-chroots.sh` reported 24 passed, 0 failed, covering the
  eight expected package artifacts and newest-version checks in each chroot.
  The COPR artifact download edge was not retested in this audit.

## Compatibility boundary and next safe steps

The existing evidence supports a locally packaged Fedora 45 stack and dated
historical MTT S30 runtime/compiler use; it does not establish vendor-qualified
Fedora support, general CUDA drop-in compatibility, OpenCL, display rendering,
video decode, or framework/LLM support in the current boot. Existing CUDA
compatibility code is an API/source mapping layer, not CUDA ISA translation.

After a clean boot, first reassess kernel logs, OOM history, available RAM/swap,
and the S30 XID records without launching a GPU workload. Continue with
resource-limited, isolated package checks only when host memory headroom is
sufficient. Resume S30 workloads only after the unresolved firmware page-table
fault and memory-pressure questions have an explicit safe test/recovery plan.
