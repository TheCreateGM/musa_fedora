# RPM signing and verification

The Fedora packages in this project are built locally and are **unsigned by
default**. Packages published through Copr are signed by Copr's build service;
packages built on this host are not. This document describes the local
signing path that closes that gap: a dedicated OpenPGP key in the builder's
own GnuPG home, `rpmsign` to sign the built set, and `rpmkeys` to verify a set
without touching the system RPM keyring.

Red Hat's Fedora package signing keys cannot be used or reproduced here: those
are held by the Fedora Project and the package set is therefore **not
upstream-qualified**. What this workflow provides is integrity and provenance
for the locally built artifacts.

## Tooling

| Command | Purpose |
|---|---|
| `scripts/rpm-signing.sh keygen` | create or reuse the local build-signing key |
| `scripts/rpm-signing.sh fingerprint` | print the key fingerprint |
| `scripts/rpm-signing.sh export` | write the armored public key to `packaging/rpm/keys/` |
| `scripts/rpm-signing.sh sign` | sign every RPM below the build tree |
| `scripts/rpm-signing.sh verify` | verify signatures against a public key |
| `scripts/rpm-signing.sh check` | report the signing state (read-only) |

Requirements: `gpg`, `rpmsign`, `rpmkeys` (all in `rpm`/`gnupg2` packages),
and `rpmbuild` for producing the packages.

## Verification record — 2026-11-23

The complete local 5-RPM set (`mtgpu-dkms` 3.1.0-11, `mtgpu-firmware` 3.1.0-4,
`musa-runtime` 1.5.4-3, `musa-sdk` 5.2.0-6, `musa-toolkit` 3.1.0-3) was signed
with the local build-signing key `763A7D1470E1672E236F290EFBA85A80C8D8BC89`
via `scripts/rpm-signing.sh sign` (unsigned originals preserved as
`*.rpm.unsigned`) and verified with `scripts/rpm-signing.sh verify`:
`VERIFIED_PACKAGES: 5`, every package `OK` against the armored public key in
`packaging/rpm/keys/musa-fedora-signing-key.asc`. The key is tracked in the
repository; the revocation certificate (`*.rev`) is not. This closes the
"local packages are unsigned by default" gap for the current local-build
tree; packages published by Copr remain signed by the Copr build service.

## Host-wide trust rollout — 2026-11-27

Until this session the system RPM keyring did not know the project key, so
plain `rpm -K` reported `digests SIGNATURES NOT OK` on local packages while
`scripts/rpm-signing.sh verify` (temporary keyring) reported `OK`. Both halves
of that gap are now closed:

1. **Signing.** The current local-build tree holds 8 RPMs — `mtgpu-dkms`
   3.1.0-16, `mtgpu-firmware` 3.1.0-5, `musa-runtime` 1.5.4-8,
   `musa-runtime-va` 1.5.4-8, `musa-runtime-display` 1.5.4-8, `musa-sdk`
   5.2.0-7, `musa-toolkit` 3.1.0-6 and `musa-cuda-compat` 1.0.0-1. All eight
   were unsigned (`signed packages: 0/8`); `scripts/rpm-signing.sh sign`
   signed every one (`SIGNED_PACKAGES: 8`) and `verify` then reported
   `VERIFIED_PACKAGES: 8`, each `OK` against
   `packaging/rpm/keys/musa-fedora-signing-key.asc`.
2. **Trust rollout.** The public key was imported into the system RPM keyring
   with elevated privileges and an absolute path:

   ```sh
   pkexec rpm --import /home/axogm/Documents/project/musa-fedora/packaging/rpm/keys/musa-fedora-signing-key.asc
   ```

   A relative path fails with `import read failed(2)` under `pkexec` — the
   working directory is not what the script expects. Afterwards `rpm -K` on
   the whole local set reports **`digests signatures OK` for 8/8**, and
   `rpm -qa gpg-pubkey*` shows
   `gpg-pubkey-763a7d1470e1672e236f290efba85a80c8d8bc89-6afc1175`.

Signing touches only the RPM header: the cpio payloads of the signed packages
are byte-identical to their `.unsigned` backups
(`rpm2cpio … | sha256sum` → `a4b5265f…` and `9fb64893…` for `musa-sdk` and
`mtgpu-dkms`, and `rpm -K --nosignature` still reports `digests OK`), so the
package payloads did not change. Rolling the key back out of the system
keyring is:

```sh
pkexec rpm -e gpg-pubkey-763a7d1470e1672e236f290efba85a80c8d8bc89
```

Re-run `scripts/rpm-signing.sh sign` after each local rebuild: a freshly built
package is unsigned until signed, and `check` reports the current ratio.

## Re-sign + detector fix — 2026-12-01

`check` reported `0/8` on the current local-build tree even though the doc
recorded 8/8 on 2026-11-30 — two independent causes, both fixed:

1. **Real drift:** the 2026-11-30 late rebuilds (cuda-compat 1.0.0-3 header
   fix, mtgpu-dkms 3.1.0-20) refreshed the RPMs after the last signing pass,
   leaving the tree unsigned — exactly the "re-sign after each rebuild" rule
   above, which had been missed. `sign` re-signed all 8 packages with the
   current key `BFAB85E6884C116DAA985DF0C2B44B18E3841DC2`
   (`SIGNED_PACKAGES: 8`), `verify` reports `VERIFIED_PACKAGES: 8`, and plain
   `rpm -K` reports `digests signatures OK` for 8/8 against the system keyring.
2. **Detector bug:** `rpm_is_signed()` grepped `rpm -Kv` for
   `signature, key ID`, but RPM 6.1.0 prints `signature, key fingerprint:` —
   so `check` counted every signed package as unsigned. The regex now accepts
   both formats, and `check` reports `8/8`.

The rpm-signing state as of this date: tracked `.asc` and `signing-key.fpr`
match the only secret key in the builder keyring (`BFAB85E6…`); the revocation
certificates for both the rotated-out key (`763A7D14…`) and the current key
exist locally under `packaging/rpm/keys/` and remain untracked by git.

## Key rotation — 2026-11-27 (session 4)

The 2026-11-17 key could no longer sign non-interactively: the gpg-agent
launched `pinentry-gnome3` and `rpmsign` died with `signing failed: Timeout`.
Inspection of `~/.gnupg/private-keys-v1.d` showed the private subkey stored
under `openpgp-s2k3-ocb-aes` with a real salt/iteration S2K — i.e. the key
was in fact passphrase-protected, contradicting the "no passphrase" claim
above (the keygen path predates this script's batch flow). A passphrase is
not available to an unattended build, so the key was rotated rather than
worked around:

1. `gpg --batch --yes --delete-secret-keys/--delete-keys
   763A7D1470E1672E236F290EFBA85A80C8D8BC89` — old secret key destroyed;
   its revocation certificate remains stored outside the repo; the old
   **public** key stays imported in the system RPM keyring so packages
   signed before this rotation keep verifying.
2. `scripts/rpm-signing.sh keygen` was fixed to force the loopback recipe
   (`--batch --pinentry-mode loopback --passphrase ""`), proven in a scratch
   keyring to produce a genuinely unprotected key that signs with no agent
   prompt. New fingerprint:
   **`BFAB85E6884C116DAA985DF0C2B44B18E3841DC2`**.
3. `scripts/rpm-signing.sh export` refreshed
   `packaging/rpm/keys/musa-fedora-signing-key.asc`; `sign` + `verify`
   reported **8/8** for the current local-build tree (all rebuilt packages
   are signed with the new key; the `1.0.0-2` cuda-compat rebuild was
   re-signed after its header fix).
4. Importing the new key into the system RPM keyring needs `pkexec`
   (`pkexec rpm --import <abs-path>.asc`). At the end of that session the
   dialog had not been answered; it was completed shortly after — the keyring
   now carries `gpg-pubkey-bfab85e6884c116daa985df0c2b44b18e3841dc2` with
   install time **2026-11-27 04:07 UTC**. Re-verified 2026-11-30: after
   signing the current local set (`mtgpu-dkms` 3.1.0-20 …
   `musa-cuda-compat` 1.0.0-3, `SIGNED_PACKAGES: 8`), plain `rpm -K` reports
   **`digests signatures OK` for 8/8** against the system keyring and
   `scripts/rpm-signing.sh verify` reports `VERIFIED_PACKAGES: 8`.
   Copr-published packages are unaffected — Copr re-signs with its own key
   (both project keys are in the keyring:
   `gpg-pubkey-0f9e1b00…` for `musa-fedora`, `gpg-pubkey-ee845883…` for
   `musa-mtt-s30`).

## Creating the key

```sh
scripts/rpm-signing.sh keygen
```

This creates an RSA-4096 signing key in the caller's `~/.gnupg` with the user
ID `MUSA Fedora Local Signing Key <musa@fedoraproject.org>`. The key has no
passphrase so that unattended local builds work; the keyring directory is
mode 0700 and the private key never leaves the builder's home directory.

A passphrase-protected key can be used instead, as long as the agent can
answer the pinentry (run `gpgconf --kill gpg-agent` after changing the
key's passphrase, and keep the agent's cache alive during the build).

The fingerprint is written to `packaging/rpm/keys/signing-key.fpr`, and the
revocation certificate that GnuPG stores next to the key is copied into the
same directory. **Keep the revocation certificate out of shared storage**: it
can revoke the key. It is excluded from version control by `.gitignore`.

## Signing

```sh
scripts/rpm-signing.sh sign
```

Every RPM below `packaging/rpm/local-build/RPMS` is signed with
`rpmsign --addsign`. The unsigned original is kept next to the package as
`<package>.rpm.unsigned` so that a build can be reproduced byte for byte.
Already signed packages are skipped; use `--force` to replace an existing
signature (`rpmsign --resign`).

## Verifying

```sh
scripts/rpm-signing.sh verify
```

Verification imports the exported public key into a *temporary* rpmkeys
database below `$TMPDIR` and checks every package with
`rpmkeys --checksig`. No root privileges, no system keyring, and no package
database are involved, so a set downloaded from a build host can be checked by
a user without administrative rights.

To verify a set against a key that is not in this tree:

```sh
scripts/rpm-signing.sh verify --key /path/to/public-key.asc
```

To make the key known to the system RPM database (needs root, and adds the
key to the trust store of every user of the machine):

```sh
sudo rpm --import packaging/rpm/keys/musa-fedora-signing-key.asc
rpm -K musa-sdk-5.2.0-6.fc45.x86_64.rpm
```

## Signed package set verified on this host

The five Fedora 45 packages built on this host were signed and verified with
this workflow:

```
$ scripts/rpm-signing.sh check
signed packages: 5/5

$ scripts/rpm-signing.sh verify
OK      mtgpu-dkms-3.1.0-5.fc45.noarch.rpm
OK      mtgpu-firmware-3.1.0-2.fc45.noarch.rpm
OK      musa-runtime-1.5.4-3.fc45.x86_64.rpm
OK      musa-sdk-5.2.0-6.fc45.x86_64.rpm
OK      musa-toolkit-3.1.0-1.fc45.x86_64.rpm
VERIFIED_PACKAGES: 5
```

Key fingerprint and the verification log are recorded in
[the current state report](current-state-2026-11-17.md).

## Limits

* The signature proves that the packages were signed by the holder of this
  key. It does not make the packages upstream Fedora packages.
* The key is local to this builder. Publishing the packages through Copr
  keeps Copr's own signature, which is what users of the Copr repository
  verify.
* `rpm -K --nosignature` (used elsewhere in this project) only checks the
  digests and stays silent about signatures; use `rpm-signing.sh verify` when
  signature status matters.
