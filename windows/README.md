# Windows builds

Native MSVC builds of the third-party libraries that the Docker images build
with GCC. Same sources, same versions — only the toolchain differs.

The same instructions in Redmine markup, ready to paste into a ticket or wiki
page: [`xerces-c.redmine.textile`](xerces-c.redmine.textile) and
[`openssl.redmine.textile`](openssl.redmine.textile).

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

* Visual Studio 2019, "Desktop development with C++" workload. Both the **x64**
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
| `GENERATOR` / `$generator` | `Visual Studio 16 2019` |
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
| Visual Studio 2022 | `-G "Visual Studio 17 2022"` |
| ICU transcoder | `-Dtranscoder=icu` (needs ICU on `CMAKE_PREFIX_PATH`) |
| `wchar_t` as `XMLCh` | `-Dxmlch-type=wchar_t` |

Debug output gets a `D` suffix (`xerces-c_3D.lib`, `xerces-c_3_3D.dll`), so it
can share an install directory with the Release build.

## OpenSSL 4.0.3

Windows counterpart of the `openssl` step in the same Dockerfile. Clones the
`openssl-4.0.3` tag and builds it **shared**, for **32-bit and 64-bit**.

| Script | Shell |
| --- | --- |
| [`build-openssl.cmd`](build-openssl.cmd) | cmd.exe |
| [`build-openssl.ps1`](build-openssl.ps1) | PowerShell |

### Requirements

* Visual Studio 2019, "Desktop development with C++" workload (x64 **and** x86
  build tools).
* **Perl** — [Strawberry Perl](https://strawberryperl.com/), on `PATH`.
* **NASM** — the only assembler OpenSSL supports. Strawberry Perl ships one at
  `C:\Strawberry\c\bin\nasm.exe`.
* Git, on `PATH`.

OpenSSL uses `nmake`, not CMake, so it needs the MSVC environment. The scripts
`call vcvarsall.bat` themselves — you do **not** have to open the
*x64 Native Tools Command Prompt for VS 2019*; a plain elevated cmd or
PowerShell works. Each architecture runs with its own `vcvarsall` environment,
so the 32-bit and 64-bit builds can't contaminate each other.

### Usage

Same argument convention as the Xerces scripts:

```bat
.\windows\build-openssl.cmd
```

```bat
.\windows\build-openssl.cmd Win32
```

```bat
.\windows\build-openssl.cmd x64
```

```bat
powershell -ExecutionPolicy Bypass -File .\windows\build-openssl.ps1 x64
```

`nmake` is single-threaded, so expect roughly 15–30 minutes per architecture.

### Settings

| Variable | Value |
| --- | --- |
| `VERSION` / `$version` | `4.0.3` — the git tag is `openssl-4.0.3` |
| `VCVARS` / `$vcvars` | `C:\Program Files (x86)\Microsoft Visual Studio\2019\Community\VC\Auxiliary\Build\vcvarsall.bat` |
| `INSTALL` / `$install` | `C:\OpenSSL-4.0.3` |
| `WORK` / `$work` | `..\.build\windows` |

### Output

```
C:\OpenSSL-4.0.3\
├── Win32\
│   ├── bin\      libcrypto-4.dll, libssl-4.dll, openssl.exe
│   ├── lib\      libcrypto.lib, libssl.lib (import libraries)
│   ├── include\  openssl\...
│   └── openssl.cnf, certs\, private\
└── Win64\
    ├── bin\      libcrypto-4-x64.dll, libssl-4-x64.dll, openssl.exe
    └── ... same layout
```

The `-x64` in the 64-bit DLL name is OpenSSL's own `multilib` suffix, not
something the script adds.

`--openssldir` is set to the same directory as `--prefix`, matching the Docker
build, which is why `openssl.cnf` and `certs\` sit next to `bin\`.

`--libdir=lib` is passed explicitly: the default for `VC-WIN64A` would be
`lib-x64`, and pinning it keeps both architectures on the same relative paths.

`no-docs` is passed because the HTML documentation is slow to generate on
Windows and nothing here needs it.

### Consuming the build

Visual Studio project (64-bit configuration):

* Additional include directories: `C:\OpenSSL-4.0.3\Win64\include`
* Additional library directories: `C:\OpenSSL-4.0.3\Win64\lib`
* Additional dependencies: `libssl.lib;libcrypto.lib`
* Copy `libcrypto-4-x64.dll` and `libssl-4-x64.dll` from `Win64\bin` next to the
  executable.

CMake:

```bat
cmake -S . -B build -A x64 -DOPENSSL_ROOT_DIR=C:\OpenSSL-4.0.3\Win64
```

### The previous recipe

```bat
git clone https://github.com/openssl/openssl.git
cd openssl
git checkout openssl-3.4.1
git clean -xfd
perl Configure VC-WIN32 --prefix=C:\OpenSSL\Win32 --openssldir=D:\OpenSSL\Win32
nmake
nmake install
```

That one had to be run from the *x64 Native Tools Command Prompt*, built one
architecture per checkout (hence the `git clean -xfd` between runs), and had
`--prefix` and `--openssldir` on different drives. The scripts build each
architecture in its own directory out of one shared checkout, so no cleaning
step is needed.

## XQilla 2.3.4

| Script | Shell |
| --- | --- |
| [`build-xqilla.cmd`](build-xqilla.cmd) | cmd.exe |
| [`build-xqilla.ps1`](build-xqilla.ps1) | PowerShell |

**Build Xerces first.** XQilla links against it, and Xerces puts its version in
the C++ namespace — `xercesc_3_2` versus `xercesc_3_3`. An XQilla built against
Xerces 3.2 therefore gives unresolved externals when the consuming code is
compiled with 3.3 headers:

> unresolved external symbol `XQillaPlatformUtils::initialize(class xercesc_3_3::MemoryManager *)`

Every Xerces minor version bump means rebuilding XQilla.

### Usage

```bat
.\windows\build-xqilla.cmd
```

```bat
.\windows\build-xqilla.cmd Win32
```

```bat
.\windows\build-xqilla.cmd x64
```

The script downloads the release tarball itself (`curl` and `tar` ship with
Windows 10+); there is no git repository to clone.

### How it builds

XQilla has no CMake and no autotools build on Windows — it ships Visual Studio
solutions under `Win32Projects\`, the newest being **VC14** (VS 2015, toolset
v140), with `Release|Win32` and `Release|x64` configurations that already link
`xerces-c_3.lib`, the exact name `build-xerces.cmd` installs.

That project is **never modified**. Two things are steered from outside:

* `/p:PlatformToolset=v142` retargets VS 2015 → VS 2019 without a
  `devenv /upgrade` pass.
* The project's **PreBuildEvent** is cleared. By default it `cd`s into a
  sibling `xerces-c-src` tree and builds Xerces there itself, with
  `-G "Visual Studio 14 2015 "` — note the trailing space, which CMake rejects,
  and which the old hand-written procedure told you to edit out by hand.
  Xerces is already built and installed, so the whole step is dropped.
* [`xqilla-xerces.props`](xqilla-xerces.props), injected with
  `/p:ForceImportBeforeCppTargets`, prepends the real Xerces `include` and
  `lib` directories and sets the language standard. XQilla's own project
  hardcodes a sibling `../../../xerces-c-src` tree that does not exist here;
  those dead paths stay in the list and are ignored.

[`patch-xqilla.ps1`](patch-xqilla.ps1) runs first — the Windows counterpart of
[`scripts/patch-xqilla.sh`](../scripts/patch-xqilla.sh). C++20 requires the
document-order comparator to be `const`, and the 2018 source predates that.

### Settings

| Variable | Value |
| --- | --- |
| `VERSION` / `$version` | `2.3.4` |
| `MSBUILD` / `$msbuild` | MSBuild of VS 2019 Community |
| `TOOLSET` / `$toolset` | `v142` |
| `STANDARD` / `$standard` | `stdcpp20` |
| `XERCES` / `$xerces` | `C:\XercesC-3.3.0` — must match what `build-xerces.cmd` installed |
| `INSTALL` / `$install` | `C:\XQilla-2.3.4-xerces-3.3.0` |
| `WORK` / `$work` | `..\.build\windows` |

The install path names the Xerces it is bound to, so a 3.2-linked and a
3.3-linked XQilla can sit side by side without being confused for each other.

### Output

```
C:\XQilla-2.3.4-xerces-3.3.0\
├── Win32\
│   ├── lib\xqilla23.dll, xqilla23.lib
│   └── include\xqilla\..., xqc.h
└── Win64\
    └── ... same layout
```

`lib\` holds both the DLL and the import library, which is the layout
`FindXQilla.cmake` expects (it globs `${XQilla_ROOT}/lib/xqilla*.dll`).

### Consuming the build

Point the runtime's CMake configure at both roots, and delete the existing
`CMakeCache.txt` first — the cached `XQilla_LIBRARY` path is sticky:

```bat
cmake -S . -B build -A Win32 -DXercesC_ROOT=C:\XercesC-3.3.0\Win32 -DXQilla_ROOT=C:\XQilla-2.3.4-xerces-3.3.0\Win32
```

### The manual Windows procedure this replaces

The hand-written steps were: download the XQilla zip, clone `xerces-c` next to
it so the pre-build event can build it, open `XQilla.sln` in Visual Studio 2015,
pick a configuration, compile, then copy `xqilla23.dll` and `xqilla23.lib` into
a `lib` folder, add the `include` folder beside it, and repeat per platform —
plus editing the pre-build event by hand to remove the trailing space in
`"Visual Studio 14 2015 "` whenever a 32-bit build failed.

The script does the same thing with the Xerces build taken out of the loop: one
Xerces install serves both architectures, nothing in the project is edited, and
no VS 2015 install is needed.

### The Linux recipe this mirrors

```bash
../configure --with-xerces=/opt/xerces/x86_32 --prefix=/opt/xqilla/x86_32 \
             "CXXFLAGS=-m32" "LDFLAGS=-m32" --build=i686-pc-linux-gnu
```

| Linux | Windows |
| --- | --- |
| `--with-xerces=<dir>` | `XercesRoot` property, via `xqilla-xerces.props` |
| `--prefix=<dir>` | `INSTALL` |
| `-m32` / `--build=i686-...` | `/p:Platform=Win32` |
| `LIBS="-lcurl -lssl ... -licuuc"` | not needed — the Windows Xerces uses winsock and the native transcoder, so it pulls in no curl, OpenSSL or ICU |
