<#
.SYNOPSIS
    Builds raxcoon.exe.
.DESCRIPTION
    Turns the drawings in the sprites folder into data, assembles every
    src\*.asm file, and links them with no C runtime.
    Output goes to %LOCALAPPDATA%\raxcoon\build, not the source folder, because
    file-sync tools such as OneDrive can lock an .exe while it is being linked.
    After linking, checks that the .exe uses only the Windows functions listed
    in src\allowed-imports.txt.
.PARAMETER Release
    Build without debug checks or symbols. This is the build whose size counts.
.PARAMETER Run
    Run the program on this PC after building, wait for it, and report its
    exit code. Without this switch the raccoon is never started.
.PARAMETER Test
    Also build and run the self-test, a separate small program that opens no
    window. See tests\selftest.asm.
.EXAMPLE
    .\build.ps1 -Run
#>
param(
    [switch]$Release,
    [switch]$Run,
    [switch]$Test
)

$ErrorActionPreference = 'Stop'

function Find-Toolchain {
    $vswhere = "${env:ProgramFiles(x86)}\Microsoft Visual Studio\Installer\vswhere.exe"
    if (-not (Test-Path $vswhere)) {
        throw 'Visual Studio Build Tools not found. Install them with the "Desktop development with C++" workload.'
    }
    $vs = & $vswhere -latest -products * -requires Microsoft.VisualStudio.Component.VC.Tools.x86.x64 -property installationPath
    if (-not $vs) {
        throw 'Build Tools are installed, but the C++ x64 tools are missing. Add them in the Visual Studio Installer.'
    }
    $version = (Get-Content "$vs\VC\Auxiliary\Build\Microsoft.VCToolsVersion.default.txt" -TotalCount 1).Trim()
    $bin = "$vs\VC\Tools\MSVC\$version\bin\Hostx64\x64"

    $kits = "${env:ProgramFiles(x86)}\Windows Kits\10\Lib"
    $sdk = Get-ChildItem $kits -Directory -ErrorAction SilentlyContinue |
        Where-Object { Test-Path "$($_.FullName)\um\x64\kernel32.lib" } |
        Sort-Object { [version]$_.Name } |
        Select-Object -Last 1
    if (-not $sdk) {
        throw 'Windows SDK not found. Add one in the Visual Studio Installer.'
    }

    @{
        Ml64 = "$bin\ml64.exe"
        Link = "$bin\link.exe"
        Dumpbin = "$bin\dumpbin.exe"
        Rc = "${env:ProgramFiles(x86)}\Windows Kits\10\bin\$($sdk.Name)\x64\rc.exe"
        Libs = "$($sdk.FullName)\um\x64"
    }
}

# A program can only touch files, the registry or the network by calling Windows
# functions. This checks the finished .exe, not the source, so it catches
# mistakes anywhere in the code. It guards against accidents, not against code
# written to hide: the raw "syscall" instruction would bypass it, so never use it.
# LoadLibrary and GetProcAddress must never be allowed: they would let the
# program reach functions that do not show up in this list.
function Assert-AllowedImports($Dumpbin, $Exe, $ListFile) {
    $allowed = Get-Content $ListFile |
        ForEach-Object { ($_ -replace '#.*').Trim() } |
        Where-Object { $_ }
    $dump = & $Dumpbin /nologo /imports $Exe
    if ($LASTEXITCODE -ne 0) { throw 'Could not read the imports of the .exe.' }
    $used = @($dump | ForEach-Object {
        if ($_ -match '^\s+[0-9A-F]+\s+(\w+)$') { $Matches[1] }
        elseif ($_ -match '^\s+(Ordinal\s+\d+)') { $Matches[1] }
    })
    if ($used.Count -eq 0) { throw 'Found no imports at all, so the check itself is broken.' }

    $extra = @($used | Where-Object { $_ -notin $allowed })
    if ($extra.Count -gt 0) {
        Remove-Item $Exe
        throw "Deleted the .exe. It uses functions that are not allowed: $($extra -join ', ')"
    }
    Write-Host "Uses    $($used -join ', ')"
}

$tools = Find-Toolchain
$flavor = if ($Release) { 'release' } else { 'debug' }
$src = Join-Path $PSScriptRoot 'src'
$out = Join-Path $env:LOCALAPPDATA "raxcoon\build\$flavor"
$exe = Join-Path $out 'raxcoon.exe'
New-Item -ItemType Directory -Force $out | Out-Null

# /WX turns warnings into errors. In assembly a warning is usually a bug.
$asmFlags = @('/nologo', '/c', '/W3', '/WX', "/I$src", "/I$out")
$linkFlags = @(
    '/NOLOGO', '/WX', '/NODEFAULTLIB', '/MACHINE:X64', '/SUBSYSTEM:WINDOWS',
    '/ENTRY:start', '/INCREMENTAL:NO', "/LIBPATH:$($tools.Libs)"
)
if ($Release) {
    $linkFlags += @('/OPT:REF', '/OPT:ICF')
} else {
    $asmFlags += @('/Zi', '/DDEBUG')
    $linkFlags += '/DEBUG'
}

function Invoke-Assembler($File) {
    $obj = Join-Path $out "$($File.BaseName).obj"
    & $tools.Ml64 @asmFlags "/Fo$obj" $File.FullName | Out-Host
    if ($LASTEXITCODE -ne 0) { throw "Assembling $($File.Name) failed." }
    $obj
}

# The DLLs may only come from the Windows folder. Without this, Windows would
# prefer one that lies next to the .exe. It needs _load_config_used in main.asm.
$systemDllsOnly = '/DEPENDENTLOADFLAG:0x800'

function Assert-SystemDllsOnly($Dumpbin, $Exe) {
    $config = & $Dumpbin /nologo /loadconfig $Exe
    if (-not ($config -match '^\s+0800 Dependent Load Flag')) {
        Remove-Item $Exe
        throw 'Deleted the .exe. It would load DLLs from its own folder.'
    }
}

$libraries = 'kernel32.lib', 'user32.lib', 'gdi32.lib', 'shell32.lib', 'dwmapi.lib', 'winmm.lib'

function Invoke-Linker($Target, $Inputs, $Extra) {
    & $tools.Link @linkFlags $Extra "/OUT:$Target" $Inputs $libraries | Out-Host
    if ($LASTEXITCODE -ne 0) { throw "Linking $Target failed." }
    Assert-AllowedImports $tools.Dumpbin $Target (Join-Path $src 'allowed-imports.txt')
}

& (Join-Path $PSScriptRoot 'tools\sprites.ps1') -Out (Join-Path $out 'sprites.inc') -Icon (Join-Path $out 'raxcoon.ico')

$objects = Get-ChildItem $src -Filter *.asm | ForEach-Object { Invoke-Assembler $_ }

$resources = Join-Path $out 'raxcoon.res'
& $tools.Rc /nologo "/i$out" "/fo$resources" (Join-Path $src 'raxcoon.rc') | Out-Host
if ($LASTEXITCODE -ne 0) { throw 'Compiling resources failed.' }

Write-Host ''
Invoke-Linker $exe (@($objects) + $resources) $systemDllsOnly
Assert-SystemDllsOnly $tools.Dumpbin $exe

$size = (Get-Item $exe).Length
Write-Host "Built   $exe"
$recordings = (Get-ChildItem (Join-Path $PSScriptRoot 'sounds') -Filter *.wav | Measure-Object Length -Sum).Sum
Write-Host ('Size    {0:N0} bytes ({1:N1} KB), {2} build. {3:N0} without the recordings' -f $size, ($size / 1KB), $flavor, ($size - $recordings))

if ($Test) {
    # The same code, with the self-test in place of main.asm.
    $testObject = Invoke-Assembler (Get-Item (Join-Path $PSScriptRoot 'tests\selftest.asm'))
    $testExe = Join-Path $out 'selftest.exe'
    Invoke-Linker $testExe (@($objects | Where-Object { $_ -notlike '*\main.obj' }) + $testObject + $resources)

    # For tools\smoke.ps1: a winmm.dll that listens and plays nothing, and a
    # raccoon that uses it. This one is made of the same parts as the real one,
    # but it may load a DLL that lies next to it. Never give it to anybody.
    $ears = Join-Path $out 'ears'
    New-Item -ItemType Directory -Force $ears | Out-Null
    $earsObject = Invoke-Assembler (Get-Item (Join-Path $PSScriptRoot 'tests\ears.asm'))
    $exports = 'Close', 'Open', 'PrepareHeader', 'Reset', 'Write' | ForEach-Object { "/EXPORT:waveOut$_" }
    & $tools.Link /NOLOGO /WX /DLL /NOENTRY /NODEFAULTLIB /MACHINE:X64 /OPT:REF $exports "/LIBPATH:$($tools.Libs)" "/OUT:$ears\winmm.dll" $earsObject $libraries | Out-Host
    if ($LASTEXITCODE -ne 0) { throw 'Linking the listening winmm.dll failed.' }
    Invoke-Linker "$ears\raxcoon.exe" (@($objects) + $resources)

    $process = Start-Process $testExe -PassThru -Wait
    if ($process.ExitCode -ne 0) { throw "Self-test: check $($process.ExitCode) failed. See tests\selftest.asm." }
    Write-Host 'Tested  every self-test check passed'
}

if ($Run) {
    # PowerShell does not wait for windowed programs unless told to.
    Write-Host 'Running. To stop it, right-click its icon near the clock and choose Quit.'
    Write-Host 'The icon may be hidden behind the small arrow next to the clock.'
    $process = Start-Process $exe -PassThru -Wait
    Write-Host "Exit    $($process.ExitCode)"
    exit $process.ExitCode
}
