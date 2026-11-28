# =========================================================
# Generic Dependency Manager
# Reads and executes dependency declarations from dependencies.json
# =========================================================
set(DEPS_JSON_FILE "${CMAKE_CURRENT_SOURCE_DIR}/dependencies.json")
set(DEPS_GENERATED_CMAKE "${CMAKE_CURRENT_BINARY_DIR}/dependencies.generated.cmake")

if(NOT EXISTS "${DEPS_JSON_FILE}")
    message(FATAL_ERROR "dependencies.json not found at ${DEPS_JSON_FILE}")
endif()

# Auto-fetch via Conan if available, top-level, and not already loaded via toolchain
if(CMAKE_CURRENT_SOURCE_DIR STREQUAL CMAKE_SOURCE_DIR)
    find_program(CONAN_CMD conan)
    if(CONAN_CMD AND NOT DEFINED CONAN_TOOLCHAIN_INCLUDED AND NOT EXISTS "${CMAKE_CURRENT_BINARY_DIR}/generators/conanbuild.sh")
        if(NOT CMAKE_BUILD_TYPE)
            set(CMAKE_BUILD_TYPE "Debug")
        endif()
        message(STATUS "Conan detected: Automatically running 'conan install' to fetch dependencies...")
        execute_process(
            COMMAND "${CONAN_CMD}" profile show
            RESULT_VARIABLE _PROFILE_RES
            OUTPUT_QUIET ERROR_QUIET
        )
        if(NOT _PROFILE_RES EQUAL 0)
            message(STATUS "Conan default profile not found. Running 'conan profile detect'...")
            execute_process(COMMAND "${CONAN_CMD}" profile detect --force)
        endif()
        execute_process(
            COMMAND "${CONAN_CMD}" install "${CMAKE_CURRENT_SOURCE_DIR}"
                    --build=missing
                    -s build_type=${CMAKE_BUILD_TYPE}
                    -of "${CMAKE_CURRENT_BINARY_DIR}"
            RESULT_VARIABLE _CONAN_RES
        )
        if(_CONAN_RES EQUAL 0)
            file(GLOB_RECURSE _CONAN_TCS "${CMAKE_CURRENT_BINARY_DIR}/*conan_toolchain.cmake")
            if(_CONAN_TCS)
                list(GET _CONAN_TCS 0 _FIRST_TC)
                get_filename_component(_GEN_DIR "${_FIRST_TC}" DIRECTORY)
                list(PREPEND CMAKE_PREFIX_PATH "${_GEN_DIR}")
                list(PREPEND CMAKE_MODULE_PATH "${_GEN_DIR}")
            endif()
            list(PREPEND CMAKE_PREFIX_PATH "${CMAKE_CURRENT_BINARY_DIR}/generators")
            list(PREPEND CMAKE_MODULE_PATH "${CMAKE_CURRENT_BINARY_DIR}/generators")
        endif()
    endif()
endif()

find_package(Python3 QUIET COMPONENTS Interpreter)
if(NOT Python3_EXECUTABLE)
    find_program(Python3_EXECUTABLE NAMES python3 python REQUIRED)
endif()

execute_process(
    COMMAND "${Python3_EXECUTABLE}" "${CMAKE_CURRENT_LIST_DIR}/generate_dependencies.py"
            "${DEPS_JSON_FILE}"
            "${DEPS_GENERATED_CMAKE}"
    RESULT_VARIABLE _GEN_DEPS_RESULT
)

if(NOT _GEN_DEPS_RESULT EQUAL 0)
    message(FATAL_ERROR "Failed to parse dependencies.json and generate CMake dependency rules.")
endif()

include("${DEPS_GENERATED_CMAKE}")
