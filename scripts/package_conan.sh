#!/usr/bin/env bash

set -euo pipefail

PACKAGE_NAME="logger"
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "${SCRIPT_DIR}/.." && pwd)"
VERSION="$(sed -n 's/^    version = "\([^"]*\)"/\1/p' "${REPO_ROOT}/conanfile.py" | head -n 1)"
DEFAULT_ARCHIVE="${PACKAGE_NAME}-${VERSION}-$(uname -s | tr '[:upper:]' '[:lower:]')-$(uname -m).tgz"

echo_green() {
    echo -e "\033[38;2;0;255;0m$1\033[0m"
}

echo_red() {
    echo -e "\033[31m$1\033[0m"
}

usage() {
    echo "Usage: $0 { create [args...] | upload <remote> [reference] | save [file.tgz] | restore <file.tgz> | install [build_type] }"
    echo ""
    echo "Commands:"
    echo "  create [args...]            Build and test Conan package locally (extra args forwarded to 'conan create')"
    echo "  upload <remote> [reference] Upload recipe and packages to a Conan remote (default: ${PACKAGE_NAME}/${VERSION})"
    echo "  save [file.tgz]             Export Conan cache into a compressed portable archive (default: ${DEFAULT_ARCHIVE})"
    echo "  restore <file.tgz>          Restore a package archive into the local Conan cache"
    echo "  install [type]              Install dependencies for local CMake development (default: Release)"
    exit 1
}

cmd="${1:-}"
shift || true

case "${cmd}" in
    create|build)
        echo_green "== Creating Conan package (${PACKAGE_NAME}/${VERSION}) =="
        conan create "${REPO_ROOT}" --build=missing -o "&:with_tests=True" "$@"
        ;;
    upload|push)
        REMOTE="${1:-}"
        if [ -z "${REMOTE}" ]; then
            echo_red "Error: Missing remote name."
            usage
        fi
        REF="${2:-${PACKAGE_NAME}/${VERSION}}"
        echo_green "== Uploading ${REF} to remote '${REMOTE}' =="
        conan upload "${REF}" -r "${REMOTE}" --confirm
        ;;
    save)
        OUT_FILE="${1:-${DEFAULT_ARCHIVE}}"
        echo_green "== Archiving Conan package into ${OUT_FILE} =="
        conan cache save "${PACKAGE_NAME}/*:*" --file "${OUT_FILE}"
        echo_green "Package saved successfully to ${OUT_FILE}"
        ;;
    restore)
        IN_FILE="${1:-}"
        if [ -z "${IN_FILE}" ] || [ ! -f "${IN_FILE}" ]; then
            echo_red "Error: Archive file '${IN_FILE}' not found."
            exit 1
        fi
        echo_green "== Restoring Conan package from ${IN_FILE} =="
        conan cache restore "${IN_FILE}"
        echo_green "Package restored successfully into local Conan cache."
        ;;
    install)
        BUILD_TYPE="${1:-Release}"
        echo_green "== Installing dependencies for ${BUILD_TYPE} build =="
        conan install "${REPO_ROOT}" --build=missing -s build_type="${BUILD_TYPE}" -of "${REPO_ROOT}/build"
        ;;
    *)
        usage
        ;;
esac
