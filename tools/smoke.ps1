<#
.SYNOPSIS
    Starts raxcoon.exe and checks that it behaves.
.DESCRIPTION
    Meant for a throwaway virtual machine. GitHub runs it on every push. It
    refuses to run on a normal PC unless you pass -OnThisPc, because it starts
    the program, moves the mouse and types.
.PARAMETER Exe
    One or more copies of raxcoon.exe to check.
.PARAMETER Check
    Behaviour      looks, clicks, focus, idle cost and closing
    EmergencyExit  freezes the main thread and waits for the 60 second limit
#>
param(
    [Parameter(Mandatory)][string[]]$Exe,
    [Parameter(Mandatory)][ValidateSet('Behaviour', 'EmergencyExit')][string]$Check,
    [string]$Screenshot,
    [switch]$OnThisPc
)

$ErrorActionPreference = 'Stop'

if (-not $env:GITHUB_ACTIONS -and -not $OnThisPc) {
    throw 'This starts the program. Run it in a virtual machine, or pass -OnThisPc if you mean it.'
}

Add-Type -AssemblyName System.Drawing, System.Windows.Forms
Add-Type @'
using System;
using System.Runtime.InteropServices;
public static class Native {
    [StructLayout(LayoutKind.Sequential)] public struct Rect { public int Left, Top, Right, Bottom; }
    [DllImport("user32.dll")] public static extern IntPtr GetForegroundWindow();
    [DllImport("user32.dll")] public static extern bool GetWindowRect(IntPtr window, out Rect rect);
    [DllImport("user32.dll")] public static extern uint GetWindowThreadProcessId(IntPtr window, IntPtr process);
    [DllImport("user32.dll")] public static extern bool SetCursorPos(int x, int y);
    [DllImport("user32.dll")] public static extern void mouse_event(uint flags, uint x, uint y, uint data, UIntPtr extra);
    [DllImport("kernel32.dll")] public static extern IntPtr OpenThread(uint access, bool inherit, uint id);
    [DllImport("kernel32.dll")] public static extern uint SuspendThread(IntPtr thread);
    [DllImport("shcore.dll")] public static extern int GetProcessDpiAwareness(IntPtr process, out int awareness);
}
'@

function Assert($Condition, $Problem) {
    if (-not $Condition) { throw $Problem }
}

# Waits while keeping our own test window alive.
function Wait-Briefly($Milliseconds) {
    $until = (Get-Date).AddMilliseconds($Milliseconds)
    while ((Get-Date) -lt $until) {
        [System.Windows.Forms.Application]::DoEvents()
        Start-Sleep -Milliseconds 10
    }
}

function Click-At($X, $Y) {
    $null = [Native]::SetCursorPos($X, $Y)
    Wait-Briefly 100
    [Native]::mouse_event(2, 0, 0, 0, [UIntPtr]::Zero)      # left button down
    [Native]::mouse_event(4, 0, 0, 0, [UIntPtr]::Zero)      # left button up
    Wait-Briefly 250
}

function Start-Pet($Path) {
    $process = Start-Process $Path -PassThru
    $null = $process.Handle     # keeps the exit code readable after the program ends
    $deadline = (Get-Date).AddSeconds(15)
    while ($process.MainWindowHandle -eq [IntPtr]::Zero) {
        Assert (-not $process.HasExited) "Exited early with code $($process.ExitCode)."
        Assert ((Get-Date) -lt $deadline) 'No window appeared within 15 seconds.'
        Wait-Briefly 50
        $process.Refresh()
    }
    $process
}

function Test-Behaviour($Path) {
    # An ordinary window for the pet to sit on, standing in for Notepad.
    $form = New-Object System.Windows.Forms.Form
    $form.Text = 'Stand-in for Notepad'
    $form.StartPosition = 'Manual'
    $form.SetBounds(120, 120, 420, 300)
    $form.BackColor = [System.Drawing.Color]::White
    $script:clicksBelow = 0
    $form.Add_MouseDown({ $script:clicksBelow++ })
    $box = New-Object System.Windows.Forms.TextBox
    $box.Dock = 'Bottom'
    $form.Controls.Add($box)
    $process = $null

    try {
        $form.Show()
        $form.TopMost = $true       # on and off again brings it to the front
        $form.TopMost = $false
        Wait-Briefly 300
        $textbox = $box.PointToScreen([System.Drawing.Point]::new(50, 8))
        Click-At $textbox.X $textbox.Y
        Assert ([Native]::GetForegroundWindow() -eq $form.Handle) 'Test setup failed: the stand-in window has no focus.'

        $process = Start-Pet $Path
        Assert ($process.MainWindowTitle -eq 'Raxcoon') "Unexpected window title: '$($process.MainWindowTitle)'"
        Wait-Briefly 500
        Assert ([Native]::GetForegroundWindow() -eq $form.Handle) 'It took focus when it appeared.'

        $awareness = -1
        $null = [Native]::GetProcessDpiAwareness($process.Handle, [ref]$awareness)
        Assert ($awareness -eq 2) "Windows may blur it: DPI awareness is $awareness, expected 2."

        $rect = New-Object Native+Rect
        $null = [Native]::GetWindowRect($process.MainWindowHandle, [ref]$rect)
        $width = $rect.Right - $rect.Left
        $height = $rect.Bottom - $rect.Top
        Assert ($width -eq 64 -and $height -eq 64) "It is $width x $height pixels, expected 64 x 64."

        $area = [System.Windows.Forms.Screen]::PrimaryScreen.Bounds
        $image = New-Object System.Drawing.Bitmap $area.Width, $area.Height
        [System.Drawing.Graphics]::FromImage($image).CopyFromScreen($area.Location, [System.Drawing.Point]::Empty, $area.Size)
        if ($Screenshot) { $image.Save($Screenshot) }

        $middle = $image.GetPixel($rect.Left + 32, $rect.Top + 32).Name
        Assert ($middle -eq 'ffe08a3c') "The middle is $middle, expected ffe08a3c."
        foreach ($corner in @(2, 2), @(61, 2), @(2, 61), @(61, 61)) {
            $colour = $image.GetPixel($rect.Left + $corner[0], $rect.Top + $corner[1]).Name
            Assert ($colour -eq 'ffffffff') "The corner at $corner is $colour, expected the white window behind it."
        }
        Write-Host 'Looks   solid in the middle, see-through at all four corners'

        Click-At ($rect.Left + 2) ($rect.Top + 2)
        Assert ($script:clicksBelow -eq 1) 'A click on a see-through corner did not reach the window below.'
        Click-At ($rect.Left + 32) ($rect.Top + 32)
        Assert ($script:clicksBelow -eq 1) 'A click on the solid middle went through to the window below.'
        Assert ([Native]::GetForegroundWindow() -eq $form.Handle) 'It took focus when clicked.'
        [System.Windows.Forms.SendKeys]::SendWait('still typing')
        Wait-Briefly 200
        Assert ($box.Text -eq 'still typing') "Typing was interrupted. The box says '$($box.Text)'."
        Write-Host 'Clicks  pass through the corners, stop at the middle, never take focus'

        # A good pet sits still when nothing happens.
        $process.Refresh()
        $before = $process.TotalProcessorTime
        Wait-Briefly 3000
        $process.Refresh()
        Assert (-not $process.HasExited) 'It closed by itself too early.'
        Assert $process.Responding 'It stopped responding.'
        $busy = ($process.TotalProcessorTime - $before).TotalMilliseconds
        Write-Host "Idle    used $busy ms of processor time in 3 seconds"
        Assert ($busy -le 100) 'Too busy for a window with nothing to do.'

        $null = $process.CloseMainWindow()
        Assert ($process.WaitForExit(5000)) 'Still running 5 seconds after being closed.'
        Assert ($process.ExitCode -eq 0) "Exit code was $($process.ExitCode), expected 0."
        Write-Host "Passed  $Path"
    }
    finally {
        $form.Close()
        if ($process -and -not $process.HasExited) { $process.Kill() }
    }
}

# Freezes the main thread, which is the worst case: the window cannot answer
# anything, so only the emergency exit can end the program.
function Test-EmergencyExit($Paths) {
    $pets = @()
    try {
        foreach ($path in $Paths) {
            $clock = [Diagnostics.Stopwatch]::StartNew()
            $process = Start-Pet $path
            $pets += @{ Path = $path; Process = $process; Clock = $clock }
            $id = [Native]::GetWindowThreadProcessId($process.MainWindowHandle, [IntPtr]::Zero)
            $thread = [Native]::OpenThread(2, $false, $id)      # 2 = may suspend
            Assert ($thread -ne [IntPtr]::Zero) 'Test setup failed: could not open the main thread.'
            Assert ([Native]::SuspendThread($thread) -eq 0) 'Test setup failed: could not freeze the main thread.'
        }
        # Confirm all of them are frozen before waiting for any of them. Waiting
        # takes a minute, and by then the others have ended too.
        foreach ($pet in $pets) {
            Assert (-not $pet.Process.HasExited) "Test setup failed: it ended too early. $($pet.Path)"
            Assert (-not $pet.Process.Responding) "Test setup failed: it is not frozen. $($pet.Path)"
        }
        foreach ($pet in $pets) {
            $process = $pet.Process
            $left = [Math]::Max(0, 75000 - $pet.Clock.ElapsedMilliseconds)
            Assert ($process.WaitForExit([int]$left)) 'Still running after 75 seconds. The emergency exit does not work.'
            $seconds = [Math]::Round(($process.ExitTime - $process.StartTime).TotalSeconds, 1)
            Assert ($process.ExitCode -eq 2) "Exit code was $($process.ExitCode), expected 2."
            Assert ($seconds -ge 59 -and $seconds -le 65) "It ended after $seconds seconds, expected about 60."
            Write-Host "Passed  frozen, and still ended itself after $seconds seconds: $($pet.Path)"
        }
    }
    finally {
        foreach ($pet in $pets) { if (-not $pet.Process.HasExited) { $pet.Process.Kill() } }
    }
}

if ($Check -eq 'Behaviour') {
    foreach ($path in $Exe) { Test-Behaviour $path }
} else {
    Test-EmergencyExit $Exe
}
