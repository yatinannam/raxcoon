<#
.SYNOPSIS
    Starts raxcoon.exe, checks that it behaves, and closes it.
.DESCRIPTION
    Meant for a throwaway virtual machine. GitHub runs it on every push. It
    refuses to run on a normal PC unless you pass -OnThisPc.
#>
param(
    [Parameter(Mandatory)][string]$Exe,
    [string]$Screenshot,
    [switch]$OnThisPc
)

$ErrorActionPreference = 'Stop'

if (-not $env:GITHUB_ACTIONS -and -not $OnThisPc) {
    throw 'This starts the program. Run it in a virtual machine, or pass -OnThisPc if you mean it.'
}

$process = Start-Process $Exe -PassThru
$null = $process.Handle     # keeps the exit code readable after the program ends

try {
    $deadline = (Get-Date).AddSeconds(15)
    while ($process.MainWindowHandle -eq [IntPtr]::Zero) {
        if ($process.HasExited) { throw "Exited early with code $($process.ExitCode)." }
        if ((Get-Date) -gt $deadline) { throw 'No window appeared within 15 seconds.' }
        Start-Sleep -Milliseconds 100
        $process.Refresh()
    }
    if ($process.MainWindowTitle -ne 'Raxcoon') {
        throw "Unexpected window title: '$($process.MainWindowTitle)'"
    }

    # A good pet sits still when nothing happens. It must stay open, keep
    # answering Windows, and use next to no processor time.
    $before = $process.TotalProcessorTime
    Start-Sleep -Seconds 3
    $process.Refresh()
    if ($process.HasExited) { throw "Closed by itself with code $($process.ExitCode)." }
    if (-not $process.Responding) { throw 'The window stopped responding.' }
    $busy = ($process.TotalProcessorTime - $before).TotalMilliseconds
    Write-Host "Idle    used $busy ms of processor time in 3 seconds"
    if ($busy -gt 100) { throw 'Too busy for a window with nothing to do.' }

    if ($Screenshot) {
        Add-Type -AssemblyName System.Drawing, System.Windows.Forms
        $area = [System.Windows.Forms.Screen]::PrimaryScreen.Bounds
        $image = New-Object System.Drawing.Bitmap $area.Width, $area.Height
        [System.Drawing.Graphics]::FromImage($image).CopyFromScreen($area.Location, [System.Drawing.Point]::Empty, $area.Size)
        $image.Save($Screenshot)
    }

    $null = $process.CloseMainWindow()
    if (-not $process.WaitForExit(5000)) { throw 'Still running 5 seconds after being closed.' }
    if ($process.ExitCode -ne 0) { throw "Exit code was $($process.ExitCode), expected 0." }
    Write-Host "Passed  $Exe"
}
finally {
    if (-not $process.HasExited) { $process.Kill() }
}
