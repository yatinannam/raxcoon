<#
.SYNOPSIS
    Starts raxcoon.exe and checks that it behaves.
.DESCRIPTION
    Meant for a throwaway virtual machine. GitHub runs it on every push. It
    refuses to run on a normal PC unless you pass -OnThisPc, because it starts
    the program, moves the mouse and types.
.PARAMETER Exe
    The raxcoon.exe to check.
.PARAMETER Check
    Behaviour      looks, clicks, focus, idle cost and closing
    Gravity        times a fall, checks the landing, and moves the floor.
                   Docks a bar above the taskbar, so only on GitHub
    Tray           icon, menu, Quit, second copies and a taskbar crash.
                   Changes a taskbar setting and restarts the taskbar, so it
                   only ever runs on GitHub
    Stays          leaves it alone for over a minute, 20 seconds of that with
                   the menu open. The watchdog must not end a healthy raccoon.
                   Changes a taskbar setting too, so only on GitHub
    Frozen         freezes the main thread. The watchdog must end the program
#>
param(
    [Parameter(Mandatory)][string]$Exe,
    [Parameter(Mandatory)][ValidateSet('Behaviour', 'Gravity', 'Tray', 'Stays', 'Frozen')][string]$Check,
    [string]$Screenshot,
    [switch]$OnThisPc
)

$ErrorActionPreference = 'Stop'

if (-not $env:GITHUB_ACTIONS -and -not $OnThisPc) {
    throw 'This starts the program. Run it in a virtual machine, or pass -OnThisPc if you mean it.'
}
if (-not $env:GITHUB_ACTIONS -and $Check -in 'Gravity', 'Tray', 'Stays') {
    throw "The $Check check changes desktop settings, so it never runs outside GitHub."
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
    [StructLayout(LayoutKind.Sequential)] public struct IconId { public uint Size; public IntPtr Window; public uint Id; public Guid Guid; }
    [DllImport("user32.dll", CharSet = CharSet.Unicode)] public static extern IntPtr FindWindow(string className, string title);
    [DllImport("user32.dll")] public static extern bool IsWindowVisible(IntPtr window);
    [DllImport("shell32.dll")] public static extern int Shell_NotifyIconGetRect(ref IconId id, out Rect rect);
    [DllImport("shcore.dll")] public static extern int GetProcessDpiAwareness(IntPtr process, out int awareness);
    [DllImport("user32.dll")] public static extern bool SystemParametersInfo(uint action, uint size, ref Rect rect, uint flags);

    // A bar docked to an edge of the screen, the way the taskbar is.
    [StructLayout(LayoutKind.Sequential)] public struct Bar { public uint Size; public IntPtr Window; public uint Message; public uint Edge; public Rect Rect; public IntPtr Extra; }
    [DllImport("shell32.dll")] public static extern UIntPtr SHAppBarMessage(uint what, ref Bar bar);

    [StructLayout(LayoutKind.Sequential)] public struct Message { public IntPtr Window; public uint Id; public IntPtr W, L; public uint Time; public int X, Y; public uint Private; }
    [DllImport("user32.dll")] static extern bool PeekMessage(out Message message, IntPtr window, uint first, uint last, uint remove);

    // Records when the window's top edge changes, until it has been still for a
    // while. PowerShell alone is too slow to catch every step.
    public static double[][] Watch(IntPtr window, int stillMs, int limitMs) {
        var seen = new System.Collections.Generic.List<double[]>();
        var clock = System.Diagnostics.Stopwatch.StartNew();
        double changed = 0;
        while (clock.ElapsedMilliseconds < limitMs && clock.Elapsed.TotalMilliseconds - changed < stillMs) {
            Message ignored;
            PeekMessage(out ignored, IntPtr.Zero, 0, 0, 0);     // keep answering Windows meanwhile
            Rect rect;
            GetWindowRect(window, out rect);
            if (seen.Count == 0 || seen[seen.Count - 1][1] != rect.Top) {
                changed = clock.Elapsed.TotalMilliseconds;
                seen.Add(new double[] { changed / 1000, rect.Top });
            }
            System.Threading.Thread.SpinWait(200);
        }
        return seen.ToArray();
    }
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

function Click-At($X, $Y, [switch]$Right) {
    $down, $up = if ($Right) { 8, 16 } else { 2, 4 }
    $null = [Native]::SetCursorPos($X, $Y)
    Wait-Briefly 100
    [Native]::mouse_event($down, 0, 0, 0, [UIntPtr]::Zero)
    [Native]::mouse_event($up, 0, 0, 0, [UIntPtr]::Zero)
    Wait-Briefly 250
}

function Wait-Until([scriptblock]$Condition, $Seconds, $Problem) {
    $deadline = (Get-Date).AddSeconds($Seconds)
    while (-not (& $Condition)) {
        Assert ((Get-Date) -lt $deadline) $Problem
        Wait-Briefly 100
    }
}

function Save-Desktop($Path) {
    $area = [System.Windows.Forms.Screen]::PrimaryScreen.Bounds
    $image = New-Object System.Drawing.Bitmap $area.Width, $area.Height
    [System.Drawing.Graphics]::FromImage($image).CopyFromScreen($area.Location, [System.Drawing.Point]::Empty, $area.Size)
    if ($Path) { $image.Save($Path) }
    $image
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

function Get-WindowRect($Process) {
    $rect = New-Object Native+Rect
    $null = [Native]::GetWindowRect($Process.MainWindowHandle, [ref]$rect)
    $rect
}

# The y position of the floor: the bottom of the space the taskbar leaves free.
function Get-Floor {
    $rect = New-Object Native+Rect
    $null = [Native]::SystemParametersInfo(0x30, 0, [ref]$rect, 0)      # read
    $rect.Bottom
}

# What the pet should look like: for each letter in the drawing, a colour name
# as Windows writes it. This reads the drawings itself and shares nothing with
# sprites.ps1, so a mistake there shows up here.
function Get-ExpectedLook {
    $folder = Join-Path (Split-Path $PSScriptRoot) 'sprites'
    $colours = New-Object 'System.Collections.Generic.Dictionary[char,string]'
    $colours.Add('.', 'ffffffff')       # see-through, with a white window behind
    foreach ($line in Get-Content (Join-Path $folder 'palette.txt') | Where-Object { $_ -notlike '#*' }) {
        $colours.Add($line[0], 'ff' + $line.Substring(2, 6).ToLower())
    }
    foreach ($row in Get-Content (Join-Path $folder 'idle.txt') | Where-Object { $_ -notlike '#*' }) {
        , @($row.ToCharArray() | ForEach-Object { $colours[$_] })
    }
}

function Test-Behaviour($Path) {
    # An ordinary window for the pet to land in front of, standing in for
    # Notepad. Its lower edge is hidden behind the taskbar.
    $form = New-Object System.Windows.Forms.Form
    $form.Text = 'Stand-in for Notepad'
    $form.StartPosition = 'Manual'
    $form.SetBounds(120, (Get-Floor) - 260, 420, 300)
    $form.BackColor = [System.Drawing.Color]::White
    $script:clicksBelow = 0
    $form.Add_MouseDown({ $script:clicksBelow++ })
    $box = New-Object System.Windows.Forms.TextBox
    $box.Dock = 'Top'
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
        Wait-Until { (Get-WindowRect $process).Bottom -eq (Get-Floor) } 5 'It did not land on the taskbar.'
        Wait-Briefly 300
        Assert ([Native]::GetForegroundWindow() -eq $form.Handle) 'It took focus when it appeared or fell.'

        $awareness = -1
        $null = [Native]::GetProcessDpiAwareness($process.Handle, [ref]$awareness)
        Assert ($awareness -eq 2) "Windows may blur it: DPI awareness is $awareness, expected 2."

        $rect = Get-WindowRect $process
        $width = $rect.Right - $rect.Left
        $height = $rect.Bottom - $rect.Top
        Assert ($width -eq 64 -and $height -eq 64) "It is $width x $height pixels, expected 64 x 64."

        $image = Save-Desktop $Screenshot
        $expected = @(Get-ExpectedLook)
        $wrong = 0
        for ($y = 0; $y -lt 64; $y++) {
            for ($x = 0; $x -lt 64; $x++) {
                $colour = $image.GetPixel($rect.Left + $x, $rect.Top + $y).Name
                $want = $expected[$y -shr 1][$x -shr 1]
                if ($colour -ne $want -and $wrong++ -eq 0) { $first = "At $x, $y it is $colour, expected $want." }
            }
        }
        Assert ($wrong -eq 0) "$wrong of 4096 pixels do not match sprites\idle.txt. $first"
        Write-Host 'Looks   exactly like sprites\idle.txt, in all 4096 pixels'

        Click-At ($rect.Left + 2) ($rect.Top + 2)
        Assert ($script:clicksBelow -eq 1) 'A click on a see-through corner did not reach the window below.'
        Click-At ($rect.Left + 21) ($rect.Top + 21)
        Assert ($script:clicksBelow -eq 2) 'A click between the tail and the head did not reach the window below.'
        Click-At ($rect.Left + 32) ($rect.Top + 45)
        Assert ($script:clicksBelow -eq 2) 'A click on the belly went through to the window below.'
        Assert ([Native]::GetForegroundWindow() -eq $form.Handle) 'It took focus when clicked.'
        [System.Windows.Forms.SendKeys]::SendWait('still typing')
        Wait-Briefly 200
        Assert ($box.Text -eq 'still typing') "Typing was interrupted. The box says '$($box.Text)'."
        Write-Host 'Clicks  pass through the gaps, stop at the raccoon, never take focus'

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

function Test-Gravity($Path) {
    $floor = Get-Floor
    $process = Start-Process $Path -PassThru
    $null = $process.Handle
    try {
        # Do not use Start-Pet here. It looks 20 times a second, and by then the
        # fall would be half over.
        $clock = [Diagnostics.Stopwatch]::StartNew()
        do {
            Assert ($clock.ElapsedMilliseconds -lt 15000) 'No window appeared within 15 seconds.'
            $window = [Native]::FindWindow('Raxcoon', [NullString]::Value)
        } while ($window -eq [IntPtr]::Zero)
        $seen = [Native]::Watch($window, 2000, 20000)

        $first = $seen[0][1]
        $last = $seen[-1][1]
        $lowest = ($seen | ForEach-Object { $_[1] } | Measure-Object -Maximum).Maximum
        Assert ($last -eq $floor - 64) "It came to rest with its feet at $($last + 64), but the floor is at $floor."
        Assert ($lowest -eq $last) 'It sank into the floor before coming to rest.'

        # Falling a distance d from rest takes a time t, where d = g * t * t / 2.
        # So the square root of d grows in a straight line, and its slope gives g.
        # Leave out the start, where whole pixels are too coarse, and the landing.
        $points = @($seen | Where-Object { $_[1] -gt -64 + 40 -and $_[1] -lt $last } |
            ForEach-Object { , @($_[0], [Math]::Sqrt($_[1] + 64)) })
        Assert ($points.Count -ge 20) "Saw only $($points.Count) positions during the fall. First seen at $first."
        $meanT = ($points | ForEach-Object { $_[0] } | Measure-Object -Average).Average
        $meanD = ($points | ForEach-Object { $_[1] } | Measure-Object -Average).Average
        $top = 0.0; $bottom = 0.0
        foreach ($point in $points) {
            $top += ($point[0] - $meanT) * ($point[1] - $meanD)
            $bottom += ($point[0] - $meanT) * ($point[0] - $meanT)
        }
        $slope = $top / $bottom
        $gravity = [Math]::Round(2 * $slope * $slope)
        $rate = [Math]::Round(($points.Count - 1) / ($points[-1][0] - $points[0][0]), 1)
        Write-Host "Falls   gaining $gravity pixels per second every second (wanted 2250), in $rate moves per second"
        Assert ([Math]::Abs($gravity - 2250) -le 2250 * 0.05) 'It does not fall at the right speed.'
        Assert ($rate -ge 50) 'It moves in too few steps to look smooth.'
        Write-Host 'Lands   exactly on the taskbar, and then lies perfectly still'

        # Raise the floor by docking a bar 150 pixels tall above the taskbar, as
        # a taller taskbar would. Then take the bar away again.
        $form = New-Object System.Windows.Forms.Form
        $bar = New-Object Native+Bar
        $bar.Size = [System.Runtime.InteropServices.Marshal]::SizeOf([type][Native+Bar])
        $bar.Window = $form.Handle
        $bar.Message = 0x8001
        $bar.Edge = 3       # the bottom
        $null = [Native]::SHAppBarMessage(0, [ref]$bar)     # add
        $space = New-Object Native+Rect
        $space.Right = [System.Windows.Forms.Screen]::PrimaryScreen.Bounds.Width
        $space.Top = $floor - 150
        $space.Bottom = $floor
        $bar.Rect = $space
        $null = [Native]::SHAppBarMessage(3, [ref]$bar)     # reserve that space
        Wait-Until { (Get-Floor) -eq $floor - 150 } 5 "Test setup failed: the floor is at $(Get-Floor), not raised."
        $process.Refresh()
        Wait-Until { (Get-WindowRect $process).Bottom -eq $floor - 150 } 3 'The floor rose, but the pet did not follow.'

        $null = [Native]::SHAppBarMessage(1, [ref]$bar)     # remove
        $moves = [Native]::Watch($window, 1000, 5000)
        $feet = (Get-WindowRect $process).Bottom
        Assert ((Get-Floor) -eq $floor) "Test setup failed: the floor is at $(Get-Floor), not back at $floor."
        Assert ($feet -eq $floor) "The floor went back to $floor, but its feet are at $feet."
        Assert ($moves.Count -ge 10) "It jumped down in $($moves.Count) moves. It should have fallen."
        Write-Host 'Floor   it follows the taskbar up, and falls when the taskbar goes back down'
        if ($Screenshot) { $null = Save-Desktop $Screenshot }
        Write-Host "Passed  $Path"
    }
    finally {
        if (-not $process.HasExited) { $process.Kill() }
    }
}

# Where our icon is on the screen, or nothing if there is no icon.
function Get-IconRect($Window) {
    $id = New-Object Native+IconId
    $id.Size = [System.Runtime.InteropServices.Marshal]::SizeOf([type][Native+IconId])
    $id.Window = $Window
    $id.Id = 1
    $rect = New-Object Native+Rect
    if ([Native]::Shell_NotifyIconGetRect([ref]$id, [ref]$rect) -eq 0) { $rect }
}

# New icons start out hidden behind the arrow. Pin ours, so that there is
# something to click.
function Show-Icon {
    Wait-Until {
        $entry = Get-ChildItem 'HKCU:\Control Panel\NotifyIconSettings' -ErrorAction SilentlyContinue |
            Where-Object { (Get-ItemProperty $_.PSPath).ExecutablePath -like '*raxcoon.exe' }
        if ($entry) { Set-ItemProperty -LiteralPath $entry.PSPath -Name IsPromoted -Value 1 -Type DWord }
        $entry
    } 10 'Test setup failed: Windows has no settings entry for our icon.'
    Wait-Briefly 1500
}

function Test-MenuOpen {
    $menu = [Native]::FindWindow('#32768', [NullString]::Value)
    $menu -ne [IntPtr]::Zero -and [Native]::IsWindowVisible($menu)
}

function Open-Menu($Window) {
    $rect = Get-IconRect $Window
    Click-At ([int](($rect.Left + $rect.Right) / 2)) ([int](($rect.Top + $rect.Bottom) / 2)) -Right
    Wait-Until { Test-MenuOpen } 5 'Right-clicking the icon did not open a menu.'
}

function Test-Tray($Path) {
    $process = Start-Pet $Path
    try {
        $window = [Native]::FindWindow('RaxcoonTray', [NullString]::Value)
        Assert ($window -ne [IntPtr]::Zero) 'The hidden tray window does not exist.'
        Assert (-not [Native]::IsWindowVisible($window)) 'The hidden tray window is visible.'
        Assert (Get-IconRect $window) 'There is no icon near the clock.'

        Show-Icon
        Open-Menu $window
        Assert ([Native]::GetForegroundWindow() -eq $window) 'The menu opened without focus, so it would not close properly.'
        if ($Screenshot) { $null = Save-Desktop $Screenshot }
        Click-At 500 400
        Wait-Until { -not (Test-MenuOpen) } 3 'The menu stayed open after a click elsewhere.'
        Assert (-not $process.HasExited) 'Closing the menu ended the program.'
        Write-Host 'Menu    opens from the icon, and closes on a click elsewhere'

        $second = Start-Process $Path -PassThru
        $null = $second.Handle
        Assert ($second.WaitForExit(5000)) 'A second copy kept running.'
        Assert ($second.ExitCode -eq 3) "The second copy exited with code $($second.ExitCode), expected 3."
        Assert (-not $process.HasExited) 'Starting a second copy ended the first.'
        Write-Host 'Copies  a second one leaves at once, and the first stays'

        Get-Process explorer | Stop-Process -Force
        Wait-Until { -not (Get-IconRect $window) } 10 'Test setup failed: the taskbar did not go away.'
        Wait-Briefly 2000
        if (-not (Get-Process explorer -ErrorAction SilentlyContinue)) { Start-Process explorer.exe }
        Wait-Until { Get-IconRect $window } 30 'The icon did not come back after the taskbar restarted.'
        Assert (-not $process.HasExited) 'It did not survive a taskbar restart.'
        Write-Host 'Taskbar the icon comes back after a crash'
        Wait-Briefly 2000

        Open-Menu $window
        [System.Windows.Forms.SendKeys]::SendWait('{DOWN}{ENTER}')
        Assert ($process.WaitForExit(5000)) 'Still running 5 seconds after choosing Quit.'
        Assert ($process.ExitCode -eq 0) "Exit code was $($process.ExitCode), expected 0."
        Assert (-not (Get-IconRect $window)) 'The icon stayed behind after Quit.'
        Write-Host 'Quit    works, and leaves no process and no icon'
        Write-Host "Passed  $Path"
    }
    catch {
        if ($Screenshot) { $null = Save-Desktop $Screenshot }
        throw
    }
    finally {
        if (-not $process.HasExited) { $process.Kill() }
    }
}

function Test-Stays($Path) {
    $process = Start-Pet $Path
    try {
        $window = [Native]::FindWindow('RaxcoonTray', [NullString]::Value)
        Show-Icon
        Open-Menu $window
        Wait-Briefly 20000
        Assert (-not $process.HasExited) "It ended with code $($process.ExitCode) while its menu was open."
        Assert (Test-MenuOpen) 'The menu closed by itself.'
        [System.Windows.Forms.SendKeys]::SendWait('{ESC}')
        Wait-Until { -not (Test-MenuOpen) } 3 'Escape did not close the menu.'

        while (((Get-Date) - $process.StartTime).TotalSeconds -lt 70) {
            Assert (-not $process.HasExited) "It ended by itself with code $($process.ExitCode)."
            Wait-Briefly 500
        }
        $process.Refresh()
        Assert $process.Responding 'It stopped responding.'
        $busy = $process.TotalProcessorTime.TotalMilliseconds
        Write-Host "Passed  still here after 70 seconds, having used $busy ms of processor time: $Path"
    }
    finally {
        if (-not $process.HasExited) { $process.Kill() }
    }
}

# Freezes the main thread, which is the worst case: neither the raccoon nor Quit
# can react, so only the watchdog can end the program.
function Test-Frozen($Path) {
    $process = Start-Pet $Path
    try {
        $id = [Native]::GetWindowThreadProcessId($process.MainWindowHandle, [IntPtr]::Zero)
        $thread = [Native]::OpenThread(2, $false, $id)      # 2 = may suspend
        Assert ($thread -ne [IntPtr]::Zero) 'Test setup failed: could not open the main thread.'
        Assert ([Native]::SuspendThread($thread) -eq 0) 'Test setup failed: could not freeze the main thread.'
        $frozen = Get-Date
        Assert (-not $process.Responding) 'Test setup failed: it is not frozen.'

        # At most 5 seconds until the watchdog looks, plus 10 seconds of patience.
        Assert ($process.WaitForExit(30000)) 'Still running 30 seconds after freezing. The watchdog does not work.'
        $seconds = [Math]::Round(($process.ExitTime - $frozen).TotalSeconds, 1)
        Assert ($process.ExitCode -eq 2) "Exit code was $($process.ExitCode), expected 2."
        Assert ($seconds -ge 10 -and $seconds -le 17) "It ended after $seconds seconds, expected 10 to 15."
        Write-Host "Passed  frozen, and the watchdog ended it after $seconds seconds: $Path"
    }
    finally {
        if (-not $process.HasExited) { $process.Kill() }
    }
}

switch ($Check) {
    'Behaviour' { Test-Behaviour $Exe }
    'Gravity' { Test-Gravity $Exe }
    'Tray' { Test-Tray $Exe }
    'Stays' { Test-Stays $Exe }
    'Frozen' { Test-Frozen $Exe }
}
