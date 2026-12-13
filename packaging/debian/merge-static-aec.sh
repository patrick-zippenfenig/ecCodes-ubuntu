#!/usr/bin/env bash
set -euo pipefail

# An archive does not absorb its static dependencies automatically. Merge AEC
# into the development archive so consumers need no separate libaec package.
archive=debian/build/lib/libeccodes_static.a
test -f "$archive"
# Remove a prior merge when rebuilding without cleaning the ecCodes objects.
mapfile -t aec_members < <(ar t debian/aec/lib/libaec.a)
ar d "$archive" "${aec_members[@]}"
ar -M <<EOF
CREATE $archive.merged
ADDLIB $archive
ADDLIB debian/aec/lib/libaec.a
SAVE
END
EOF
mv "$archive.merged" "$archive"
ranlib "$archive"
