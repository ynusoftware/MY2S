# MY2S build helper for MSYS2 CLANG64.
# Usage: make [target]
#
# Ninja is used as the backend by default. GNU Make is the front-end, so the
# familiar "make" commands work while CMake/Ninja handle the native build.

.DEFAULT_GOAL := all

CMAKE ?= cmake
CTEST ?= ctest
BUILD_DIR ?= build
CMAKE_GENERATOR ?= Ninja
PREFIX ?= $(CURDIR)/install

# GNU Make supplies CC=cc and CXX=g++ as built-in defaults. Prefer the
# MSYS2 CLANG64 compilers unless the caller explicitly overrides them.
ifeq ($(origin CC),default)
CC := clang
endif
ifeq ($(origin CXX),default)
CXX := clang++
endif

CMAKE_ARGS ?=
BUILD_CONFIG ?= Release
PARALLEL ?=

.PHONY: all help check-tools configure build test package install clean distclean reconfigure

all: build

help:
	@echo "MY2S build targets:"
	@echo "  make                 Configure and build MY2S (default)"
	@echo "  make configure       Configure CMake"
	@echo "  make build           Build all enabled MY2S components"
	@echo "  make test            Build and run CTest"
	@echo "  make package         Build the distributable ZIP"
	@echo "  make install         Install into PREFIX (default: ./install)"
	@echo "  make clean           Remove compiled build outputs"
	@echo "  make distclean       Remove the complete build directory"
	@echo "  make reconfigure     Remove CMake cache and configure again"
	@echo ""
	@echo "Overrides:"
	@echo "  BUILD_DIR=build      Build directory"
	@echo "  CMAKE_GENERATOR=Ninja"
	@echo "  CC=clang CXX=clang++"
	@echo "  BUILD_CONFIG=Release"
	@echo "  PREFIX=./install"
	@echo "  CMAKE_ARGS='-DMY2S_BUILD_SHAY=OFF'"

check-tools:
	@command -v "$(CMAKE)" >/dev/null 2>&1 || { echo "ERROR: CMake not found. Install mingw-w64-clang-x86_64-cmake."; exit 1; }
	@command -v "$(CC)" >/dev/null 2>&1 || { echo "ERROR: C compiler '$(CC)' not found. Open the MSYS2 CLANG64 terminal and install Clang."; exit 1; }
	@command -v "$(CXX)" >/dev/null 2>&1 || { echo "ERROR: C++ compiler '$(CXX)' not found. Open the MSYS2 CLANG64 terminal and install Clang."; exit 1; }
	@if [ "$(CMAKE_GENERATOR)" = "Ninja" ]; then command -v ninja >/dev/null 2>&1 || { echo "ERROR: Ninja not found. Install mingw-w64-clang-x86_64-ninja."; exit 1; }; fi

configure: check-tools
	$(CMAKE) -S . -B "$(BUILD_DIR)" -G "$(CMAKE_GENERATOR)" \
		-DCMAKE_BUILD_TYPE="$(BUILD_CONFIG)" \
		-DCMAKE_C_COMPILER="$(CC)" \
		-DCMAKE_CXX_COMPILER="$(CXX)" \
		$(CMAKE_ARGS)

build: configure
	$(CMAKE) --build "$(BUILD_DIR)" --config "$(BUILD_CONFIG)" $(if $(PARALLEL),--parallel $(PARALLEL),--parallel)

test: build
	$(CTEST) --test-dir "$(BUILD_DIR)" -C "$(BUILD_CONFIG)" --output-on-failure

package: build
	$(CMAKE) --build "$(BUILD_DIR)" --config "$(BUILD_CONFIG)" --target package

install: build
	$(CMAKE) --install "$(BUILD_DIR)" --config "$(BUILD_CONFIG)" --prefix "$(PREFIX)"

clean:
	@if [ -d "$(BUILD_DIR)" ]; then $(CMAKE) --build "$(BUILD_DIR)" --target clean; else echo "Nothing to clean."; fi

distclean:
	$(CMAKE) -E rm -rf "$(BUILD_DIR)"

reconfigure:
	$(CMAKE) -E rm -rf "$(BUILD_DIR)/CMakeCache.txt" "$(BUILD_DIR)/CMakeFiles"
	$(MAKE) configure
