import json
import os
from conan import ConanFile
from conan.tools.cmake import CMake, CMakeToolchain, CMakeDeps, cmake_layout
from conan.tools.files import get


class LoggerConan(ConanFile):
    name = "logger"
    version = "1.0.4"
    license = "Apache-2.0"
    author = "Nhen"
    url = "https://github.com/TrungNhan23/logger"
    description = "Modular & Configurable C++ Logging Library"
    settings = "os", "compiler", "build_type", "arch"
    options = {
        "shared": [True, False],
        "fPIC": [True, False],
        "with_tests": [True, False],
    }
    default_options = {
        "shared": False,
        "fPIC": True,
        "with_tests": True,
    }

    exports = "dependencies.json"
    exports_sources = (
        "CMakeLists.txt",
        "dependencies.json",
        "scripts/cmake/*",
        "include/*",
        "src/*",
        "example/*",
        "test/*",
        "bench/*",
    )

    def _get_deps(self):
        deps_path = os.path.join(self.recipe_folder, "dependencies.json")
        if os.path.exists(deps_path):
            with open(deps_path, "r", encoding="utf-8") as f:
                return json.load(f).get("dependencies", [])
        return []

    def config_options(self):
        if self.settings.os == "Windows":
            del self.options.fPIC

    def requirements(self):
        for dep in self._get_deps():
            conan_pkg = dep.get("conan_package")
            if conan_pkg and not dep.get("test_only"):
                self.requires(conan_pkg, transitive_headers=True)

    def build_requirements(self):
        if self.options.with_tests:
            for dep in self._get_deps():
                conan_pkg = dep.get("conan_package")
                if conan_pkg and dep.get("test_only"):
                    self.test_requires(conan_pkg)

    def layout(self):
        cmake_layout(self)

    def source(self):
        # Auto-fetch source code archive from GitHub if not building from local exported sources
        if not os.path.exists(os.path.join(self.source_folder, "CMakeLists.txt")):
            url = f"https://github.com/TrungNhan23/logger/archive/refs/tags/v{self.version}.tar.gz"
            try:
                get(self, url, strip_root=True)
            except Exception:
                get(self, f"https://github.com/TrungNhan23/logger/archive/refs/tags/V{self.version}.tar.gz", strip_root=True)

    def generate(self):
        tc = CMakeToolchain(self)
        tc.variables["BUILD_TESTING"] = bool(self.options.with_tests)
        tc.variables["ENABLE_COVERAGE"] = False
        tc.variables["ENABLE_LINT"] = False
        tc.generate()

        deps = CMakeDeps(self)
        deps.generate()

    def build(self):
        cmake = CMake(self)
        cmake.configure()
        cmake.build()
        if self.options.with_tests:
            cmake.test()

    def package(self):
        cmake = CMake(self)
        cmake.install()

    def package_info(self):
        self.cpp_info.set_property("cmake_file_name", "logger")
        self.cpp_info.set_property("cmake_target_name", "logger_lib")
        self.cpp_info.libs = ["logger_lib"]
        self.cpp_info.requires = ["fmt::fmt"]
        if self.settings.os in ["Linux", "FreeBSD"]:
            self.cpp_info.system_libs = ["pthread", "rt", "dl"]
