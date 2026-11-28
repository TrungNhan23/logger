# =========================================================
# Dependency Manager: Loads dependencies defined in dependencies.json
# =========================================================
include(FetchContent)

# Read dependencies.json
set(DEPS_FILE "${CMAKE_SOURCE_DIR}/dependencies.json")
if(EXISTS "${DEPS_FILE}")
    file(READ "${DEPS_FILE}" DEPS_JSON)
else()
    message(FATAL_ERROR "dependencies.json not found at ${DEPS_FILE}")
endif()

# Helper function to extract field from dependencies.json
function(get_dep_field DEP_NAME FIELD_NAME OUT_VAR)
    if(CMAKE_VERSION VERSION_GREATER_EQUAL "3.19")
        string(JSON _val ERROR_VARIABLE _err GET "${DEPS_JSON}" "dependencies" "${DEP_NAME}" "${FIELD_NAME}")
        if(NOT _err)
            set(${OUT_VAR} "${_val}" PARENT_SCOPE)
            return()
        endif()
    else()
        string(REGEX MATCH "\"${DEP_NAME}\"[ \t\r\n]*:[ \t\r\n]*{[^}]*\"${FIELD_NAME}\"[ \t\r\n]*:[ \t\r\n]*\"([^\"]+)\"" _match "${DEPS_JSON}")
        if(_match)
            set(${OUT_VAR} "${CMAKE_MATCH_1}" PARENT_SCOPE)
            return()
        endif()
    endif()
    set(${OUT_VAR} "" PARENT_SCOPE)
endfunction()

# ---------------------------------------------------------
# fmt (Package Dependency)
# ---------------------------------------------------------
find_package(fmt REQUIRED)

# ---------------------------------------------------------
# better-enums (Header-only dependency from GitHub)
# ---------------------------------------------------------
get_dep_field("better_enums" "url" BETTER_ENUMS_URL)
if(NOT TARGET better_enums AND BETTER_ENUMS_URL)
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
endif()

# ---------------------------------------------------------
# GoogleTest (Test Dependency)
# ---------------------------------------------------------
if(BUILD_TESTING)
    find_package(GTest REQUIRED)
endif()
