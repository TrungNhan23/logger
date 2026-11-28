#!/usr/bin/env bash

set -euo pipefail

BUILD_DIR="build"
THREADS=2

echo_red ()
{
    echo -e "\033[31m$1\033[0m"
}

echo_green ()
{
    echo -e "\033[38;2;0;255;0m$1\033[0m"
}

echo_yellow ()
{
    echo -e "\033[33m$1\033[0m"
}

ensure_in_docker()
{
    if [ -f /.dockerenv ] || grep -qE '(docker|containerd|kubepods)' /proc/1/cgroup 2>/dev/null; then
        echo_green "Running inside a Docker container."
    else
        echo_red "Not running inside a Docker container."
        return 127
    fi
}

configure() {
    CMAKE_TOOLCHAIN_ARG=""
    if command -v conan &> /dev/null; then
        echo_green "== Fetching dependencies via Conan =="
        SYS_GCC_VER=$(gcc -dumpversion 2>/dev/null | cut -d. -f1 || echo "")
        if ! conan profile show &> /dev/null || { [ -n "${SYS_GCC_VER}" ] && ! conan profile show 2>/dev/null | grep -q "compiler.version=${SYS_GCC_VER}"; }; then
            echo_yellow "Conan profile missing or compiler mismatch. Detecting profile..."
            conan profile detect --force
            sed -i 's/compiler.cppstd=gnu14/compiler.cppstd=gnu17/' ~/.conan2/profiles/default 2>/dev/null || true
        fi
        conan install . --build=missing -s build_type=Debug -of "${BUILD_DIR}"
        if [ -f "${BUILD_DIR}/generators/conan_toolchain.cmake" ]; then
            CMAKE_TOOLCHAIN_ARG="-DCMAKE_TOOLCHAIN_FILE=${BUILD_DIR}/generators/conan_toolchain.cmake"
        fi
    else
        echo_red "Conan is not installed. Please install Conan to fetch dependencies."
    fi

    echo_green "== Configure CMake =="
    cmake -S . -B "${BUILD_DIR}" \
          ${CMAKE_TOOLCHAIN_ARG} \
          -DENABLE_LINT=ON \
          -DENABLE_COVERAGE=ON \
          -DCMAKE_BUILD_TYPE=Debug \
          -DCMAKE_EXPORT_COMPILE_COMMANDS=ON
}

lint() {
    echo_green "== Run Linter =="
    cmake --build ${BUILD_DIR} --target lint
}

build() {
    echo_green "== Build Project =="
    cmake --build "${BUILD_DIR}" -- -j"${THREADS}" 2>&1
}

run_examples()
{
    if [ -x "build/example/main_logger" ]; then
        echo_green "Running build/example/main_logger"
        ./build/example/main_logger
    fi
}

run_tests()
{
    echo_green "== Run Unit Tests with CTest =="
    if ctest --help | grep -q -- '--test-dir'; then
        ctest --test-dir "${BUILD_DIR}" --output-on-failure
    else
        (cd "${BUILD_DIR}" && ctest --output-on-failure)
    fi
}

stress()
{
    echo_green "== Run Performance & Stress Tests =="
    if [ ! -x "build/bench/benchmark_logger" ]; then
        cmake --build "${BUILD_DIR}" --target benchmark_logger -- -j"${THREADS}" 2>&1
    fi
    ./build/bench/benchmark_logger
}

parse_options()
{
    case "${1:-build_and_run}" in
        configure)
            configure
            ;;
        lint)
            lint
            ;;
        build)
            build
            ;;
        run)
            run_examples
            run_tests
            ;;
        test|tests|ut|unit_tests)
            run_tests
            ;;
        stress|bench|benchmark)
            configure
            build
            stress
            ;;
        build_and_run)
            configure
            build
            run_examples
            run_tests
            ;;    
        all)
            configure
            lint
            build
            run_examples
            run_tests
            stress
            ;;
        *)
            echo "Usage: $0 { configure | lint | build | run | test | ut | stress | build_and_run | all }"
            exit 1
            ;;
    esac
}

main()
{
    ensure_in_docker
    parse_options "$@"
}

###### Main execution starts here (do not change it) ######
main "$@"
