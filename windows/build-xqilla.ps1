# ---------------------------------------------------------------------------
# XQilla for Windows - shared (DLL), Release, 32-bit and 64-bit, linked
# against the Xerces-C that build-xerces.ps1 installed.
#
#   powershell -ExecutionPolicy Bypass -File build-xqilla.ps1
#   powershell -ExecutionPolicy Bypass -File build-xqilla.ps1 Win32
#   powershell -ExecutionPolicy Bypass -File build-xqilla.ps1 x64
#
# XQilla ships no CMake build - it ships Visual Studio solutions, the newest
# being VC14 (VS 2015 / v140). That project is left untouched: the toolset is
# retargeted on the msbuild command line, and the Xerces include/lib paths come
# from xqilla-xerces.props via ForceImportBeforeCppTargets.
#
# Xerces and XQilla must be built with the SAME Xerces version: Xerces puts its
# version in the C++ namespace (xercesc_3_3), so XQilla linked against 3.2
# gives unresolved externals against 3.3 headers.
#
# $install is under C:\, so run this from an elevated PowerShell.
# ---------------------------------------------------------------------------
param([ValidateSet('both', 'Win32', 'x64')][string] $Target = 'both')

$ErrorActionPreference = 'Stop'

$version  = '2.3.4'
$msbuild  = 'C:\Program Files (x86)\Microsoft Visual Studio\2019\Community\MSBuild\Current\Bin\MSBuild.exe'
$toolset  = 'v142'
$standard = 'stdcpp20'
$xerces   = 'C:\XercesC-3.3.0'
$install  = 'C:\XQilla-2.3.4-xerces-3.3.0'
$work     = Join-Path $PSScriptRoot '..\.build\windows'
$src      = Join-Path $work "XQilla-$version"

if (-not (Test-Path $msbuild)) { throw "MSBuild not found at $msbuild" }

function Run($exe, $argList) {
    & $exe @argList
    if ($LASTEXITCODE -ne 0) { throw "$exe failed with exit code $LASTEXITCODE" }
}

New-Item -ItemType Directory -Force -Path $work | Out-Null

# Check for a file inside the checkout, not just the folder: a half-deleted or
# interrupted download would otherwise be mistaken for a usable source tree.
if (-not (Test-Path (Join-Path $src 'Win32Projects\VC14\xqilla.vcxproj'))) {
    $tgz = Join-Path $work "XQilla-$version.tar.gz"
    Write-Host "Downloading XQilla $version ..."
    Run curl @('-L', '-o', $tgz, "https://sourceforge.net/projects/xqilla/files/XQilla-$version.tar.gz/download")
    Run tar @('-xzf', $tgz, '-C', $work)
}

& (Join-Path $PSScriptRoot 'patch-xqilla.ps1') -SourceDir $src

# msbuild platform -> install folder name
$targets = [ordered]@{ 'Win32' = 'Win32'; 'x64' = 'Win64' }

foreach ($platform in $targets.Keys) {
    if ($Target -ne 'both' -and $Target -ne $platform) { continue }

    $folder = $targets[$platform]
    $out    = Join-Path $work "build-xqilla-$folder"
    $xroot  = Join-Path $xerces $folder
    $prefix = Join-Path $install $folder

    if (-not (Test-Path (Join-Path $xroot 'lib\xerces-c_3.lib'))) {
        throw "Xerces not found at $xroot - run build-xerces.ps1 first"
    }

    Write-Host "`n========== $folder ==========" -ForegroundColor Cyan
    Run $msbuild @(
        (Join-Path $src 'Win32Projects\VC14\xqilla.vcxproj'),
        '/p:Configuration=Release',
        "/p:Platform=$platform",
        "/p:PlatformToolset=$toolset",
        '/p:TargetName=xqilla23',
        "/p:XQillaOutDir=$out",
        "/p:XercesRoot=$xroot",
        "/p:XQillaLanguageStandard=$standard",
        "/p:ForceImportBeforeCppTargets=$(Join-Path $PSScriptRoot 'xqilla-xerces.props')",
        '/nologo', '/v:minimal', '/m'
    )

    New-Item -ItemType Directory -Force -Path (Join-Path $prefix 'lib') | Out-Null
    New-Item -ItemType Directory -Force -Path (Join-Path $prefix 'include') | Out-Null
    Copy-Item (Join-Path $out 'xqilla23.dll') (Join-Path $prefix 'lib') -Force
    Copy-Item (Join-Path $out 'xqilla23.lib') (Join-Path $prefix 'lib') -Force
    Copy-Item (Join-Path $src 'include\xqc.h') (Join-Path $prefix 'include') -Force
    Copy-Item (Join-Path $src 'include\xqilla') (Join-Path $prefix 'include') -Recurse -Force
}

Write-Host "`nDone. Installed under $install" -ForegroundColor Green
