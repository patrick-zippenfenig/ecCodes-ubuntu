#!/usr/bin/env bash
set -euo pipefail

: "${ECCODES_VERSION:?}" "${DISTRO:?}" "${ARCH:?}"
test "$(dpkg --print-architecture)" = "$ARCH"
export DEBIAN_FRONTEND=noninteractive
apt-get update
# Install the declared build dependencies from the local control file.
apt-get install -y --no-install-recommends build-essential devscripts equivs
mk-build-deps --install --remove --tool 'apt-get -y --no-install-recommends' packaging/debian/control

# A stable changelog timestamp also makes shared Multi-Arch documentation
# identical across builds on different architectures.
export SOURCE_DATE_EPOCH=${SOURCE_DATE_EPOCH:-$(stat -c %Y eccodes/NEWS)}
cp -a packaging/debian eccodes/debian
bash scripts/build-static-aec.sh
cd eccodes
# The suffix also sorts after the previous combined VERSION~DISTRO package.
version="${ECCODES_VERSION}-1~${DISTRO}"
cat > debian/changelog <<EOF
eccodes ($version) $DISTRO; urgency=medium

  * Build upstream ecCodes with the Ubuntu binary package split.

 -- Patrick Zippenfenig <patrick@zippenfenig.de>  $(date -u -d "@$SOURCE_DATE_EPOCH" -R)
EOF
# Run after all upstream targets are defined, before CMake generates exports.
# shellcheck disable=SC2016
printf '\ninclude("${CMAKE_CURRENT_SOURCE_DIR}/debian/libraries.cmake")\n' >> CMakeLists.txt
# Build data/doc on each architecture for local installation tests. Only the
# amd64 job publishes the architecture-independent packages.
dpkg-buildpackage -us -uc -b -j"$(nproc)"
cd ..
mkdir -p packages
mv libeccodes*.deb packages/
