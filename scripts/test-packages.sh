#!/usr/bin/env bash
set -euo pipefail

: "${ECCODES_VERSION:?}" "${DISTRO:?}" "${ARCH:?}"
version="${ECCODES_VERSION}-1~${DISTRO}"
package_dir="$PWD/packages"
packages=(libeccodes0 libeccodes-dev libeccodes-data libeccodes-tools libeccodes-doc)
files=()
for package in "${packages[@]}"; do
    architecture=$ARCH
    case "$package" in libeccodes-data|libeccodes-doc) architecture=all ;; esac
    file="$package_dir/${package}_${version}_${architecture}.deb"
    test "$(dpkg-deb -f "$file" Package)" = "$package"
    test "$(dpkg-deb -f "$file" Version)" = "$version"
    test "$(dpkg-deb -f "$file" Architecture)" = "$architecture"
    test -z "$(dpkg-deb -f "$file" Provides)"
    test -z "$(dpkg-deb -f "$file" Conflicts)"
    # The bundled codec must not add a direct system libaec dependency.
    if dpkg-deb -f "$file" Depends | grep -E '(^|[, ])libaec'; then exit 1; fi
    files+=("$file")
done

export DEBIAN_FRONTEND=noninteractive
# Minimal Ubuntu container images normally discard documentation at unpack time.
printf 'path-include=/usr/share/doc/*\n' > /etc/dpkg/dpkg.cfg.d/zz-eccodes-docs
apt-get update
# The runtime must work with data alone, without the headers or command-line tools.
apt-get install -y --no-install-recommends "${files[0]}" "${files[2]}"
if command -v grib_ls; then exit 1; fi
# dpkg-dev is installed below; the runtime-only check uses the package file list.
if dpkg-query -L libeccodes0 | grep -E '/usr/(bin|include)/|/libeccodes\.so$'; then exit 1; fi

apt-get install -y --no-install-recommends "${files[@]}" build-essential cmake pkg-config gfortran python3
# Shared directories are fine; files and symlinks must have exactly one owner.
python3 - "${files[@]}" <<'PYTHON'
import io
import subprocess
import sys
import tarfile

owners = {}
for package in sys.argv[1:]:
    archive = subprocess.check_output(["dpkg-deb", "--fsys-tarfile", package])
    with tarfile.open(fileobj=io.BytesIO(archive), mode="r:") as contents:
        for member in contents:
            if member.isdir():
                continue
            if member.name in owners:
                raise SystemExit(f"Overlapping file {member.name}: {owners[member.name]} and {package}")
            owners[member.name] = package
PYTHON
multiarch=$(dpkg-architecture -qDEB_HOST_MULTIARCH)
work_dir=$(mktemp -d)
trap 'rm -rf "$work_dir"' EXIT
cd "$work_dir"

cat > smoke.c <<'C'
#include <eccodes.h>
#include <math.h>
#include <stdlib.h>
#include <string.h>
int main(void) {
    codes_handle *handle = codes_handle_new_from_samples(NULL, "GRIB2");
    if (!handle) return 1;
    size_t count = 0, packing_length = 10, message_length = 0;
    const void *message = NULL;
    if (codes_get_size(handle, "values", &count) || count < 2) return 2;
    double *values = malloc(count * sizeof(*values));
    if (!values) return 3;
    for (size_t i = 0; i < count; ++i) values[i] = (double)(i % 97) / 4;
    if (codes_set_string(handle, "packingType", "grid_ccsds", &packing_length) ||
        codes_set_long(handle, "bitsPerValue", 24) ||
        codes_set_double_array(handle, "values", values, count) ||
        codes_get_message(handle, &message, &message_length)) return 4;
    codes_handle *decoded = codes_handle_new_from_message_copy(NULL, message, message_length);
    if (!decoded || codes_get_double_array(decoded, "values", values, &count)) return 5;
    char packing[32];
    packing_length = sizeof(packing);
    if (codes_get_string(decoded, "packingType", packing, &packing_length) ||
        strcmp(packing, "grid_ccsds")) return 7;
    for (size_t i = 0; i < count; ++i)
        if (!isfinite(values[i]) || fabs(values[i] - (double)(i % 97) / 4) > 0.0001) return 6;
    free(values);
    codes_handle_delete(decoded);
    return codes_handle_delete(handle);
}
C
cat > smoke.f90 <<'F90'
program smoke
    use eccodes
    implicit none
    integer :: handle
    call codes_grib_new_from_samples(handle, "GRIB2")
    call codes_release(handle)
end program smoke
F90
cat > CMakeLists.txt <<'CMAKE'
cmake_minimum_required(VERSION 3.16)
project(eccodes_consumer C CXX Fortran)
find_package(eccodes CONFIG REQUIRED)
add_executable(consumer smoke.c)
target_link_libraries(consumer PRIVATE eccodes)
add_executable(consumer_static smoke.c)
target_link_libraries(consumer_static PRIVATE eccodes-static)
add_executable(consumer_fortran_static smoke.f90)
target_link_libraries(consumer_fortran_static PRIVATE eccodes_f90-static)
CMAKE

check_installation() {
    for package in "${packages[@]}"; do
        test "$(dpkg-query -W -f='${Version}' "$package")" = "$version"
    done
    test "$(dpkg-query -S "/usr/lib/$multiarch/libeccodes.so.0" | cut -d: -f1)" = libeccodes0
    test "$(dpkg-query -S "/usr/lib/$multiarch/libeccodes.so" | cut -d: -f1)" = libeccodes-dev
    test -f /usr/share/doc/libeccodes-doc/html/index.html
    test -f /usr/share/doc/libeccodes-doc/html/jquery.js
    test -f "/usr/lib/$multiarch/libeccodes_static.a"
    test -f "/usr/lib/$multiarch/libeccodes_f90_static.a"
    readelf -d "/usr/lib/$multiarch/libeccodes.so.0" | grep -F 'Library soname: [libeccodes.so.0]'
    if readelf -d "/usr/lib/$multiarch/libeccodes.so.0" | grep -E 'NEEDED.*libaec'; then exit 1; fi
    # AEC's public symbols must not interpose on another library's codec.
    if nm -D --defined-only "/usr/lib/$multiarch/libeccodes.so.0" | grep -E ' aec_'; then exit 1; fi
    grib_ls -V
    grib_get -p edition /usr/share/eccodes/samples/GRIB2.tmpl | grep -x 2
    # These flags deliberately undergo shell splitting, as pkg-config intends.
    # shellcheck disable=SC2046
    cc smoke.c $(pkg-config --cflags --libs eccodes) -o smoke
    ./smoke
    # Ubuntu names the static archive eccodes_static rather than eccodes.
    # shellcheck disable=SC2046
    cc smoke.c $(pkg-config --cflags --libs --static eccodes | sed 's/-leccodes/-l:libeccodes_static.a/g') -o smoke-static
    ./smoke-static
    gfortran -I"/usr/include/$multiarch" smoke.f90 -leccodes_f90 -o smoke-fortran
    ./smoke-fortran
    cmake -S . -B build
    cmake --build build
    ./build/consumer
    ./build/consumer_static
    ./build/consumer_fortran_static
    for executable in smoke-static build/consumer_static build/consumer_fortran_static; do
        if readelf -d "$executable" | grep -E 'NEEDED.*(libaec|libeccodes)'; then exit 1; fi
    done
}
check_installation

# Reproduce the old combined package's overlapping files and Provides/Conflicts,
# then check that APT can replace it with all five real packages without forcing.
mkdir -p legacy/DEBIAN
for file in "${files[@]}"; do
    dpkg-deb -x "$file" legacy
done
runtime_depends=$(dpkg-deb -f "${files[0]}" Depends)
tools_depends=$(dpkg-deb -f "${files[3]}" Depends)
external_depends=$(printf '%s, %s' "$runtime_depends" "$tools_depends" | python3 -c '
import sys
print(", ".join(sorted({d.strip() for d in sys.stdin.read().split(",") if d.strip() and not d.strip().startswith("libeccodes")})))
')
cat > legacy/DEBIAN/control <<CONTROL
Package: libeccodes0
Version: ${ECCODES_VERSION}~${DISTRO}
Architecture: $ARCH
Maintainer: ecCodes packaging test <nobody@example.invalid>
Description: Legacy combined ecCodes package upgrade fixture
Depends: $external_depends
Provides: libeccodes-dev, libeccodes-data, libeccodes-tools, libeccodes-doc
Conflicts: libeccodes-dev, libeccodes-data, libeccodes-tools, libeccodes-doc
Replaces: libeccodes-dev, libeccodes-data, libeccodes-tools, libeccodes-doc
CONTROL
dpkg-deb --build legacy legacy.deb
apt-get purge -y "${packages[@]}"
apt-get install -y ./legacy.deb
apt-get install -y --no-install-recommends "${files[@]}"
check_installation
