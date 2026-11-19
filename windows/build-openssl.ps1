# ---------------------------------------------------------------------------
# OpenSSL for Windows - shared (DLL), Release, 32-bit and 64-bit.
#
#   powershell -ExecutionPolicy Bypass -File build-openssl.ps1
#   powershell -ExecutionPolicy Bypass -File build-openssl.ps1 Win32
#   powershell -ExecutionPolicy Bypass -File build-openssl.ps1 x64
#
# Needs git, Perl (Strawberry) and NASM on PATH, plus Visual Studio with the
# C++ workload. The script calls vcvarsall.bat itself, so a plain PowerShell
# prompt is enough - no "x64 Native Tools Command Prompt" required.
# $install is under C:\, so run this from an elevated PowerShell.
# ---------------------------------------------------------------------------
param([ValidateSet('both', 'Win32', 'x64')][string] $Target = 'both')

$ErrorActionPreference = 'Stop'

$version = '4.0.3'
$vcvars  = 'C:\Program Files (x86)\Microsoft Visual Studio\2019\Community\VC\Auxiliary\Build\vcvarsall.bat'
$install = 'C:\OpenSSL-4.0.3'
$work    = Join-Path $PSScriptRoot '..\.build\windows'

if (-not (Test-Path $vcvars)) { throw "Visual Studio not found at $vcvars" }

# Each architecture runs in its own cmd session, so the two vcvarsall
# environments never mix.
function Invoke-VsBuild($vcArch, $commands) {
    $line = ('call "{0}" {1}' -f $vcvars, $vcArch) + ' && ' + ($commands -join ' && ')
    cmd /c $line
    if ($LASTEXITCODE -ne 0) { throw "build failed with exit code $LASTEXITCODE" }
}

New-Item -ItemType Directory -Force -Path $work | Out-Null
$src = Join-Path $work 'openssl'

# Check for a file inside the checkout, not just the folder: a half-deleted or
# interrupted clone would otherwise be mistaken for a usable source tree.
if (-not (Test-Path (Join-Path $src 'Configure'))) {
    & git clone --depth 1 -b "openssl-$version" https://github.com/openssl/openssl.git $src
    if ($LASTEXITCODE -ne 0) { throw "git clone failed with exit code $LASTEXITCODE" }
}

# Configure target -> install folder name, vcvarsall architecture
$targets = [ordered]@{
    'Win32' = @{ Config = 'VC-WIN32';  Folder = 'Win32'; VcArch = 'x86' }
    'x64'   = @{ Config = 'VC-WIN64A'; Folder = 'Win64'; VcArch = 'x64' }
}

foreach ($platform in $targets.Keys) {
    if ($Target -ne 'both' -and $Target -ne $platform) { continue }

    $t      = $targets[$platform]
    $build  = Join-Path $work "build-openssl-$($t.Folder)"
    $prefix = Join-Path $install $t.Folder

    New-Item -ItemType Directory -Force -Path $build | Out-Null

    Write-Host "`n========== $($t.Folder) ==========" -ForegroundColor Cyan

    $steps = @("cd /d `"$build`"")
    if (-not (Test-Path (Join-Path $build 'makefile'))) {
        $steps += "perl `"$src\Configure`" $($t.Config) shared no-docs --prefix=`"$prefix`" --openssldir=`"$prefix`" --libdir=lib"
    }
    $steps += 'nmake'
    $steps += 'nmake install'

    Invoke-VsBuild $t.VcArch $steps
}

Write-Host "`nDone. Installed under $install" -ForegroundColor Green
