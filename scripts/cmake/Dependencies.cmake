# =========================================================
# Generic Dependency Manager
# Reads and executes dependency declarations from dependencies.json
# =========================================================
set(DEPS_JSON_FILE "${CMAKE_SOURCE_DIR}/dependencies.json")
set(DEPS_GENERATED_CMAKE "${CMAKE_CURRENT_BINARY_DIR}/dependencies.generated.cmake")

if(NOT EXISTS "${DEPS_JSON_FILE}")
    message(FATAL_ERROR "dependencies.json not found at ${DEPS_JSON_FILE}")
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
