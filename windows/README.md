# Windows builds

Native MSVC builds of the third-party libraries that the Docker images build
with GCC. Same sources, same versions — only the toolchain differs.

## Xerces-C++ 3.3.0

Windows counterpart of the `xerces-c` step in
[`Dockerfile.debian12.otx-3rd-libs.build`](../Dockerfile.debian12.otx-3rd-libs.build).
Clones `v3.3.0` from GitHub and produces **shared (DLL)**, **Release** builds
for **32-bit and 64-bit**.

Two equivalent scripts — pick whichever shell you're in:

| Script | Shell |
| --- | --- |
| [`build-xerces.cmd`](build-xerces.cmd) | cmd.exe |
| [`build-xerces.ps1`](build-xerces.ps1) | PowerShell |

### Requirements

* Visual Studio 2022, "Desktop development with C++" workload. Both the **x64**
  and the **x86** build tools — a 32-bit build fails without the x86 target.
* CMake >= 3.15 and Git, both on `PATH`.

No Developer Command Prompt needed; the Visual Studio CMake generator finds the
toolchain itself.

### Usage

Both architectures:

```bat
.\windows\build-xerces.cmd
```

One at a time:

```bat
.\windows\build-xerces.cmd Win32
```

```bat
.\windows\build-xerces.cmd x64
```

The PowerShell version takes the same argument. Call it through
`-ExecutionPolicy Bypass`, otherwise the default policy refuses to load it
(*"running scripts is disabled on this system"*):

```bat
powershell -ExecutionPolicy Bypass -File .\windows\build-xerces.ps1 x64
```

The install directory is under `C:\`, so run either script from an **elevated**
prompt.

### Settings

The four variables at the top of each script:

| Variable | Value |
| --- | --- |
| `VERSION` / `$version` | `3.3.0` — the git tag is `v3.3.0` |
| `GENERATOR` / `$generator` | `Visual Studio 17 2022` |
| `INSTALL` / `$install` | `C:\XercesC-3.3.0` |
| `WORK` / `$work` | `..\.build\windows` — source checkout and build trees, git-ignored |

Edit them in place; there is nothing else to configure.

### Output

```
C:\XercesC-3.3.0\
├── Win32\
│   ├── bin\xerces-c_3_3.dll      the shared library
│   ├── lib\xerces-c_3.lib        import library
│   ├── include\xercesc\...       headers
│   └── share\cmake\              XercesCConfig.cmake
└── Win64\
    └── ... same layout
```

Names come from Xerces' own MSVC naming rules: `xerces-c_<major>.lib` and
`xerces-c_<major>_<minor>.dll`.

The scripts build 32-bit into `Win32\` and 64-bit into `Win64\`. The Xerces
sample executables land in `bin\` alongside the DLL; they are harmless and can
be deleted.

### Consuming the build

CMake:

```bat
cmake -S . -B build -A x64 -DXercesC_DIR=C:\XercesC-3.3.0\Win64\share\cmake
```

```cmake
find_package(XercesC REQUIRED)
target_link_libraries(myapp PRIVATE XercesC::XercesC)
```

Visual Studio project (64-bit configuration — swap `Win64` for `Win32` on the
32-bit one):

* Additional include directories: `C:\XercesC-3.3.0\Win64\include`
* Additional library directories: `C:\XercesC-3.3.0\Win64\lib`
* Additional dependencies: `xerces-c_3.lib`
* Copy `C:\XercesC-3.3.0\Win64\bin\xerces-c_3_3.dll` next to the executable.

### Differences from the Docker build

| | Docker (Debian 12) | Windows |
| --- | --- | --- |
| Transcoder | `iconv` | `windows` (the native Win32 NLS transcoder, CMake's default here) |
| Network accessor | default (`socket`) | `winsock` (CMake's default here) |
| Install prefix | `/opt/xerces-c` | `C:\XercesC-3.3.0\Win32` and `...\Win64` |

`XMLCh` is `char16_t` in both, so grammars and serialized data stay compatible.

### The previous recipe

For reference, what these scripts replace:

```bat
git clone -b v3.2.2 https://github.com/apache/xerces-c.git
cd xerces-c && mkdir build && cd build
cmake -G "Visual Studio 14 2015" -DBUILD_SHARED_LIBS=OFF -DCMAKE_INSTALL_PREFIX=C:\XercesC\Win32 ../
cmake --build . --config Release
cmake --build . --target install --config Release
```

### Other configurations

Anything the scripts don't cover — a Debug build, a different Visual Studio, a
static library, ICU as the transcoder — is a CMake flag away. Copy the `cmake`
lines out of the script and add what you need:

| Want | Flag |
| --- | --- |
| Debug build | `--config Debug` on the build and install lines |
| Static `.lib` | `-DBUILD_SHARED_LIBS=OFF` |
| Visual Studio 2019 | `-G "Visual Studio 16 2019"` |
| ICU transcoder | `-Dtranscoder=icu` (needs ICU on `CMAKE_PREFIX_PATH`) |
| `wchar_t` as `XMLCh` | `-Dxmlch-type=wchar_t` |

Debug output gets a `D` suffix (`xerces-c_3D.lib`, `xerces-c_3_3D.dll`), so it
can share an install directory with the Release build.
