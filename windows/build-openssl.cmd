@echo off
rem ---------------------------------------------------------------------------
rem OpenSSL for Windows - shared (DLL), Release, 32-bit and 64-bit.
rem
rem   build-openssl.cmd          both architectures
rem   build-openssl.cmd Win32    32-bit only
rem   build-openssl.cmd x64      64-bit only
rem
rem Needs git, Perl (Strawberry) and NASM on PATH, plus Visual Studio with the
rem C++ workload. The script calls vcvarsall.bat itself, so a plain cmd prompt
rem is enough - no "x64 Native Tools Command Prompt" required.
rem INSTALL is under C:\, so run this from an elevated prompt.
rem ---------------------------------------------------------------------------
setlocal

set VERSION=4.0.3
set VCVARS=C:\Program Files (x86)\Microsoft Visual Studio\2019\Community\VC\Auxiliary\Build\vcvarsall.bat
set INSTALL=C:\OpenSSL-4.0.3
set WORK=%~dp0..\.build\windows

set TARGET=%~1
if "%TARGET%"=="" set TARGET=both

if not exist "%VCVARS%" (
    echo Visual Studio not found at "%VCVARS%"
    goto :fail
)

if not exist "%WORK%" mkdir "%WORK%"
rem Check for a file inside the checkout, not just the folder: a half-deleted
rem or interrupted clone would otherwise be mistaken for a usable source tree.
if not exist "%WORK%\openssl\Configure" (
    git clone --depth 1 -b openssl-%VERSION% https://github.com/openssl/openssl.git "%WORK%\openssl" || goto :fail
)

if /i not "%TARGET%"=="x64"   call :build VC-WIN32  Win32 x86 || goto :fail
if /i not "%TARGET%"=="Win32" call :build VC-WIN64A Win64 x64 || goto :fail

echo.
echo Done. Installed under %INSTALL%
exit /b 0

rem %1 = Configure target, %2 = install folder, %3 = vcvarsall architecture
rem setlocal/endlocal keeps each vcvarsall out of the other architecture's way
:build
setlocal
echo.
echo ========== %2 ==========
call "%VCVARS%" %3 || exit /b 1
if not exist "%WORK%\build-openssl-%2" mkdir "%WORK%\build-openssl-%2"
cd /d "%WORK%\build-openssl-%2" || exit /b 1
if not exist makefile (
    perl "%WORK%\openssl\Configure" %1 shared no-docs --prefix="%INSTALL%\%2" --openssldir="%INSTALL%\%2" --libdir=lib || exit /b 1
)
nmake || exit /b 1
nmake install || exit /b 1
endlocal
goto :eof

:fail
echo.
echo BUILD FAILED
exit /b 1
