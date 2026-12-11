# MY2S native toolchain

## Source pins
| Component | Repository | Pinned revision | Binary |
|---|---|---|---|
| YSEdit | theprojectcreatorof2amthoughts/YSEdit | a5c1a86811c3687f6b25cf4d793bbc5d1dc2f0f9 | ysedit.exe |
| YComp | theprojectcreatorof2amthoughts/YComp | 58d36caa292d315d0cd76f8a436e623b372d9aea | ycomp.exe |
| Y++ | theprojectcreatorof2amthoughts/YPP | dc9867b9a0ff1a006affd2956bcc0dc3b8969adf | gy++.exe |
| Y_ | theprojectcreatorof2amthoughts/Y_ | 16766e8c131e22c698d12d51b50a5f3ac0c51192 | gyy.exe |
| Shay | theprojectcreatorof2amthoughts/Shay | af1a1b0999149d44cebd9fd15cea10840e915ade | shlang.exe, ishai.exe, shentrypak.exe |

CMake fetches exact Git commits and adds each upstream CMake project. Each project retains its own language standard; MY2S-owned C++ uses C++20.

## Command dispatch
- my2s edit -> ysedit.exe
- my2s build -> ycomp.exe
- my2s ypp -> gy++.exe
- my2s y -> gyy.exe
- my2s shay -> shlang.exe
- my2s ishai -> ishai.exe

The launcher resolves tools beside my2s.exe, never silently selecting unrelated PATH binaries, and propagates the child exit status.

## Compatibility gates
The upstream projects have independent build systems and test histories. Windows x86_64 Clang builds and representative compile/run tests must pass before MY2S advertises a toolchain as fully supported. Shay's current CTest scripts invoke POSIX sh, so that test harness needs a Windows-compatible strategy. The first integration commit deliberately records this limitation instead of claiming unverified compatibility.
