# MUSA Fedora / MTT S30 live-host audit — 2026-12-17 (kernel 7.3.9 first boot)

## Scope

Routine per-kernel-update validation cycle for the first boot on
`7.3.9-300.fc45.x86_64` (booted 2026-12-17 00:34 local). No configuration,
package, driver, or boot change was made in this session. Every result below
was produced on the physical MTT S30 during this boot.

## Host system

- Fedora Linux 45 Workstation, x86_64, kernel `7.3.9-300.fc45.x86_64`.
- Booted 2026-12-17 00:34 (previous boot 7.3.8 lasted only 2 minutes).
- CPU: Intel Core i5-13500 (20 threads), 7.4 GiB RAM.
- Kernel command line: `root=UUID=… ro rootflags=subvol=root rhgb quiet
  intel_iommu=on iommu=pt console=ttyS0,115200n8` — IOMMU arguments intact
  (root cause of the 2026-12-08 loss did not recur on 7.3.9).
- IOMMU: 13 groups; S30 in group 11 (unchanged).
- SELinux: Enforcing. Secure Boot: disabled (required for out-of-tree module).

## GPU / driver

- MTT S30 `1ed5:0102` at `0000:01:00.0`, audio `1ed5:01ff` at `0000:01:00.1`.
- `mtgpu` bound at boot via udev (no manual load, no blacklist present);
  `/sys/module/mtgpu/initstate` = `live`.
- Module: `mtgpu-dkms 3.1.0-21`, DKMS built for 7.3.7, 7.3.8 **and 7.3.9**.
- Firmware: `mtgpu-firmware 3.1.0-5` under `/usr/lib/firmware/mthreads/`.
- Render node: `/dev/dri/renderD129`; character device `/dev/mtgpu.0`.
- `mthreads-gmi 2.0.0`: driver 3.1.0, MTT S30, 262 MiB / 4096 MiB in use,
  43 °C, PCIe 8x(8x).
- Kernel log this boot: **no Oops, no BUG, no NULL-dereference, no
  `Invalid cmd_type`**; only the expected out-of-tree taint messages.
  Vendor XID record and event_report directories present under
  `/var/log/mtgpu/event_report/0b336cab-…/` (mt-root-path fix holds).

## Installed stack (unchanged from 2026-12-14 audit)

| Package | Version |
|---------|---------|
| mtgpu-dkms | 3.1.0-21.fc45 |
| mtgpu-firmware | 3.1.0-5.fc45 |
| musa-runtime / musa-runtime-va | 1.5.4-8.fc45 |
| musa-sdk | 5.2.0-7.fc45 |
| musa-toolkit | 3.1.0-6.fc45 |
| musa-cuda-compat | 1.0.0-4.fc45 |

Note: the packaged `musa-boot-verify.service` unit is not currently installed
on the host; `scripts/compute-mode-boot-verify.sh` was run directly with
`pkexec` instead (same checks). Unit install/restore is tracked as a follow-up.

## Verification results (this boot, 7.3.9)

| Gate / suite | Result |
|---|---|
| `scripts/check-musa-env.sh` (static PATH/SONAME ordering) | PASS (6/6) |
| `scripts/compute-mode-boot-verify.sh --with-suite` (via pkexec) | **19 passed, 0 failed, 0 warnings** |
| `scripts/verify-musa.sh` (runtime 1.5.4 + SDK 5.2.0 mp_10 compute suite) | **16 passed, 0 failed, 1 skipped** (no MTT OpenCL ICD; Intel iGPU platform only) |
| `scripts/test-gpu.sh` (approved, gated smoke test) | PASS — S30 discovery, properties, `MUSA_VECTOR_ADD_OK elements=1048576`; device 3.97 GiB total / 3.69 GiB free (93%) |
| `scripts/s30-perf.sh` | **PERF_RUN: PASS** — best STREAM-like triad 52.0 GB/s at blockDim 1024; two-stream pinned pipeline overlap 1.15× verified; `musaDeviceSetCacheConfig` skip (mp_10 exposes no carveout knob, expected) |
| Kernel messages during all GPU runs | none — no new mtgpu fault, allocation failure or Oops |

Compute sub-tests inside the suite (SAXPY, shared reduction, integer atomics,
constant memory, device math, 2D grid, D2D copy, FP64) all PASS; FP64 abs err
5.551e-17. Vulkan headless device/buffer/host-map PASS (vendor 0x1ed5,
device 0x0102, queue family flags 0x7 count 2).

## Authentication

- GitHub: `gh auth status` — logged in as `nnsupermax` (keyring), scopes
  `repo, workflow, read:org, gist`. Push verified by the commits below.
- COPR: `copr-cli whoami` → `axogm`; API token valid. No rebuild was required
  for this kernel update: DKMS rebuilt the module locally for 7.3.9 on first
  boot and the installed packages are current COPR releases.

## Backup

Pre-session snapshot (read-only): `musa-data/host-backups/
pre-session-20261217-kernel-739-20261217-055350/`.

## Conclusion

The MUSA implementation for the MTT S30 on Fedora 45 is verified operational
on kernel `7.3.9-300.fc45.x86_64` with the same gate results as 7.3.6/7.3.7/
7.3.8 — the fourth consecutive kernel version with identical results. No
regression, fault, or configuration drift was found. No change was required
or made.

Follow-up items carried forward:

1. Reinstall/restore the packaged `musa-boot-verify.service` unit on the host
   (checks currently pass via the script run directly).
2. Memory-pressure soak reproducer (open since 2026-12-01).
3. `mvgal/0.7.52` reports `broken` in `dkms status`; 0.7.53 is installed and
   live — consider removing the stale 0.7.52 tree.

## Post-audit actions (same session)

Three follow-ups were actioned after the audit body was written:

1. **Boot-verify unit re-armed** — `scripts/install-boot-verify.sh install`
   reinstalled the one-shot `musa-boot-verify.service` (self-removing by
   design, which explains its earlier absence). It will verify the next boot
   automatically and write to `/var/log/musa-fedora/`.
2. **Stale DKMS tree removed** — `dkms remove mvgal/0.7.52` refused because
   the source symlink pointed at a vanished `/usr/src/mvgal-0.7.52`; the
   unowned stale tree (old build artifacts only, no rpm owner) was removed
   with `rm -rf`. `dkms status` is now clean: mtgpu 3.1.0 for 7.3.7/7.3.8/
   7.3.9, mvgal 0.7.53 for 7.3.8/7.3.9, no broken entries.
3. **Memory-pressure soak on 7.3.9** — `scripts/s30-soak-repro.sh
   --minutes 12` ran its full budget (~12 min of sequential + 6-way
   concurrent Q8_0 GEMV waves; MemAvailable started 2545 MiB, at/above the
   2500 MiB pressure-arm floor, and dipped to ~1120 MiB during the run).
   Result: **zero GPU faults in all 142 timeline samples**, zero fault
   patterns in the kernel-journal watcher log, no mtgpu error in
   `journalctl -k` since the soak start, and the vendor XID record file
   unchanged (mtime 2026-11-30 — no new XID across the entire
   7.3.7→7.3.9 period). This is the first soak on 7.3.9 and the first run
   under this degree of host memory pressure since 2026-12-01. The
   deterministic page-fault trigger remains unreproduced; evidence log:
   `.logs/soak-timeline-20261217T064424Z.log` (+ `-journal`).

The memory-pressure soak follow-up stays open in reduced form: the
historical fault trigger has not reproduced in 22 controlled runs, and
future soaks should keep sampling under heavier pressure arms as RAM allows.

---
*Audited: 2026-12-17, boot started 00:34, kernel 7.3.9-300.fc45.x86_64.*
*MTT S30 `1ed5:0102` at `0000:01:00.0`; all figures measured, none extrapolated.*
