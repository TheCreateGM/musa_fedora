# Live host audit — 2026-11-30 (session 3)

This is a read-only follow-up inventory of the Fedora host and both project
repositories. It supersedes older descriptions of the *live machine state*;
prior successful hardware tests remain dated evidence and are not repeated or
reclassified here. No host package, module, firmware, boot, graphics, or system
configuration was changed during this audit.

## Scope and baseline

- Production checkout: `/home/axogm/Documents/project/musa-fedora`, branch
  `main`, clean at `1e09d3f` before documentation updates; `origin` is
  `TheCreateGM/musa_fedora`.
- Research checkout: `/home/axogm/Documents/project/musa-data`, branch `main`,
  clean at `0c55db7` before documentation updates; `origin` is the private
  `TheCreateGM/musa_data` repository.
- OS: Fedora Linux 45 Workstation, x86_64; running kernel
  `7.3.6-300.fc45.x86_64`; Secure Boot disabled; command line contains
  `intel_iommu=on iommu=pt`, with no `ibt=off` override.
- GPU: Moore Threads MTT S30 PCI `1ed5:0102` at `0000:01:00.0`; HDMI/DP audio
  function `1ed5:01ff`; `mtgpu` is loaded and bound. Intel UHD 770 (`i915`) is
  also present and drives the desktop. The S30 is therefore physically
  available on this host, not passed through from a VM.
- `mtgpu` module: `/lib/modules/7.3.6-300.fc45.x86_64/extra/mtgpu.ko.xz`,
  version string `b0e8209-dirty`, vermagic matches the running kernel, and the
  active PCI device is bound. Driver source/runtime package versions:
  `mtgpu-dkms-3.1.0-20`, `mtgpu-firmware-3.1.0-5`, `musa-runtime-1.5.4-8`,
  `musa-runtime-va-1.5.4-8`, `musa-sdk-5.2.0-7`,
  `musa-toolkit-3.1.0-6`, and `musa-cuda-compat-1.0.0-3`.
- Firmware files for MUSA 1.0.0.0, 1.1.0.0, 1.1.1.0, 2.0.0.0 and the shell
  image are present under `/usr/lib/firmware/mthreads/` and `/lib/firmware/`.
- `musaInfo` at `/usr/local/musa/bin/musaInfo`, MUSA libraries and the
  `mthreads-gmi` command are provided by the installed `musa-runtime` RPM;
  `mcc` is `/usr/local/musa-5.2/bin/mcc`. No `nvcc` or separate
  `musa-smi` command is installed. A bounded, read-only `mthreads-gmi` query
  reported MTT S30, 4 GiB VRAM, PCIe x8 and 44 C at query time. No runtime
  initialization, allocation or kernel was started in this audit.
- Disk: 239 GiB free on the root/home filesystem at initial inspection; RAM
  7.4 GiB total, roughly 3.6–3.8 GiB available, and about 4.3 GiB swap free.
  These figures are transient and should be rechecked before any build.
- The configuration-only host snapshot was written by the existing
  read-only snapshot script to the ignored local path
  `musa-data/host-backups/pre-musa-baseline-20261130-20261130-075834/`.
  It is an ignored host backup, not a tracked source/research artifact.

## Safety findings — no additional GPU work authorized by this evidence

The current boot journal contains more than IRQ-affinity notices:

- 6 `XID=1000003-gpu_memory_page_fault` records and 6 `fw response FAULT`
  entries for `GPU_CDM`.
- 12 `GPU Page fault` report lines, with firmware MMU page-table/page-catalog
  fault details and `FW_PANIC:false` diagnostics.
- 27 `Purging GPU memory, 0 pages freed, 0 pages still pinned, 2791 pages
  left available` messages.
- 2 kernel global OOM kills: `deepai-code` and `Isolated Web Co` were killed
  during this boot. The saved journal shows the first later OOM was invoked
  by a GPU-related worker; the logs inspected here do not prove that an S30
  driver defect caused either OOM.
- A current XID record file exists at
  `/var/log/mtgpu/event_report/0b336cab-1977-ccbe-4e9a-a18ef71961cc/xid_records`
  and now contains records beyond the initial one. Its existence proves the
  documented real-root fix is active; it does not establish fault-free GPU
  operation.

The triggering user submission and root cause of these new MMU faults were
not established. The firmware shows failed command processing and invalid
GPU page-table accesses; do not infer whether the initiating cause is a
specific kernel, runtime, firmware, memory-management, or workload defect
without correlating the original process and vendor diagnostics. The driver
remains loaded, but a bound device is not a passing health test.

**GPU runtime, allocation, kernel, performance, inference, video, Vulkan,
OpenCL, and passthrough-container tests were deliberately not run** in this
audit. Repeated device work while the firmware is reporting page faults and
memory purges risks additional device instability; the OOM history also makes
heavy builds unsafe until system memory pressure is understood. Do not unload,
reload, unbind, rebind, blacklist, or replace `mtgpu` to clear the symptoms.
The device is not blacklisted in the inspected current configuration.

A dated, earlier physical-host record reports successful MUSA 1.5.4 discovery,
`mp_10` kernels, vector-add/compute tests, Vulkan buffer/memory, VA-API H.264
encode and TinyLlama inference, with the Q8_0 GEMV optimization. Those results
are real historical measurements, but the later current-boot XID reports
mean stability is not established by this session. See
[hardware-validation-2026-11-30](hardware-validation-2026-11-30.md) and
[hardware-validation-2026-11-30-session2](hardware-validation-2026-11-30-session2.md).

## Package, build, and repository audit

- Installed RPMs match the documented production stack. `rpm -V` found one
  config-file difference: `/etc/dracut.conf.d/99-musa-mtgpu.conf` differs from
  the `mtgpu-dkms` package payload. The active module-setup file and package
  scripts were not modified. This is an observation to investigate before a
  future update, not an instruction to overwrite the local configuration.
- DKMS reports `mtgpu/3.1.0` installed for kernels 7.3.3, 7.3.4 and 7.3.6.
  It also reports stale/broken `mvgal/0.7.48` registration with missing source,
  alongside `mvgal/0.7.50` installed for 7.3.4 and 7.3.6 with a built/installed
  difference. No DKMS cleanup or repair was attempted.
- The documented one-shot `musa-boot-verify.service` is currently
  `not-found`; do not infer that it is installed/enabled from past records.
  Its absence did not change the current GPU binding.
- Fedora RPM specs: all six `packaging/rpm/SPECS/*.spec` parse with
  `rpmspec -P`. Source tarballs under `packaging/rpm/SOURCES/` pass `gzip -t`.
  All shell scripts under `scripts/`, `tests/`, and `packaging/` pass `bash -n`.
  `git diff --check` and both checkout worktrees were clean before this doc
  update.
- Canonical `packaging/rpm/local-build/RPMS/` currently contains eight RPMs.
  The read-only signing check reports 0/8 signed; this is expected for
  `build-all.sh`'s local unsigned output. `rpm -K --nosignature` reports
  `digests OK` for all eight. A separate staged set in `.tmp/rpmstage20`
  reported `digests signatures OK` for all 8; it is not the canonical build
  output directory. COPR builds are signed by COPR.
- Fedora package/build tools exist: `rpmbuild`, `mock`, `podman`, QEMU/KVM,
  `qemu-img`, `virsh`, and `copr-cli`; `virt-install` and the `libvirt` RPM
  are absent, `virsh list --all` has no VM, and no Fedora ISO or qcow2 guest
  image was found in the checked locations. Rootless Podman is available.
  Prior disposable-container testing passed with S30 passthrough, but that is
  not the required clean VM-first installation test. No VM test was attempted.
- `gh auth status` succeeds as `nnsupermax` with `repo`, `workflow`,
  `read:org`, and `gist` scopes. `gh repo view` succeeds for both target
  remotes, including the private `musa_data` repo. `copr-cli whoami` returns
  `axogm`; COPR credentials are configured.
- A fresh live `verify-copr-chroots.sh` run authenticated, reported successful
  latest build states, and matched each project's API chroot map to five
  enabled x86_64 chroots (`fedora-43`, `fedora-44`, `fedora-45`, ELN and
  Rawhide). All five artifact metadata/version checks completed successfully
  for `musa-fedora`. For `musa-mtt-s30`, the first two chroots
  (`fedora-43`, `fedora-44`) passed before dnf/repoquery exceeded the explicit
  120-second timeout; do not call that partial current run a full pass. The
  previous full 2026-11-30 record reports 24/24 checks across both projects
  (8 expected packages × 5 chroots × 2 projects), including builds
  11408418 and 11408426 for `mtgpu-dkms` 3.1.0-20. The fresh run did not
  submit or change any COPR build.
- No new COPR build was submitted: source RPMs and package payloads were
  unchanged, expected published versions already exist, and this audit found
  current hardware faults. No push or commit was made as part of the initial
  inventory.

## Vendor and architecture boundary

Official vendor material and existing staged package/source research in
`musa-data/research/official-musa-5.2.0/` support the S30 PCI ID in Moore
Threads' driver source and map SuDi to `mp_10`; this is consistent with the
existing on-card `mcc --offload-arch=mp_10` historical tests. It does not
qualify Fedora 45, kernel 7.3.6, the S30 + Intel combination, or MUSA SDK 5.2
runtime compatibility. The validated historical software split is driver
3.1.0 + runtime 1.5.4 + compiler/SDK 5.2.0 targeting `mp_10`; do not replace
the 1.5.4 runtime with the 5.2 runtime. Moore Threads' current published
platform matrix does not list this host combination, and the public SDK
catalog is not an S30-target qualification.

NVIDIA CUDA PTX/SASS and AMD/Intel GPU machine code are not executable on the
MTT S30. Reusing source-level algorithms, standard interfaces, or suitably
licensed host-side code requires individual technical and license review;
there is no technically valid shortcut to adapt vendor ISA binaries. Existing
CUDA-facing work in this repository is a source/API mapping onto MUSA, not a
CUDA hardware emulator or full drop-in CUDA implementation. OpenCL for the
S30, general `torch_musa` support, display output, and hardware video decode
remain unverified or known unsupported as stated in
[limitations](limitations.md).

## Next safe actions

1. Preserve this boot's complete kernel journal, XID records, memory-pressure
   evidence, package/config hashes, and application journal around each XID;
   identify original submission PIDs and the initiating test/workload from
   process/accounting logs without launching additional GPU work.
2. Compare the local dracut config to its package backup and identify the
   source of the stale `mvgal/0.7.48` DKMS registration. Do not change either
   until ownership and rollback are clear.
3. Recheck available RAM, swap, OOM history, and firmware XIDs after a clean
   boot. Keep the S30 bound; do not mask errors or use blacklist/unbind/reload
   workarounds.
4. Establish an isolated Fedora guest first (requires a Fedora image and
   configured QEMU/libvirt workflow), validate package installation there,
   and only resume real-device tests after a driver/vendor-supported recovery
   and memory-safety plan exists. GPU passthrough tests necessarily use the
   physical card and remain withheld for now.
5. Refresh the COPR matrix with an explicitly longer, resource-controlled
   read-only run. Package builds remain unnecessary until a code/package
   change is made.
