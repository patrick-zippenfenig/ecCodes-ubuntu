#!/usr/bin/env bash
set -euo pipefail

: "${GPG_PRIVATE:?}" "${ECCODES_VERSION:?}"
export GNUPGHOME
GNUPGHOME=$(mktemp -d)
trap 'rm -rf "$GNUPGHOME"' EXIT
printf '%s' "$GPG_PRIVATE" | gpg --batch --import
fingerprint=$(gpg --batch --with-colons --list-secret-keys | awk -F: '$1 == "fpr" {print $10; exit}')
test -n "$fingerprint"
mkdir -p repo/conf
: > repo/conf/distributions
gpg --batch --armor --export "$fingerprint" > repo/public.key
for distro in jammy noble resolute; do
    cat >> repo/conf/distributions <<EOF
Codename: $distro
Architectures: amd64 arm64
Components: main
SignWith: $fingerprint

EOF
done
for distro in jammy noble resolute; do
    # Explicit filenames ensure a missing package fails publication.
    for arch in amd64 arm64; do
        for package in libeccodes0 libeccodes-dev libeccodes-tools; do
            reprepro -b repo includedeb "$distro" "packages/${package}_${ECCODES_VERSION}-1~${distro}_${arch}.deb"
        done
    done
    for package in libeccodes-data libeccodes-doc; do
        reprepro -b repo includedeb "$distro" "packages/${package}_${ECCODES_VERSION}-1~${distro}_all.deb"
    done
done
while IFS= read -r -d '' directory; do
    (
        cd "$directory"
        tree -H ./ -L 1 -h --dirsfirst --noreport \
            -I 'index.html|conf|db' -T "Index of ${directory#repo}/" \
            -o index.html .
    )
done < <(find repo -type d \( -name conf -o -name db -o -name '.*' \) -prune -o -type d -print0)
