# Moore Threads compatibility assessment

The latest live host evidence is in the
[2026-11-30 session 3 audit](live-host-audit-2026-11-30-session3.md). The S30
is bound, but the current boot contains GPU MMU page-fault/XID reports,
firmware command faults and OOM events; the audit therefore ran no GPU tests.
Older hardware validation results below remain historical evidence, not a
current health guarantee. Vendor-support research below was reviewed on
2026-11-12.

## Historical host status — 2026-11-17 (superseded)

The current host is described in the 2026-11-20 report linked above. The
loaded-driver and hardware results in this section are historical.

- Fedora Linux 45 Workstation, x86_64, kernel `7.3.3-300.fc45.x86_64`.
- The MTT S30 is at `0000:01:00.0`, PCI ID `1ed5:0102`, bound to the vendor
  `mtgpu` 3.1.0 driver (`initstate=live`). `/dev/mtgpu.0` and the S30 DRM
  render node `/dev/dri/renderD129` are present.
- IOMMU is enabled (`intel_iommu=on iommu=pt`); the S30 is in IOMMU group 11.
- The Intel UHD Graphics 770 (`i915`) remains the active display GPU; the S30
  does not drive display output. A limited headless Vulkan device/buffer/memory
  path passes.
- MUSA runtime 1.5.4 detects the S30 (`musaInfo`), the vendor `muMemcpyTest`
  passes, the host runtime API passes (`tests/musart-smoke.c`), the 5.2.0
  `mcc` `mp_10` vector-add and compute suite ran on the S30, and a headless
  Vulkan device/buffer/memory probe passed before the later OpenCL kernel Oops
  recorded in the [current state](current-state-2026-11-17.md).

## Vendor support boundary

The current [official MUSA SDK catalog](https://developer.mthreads.com/resources/musa-sdk?tab=overview)
lists the 5.2.0 Linux packages for MTT S5000; it does not list S30 as a 5.2.0
package target. The [S30 product documentation](https://docs.mthreads.com/s30/s30-doc-online/introduction/)
lists UOS, Kylin, Fangde, Ubuntu, and Windows environments, not Fedora. It
describes the S30 as first-generation MUSA. The staged 5.2.0 DKMS source
contains the S30 PCI ID, which confirms device recognition in that source
table only.

The older official MobiMaliang 2.1.1 desktop package also recognizes S30, but
its bundled `mtgpu_core.o_binary` has no IBT notes or `ENDBR64`; objtool
reports 362 `!ENDBR` relocations, and its unmodified source does not compile
against kernel 7.3.3. It is not a safe substitute. See the
[legacy driver/core assessment](driver-porting.md#legacy-s30-desktop-driver-build-probe-2026-11-12).

Moore Threads' [2025 product filing](https://static.cninfo.com.cn/finalpage/2025-11-28/1224831699.PDF)
identifies S30 as SuDi architecture. The official [MUSA 4.3 architecture
guide](https://docs.mthreads.com/musa-sdk/version-4.3.x/programming_guide/Chapter02/)
maps SuDi to `MP_10`, and its [MCC user
manual](https://docs.mthreads.com/musa-sdk/version-4.3.x/api/mcc_um.zh-CN/)
lists `mp_10` as an offload target. This is now confirmed on hardware: the
5.2.0 compiler built `tests/musa-vector-add.mu` for `--offload-arch=mp_10`
and it ran on the S30. The supported combination on this host is driver
`mtgpu` 3.1.0 + MUSA runtime 1.5.4 + MUSA 5.2.0 compiler (`mp_10`). The
separate 5.2.0 *runtime* is not compatible with the 3.1.0 driver ABI
(`sizeof(struct musaDeviceProp)` is 728 bytes in 1.5.4 vs 1032 in 5.2.0) and
must not be substituted for 1.5.4. See the [target evidence
record](../../musa-data/research/official-musa-5.2.0/s30-mp10-target-evidence-2026-11-12.md).

Framework support is separate from the kernel driver and runtime. A working
`torch_musa` or MUSA SDK compiler does not prove the S30 driver works on
Fedora.

## Build and runtime evidence

- A fresh isolated build linked for kernel 7.3.3, with matching vermagic and
  an S30 PCI alias. The latest S30 3.1.0 build logged 5,504
  compiler/objtool warning lines; the resulting module is installed and live
  (`initstate=live`).
- The official MUSA 5.2.0 compiler passed compile-only checks for its default
  `mp_21`–`mp_32` fat binary and explicit `mp_10` output, and went on to
  build `tests/musa-vector-add.mu` for `mp_10`, which ran on the S30
  (`PASS: 1048576 float adds verified on S30`).
- The verifier (`scripts/verify-musa.sh`) reports **13 passed, 0 failed, 1
  skipped**. The skip is Moore Threads OpenCL; the loader sees MVGAL and Intel
  platforms, but no MT ICD. The eight `mp_10` compute checks and the limited
  headless Vulkan buffer/memory probe passed on the S30 before the separate
  archived OpenCL ICD compute probe caused an `mtgpu` kernel Oops. Do not rerun
  that probe; see the failure record in the current state.
- The older observation that `musaInfo` returned error 100, “no MUSA-capable
  device is detected,” applied while the S30 was unbound; it is no longer the
  current state.

## Compatibility conclusion

The S30 PCI ID is recognized by vendor source, the vendor `mtgpu` 3.1.0
driver is live on Fedora 45 + kernel 7.3.3, and a hardware-verified MUSA path
exists (device discovery, vendor copy test, host runtime API, eight compute
operations, vector-add, and a limited headless Vulkan path) from before the
archived OpenCL experiment caused a kernel Oops. Moore Threads OpenCL is
unavailable in the default loader, and the archived ICD must not be used. This
does not validate display rendering, OpenGL, video, `torch_musa`, or general frameworks.
Fedora is not a
vendor-qualified S30 OS, so the stack is verified on this host but not
vendor-qualified. Do not disable IBT/CET, modify vendor-core metadata, or load
another MTGPU module. Broader features and an S30-qualified driver/runtime
matrix are needed before extending the claim.

## 2026-11-26 validation update (Fedora 45 / kernel 7.3.4)

- Host: Fedora 45, kernel `7.3.4-300.fc45.x86_64`, MTT S30 `[1ed5:0102]` bound to `mtgpu` 3.1.0, IOMMU enabled.
- Validated package set on host: `mtgpu-dkms-3.1.0-15.fc45`, `mtgpu-firmware-3.1.0-5.fc45`, `musa-runtime-1.5.4-8.fc45`, `musa-runtime-va-1.5.4-8.fc45`, `musa-sdk-5.2.0-7.fc45`, `musa-toolkit-3.1.0-5.fc45`.
- Live verification: `scripts/check-musa-env.sh` PASS; `scripts/verify-musa.sh --skip-memcpy` **15 passed, 0 failed, 2 skipped** (muMemcpyTest skipped by request; no Moore Threads OpenCL ICD).
- Container install + real-GPU passthrough (podman, disposable Fedora 45 container, host packages untouched): `scripts/test-container-install.sh --skip-memcpy` **13 passed, 0 failed**, `TEST_CONTAINER_INSTALL_STATUS: SUCCESS`.
- COPR `axogm/musa-fedora` enabled chroots: `fedora-43/44/45/rawhide/eln-x86_64`. Validated local-spec packages built successfully for fedora-43-x86_64: mtgpu-firmware 11392834, mtgpu-dkms 11392833, musa-runtime 11392835, musa-toolkit 11392838, musa-sdk 11392839.
- Legacy COPR packages `libmusa` and `libdrm-mtgpu` (5.2.0-1 upload sources, no latest builds) are **not compatible** with the validated 3.1.0+1.5.4 stack and must not be built/installed into it.
- Scope boundary unchanged: verified MUSA compute/runtime/compiler/VAAPI paths on this host; no claim of vendor-qualified Fedora support, OpenCL MT ICD, display rendering, or general framework compatibility without evidence.

## 2026-11-27 second-pass re-verify (Fedora 45 / kernel 7.3.4)

Same boot as [hardware-validation-2026-11-27-reverify](hardware-validation-2026-11-27-reverify.md); every gate was re-run from scratch in a later session of that boot and reproduced its result.

- Validated package set **currently** on the host: `mtgpu-dkms-3.1.0-16.fc45`, `mtgpu-firmware-3.1.0-5.fc45`, `musa-runtime-1.5.4-8.fc45`, `musa-runtime-va-1.5.4-8.fc45`, `musa-sdk-5.2.0-7.fc45`, `musa-toolkit-3.1.0-6.fc45`, `musa-cuda-compat-1.0.0-1.fc45`, `mvgal-0.7.48-1.fc45` (`rpm -qa`). The 3.1.0-15 / 3.1.0-5 figures above were correct for 2026-11-26 and are kept as history.
- `scripts/compute-mode-boot-verify.sh --wait 5` **14 passed / 0 failed / 0 warnings** — udev loaded `mtgpu` on its own (`initstate=live`), `0000:01:00.0` is bound, `/dev/mtgpu.0` and `renderD129` exist, gdm/graphical.target/gnome-shell are live with the driver up, no blacklist anywhere, no `mtgpu` BUG/Oops/NULL-deref and no `Invalid cmd_type` entry this boot, `musaInfo` reports the S30.
- `scripts/check-musa-env.sh` **PASS**; `scripts/verify-musa.sh --skip-memcpy` **15/0/2**; `scripts/s30-perf.sh` **PASS** (best triad 52.0 GB/s at blockDim 1024, two-stream pipeline 1.14x with verified output, 1 cache-config SKIP); `scripts/hardware/test-vaapi.sh` **14/0/0**; `tests/cuda-compat/run.sh` **7/7**; `tests/musa-infer/run.sh` **PASS**; `scripts/test-container-install.sh --skip-memcpy` **13/0**; `scripts/verify-copr-chroots.sh` **24/24** (see next bullet); `scripts/test-toolchain.sh` compile-only **PASS**.
- The COPR gate itself was fixed: its chroot map covered only four of the five chroots enabled in `musa-fedora` (`fedora-43` was added on 2026-11-26 after the map was written), so an earlier **20/20** did not actually assert `fedora-43` there. The map now lists all five chroots for both projects, the gate compares the map against the COPR API's `chroot_repos` on every run so future drift fails instead of shrinking coverage, and the re-run reports **24/24** — all seven artifacts at the expected versions are published for `fedora-43-x86_64` in `musa-fedora` as well.
- `apps/musa-infer --bench` on TinyLlama-1.1B-Chat Q8_0: prompt 12.59 tok/s, generate **12.50 tok/s** over 16 tokens, which matches the figure recorded earlier the same day.
- Journal: **0** `mtgpu` fault/oops/bug entries for the whole boot after all of the above.
- The two transient `musa-cuda-compat` COPR failures (11393017, 11393009) were root-caused in their `builder-live.log.gz`: `%build` died with `make: command not found`. The spec fix landed in `f8a5c98` (`BuildRequires: make gcc musa-runtime = 1.5.4`); builds 11393082/11393083 supersede them and succeeded in all five x86_64 chroots.
- Local RPM signing closed: `signed packages 0/8` → `8/8`, and after a `pkexec rpm --import` of the project key a plain `rpm -K` reports `digests signatures OK` for all eight. See [rpm-signing](rpm-signing.md).

## 2026-11-27 session 4 — musify-text + CMake discovery (cuda-compat 1.0.0-2)

Same boot. This session shipped the last two open CUDA-compatibility items and
re-ran the affected gates. Full record:
[hardware-validation-2026-11-27-session4](hardware-validation-2026-11-27-session4.md).

- New in `musa-cuda-compat-1.0.0-2`: `/usr/bin/musify-text` (CUDA↔MUSA source
  porting derived from the export-verified maps; `--strict`, idempotent,
  byte-identical `m2c` round trip), `/usr/lib64/cmake/musa/`
  (`find_package(MUSA)` config + module mode, `musa_add_executable`/
  `musa_add_library`, S30 defaults `mp_10` + 1.5.4-only link), and the
  generated runtime-ABI pin `musa_rt154_names.h` (undoes the nine SDK header
  version renames for MUSA-named callers, `extern "C"`).
- `tests/cuda-compat/run.sh` **16/0/0** (was 7/7): musified CUDA sources
  compile with `mcc`, link `libmusart.so.1.5`, and run on the S30; the CMake
  gate builds and runs a musified `musa_add_executable` target on the S30.
- `tests/cuda-compat/container-test.sh` **16/0** (was 12/0): the same gates
  pass against the installed RPM layout inside a disposable container with
  the S30 passed through.
- COPR: builds **11397615** (`musa-fedora`) and **11397626**
  (`musa-mtt-s30`) publish `musa-cuda-compat-1.0.0-2` for fedora-43/44/45/
  eln/rawhide x86_64; `scripts/verify-copr-chroots.sh` now asserts it in
  its expectation set — **24/24**.
- Signing key rotated to `BFAB85E6884C116DAA985DF0C2B44B18E3841DC2` after the
  old key proved passphrase-protected against headless use; 8/8 local RPMs
  signed and verified. The `pkexec` imports of the new key into the system
  keyring and of `1.0.0-2` into the host were still awaiting the
  authorization dialog at session end; host remains on `1.0.0-1` (verified,
  functional).

## 2026-12-02 — `mtgpu-dkms` 3.1.0-21 and current live S30 revalidation

- Host baseline: Fedora Linux 45 Workstation, kernel
  `7.3.6-300.fc45.x86_64`, MTT S30 `[1ed5:0102]` bound to `mtgpu`; the Intel
  UHD 770 remains the display device and the S30 runs in headless compute
  mode. The installed package set is `mtgpu-dkms-3.1.0-21`,
  `mtgpu-firmware-3.1.0-5`, `musa-runtime-1.5.4-8`,
  `musa-runtime-va-1.5.4-8`, `musa-sdk-5.2.0-7`,
  `musa-toolkit-3.1.0-6`, and `musa-cuda-compat-1.0.0-4`.
- Release 21 bounds the vendor kernel feature probe to four concurrent
  compiler jobs by default. An isolated 2560 MiB Fedora 45 A/B run showed the
  unbounded variant suffering repeated `cc1` OOM kills while the throttled
  variant completed in 10 seconds without an OOM kill. A separate 3072 MiB
  install gate built `mtgpu.ko.xz` for guest kernel `7.3.6-300.fc45.x86_64`
  and reported **5 passed / 0 failed**; this is local-build installability
  evidence, not published-artifact verification.
- COPR builds `11419389` (`axogm/musa-fedora`) and `11419390`
  (`axogm/musa-mtt-s30`) succeeded for `mtgpu-dkms-3.1.0-21` on
  `fedora-43/44/45/eln/rawhide-x86_64`. The live artifact/version audit
  reports **24 passed / 0 failed** for the eight-package set in both
  projects.
- Live MTT S30 revalidation after the VM gate:
  `scripts/verify-musa.sh --skip-memcpy` **15 passed / 0 failed / 2 skipped**;
  `tests/cuda-compat/run.sh` **17 passed / 0 failed**; and
  `tests/musa-infer/run.sh` **PASS** for CPU/GPU comparison, greedy decode,
  and chat-template output.
- Controlled S30 performance revalidation passed with no new kernel fault:
  pinned H2D 6.3 GB/s, pinned D2H 6.4 GB/s, 2.7 microseconds per launch,
  best effective triad bandwidth 51.4 GB/s at `blockDim=1024`, and 1.14x
  two-stream overlap. The `PreferShared` cache-control API remains unsupported
  by the mp_10 runtime and is explicitly skipped rather than emulated.
- VAAPI revalidation passed **14/0/0**: the S30 advertised 20 profiles, and
  an H.264 encode produced a 425,503-byte bitstream that decoded cleanly. No
  fault was added to the kernel journal during the run.
- Scope boundary remains unchanged: Fedora is not vendor-qualified for the
  S30. The validated paths are GPU detection, driver initialization, memory,
  MUSA compiler/runtime compute, CUDA source/binary compatibility, limited
  CUDA-compat API coverage, headless Vulkan, and the tested MUSA inference
  path. Moore Threads OpenCL, display rendering by the S30, and unqualified
  framework support are not claimed.

## 2026-12-02 — CUDA compat source isolation and current maintenance reverify

- `musa-cuda-compat` was re-released as `1.0.0-4` after a source-staging audit
  found that `create-cuda-compat-sources.sh` copied the maintainer's working
  tree directly. An in-tree test build could therefore place host-built
  `libcuda.so.1`, `libcudart.so.11.0`, and Python bytecode in the SRPM; the
  target `%build` could then treat those files as current instead of compiling
  the shims for the target chroot. The helper now stages source files only and
  fails if those artifacts appear in the archive.
- The release-4 SRPM and binary RPM were built locally. The build log proves
  that both shims were rebuilt from `src/*.S` and `src/*_overrides.c`; the
  resulting RPM passed `rpm -K --nosignature` (`digests OK`). The exact RPM
  payload, extracted without installing over the host package, passed the full
  S30 CUDA compatibility suite **17 passed / 0 failed / 0 skipped**, including
  vector add, streams, FP16, driver API, CMake discovery, `musify-text`, and
  the CUDA-13 export-table ABI regression test.
- COPR builds `11419912` (`axogm/musa-fedora`) and `11419914`
  (`axogm/musa-mtt-s30`) succeeded for all five configured chroots
  (`fedora-43/44/45/eln/rawhide-x86_64`). The live chroot/artifact/version
  audit then passed **24/24** with `musa-cuda-compat` expected at `1.0.0-4`.
- VM-first regression: a Fedora 45 guest clean-install gate using a staged set
  containing the locally built `1.0.0-4` RPM passed **5/0**, including the
  real package scriptlets, DKMS build, and in-guest `mp_10` compile check.
  This is explicitly **local-build installability evidence**. It is not a
  verification of downloaded COPR artifacts: the COPR edge still returned
  HTTP 500 for a direct `1.0.0-4` RPM fetch during this session.
- Harness maintenance removed the ShellCheck errors/warnings in the maintained
  scripts. The fixes include the single-compiler check in `gemv-bench.sh`, a
  correctly quoted VM network argument, removal of dead state, safer source
  staging, and baseline-relative fault detection in
  `s30-hardware-validation.sh` so old journal entries are not misattributed to
  the current test. The remaining ShellCheck findings are informational only.
- A CUDA compatibility run on the live MTT S30 completed without a new kernel
  fault after the test. Existing journal history is preserved; no claim is
  made that the old faults were erased or that the intermittent firmware fault
  has a proven initiating component.
