#!/usr/bin/env bash

set -euo pipefail

PACKAGE_NAME="logger"
VERSION="1.0.0"
DEFAULT_ARCHIVE="${PACKAGE_NAME}-${VERSION}-$(uname -s | tr '[:upper:]' '[:lower:]')-$(uname -m).tgz"

echo_green() {
    echo -e "\033[38;2;0;255;0m$1\033[0m"
}

echo_red() {
    echo -e "\033[31m$1\033[0m"
}

usage() {
    echo "Usage: $0 { create | save [file.tgz] | restore <file.tgz> | install [build_type] }"
    echo ""
    echo "Commands:"
    echo "  create              Build and test Conan package locally"
    echo "  save [file.tgz]     Export Conan cache into a compressed portable archive (default: ${DEFAULT_ARCHIVE})"
    echo "  restore <file.tgz>  Restore a package archive into the local Conan cache"
    echo "  install [type]      Install dependencies for local CMake development (default: Release)"
    exit 1
}

cmd="${1:-}"

case "${cmd}" in
    create|build)
        echo_green "== Creating Conan package =="
        conan create . --build=missing -o "&:with_tests=True"
        ;;
    save)
        OUT_FILE="${2:-${DEFAULT_ARCHIVE}}"
        echo_green "== Archiving Conan package into ${OUT_FILE} =="
        conan cache save "${PACKAGE_NAME}/*:*" --file "${OUT_FILE}"
        echo_green "Package saved successfully to ${OUT_FILE}"
        ;;
    restore)
        IN_FILE="${2:-}"
        if [ -z "${IN_FILE}" ] || [ ! -f "${IN_FILE}" ]; then
            echo_red "Error: Archive file '${IN_FILE}' not found."
            exit 1
        fi
        echo_green "== Restoring Conan package from ${IN_FILE} =="
        conan cache restore "${IN_FILE}"
        echo_green "Package restored successfully into local Conan cache."
        ;;
    install)
        BUILD_TYPE="${2:-Release}"
        echo_green "== Installing dependencies for ${BUILD_TYPE} build =="
        conan install . --build=missing -s build_type="${BUILD_TYPE}" -of build
        ;;
    *)
        usage
        ;;
esac
