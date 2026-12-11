# MY2S v0.1 development guide

## Architecture

- `my2s.exe`: Unicode-aware Windows launcher and command dispatcher.
- `mysh.exe`: MY2S-owned interactive command shell.
- `my2s_runtime`: shared Unicode environment, filesystem path, process, and editor-bootstrap services.
- YSEdit, YComp, Y++, Y_, and Shay: actual upstream source projects built as CMake subprojects at immutable commit pins.
- Bash: optional external executable discovered on PATH; it is not bundled.

## MYSH

Built-ins: `cd`, `pwd`, `echo`, `set`, `unset`, `clear`, `which`, `help`, and `exit`. The tokenizer supports single/double quotes and preserves Windows path backslashes. `%NAME%` expands environment variables. Environment updates are reflected in the process environment so child tools inherit them. Current directory changes persist for the shell session.

Integrated command aliases: `edit`, `build`, `ypp`, `y`, `shay`, and `ishai`. MYSH prepends its sibling tool directory to PATH at startup, so YComp recipes and compiler subprocesses can locate the integrated tools.

Pipelines, redirection, command substitution, scripting, job control, and POSIX shell semantics are outside the current v0.1 parser.

## Integrated tools

| Command | Upstream target | Purpose |
|---|---|---|
| `my2s edit` / `edit` | `ysedit` | YSEdit editor |
| `my2s build` / `build` | `ycomp` | YComp build driver |
| `my2s ypp` / `ypp` | `gypp` | Y++ compiler |
| `my2s y` / `y` | `gyy` | Y_ compiler |
| `my2s shay` / `shay` | `shlang` | Shay compiler |
| `my2s ishai` / `ishai` | `ishai` | Shay interpreter |

The Y_ upstream CMake project builds `gyy` but does not create the runtime archive required by its native compilation path. MY2S builds that archive from Y_'s runtime sources and generated embedded libraries, then supplies its exact path to `gyy` at compile time.

## YSEdit

The build packages upstream YSEdit syntax definitions plus `syntax/y_.txt`. On first launch, MY2S creates a per-user syntax directory and a default `.yseditrc` if one does not already exist. Existing user settings are not overwritten. The default editor colors match the MY2S terminal palette.

## YComp templates

Templates under `templates/` cover Y++, Y_, Shay, and C++ projects. Copy the relevant `CompilFileY.compy` into a project root and adjust its source/output variables. The recipe commands invoke the actual compiler targets through PATH.

## Build and test

```powershell
cmake -S . -B build -G Ninja -DCMAKE_C_COMPILER=clang -DCMAKE_CXX_COMPILER=clang++ -DCMAKE_C_COMPILER_TARGET=x86_64-w64-windows-gnu -DCMAKE_CXX_COMPILER_TARGET=x86_64-w64-windows-gnu
cmake --build build --parallel
ctest --test-dir build --output-on-failure
cpack --config build/CPackConfig.cmake -G ZIP
```

CTest includes MY2S parser and environment unit tests, Y++, Y_, and Shay native compiler/run smoke tests, and YComp's upstream integration test. Shay's two shell-script test suites invoke POSIX `sh`, so they are disabled on Windows pending a native test harness.

## Distribution

CPack generates a ZIP package containing the binaries, upstream licenses, YSEdit syntax files, YComp templates, documentation, and configuration. `install.ps1` performs a per-user installation to `%LOCALAPPDATA%\Programs\MY2S` and adds `bin` to the user's PATH. `uninstall.ps1` removes that installation and PATH entry.
