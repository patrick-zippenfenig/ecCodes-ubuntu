#!/usr/bin/env bash
set -euo pipefail

main() {
    if [[ $EUID -ne 0 ]]; then
        echo "Run this script as root (using sudo)." >&2
        exit 1
    fi

    # shellcheck source=/dev/null
    . /etc/os-release
    if [[ ${ID:-} != ubuntu ]]; then
        echo "This installer supports Ubuntu only." >&2
        exit 1
    fi
    case "${VERSION_CODENAME:-}" in
        jammy|noble|resolute) ;;
        *) echo "Unsupported Ubuntu release: ${VERSION_CODENAME:-unknown}" >&2; exit 1 ;;
    esac
    case "$(dpkg --print-architecture)" in
        amd64|arm64) ;;
        *) echo "This installer supports amd64 and arm64 only." >&2; exit 1 ;;
    esac

    for command in curl gpg; do
        if ! command -v "$command" > /dev/null; then
            echo "Required command not found: $command. Install curl and gnupg before running this script." >&2
            exit 1
        fi
    done

    work_dir=$(mktemp -d)
    trap 'rm -rf -- "$work_dir"' EXIT
    curl -fsSL https://patrick-zippenfenig.github.io/ecCodes-ubuntu/public.key \
        -o "$work_dir/public.key"
    gpg --batch --dearmor -o "$work_dir/ecCodes-ubuntu.gpg" "$work_dir/public.key"
    install -d -m 0755 /etc/apt/keyrings
    install -m 0644 "$work_dir/ecCodes-ubuntu.gpg" /etc/apt/keyrings/ecCodes-ubuntu.gpg

    cat > "$work_dir/ecCodes-ubuntu.sources" <<EOF
Types: deb
URIs: https://patrick-zippenfenig.github.io/ecCodes-ubuntu/
Suites: $VERSION_CODENAME
Components: main
Signed-By: /etc/apt/keyrings/ecCodes-ubuntu.gpg
EOF
    install -m 0644 "$work_dir/ecCodes-ubuntu.sources" /etc/apt/sources.list.d/ecCodes-ubuntu.sources

    # Replace files created by the previous README instructions.
    rm -f /etc/apt/sources.list.d/ecCodes-ubuntu.list /etc/apt/trusted.gpg.d/ecCodes-ubuntu.gpg
    echo "Repository configured. Run sudo apt update, then install the ecCodes packages you need."
}

main "$@"
