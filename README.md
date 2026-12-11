# MY2S

MY2S is a native Windows x86_64 development environment built with Clang/LLVM, C++20, CMake, and native Windows APIs. It brings a native shell and your first-party language toolchain into one install.

## Included tools

| Command | Integrated project | Role |
|---|---|---|
| `my2s` / `my2s shell mysh` | MYSH | Native Windows shell |
| `my2s shell bash` | External Bash | Optional Bash login shell |
| `my2s edit [files...]` | YSEdit | Default terminal editor |
| `my2s build [target]` | YComp | Make-like project build driver |
| `my2s ypp [args...]` | Y++ / `gy++` | Native Y++ compiler |
| `my2s y [args...]` | Y_ / `gyy` | Native Y_ compiler |
| `my2s shay [args...]` | Shay / `shlang` | Native Shay compiler |
| `my2s ishai [args...]` | Shay / `ishai` | Shay interpreter |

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
powershell -ExecutionPolicy Bypass -File .\install.ps1
```

The installer copies MY2S to `%LOCALAPPDATA%\Programs\MY2S` and adds its `bin` directory to the current user's PATH. Open a new terminal and run `my2s`. To remove it, run the installed `uninstall.ps1`.

## MYSH

Built-ins: `cd`, `pwd`, `echo`, `set`, `unset`, `clear`, `which`, `help`, and `exit`. It supports quoted arguments, Windows path separators, and `%NAME%` variable expansion. Native executables are resolved through PATH. The integrated commands `edit`, `build`, `ypp`, `y`, `shay`, and `ishai` are available directly inside MYSH.

Bash is not bundled; `my2s shell bash` locates an existing `bash.exe` on PATH.

## YSEdit integration

MY2S installs the upstream YSEdit syntax definitions and its own Y_ syntax definition. On first editor launch it creates `%USERPROFILE%\.yseditrc` with MY2S's default colors and copies the bundled syntax files into `%USERPROFILE%\.ysedit\syntax`. Existing user configuration is preserved.

## YComp project templates

Ready-to-copy `CompilFileY.compy` templates are provided under `share/my2s/templates` for Y++, Y_, Shay, and native C++. Each template invokes the real compiler through YComp.

## Current boundaries

MYSH v0.1 is a small native command shell, not a POSIX shell: pipelines, redirection, command substitution, scripting, and job control are not implemented. Bash remains optional and external. Shay's two upstream test scripts require POSIX `sh` and are disabled on Windows; the separate Shay native compiler smoke test remains enabled. Windows CI results, not configuration success alone, determine supported status.
