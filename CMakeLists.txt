cmake_minimum_required(VERSION 3.16)
project(LoggerProject C CXX)

set(CMAKE_CXX_STANDARD 17)
set(CMAKE_CXX_STANDARD_REQUIRED ON)
set(CMAKE_EXPORT_COMPILE_COMMANDS ON) 
find_package(fmt REQUIRED)

# =========================================================
# Enable coverage BEFORE creating targets
# =========================================================
option(ENABLE_COVERAGE "Enable coverage reporting" ON)
option(ENABLE_LINT "Enable linting with clang-tidy" ON)

# =========================================================
# Build logger library
# =========================================================
file(GLOB LOGGER_SOURCES CONFIGURE_DEPENDS
    ${CMAKE_SOURCE_DIR}/src/*.c
    ${CMAKE_SOURCE_DIR}/src/*.cpp
)

# =========================================================
# Load external dependencies from dependencies.json
# =========================================================
file(READ "${CMAKE_SOURCE_DIR}/dependencies.json" DEPS_JSON_CONTENT)

if(CMAKE_VERSION VERSION_GREATER_EQUAL "3.19")
    string(JSON BETTER_ENUMS_URL GET "${DEPS_JSON_CONTENT}" "dependencies" "better_enums" "url")
else()
    string(REGEX MATCH "\"better_enums\"[ \t\r\n]*:[ \t\r\n]*{[^}]*\"url\"[ \t\r\n]*:[ \t\r\n]*\"([^\"]+)\"" _match "${DEPS_JSON_CONTENT}")
    set(BETTER_ENUMS_URL "${CMAKE_MATCH_1}")
endif()

# =========================================================
# Header-only dependency: better-enums (fetched from GitHub)
# =========================================================
include(FetchContent)
FetchContent_Declare(
    better_enums
    URL "${BETTER_ENUMS_URL}"
)
FetchContent_GetProperties(better_enums)
if(NOT better_enums_POPULATED)
    FetchContent_Populate(better_enums)
    add_library(better_enums INTERFACE)
    target_include_directories(better_enums SYSTEM INTERFACE
        $<BUILD_INTERFACE:${better_enums_SOURCE_DIR}>
        $<INSTALL_INTERFACE:${CMAKE_INSTALL_INCLUDEDIR}>
    )
endif()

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
    $<BUILD_INTERFACE:${CMAKE_SOURCE_DIR}/include>
    $<INSTALL_INTERFACE:${CMAKE_INSTALL_INCLUDEDIR}>
)

target_compile_definitions(logger_lib PUBLIC PLATFORM_LINUX)

if(ENABLE_COVERAGE)
    message(STATUS "Building with coverage flags")
    target_compile_options(logger_lib PRIVATE -O0 -g --coverage)
    target_link_options(logger_lib PRIVATE --coverage)
endif()

# =========================================================
# GoogleTest dependency
# =========================================================
option(BUILD_TESTING "Build unit tests" ON)
if(BUILD_TESTING)
    find_package(GTest REQUIRED)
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

install(DIRECTORY ${CMAKE_SOURCE_DIR}/include/
    DESTINATION ${CMAKE_INSTALL_INCLUDEDIR}
)

if(TARGET better_enums AND EXISTS "${better_enums_SOURCE_DIR}/enum.h")
    install(FILES ${better_enums_SOURCE_DIR}/enum.h
        DESTINATION ${CMAKE_INSTALL_INCLUDEDIR}
    )
endif()

install(EXPORT loggerTargets
    FILE loggerTargets.cmake
    NAMESPACE logger::
    DESTINATION ${CMAKE_INSTALL_LIBDIR}/cmake/logger
)

# =========================================================
# Lint config
# =========================================================
if(ENABLE_LINT)
    find_program(CLANG_TIDY_EXE NAMES clang-tidy)   
    if(CLANG_TIDY_EXE)

        add_custom_target(lint
            COMMENT "Running clang-tidy"
        )

        file(GLOB_RECURSE ALL_SOURCE_FILES
            ${CMAKE_SOURCE_DIR}/src/*.cpp
            ${CMAKE_SOURCE_DIR}/include/*.hpp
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
                    "--header-filter=^${CMAKE_SOURCE_DIR}/(include|src)/"
                    ${FILE}
                VERBATIM
            )
        endforeach()
    else()
        message(WARNING "clang-tidy not found, 'make lint' will be unavailable")
    endif()
endif()
