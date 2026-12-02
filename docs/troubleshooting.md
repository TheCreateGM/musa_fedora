# Troubleshooting

Current facts and logs are in the
[live state](current-state-2026-11-20.md). Historical hardware tests and the
OpenCL incident are in the [2026-11-17 record](current-state-2026-11-17.md).

## Recorded host verification

The command below performs real GPU work. The recorded run is historical for
the current host; do not execute it while the S30 is unbound or the driver is
blacklisted. The current boot has the module blacklisted and the S30 unbound;
do not remove the blacklist as an ad-hoc recovery step.

```sh
./scripts/verify-musa.sh
```

The historical verifier run completed with **13 passed, 0 failed, 1 skipped**
before a separate archived OpenCL ICD compute probe triggered a kernel Oops in
`mtgpu`. The verifier runs real MUSA compute and Vulkan device/memory checks;
it is not read-only with respect to GPU execution. Do not run GPU tests in a
boot where the driver faulted. The current inventory finds the S30 unbound and
`mtgpu` blacklisted after documented GNOME/KMS crashes. See the [failure record](current-state-2026-11-17.md),
[current inventory](current-state-2026-11-20.md), and the
[reviewed clean-boot resume plan](clean-boot-resume-plan-2026-11-17.md).
The gate `scripts/test-gpu.sh` currently reports NOT RUN because the S30 is
unbound and has no S30-associated render node.

## Driver and module state

The latest inventory finds the vendor `mtgpu` 3.1.0 module not loaded on
kernel `7.3.4-300.fc45.x86_64`; the S30 is unbound and
`/etc/modprobe.d/blacklist-mtgpu.conf` remains active to protect the Intel
desktop. Do not remove the blacklist or load, unbind, or rebind the device:
a prior load caused GNOME/KMS crashes, and a rebind can fault inside
`mtgpu_pstate_notifier_call_chain` (see
[root-cause-rebind-2026-11-16.md](root-cause-rebind-2026-11-16.md)). Do not
install a new module over the live one in this session, and do not disable
IBT/CET or patch vermagic.

Earlier boots also recorded a module failing with `Missing ENDBR: rmapi_alloc`
and an IBT control-protection fault while `initstate=coming`; these are
additional reasons not to load an unreviewed module.

## Build and compiler checks

A DKMS 3.1.0 module is installed for the current kernel, but it is blocked
from loading and is not hardware-verified in the current boot. The isolated
fresh S30 3.1.0 kernel build in `musa-data` for 7.3.3 emitted 5,504
compiler/objtool warning lines and is not approved for installation. The MUSA
5.2.0 compiler and `mp_10` vector-add were previously tested while the module
was live; this is historical evidence only. Build logs are under
`/home/axogm/Documents/project/musa-data/research/musa-fedora-live-validation-2026-11-12/`
and `musa-data/research/builds/`.

## `mcc` device compile: `'musa_surface_types.h' file not found`

Symptom — compiling a MUSA kernel with the packaged 5.2.0 compiler fails at the
very first include:

```
$ /usr/local/musa-5.2/bin/mcc --offload-arch=mp_10 -o t t.mu
In file included from /usr/local/musa-5.2/lib/clang/14.0.0/include/__clang_musa_runtime_wrapper.h:117:
/usr/local/musa/include/musa_runtime.h:69:10: fatal error: 'musa_surface_types.h' file not found
#include "musa_surface_types.h"
         ^~~~~~~~~~~~~~~~~~~~~~
1 error generated when compiling for mp_10.
```

Cause — the stack installs two MUSA prefixes and they carry *different* header
sets:

* `/usr/local/musa` is the **validated 1.5.4 runtime** (the ABI the mtgpu 3.1.0
  kernel driver supports). It is a runtime-only payload: its
  `include/musa_runtime.h` includes `musa_surface_types.h`, but the 1.5.4 deb it
  is unpacked from never shipped that file (it still has the old
  `surface_types.h` name — the vendor renamed the headers only in 5.2).
* `/usr/local/musa-5.2` is the **SDK** and ships a self-consistent header set
  (including `musa_surface_types.h`).

The 5.2 `mcc` hardcodes `/usr/local/musa` as a detected "MUSA installation"
(`mcc -v` prints `Found MUSA installation: /usr/local/musa, for musa version
1.4`) and searches that prefix's `include/` **ahead of** its own SDK
`include/`. So `musa_runtime.h` resolves to the incomplete 1.5.4 copy and the
include it needs is missing. Clearing `MUSA_HOME` does not change this; the
detection is hardcoded.

Fix — pass the SDK include explicitly, which is the invocation every project
gate already uses (`scripts/verify-musa.sh`,
`scripts/test-container-install.sh`, `tests/cuda-compat/container-test.sh`,
`scripts/test-vm-install.sh`):

```sh
/usr/local/musa-5.2/bin/mcc --offload-arch=mp_10 \
    -I/usr/local/musa-5.2/include -L/usr/local/musa/lib -lmusart \
    -Wl,-rpath,/usr/local/musa/lib -o myprog myprog.mu
```

The `-I` makes the SDK's consistent headers win; `-L/-lmusart/-rpath` are the
link path for the 1.5.4 runtime the resulting binary runs against. This is a
host-compilation caveat only: host (non-`__MUSACC__`) C programs, such as
`tests/musart-smoke.c`, include the 1.5.4 headers under `gcc` and compile fine
because the `musa_surface_types.h` include is guarded by `#if defined(__MUSACC__)`.

## Vendor event-report logging warning (cosmetic)

At every `mtgpu` load the kernel log may show:

```
mtgpu 0000:01:00.0: Failed to create directory: /var/log/mtgpu, ret = -2
mtgpu 0000:01:00.0: Failed to create directory: /var/log/mtgpu/event_report, ret = -2
mtgpu 0000:01:00.0: Failed to create directory: /var/log/mtgpu/event_report/<uuid>, ret = -2
mtgpu 0000:01:00.0: xid_record file create fd failed
```

Recorded 2026-11-23 with the directories already present (stale 2026-11-19
state; the `event_report/<uuid>` subdirectory carries a non-searchable mode,
`drw----r-x`). The directory and file creation logic lives in the opaque
vendor core blob `objs/x86_64/mtgpu_core.o_binary` (confirmed by `strings`),
so it cannot be patched from the source tree. `mtgpu-dkms` 3.1.0-12 ships a
tmpfiles.d entry that guarantees `/var/log/mtgpu{,/event_report}` exist on
fresh installs, which is necessary but not sufficient to silence the
warning. It is cosmetic: the complete GPU workload (memcpy, runtime API,
`mp_10` kernels, compute suite, FP64, Vulkan) passed with the warning
present. Do not delete the stale `event_report` directory as an ad-hoc fix;
its effect can only be verified across a controlled driver load in a
reviewed boot.

The code path is identified at function level in
[`root-cause-mtgpu-event-report-mkdir-2026-11-23.md`](root-cause-mtgpu-event-report-mkdir-2026-11-23.md):
the message comes from `mtgpu_event_report_persist_init`, the driver logs
the error and continues, and only the vendor XID log file is lost. That
document also shows why `-2` cannot mean "the directory is missing": the
kernel returns `-EEXIST` for an existing name, so the driver's lookup did
not observe the host's existing tree.

## Archived experiments

The CPU emulator and CPU-only experiments under
`/home/axogm/Documents/project/musa-data/research/` are not GPU evidence.
Do not use archived or stale module artifacts for the running kernel.
