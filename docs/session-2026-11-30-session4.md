# Session 4 status — 2026-11-30

Continuation of the MUSA/MTT S30 stack. This session focused on closing the open
safety item from session 3 and verifying audit follow-ups. No driver, firmware,
bootloader, or system-critical configuration was modified; no GPU unbind /
blacklist / reload was performed.

## 1. GPU compute page fault — root cause narrowed (see dedicated doc)

The session-3 audit left the intermittent `XID=1000003-gpu_memory_page_fault`
root cause "not established." This session identified:

- **Workload:** `gemv_bench` (`tests/musa-infer/gemv-bench.mu`), PIDs
  `191713, 219711, 219738, 219756, 220640, 220667`.
- **Fault:** firmware MMU **page-table read fault** by the shader (USC) during
  CDM compute (`submCmd 104`, `dmType 4`), read VA `0x000100f20080` (varies per
  process), `FW_PANIC:false`, `SEV=warn`.
- **Not deterministic:** 21 controlled runs (single / 12× sequential / 6×
  concurrent) produced **zero** new faults; kernels are numerically correct and
  statically in-bounds.

Full analysis: [root-cause-gpu-page-fault-2026-11-30](root-cause-gpu-page-fault-2026-11-30.md).
A driver/firmware patch is deliberately **not** made because the fault is not
reproducible and the initiating component (driver vs runtime vs vendor firmware)
is not yet identified — guessing would violate the "no unverified workaround"
rule.

## 2. Test-harness robustness fix (code change)

`tests/musa-infer/gemv-bench.mu` conflated correctness and performance in one
gate, producing a **false `GEMV_BENCH_STATUS: FAIL`** whenever the vector kernel
was momentarily slower than legacy (small shapes, or scheduler contention under
concurrent load). Verified: a 6-way concurrent run tripped the old gate at
`0.27×` despite passing correctness. Fix: **correctness** (vector == legacy ==
host reference) is always gated; the **performance** gate ("vector faster") is
enforced only at the canonical reference shape `5632×2048`. Verified after the
change: `512×512` → `PASS` (perf advisory), `5632×2048` → `PASS` @ `1.92×`.

## 3. Audit configuration follow-ups (verified, no change required)

- **`/etc/dracut.conf.d/99-musa-mtgpu.conf` drift** (`rpm -V` `S.5....T.`):
  re-extracted the `mtgpu-dkms` RPM payload and compared effective directives.
  Both the packaged and live files contain the identical functional directive
  `omit_drivers+=" mtgpu "`. The difference is **comment prose only** (the
  packaged comment is the more accurate one, correctly noting the exclusion is
  hygiene and not the XID-record fix). Because the file is `%config(noreplace)`,
  the drift is **benign** and reinstalling does **not** regress the working
  directive. No action taken. *(This corrects the session-3 concern that a
  reinstall might regress — it does not.)*
- **Stale `mvgal/0.7.48` DKMS registration** (`dkms status` → `broken`, missing
  `/usr/src/mvgal-0.7.48`): `mvgal` is a **separate multivendor GPU-abstraction
  module** (backends for nvidia/amd/intel/adreno/mtt), **not part of the MUSA
  stack** shipped here. Version `0.7.50` is installed and supersedes it. Left
  untouched per session-3 guidance to not modify another project's DKMS state
  until ownership/rollback are clear. Tracked for the owner to run
  `dkms remove mvgal/0.7.48 --all` when convenient.

## 4. Verified current state (this boot)

- GPU present & bound: `0000:01:00.0` `1ed5:0102` → `mtgpu`; audio `mtsnd`.
- `musaInfo` `rc=0`: MTT S30, 8 SMs, 3.97 GB, `computeMode 0`, warp 128.
- Firmware present under `/usr/lib/firmware/mthreads/` (1.0.0.0–2.0.0.0 + shell).
- `gemv_bench` reference shape: **PASS**, vector `1.92×` faster than legacy,
  numerically correct. Zero page faults across 21 controlled runs.
- COPR auth `axogm`; GitHub auth `nnsupermax` (both verified in session 3).

## Not done this session (still open)

- Deterministic reproducer for the intermittent compute page fault (steps in the
  root-cause doc). Requires a controlled memory-pressure soak harness.
- VM-first clean-install validation (needs a Fedora guest image + libvirt/
  `virt-install`; absent on this host). Disposable-container testing passed with
  S30 passthrough previously, but that is not the required clean-VM test.
- Full 24/24 COPR chroot re-verify with a longer per-chroot timeout (session-3
  run hit a 120 s dnf timeout on `musa-mtt-s30` after 2/5 chroots).
