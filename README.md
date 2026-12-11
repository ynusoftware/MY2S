# MY2S

MY2S is a native Windows x86_64 development environment built with Clang/LLVM, C++20, CMake, and native Windows APIs. It brings a native shell and your first-party language toolchain into one install.

## Included tools

After installation, MY2S adds its `bin` directory to your Windows user PATH. Open a new terminal and run the tools directly—**you do not need to type `my2s` before each command**.

| Direct command | Integrated project | Role |
|---|---|---|
| `mysh` | MYSH | Native Windows shell |
| `ysedit [files...]` | YSEdit | Terminal editor |
| `ycomp [args...]` | YComp | Make-like project build driver |
| `gy++ [args...]` | Y++ | Native Y++ compiler |
| `gyy [args...]` | Y_ | Native Y_ compiler |
| `shlang [args...]` | Shay | Native Shay compiler |
| `ishai [args...]` | Shay | Shay interpreter |

The `my2s` command remains available as the environment launcher: run `my2s` to open MYSH, or `my2s help` for its launcher help. Inside MYSH, convenient aliases are also available: `edit`, `build`, `ypp`, `y`, `shay`, and `ishai`.

The five integrated tools are fetched from their real upstream repositories at verified, immutable commits and built in the MY2S CMake graph. MY2S does not replace their compilers, runtimes, or language semantics with wrappers. Y_ receives a MY2S-built native runtime archive because its upstream CMake project does not currently build the archive required by its native compiler.

## Build from source

Requirements: Windows x86_64, Ninja, CMake 3.24+, and Git. The pinned standalone LLVM-MinGW UCRT package supplies Clang/LLD and the Windows target runtime. No Visual Studio IDE, Visual Studio generator, MSVC compiler, or MSVC build tools are required. Run `powershell -ExecutionPolicy Bypass -File .\\scripts\\setup-toolchain.ps1` once to download and verify the toolchain.

```powershell
cmake -S . -B build -G Ninja -DCMAKE_C_COMPILER=clang -DCMAKE_CXX_COMPILER=clang++ -DCMAKE_C_COMPILER_TARGET=x86_64-w64-windows-gnu -DCMAKE_CXX_COMPILER_TARGET=x86_64-w64-windows-gnu
cmake --build build --parallel
ctest --test-dir build --output-on-failure
cpack --config build/CPackConfig.cmake -G ZIP
```

The build fetches pinned upstream source repositories on first configure. The Windows CI workflow builds the integrated targets and runs MY2S unit tests plus native Y++, Y_, and Shay compile/run smoke tests.

## Install

Download the `MY2S-0.1.0-win64.zip` package from the Actions artifact or a release, extract it, and run:

```powershell
powershell -ExecutionPolicy Bypass -File .\\install.ps1
```

The installer copies MY2S to `%LOCALAPPDATA%\\Programs\\MY2S` and adds its `bin` directory to the current user's PATH. **Close and reopen your terminal** so it picks up the updated PATH. Then use the tools directly:

```powershell
ysedit main.cpp
ycomp
gy++ main.ysrpp
gyy main.ysrc
shlang main.shay
ishai main.shaii
```

To open the integrated shell in the bundled portable Tabby terminal, run `my2s`. Tabby opens the MYSH profile by default. To remove MY2S, run the installed `uninstall.ps1`.

## MYSH

Built-ins: `cd`, `pwd`, `echo`, `set`, `unset`, `clear`, `which`, `help`, and `exit`. It supports quoted arguments, Windows path separators, and `%NAME%` variable expansion. Native executables are resolved through PATH. The integrated aliases `edit`, `build`, `ypp`, `y`, `shay`, and `ishai` are available directly inside MYSH.

MY2S bundles portable Tabby and launches the native MYSH executable as its default local profile. MYSH is a native Windows process; Bash, Mintty, MSYS2, and Cygwin are not part of the MY2S runtime.

## YSEdit integration

MY2S installs the upstream YSEdit syntax definitions and its own Y_ syntax definition. On first editor launch it creates `%USERPROFILE%\\.yseditrc` with MY2S's default colors and copies the bundled syntax files into `%USERPROFILE%\\.ysedit\\syntax`. Existing user configuration is preserved.

## YComp project templates

Ready-to-copy `CompilFileY.compy` templates are provided under `share/my2s/templates` for Y++, Y_, Shay, and native C++. Each template invokes the real compiler through YComp.

## Current boundaries

MYSH v0.1 is a small native command shell, not a POSIX shell: pipelines, redirection, command substitution, scripting, and job control are not implemented. Shay's two upstream test scripts require POSIX `sh` and are disabled on Windows; the separate Shay native compiler smoke test remains enabled. Windows CI results, not configuration success alone, determine supported status.


## Portable packaging

The portable packager accepts a standalone LLVM-MinGW toolchain and a native Windows tools bundle with git, cmake, make, and gcc subfolders. It downloads and verifies the official Tabby portable-x64 release automatically. It prompts for a custom .ico file and applies it to the generated MY2S Terminal.lnk shortcut (the shortcut's icon; Tabby's signed application binary is left untouched).

```powershell
.\packaging\build-portable.ps1 -ToolchainRoot "C:\tools\llvm-mingw" -NativeToolsRoot "C:\tools\my2s-native" -TabbyRoot "C:\tools\tabby-portable" -IconPath "C:\branding\my2s.ico"
```

The packager rejects msys-2.0.dll, cygwin1.dll, bash.exe, and mintty.exe anywhere in the staged package. The Git bundle must therefore be a native Windows Git build without an MSYS runtime.
