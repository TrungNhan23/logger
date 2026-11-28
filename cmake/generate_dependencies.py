#!/usr/bin/env python3
import json
import sys
import os

def main():
    if len(sys.argv) < 3:
        print("Usage: generate_dependencies.py <dependencies.json> <output.cmake>")
        sys.exit(1)

    json_path = sys.argv[1]
    out_cmake_path = sys.argv[2]

    if not os.path.exists(json_path):
        print(f"Error: {json_path} does not exist")
        sys.exit(1)

    with open(json_path, "r", encoding="utf-8") as f:
        data = json.load(f)

    lines = [
        "# ==============================================================================",
        "# Auto-generated from dependencies.json -- DO NOT EDIT DIRECTLY",
        "# ==============================================================================",
        "include(FetchContent)",
        "include(GNUInstallDirs)",
        "if(NOT CMAKE_INSTALL_INCLUDEDIR)",
        "    set(CMAKE_INSTALL_INCLUDEDIR \"include\")",
        "endif()",
        ""
    ]

    for dep in data.get("dependencies", []):
        name = dep.get("name")
        method = dep.get("method", "find_package")
        condition = dep.get("condition")
        required = " REQUIRED" if dep.get("required", False) else ""
        url = dep.get("url")
        header_only = dep.get("header_only", False)
        install_header = dep.get("install_header")
        pkg_name = dep.get("package_name", name)
        target = dep.get("target", name)

        indent = ""
        if condition:
            lines.append(f"if({condition})")
            indent = "    "

        if method == "find_package":
            lines.append(f"{indent}find_package({pkg_name}{required})")

        elif method == "fetch_content":
            lines.append(f"{indent}if(NOT TARGET {target} AND NOT TARGET {name})")
            lines.append(f"{indent}    FetchContent_Declare(")
            lines.append(f"{indent}        {name}")
            lines.append(f"{indent}        URL \"{url}\"")
            lines.append(f"{indent}    )")
            lines.append(f"{indent}    FetchContent_GetProperties({name})")
            lines.append(f"{indent}    if(NOT {name}_POPULATED)")
            lines.append(f"{indent}        FetchContent_Populate({name})")
            if header_only:
                lines.append(f"{indent}        if(NOT TARGET {name})")
                lines.append(f"{indent}            add_library({name} INTERFACE)")
                lines.append(f"{indent}            target_include_directories({name} SYSTEM INTERFACE")
                lines.append(f"{indent}                $<BUILD_INTERFACE:${{{name}_SOURCE_DIR}}>")
                lines.append(f"{indent}                $<INSTALL_INTERFACE:${{CMAKE_INSTALL_INCLUDEDIR}}>")
                lines.append(f"{indent}            )")
                lines.append(f"{indent}        endif()")
            else:
                lines.append(f"{indent}        add_subdirectory(${{{name}_SOURCE_DIR}} ${{{name}_BINARY_DIR}} EXCLUDE_FROM_ALL)")
            lines.append(f"{indent}    endif()")
            lines.append(f"{indent}endif()")
            if install_header:
                lines.append(f"{indent}if(EXISTS \"${{{name}_SOURCE_DIR}}/{install_header}\")")
                lines.append(f"{indent}    install(FILES \"${{{name}_SOURCE_DIR}}/{install_header}\" DESTINATION ${{CMAKE_INSTALL_INCLUDEDIR}})")
                lines.append(f"{indent}endif()")

        elif method == "find_package_or_fetch":
            lines.append(f"{indent}# Try Config mode first (e.g. from Conan or installed CMake config)")
            lines.append(f"{indent}find_package({pkg_name} CONFIG QUIET)")
            lines.append(f"{indent}if(NOT TARGET {target})")
            lines.append(f"{indent}    FetchContent_Declare(")
            lines.append(f"{indent}        {name}")
            lines.append(f"{indent}        URL \"{url}\"")
            lines.append(f"{indent}    )")
            lines.append(f"{indent}    FetchContent_GetProperties({name})")
            lines.append(f"{indent}    if(NOT {name}_POPULATED)")
            lines.append(f"{indent}        FetchContent_Populate({name})")
            if header_only:
                lines.append(f"{indent}        if(NOT TARGET {name})")
                lines.append(f"{indent}            add_library({name} INTERFACE)")
                lines.append(f"{indent}            target_include_directories({name} SYSTEM INTERFACE")
                lines.append(f"{indent}                $<BUILD_INTERFACE:${{{name}_SOURCE_DIR}}>")
                lines.append(f"{indent}                $<INSTALL_INTERFACE:${{CMAKE_INSTALL_INCLUDEDIR}}>")
                lines.append(f"{indent}            )")
                lines.append(f"{indent}        endif()")
            else:
                lines.append(f"{indent}        add_subdirectory(${{{name}_SOURCE_DIR}} ${{{name}_BINARY_DIR}} EXCLUDE_FROM_ALL)")
            lines.append(f"{indent}    endif()")
            lines.append(f"{indent}endif()")

        # Provide aliases if defined
        aliases = dep.get("aliases", {})
        for alias_name, real_target in aliases.items():
            lines.append(f"{indent}if(TARGET {real_target} AND NOT TARGET {alias_name})")
            lines.append(f"{indent}    add_library({alias_name} ALIAS {real_target})")
            lines.append(f"{indent}endif()")

        if condition:
            lines.append(f"endif()")
        lines.append("")

    os.makedirs(os.path.dirname(os.path.abspath(out_cmake_path)), exist_ok=True)
    with open(out_cmake_path, "w", encoding="utf-8") as f:
        f.write("\n".join(lines))

if __name__ == "__main__":
    main()
