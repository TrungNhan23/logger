import json
import os
from conan import ConanFile
from conan.tools.cmake import CMake, CMakeToolchain, CMakeDeps, cmake_layout


def _load_dependencies():
    deps_path = os.path.join(os.path.dirname(__file__), "dependencies.json")
    if os.path.exists(deps_path):
        with open(deps_path, "r", encoding="utf-8") as f:
            return json.load(f).get("dependencies", {})
    return {}


_DEPS = _load_dependencies()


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

    exports_sources = (
        "CMakeLists.txt",
        "dependencies.json",
        "cmake/*",
        "include/*",
        "src/*",
        "example/*",
        "test/*",
        "bench/*",
    )

    def config_options(self):
        if self.settings.os == "Windows":
            del self.options.fPIC

    def requirements(self):
        fmt_ver = _DEPS.get("fmt", {}).get("version", "10.2.1")
        self.requires(f"fmt/{fmt_ver}")

    def build_requirements(self):
        if self.options.with_tests:
            gtest_ver = _DEPS.get("googletest", {}).get("version", "1.14.0")
            self.test_requires(f"gtest/{gtest_ver}")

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
