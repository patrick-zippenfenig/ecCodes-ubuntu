#!/usr/bin/env bash
set -euo pipefail

# Keep this pin and checksum together. Bundled security fixes require rebuilding
# ecCodes, including releases whose ecCodes source version has not changed.
aec_version=1.1.8
aec_sha256=660dc7cef65e1749a773439e39b25a7a6cee8f4c6d9739409dea037fac8ff4c7
work_dir=$(mktemp -d)
trap 'rm -rf "$work_dir"' EXIT
prefix=$(realpath eccodes/debian)/aec
curl --fail --location --retry 3 \
    "https://github.com/Deutsches-Klimarechenzentrum/libaec/releases/download/v${aec_version}/libaec-${aec_version}.tar.gz" \
    --output "$work_dir/libaec.tar.gz"
printf '%s  %s\n' "$aec_sha256" "$work_dir/libaec.tar.gz" | sha256sum --check
tar -xzf "$work_dir/libaec.tar.gz" -C "$work_dir"
cd "$work_dir/libaec-$aec_version"
# Autotools also works with Jammy's CMake, which is too old for libaec's
# CMake build. PIC is required when embedding the archive in libeccodes.so.
./configure --prefix="$prefix" --disable-shared --enable-static --with-pic
make -j"$(nproc)"
make check -j"$(nproc)"
make install
install -m 644 LICENSE.txt "$prefix/LICENSE.txt"
