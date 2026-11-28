import json
import os
from conan import ConanFile
from conan.tools.cmake import CMake, CMakeToolchain, CMakeDeps, cmake_layout


class LoggerConan(ConanFile):
    name = "logger"
    version = "1.0.0"
    license = "MIT"
    author = "Nhen"
    url = "https://github.com/TrungNhan23/logger"
    description = "Modular & Configurable C++ Logging Library"
    topics = ("logging", "logger", "cpp17")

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
                self.requires(conan_pkg)

    def build_requirements(self):
        if self.options.with_tests:
            for dep in self._get_deps():
                conan_pkg = dep.get("conan_package")
                if conan_pkg and dep.get("test_only"):
                    self.test_requires(conan_pkg)

    def layout(self):
        cmake_layout(self)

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
        self.cpp_info.libs = ["logger_lib"]
        self.cpp_info.requires = ["fmt::fmt"]
        if self.settings.os in ["Linux", "FreeBSD"]:
            self.cpp_info.system_libs = ["pthread", "rt", "dl"]
