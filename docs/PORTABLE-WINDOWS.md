# Portable Windows distribution

MY2S is a native Windows x86-64 development environment with its own terminal
window. It bundles mintty and the MSYS2 runtime/userland components needed by
Bash, so end users do not need to install MSYS2 separately. The compiler
toolchain is a separate standalone LLVM-MinGW distribution.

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

## Stage a portable package

Obtain standalone LLVM-MinGW x86-64 and an MSYS2 root with the `bash`,
`mintty`, and `coreutils` packages installed. The toolchain root must contain
`bin\\clang.exe`, `bin\\clang++.exe`, `bin\\ld.lld.exe`, and
`bin\\llvm-ar.exe`. The MSYS2 root is copied into MY2S under
`runtime\\msys2`; it is not an external installation requirement.

Run from PowerShell:

```powershell
.\\packaging\\build-portable.ps1 `
  -ToolchainRoot "C:\\Tools\\llvm-mingw" `
  -Msys2Root "C:\\msys64"
```

The resulting `dist\\MY2S` contains the MY2S tools, the standalone LLVM-MinGW
toolchain, and the self-contained terminal/Bash runtime.

## Terminal and shell switching

Run `bin\\my2s.exe` to open the MY2S mintty terminal. MYSH is the default
shell. At the MYSH prompt, run:

```text
bashsw
```

This starts the bundled Bash interactively in the same terminal. Type `exit`
to return to the waiting MYSH session.

## Release validation

Before making `MY2S-Setup.exe` in CreateInstall:

1. Copy `dist\\MY2S` to a clean Windows x64 machine or Windows Sandbox.
2. Ensure no separately installed MSYS2, GCC, Clang, or developer PATH is present.
3. Run `bin\\my2s.exe` and confirm the mintty terminal opens.
4. Run `bashsw`, then `exit`, and confirm both shells work.
5. Verify YSEdit, YComp, Y++, Y_, and Shay commands.
6. Compile sample programs and verify generated programs run.

A successful build on the developer machine is not by itself proof of a
standalone release. The clean-machine checks above are required before release.
