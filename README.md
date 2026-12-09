# MUSA on Fedora — MTT S30

> **Fault status (updated 2026-12-09):** the intermittent S30 compute
> page fault recorded in the [session 3 live audit](docs/live-host-audit-2026-11-30-session3.md)
> has been root-caused — see
> [root-cause-gpu-page-fault-2026-11-30](docs/root-cause-gpu-page-fault-2026-11-30.md).
> The fault is a firmware MMU page-table read fault during CDM compute
> submission (`XID=1000003-gpu_memory_page_fault SEV=warn`, `FW_PANIC:false`);
> the firmware recovers and the device continues to function. It is not a
> deterministic kernel out-of-bounds (static bounds analysis + 21 controlled
> `gemv_bench` runs, 0 new faults, numerically correct). No driver or firmware
> code was changed in response; a deterministic reproducer under memory
> pressure is still open. The 2026-12-04 boot, the 2026-12-07 kernel
> 7.3.7 boot, and the 2026-12-09 kernel 7.3.8 post-reboot boot all show the
> driver bound and a zero-match kernel scan for page
> faults, XID, `FW_PANIC`, Oops and OOM; that
> absence is not proof of elimination. The CUDA 13 discovery path is now
> gated: it fails cleanly with `rc=35` (insufficient driver) instead of
> `SIGSEGV`. GPU workloads remain limited to the controlled tests in
> `tests/` until the reproducer closes the item.

MUSA driver/runtime packaging and test sources for the **Moore Threads MTT S30**
(`1ed5:0102`) on Fedora. The host is Fedora 45 / kernel `7.3.8-300.fc45.x86_64`.
The latest controlled live verification is the
[2026-12-09 host audit](docs/live-host-audit-2026-12-09.md): the 2026-12-08
IOMMU-loss repair (see [root-cause-iommu-loss-2026-12-08](docs/root-cause-iommu-loss-2026-12-08.md))
now survives reboot on kernel 7.3.8 with the full gate ladder at parity
(env PASS, verify 15/0/2, CUDA-compat 18/0/0, perf PASS, toolchain PASS,
VA-API 14/0/0, inference PASS, COPR 24/24), and `scripts/enable-iommu.sh`
now also keeps `/etc/default/grub` in sync so future kernel installs
inherit the flags. The previous verification is the
[2026-12-07 host audit](docs/live-host-audit-2026-12-07.md): after the Fedora
kernel update to 7.3.7, the installed `mtgpu-dkms` 3.1.0-21 stack (DKMS
auto-rebuild, no package or config change) re-passes the environment, runtime
(15/0/2), CUDA-compat (18/0/0), perf, toolchain, VA-API (14/0/0), inference
and COPR-chroot (24/24) gates identically to the
[2026-12-04 baseline](docs/live-host-audit-2026-12-04.md) on a clean boot with
zero fault/OOM journal matches. The first boot with
`mtgpu-dkms` 3.1.0-20 is
[hardware validation 2026-11-30](docs/hardware-validation-2026-11-30.md);
its harness root causes are in
[root-cause-verify-harness-2026-11-30](docs/root-cause-verify-harness-2026-11-30.md).
The earlier [session 3 live audit](docs/live-host-audit-2026-11-30-session3.md)
is the record of the GPU MMU faults and OOM events; it is no longer the
current-boot state. An earlier baseline covering device binding, COPR status
and the original Ollama CUDA-13 discovery failure is in
[live-baseline-2026-11-27-session5](docs/live-baseline-2026-11-27-session5.md).
Since **2026-11-24** the host runs with **compute mode enabled**: the boot-time
`blacklist mtgpu` has been removed (with a full backup and a `disable` path), so
udev binds the S30 on a normal boot. The change is recorded in
[compute-mode-enabled-2026-11-24](docs/compute-mode-enabled-2026-11-24.md); the
boot-time block remains available for hosts that want the S30 unbound by
default (`scripts/compute-mode.sh disable`). See the
[2026-11-24 hardware run](docs/hardware-validation-2026-11-24-load-test.md),
[current S30 suite record](docs/hardware-validation-2026-11-23-suite-verify.md),
[full host status](docs/current-state-2026-11-20.md), and the
[Live USB validation/build report](docs/session-2026-11-23-live-usb-validation.md).
For the repair of the installed system's disk boot (GDM crash caused by the
old base package shipping vendor Mesa DRI drivers), see
[the 2026-11-23 boot fix](docs/boot-fix-2026-11-23.md).

### Updates — 2026-12-09 (kernel 7.3.8 post-reboot verification + IOMMU script hardening)

- The host rebooted into kernel `7.3.8-300.fc45.x86_64` with
  `intel_iommu=on iommu=pt` active (13 IOMMU groups), closing the open
  item from the 2026-12-08 audit. The full controlled ladder re-passes
  at parity with 2026-12-07: env PASS, `verify-musa --skip-memcpy`
  15/0/2 (full run incl. `muMemcpyTest` also PASS), CUDA-compat 18/0/0
  with CUDA 13 `rc=35` clean refusal, `s30-perf` PASS (1 skipped),
  toolchain PASS, VA-API 14/0/0, inference PASS, COPR 24/24. Boot
  journal has zero fault/XID/OOM matches before and after the ladder.
  Record: [live-host-audit-2026-12-09](docs/live-host-audit-2026-12-09.md).
- `scripts/enable-iommu.sh` now also adds the IOMMU flags to
  `GRUB_CMDLINE_LINUX` in `/etc/default/grub` (backed up, idempotent)
  so future kernel installs cannot re-drop them — the 2026-12-08 root
  cause. `scripts/disable-iommu.sh` removes them from both places.
  The scripts are not shipped in any RPM, so no COPR rebuild is needed.

### Updates — 2026-12-07 (kernel 7.3.7 migration re-verify)

- Normal reboot into the new Fedora kernel `7.3.7-300.fc45.x86_64`; the S30
  bound automatically at boot (post-reboot recovery), DKMS had auto-built
  `mtgpu 3.1.0` for the new kernel, and no package, config, module-parameter
  or source change was needed. The full controlled gate reproduced the
  2026-12-04 baseline exactly (env PASS, verify 15/0/2, CUDA-compat 18/0/0,
  CUDA 13 `rc=35` clean refusal, perf PASS, toolchain PASS, VA-API 14/0/0,
  inference PASS, COPR 24/24). Record:
  [live-host-audit-2026-12-07](docs/live-host-audit-2026-12-07.md) with the
  read-only snapshot at
  `musa-data/host-backups/pre-kernel737-reverify-20261207-025207/`.
- Small host maintenance in this pass: the stale `mvgal/0.7.48` /
  `mvgal/0.7.50` DKMS trees (broken source symlinks left by package
  upgrades, unfixable via `dkms remove`) were deleted; `dkms status` is now
  clean on all three installed kernels. Closing the 12-01 session item.
- The memory-pressure arm of the page-fault reproducer remains the one open
  root-cause item; everything else is green on three consecutive kernels
  (7.3.4 / 7.3.6 / 7.3.7).

### Updates — 2026-12-04 (fresh full gate + CUDA 13 clean-failure gate)

- Read-only baseline plus controlled re-validation recorded in
  [live-host-audit-2026-12-04](docs/live-host-audit-2026-12-04.md). Host is
  Fedora 45 / kernel `7.3.6-300.fc45.x86_64`; the S30 (`1ed5:0102`) is bound
  to `mtgpu` 3.1.0-21 with `/dev/mtgpu.0` and render node
  `/dev/dri/renderD129`. The boot journal has **zero** matches for page
  faults, XID, `FW_PANIC`, Oops, `warn_alloc` or OOM.
- Full gate on this boot: `check-musa-env` **PASS**;
  `verify-musa --skip-memcpy` **15/0/2**; `tests/cuda-compat/run.sh`
  **18/0/0**; `s30-perf` **PASS (1 skipped)**; `test-toolchain`
  **COMPILE_ONLY_STATUS: PASS**; `test-vaapi` **14/0/0**;
  `tests/musa-infer/run.sh` **PASS**; `verify-copr-chroots` **24/24**.
- New CUDA 13 discovery gate in `tests/cuda-compat/run.sh` (probe source
  `tests/cuda-compat/cuda13-discovery.c`). It loads the host's real CUDA 13
  libcudart and calls `cudaGetDeviceCount` through the compat shims. Result on
  this host: `rc=35 n=-1` (`cudaErrorInsufficientDriver`), **no SIGSEGV**.
  The gate accepts any clean CUDA return and fails only on a crash; it is
  skipped when no CUDA 13 libcudart is present (override with `CUDA13_RT`).
  CUDA 13 device execution is still not supported, only safe refusal.
- `mtgpu-dkms` 3.1.0-21 and `musa-cuda-compat` 1.0.0-4 are the installed and
  published versions; all five Fedora chroots report succeeded.

### Updates — 2026-12-02 (host audit + CUDA compat source isolation)

- Read-only host baseline recorded in
  [live-host-audit-2026-12-02](docs/live-host-audit-2026-12-02.md), with the
  configuration/log snapshot at `musa-data/host-backups/pre-musa-task-baseline-20261202/`.
  The host is Fedora 45 / kernel 7.3.6 with S30 PCI `1ed5:0102` bound to
  `mtgpu`. Runtime 1.5.4 detected the card and vendor 1 GiB `muMemcpyTest`
  passed; SDK 5.2.0 `musaInfo` returned expected driver-API error 36. This was
  not broad GPU validation. The current boot has GPU-memory purge messages and
  two OOM kills, so further S30 workloads and memory-heavy VM tests are
  withheld; no current-boot GPU page-fault/XID/Oops lines were found.
- COPR currently reports the `mtgpu-dkms 3.1.0-21` and
  `musa-cuda-compat 1.0.0-4` builds succeeded in all five configured x86_64
  chroots in both projects. `verify-copr-chroots.sh`: **24/24**. A Fedora 45
  local-RPM VM install gate including `musa-cuda-compat 1.0.0-4` reported
  **5/0**; this guest had no S30 and proves package installability only.

- `musa-cuda-compat` is now `1.0.0-4`. Its source staging no longer copies
  host-built shim `.so` files or Python bytecode into the SRPM; the target
  chroot must compile the jump shims from `src/*.S` and the C overrides. The
  exact locally built RPM passed `rpm -K` and the full live-S30 CUDA suite
  **17/0/0**.
- COPR builds **11419912** and **11419914** succeeded in all five configured
  chroots; `verify-copr-chroots.sh` reports **24/24** with the new expected
  version. A Fedora 45 clean-install VM gate using the staged local RPM set
  (including `1.0.0-4`) passed **5/0**. This is local-build installability
  evidence; COPR RPM downloads remain upstream-blocked with HTTP 500.
- ShellCheck errors/warnings found in the maintained scripts were fixed, and
  the hardware validation ladder now compares against a baseline journal so
  old faults are not attributed to the current run. Details:
  [compatibility](docs/compatibility.md#2026-12-02--cuda-compat-source-isolation-and-current-maintenance-reverify).

### Updates — 2026-12-01 (fault-reproducer soak: 26 400 CDM runs, 0 faults)

- **`scripts/s30-soak-repro.sh` implements the root-cause doc's step 1** — a
  bounded reproducer soak with a kernel/xid fault watcher that stores every
  event with its memory-pressure state, a capped memory-pressure arm
  (`tests/soak/memhog.c` inside a `MemoryMax`-limited systemd scope so oomd can
  only kill the pressure scope), and wave-driven `gemv_bench` load that stops
  on the first fault. Record:
  [session-2026-12-01-soak-repro](docs/session-2026-12-01-soak-repro.md).
- **First run: `SOAK_STATUS: PASS`** — 3776 waves ≈ 26 400 GEMV executions on
  the S30 in 20 minutes, **0 new kernel faults**, `musaInfo rc=0` after. The
  pressure arm declined to arm (MemAvailable 1104 MiB < 2500 MiB floor), so the
  memory-pressure trigger remains the one uncovered variable.

### Updates — 2026-12-01 (VM gate FAIL root-caused: corrupt staged RPMs + Copr edge outage)

- **The VM install gate's `pass=1 fail=3` is root-caused with byte-level
  evidence:** two staged RPMs (`musa-runtime-1.5.4-8`, `musa-sdk-5.2.0-7`) had
  intact COPR-signed headers but corrupted payloads — `rpm -Kv` shows `Payload
  SHA256 digest: BAD` on the *host*, and the whole-file sha256 matches neither
  checksum COPR publishes. The corrupt bytes came from the COPR download edge,
  which is currently answering HTTP 500 for every RPM artifact (repodata still
  serves). The guest's install transaction correctly refused the bad packages;
  everything else in the guest run is cascade. Record:
  [session-2026-12-01-vm-gate-corruption](docs/session-2026-12-01-vm-gate-corruption.md).
- **The host system is unaffected:** `rpm -V musa-runtime musa-sdk` is silent,
  the driver is bound this boot with no new fault entries.
- **`scripts/test-vm-install.sh` hardened:** staged-closure integrity gate
  (rpm digest self-check + published-checksum match + verified re-fetch), a
  journal-noise filter for the guest report, and in-guest dracut diagnostics
  (the one open guest item: kernel-install's initramfs build for 7.3.6 failed
  with no diagnosable error — the next run will print the real cause).
- **Blocked upstream:** Copr artifact GETs return 500 (lighttpd) across
  projects; the VM gate re-run and the closure re-fetch wait on that edge. The
  COPR *API* (monitoring, `copr-cli`) still works.

### Updates — 2026-11-30 (session 2: boot gate closed + 1.99x faster LLM inference)

- **The corrected boot gate now passes under real systemd: 19 passed, 0
  failed, 0 warnings.** The one-shot `musa-boot-verify.service` was started
  directly on this boot, so the outstanding "one clean systemd run" item is
  closed with evidence
  (`/var/log/musa-fedora/compute-mode-boot-20261130T063032Z.log`,
  `RESULT: PASS — MUSA compute mode survived the reboot`). The earlier
  `17/1/1` result came from the pre-fix script that was still on disk at
  04:46; the harness defects it exposed are documented in
  [root-cause-verify-harness-2026-11-30](docs/root-cause-verify-harness-2026-11-30.md).
- **LLM inference on the S30 is now 1.99x faster: 12.40 → 24.68 tok/s**
  (TinyLlama-1.1B Q8_0, same host, same model, byte-identical output). The
  Q8_0 GEMV kernel was rewritten for the S30's actual hardware: one 128-lane
  warp per row, 16-byte payload loads, one fp16 scale conversion per 16
  weights, and a 32-lane segmented shuffle reduction combined through shared
  memory. The GEMV itself went from 14.9 → 28.4 GB/s against a **measured**
  streaming-read roofline of 54.6–58.6 GB/s. Design, measurements, rejected
  variants and a benchmark-methodology error that briefly inflated the
  numbers are in
  [s30-gemv-optimization](docs/s30-gemv-optimization.md); the benchmark is
  reproducible with `tests/musa-infer/gemv-bench.sh`.
- **mp_10 facts measured rather than assumed:** the hardware warp is 128
  lanes, `__shfl_down_sync` is 32-lane segmented, and `__MUSA_ARCH__` is 100 —
  which puts the SDK's tensor-core MMA intrinsics (`>= 800`) out of reach on
  this GPU while `__dp4a` is available but unusable against fp32
  activations.
- **Gate battery on this boot:** `verify-musa.sh --skip-memcpy` 15/0/2,
  `tests/cuda-compat/run.sh` 17/0/0, `tests/musa-infer/run.sh` PASS,
  `s30-perf.sh` PASS, `test-vaapi.sh` 14/0/0, `verify-copr-chroots.sh` 24/24
  (all eight packages current and `state=succeeded` in all five chroots of
  both COPR projects). Record:
  [hardware-validation-2026-11-30-session2](docs/hardware-validation-2026-11-30-session2.md).

### Updates — 2026-11-30 (session: 3.1.0-20 post-reboot evidence + harness root causes)

- **`mtgpu-dkms 3.1.0-20` is proven on the first boot that carried it**
  (boot 04:46 UTC): the journal shows `MTGPU Driver Version: b0e8209-dirty`
  and the new `mtgpu: captured real root for workqueue path resolution
  (sb_dev=0x26)` at 04:46:10, and the on-disk
  `/var/log/mtgpu/event_report/<uuid>/xid_records` was written at **04:46:13**
  (32 bytes, `XID` header + device UUID). The four `-ENOENT` lines the driver
  logged at every boot before (`Failed to create directory …, ret = -2`,
  `xid_record file create fd failed`) are absent from this boot's 1385-line
  kernel log. Record:
  [hardware-validation-2026-11-30](docs/hardware-validation-2026-11-30.md).
- **The gate that reported this boot as 17/1/1 was wrong twice, and both
  defects are fixed.** (1) `producer | grep -q` under `set -o pipefail`
  returns **141 on a match** — `grep -q` closes the pipe, the producer dies of
  SIGPIPE — so the `captured real root` check warned exactly when the fix was
  present, and, worse, the `modprobe -c` blacklist and `Invalid cmd_type`
  scans **failed open** (2.2 MB and 125 KB producers, both over the 64 KiB
  pipe buffer; proven with an A/B run). (2) the `graphical.target` poll waits
  on a target that cannot activate until this very service's
  `WantedBy=multi-user.target` job finishes — a self-block that made the check
  fail on 11-24, 11-26 and 11-30 regardless of the desktop, which the
  11-25 record mistook for a startup race. Fixed with capture-then-match
  (the idiom `test-vaapi.sh` already used), a single file-backed kernel-log
  read with an empty-read guard, and job self-exclusion in `list-jobs`.
  Root cause and proofs:
  [root-cause-verify-harness-2026-11-30](docs/root-cause-verify-harness-2026-11-30.md).
- **Re-verification after the fixes:** live gate replay **18/0/0** (6b now
  `[ OK ] driver captured the real root at module init`), the same replay
  against a stubbed boot state **18/0/0** (self-exclusion branch),
  `verify-musa.sh
  --skip-memcpy` **15/0/2**, `tests/cuda-compat/run.sh` **17/0/0** (its ABI
  gate now reads the relocation table once per library instead of once per
  symbol), and `verify-copr-chroots.sh` **24/24** — `mtgpu-dkms` 3.1.0-20 and
  the full 8-package set at the expected versions in all 5 chroots of both
  projects. Other gates on the same boot: `check-musa-env.sh` **PASS**,
  `s30-perf.sh` **PERF_STATUS: PASS** (pinned H2D 6.3 / D2H 6.5 GB/s,
  2.7 µs/launch, 52.0 GB/s triad, 1.14× overlap, no new mtgpu kernel
  message), `tests/musa-infer` **PASS** (TinyLlama-1.1B Q8 on the S30) and
  `test-vaapi.sh` **14/0/0** (H.264 encode round trip). One clean
  *systemd* run of the corrected gate is still owed at the next boot; the
  one-shot unit is re-armed for it.

### Updates — 2026-11-27 (session 4: musify-text + CMake discovery)

- **The CUDA-compatibility layer is now a full porting toolchain in
  `musa-cuda-compat-1.0.0-2`.** New `/usr/bin/musify-text` ports CUDA source
  to MUSA (name table derived from the export-verified generated maps; every
  rewrite maps to a symbol MUSA 1.5.4 actually exports; `--strict` fails on
  residual CUDA tokens; `m2c` round trip is byte-identical) and
  `/usr/lib64/cmake/musa/` makes `find_package(MUSA)` +
  `musa_add_executable(target kernel.mu)` work out of the box in module and
  config mode — pinned to the validated split: `mcc` 5.2.0, runtime 1.5.4,
  `mp_10`. A generated `musa_rt154_names.h` undoes the nine SDK versioned
  renames (`musaGetDeviceProperties→_v2`, …) for MUSA-named callers.
  Gates: `tests/cuda-compat/run.sh` **16/0/0** and
  `tests/cuda-compat/container-test.sh` **16/0**, both hardware-run on the
  S30 including a musified binary asserting `NEEDED libmusart.so.1.5`.
  COPR builds 11397615/11397626 publish 1.0.0-2 in all five x86_64 chroots
  of both projects; `verify-copr-chroots.sh` now asserts it (**24/24**).
  The local signing key rotated (`BFAB85E6884C116DAA985DF0C2B44B18E3841DC2`)
  after the old one proved passphrase-protected against headless use.
  Record: [hardware-validation-2026-11-27-session4](docs/hardware-validation-2026-11-27-session4.md).

### Updates — 2026-11-27 (second pass: gate coverage + RPM signing)

- **`verify-copr-chroots.sh` closed a coverage hole: 20/20 → 24/24.** The gate's
  chroot map still had four chroots for `musa-fedora`, but the COPR API
  (`chroot_repos`) shows **five** enabled in both projects — `fedora-43` had
  been enabled on 2026-11-26 after the map was written. The map now includes
  `fedora-43-x86_64`, and the gate cross-checks its own map against the live
  API on every run so drift fails loudly. Re-run result: **24/24**, including
  all seven expected artifacts at the expected versions for `fedora-43` in
  `musa-fedora`.
- **Local RPM signing closed: `0/8` → `8/8`, plus a host-wide trust rollout.**
  All eight local-build RPMs (`mtgpu-dkms` 3.1.0-16 … `musa-cuda-compat`
  1.0.0-1) signed with the project key, then the public key imported with
  `pkexec rpm --import` (absolute path required), so a plain `rpm -K` now
  reports `digests signatures OK` for all eight. Payloads stayed byte-identical
  to the `.unsigned` backups. Record: [rpm-signing](docs/rpm-signing.md).
- **Every gate re-ran and reproduced today's numbers on the same boot:**
  `verify-musa.sh --skip-memcpy` **15/0/2**, `s30-perf.sh` **PASS** (52.0 GB/s
  triad, 1.14× pipeline), `test-vaapi.sh` **14/0/0**, `tests/cuda-compat/run.sh`
  **7/7**, `tests/musa-infer/run.sh` **PASS** (12.50 tok/s), container install
  **13/0**, toolchain compile-only **PASS**, **0 mtgpu kernel faults**.
- **The two failed `musa-cuda-compat` builds were root-caused.** 11393017,
  11393009 (musa-fedora) and 11393010 (musa-mtt-s30) all die at `make:
  command not found` because that SRPM carried no `BuildRequires`; spec fix
  `f8a5c98` and successors 11393068/11393082/11393083 confirmed green. Evidence:
  `musa-data/research/cuda-compat-copr-build-failure-2026-11-27.md`.

### Updates — 2026-11-27 (full-gate re-verify)

- **Every gate re-passed on the live host with the current installed set**
  (`mtgpu-dkms` 3.1.0-16, `musa-runtime` 1.5.4-8, `musa-sdk` 5.2.0-7,
  `musa-cuda-compat` 1.0.0-1): `verify-musa.sh --skip-memcpy` **15/0/2**,
  `s30-perf.sh` **PASS** (51.7 GB/s triad, 1.11× two-stream pipeline),
  `test-vaapi.sh` **14/0/0**, `check-musa-env.sh` **PASS**,
  `tests/musa-infer/run.sh` **PASS**, `verify-copr-chroots.sh` **20/20**
  (both COPR repos: 30/30 succeeded states), isolated podman install
  **13/0**, and `apps/musa-infer` reproduced its documented performance
  (12.50 tok/s generation, 16 tokens, identical top-1 and greedy text).
  Kernel journal shows only the known-benign taint and event-report mkdir
  messages — zero real faults. Record:
  [hardware-validation-2026-11-27-reverify](docs/hardware-validation-2026-11-27-reverify.md).

### Updates — 2026-11-27 (session: end-to-end LLM inference)

- **LLM inference now runs on the S30 through the 1.5.4 runtime.** New
  `apps/musa-infer/` is a self-contained Llama-2 GGUF engine (CPU reference plus
  MUSA kernels, no framework) built with `mcc` 5.2.0 and the CUDA-compat layer.
  TinyLlama-1.1B-Chat Q8_0 runs at **12.58 tok/s** generation (16 tokens);
  `--backend compare` reports `max_abs=9.47e-05`, `top1_same=10/10`, PASS, and
  the greedy continuation `, World!` and the chat answer `The capital of France
  is Paris.` match an independent `llama.cpp` `a07831a` reference exactly.
  `tests/musa-infer/run.sh` passes all four checks. This is not a framework
  path: `torch_musa` issue #134 excludes the S30 and the runtime ships no
  `mublas`/`mudnn` for `mp_10`. Details and the negative CUDA-graph result:
  [musa-infer](docs/musa-infer.md).

### Updates — 2026-11-26 (session: perf AMPLIFY flake fixed)

- **`s30-perf.sh` AMPLIFY flake root-caused and fixed.** The suite sometimes
  reported `PERF_STATUS: FAIL` on `splitting work was faster than a single
  launch` (negative amplification cost). The cause was a measurement bug, not
  the GPU: `bench_amplify` took a **single** sample for the one-launch case but
  `best of 10` for the 64-launch and persistent cases, so the lone sample
  caught cold DVFS clocks while the split cases reported their warmest
  iteration. Fix: measure the one-launch case with the same `best of 10`
  method — no pass criterion weakened. Verified across three consecutive runs
  (one launch 1.98 ms beats 64 launches 2.33 ms every time, amplification cost
  `+345 us`, `PERF_STATUS: PASS`), `verify-musa.sh --skip-memcpy` still
  **15/0/2**, zero mtgpu faults. Details:
  [root-cause-perf-amplify-flake-2026-11-26](docs/root-cause-perf-amplify-flake-2026-11-26.md).

### Updates — 2026-11-26 (session: same-boot re-verify)

- **All gates re-passed on the live host:** `verify-musa.sh --skip-memcpy`
  **15/0/2**, `s30-perf.sh` **PASS** (6.4 GB/s pinned, 2.6–2.7 µs/launch,
  52.1 GB/s triad), `test-vaapi.sh` **14/0/0**, `check-musa-env.sh`
  **PASS**, `verify-copr-chroots.sh` **20/20**, and isolated podman
  install **13/0** — zero mtgpu kernel faults in the journal. One perf
  run flaked its bandwidth check under memory pressure (6.2G/7.4G used)
  and passed on retry with no code change. Full evidence:
  [hardware-validation-2026-11-26-session3](docs/hardware-validation-2026-11-26-session3.md).
- **Fresh-boot reproduction (04:37 UTC boot, no code change):** the same
  gates re-passed — `verify-musa.sh --skip-memcpy` **15/0/2**,
  `check-musa-env.sh` **PASS**, `s30-perf.sh` **PASS** (pinned H2D 6.4 GB/s,
  2.8 µs/launch, 51.8 GB/s triad, 1.14× pipeline; `PreferShared` CACHE knob
  still unsupported), `verify-copr-chroots.sh` **20/20** — with zero mtgpu
  kernel faults and zero page-allocation failures in the journal. The
  `MKT_NAME` porting question was also closed: the query dispatch table
  `query_cmd_ioctl_desc` and all twelve `mtgpu_query_*_ioctl` handlers are
  local symbols inside the proprietary `objs/x86_64/mtgpu_core.o_binary`, so
  sub-command 12 cannot be added from the open source (evidence:
  `musa-data/research/video-decode-codec-enum-mismatch-2026-11-26.md` §4.3c).

### Updates — 2026-11-26 (session: cold-boot re-verification)

- **Independent cold boot re-validated the whole stack.** After a fresh
  reboot (2026-11-26 00:07 UTC) with no blacklist, udev auto-bound `mtgpu`
  on the S30 and every gate reproduced: `verify-musa.sh --skip-memcpy`
  **13/0/2** at that time (**15/0/2** after the 2026-11-26 SONAME guards), `s30-perf.sh` **PERF_STATUS: PASS** (6.3/6.5 GB/s pinned,
  2.7 µs/launch, 52.0 GB/s triad, 1.12× pipeline), `test-vaapi.sh`
  **14/0/0**, `check-musa-env.sh` **PASS**, `verify-copr-chroots.sh`
  **20/20** — zero mtgpu kernel faults and zero page-allocation failures in
  the journal throughout. Perf numbers are stable across three boots on the
  3.1.0-15 heap-page fix. Full record:
  [hardware-validation-2026-11-26](docs/hardware-validation-2026-11-26.md).
- **Host package decision unchanged:** the live host keeps the pinned,
  verified `mtgpu-dkms` 3.1.0-15 / `musa-toolkit` 3.1.0-5 set while
  `mtgpu` is loaded; the published 3.1.0-16 / 3.1.0-6 pair (objtool
  fallback, README payload) is for a module-unloaded window.
- **Boot verifier re-armed.** `musa-boot-verify.service` had self-removed
  after its designed one-shot run; reinstalled via
  `pkexec scripts/install-boot-verify.sh install` so the next reboot writes
  compute-mode boot evidence to `/var/log/musa-fedora/`.

### Updates — 2026-11-26 (video decode and SONAME session)

- **Hardware video decode was exercised and does not work on this host, on
  either vendor route.** The new `scripts/hardware/test-video-decode.sh`
  drives the VA-API `VAEntrypointVLD` path and the MUSA-native MUVID path
  and reports precisely where each one stops. The packaged VA driver build
  cannot allocate its VPU working buffers (`mos_bo_alloc DEC_MV` →
  `M3d::CreateGpuMemory -9`); the older driver build rejects the valid
  single-access-unit stream (`VpuApiDecPic: slices number was wrong!`); and
  `musa-runtime` 1.5.4's MUVID accepts only codec ids 0..3 and rejects the
  id 4 that the vendor Video Codec SDK headers use for H.264
  (`MUSA_ERROR_NOT_SUPPORTED`). The S30 still **encodes** video in
  hardware (`h264_vaapi`). Full evidence chain:
  [root-cause-video-decode-2026-11-26](docs/root-cause-video-decode-2026-11-26.md).
- **The blocked ingredient is identified, and it is not the hardware.** The
  upstream Video Codec SDK library `libvideo_musa.so.13.0` *does* implement
  the H.264 codec id (its `muvidCreateVideoParser` dispatches on ids 0..3,
  4, 8, 10, 11) and reports this GPU as `h264_420 supported=1 mtdECs=1` —
  one MT decode engine, correctly advertised. It cannot be used here
  because it is a MUSA 5.x library: the MUSA 5.x driver API issues
  `MTGPU_QUERY_CMD_MKT_NAME` (sub-command 12), which the only S30 kernel
  driver available (mtgpu 3.1.0) does not implement, so `muInit` fails
  with -22. **A Moore Threads S30 kernel driver that implements
  `MTGPU_QUERY_CMD_MKT_NAME` is the single prerequisite that would unblock
  MUSA-native hardware decode.** The upstream comparison is reproducible
  with `MUSA_UPSTREAM_MUVID_LIB=<path to libvideo_musa.so.13.0>
  scripts/hardware/test-video-decode.sh`.
- **libva 2.24 broke the decode API for every client.**
  `vaCreateBuffer()` gained a `VAContextID` argument, so a libva-1.x caller
  silently passes its *buffer type* where the driver expects a context id
  (`Invalid context: 0x1`); the decode slice-data buffer type is
  `VASliceDataBufferType = 5`; and `vaQueryConfigAttributes()` /
  `vaGetConfigAttributes()` now take `VAProfile *` / `VAEntrypoint *`.
  `tests/vadecode.c` uses the 2.24 signatures.
- **A packaging defect was found and fixed.** An unowned 5.2.0 leftover in
  `/usr/lib64` (`libmusa.so.1` → `libmusa.so.5.2.0`) was the only provider
  of the SONAME `libmusa.so.1` on the host. Every consumer of that name
  therefore got the 5.2.0 driver API, which asks the 3.1.0 kernel driver
  for the non-existent `MTGPU_QUERY_CMD_MKT_NAME` (12) and dies in
  `muInit()` with `-22` while the kernel logs `Invalid cmd_type: 1 or
  cmd: 12`. The four files were moved (never deleted) to
  `/var/lib/musa-fedora/quarantine/musa-5.2-driver-api/` and `ldconfig` was
  re-run; the packaged stack is versioned consistently (`libmusa.so.1.5`)
  and is unaffected. The remediation is reproducible and reversible with
  `pkexec scripts/quarantine-5.2-driver-api.sh [--restore]`, and
  `scripts/verify-musa.sh` now names any foreign provider of that SONAME.
- **`musa-runtime` 1.5.4-8 exports `LIBVA_DRIVERS_PATH=/usr/lib64/dri`.**
  `libvideo_musa.so` (the MUVID API) is a libva client whose built-in
  default driver path is the Debian `/usr/lib/x86_64-linux-gnu/dri`, which
  does not exist on Fedora, so a MUVID application found no VA driver at
  all.
- **`musa-runtime` 1.5.4-8 is built, published and installed.** It exports
  `LIBVA_DRIVERS_PATH=/usr/lib64/dri` from the profile snippet, so the
  MUVID video API finds the packaged VA driver instead of searching the
  Debian path that does not exist on Fedora. Published to both COPR
  projects ([11392496](https://copr.fedorainfracloud.org/coprs/build/11392496/),
  [11392497](https://copr.fedorainfracloud.org/coprs/build/11392497/)) and
  built for all 9 chroots; all 22 build logs were downloaded and contain
  **zero** real errors. On the host: `rpm -V` and `dnf check` clean,
  `verify-musa.sh --skip-memcpy` **15/0/2**, `test-vaapi.sh` **14/0/0**,
  `check-musa-env.sh` **PASS**. See
  [COPR verification](docs/copr-verification-2026-11-26.md).
- No regression: `scripts/verify-musa.sh --skip-memcpy` still reports
  **15 passed, 0 failed, 2 skipped** (up from 13 by the two new guards),
  `mthreads-gmi` still reports the S30,
  `h264_vaapi` encode still produces a valid stream, and the kernel log
  contains **zero** `BUG`/`Oops`/general-protection/invalid-opcode entries
  for the whole session.

### Updates — 2026-11-25 (later session: objtool fallback, 3.1.0-16)

- **A build-log audit (not just “build succeeded”) found objtool silently
  skipped on rawhide**, where `kernel-devel`’s prebuilt objtool is linked to
  the datestamped `libopcodes-2.47.50.20261029` SONAME that current binutils
  no longer ships. Modules linked that way carry **no `.orc_unwind*`
  metadata**. `mtgpu-dkms` 3.1.0-16 teaches
  `scripts/objtool-safe.sh` to **rebuild a working objtool from the
  kernel-devel sources** (cache dir, `mkdir` lock, clean environment) instead
  of skipping — after working around two Fedora `kernel-devel` gaps
  (missing `tools/build/Build`, missing `gen-cpu-feature-names-x86.awk` with
  the generated `.c` shipped instead). A forced-broken-objtool build on the
  host now produces **byte-identical ORC sections and the same 5502 warning
  lines as a normal build**; the pre-fix skip path produced `.orc_header`
  only. Full record: [objtool-fallback-2026-11-25](docs/objtool-fallback-2026-11-25.md).
- **COPR re-verified after the fix: 20/20 checks, 9/9 chroots, and all 18
  per-chroot build logs inspected individually** (0 errors, 0
  `linking without objtool`, 5502 warnings in every DKMS chroot incl.
  rawhide). New builds: `mtgpu-dkms` 3.1.0-16
  ([11388916](https://copr.fedorainfracloud.org/coprs/build/11388916/),
  [11388919](https://copr.fedorainfracloud.org/coprs/build/11388919/)) and
  `musa-toolkit` 3.1.0-6 (README payload refresh;
  [11388917](https://copr.fedorainfracloud.org/coprs/build/11388917/),
  [11388920](https://copr.fedorainfracloud.org/coprs/build/11388920/)). The
  host keeps `mtgpu-dkms` 3.1.0-15 while the module is live — no DKMS
  transaction runs over a loaded driver; see the doc for the upgrade window.
- **`musa-toolkit` 3.1.0-5 activated on the host** with `pkexec dnf
  --refresh upgrade musa-toolkit` from the published COPR repo (gpg-checked;
  `rpm -V` and `dnf check` clean). The stale host dnf metadata only offered
  3.1.0-3 until `--refresh` pointed at the current `repodata`.
- **Same-session re-verification of the live S30** (all in capped scopes, no
  kernel fault in `journalctl -k -b`): `verify-musa.sh --skip-memcpy`
  **13/0/2**, `check-musa-env.sh` **MUSA_ENV_STATUS: PASS**,
  `test-vaapi.sh` **14/0/0**, and `s30-perf.sh` **PERF_STATUS: PASS**
  (pinned H2D 6.4 / D2H 6.6 GB/s, 2.6 µs/launch, 51.8 GB/s triad at
  `blockDim=1024`, 1.12× two-stream pipeline, kernel section `none`).
- **Isolated container gate passed with the new set** (`mtgpu-dkms`
  3.1.0-16, `musa-toolkit` 3.1.0-6): **13 passed, 0 failed**, scriptlets
  disabled, physical S30 passed through. Two stalled attempts exposed a
  container-mirror problem (curl error 28 at single-digit KiB/s); the test
  now pins the container’s repos to the `dl.fedoraproject.org` baseurls —
  same repos and packages, only mirror selection changes — and completes in
  minutes with zero curl errors.

### Updates — 2026-11-25 (session)

- **Boot-verify false FAIL root-caused and fixed.** The one-shot boot
  verifier on this boot logged 12/1/1 (`graphical.target is not active` plus
  an `0\n0` arithmetic error): the desktop was fine. Two script defects — an
  unpolled `graphical.target` check racing GDM startup, and a `pgrep -c ||
  echo 0` fallback producing `0\n0` — are fixed in
  `scripts/compute-mode-boot-verify.sh`; the re-run on the live desktop
  reports **14 passed, 0 failed, 0 warnings**. See the
  [2026-11-25 record](docs/hardware-validation-2026-11-25.md).
- **Same-day re-verification on this boot:** suite **13/0/2**
  (`--skip-memcpy`), COPR **20/20 checks across all 9 chroots**, and a fresh
  `s30-perf.sh` run (**PERF_STATUS: PASS**, 6.4/6.5 GB/s pinned H2D/D2H,
  2.7 µs/launch, 51.8 GB/s triad, 1.13× pipeline) with zero kernel faults.
- **Driver 3.1.0-15 fixes the host-memory failure.** The system/SVM heap page
  size was `0x40000` (256 KiB, order 6); on this 7.4 GiB host that request
  failed, `musaMallocHost()` returned `musaErrorOutOfMemory` and
  `scripts/s30-perf.sh` aborted. It is now `0x4000` (16 KiB, order 2), the
  size the driver already used for its non-4K heap. The patched module runs the
  benchmark with `PERF_STATUS: PASS`, zero `warn_alloc` entries in the boot
  journal, and `musa-alloc-latency` p50 = 0.064 ms. The earlier 16 MiB
  reading of order 6 was wrong; the corrected analysis is in
  [the order-6 root cause](docs/root-cause-order6-warn-alloc-2026-11-24.md).
- **VA-API is packaged separately and verified.** `musa-runtime-va` 1.5.4-7
  ships only the S30 VPU driver into `/usr/lib64/dri`, so it is safe next to
  an i915 desktop. `scripts/hardware/test-vaapi.sh` reports **14 passed, 0
  failed, 0 skipped**: `vaInitialize 1.24`, 20 profiles, and an
  `h264_vaapi` encode whose 425 503-byte stream decodes cleanly. See
  [VA-API](docs/vaapi.md).
- **Baseline suite on the patched stack:** `scripts/verify-musa.sh
  --skip-memcpy` reports **15 passed, 0 failed, 2 skipped** (vendor memcpy
  skipped for host RAM, OpenCL absent), with driver, runtime, `mcc`,
  `mp_10` compute, FP64 and headless Vulkan all passing. The count rose
  from 13 to 15 on 2026-11-26 when the SONAME-hygiene and VA-driver-path
  guards were added.
- **Performance benchmark:** 6.4/6.4 GB/s pinned H2D/D2H, 2.8 µs/launch,
  52.0 GB/s triad at `blockDim=1024`, 1.11× two-stream pipeline — inside the
  ranges recorded before the heap-page change, so the fix costs no bandwidth.

### Updates — 2026-11-24 (session)

- **Compute mode survived its first real reboot (05:45 UTC, clean boot).**
  udev autoloaded `mtgpu`, GNOME reached the login screen on `i915`, the
  kernel log has no fault, `scripts/compute-mode-boot-verify.sh` reports
  **14 passed, 0 failed, 0 warnings**, and `scripts/verify-musa.sh` reports
  **14 passed, 0 failed, 1 skipped** (OpenCL skip, no MT ICD). See
  [boot-verify-fix-2026-11-24](docs/boot-verify-fix-2026-11-24.md).
- **`mthreads-gmi` works on the clean boot.** The EINVAL failure recorded
  earlier today was state-dependent (live-module-replacement boots), not
  permanent: the same tool now reports the S30 (Driver 3.1.0, 45 °C,
  262/4096 MiB) and the telemetry check passes. The
  [root-cause doc](docs/root-cause-mthreads-gmi-drm-query-2026-11-24.md) is
  updated with the resolution.
- **Boot-verify service fixed and reinstalled.** systemd had deleted the
  one-shot job because the unit ordered itself `After=graphical.target` while
  being wanted by `multi-user.target` (ordering cycle) — no boot evidence was
  captured. The unit now orders only after `display-manager.service`, the
  script polls for `gdm` and falls back when the log directory is not
  writable; `systemd-analyze verify` passes and the service is enabled for
  the next reboot.
- **COPR re-verified (20/20 checks pass, 9/9 chroots).** Both projects now
  publish `mtgpu-dkms` 3.1.0-13 (comment/changelog-only delta from -12) plus
  `musa-runtime` 1.5.4-5, `musa-sdk` 5.2.0-6, `musa-toolkit` 3.1.0-3,
  `mtgpu-firmware` 3.1.0-4. The host stays on `mtgpu-dkms` 3.1.0-12 until its
  next reboot window (the -13 delta is not a functional change).
- **`musa-runtime` 1.5.4-5 installed and validated.** It ships
  `/etc/profile.d/zz-musa-fedora.sh`, which puts the 1.5.4 runtime before the
  5.2.0 compiler prefix in login shells; the unowned legacy
  `/etc/profile.d/musa.sh` had resolved `musaInfo` to the incompatible 5.2
  binary. `scripts/check-musa-env.sh` now reports `MUSA_ENV_STATUS: PASS`.
- **Clean-boot hardware re-validation:** `verify-musa.sh` reported
  **13 passed, 1 failed, 1 skipped** on the live S30. The single failure is the
  vendor `mthreads-gmi` telemetry tool (DRM ioctl skew, root cause recorded);
  `musaInfo`, `muMemcpyTest`, the runtime API, `mp_10` vector-add, the compute
  suite, FP64 and headless Vulkan all pass. *(Superseded later the same day:
  the 05:45 UTC clean boot passes 14/0/1 — see the first bullet above.)*
- **Compute mode enabled** (02:08 UTC): blacklist moved to
  `/var/backups/musa-fedora-compute-mode/20261124T020848Z/`, initramfs
  regenerated; udev resolves the S30 to `kmod load mtgpu` and GNOME survived
  the live driver with no vendor DRI files installed. Post-reboot checks are
  listed in the [compute-mode record](docs/compute-mode-enabled-2026-11-24.md).
- **COPR:** 9/9 chroots, 20/20 checks pass; both projects publish
  `musa-runtime` 1.5.4-5, `musa-sdk` 5.2.0-6, `musa-toolkit` 3.1.0-3,
  `mtgpu-dkms` 3.1.0-12 and `mtgpu-firmware` 3.1.0-4.

A controlled load test on the installed system on 2026-11-23 ran the full MUSA
workload successfully on the S30; see the
[2026-11-23 load-test evidence](docs/hardware-validation-2026-11-23-load-test.md).
That test did not change the boot-time blacklist. To avoid the Mesa/GNOME
crash seen there, the vendor display drivers now live in an opt-in
`musa-runtime-display` subpackage; see the
[display-driver split](docs/display-driver-subpackage-2026-11-23.md).
The controlled load has since been repeated with `musa-runtime` 1.5.4-4 (the
version without the Mesa DRI drivers): **every functional step passed, GNOME
survived the load, and no kernel fault was logged** — see
[the 1.5.4-4 load-test evidence](docs/hardware-validation-2026-11-23-runtime154-load-test.md).

### Updates — 2026-11-23 (session)

- **The installed system boots from disk again.** The GDM crash fix
  ([boot fix](docs/boot-fix-2026-11-23.md)) took effect: the host now boots
  `/dev/nvme0n1p7` on kernel `7.3.4-300.fc45.x86_64`, GNOME runs on Intel
  `i915`, and `mtgpu` stays unloaded with the boot-time block in place.
- **All 9 configured COPR chroots verified**, for both `axogm/musa-fedora` and
  `axogm/musa-mtt-s30` (11 checks including both projects' build status): every package build reports `succeeded` and every
  chroot's published repository advertises `musa-runtime 1.5.4-4`,
  `musa-runtime-display 1.5.4-4`, `musa-sdk 5.2.0-6`, `musa-toolkit 3.1.0-3`,
  `mtgpu-dkms 3.1.0-12` and `mtgpu-firmware 3.1.0-4`. Re-run it with
  [`scripts/verify-copr-chroots.sh`](scripts/verify-copr-chroots.sh); see
  [the verification record](docs/copr-verification-2026-11-23.md).
- **The driver still builds from the repository source** for the running
  kernel (`7.3.4-300.fc45.x86_64`, vermagic verified, S30 PCI alias
  `pci:v00001ED5d00000102` present) and its module aliases are identical to
  the installed module — reproducible, not a one-off binary.
- **New:** [`scripts/compute-mode.sh`](scripts/compute-mode.sh) enables the
  S30 for compute on a normal boot (removing the boot-time block) with
  preflight guards, backups and a restore path, and
  [`docs/compute-mode.md`](docs/compute-mode.md) explains the workflow, the
  evidence behind it and the limits.
- **Resolved:** the controlled load test was repeated on 2026-11-23 07:38 UTC
  with `musa-runtime 1.5.4-4` installed. All steps passed (telemetry,
  `musaInfo`, `muMemcpyTest`, runtime API, `mp_10` vector-add/compute/fp64,
  headless Vulkan), GNOME/GDM survived the load, and no kernel fault was
  logged. This verifies that the Mesa/GNOME crash was caused by the packaged
  vendor DRI drivers and that 1.5.4-4 fixes it; see
  [the 1.5.4-4 load-test evidence](docs/hardware-validation-2026-11-23-runtime154-load-test.md).
  The boot-time block was still in place during that run; removing it
  permanently via `compute-mode.sh enable` remains a separate change requiring
  explicit approval. The subsequent full-suite record documents two earlier
  userspace aborts from the incompatible SDK `libmusart.so.5` ABI; corrected
  1.5.4-linked tests passed without an Oops/BUG. The smoke-test script now
  checks both executable SONAMEs before device initialization and blocks after
  `Invalid cmd_type` entries in the current boot journal; do not rerun GPU
  workloads until a reviewed recovery plan and clean boot.

The project targets the vendor's own S30 stack — **mtgpu driver 3.1.0** plus
**MUSA runtime 1.5.4** from `musa_3.1.0-pc_x86.deb` — and codes kernels with the
**MUSA 5.2.0 `mcc`** compiler for the `mp_10` (SuDi) architecture.

> This file records what has actually been verified on the hardware. Anything
> not listed as verified below is *not* claimed to work.

## Status

**Current host (re-verified 2026-12-04, kernel 7.3.6-300.fc45.x86_64):**
compute mode is enabled and has survived real
reboots. `/etc/modprobe.d` no longer blacklists `mtgpu`, the regenerated
initramfs carries no blacklist, and udev matches the S30's PCI modalias to
`kmod load mtgpu`. The module is live with the documented headless parameters
(`display=none disable_fbdev=1 mtgpu_drm_major=2`), `/dev/mtgpu.0` and an
`mtgpu` DRM render node exist, and GNOME runs on Intel `i915`. The vendor Mesa
DRI drivers are not installed (`musa-runtime-display` is optional), which
removes the 2026-11-23 GDM crash condition. The previous boot-time block is
preserved in `/var/backups/musa-fedora-compute-mode/20261124T020848Z/` and can
be restored with `scripts/compute-mode.sh disable`.

**Installed set (verified 2026-12-04, `rpm -q`):** `mtgpu-dkms` 3.1.0-21
(`mt-root-path` XID record-file fix; installed 2026-12-02, DKMS rebuilt the
module for the running kernel 7.3.6-300.fc45.x86_64, live and fault-free on
the 2026-12-04 boot — see
[live-host-audit-2026-12-04](docs/live-host-audit-2026-12-04.md)),
`mtgpu-firmware` 3.1.0-5, `musa-runtime` 1.5.4-8, `musa-runtime-va` 1.5.4-8,
`musa-sdk` 5.2.0-7, `musa-toolkit` 3.1.0-6 and `musa-cuda-compat` 1.0.0-4.
The installed and published sets now match.
The 16 KiB system/SVM heap-page fix of 3.1.0-15 and the objtool fallback of
3.1.0-16 are carried in 3.1.0-21 as well. RPM signatures: the rotated key
`BFAB85E6884C116DAA985DF0C2B44B18E3841DC2` is in the system RPM keyring
(`gpg-pubkey-bfab85e6…`, imported 2026-11-27 04:07 UTC) and the current
local eight-RPM set is signed with it — `rpm -K` reports **`digests
signatures OK` 8/8** (re-signed and re-verified 2026-11-30;
`scripts/rpm-signing.sh verify`: `VERIFIED_PACKAGES: 8`) — see
[rpm-signing](docs/rpm-signing.md). `musa-runtime-display` remains deliberately
**not installed** — the vendor Mesa DRI drivers crash GNOME Shell here.

On the 2026-12-04 boot (module 3.1.0-21) the full gate suite passed:
`scripts/check-musa-env.sh` **PASS**,
`scripts/verify-musa.sh --skip-memcpy` **15 / 0 / 2** (the vendor memcpy test
needs more host RAM than the capped test scope allows; OpenCL is absent),
`tests/cuda-compat/run.sh` **18 / 0 / 0** (the new CUDA 13 discovery gate
passed), `scripts/verify-copr-chroots.sh` **24 / 24**,
`scripts/s30-perf.sh` **PERF_STATUS: PASS (1 skipped)**,
`tests/musa-infer/run.sh` **PASS**, `scripts/hardware/test-vaapi.sh`
**14 / 0 / 0** and `scripts/test-toolchain.sh`
**COMPILE_ONLY_STATUS: PASS**. The boot journal has zero fault/OOM matches.
The corrected boot gate's last on-disk run remains **18 / 0 / 0** from
2026-11-30; it was not replaced by a reboot in this pass. The table below
records the 2026-11-17 through 2026-12-04 hardware runs.

| Layer | State | Evidence |
|---|---|---|
| PCI enumeration | **verified** | `lspci -nn` → `1ed5:0102` |
| `mtgpu` driver / device nodes | **verified** | module live; S30 render node (`/dev/dri/renderD129` on this boot); `/dev/mtgpu.0` |
| IOMMU | **verified** | `intel_iommu=on iommu=pt`; S30 assigned to IOMMU group 11 |
| Device telemetry | **verified** | `musaInfo` and `mthreads-gmi` both report MTT S30, 8 SMs, 3.97 GB on the clean 05:45 boot; `mthreads-gmi` fails only in live-module-replacement boots (documented) |
| MUSA runtime discovery | **verified** | MUSA runtime 1.5.4 `musaInfo` reports one MTT S30 |
| GPU memcpy test | **verified** | vendor `muMemcpyTest` exited successfully |
| MUSA runtime host API | **verified 2026-12-04** | `tests/musart-smoke.c` (alloc/copy/memset/streams/events) passed on the S30 |
| Compiler target | **verified** | MUSA 5.2.0 `mcc` compiled `mp_10` vector-add |
| GPU kernel execution | **verified** | vector-add completed; all 1,048,576 results matched |
| MUSA compute operations | **verified 2026-12-04** | SAXPY, shared reduction, atomics, constant memory, device math, 2D launch, D2D copy, and FP64 passed |
| LLM inference on the S30 | **verified 2026-12-04** | `apps/musa-infer` runs TinyLlama-1.1B Q8_0 through runtime 1.5.4; correctness re-verified 2026-12-04 (CPU/GPU compare PASS, `top1_same=10/10`, tokenizer, greedy decode, chat), throughput 12.58 tok/s from the 2026-11-27 run, token-for-token match with llama.cpp `a07831a` — [details](docs/musa-infer.md) |
| Host-memory allocation (SVM heap 16 KiB) | **verified 2026-11-25** | 3.1.0-15 fixed the order-6 heap page; alloc latency p50 0.064 ms, zero `warn_alloc`, benchmark PASS |
| VA-API on the S30 VPU | **verified 2026-12-04** | `musa-runtime-va` 1.5.4-8; vaInitialize, 20 profiles, H.264 encode round trip (14/0/0) |
| Hardware video decode (VA-API VLD) | **broken 2026-11-26** | exercised via `scripts/hardware/test-video-decode.sh`; the packaged driver build fails `mos_bo_alloc DEC_MV`, the older build rejects the picture — [root cause](docs/root-cause-video-decode-2026-11-26.md) |
| MUSA-native MUVID hardware decode | **unavailable** | `musa-runtime` 1.5.4 accepts only codec ids 0..3 and rejects the vendor headers' H.264 id 4 with `MUSA_ERROR_NOT_SUPPORTED`; the upstream SDK library implements H.264 but needs a newer S30 kernel driver |
| MT decode engine present on the S30 | **verified 2026-11-26** | upstream Video Codec SDK reports `h264_420 supported=1 mtdECs=1` for this GPU |
| MUSA driver-API SONAME hygiene | **fixed 2026-11-26** | unowned 5.2.0 `/usr/lib64/libmusa.so.1` quarantined; `verify-musa.sh` now guards against a re-introduction |
| Headless Vulkan | **verified, limited** | S30 device/queue, buffer allocation, and host-visible memory map passed; no rendering test |
| Moore Threads OpenCL | **unavailable** | No MT ICD in the default loader; archived 2.1.1 ICD compute probe caused a kernel Oops (do not use) |
| Copr publication | **verified 2026-12-04** | both projects publish the current set (dkms 3.1.0-21, firmware 3.1.0-5, runtime family 1.5.4-8, sdk 5.2.0-7, toolkit 3.1.0-6, cuda-compat 1.0.0-4) across fedora-43/44/45/rawhide/eln x86_64; `scripts/verify-copr-chroots.sh` reports **24/24**; the -21 builds are `axogm/musa-fedora` **11419389** and `axogm/musa-mtt-s30` **11419390**, and the 1.0.0-4 cuda-compat builds are **11419912**/**11419914**; all six succeeded in all five chroots; the never-built legacy entries `libmusa`/`libdrm-mtgpu` were removed from `musa-fedora` (specs archived in musa-data); build success does not qualify driver loading — see [live-host-audit-2026-12-04](docs/live-host-audit-2026-12-04.md) |
| XID record-file fix (`mt-root-path`) | **verified 2026-11-30** | 3.1.0-20 captured the real root at module init (`sb_dev=0x26`); `xid_records` written at boot; the four `-ENOENT` failure lines absent from the 1385-line kernel log; root cause and proof: [root-cause-mtgpu-xid-initramfs-2026-11-27](docs/root-cause-mtgpu-xid-initramfs-2026-11-27.md) |
| Driver rebuild from source | **verified 2026-11-23** | `scripts/build-kernel-driver.sh` rebuilds `mtgpu` for `7.3.4-300.fc45.x86_64`; vermagic matches and the module aliases equal the installed module's |
| Fedora 45 container + GPU test (2026-11-25 set) | **verified** | all seven RPMs installed in a throwaway Fedora 45 container with scriptlets disabled; `musaInfo`, vendor `muMemcpyTest` (1 GiB), `musart-smoke`, and an `mcc` `mp_10` vector-add ran on the S30: `13 passed, 0 failed` |
| Historical Fedora container + GPU test (2026-11-17) | **verified** | the five-RPM set installed in a throwaway container and its packaged runtime and `mcc` ran on the S30: `13 passed, 0 failed` |

Historical verification command on 2026-11-17: `scripts/verify-musa.sh` — **13 passed,
0 failed, 1 skipped**. It must not be read as a current-host result. The skip is Moore Threads OpenCL: the loader found
MVGAL and Intel platforms, but no MT OpenCL ICD. A separate experiment with
an archived MobiMaliang 2.1.1 ICD triggered a kernel Oops during compute and
must not be repeated; see [the failure record](docs/current-state-2026-11-17.md).
The recorded tests used the installed
1.5.4 runtime and 5.2.0 compiler. They validate device discovery, copy and
host runtime APIs, eight compute operations, one `mp_10` vector-add, and a
headless Vulkan device/buffer/memory path. They do not validate display
rendering, video, `torch_musa`, or other frameworks, and they do not make the
separate 5.2.0 runtime suitable for S30 execution.

## Repository layout

```
driver-s30-3.1.0/     S30 driver source and compatibility/build files
scripts/              build, install, IOMMU, verification helpers
tests/                hardware tests (MUSA + raw ioctl ABI probes)
apps/                 end-to-end workloads (musa-infer LLM engine)
docs/                 verified analysis and compatibility notes
packaging/            RPM/DKMS packaging
```

Vendor packages, debs, extracted sources and research live outside this tree in
`../musa-data/`.

## Build the driver

```sh
scripts/build-kernel-driver.sh          # out-of-tree build for the running kernel
```

## Verify on the host

```sh
scripts/verify-musa.sh
```

It checks PCI/driver binding, the S30 render node, IOMMU groups, `mthreads-gmi`,
`musaInfo`, `muMemcpyTest`, the host runtime API (`tests/musart-smoke.c`), the
`mp_10` vector-add and compute suite, headless Vulkan device/buffer/memory use,
and Moore Threads OpenCL platform availability. It creates a temporary build
directory and does not load/unload modules or change system configuration, but
it does execute GPU workloads. Its recorded result above predates the OpenCL
kernel Oops. Do not rerun it in the boot that logged the Oops; resume GPU
validation only after recovery and a clean boot, with a reviewed test plan.

For an interactive shell, source the project environment first:

```sh
source scripts/musa-env.sh
```

The compiler and device-code headers come from MUSA 5.2.0, while the supported
S30 runtime and host API headers come from MUSA 1.5.4. The script puts the
1.5.4 runtime libraries before the SDK libraries because the system
`/etc/profile.d/musa.sh` currently places the separate 5.2.0 runtime first;
an unqualified `musaInfo` under that default environment aborted during this
recheck. Do not use the 5.2.0 runtime for S30 execution.

## Known limitations and packaging status

* The verified host uses the vendor mtgpu 3.1.0 stack and MUSA runtime 1.5.4;
  MUSA 5.2.0 is used only for its compiler/headers. The 5.2 runtime is not
  compatible with this 3.1.0 driver ABI; do not substitute it for runtime 1.5.4.
* The host now runs the current published set (verified 2026-12-04:
  `mtgpu-dkms` 3.1.0-21, `mtgpu-firmware` 3.1.0-5, `musa-runtime` 1.5.4-8,
  `musa-runtime-va` 1.5.4-8, `musa-sdk` 5.2.0-7, `musa-toolkit` 3.1.0-6,
  `musa-cuda-compat` 1.0.0-4) in compute mode, live-loaded on boot and
  hardware-gated the same day
  ([live-host-audit-2026-12-04](docs/live-host-audit-2026-12-04.md)).
  Both COPR projects (`axogm/musa-fedora`, `axogm/musa-mtt-s30`) publish
  exactly these versions across fedora-43/44/45/rawhide/eln x86_64
  (`scripts/verify-copr-chroots.sh` 24/24 on 2026-12-04). The historical
  stale package entries `libmusa` and `libdrm-mtgpu` (MUSA 5.2.0 driver-API
  triage specs, never built, incompatible with the validated 3.1.0/1.5.4
  stack) were removed from `axogm/musa-fedora` on 2026-11-30; their specs
  are archived under `musa-data/packages/legacy-5.2-triage-specs/` with the
  rationale in
  [gap-audit-2026-11-26](docs/gap-audit-2026-11-26.md). Newer package builds
  are not evidence of runtime compatibility; the -20 set is.
* A reboot is still required for one clean *systemd* run of the corrected
  boot gate (`musa-boot-verify.service` is enabled and self-removes after
  writing evidence); the script itself replayed 18/0/0 live on this boot.
* A Fedora 45 container test and packaged compiler/runtime test on the physical
  S30 passed on 2026-11-17, with scriptlets suppressed. This is historical
  evidence from a prior loaded-driver state, not a test of the current boot.
  The SDK packaging fixes included shipping `clang-offload-bundler` and
  requiring `gcc-c++` for the C++ linker/headers.
* The installed 1.5.4 runtime ships its own `musa_runtime.h` at
  `/usr/local/musa/include`; compile host runtime-API code against those
  headers, not the 5.2.0 SDK headers. `sizeof(struct musaDeviceProp)` is 728
  bytes in the 1.5.4 headers versus 1032 bytes in the 5.2.0 headers, so mixing
  them corrupts the device-properties ABI. Use the 5.2.0 SDK for the `mcc`
  compiler and device-code headers, and keep host code within the API exported
  by `libmusart.so.1.5.4`.
* No vendor BLAS or AI framework supports this GPU: `torch_musa` issue #134
  places the S30 outside its scope and the 1.5.4 runtime has no `mublas` or
  `mudnn` for `mp_10`. `apps/musa-infer` is a self-contained alternative for
  Llama-2-class models, not a drop-in framework replacement.
* Display output is not configured on the S30; i915 drives the desktop.
* The archived MobiMaliang 2.1.1 OpenCL ICD is unsafe with the active driver:
  its compute probe caused a kernel Oops in `mtgpu`. Do not install or run it.
* Historical unbind/rebind of this vendor module triggered a kernel NULL
  dereference. Do not unbind/rebind or replace the active module as part of
  routine tests. See `docs/root-cause-rebind-2026-11-16.md`.

## Safety

* The recorded tests are read-only apart from temporary files and do not install
  packages, change boot settings, or load/unload/rebind kernel modules.
* Since 2026-11-24 the host runs compute mode: the S30 is bound on a normal
  boot and remains bound after reboot. The previous boot-time block and the
  whole `/etc/modprobe.d` set are backed up under
  `/var/backups/musa-fedora-compute-mode/`; `scripts/compute-mode.sh disable`
  restores the unbound state. Do not unload the module or unbind/rebind the
  PCI device as part of routine tests (historical rebind fault:
  `docs/root-cause-rebind-2026-11-16.md`). The controlled-load runbook remains
  the safe path for a host that still blacklists the driver.
* The older boot that logged an `mtgpu` kernel fault during the archived OpenCL
  experiment also must not be used for GPU workloads. The reviewed procedure to
  resume hardware validation after a clean reboot is in
  [docs/clean-boot-resume-plan-2026-11-17.md](docs/clean-boot-resume-plan-2026-11-17.md);
  `scripts/test-gpu.sh` now refuses to run in a boot that already logged an
  `mtgpu` fault.
* Do not install a new DKMS package over the active driver as part of routine
  testing. The isolated package test suppresses scriptlets and does not build,
  load, or replace a kernel module.
* Reference packages, extracts, and system backups are kept under
  `/home/axogm/Documents/project/musa-data/`.
