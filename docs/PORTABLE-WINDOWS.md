# Portable Windows distribution

MY2S is a native Windows x86-64 development environment with its own
Alacritty terminal window. It bundles the portable Alacritty executable and
the MSYS2 runtime/userland components needed by Bash, so end users do not need
to install Alacritty or MSYS2 separately. The compiler toolchain is a separate
standalone LLVM-MinGW distribution.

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

Obtain standalone LLVM-MinGW x86-64, an MSYS2 root with the `bash` and
`coreutils` packages installed, and the official portable Alacritty 0.17.0
Windows executable. The toolchain root must contain
`bin\\clang.exe`, `bin\\clang++.exe`, `bin\\ld.lld.exe`, and
`bin\\llvm-ar.exe`.

Run from PowerShell:

```powershell
.\\packaging\\build-portable.ps1 `
  -ToolchainRoot "C:\\Tools\\llvm-mingw" `
  -Msys2Root "C:\\msys64" `
  -AlacrittyExe "C:\\Downloads\\Alacritty-v0.17.0-portable.exe"
```

The resulting `dist\\MY2S` contains the MY2S tools, standalone LLVM-MinGW
(Clang), bundled MSYS2 userland (Git, GNU Make, and CMake), MinGW-w64 GCC/G++,
portable Alacritty, its MY2S TOML configuration, and the self-contained Bash
runtime. It also creates a writable `home\\<Windows-user>` directory on first
launch and sets `HOME`, `USERPROFILE`, and `MY2S_HOME` to it. The shell starts
there, displayed as `~` in the prompt.

## Terminal and shell switching

Run `bin\\my2s.exe` to open Alacritty with the MY2S configuration and MYSH
as the default shell. At the MYSH prompt, run:

```text
bashsw
```

This starts bundled interactive login Bash in the same Alacritty window.
Type `exit` to return to the waiting MYSH session.

## Release validation

Before making `MY2S-Setup.exe` in CreateInstall:

1. Copy `dist\\MY2S` to a clean Windows x64 machine or Windows Sandbox.
2. Ensure no separately installed MSYS2, Alacritty, GCC, Clang, or developer PATH is present.
3. Run `bin\\my2s.exe` and confirm the Alacritty window opens.
4. Run `bashsw`, then `exit`, and confirm both shells work in the same window.
5. Verify YSEdit, YComp, Y++, Y_, and Shay commands.
6. Run `git --version`, `make --version`, `cmake --version`, `gcc --version`, `g++ --version`, and `clang --version` from MYSH.\n7. Compile sample programs with both GCC and Clang and verify generated programs run.

A successful build on the developer machine is not by itself proof of a
standalone release. The clean-machine checks above are required before release.
