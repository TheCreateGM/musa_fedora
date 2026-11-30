# Root cause — boot-verify harness defects (SIGPIPE inversion + self-blocking wait), 2026-11-30

The one-shot `musa-boot-verify.service` run on the first boot with
`mtgpu-dkms 3.1.0-20` (boot `0d86c2ff…`, 04:46 UTC) reported
**17 passed, 1 failed, 1 warning** (`/var/log/musa-fedora/compute-mode-boot-latest.log`):

```
04:47:48Z   [FAIL] graphical.target is not active within 90s
04:47:49Z   [WARN] no 'captured real root' line this boot (check build_version)
```

Both messages were **false**: the driver fix worked on that boot (journal at
04:46:10 `mtgpu: captured real root for workqueue path resolution (sb_dev=0x26)`,
and the record file `/var/log/mtgpu/event_report/<uuid>/xid_records` was
created at 04:46:13 with mtime `2026-11-30 04:46:13`), and the desktop was
fine (`gdm` active at 04:46:18, a GNOME session at 04:46:20, gnome-shell
running throughout). Two defects in the *checking harness* produced the false
report. Both are fixed here; neither defect is a GPU, driver or desktop
failure.

Companion analysis (research copy):
`musa-data/research/boot-verify-sigpipe-and-self-block-2026-11-30.md`.

---

## Defect 1 — `producer | grep -q` under `set -o pipefail` inverts on a match

The script runs `set -uo pipefail`. In

```bash
journalctl -k -b 0 2>/dev/null | grep -q 'captured real root for workqueue'
```

`grep -q` closes its input on the first match; `journalctl` then writes into a
broken pipe and dies with **SIGPIPE (141)**. Without `pipefail` the pipeline
status would be `grep`'s (`0`), but with `pipefail` the producer's 141 wins:

```
$ set -o pipefail
$ journalctl -k -b 0 | grep -q 'captured real root for workqueue'; echo $?
141        # MATCH -> non-zero -> the `if` takes the else branch
$ journalctl -k -b 0 | grep -q 'this-string-does-not-exist-xyz'; echo $?
1         # no match -> also non-zero
```

The check therefore reported "absent" **exactly when the line was present**.
Its logic is inverted: it can only ever warn.

### Which sites were exposed, and in which direction

Only producers larger than the 64 KiB pipe buffer can hit it, because a
small producer finishes writing into the pipe buffer before `grep -q` exits.
Measured on this host (2026-11-30):

| Site | producer | size | failure direction |
|---|---|---|---|
| `compute-mode-boot-verify.sh:217` (6b, `captured real root`) | `journalctl -k -b 0` | 125 KB | false WARN (observed) |
| `compute-mode-boot-verify.sh:202` (`Invalid cmd_type`) | `journalctl -k -b 0` | 125 KB | **fail-open**: an ABI-mismatch line present → reported OK |
| `compute-mode-boot-verify.sh:176` (blacklist) | `modprobe -c` | **2.2 MB** | **fail-open**: blacklisting mtgpu → reported OK |
| `tests/cuda-compat/run.sh:117` | `readelf -r` per symbol | up to 80 KB+ | false "unresolved shim entry point" |

The blacklist check is the safety-critical one (its whole purpose is to detect
a boot-time block of the driver), and the fail-open direction was proven, not
inferred:

```
$ set -o pipefail
$ modprobe -c | grep -qiE '^[[:space:]]*blacklist'; echo $?
141                                       # 30 blacklist lines DO exist
$ if modprobe -c | grep -qiE '^[[:space:]]*blacklist'; then echo bad; else echo ok; fi
ok                                        # FAIL-OPEN
$ cfg="$(modprobe -c)"; if grep -qiE '^[[:space:]]*blacklist' <<<"$cfg"; then echo bad; else echo ok; fi
bad                                       # CORRECT
```

The same host pattern already exists elsewhere in the tree — see the comment
in `scripts/hardware/test-vaapi.sh` ("grep -q closes its input early … capture
first, match on a here-string"), adopted after the 2026-11-25 session.

### Fixes

1. `scripts/compute-mode-boot-verify.sh`
   * section 5: `modprobe_cfg="$(modprobe -c)"` captured, matched with `<<<`.
   * sections 6 and 6b: the kernel log is read **once** into a temp file and
     grepped from the file (no producer left → no SIGPIPE), which also removes
     four repeated `journalctl` invocations. The file is additionally a
     **vacuous-pass guard**: if `journalctl -k -b 0` returns nothing, the log
     now reports `[FAIL] kernel log read returned no data …` instead of
     silently passing every fault scan that follows (an empty read would have
     produced three OKs and one WARN — precisely the shape of the 04:47 log).
   * section 6b now prints the `MTGPU Driver Version` line when the
     `captured real root` line is genuinely absent, so the WARN points at the
     loaded build instead of saying "check build_version" with no version.
   * section 8: `printf | grep -qi 'S30'` → `grep -qi 'S30' <<<"$out"`.
2. `scripts/verify-copr-chroots.sh:158` — `printf | grep -qE` → here-string.
3. `tests/cuda-compat/run.sh` — the relocation table is read **once per
   library** with `relocs="$(readelf -r "$lib")"` and matched per symbol on a
   here-string. This fixes the false-FAIL *and* removes an O(n) full-table
   parse per exported symbol (a `readelf` per shim entry point).

Sites left unchanged after measurement: `lspci -nn | grep -q` (2 KB),
`objdump -p | grep -q` (≤3.2 KB), `musaInfo`/`mthreads-gmi | grep -q`
(≤1.8 KB) — all far below the pipe buffer, so their status is the `grep`
status by construction.

## Defect 2 — the `graphical.target` check waits on its own job

The unit is `WantedBy=multi-user.target`, and systemd orders
`graphical.target` **after** `multi-user.target`. The service polls
`graphical.target` while it is running, but *itself* holds up the
`multi-user.target` job that `graphical.target` waits for: a circular wait
that resolves only when the 90 s timeout expires. The check can never pass
under `--systemd`.

Evidence, this boot (journal `0d86c2ff…`):

```
04:46:17Z  service starts, polls graphical.target every 2 s
04:47:47Z  90 s budget exhausted -> [FAIL]
04:47:51Z  service job completes
04:47:51Z  systemd[1]: Reached target multi-user.target
04:47:51Z  systemd[1]: Reached target graphical.target      <- immediately after
04:47:52Z  musa-boot-verify.service: Main process exited, code=exited, status=1/FAILURE
```

`systemd-analyze` corroborates:

```
graphical.target @1min 44.081s
  └─multi-user.target @1min 44.081s          (should be ~12 s; see getty.target @12.354s)
blame: 1min 34.191s musa-boot-verify.service  (the poll loop itself)
```

`graphical.target` and `multi-user.target` both activate at 1 min 44 s — the
moment the service's own job finished — while their entire remaining critical
chain completed by 12 s.

The check has therefore **never passed in a systemd run**: it FAILed on
2026-11-24, 2026-11-26 and 2026-11-30. The 2026-11-25 record declared it fixed
because the *live manual* re-run passed (14/0/0) — outside the transaction there
is no job to block, so a manual run and a boot run disagree. The desktop was
never affected (a `logind` session reached `graphical-session.target` at
04:46:20, 14 s into the boot).

### Fix

The check now detects its own job in `systemctl list-jobs`. If the one-shot is
running and `graphical.target` is still inactive, that state is *guaranteed by
construction* and is reported as

```
[ OK ] graphical.target deferred by this check's own job (self-exclusion, not a desktop failure)
       123 musa-boot-verify.service start running
       our job holds multi-user.target, which graphical.target waits for: activation completes when this run exits
```

while `gdm` and `gnome-shell` (the real desktop evidence) are still required.
A manual run (no job) keeps the original poll-and-fail behaviour. GDM startup
race handling from 2026-11-25 is unchanged.

## Verification after the fixes (2026-11-30)

| gate | result |
|---|---|
| Live replay of the gate, this boot (sections 1–8) | **18 passed, 0 failed, 0 warnings** — 6b now `[ OK ] driver captured the real root at module init` |
| Synthetic boot-state run (stubbed `systemctl`: gdm active, `graphical.target` down, our job in `list-jobs`) | **18 passed, 0 failed, 0 warnings** — self-exclusion branch taken |
| `scripts/verify-musa.sh --skip-memcpy` | **15 passed, 0 failed, 2 skipped** (unchanged baseline) |
| `tests/cuda-compat/run.sh` (incl. the fixed ABI gate) | **17 passed, 0 failed, 0 skipped** |
| `scripts/verify-copr-chroots.sh` | **24 passed, 0 failed** (8 packages × 5 chroots × 2 projects) |

No GPU, driver, firmware, kernel, bootloader or display configuration was
changed by this work; only three read-only verification scripts were edited.

## What this does and does not prove

**Proven:** the `mt-root-path` fix in the installed `mtgpu-dkms 3.1.0-20`
module works on real hardware (journal line + `xid_records` file created this
boot, 04:46:13); the harness now detects it; the blacklist/fault scans can no
longer fail open; the `graphical.target` observation is no longer a false
failure.

**Still to be captured:** one clean *systemd* end-to-end run of the corrected
gate (the four defects above were all found in the first one). The one-shot
unit is re-armed with
`scripts/install-boot-verify.sh install`; the next boot writes
`/var/log/musa-fedora/compute-mode-boot-<ts>.log` and the result is appended
to [hardware-validation-2026-11-30](hardware-validation-2026-11-30.md).
Neither defect can be fully replayed before that boot: the SIGPIPE path needs
the boot-time journal read and the self-exclusion branch needs the service's
own job in the graph. The stubbed-state run exercises branch selection, not
systemd itself.
