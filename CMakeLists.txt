cmake_minimum_required(VERSION 3.16)
project(LoggerProject C CXX)

include(GNUInstallDirs)

# Detect if logger is top-level project or included as a subproject
if(CMAKE_CURRENT_SOURCE_DIR STREQUAL CMAKE_SOURCE_DIR)
    set(LOGGER_IS_TOP_LEVEL ON)
else()
    set(LOGGER_IS_TOP_LEVEL OFF)
endif()

set(CMAKE_CXX_STANDARD 17)
set(CMAKE_CXX_STANDARD_REQUIRED ON)
set(CMAKE_EXPORT_COMPILE_COMMANDS ON) 

# =========================================================
# Options
# =========================================================
if(LOGGER_IS_TOP_LEVEL)
    option(ENABLE_COVERAGE "Enable coverage reporting" ON)
    option(ENABLE_LINT "Enable linting with clang-tidy" ON)
    option(BUILD_TESTING "Build unit tests" ON)
else()
    option(ENABLE_COVERAGE "Enable coverage reporting" OFF)
    option(ENABLE_LINT "Enable linting with clang-tidy" OFF)
    option(BUILD_TESTING "Build unit tests" OFF)
endif()

# =========================================================
# Handle Dependencies (delegated to dependencies.json)
# =========================================================
include(scripts/cmake/Dependencies.cmake)

# =========================================================
# Build logger library
# =========================================================
file(GLOB LOGGER_SOURCES CONFIGURE_DEPENDS
    ${CMAKE_CURRENT_SOURCE_DIR}/src/*.c
    ${CMAKE_CURRENT_SOURCE_DIR}/src/*.cpp
)

# =========================================================
# Logger library target
# =========================================================
add_library(logger_lib ${LOGGER_SOURCES})

target_link_libraries(
    logger_lib
    PUBLIC
    fmt::fmt
    better_enums
)

# Link platform-specific libraries
if(UNIX)
    target_link_libraries(logger_lib PUBLIC rt dl)
endif()

target_include_directories(logger_lib PUBLIC
    $<BUILD_INTERFACE:${CMAKE_CURRENT_SOURCE_DIR}/include>
    $<INSTALL_INTERFACE:${CMAKE_INSTALL_INCLUDEDIR}>
)

target_compile_definitions(logger_lib PUBLIC PLATFORM_LINUX)

if(LOGGER_IS_TOP_LEVEL)
    if(ENABLE_COVERAGE)
        message(STATUS "Building with coverage flags")
        target_compile_options(logger_lib PRIVATE -O0 -g --coverage)
        target_link_options(logger_lib PRIVATE --coverage)
    endif()

    # =========================================================
    # Unit Tests
    # =========================================================
    if(BUILD_TESTING)
        enable_testing()
        add_subdirectory(test)
    endif()

    # =========================================================
    # Example executable
    # =========================================================
    add_subdirectory(example)

    # =========================================================
    # Benchmark executable
    # =========================================================
    add_subdirectory(bench)
endif()

# =========================================================
# Installation rules
# =========================================================
include(GNUInstallDirs)

install(TARGETS logger_lib better_enums
    EXPORT loggerTargets
    ARCHIVE DESTINATION ${CMAKE_INSTALL_LIBDIR}
    LIBRARY DESTINATION ${CMAKE_INSTALL_LIBDIR}
    RUNTIME DESTINATION ${CMAKE_INSTALL_BINDIR}
    INCLUDES DESTINATION ${CMAKE_INSTALL_INCLUDEDIR}
)

install(DIRECTORY ${CMAKE_CURRENT_SOURCE_DIR}/include/
    DESTINATION ${CMAKE_INSTALL_INCLUDEDIR}
)

install(EXPORT loggerTargets
    FILE loggerTargets.cmake
    NAMESPACE logger::
    DESTINATION ${CMAKE_INSTALL_LIBDIR}/cmake/logger
)

# =========================================================
# Lint config
# =========================================================
if(LOGGER_IS_TOP_LEVEL AND ENABLE_LINT)
    find_program(CLANG_TIDY_EXE NAMES clang-tidy)   
    if(CLANG_TIDY_EXE)

        add_custom_target(lint
            COMMENT "Running clang-tidy"
        )

        file(GLOB_RECURSE ALL_SOURCE_FILES
            ${CMAKE_CURRENT_SOURCE_DIR}/src/*.cpp
            ${CMAKE_CURRENT_SOURCE_DIR}/include/*.hpp
        )

        list(FILTER ALL_SOURCE_FILES EXCLUDE REGEX ".*/third-party/.*")

        set(LINT_COMMANDS)

        foreach(FILE ${ALL_SOURCE_FILES})
            add_custom_command(
                TARGET lint
                POST_BUILD
                COMMAND ${CMAKE_COMMAND} -E echo "Checked ${FILE}"
                COMMAND ${CLANG_TIDY_EXE}
                    -p ${CMAKE_BINARY_DIR}
                    --quiet
                    "--header-filter=^${CMAKE_CURRENT_SOURCE_DIR}/(include|src)/"
                    ${FILE}
                VERBATIM
            )
        endforeach()
    else()
        message(WARNING "clang-tidy not found, 'make lint' will be unavailable")
    endif()
endif()
