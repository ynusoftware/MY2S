# MY2S v0.1 development guide

## Runtime and shell

MY2S owns a native Windows runtime. `my2s_runtime` provides:
- Unicode Windows environment import and case-insensitive variable access.
- Windows path and current-directory handling.
- Process creation through `CreateProcessW`, Windows argument quoting, and exit-code collection.

`mysh.exe` is the first MY2S shell. It currently supports `cd`, `pwd`, `echo`, `set`, `unset`, `clear`, `which`, `help`, and `exit`. It supports single- and double-quoted arguments, `%NAME%` expansion, and launches native Windows executables found through PATH. MYSH's `edit`, `build`, `ypp`, `y`, `shay`, and `ishai` commands dispatch to the integrated toolchain.

Bash remains an external shell. `my2s shell bash` locates `bash.exe` on PATH and starts it as a login shell. MY2S does not download or bundle Bash.

## Integrated development tools

| MY2S command | Upstream target | Purpose |
|---|---|---|
| `my2s edit` / `edit` in MYSH | `ysedit` | YSEdit editor |
| `my2s build` / `build` in MYSH | `ycomp` | YComp build driver |
| `my2s ypp` / `ypp` in MYSH | `gypp` | Y++ compiler |
| `my2s y` / `y` in MYSH | `gyy` | Y_ compiler |
| `my2s shay` / `shay` in MYSH | `shlang` | Shay compiler |
| `my2s ishai` / `ishai` in MYSH | `ishai` | Shay interpreter |

The upstream projects are fetched at immutable commits and compiled in the same CMake build. Their own compiler frontends, runtimes, and standard-library assets remain authoritative.

## Build

Requirements: Windows x86_64, Visual Studio 2022 C++ build tools and Windows SDK, ClangCL, CMake 3.24+, Git, and Ninja (optional when using the Visual Studio generator).

```powershell
cmake -S . -B build -G "Visual Studio 17 2022" -A x64 -T ClangCL
cmake --build build --config Release --parallel
ctest --test-dir build -C Release --output-on-failure
```

All runtime executables are collected under the shared build `bin` directory (with a configuration subdirectory for multi-config generators). The install step collects them under the selected install prefix's `bin` directory.

## Known v0.1 limitations

- MYSH is a deliberately small command shell; pipes, redirection, scripting, command substitution, job control, and POSIX semantics are not implemented yet.
- Bash is discovered from PATH and is not included in the distribution.
- The upstream Shay CTest scripts invoke POSIX `sh`; those two tests are disabled on Windows until a native test harness is added. Shay itself is still built as native targets.
- Windows CI is the validation gate. Do not infer platform support solely from a successful configure.
