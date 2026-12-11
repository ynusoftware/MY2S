# Portable Windows distribution

MY2S is built as native Windows x86-64 executables. A portable release must include
both the MY2S applications and a redistributable native compiler toolchain. The
build machine's MSYS2 installation is a development dependency only and must not
be copied into the release.

## Build the MY2S applications

Configure with Clang and enable static MinGW runtime linking:

```powershell
cmake -S . -B build -G Ninja `
  -DCMAKE_BUILD_TYPE=Release `
  -DCMAKE_C_COMPILER=clang `
  -DCMAKE_CXX_COMPILER=clang++ `
  -DMY2S_STATIC_WINDOWS_RUNTIME=ON

cmake --build build --config Release
```

The static option links the MinGW GCC/C++ runtime libraries into MY2S executables
where the toolchain provides static archives. Windows system DLLs remain normal
operating-system dependencies.

## Stage a portable package

Obtain a standalone LLVM-MinGW x86-64 distribution. Its root must contain
`bin\\clang.exe`, `bin\\clang++.exe`, `bin\\ld.lld.exe`, and
`bin\\llvm-ar.exe`. Do not point this at an MSYS2 installation: the staging
script explicitly rejects a tree containing `msys-2.0.dll`.

Run from PowerShell at the MY2S repository root:

```powershell
.\packaging\build-portable.ps1 -ToolchainRoot "C:\\Tools\\llvm-mingw"
```

The resulting directory is `dist\\MY2S`. It contains the CMake-installed MY2S
executables and resources plus the complete compiler distribution under
`toolchain\\`. The launcher and MYSH add `toolchain\\bin` to child-process
PATH automatically. The installer adds both MY2S `bin` and `toolchain\\bin`
to the user's PATH.

## Release validation

Before making `MY2S-Setup.exe` in CreateInstall:

1. Copy `dist\\MY2S` to a clean Windows x64 machine or Windows Sandbox.
2. Ensure MSYS2, GCC, Clang, Ninja, and developer PATH entries are absent.
3. Run `bin\\my2s.exe --help`, then `bin\\my2s.exe` to start MYSH.
4. Verify `ysedit`, `ycomp`, `gy++`, `gyy`, `shlang`, and `ishai`.
5. Compile a small sample in each language and verify generated programs run.

A successful build on the developer machine is not by itself proof of a
standalone release. The clean-machine checks above are required before release.
