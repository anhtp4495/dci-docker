@echo off
rem ---------------------------------------------------------------------------
rem XQilla for Windows - shared (DLL), Release, 32-bit and 64-bit, linked
rem against the Xerces-C that build-xerces.cmd installed.
rem
rem   build-xqilla.cmd          both architectures
rem   build-xqilla.cmd Win32    32-bit only
rem   build-xqilla.cmd x64      64-bit only
rem
rem XQilla ships no CMake build - it ships Visual Studio solutions, the newest
rem being VC14 (VS 2015 / v140). That project is left untouched: the toolset is
rem retargeted on the msbuild command line, and the Xerces include/lib paths
rem come from xqilla-xerces.props via ForceImportBeforeCppTargets.
rem
rem Xerces and XQilla must be built with the SAME Xerces version: Xerces puts
rem its version in the C++ namespace (xercesc_3_3), so XQilla linked against
rem 3.2 gives unresolved externals against 3.3 headers.
rem
rem Needs curl and tar (both ship with Windows 10+) and Visual Studio with the
rem C++ workload. INSTALL is under C:\, so run this from an elevated prompt.
rem ---------------------------------------------------------------------------
setlocal

set VERSION=2.3.4
set MSBUILD=C:\Program Files (x86)\Microsoft Visual Studio\2019\Community\MSBuild\Current\Bin\MSBuild.exe
set TOOLSET=v142
set STANDARD=stdcpp20
set XERCES=C:\XercesC-3.3.0
set INSTALL=C:\XQilla-2.3.4-xerces-3.3.0
set WORK=%~dp0..\.build\windows
set SRC=%WORK%\XQilla-%VERSION%

set TARGET=%~1
if "%TARGET%"=="" set TARGET=both

if not exist "%MSBUILD%" (
    echo MSBuild not found at "%MSBUILD%"
    goto :fail
)

if not exist "%WORK%" mkdir "%WORK%"

rem Check for a file inside the checkout, not just the folder: a half-deleted
rem or interrupted download would otherwise be mistaken for a usable source tree.
if not exist "%SRC%\Win32Projects\VC14\xqilla.vcxproj" (
    echo Downloading XQilla %VERSION% ...
    curl -L -o "%WORK%\XQilla-%VERSION%.tar.gz" "https://sourceforge.net/projects/xqilla/files/XQilla-%VERSION%.tar.gz/download" || goto :fail
    tar -xzf "%WORK%\XQilla-%VERSION%.tar.gz" -C "%WORK%" || goto :fail
)

powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0patch-xqilla.ps1" -SourceDir "%SRC%" || goto :fail

if /i not "%TARGET%"=="x64"   call :build Win32 Win32 || goto :fail
if /i not "%TARGET%"=="Win32" call :build x64   Win64 || goto :fail

echo.
echo Done. Installed under %INSTALL%
exit /b 0

rem %1 = msbuild platform (Win32 / x64), %2 = install folder name
:build
echo.
echo ========== %2 ==========
if not exist "%XERCES%\%2\lib\xerces-c_3.lib" (
    echo Xerces not found at "%XERCES%\%2" - run build-xerces.cmd first
    exit /b 1
)
"%MSBUILD%" "%SRC%\Win32Projects\VC14\xqilla.vcxproj" ^
    /p:Configuration=Release ^
    /p:Platform=%1 ^
    /p:PlatformToolset=%TOOLSET% ^
    /p:TargetName=xqilla23 ^
    /p:XQillaOutDir="%WORK%\build-xqilla-%2" ^
    /p:XercesRoot="%XERCES%\%2" ^
    /p:XQillaLanguageStandard=%STANDARD% ^
    /p:ForceImportBeforeCppTargets="%~dp0xqilla-xerces.props" ^
    /nologo /v:minimal /m || exit /b 1

if not exist "%INSTALL%\%2\lib" mkdir "%INSTALL%\%2\lib"
if not exist "%INSTALL%\%2\include" mkdir "%INSTALL%\%2\include"
copy /y "%WORK%\build-xqilla-%2\xqilla23.dll" "%INSTALL%\%2\lib\" >nul || exit /b 1
copy /y "%WORK%\build-xqilla-%2\xqilla23.lib" "%INSTALL%\%2\lib\" >nul || exit /b 1
copy /y "%SRC%\include\xqc.h" "%INSTALL%\%2\include\" >nul || exit /b 1
xcopy /e /i /y /q "%SRC%\include\xqilla" "%INSTALL%\%2\include\xqilla" >nul || exit /b 1
goto :eof

:fail
echo.
echo BUILD FAILED
exit /b 1
