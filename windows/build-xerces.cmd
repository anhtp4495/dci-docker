@echo off
rem ---------------------------------------------------------------------------
rem Xerces-C++ for Windows - shared (DLL), Release, 32-bit and 64-bit.
rem
rem   build-xerces.cmd          both architectures
rem   build-xerces.cmd Win32    32-bit only
rem   build-xerces.cmd x64      64-bit only
rem
rem Needs git, cmake and Visual Studio with the C++ workload (x86 + x64 tools).
rem INSTALL is under C:\, so run this from an elevated prompt.
rem ---------------------------------------------------------------------------
setlocal

set VERSION=3.3.0
set GENERATOR=Visual Studio 16 2019
set INSTALL=C:\XercesC-3.3.0
set WORK=%~dp0..\.build\windows

set TARGET=%~1
if "%TARGET%"=="" set TARGET=both

if not exist "%WORK%" mkdir "%WORK%"
rem Check for a file inside the checkout, not just the folder: a half-deleted
rem or interrupted clone would otherwise be mistaken for a usable source tree.
if not exist "%WORK%\xerces-c\CMakeLists.txt" (
    git clone --depth 1 -b v%VERSION% https://github.com/apache/xerces-c.git "%WORK%\xerces-c" || goto :fail
)

if /i not "%TARGET%"=="x64"   call :build Win32 Win32 || goto :fail
if /i not "%TARGET%"=="Win32" call :build x64   Win64 || goto :fail

echo.
echo Done. Installed under %INSTALL%
exit /b 0

rem %1 = cmake platform (Win32 / x64), %2 = install folder name
:build
echo.
echo ========== %2 ==========
cmake -S "%WORK%\xerces-c" -B "%WORK%\build-xerces-%2" -G "%GENERATOR%" -A %1 -DBUILD_SHARED_LIBS=ON -DCMAKE_INSTALL_PREFIX="%INSTALL%\%2" || exit /b 1
cmake --build   "%WORK%\build-xerces-%2" --config Release || exit /b 1
cmake --install "%WORK%\build-xerces-%2" --config Release || exit /b 1
goto :eof

:fail
echo.
echo BUILD FAILED
exit /b 1
