#!/usr/bin/env bash
# create-cuda-compat-sources.sh — stage the musa-cuda-compat source tarball.
#
# The package payload is this project's own MIT-licensed compatibility layer
# (packaging/cuda-compat). The generated header maps and jump shims are
# committed so a build does not need the vendor SDK present, but they are
# reproducible: see `make -C packaging/cuda-compat regen` on a host that has
# the MUSA SDK installed.
#
# Output: SOURCES/musa-cuda-compat-<version>.tar.gz
# SPDX-License-Identifier: MIT
set -euo pipefail

HERE="$(cd -- "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
SRC="$HERE/../cuda-compat"
OUT_DIR="$HERE/SOURCES"
VERSION="${VERSION:-1.0.0}"
NAME="musa-cuda-compat-$VERSION"

mkdir -p "$OUT_DIR"

# Stage source files only. Local shim builds (libcuda/libcudart), Python
# bytecode, and generated top-level files from an in-tree `make regen` must not
# leak into the SRPM: %build has to compile the shims from src/ in the target
# chroot, not silently package a developer host's binaries.
(
    cd "$SRC"
    find . -type f \
        ! -name '*.o' ! -name '*.so' ! -name '*.so.*' ! -name '*.pyc' \
        ! -name '*.orig' ! -name '*~' \
        ! -path './__pycache__/*' ! -path '*/__pycache__/*' \
        ! -path './.git/*' -print0
) | tar -C "$SRC" --null --files-from=- --owner=0 --group=0 --numeric-owner \
        --transform="s,^\.,$NAME," -czf "$OUT_DIR/$NAME.tar.gz"

# The source archive must make %build compile the shims from assembly/C.
if tar -tzf "$OUT_DIR/$NAME.tar.gz" | grep -Eq '/(libcuda\.so|libcudart\.so|__pycache__)' ; then
    echo "ERROR: host build artifacts leaked into $OUT_DIR/$NAME.tar.gz" >&2
    exit 1
fi
echo "wrote $OUT_DIR/$NAME.tar.gz"
sha256sum "$OUT_DIR/$NAME.tar.gz"
