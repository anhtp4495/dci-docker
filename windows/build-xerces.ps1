# ---------------------------------------------------------------------------
# Xerces-C++ for Windows - shared (DLL), Release, 32-bit and 64-bit.
#
#   powershell -ExecutionPolicy Bypass -File build-xerces.ps1
#   powershell -ExecutionPolicy Bypass -File build-xerces.ps1 Win32
#   powershell -ExecutionPolicy Bypass -File build-xerces.ps1 x64
#
# Needs git, cmake and Visual Studio with the C++ workload (x86 + x64 tools).
# $install is under C:\, so run this from an elevated PowerShell.
# ---------------------------------------------------------------------------
param([ValidateSet('both', 'Win32', 'x64')][string] $Target = 'both')

$ErrorActionPreference = 'Stop'

$version   = '3.3.0'
$generator = 'Visual Studio 16 2019'
$install   = 'C:\XercesC-3.3.0'
$work      = Join-Path $PSScriptRoot '..\.build\windows'

function Run($exe, $argList) {
    & $exe @argList
    if ($LASTEXITCODE -ne 0) { throw "$exe failed with exit code $LASTEXITCODE" }
}

New-Item -ItemType Directory -Force -Path $work | Out-Null
$src = Join-Path $work 'xerces-c'

# Check for a file inside the checkout, not just the folder: a half-deleted or
# interrupted clone would otherwise be mistaken for a usable source tree.
if (-not (Test-Path (Join-Path $src 'CMakeLists.txt'))) {
    Run git @('clone', '--depth', '1', '-b', "v$version",
              'https://github.com/apache/xerces-c.git', $src)
}

# cmake platform -> install folder name
$targets = [ordered]@{ 'Win32' = 'Win32'; 'x64' = 'Win64' }

foreach ($platform in $targets.Keys) {
    if ($Target -ne 'both' -and $Target -ne $platform) { continue }

    $build  = Join-Path $work "build-xerces-$($targets[$platform])"
    $prefix = Join-Path $install $targets[$platform]

    Write-Host "`n========== $($targets[$platform]) ==========" -ForegroundColor Cyan
    Run cmake @('-S', $src, '-B', $build, '-G', $generator, '-A', $platform,
                '-DBUILD_SHARED_LIBS=ON', "-DCMAKE_INSTALL_PREFIX=$prefix")
    Run cmake @('--build',   $build, '--config', 'Release')
    Run cmake @('--install', $build, '--config', 'Release')
}

Write-Host "`nDone. Installed under $install" -ForegroundColor Green
