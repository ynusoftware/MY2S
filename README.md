# MY2S

MY2S is a native Windows x86_64 development environment built with Clang/LLVM, C++20, CMake, and native Windows APIs.

## First-party integrated tools

- **YSEdit** is the platform editor: `my2s edit [files...]`.
- **YComp** is the native build driver: `my2s build [arguments...]`.
- **Y++** is built from the YPP source project: `my2s ypp [arguments...]`.
- **Y_** is built from its source project: `my2s y [arguments...]`.
- **Shay** is built from its source project: `my2s shay [arguments...]` and `my2s ishai [arguments...]`.

These are the actual upstream source projects built as part of the MY2S CMake build, pinned to immutable commits. MY2S does not replace their language semantics with wrappers or fake implementations.

## Build

Run from a Windows developer environment with the Windows SDK, CMake, Git, Ninja, and LLVM/Clang installed:

```powershell
cmake -S . -B build -G Ninja -DCMAKE_C_COMPILER=clang -DCMAKE_CXX_COMPILER=clang++
cmake --build build
ctest --test-dir build --output-on-failure
```

The first configure fetches the pinned source repositories and therefore requires network access.

## Scope and status

This branch adds native source integration and a Windows launcher that dispatches to the sibling tool binaries while preserving their exit codes. It does not yet claim that every upstream test suite passes on Windows. The MYSH shell, unified package/environment manager, editor configuration handoff, Windows compatibility fixes, language smoke tests, and installer remain planned implementation work.
