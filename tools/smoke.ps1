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
    Windows        lands on a window, rides on it, and falls when it goes.
                   Minimises every other window, so only on GitHub
    Box            arrives when no window is open, can be dragged, and leaves.
                   Minimises every other window too, so only on GitHub
    Poses          watches it fall, land, blink, glance and sit, and compares
                   every picture on the screen with the drawings. Minimises
                   every other window too, so only on GitHub
    Win            plays a round of the game with the mouse, and must win.
                   Minimises every other window too, so only on GitHub
    Lose           plays a round by doing nothing, and must lose after exactly
                   a minute. The same goes for this one
    Nights         wins the first two nights, sees a box fall apart in the
                   second, and shakes windows in the third. The same again
    Portals        clicks its way through the first three nights, and wins the
                   fourth with nothing but the two holes. The same again
    Touch          waits for its first dream of a doughnut, strokes it, opens
                   the menu on it, and clicks the dream to play. The same again
    Flood          begins in the fifth night, thanks to a save file made by hand.
                   Watches the water, clicks through it, sees the raccoon swim and
                   lose a wet doughnut, and wins by fishing it out with a window.
                   The same again
    Save           wins a round, ends the program the hard way, and starts it
                   again. It must remember everything, write only one file, and
                   ignore a broken one. The same again
    Carry          picks the raccoon up, puts it on the middle one of three
                   windows that stand like steps, and watches it visit the other
                   two. The left one leaves no room to stand up. The same again
    Tray           icon, menu, Quit, second copies and a taskbar crash.
                   Changes a taskbar setting and restarts the taskbar, so it
                   only ever runs on GitHub
    Stays          leaves it alone for over two minutes, 20 seconds of that with
                   the menu open. The watchdog must not end a healthy raccoon.
                   It must fall asleep after two minutes, and wake up to play.
                   Changes a taskbar setting too, so only on GitHub
    Frozen         freezes the main thread. The watchdog must end the program
#>
param(
    [Parameter(Mandatory)][string]$Exe,
    [Parameter(Mandatory)][ValidateSet('Behaviour', 'Gravity', 'Windows', 'Box', 'Poses', 'Win', 'Lose', 'Nights', 'Portals', 'Flood', 'Save', 'Touch', 'Carry', 'Tray', 'Stays', 'Frozen')][string]$Check,
    [string]$Screenshot,
    [switch]$OnThisPc
)

$ErrorActionPreference = 'Stop'

if (-not $env:GITHUB_ACTIONS -and -not $OnThisPc) {
    throw 'This starts the program. Run it in a virtual machine, or pass -OnThisPc if you mean it.'
}
if (-not $env:GITHUB_ACTIONS -and $Check -notin 'Behaviour', 'Frozen') {
    throw "The $Check check changes desktop settings, so it never runs outside GitHub."
}

Add-Type -AssemblyName System.Drawing, System.Windows.Forms
Add-Type -ReferencedAssemblies System.Drawing @'
using System;
using System.Runtime.InteropServices;
public static class Native {
    [StructLayout(LayoutKind.Sequential)] public struct Rect { public int Left, Top, Right, Bottom; }
    [DllImport("user32.dll")] public static extern IntPtr GetForegroundWindow();
    [DllImport("user32.dll")] static extern IntPtr WindowFromPoint(Point point);
    [StructLayout(LayoutKind.Sequential)] struct Point { public int X, Y; }
    [DllImport("user32.dll")] public static extern int GetGuiResources(IntPtr process, int kind);
    public static IntPtr At(int x, int y) { return WindowFromPoint(new Point { X = x, Y = y }); }
    // Windows lists its windows from front to back.
    public static bool InFront(IntPtr window, IntPtr other) {
        IntPtr first = IntPtr.Zero;
        EnumWindows((each, extra) => { if (each == window || each == other) { first = each; return false; } return true; }, IntPtr.Zero);
        return first == window;
    }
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

    [DllImport("user32.dll")] static extern int GetWindowLong(IntPtr window, int what);
    [DllImport("user32.dll")] static extern bool ShowWindow(IntPtr window, int how);
    [DllImport("user32.dll")] static extern bool SetWindowPos(IntPtr window, IntPtr after, int x, int y, int width, int height, uint flags);
    [DllImport("dwmapi.dll")] static extern int DwmGetWindowAttribute(IntPtr window, int what, out Rect rect, int size);
    [DllImport("dwmapi.dll")] static extern int DwmGetWindowAttribute(IntPtr window, int what, out int value, int size);
    delegate bool Each(IntPtr window, IntPtr extra);
    [DllImport("user32.dll")] static extern bool EnumWindows(Each each, IntPtr extra);

    // Where the visible part of a window is, without its invisible border.
    public static Rect Visible(IntPtr window) {
        Rect rect;
        DwmGetWindowAttribute(window, 9, out rect, 16);
        return rect;
    }

    [DllImport("kernel32.dll")] static extern IntPtr GetCurrentThread();
    [DllImport("kernel32.dll")] static extern bool QueryThreadCycleTime(IntPtr thread, out ulong cycles);
    [DllImport("kernel32.dll")] static extern bool QueryProcessCycleTime(IntPtr process, out ulong cycles);
    static double cyclesPerMs;

    // Processor time used so far, in milliseconds. The usual counter only looks
    // 64 times per second at who is busy, and misses anything shorter. This
    // counts every cycle.
    public static double Busy(IntPtr process) {
        ulong before, after;
        if (cyclesPerMs == 0) {
            QueryThreadCycleTime(GetCurrentThread(), out before);
            var clock = System.Diagnostics.Stopwatch.StartNew();
            while (clock.ElapsedMilliseconds < 200) { }
            QueryThreadCycleTime(GetCurrentThread(), out after);
            cyclesPerMs = (after - before) / clock.Elapsed.TotalMilliseconds;
        }
        QueryProcessCycleTime(process, out after);
        return after / cyclesPerMs;
    }

    [DllImport("user32.dll", CharSet = CharSet.Unicode)] static extern int GetClassName(IntPtr window, System.Text.StringBuilder name, int size);
    [DllImport("user32.dll")] static extern uint GetWindowThreadProcessId(IntPtr window, out uint process);

    // Minimises every ordinary window, or hides those that refuse. Returns a
    // description of each.
    public static string[] ClearDesktop(bool hide) {
        var found = new System.Collections.Generic.List<string>();
        EnumWindows((window, extra) => {
            int cloaked;
            DwmGetWindowAttribute(window, 14, out cloaked, 4);
            int style = GetWindowLong(window, -16);
            bool shown = IsWindowVisible(window) && (style & 0x20000000) == 0 && cloaked == 0;
            if (shown && (GetWindowLong(window, -20) & 0xA0) == 0) {
                var name = new System.Text.StringBuilder(100);
                GetClassName(window, name, 100);
                uint id;
                GetWindowThreadProcessId(window, out id);
                Rect at = Visible(window);
                found.Add(String.Format("{0} of {1}, {2}x{3} at {4},{5}", name, System.Diagnostics.Process.GetProcessById((int)id).ProcessName,
                    at.Right - at.Left, at.Bottom - at.Top, at.Left, at.Top));
                ShowWindow(window, hide ? 0 : 6);
            }
            return true;
        }, IntPtr.Zero);
        return found.ToArray();
    }

    // Moves a window in small steps, the way a hand would. Returns how many
    // milliseconds the pet needed to catch up after each step.
    public static double[] Drag(IntPtr window, IntPtr pet, int stepX, int stepY, int steps) {
        Rect start, petStart;
        GetWindowRect(window, out start);
        GetWindowRect(pet, out petStart);
        var took = new double[steps];
        for (int i = 1; i <= steps; i++) {
            SetWindowPos(window, IntPtr.Zero, start.Left + stepX * i, start.Top + stepY * i, 0, 0, 0x15);
            var clock = System.Diagnostics.Stopwatch.StartNew();
            bool there = false;
            while (clock.ElapsedMilliseconds < 200 && !(there && clock.ElapsedMilliseconds >= 16)) {
                Message ignored;
                PeekMessage(out ignored, IntPtr.Zero, 0, 0, 0);
                Rect rect;
                GetWindowRect(pet, out rect);
                if (!there && rect.Left == Math.Max(0, petStart.Left + stepX * i) && rect.Top == petStart.Top + stepY * i) {
                    there = true;
                    took[i - 1] = clock.Elapsed.TotalMilliseconds;
                }
            }
            if (!there) took[i - 1] = 200;
        }
        return took;
    }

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

    // A drawing, 32 by 32. Colours holds one number per pixel, 0 for see-through.
    public class Drawing { public string Name, Hat; public int[] Colours; }

    // What the pet looked like from some moment on. Name is "?" if it matched no
    // drawing.
    // Settled is where the feet were the last time we saw this picture, and Late
    // is how many seconds after the first time they got there.
    public class Sight { public double Time, Late; public string Name, Hat; public bool Left; public int X, Feet, Settled; public System.Drawing.Bitmap Picture; }

    // Which drawing is on the screen where the pet is?
    public static Sight Look(IntPtr pet, Drawing[] drawings) {
        const int around = 48;
        const int size = 64 + 2 * around;
        Rect before, after;
        GetWindowRect(pet, out before);
        var image = new System.Drawing.Bitmap(size, size);
        using (var g = System.Drawing.Graphics.FromImage(image))
            g.CopyFromScreen(before.Left - around, before.Top - around, 0, 0, image.Size);
        // It may have moved while we looked, so it is somewhere between these two.
        GetWindowRect(pet, out after);
        var bits = image.LockBits(new System.Drawing.Rectangle(0, 0, size, size), System.Drawing.Imaging.ImageLockMode.ReadOnly, System.Drawing.Imaging.PixelFormat.Format32bppArgb);
        var pixels = new int[size * size];
        Marshal.Copy(bits.Scan0, pixels, 0, pixels.Length);
        image.UnlockBits(bits);
        int firstX = Math.Max(-around, Math.Min(0, after.Left - before.Left) - 4), lastX = Math.Min(around, Math.Max(0, after.Left - before.Left) + 4);
        int firstY = Math.Max(-around, Math.Min(0, after.Top - before.Top) - 32), lastY = Math.Min(around, Math.Max(0, after.Top - before.Top) + 4);
        foreach (var drawing in drawings)
            for (int left = 0; left < 2; left++)
                for (int y = firstY; y <= lastY; y++)
                    for (int x = firstX; x <= lastX; x++)
                        if (Matches(pixels, size, around + x, around + y, drawing.Colours, left == 1)) {
                            var area = new System.Drawing.Rectangle(around + x, around + y, 64, 64);
                            var sight = new Sight { Name = drawing.Name, Hat = drawing.Hat, Left = left == 1, X = before.Left + x, Feet = before.Top + y + 64, Picture = image.Clone(area, image.PixelFormat) };
                            image.Dispose();
                            return sight;
                        }
        return new Sight { Name = "?", X = after.Left, Feet = after.Bottom, Picture = image };
    }

    static bool Matches(int[] pixels, int size, int left, int top, int[] colours, bool mirrored) {
        for (int row = 31; row >= 0; row--)
            for (int column = 0; column < 32; column++) {
                int colour = colours[row * 32 + column];
                if (colour == 0) continue;
                int at = (top + 2 * row) * size + left + 2 * (mirrored ? 31 - column : column);
                if (pixels[at] != colour || pixels[at + 1] != colour || pixels[at + size] != colour || pixels[at + size + 1] != colour) return false;
            }
        return true;
    }

    // Keeps looking, and writes down every change of picture.
    public static Sight[] Film(IntPtr pet, Drawing[] drawings, int ms) {
        var seen = new System.Collections.Generic.List<Sight>();
        var clock = System.Diagnostics.Stopwatch.StartNew();
        while (clock.ElapsedMilliseconds < ms) {
            Message ignored;
            PeekMessage(out ignored, IntPtr.Zero, 0, 0, 0);
            var sight = Look(pet, drawings);
            sight.Time = clock.Elapsed.TotalSeconds;
            var last = seen.Count > 0 ? seen[seen.Count - 1] : null;
            if (last == null || last.Name != sight.Name || last.Left != sight.Left) { sight.Settled = sight.Feet; seen.Add(sight); }
            else {
                if (last.Settled != sight.Feet) { last.Settled = sight.Feet; last.Late = sight.Time - last.Time; }
                sight.Picture.Dispose();
            }
            System.Threading.Thread.Sleep(1);
        }
        return seen.ToArray();
    }

    [DllImport("kernel32.dll", CharSet = CharSet.Unicode)] static extern IntPtr LoadLibraryEx(string path, IntPtr nothing, uint flags);
    [DllImport("kernel32.dll")] static extern bool FreeLibrary(IntPtr module);
    [DllImport("kernel32.dll", CharSet = CharSet.Unicode)] static extern IntPtr FindResource(IntPtr module, IntPtr number, string type);
    [DllImport("kernel32.dll")] static extern uint SizeofResource(IntPtr module, IntPtr resource);
    [DllImport("kernel32.dll")] static extern IntPtr LoadResource(IntPtr module, IntPtr resource);
    [DllImport("kernel32.dll")] static extern bool ReadProcessMemory(IntPtr process, IntPtr from, byte[] to, IntPtr size, IntPtr read);
    [DllImport("user32.dll")] static extern IntPtr SendMessage(IntPtr window, uint message, IntPtr w, IntPtr l);
    [DllImport("user32.dll")] static extern uint GetMenuState(IntPtr menu, uint position, uint flags);

    // Reads a recording out of an .exe without running it.
    public static byte[] Recording(string exe, int number) {
        IntPtr module = LoadLibraryEx(exe, IntPtr.Zero, 2);
        IntPtr resource = FindResource(module, (IntPtr)number, "WAVE");
        if (resource == IntPtr.Zero) return null;
        var bytes = new byte[SizeofResource(module, resource)];
        Marshal.Copy(LoadResource(module, resource), bytes, 0, bytes.Length);
        FreeLibrary(module);
        return bytes;
    }

    public static byte[] Memory(IntPtr process, long address, int size) {
        var bytes = new byte[size];
        return ReadProcessMemory(process, (IntPtr)address, bytes, (IntPtr)size, IntPtr.Zero) ? bytes : null;
    }

    // Is there a check mark on this line of the open menu? 0 is the first line.
    public static bool Checked(int line) {
        IntPtr menu = SendMessage(FindWindow("#32768", null), 0x1E1, IntPtr.Zero, IntPtr.Zero);
        return (GetMenuState(menu, (uint)line, 0x400) & 8) != 0;
    }

    [DllImport("user32.dll", CharSet = CharSet.Unicode)] static extern int GetMenuString(IntPtr menu, uint line, System.Text.StringBuilder text, int size, uint flags);
    public static string MenuText(int line) {
        IntPtr menu = SendMessage(FindWindow("#32768", null), 0x1E1, IntPtr.Zero, IntPtr.Zero);
        var text = new System.Text.StringBuilder(100);
        GetMenuString(menu, (uint)line, text, text.Capacity, 0x400);
        return text.ToString();
    }

    [StructLayout(LayoutKind.Sequential, Pack = 1)] struct AcmHeader {
        public uint Size, Status; public IntPtr User; public IntPtr From; public uint FromSize, FromUsed; public IntPtr FromUser;
        public IntPtr To; public uint ToSize, ToUsed; public IntPtr ToUser;
        [MarshalAs(UnmanagedType.ByValArray, SizeConst = 15)] public uint[] Reserved;
    }
    [DllImport("msacm32.dll")] static extern int acmStreamOpen(out IntPtr stream, IntPtr driver, byte[] from, byte[] to, IntPtr filter, IntPtr callback, IntPtr instance, uint flags);
    [DllImport("msacm32.dll")] static extern int acmStreamPrepareHeader(IntPtr stream, ref AcmHeader header, uint flags);
    [DllImport("msacm32.dll")] static extern int acmStreamConvert(IntPtr stream, ref AcmHeader header, uint flags);
    [DllImport("msacm32.dll")] static extern int acmStreamUnprepareHeader(IntPtr stream, ref AcmHeader header, uint flags);
    [DllImport("msacm32.dll")] static extern int acmStreamClose(IntPtr stream, uint flags);

    // Lets Windows unpack a .wav file, the way it does before playing it, and
    // returns the samples. This needs no loudspeaker.
    public static short[] Unpack(byte[] wav) {
        byte[] format = null, packed = null;
        for (int at = 12; at + 8 <= wav.Length; ) {
            string name = System.Text.Encoding.ASCII.GetString(wav, at, 4);
            int size = BitConverter.ToInt32(wav, at + 4);
            var part = new byte[size];
            Array.Copy(wav, at + 8, part, 0, size);
            if (name == "fmt ") format = part;
            if (name == "data") packed = part;
            at += 8 + size + size % 2;
        }
        int rate = BitConverter.ToInt32(format, 4);
        var plain = new byte[18];
        plain[0] = 1; plain[2] = 1; plain[12] = 2; plain[14] = 16;
        BitConverter.GetBytes(rate).CopyTo(plain, 4);
        BitConverter.GetBytes(rate * 2).CopyTo(plain, 8);
        IntPtr stream;
        int error = acmStreamOpen(out stream, IntPtr.Zero, format, plain, IntPtr.Zero, IntPtr.Zero, IntPtr.Zero, 4);
        if (error != 0) throw new Exception("Windows cannot unpack this kind of sound. Error " + error);
        var header = new AcmHeader { FromSize = (uint)packed.Length, ToSize = (uint)packed.Length * 8, Reserved = new uint[15] };
        header.Size = (uint)Marshal.SizeOf(typeof(AcmHeader));
        header.From = Marshal.AllocHGlobal(packed.Length);
        header.To = Marshal.AllocHGlobal(packed.Length * 8);
        Marshal.Copy(packed, 0, header.From, packed.Length);
        error = acmStreamPrepareHeader(stream, ref header, 0);
        if (error == 0) error = acmStreamConvert(stream, ref header, 0);
        if (error != 0) throw new Exception("Unpacking failed. Error " + error);
        var samples = new short[header.ToUsed / 2];
        Marshal.Copy(header.To, samples, 0, samples.Length);
        acmStreamUnprepareHeader(stream, ref header, 0);
        acmStreamClose(stream, 0);
        Marshal.FreeHGlobal(header.From);
        Marshal.FreeHGlobal(header.To);
        return samples;
    }
}
'@

function Assert($Condition, $Problem) {
    if ($Condition) { return }
    # Keep a picture of this very moment. The clean-up afterwards ends the raccoon.
    if ($Screenshot) { $null = Save-Desktop ($Screenshot -replace '\.png$', '-failure.png') }
    throw $Problem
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
    $process = Start-Process $Path -PassThru -WorkingDirectory (Split-Path $Path)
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

# ---- Listening ----

# The numbers in src\pet.inc.
$recordings = @{ 3 = 'nap'; 4 = 'fall'; 5 = 'box'; 7 = 'hop'; 8 = 'grab'; 9 = 'yay'; 10 = 'aww'; 11 = 'play' }
$homeMade = @{ 1 = 'step1'; 2 = 'step2'; 6 = 'land'; 12 = 'splash' }

# These machines have no loudspeakers. So build.ps1 -Test makes another raccoon,
# with a winmm.dll that writes down what it should play. See tests\ears.asm.
function Get-ListeningCopy($Path) {
    $folder = Join-Path (Split-Path $Path) 'ears'
    Remove-Item (Join-Path $folder 'heard.bin') -ErrorAction SilentlyContinue
    Join-Path $folder 'raxcoon.exe'
}

# The real raccoon must not fall for that. Put the same winmm.dll next to it.
function Assert-IgnoresStrangers($Path) {
    $folder = Join-Path $env:TEMP "raxcoon-stranger-$PID"
    $null = New-Item -ItemType Directory $folder
    Copy-Item $Path, (Join-Path (Split-Path $Path) 'ears\winmm.dll') $folder
    $process = Start-Pet (Join-Path $folder 'raxcoon.exe')
    try {
        Wait-Briefly 2000
        $process.Refresh()
        $used = @($process.Modules | Where-Object { $_.ModuleName -eq 'winmm.dll' }).FileName
        Assert ($used -and $used -like "$env:SystemRoot\*") "It loaded this winmm.dll: $used."
        Assert (-not (Test-Path (Join-Path $folder 'heard.bin'))) 'It used the winmm.dll from its own folder.'
        Write-Host 'Safe    it ignores a strange winmm.dll in its own folder'
    }
    finally {
        if (-not $process.HasExited) { $process.Kill() }
    }
}

# Everything it wanted to play so far. Time is in seconds, on the same clock as
# Get-Now.
function Get-Records($Path) {
    $file = Join-Path (Split-Path $Path) 'heard.bin'
    if (-not (Test-Path $file)) { return }
    $stream = [IO.File]::Open($file, 'Open', 'Read', 'ReadWrite')
    $bytes = New-Object byte[] $stream.Length
    $null = $stream.Read($bytes, 0, $bytes.Length)
    $stream.Close()
    for ($at = 0; $at + 24 -le $bytes.Length; $at += 24) {
        $what = [int][BitConverter]::ToInt64($bytes, $at + 8)
        [pscustomobject]@{
            Time = [BitConverter]::ToInt64($bytes, $at) / [Diagnostics.Stopwatch]::Frequency
            Name = if ($what -ge 256) { 'stop' } elseif ($what -eq 0) { 'silence' } else { "$($recordings[$what])$($homeMade[$what])" }
            Address = [BitConverter]::ToInt64($bytes, $at + 16)
        }
    }
}
function Get-Heard($Path) { Get-Records $Path | Where-Object { $_.Name -notin 'silence', 'stop' } }
# Is it playing silence, to keep wireless headphones awake?
function Test-Awake($Path) { @(Get-Records $Path | Where-Object { $_.Name -in 'silence', 'stop' })[-1].Name -eq 'silence' }

function Get-Now { [Diagnostics.Stopwatch]::GetTimestamp() / [Diagnostics.Stopwatch]::Frequency }

# Its steps should be left, right, left, right, 16 pictures of a 60th apart.
function Assert-Steps($Heard) {
    $steps = @($Heard | Where-Object { $_.Name -like 'step?' })
    Assert ($steps.Count -ge 4) "It made only $($steps.Count) steps that we could hear."
    $gaps = @(for ($i = 1; $i -lt $steps.Count; $i++) { if ($steps[$i].Name -ne $steps[$i - 1].Name) { $steps[$i].Time - $steps[$i - 1].Time } })
    $middle = [Math]::Round(($gaps | Sort-Object)[[Math]::Floor($gaps.Count / 2)], 3)
    Assert ($middle -ge 0.25 -and $middle -le 0.285) "Its steps are $middle seconds apart, expected 0.267."
    "$($steps.Count) steps, $middle seconds apart"
}

# The recordings in the .exe must be the ones in the sounds folder, and Windows
# must be able to unpack them.
function Assert-Recordings($Path) {
    $folder = Join-Path (Split-Path $PSScriptRoot) 'sounds'
    foreach ($number in $recordings.Keys) {
        $name = $recordings[$number]
        $stored = [Native]::Recording($Path, $number)
        Assert $stored "The .exe has no recording number $number."
        $file = [IO.File]::ReadAllBytes((Join-Path $folder "$name.wav"))
        Assert ([Convert]::ToBase64String($stored) -eq [Convert]::ToBase64String($file)) "Recording $number is not $name.wav."
        $samples = [Native]::Unpack($stored)
        $loudest = ($samples | Measure-Object -Maximum).Maximum
        Assert ($samples.Count -gt 2000 -and $loudest -gt 1000) "Unpacking $name.wav gave $($samples.Count) samples, the loudest $loudest."
    }
    Write-Host "Records all $($recordings.Count) of them are in the .exe, and Windows can unpack them"
}

function Get-Pet { [Native]::FindWindow('Raxcoon', [NullString]::Value) }
function Get-Box { [Native]::FindWindow('RaxcoonBox', [NullString]::Value) }
function Get-Snack { [Native]::FindWindow('RaxcoonSnack', [NullString]::Value) }
function Get-Bin { [Native]::FindWindow('RaxcoonBin', [NullString]::Value) }

function Get-Stash { [Native]::FindWindow('RaxcoonStash', [NullString]::Value) }
function Get-Sea { [Native]::FindWindow('RaxcoonSea', [NullString]::Value) }
function Get-Portal($Number) { [Native]::FindWindow("RaxcoonPortal$Number", [NullString]::Value) }

function Get-RectOf($Window) {
    $rect = New-Object Native+Rect
    $null = [Native]::GetWindowRect($Window, [ref]$rect)
    $rect
}
function Get-PetRect { Get-RectOf (Get-Pet) }
function Get-BoxRect { Get-RectOf (Get-Box) }

function Clear-Desktop {
    $null = [Native]::ClearDesktop($false)
    Wait-Briefly 1000
    [Native]::ClearDesktop($true) | ForEach-Object { Write-Host "Setup   hid a window that would not minimise: $_" }
    Wait-Briefly 300
    # Tooltips of the taskbar come and go as they please, so ask more than once,
    # and keep the mouse away from them.
    $null = [Native]::SetCursorPos(500, 100)
    for ($try = 1; $try -le 10; $try++) {
        $left = [Native]::ClearDesktop($true)
        if ($left.Count -eq 0) { return }
        Wait-Briefly 500
    }
    throw "Test setup failed: these windows would not go away: $($left -join '; ')"
}

# An ordinary window in front of all others, standing in for one of the user's.
function New-StandIn($Left, $Top, $Width, $Height) {
    $form = New-Object System.Windows.Forms.Form
    $form.Text = 'Stand-in for Notepad'
    $form.StartPosition = 'Manual'
    $form.SetBounds($Left, $Top, $Width, $Height)
    $form.BackColor = [System.Drawing.Color]::White
    $form.Show()
    $form.TopMost = $true       # on and off again brings it to the front
    $form.TopMost = $false
    Wait-Briefly 400            # Windows animates it
    $form
}

# The same, but the part of it that you can see has its edges exactly here.
function New-ExactStandIn($Left, $Top, $Right, $Bottom) {
    $form = New-StandIn $Left $Top ($Right - $Left) ($Bottom - $Top)
    $seen = [Native]::Visible($form.Handle)
    $form.SetBounds($form.Left + $Left - $seen.Left, $form.Top + $Top - $seen.Top, $form.Width + ($Right - $Left) - ($seen.Right - $seen.Left), $form.Height + ($Bottom - $Top) - ($seen.Bottom - $seen.Top))
    Wait-Briefly 200
    $seen = [Native]::Visible($form.Handle)
    Assert ($seen.Left -eq $Left -and $seen.Top -eq $Top -and $seen.Right -eq $Right) "Test setup failed: the window is at $($seen.Left),$($seen.Top) to $($seen.Right), and should be at $Left,$Top to $Right."
    $form
}

# The y position of the floor: the bottom of the space the taskbar leaves free.
function Get-Floor {
    $rect = New-Object Native+Rect
    $null = [Native]::SystemParametersInfo(0x30, 0, [ref]$rect, 0)      # read
    $rect.Bottom
}

# What a drawing should look like: for each letter, a colour name as Windows
# writes it. This reads the drawings itself and shares nothing with
# sprites.ps1, so a mistake there shows up here.
function Get-ExpectedLook($Name) {
    $folder = Join-Path (Split-Path $PSScriptRoot) 'sprites'
    $colours = New-Object 'System.Collections.Generic.Dictionary[char,string]'
    $colours.Add('.', 'ffffffff')       # see-through, with a white window behind
    foreach ($line in Get-Content (Join-Path $folder 'palette.txt') | Where-Object { $_ -notlike '#*' }) {
        $colours.Add($line[0], 'ff' + $line.Substring(2, 6).ToLower())
    }
    foreach ($row in Get-Content (Join-Path $folder "$Name.txt") | Where-Object { $_ -notlike '#*' }) {
        , @($row.ToCharArray() | ForEach-Object { $colours[$_] })
    }
}

# How many rows lower than usual its head is in some drawings. src\brain.asm knows
# this too, in pixels of the screen. Written down twice on purpose.
$headRows = @{ walk1 = -1; walk2 = -1; sit = 3; happy1 = 3; happy2 = 3; land = 8; sleep1 = 13; sleep2 = 13; crawl1 = 13; crawl2 = 13; swim1 = 2; swim2 = 3 }

# The letters of a drawing, all 1024 of them in one text.
function Read-Drawing($Name) {
    $letters = (Get-Content (Join-Path (Split-Path $PSScriptRoot) "sprites\$Name.txt") | Where-Object { $_ -notlike '#*' }) -join ''
    Assert ($letters.Length -eq 1024) "Test setup failed: $Name.txt has $($letters.Length) pixels."
    $letters.ToCharArray()
}

# Every drawing of the raccoon, for Look and Film above. With a hat on its head, if
# you name one. Those of a swimming raccoon only if you ask, and then only what is
# above the waves, because the water changes the colours of the rest.
function Get-Drawings($Hat, [switch]$Afloat) {
    $folder = Join-Path (Split-Path $PSScriptRoot) 'sprites'
    $colours = New-Object 'System.Collections.Generic.Dictionary[char,int]'
    $colours.Add('.', 0)
    foreach ($line in Get-Content (Join-Path $folder 'palette.txt') | Where-Object { $_ -notlike '#*' }) {
        $colours.Add($line[0], [Convert]::ToInt32('ff' + $line.Substring(2, 6), 16))
    }
    if ($Hat) { $felt = Read-Drawing $Hat }
    $names = 'idle', 'blink', 'glance', 'walk1', 'walk2', 'fall1', 'fall2', 'land', 'sit', 'sleep1', 'sleep2', 'happy1', 'happy2', 'held1', 'held2', 'crawl1', 'crawl2'
    if ($Afloat) { $names += 'swim1', 'swim2' }
    foreach ($name in $names) {
        $letters = Read-Drawing $name
        if ($Hat) {
            for ($at = 0; $at -lt 1024; $at++) {
                $to = $at + 32 * [int]$headRows[$name]
                if ($felt[$at] -ne '.' -and $to -ge 0 -and $to -lt 1024) { $letters[$to] = $felt[$at] }
            }
        }
        if ($name -like 'swim?') { for ($at = 12 * 32; $at -lt 1024; $at++) { $letters[$at] = [char]'.' } }
        $drawing = New-Object Native+Drawing
        $drawing.Name = $name
        $drawing.Hat = $Hat
        $drawing.Colours = foreach ($letter in $letters) { $colours[$letter] }
        $drawing
    }
}

# Does this window of ours look like this drawing, either way round? Only where the
# drawing has a colour.
# With -BehindPet, whatever the raccoon covers does not count.
function Test-Look($Window, $Name, [switch]$BehindPet) {
    if (-not [Native]::IsWindowVisible($Window)) { return $false }
    $rect = Get-RectOf $Window
    $pet = Get-PetRect
    $image = New-Object System.Drawing.Bitmap 64, 64
    [System.Drawing.Graphics]::FromImage($image).CopyFromScreen($rect.Left, $rect.Top, 0, 0, $image.Size)
    $rows = @(Get-ExpectedLook $Name)
    foreach ($mirror in 0, 31) {
        $same = $true
        $seen = 0
        for ($y = 0; $y -lt 32 -and $same; $y++) {
            for ($x = 0; $x -lt 32; $x++) {
                if ($rows[$y][$x] -eq 'ffffffff') { continue }
                $atX = ($x -bxor $mirror) * 2; $atY = $y * 2
                if ($BehindPet -and $rect.Left + $atX -ge $pet.Left -and $rect.Left + $atX -lt $pet.Right -and $rect.Top + $atY -ge $pet.Top) { continue }
                $seen++
                if ($image.GetPixel($atX, $atY).Name -ne $rows[$y][$x]) { $same = $false; break }
            }
        }
        if ($same -and $seen -ge 50) { return $true }
    }
    $false
}

# Puts pictures from Film next to each other, enlarged, in one file.
function Save-Strip($Sights, $Path) {
    $zoom = 3
    $strip = New-Object System.Drawing.Bitmap ([Math]::Max(1, $Sights.Count) * 64 * $zoom), (64 * $zoom)
    $graphics = [System.Drawing.Graphics]::FromImage($strip)
    $graphics.InterpolationMode = 'NearestNeighbor'
    $graphics.PixelOffsetMode = 'Half'
    for ($i = 0; $i -lt $Sights.Count; $i++) { $graphics.DrawImage($Sights[$i].Picture, $i * 64 * $zoom, 0, 64 * $zoom, 64 * $zoom) }
    $strip.Save($Path)
}

function Test-Behaviour($Path) {
    # A window for the pet to sit in front of. It goes from the top of the
    # screen to below the taskbar, so there is no edge to land on.
    $form = New-StandIn 120 0 420 ((Get-Floor) + 40)
    $script:clicksBelow = 0
    $form.Add_MouseDown({ $script:clicksBelow++ })
    $box = New-Object System.Windows.Forms.TextBox
    $box.Dock = 'Top'
    $form.Controls.Add($box)
    $process = $null

    try {
        $textbox = $box.PointToScreen([System.Drawing.Point]::new(50, 8))
        Click-At $textbox.X $textbox.Y
        Assert ([Native]::GetForegroundWindow() -eq $form.Handle) 'Test setup failed: the stand-in window has no focus.'

        $process = Start-Pet $Path
        Assert ($process.MainWindowTitle -eq 'Raxcoon') "Unexpected window title: '$($process.MainWindowTitle)'"
        Wait-Until { (Get-PetRect).Bottom -eq (Get-Floor) } 5 'It did not land on the taskbar.'
        Wait-Briefly 500            # it takes a moment to get over the landing
        Assert ([Native]::GetForegroundWindow() -eq $form.Handle) 'It took focus when it appeared or fell.'

        $awareness = -1
        $null = [Native]::GetProcessDpiAwareness($process.Handle, [ref]$awareness)
        Assert ($awareness -eq 2) "Windows may blur it: DPI awareness is $awareness, expected 2."

        $rect = Get-PetRect
        $width = $rect.Right - $rect.Left
        $height = $rect.Bottom - $rect.Top
        Assert ($width -eq 64 -and $height -eq 64) "It is $width x $height pixels, expected 64 x 64."

        $image = Save-Desktop $Screenshot
        $expected = @(Get-ExpectedLook 'idle')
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
        $before = [Native]::Busy($process.Handle)
        Wait-Briefly 3000
        $busy = [Math]::Round([Native]::Busy($process.Handle) - $before, 2)
        $process.Refresh()
        Assert (-not $process.HasExited) 'It closed by itself too early.'
        Assert $process.Responding 'It stopped responding.'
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
    Clear-Desktop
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
        # If it was wrong, was it wrong all the time, or did something hold it up?
        $pauses = @(for ($i = 1; $i -lt $points.Count; $i++) {
            $pause = 1000 * ($points[$i][0] - $points[$i - 1][0])
            if ($pause -gt 40) { '{0:N0} ms at {1:N0} pixels' -f $pause, ($points[$i - 1][1] * $points[$i - 1][1]) }
        })
        Write-Host "Pauses  $(if ($pauses) { $pauses -join ', ' } else { 'none' })"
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
        Wait-Until { (Get-PetRect).Bottom -eq $floor - 150 } 3 'The floor rose, but the pet did not follow.'

        $null = [Native]::SHAppBarMessage(1, [ref]$bar)     # remove
        $moves = [Native]::Watch($window, 1000, 5000)
        $feet = (Get-PetRect).Bottom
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

# Is the pet standing exactly on the visible top edge of this window?
function Test-On($Form) { (Get-PetRect).Bottom -eq [Native]::Visible($Form.Handle).Top }

function Test-Windows($Path) {
    Clear-Desktop
    $floor = Get-Floor
    $form = New-StandIn 150 400 400 200
    $process = Start-Pet $Path
    try {
        Wait-Until { Test-On $form } 5 "It is not on the window. Its feet are at $((Get-PetRect).Bottom), the window at $([Native]::Visible($form.Handle).Top)."
        $still = [Native]::Watch((Get-Pet), 1500, 3000)
        Assert ($still.Count -eq 1) "It moved $($still.Count - 1) times while standing on a window that did not move."
        if ($Screenshot) { $null = Save-Desktop $Screenshot }
        Write-Host 'Stands  exactly on the visible edge of a window, perfectly still'

        $before = [Native]::Busy($process.Handle)
        Wait-Briefly 10000
        $percent = [Math]::Round(([Native]::Busy($process.Handle) - $before) / 100, 2)
        Write-Host "Cost    $percent percent of one processor core while standing on a window"
        Assert ($percent -le 3) 'Too busy for something that only stands there.'

        $took = [Native]::Drag($form.Handle, (Get-Pet), 6, 0, 40)
        $took += [Native]::Drag($form.Handle, (Get-Pet), -4, -5, 40)
        $took = $took | Measure-Object -Average -Maximum
        $average = [Math]::Round($took.Average, 1)
        $worst = [Math]::Round($took.Maximum, 1)
        Wait-Briefly 200
        Assert (Test-On $form) 'It lost the window during a gentle drag.'
        $offset = (Get-PetRect).Left - $form.Left
        Assert ($offset -eq 50) "It slipped sideways on the window: from 50 to $offset."
        Write-Host "Rides   along with a drag, catching up after $average ms on average and $worst ms at worst"
        Assert ($average -le 20 -and $worst -le 100) 'It trails too far behind a gentle drag.'

        $null = [Native]::Drag($form.Handle, (Get-Pet), -10, 0, 38)
        Wait-Briefly 200
        Assert ((Get-PetRect).Left -eq 0) "It left the screen, or stopped early: it is at $((Get-PetRect).Left)."
        Assert (Test-On $form) 'It fell off at the side of the screen.'
        Write-Host 'Side    it stops at the side of the screen, and the window slides on below it'
    }
    finally {
        $form.Close()
        if (-not $process.HasExited) { $process.Kill() }
    }

    # The pet can only fall, so each of these needs a new one.
    $script:cover = $null
    $ways = [ordered]@{
        'closed' = { $form.Close() }
        'minimised' = { $form.WindowState = 'Minimized' }
        'maximised' = { $form.WindowState = 'Maximized' }
        'hidden' = { $form.Hide() }
        'pulled away' = { $form.Left += 400 }
        'covered' = { $script:cover = New-StandIn 150 300 400 200 }
    }
    foreach ($way in $ways.Keys) {
        $form = New-StandIn 150 400 400 200
        $process = Start-Pet $Path
        try {
            Wait-Until { Test-On $form } 5 "Test setup failed: it is not on the window, before it is $way."
            & $ways[$way]
            Wait-Until { (Get-PetRect).Bottom -eq $floor } 4 "The window was $way, but the pet did not fall to the floor. Its feet are at $((Get-PetRect).Bottom)."
        }
        finally {
            $form.Close()
            if ($script:cover) { $script:cover.Close(); $script:cover = $null }
            if (-not $process.HasExited) { $process.Kill() }
        }
    }
    Write-Host "Falls   when the window is $($ways.Keys -join ', ')"

    # An edge behind another window is not there. The front one reaches the top
    # of the screen, so it has no edge to land on either.
    $back = New-StandIn 150 400 400 200
    $front = New-StandIn 100 0 500 620
    $process = Start-Pet $Path
    try {
        $seen = [Native]::Watch((Get-Pet), 1500, 8000)
        Assert ((Get-PetRect).Bottom -eq $floor) "It stands at $((Get-PetRect).Bottom), on an edge that is hidden."
        Write-Host 'Hidden  edges behind another window are ignored'
        Write-Host "Passed  $Path"
    }
    finally {
        $back.Close(); $front.Close()
        if (-not $process.HasExited) { $process.Kill() }
    }
}

function Move-Mouse($FromX, $FromY, $ToX, $ToY, $Steps) {
    for ($i = 1; $i -le $Steps; $i++) {
        $null = [Native]::SetCursorPos($FromX + ($ToX - $FromX) * $i / $Steps, $FromY + ($ToY - $FromY) * $i / $Steps)
        Start-Sleep -Milliseconds 16
    }
    Wait-Briefly 200
}

function Test-OnBox { (Get-PetRect).Bottom -eq (Get-BoxRect).Top + 24 }

# Takes hold of one of our windows, at the first of these places where we can see it.
# The raccoon walks in front of things, and then we would click on the raccoon.
function Grab-Thing($Window, $Places, $Seconds = 4) {
    $clock = [Diagnostics.Stopwatch]::StartNew()
    while ($clock.Elapsed.TotalSeconds -lt $Seconds) {
        foreach ($place in $Places) {
            $rect = Get-RectOf $Window
            $x = $rect.Left + $place[0]; $y = $rect.Top + $place[1]
            if ([Native]::At($x, $y) -ne $Window) { continue }
            $null = [Native]::SetCursorPos($x, $y)
            Wait-Briefly 50
            if ([Native]::At($x, $y) -ne $Window) { continue }
            [Native]::mouse_event(2, 0, 0, 0, [UIntPtr]::Zero)
            Wait-Briefly 50
            return $place
        }
    }
    throw "For $Seconds seconds, there was nothing to take hold of. Is it gone, or behind the raccoon?"
}

# Takes the box and pushes it into the raccoon, a little above the floor, because
# no hand is steady enough to drag it along the taskbar. Keeps holding it.
function Push-Box($Seconds) {
    $hold = Grab-Thing (Get-Box) (32, 49), (10, 49), (54, 49)
    $clock = [Diagnostics.Stopwatch]::StartNew()
    while ($clock.Elapsed.TotalSeconds -lt $Seconds) {
        $null = [Native]::SetCursorPos((Get-PetRect).Left + $hold[0], (Get-Floor) - 64 - 10 + $hold[1])
        Start-Sleep -Milliseconds 10
        if (Test-OnBox) { return $true }
    }
    $false
}

function Test-Box($Path) {
    Clear-Desktop
    $floor = Get-Floor
    $boxTop = 24        # the drawing starts this far down
    $process = Start-Pet $Path
    try {
        Wait-Until { [Native]::IsWindowVisible((Get-Box)) } 5 'No window is open, but no box came.'
        Wait-Until { (Get-BoxRect).Bottom -eq $floor -and (Get-PetRect).Bottom -eq $floor } 5 'The box and the raccoon did not both land on the taskbar.'
        $box = Get-BoxRect
        Assert ($box.Left -ge (Get-PetRect).Right) 'The box came down on the raccoon.'
        $image = Save-Desktop
        $expected = @(Get-ExpectedLook 'box')
        for ($y = $boxTop; $y -lt 64; $y++) {
            for ($x = 0; $x -lt 64; $x++) {
                $colour = $image.GetPixel($box.Left + $x, $box.Top + $y).Name
                Assert ($colour -eq $expected[$y -shr 1][$x -shr 1]) "The box looks wrong at $x, ${y}: $colour."
            }
        }
        Write-Host 'Comes   when no window is open, and looks exactly like sprites\box.txt'

        # A real drag with the mouse, sideways into the raccoon and then up.
        $focus = [Native]::GetForegroundWindow()
        $startX = $box.Left + 32; $startY = $box.Bottom - 15
        $null = [Native]::SetCursorPos($startX, $startY)
        Wait-Briefly 100
        [Native]::mouse_event(2, 0, 0, 0, [UIntPtr]::Zero)
        Move-Mouse $startX $startY ($startX - 160) $startY 20
        Assert ((Get-BoxRect).Left -eq $box.Left - 160) "Dragging moved the box to $((Get-BoxRect).Left), expected $($box.Left - 160)."
        Assert ((Get-PetRect).Bottom -eq (Get-BoxRect).Top + $boxTop) 'The box was pushed into the raccoon, but it did not hop on.'
        Assert ((Get-PetRect).Left -eq (Get-BoxRect).Left) 'The raccoon is not on the middle of the box.'
        Write-Host 'Hops    onto the box when it is pushed into the raccoon'

        Move-Mouse ($startX - 160) $startY ($startX - 60) ($startY - 200) 40
        Assert ((Get-BoxRect).Bottom -eq $floor - 200) "The box should be 200 above the floor, but it is $($floor - (Get-BoxRect).Bottom)."
        Assert ((Get-PetRect).Bottom -eq (Get-BoxRect).Top + $boxTop) 'The raccoon fell off the box on the way up.'
        if ($Screenshot) { $null = Save-Desktop $Screenshot }
        $before = @(Get-Heard $Path).Count
        [Native]::mouse_event(4, 0, 0, 0, [UIntPtr]::Zero)
        Wait-Until { (Get-BoxRect).Bottom -eq $floor } 3 'The box hangs in the air after letting go.'
        Wait-Briefly 200
        $new = @(Get-Heard $Path | Select-Object -Skip $before)
        Assert (($new.Name -join ' ') -eq 'box') "The box came down from 200 pixels, and we heard this: '$($new.Name -join ' ')'."
        Assert ((Get-PetRect).Bottom -eq (Get-BoxRect).Top + $boxTop) 'The raccoon is not on the box after the ride down.'
        Assert ([Native]::GetForegroundWindow() -eq $focus) 'Dragging the box took focus.'
        Write-Host 'Lifts   the raccoon up and lets it down again, without taking focus'

        # Pull the box away in one go. It must come along quickly, or it feels
        # stuck, but not so quickly that the raccoon slips off.
        $box = Get-BoxRect
        $startX = $box.Left + 32; $startY = $box.Bottom - 15
        $null = [Native]::SetCursorPos($startX, $startY)
        Wait-Briefly 100
        [Native]::mouse_event(2, 0, 0, 0, [UIntPtr]::Zero)
        Wait-Briefly 100
        $null = [Native]::SetCursorPos($startX + 300, $startY)
        $clock = [Diagnostics.Stopwatch]::StartNew()
        Wait-Until { (Get-BoxRect).Left -eq $box.Left + 300 } 3 'The box did not come along.'
        $seconds = [Math]::Round($clock.Elapsed.TotalSeconds, 2)
        $before = @(Get-Heard $Path).Count
        [Native]::mouse_event(4, 0, 0, 0, [UIntPtr]::Zero)
        Wait-Briefly 200
        Assert ($seconds -le 0.35) "The box took $seconds seconds for 300 pixels, expected about 0.15."
        Assert ((Get-PetRect).Bottom -eq (Get-BoxRect).Top + $boxTop) 'The raccoon fell off.'
        Assert (@(Get-Heard $Path).Count -eq $before) 'The box made a noise, but it was on the floor already.'
        Write-Host "Quick   even with the raccoon on it: 300 pixels take $seconds seconds"

        # The box never leaves while the raccoon is on it, so start over.
        $process.Kill()
        $process.WaitForExit()
        $process = Start-Pet $Path
        Wait-Until { [Native]::IsWindowVisible((Get-Box)) } 5 'No box came the second time.'
        Wait-Until { (Get-BoxRect).Bottom -eq $floor } 5 'The box did not land the second time.'
        $form = New-StandIn 500 300 300 200
        Wait-Briefly 2000
        Assert ([Native]::IsWindowVisible((Get-Box))) 'The box left at once. Opening the Start menu for a moment would do that too.'
        Wait-Until { -not [Native]::IsWindowVisible((Get-Box)) } 8 'A window is open again, but the box stayed.'
        $form.Close()
        Wait-Until { [Native]::IsWindowVisible((Get-Box)) } 4 'The window closed, but the box did not come back.'
        Write-Host 'Leaves  a few seconds after a window opens, and comes back when it closes'

        $process.Refresh()
        Assert $process.Responding 'It stopped responding.'
        Write-Host "Passed  $Path"
    }
    catch {
        if ($Screenshot) { $null = Save-Desktop $Screenshot }
        throw
    }
    finally {
        [Native]::mouse_event(4, 0, 0, 0, [UIntPtr]::Zero)
        if (-not $process.HasExited) { $process.Kill() }
    }
}

# Reads the sign above the bin from the screen, dot by dot. The letters are
# written down here a second time on purpose, to catch mistakes in the program.
$letters = @{
    '111101101101111' = '0'; '010110010010111' = '1'; '111001111100111' = '2'; '111001111001111' = '3'
    '101101111001001' = '4'; '111100111001111' = '5'; '111100111101111' = '6'; '111001001010010' = '7'
    '111101111101111' = '8'; '111101111001111' = '9'; '010101111101101' = 'A'; '101101101111101' = 'W'
    '101101010010010' = 'Y'; '110101101101101' = 'N'; '001001010100100' = '/'
}
function Read-Sign {
    $rect = Get-RectOf (Get-Bin)
    $image = New-Object System.Drawing.Bitmap 64, 24
    [System.Drawing.Graphics]::FromImage($image).CopyFromScreen($rect.Left, $rect.Top, 0, 0, $image.Size)
    foreach ($count in 2, 3) {
        $word = ''
        for ($i = 0; $i -lt $count; $i++) {
            $dots = ''
            for ($dot = 0; $dot -lt 15; $dot++) {
                $x = 34 - 8 * $count + 16 * $i + 4 * ($dot % 3) + 2
                $y = 2 + 4 * [Math]::Floor($dot / 3) + 2
                $dots += if ($image.GetPixel($x, $y).Name -eq 'fff4f1ea') { '1' } else { '0' }
            }
            $word += if ($letters[$dots]) { $letters[$dots] } else { '?' }
        }
        if ($word -notlike '*`?*') { return $word }
    }
    $word
}

function Test-Poses($Path) {
    Clear-Desktop
    $floor = Get-Floor
    $drawings = @(Get-Drawings)
    $process = Start-Process $Path -PassThru -WorkingDirectory (Split-Path $Path)
    $null = $process.Handle
    $film = @()
    try {
        $clock = [Diagnostics.Stopwatch]::StartNew()
        while ((Get-Pet) -eq [IntPtr]::Zero) { Assert ($clock.ElapsedMilliseconds -lt 15000) 'No window appeared within 15 seconds.' }
        $began = Get-Now
        $film = @([Native]::Film((Get-Pet), $drawings, 11000))
        Write-Host "Saw     $(($film | ForEach-Object { '{0:N2} {1}' -f $_.Time, $_.Name }) -join ', ')"

        $landing = 0
        while ($landing -lt $film.Count -and $film[$landing].Name -ne 'land') { $landing++ }
        Assert ($landing -lt $film.Count - 1) 'It never showed its landing face.'
        $falling = @($film[0..($landing - 1)] | Where-Object { $_.Name -ne '?' })
        Assert ('fall1' -in $falling.Name -and 'fall2' -in $falling.Name) 'It does not wave its arms on the way down.'
        Assert (@($falling | Where-Object { $_.Name -notlike 'fall?' -or $_.Feet -gt $floor }).Count -eq 0) 'It looked wrong during the fall.'
        $squashed = [Math]::Round($film[$landing + 1].Time - $film[$landing].Time, 2)
        Assert ($squashed -ge 0.1 -and $squashed -le 0.35) "It lay flat for $squashed seconds, expected 0.2."
        Write-Host "Falls   with its arms out, and lies flat for $squashed seconds after landing"

        $heard = @(Get-Heard $Path | Where-Object { $_.Name -ne 'box' })
        Assert (($heard.Name -join ' ') -eq 'fall land') "It should squeak and then flop, but we heard: $($heard.Name -join ', ')."
        $late = [Math]::Round($heard[1].Time - $began - $film[$landing].Time, 3)
        Assert ([Math]::Abs($late) -le 0.1) "The flop came $late seconds after the picture."
        Write-Host "Heard   a squeak, and a flop within $([Math]::Abs($late)) seconds of the picture"

        # A single unknown picture is one we caught in the middle of a change.
        $resting = @($film[$landing..($film.Count - 1)])
        for ($i = 0; $i -lt $resting.Count - 1; $i++) {
            Assert ($resting[$i].Name -ne '?' -or $resting[$i + 1].Time - $resting[$i].Time -lt 0.1) 'It matched none of the drawings for a while.'
        }
        Assert ($resting[-1].Name -ne '?') 'It matches none of the drawings.'
        $known = @($resting | Where-Object { $_.Name -ne '?' })
        # Windows can show a new picture just before it moves the window there. So
        # the feet may be late, but only for one look.
        $odd = @($known | Where-Object { $_.Settled -ne $floor -or $_.Late -gt 0.1 -or $_.Left } | ForEach-Object { '{0} at {1:N2} seconds, feet at {2}, then at {3} after {4:N3} seconds, turned {5}' -f $_.Name, $_.Time, $_.Feet, $_.Settled, $_.Late, $_.Left })
        Assert ($odd.Count -eq 0) "Its feet left the floor at $floor, or it turned around: $($odd -join '; ')."
        foreach ($name in 'idle', 'blink', 'glance') { Assert ($name -in $known.Name) "It never did this: $name." }
        Assert (@($known | Where-Object { $_.Name -notin 'land', 'idle', 'blink', 'glance' }).Count -eq 0) 'It did something else while standing around.'
        Write-Host 'Idles   blinking and glancing, with its feet on the floor in every picture'

        # Push the box into it with the mouse. It must sit down on it.
        $box = Get-BoxRect
        $startX = $box.Left + 32; $startY = $box.Bottom - 15
        $null = [Native]::SetCursorPos($startX, $startY)
        Wait-Briefly 100
        [Native]::mouse_event(2, 0, 0, 0, [UIntPtr]::Zero)
        Move-Mouse $startX $startY ((Get-PetRect).Left + 32) $startY 20
        [Native]::mouse_event(4, 0, 0, 0, [UIntPtr]::Zero)
        Wait-Briefly 500
        $sitting = @([Native]::Film((Get-Pet), $drawings, 500))
        $film += $sitting
        Assert ($sitting.Count -eq 1 -and $sitting[0].Name -eq 'sit') "On a box it looks like this: $($sitting.Name -join ', ')."
        Assert ($sitting[0].Feet -eq (Get-BoxRect).Top + 24) 'It does not touch the box it sits on.'
        $heard = @(Get-Heard $Path)
        Assert ($heard[-1].Name -eq 'hop') "It sat down on a box, but the last sound was: $($heard[-1].Name)."
        Write-Host 'Sits    down on a box, exactly on its top, with a small thump'
        Write-Host "Passed  $Path"
    }
    finally {
        [Native]::mouse_event(4, 0, 0, 0, [UIntPtr]::Zero)
        if ($Screenshot) { Save-Strip @($film | Group-Object Name | ForEach-Object { $_.Group[-1] }) $Screenshot }
        if (-not $process.HasExited) { $process.Kill() }
    }
}

# Chooses Play in the menu, which must say which night it is.
function Start-Night($Number) {
    Assert (-not [Native]::IsWindowVisible((Get-Bin))) 'The bin is here before the round.'
    Open-Menu ([Native]::FindWindow('RaxcoonTray', [NullString]::Value))
    $line = [Native]::MenuText(0)
    Assert ($line -like "Play night ${Number}: *") "It should be night $Number, but the menu says: $line."
    [System.Windows.Forms.SendKeys]::SendWait('{DOWN}{ENTER}')
    Assert-Began $Number
}

# Clicks the doughnut it dreams of. That must begin the same night as the menu does.
function Start-Dream($Number) {
    Wait-Until { Test-Look (Get-Snack) 'dream' } 6 'It does not dream of the next doughnut.'
    $rect = Get-RectOf (Get-Snack)
    Click-At ($rect.Left + 32) ($rect.Top + 20)
    Assert-Began $Number
}

function Assert-Began($Number) {
    Wait-Until { [Native]::IsWindowVisible((Get-Bin)) } 3 'The bin did not come out.'
    Assert ([Native]::IsWindowVisible((Get-Snack))) 'There is no snack.'
    Assert (-not [Native]::IsWindowVisible((Get-Stash))) 'It left its stash lying about.'
    $null = [Native]::SetCursorPos(500, 100)          # a tooltip could cover the sign
    Wait-Until { (Read-Sign) -eq "N$Number" } 1 "The sign does not say N$Number."
}

function Start-Round($Path) {
    Clear-Desktop
    $process = Start-Pet $Path
    Show-Icon
    Wait-Until { (Get-PetRect).Bottom -eq (Get-Floor) } 5 'It did not land on the taskbar.'
    Start-Night 1
    $process
}

# Has the raccoon let go of the doughnut? While both are on the move, one of them can
# be a little ahead of the other, so this only counts when the doughnut hangs still.
function Test-Delivered {
    $before = Get-RectOf (Get-Snack)
    Start-Sleep -Milliseconds 60
    $now = Get-RectOf (Get-Snack)
    -not [Native]::IsWindowVisible((Get-Snack)) -or ($now.Left -eq $before.Left -and $now.Top -eq $before.Top -and
        [Math]::Abs($now.Left - (Get-PetRect).Left) + [Math]::Abs($now.Top - (Get-PetRect).Top) -gt 150)
}

# When a round is over, nothing of the game may stay. The raccoon goes to bed in a
# corner, next to what it has won, and dreams of the next doughnut for a while. Call
# this as soon as the sign shows the result, or say when that was. Say which hat it
# should wear and which pile should lie next to it, or nothing for neither.
function Assert-CleanEnding($Hat, $Pile, $Clock = [Diagnostics.Stopwatch]::StartNew()) {
    $drawings = @(Get-Drawings $Hat)
    Wait-Until { -not [Native]::IsWindowVisible((Get-Box)) } 2 'The round is over, but the box stayed.'
    $box = [Math]::Round($clock.Elapsed.TotalSeconds, 1)
    Assert (-not [Native]::IsWindowVisible((Get-Snack))) 'The snack stayed after the round.'
    Wait-Until { -not [Native]::IsWindowVisible((Get-Bin)) } 6 'The bin stayed after the round.'
    $bin = [Math]::Round($clock.Elapsed.TotalSeconds, 1)
    Wait-Until { Test-Look (Get-Snack) 'dream' } 3 'It does not dream of the next doughnut.'
    Wait-Until { [Native]::Look((Get-Pet), $drawings).Name -like 'sleep?' } 15 "It did not go to sleep after the round, wearing this: '$Hat'."
    $sleep = [Math]::Round($clock.Elapsed.TotalSeconds, 1)
    $area = [System.Windows.Forms.Screen]::PrimaryScreen.WorkingArea
    $rect = Get-PetRect
    Assert ($rect.Bottom -eq (Get-Floor) -and ($rect.Left -eq $area.Left -or $rect.Right -eq $area.Right)) "It sleeps at $($rect.Left), and not in a corner."
    if ($Pile) {
        Assert (Test-Look (Get-Stash) $Pile) "It does not sleep next to $Pile."
        $there = Get-RectOf (Get-Stash)
        Assert ($there.Bottom -eq (Get-Floor) -and [Math]::Abs($there.Left - $rect.Left) -eq 64) "Its stash is at $($there.Left), and the raccoon at $($rect.Left)."
    }
    else { Assert (-not [Native]::IsWindowVisible((Get-Stash))) 'It has won nothing, but there is a stash.' }
    if ($Screenshot) { $null = Save-Desktop ($Screenshot -replace '\.png$', '-ending.png') }
    Wait-Until { -not [Native]::IsWindowVisible((Get-Snack)) } (17 - $clock.Elapsed.TotalSeconds) 'It dreams of the doughnut for ever.'
    $dream = [Math]::Round($clock.Elapsed.TotalSeconds, 1)
    Assert ($dream -ge 13) "The dream was gone after $dream seconds, expected 14."
    Assert (-not [Native]::IsWindowVisible((Get-Box))) 'The box came back after the round.'
    Write-Host "Ends    the box is gone after $box seconds, the bin after $bin, after $sleep the raccoon sleeps in a corner, and the dream ends after $dream"
    if ($Hat) { Write-Host "Prizes  it sleeps with $Hat on, next to $Pile" }
}

# Plays the game the way a person did, with the mouse: push the box into the
# raccoon, take your time, lift it to the snack, let go, pick it up again, and let
# it walk to the bin.
function Test-Win($Path) {
    $process = Start-Round $Path
    $clock = [Diagnostics.Stopwatch]::StartNew()
    $floor = Get-Floor
    try {
        $snack = Get-RectOf (Get-Snack)
        Write-Host "Round   snack at $($snack.Left),$($snack.Top), bin at $((Get-RectOf (Get-Bin)).Left), box $([Native]::IsWindowVisible((Get-Box)))"
        Wait-Until { (Get-PetRect).Bottom -eq $floor -and (Get-BoxRect).Bottom -eq $floor } 10 'The box and the raccoon did not both come down.'
        Assert (Push-Box 5) 'The box went through the raccoon for 5 seconds, just above the floor, and it did not hop on.'

        # Nobody likes a raccoon that jumps out of their hands.
        $hold = [Diagnostics.Stopwatch]::StartNew()
        while ($hold.ElapsedMilliseconds -lt 4000) {
            Start-Sleep -Milliseconds 50
            Assert (Test-OnBox) "The raccoon left the box after $([Math]::Round($hold.Elapsed.TotalSeconds, 1)) seconds, while we were holding it."
        }
        Write-Host 'Stays   on the box for as long as we hold it'

        $null = [Native]::SetCursorPos($snack.Left + 32, $snack.Top + 40 + 49)
        Wait-Until { (Get-RectOf (Get-Snack)).Left -ne $snack.Left -or (Get-RectOf (Get-Snack)).Top -ne $snack.Top } 2 'We lifted the raccoon to the snack, but it did not take it.'
        if ($Screenshot) { $null = Save-Desktop $Screenshot }
        Write-Host "Snack   reached after $([Math]::Round($clock.Elapsed.TotalSeconds, 1)) seconds"

        # Let go. It hops off after two seconds, but must not hold a grudge.
        [Native]::mouse_event(4, 0, 0, 0, [UIntPtr]::Zero)
        $rest = [Diagnostics.Stopwatch]::StartNew()
        Wait-Until { (Get-BoxRect).Bottom -eq $floor -and (Get-PetRect).Bottom -eq $floor } 5 'It did not hop off the box after we let go.'
        $rested = [Math]::Round($rest.Elapsed.TotalSeconds, 1)
        Assert ($rested -ge 1.5 -and $rested -le 4) "It hopped off $rested seconds after we let go, expected 2 to 3."
        $again = [Diagnostics.Stopwatch]::StartNew()
        Assert (Push-Box 5) 'It did not get on the box a second time.'
        $waited = [Math]::Round($again.Elapsed.TotalSeconds, 1)
        Assert ($waited -le 1) "It ignored the box for $waited seconds after hopping off."
        [Native]::mouse_event(4, 0, 0, 0, [UIntPtr]::Zero)
        Write-Host "Again   it hops off $rested seconds after we let go, and gets back on when asked"

        Wait-Until { -not [Native]::IsWindowVisible((Get-Snack)) } (62 - $clock.Elapsed.TotalSeconds) "It never got to the bin. The sign says $(Read-Sign)."
        $seconds = [Math]::Round($clock.Elapsed.TotalSeconds, 1)
        Wait-Until { (Read-Sign) -eq 'YAY' } 1 'The snack is gone, but the sign does not say YAY.'
        Write-Host "Won     after $seconds seconds, and the sign says YAY"
        $over = [Diagnostics.Stopwatch]::StartNew()
        $counts = @(($seconds - 1), ($seconds + 1)) | ForEach-Object { if ($_ -le 40) { 3 } elseif ($_ -le 50) { 2 } else { 1 } }
        Wait-Until { (Test-Look (Get-Bin) "stars$($counts[0])") -or (Test-Look (Get-Bin) "stars$($counts[1])") } 3 "After $seconds seconds, we expected $($counts -join ' or ') stars."
        Write-Host "Stars   $(($counts | Select-Object -Unique) -join ' or ') of them for that"
        Assert-CleanEnding 'hatParty' 'pile1' $over

        # Wireless headphones must stay awake for the whole round, and then get
        # their sleep.
        $heard = @(Get-Heard $Path)
        $start = ($heard | Where-Object { $_.Name -eq 'play' }).Time
        $end = ($heard | Where-Object { $_.Name -eq 'yay' }).Time
        $naps = @(Get-Records $Path | Where-Object { $_.Name -eq 'stop' -and $_.Time -gt $start -and $_.Time -lt $end })
        Assert ($naps.Count -eq 0) 'It let the headphones fall asleep during the round.'
        Wait-Until { -not (Test-Awake $Path) } 13 'It keeps the headphones awake for ever.'
        $rest = [Math]::Round((Get-Records $Path)[-1].Time - $heard[-1].Time)
        # Ten seconds after the bin has left, and that is up to 4 seconds later still.
        Assert ($rest -ge 9 -and $rest -le 15) "It let the headphones sleep $rest seconds after the last sound, expected 10 to 14."
        Write-Host "Awake   headphones get silence during the round, and rest $rest seconds after the last sound"
        $story = ($heard.Name | Where-Object { $_ -notmatch 'step|land|fall|box' }) -join ' '
        Assert ($story -match '^play( hop)+ grab( hop)* yay nap nap$') "This is not how a round should sound: $story."
        $steps = Assert-Steps $heard
        Write-Host "Heard   $story, and $steps"
        # Keep what the assembly made out of nothing, for people with ears.
        if ($Screenshot) {
            foreach ($name in 'step1', 'step2', 'land') {
                $sound = $heard | Where-Object { $_.Name -eq $name } | Select-Object -First 1
                [IO.File]::WriteAllBytes((Join-Path $PWD "home-made-$name.wav"), [Native]::Memory($process.Handle, $sound.Address - 44, 8844))
            }
        }
        Write-Host "Passed  $Path"
    }
    catch {
        if ($Screenshot) { $null = Save-Desktop $Screenshot }
        throw
    }
    finally {
        [Native]::mouse_event(4, 0, 0, 0, [UIntPtr]::Zero)
        if (-not $process.HasExited) { $process.Kill() }
    }
}

function Test-Lose($Path) {
    $process = Start-Round $Path
    $clock = [Diagnostics.Stopwatch]::StartNew()
    try {
        Wait-Until { (Read-Sign) -ne 'N1' } 3 'The sign never starts to count down.'
        $sign = Read-Sign
        Assert ($sign -in '59', '58', '57') "The round just started, but the sign says $sign."

        # Watch it walk in both directions. Hops and rests do not count.
        $speeds = @()
        $looks = @{}
        $drawings = @(Get-Drawings)
        while ($clock.Elapsed.TotalSeconds -lt 25 -or $looks.Count -lt 6 -and $clock.Elapsed.TotalSeconds -lt 50) {
            $from = Get-PetRect; $start = $clock.Elapsed.TotalSeconds
            $film = [Native]::Film((Get-Pet), $drawings, 400)
            $to = Get-PetRect; $time = $clock.Elapsed.TotalSeconds - $start
            $speed = ($to.Left - $from.Left) / $time
            if ($from.Top -eq $to.Top -and [Math]::Abs($speed) -gt 100 -and [Math]::Abs($speed) -lt 140) {
                $speeds += [Math]::Abs($speed)
                $way = if ($speed -lt 0) { 'left' } else { 'right' }
                foreach ($sight in $film | Where-Object { $_.Name -in 'walk1', 'idle', 'walk2' -and $_.Left -eq ($speed -lt 0) }) { $looks["$($sight.Name) $way"] = $true }
            }
        }
        Assert ($looks.Count -eq 6) "Walking needs three pictures in both directions, but we saw only these: $($looks.Keys -join ', ')."
        # The middle one, because a landing or a turn slows some of them down.
        $speed = [Math]::Round(($speeds | Sort-Object)[[Math]::Floor($speeds.Count / 2)])
        Assert ([Math]::Abs($speed - 120) -le 6) "It walks $speed pixels per second, expected 120."
        Write-Host "Walks   $speed pixels per second, turns at the sides, faces where it goes, and moves its feet"
        if ($Screenshot) { $null = Save-Desktop $Screenshot }

        # Opening the menu must pause the round.
        Open-Menu ([Native]::FindWindow('RaxcoonTray', [NullString]::Value))
        $clock.Stop()
        $before = (Get-PetRect).Left
        Wait-Briefly 3000
        Assert ((Get-PetRect).Left -eq $before) 'The raccoon walks on while the menu is open.'
        $clock.Start()
        [System.Windows.Forms.SendKeys]::SendWait('{ESC}')
        Wait-Until { -not (Test-MenuOpen) } 3 'The menu stayed open after pressing Esc.'
        $null = [Native]::SetCursorPos(500, 100)      # away from the icon, or a tooltip covers the sign
        Wait-Briefly 700

        $sign = [int](Read-Sign)
        $right = 60 - $clock.Elapsed.TotalSeconds
        Assert ([Math]::Abs($sign - $right) -le 1.5) "The sign says $sign, but $([Math]::Round($right, 1)) seconds are left."
        # Wait longer than allowed, to find out how long it really takes. It says AWW
        # twice, on the sign and aloud, so a sign we cannot read is no long round.
        Wait-Until { 'aww' -in @(Get-Heard $Path).Name } (80 - $clock.Elapsed.TotalSeconds) 'The round never ends.'
        $seconds = [Math]::Round($clock.Elapsed.TotalSeconds, 1)
        Assert ($seconds -ge 58.5 -and $seconds -le 61.5) "The round lasted $seconds seconds, expected 60."
        Wait-Until { (Read-Sign) -eq 'AWW' } 1 'Time is up, but the sign does not say AWW.'
        Write-Host "Lost    after $seconds seconds of doing nothing, not counting a pause for the menu, and the sign says AWW"

        Assert-CleanEnding
        $before = (Get-PetRect).Left
        Wait-Briefly 1000
        Assert ((Get-PetRect).Left -eq $before) 'It walks in its sleep.'

        $heard = @(Get-Heard $Path)
        $story = ($heard.Name | Where-Object { $_ -notmatch 'step|land|fall|hop|box' }) -join ' '
        Assert ($story -eq 'play aww nap nap') "This is not how a lost round should sound: $story."
        $play = $heard | Where-Object { $_.Name -eq 'play' }
        $bed = $heard[-1]
        Assert (@($heard | Where-Object { $_.Name -like 'step?' -and ($_.Time -lt $play.Time -or $_.Time -gt $bed.Time) }).Count -eq 0) 'We heard steps before the round, or in its sleep.'
        Write-Host "Heard   $story, and $(Assert-Steps $heard)"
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

function Wait-ForBox {
    $floor = Get-Floor
    Wait-Until { [Native]::IsWindowVisible((Get-Box)) -and (Get-BoxRect).Bottom -eq $floor -and (Get-PetRect).Bottom -eq $floor } 12 'The box and the raccoon did not both come down.'
}

# One doughnut, the quick way. Boxes may fall apart on the way, so it gets three
# tries. How often a person needs to try is what Win is for.
function Get-Doughnut {
    foreach ($try in 1, 2, 3) {
        try { Move-Doughnut; return }
        catch {
            [Native]::mouse_event(4, 0, 0, 0, [UIntPtr]::Zero)
            if ($try -eq 3) { throw }
            Write-Host "Again   $_"
        }
    }
}

# Lifts the raccoon to the doughnut, carries both to the bin, and lets go.
function Move-Doughnut {
    Wait-ForBox
    $snack = Get-RectOf (Get-Snack)
    Assert (Push-Box 8) 'It did not get on the box.'
    $null = [Native]::SetCursorPos($snack.Left + 32, $snack.Top + 40 + 49)
    Wait-Until { $now = Get-RectOf (Get-Snack); $now.Left -ne $snack.Left -or $now.Top -ne $snack.Top } 2 'We lifted the raccoon to the snack, but it did not take it.'
    $null = [Native]::SetCursorPos((Get-RectOf (Get-Bin)).Left + 32, (Get-Floor) - 64 + 49)
    Wait-Until { Test-Delivered } 5 'The raccoon is at the bin, but keeps the doughnut.'
    [Native]::mouse_event(4, 0, 0, 0, [UIntPtr]::Zero)
}

function Test-Nights($Path) {
    $process = Start-Round $Path
    $form = $null
    $floor = Get-Floor
    try {
        Get-Doughnut
        Wait-Until { (Read-Sign) -eq 'YAY' } 1 "One doughnut should be enough for the first night, but the sign does not say YAY."
        Assert-CleanEnding 'hatParty' 'pile1'

        # ---- Night 2: hold the box until it falls apart ----

        Start-Night 2
        Wait-ForBox
        Assert (Push-Box 8) 'It did not get on the box.'
        $clock = [Diagnostics.Stopwatch]::StartNew()
        Assert (Test-Look (Get-Box) 'box') 'A new box is not dry.'
        Wait-Until { Test-Look (Get-Box) 'soggy1' } 3 'The box does not get soggy.'
        $first = [Math]::Round($clock.Elapsed.TotalSeconds, 1)
        Wait-Until { Test-Look (Get-Box) 'soggy2' } 3 'The box does not get any soggier.'
        $second = [Math]::Round($clock.Elapsed.TotalSeconds, 1)
        if ($Screenshot) { $null = Save-Desktop $Screenshot }
        Wait-Until { -not [Native]::IsWindowVisible((Get-Box)) } 4 'The box does not fall apart.'
        $gone = [Math]::Round($clock.Elapsed.TotalSeconds, 1)
        [Native]::mouse_event(4, 0, 0, 0, [UIntPtr]::Zero)
        Assert ($gone -ge 4.8 -and $gone -le 6) "The box fell apart after $gone seconds, expected 5."
        Wait-Until { [Native]::IsWindowVisible((Get-Box)) } 8 'There is no new box.'
        $new = [Math]::Round($clock.Elapsed.TotalSeconds - $gone, 1)
        Assert ($new -ge 4 -and $new -le 6.5) "The new box came after $new seconds, expected 5."
        Wait-ForBox                                     # it starts out above the screen
        # The raccoon walks up to it at once, and then stands in front of it.
        Wait-Until { Test-Look (Get-Box) 'box' -BehindPet } 1 'The new box is as soggy as the old one.'
        Write-Host "Soggy   the box looks wet after $first seconds, very wet after $second, is gone after $gone, and a dry one comes $new seconds later"

        Get-Doughnut
        Wait-Until { (Read-Sign) -eq '1/2' } 1 "One of two doughnuts is in the bin, but the sign says $(Read-Sign)."
        Get-Doughnut
        Wait-Until { (Read-Sign) -eq 'YAY' } 1 "Both doughnuts are in the bin, but the sign does not say YAY."
        Write-Host 'Counts  the doughnuts, and two are enough for the second night'
        Assert-CleanEnding 'hatRain' 'pile2'

        # ---- Night 3: windows with powers ----

        # The box would only get in the way, so wear it out before each trick. Then
        # there are five seconds until the next one.
        Start-Night 3
        Wait-ForBox
        Assert (Push-Box 8) 'It did not get on the box.'
        $form = New-StandIn 100 150 300 200
        Wait-Until { -not [Native]::IsWindowVisible((Get-Box)) } 7 'The box does not fall apart in the third night.'
        [Native]::mouse_event(4, 0, 0, 0, [UIntPtr]::Zero)
        Wait-Until { (Get-PetRect).Bottom -eq $floor } 2 'The raccoon hangs in the air without a box.'
        $snack = Get-RectOf (Get-Snack)
        $way = 12
        for ($i = 1; $i -le 60 -and (Get-PetRect).Bottom -gt $floor - 45; $i++) {
            $form.Left += $way
            if ($i % 6 -eq 0) { $way = -$way }
            Start-Sleep -Milliseconds 15
        }
        Assert ((Get-PetRect).Bottom -le $floor - 45) 'We shook a window, but the raccoon does not care.'
        Write-Host "Quake   after $([Math]::Round($i / 6, 1)) swings, and the raccoon jumps"

        # It is in the air. Catch it with the small window, and stay below it.
        $top = $floor - 100
        $highest = $floor
        $lower = 0
        $hops = @(Get-Heard $Path | Where-Object { $_.Name -eq 'hop' }).Count
        $began = Get-Now
        $clock.Restart()
        while ($clock.Elapsed.TotalSeconds -lt 4.3) {
            if ($clock.Elapsed.TotalSeconds -lt 0.8) { $lower = (Get-RectOf (Get-Snack)).Top - $snack.Top }
            $rect = Get-PetRect
            $form.SetBounds($rect.Left + 32 - 150, $top, 300, 200)
            if ($rect.Bottom -lt $highest) {
                $highest = $rect.Bottom
                if ($Screenshot -and $highest -lt $top - 250) { $picture = Save-Desktop }
            }
            Start-Sleep -Milliseconds 10
        }
        $hops = @(Get-Heard $Path | Where-Object { $_.Name -eq 'hop' }).Count - $hops
        if ($Screenshot -and $picture) { $picture.Save(($Screenshot -replace '\.png$', '-bounce.png')) }
        Assert ($hops -ge 3 -and $top - $highest -ge 330 -and $top - $highest -le 400) "On a small window it bounced $hops times, up to $($top - $highest) pixels high, expected about 390."
        Write-Host "Bounces on a small window, $hops times in 4 seconds, up to $($top - $highest) pixels high"
        # Now and then the raccoon catches it on the way down. Then it is in its paws,
        # and its height says nothing about the quake.
        $caught = @(Get-Heard $Path | Where-Object { $_.Name -eq 'grab' -and [Math]::Abs($_.Time - $began) -lt 0.8 }).Count -gt 0
        Assert ($caught -or $lower -ge 100) "The quake should have loosened the doughnut, but it hangs $lower pixels lower."
        Write-Host "Loosens the doughnut, which $(if ($caught) { 'the raccoon catches in mid-air' } else { "comes down by $lower pixels" })"

        # Now a wide one. Hold the raccoon above it until the box gives up.
        $form.SetBounds(0, 100, 300, 200)
        Wait-ForBox
        Assert (Push-Box 8) 'It did not get on the box.'
        $top = $floor - 200
        $form.SetBounds(192, $top, 640, 180)
        $null = [Native]::SetCursorPos(512, $top - 100)
        Wait-Until { (Get-PetRect).Bottom -eq $top } 8 'It does not land on a wide window.'
        [Native]::mouse_event(4, 0, 0, 0, [UIntPtr]::Zero)
        Wait-Briefly 300
        $from = (Get-PetRect).Left; $clock.Restart()
        Wait-Briefly 250
        $speed = [Math]::Round([Math]::Abs((Get-PetRect).Left - $from) / $clock.Elapsed.TotalSeconds)
        Assert ($speed -ge 300 -and $speed -le 420) "On a wide window it goes $speed pixels per second, expected 360."
        Write-Host "Runs    along a wide window with $speed pixels per second"
        Assert (-not $process.HasExited) "It ended with code $($process.ExitCode)."
        $process.Refresh()
        Assert $process.Responding 'It stopped responding.'
        Write-Host "Passed  $Path"
    }
    catch {
        if ($Screenshot) { $null = Save-Desktop $Screenshot }
        throw
    }
    finally {
        [Native]::mouse_event(4, 0, 0, 0, [UIntPtr]::Zero)
        if ($form) { $form.Close() }
        if (-not $process.HasExited) { $process.Kill() }
    }
}

$rim = (32, 12), (12, 32), (52, 32), (32, 52)     # where to take hold of a hole

# Drags a hole somewhere.
function Move-Portal($Number, $Left, $Top) {
    $hold = Grab-Thing (Get-Portal $Number) $rim
    $null = [Native]::SetCursorPos($Left + $hold[0], $Top + $hold[1])
    Wait-Briefly 100
    [Native]::mouse_event(4, 0, 0, 0, [UIntPtr]::Zero)
    Wait-Briefly 60
    $rect = Get-RectOf (Get-Portal $Number)
    Assert ($rect.Left -eq $Left -and $rect.Top -eq $Top) "We dragged hole number $Number to $Left,$Top, but it is at $($rect.Left),$($rect.Top)."
}

# Puts the first hole over the raccoon, wherever it runs, until it has come out of
# the second. If it has just come out of the first, it does not go in again before it
# has been away from it. So now and then, lift the hole up for a moment.
function Drop-Raccoon {
    $to = Get-RectOf (Get-Portal 2)
    $hold = Grab-Thing (Get-Portal 1) $rim
    $clock = [Diagnostics.Stopwatch]::StartNew()
    $lift = 500
    do {
        Assert ($clock.Elapsed.TotalSeconds -lt 4) 'We held a hole over the raccoon for 4 seconds, and it did not fall in.'
        $pet = Get-PetRect
        $through = $pet.Left -eq $to.Left -and $pet.Top -ge $to.Top -and $pet.Top -lt $to.Top + 60
        if (-not $through) { $null = [Native]::SetCursorPos($pet.Left + $hold[0], $pet.Top + $hold[1]) }
        Start-Sleep -Milliseconds 5
        if (-not $through -and $clock.ElapsedMilliseconds -gt $lift) {
            $null = [Native]::SetCursorPos($pet.Left + $hold[0], $pet.Top + $hold[1] - 150)
            Wait-Briefly 60
            $lift += 500
        }
    } until ($through)
    [Native]::mouse_event(4, 0, 0, 0, [UIntPtr]::Zero)
}

function Test-Portals($Path) {
    $process = Start-Round $Path
    $floor = Get-Floor
    try {
        Get-Doughnut
        Wait-Until { (Read-Sign) -eq 'YAY' } 1 'One doughnut is in the bin, but the sign does not say YAY.'
        Assert (-not [Native]::IsWindowVisible((Get-Portal 1))) 'There are holes in the first night.'
        foreach ($night in 2, 3) {
            Start-Dream $night
            for ($i = 1; $i -le $night; $i++) { Get-Doughnut }
            Wait-Until { (Read-Sign) -eq 'YAY' } 1 "We brought all $night doughnuts of night $night, but the sign does not say YAY."
        }
        Write-Host 'Dreams  a click on each brings the next night'

        Start-Dream 4
        foreach ($number in 1, 2) {
            # Unless the doughnut happens to hang right in front of it.
            $hole = Get-RectOf (Get-Portal $number); $snack = Get-RectOf (Get-Snack)
            if ([Math]::Abs($hole.Left - $snack.Left) -lt 64 -and [Math]::Abs($hole.Top - $snack.Top) -lt 64) { continue }
            Wait-Until { (Test-Look (Get-Portal $number) 'portal1') -or (Test-Look (Get-Portal $number) 'portal2') } 3 "Hole number $number does not look like one."
        }
        # Hang one up high. It must stay there.
        Move-Portal 2 480 200
        Wait-Until { (Get-PetRect).Bottom -eq $floor } 5 'The raccoon does not come down.'
        Drop-Raccoon
        if ($Screenshot) { $null = Save-Desktop $Screenshot }
        Wait-Until { (Get-PetRect).Bottom -eq $floor } 5 'It came out of the hole, but it does not fall.'
        $rect = Get-RectOf (Get-Portal 2)
        Assert ($rect.Left -eq 480 -and $rect.Top -eq 200) "The hole did not stay where we put it. It is at $($rect.Left),$($rect.Top)."
        # We have clicked on everything now, and that must not have moved anything to
        # the front.
        foreach ($thing in 'Raxcoon', 'RaxcoonSnack', 'RaxcoonBin') {
            $window = [Native]::FindWindow($thing, [NullString]::Value)
            Assert ($window -ne [IntPtr]::Zero) "Test setup failed: there is no $thing."
            foreach ($number in 1, 2) { Assert ([Native]::InFront($window, (Get-Portal $number))) "Hole number $number can hide $thing." }
        }
        Write-Host 'Holes   both can be dragged, and it goes into one and falls out of the other'

        # Win without the box: once to the doughnut, and once to the bin.
        $clock = [Diagnostics.Stopwatch]::StartNew()
        $bin = Get-RectOf (Get-Bin)
        for ($i = 1; $i -le 4; $i++) {
            $snack = Get-RectOf (Get-Snack)
            Move-Portal 2 $snack.Left $snack.Top
            Drop-Raccoon
            Wait-Until { $now = Get-RectOf (Get-Snack); $now.Left -ne $snack.Left -or $now.Top -ne $snack.Top } 2 "It fell past doughnut number $i."
            Wait-Briefly 200
            Move-Portal 2 $bin.Left ($bin.Top - 38)
            Drop-Raccoon
            Wait-Until { Test-Delivered } 3 "It fell into the bin, but keeps doughnut number $i."
        }
        Write-Host "Won     the fourth night after $([Math]::Round($clock.Elapsed.TotalSeconds, 1)) seconds, with nothing but holes"
        Wait-Briefly 200
        Assert (-not [Native]::IsWindowVisible((Get-Portal 1)) -and -not [Native]::IsWindowVisible((Get-Portal 2))) 'The night is over, but there is still a hole in the desktop.'
        Assert-CleanEnding 'hatWizard' 'pile3'
        Start-Night 5
        Assert (-not $process.HasExited) "It ended with code $($process.ExitCode)."
        Write-Host "Passed  $Path"
    }
    catch {
        if ($Screenshot) { $null = Save-Desktop $Screenshot }
        throw
    }
    finally {
        [Native]::mouse_event(4, 0, 0, 0, [UIntPtr]::Zero)
        if (-not $process.HasExited) { $process.Kill() }
    }
}

# ---- What it remembers ----

$saveFile = Join-Path $env:LOCALAPPDATA 'Raxcoon.save'

# The same 24 bytes as in src\save.asm. Written down twice on purpose. The night is
# the next one to play, and counts from 0. The hat is the night it was won in.
function New-Save($Night, $Hat, $Stashed, $Stars) {
    $bytes = [Text.Encoding]::ASCII.GetBytes('Rax1')
    foreach ($number in $Night, $Hat, $Stashed) { $bytes += [BitConverter]::GetBytes([int]$number) }
    [byte[]]($bytes + $Stars + @(0) * (8 - $Stars.Count))
}
function Read-Save { [BitConverter]::ToString([IO.File]::ReadAllBytes($saveFile)) }

# What the first line of the menu says.
function Read-Title {
    Open-Menu ([Native]::FindWindow('RaxcoonTray', [NullString]::Value))
    [Native]::MenuText(0)
    [System.Windows.Forms.SendKeys]::SendWait('{ESC}')
    Wait-Until { -not (Test-MenuOpen) } 3 'Escape did not close the menu.'
}

function Test-Save($Path) {
    $drawings = @(Get-Drawings 'hatParty')
    $bare = @(Get-Drawings)
    Assert (-not (Test-Path $saveFile)) 'Test setup failed: there is a save file already.'
    $files = @(Get-ChildItem $env:LOCALAPPDATA, $env:APPDATA, $env:USERPROFILE, (Split-Path $Path) -File -Force).FullName
    $process = Start-Round $Path
    $locked = $null
    try {
        Assert (-not (Test-Path $saveFile)) 'It wrote a save file, but there is nothing to remember yet.'
        $clock = [Diagnostics.Stopwatch]::StartNew()
        Get-Doughnut
        Wait-Until { (Read-Sign) -eq 'YAY' } 1 'One doughnut is in the bin, but the sign does not say YAY.'
        $seconds = $clock.Elapsed.TotalSeconds
        # Pull the plug. There is no time to say goodbye.
        $process.Kill()
        $process.WaitForExit()
        $stars = if ($seconds -le 39) { 3 } elseif ($seconds -le 49) { 2 } else { 1 }
        $expected = [BitConverter]::ToString((New-Save 1 1 1 @($stars)))
        Assert (Test-Path $saveFile) 'The night is won, but there is no save file.'
        Assert ((Read-Save) -eq $expected) "The save file says $(Read-Save), expected $expected."
        # The listening copy writes down what it hears. That is not the raccoon.
        $new = @(Get-ChildItem $env:LOCALAPPDATA, $env:APPDATA, $env:USERPROFILE, (Split-Path $Path) -File -Force | Where-Object { $_.FullName -notin $files -and $_.Name -ne 'heard.bin' -and $_.Name -notlike 'NTUSER*' }).FullName
        Assert (($new -join ' ') -eq $saveFile) "It wrote these files: $($new -join ', ')."
        Write-Host "Saves   24 bytes into $(Split-Path $saveFile -Leaf) as soon as a night is over, and writes nothing else"

        $process = Start-Pet $Path
        Wait-Until { (Get-PetRect).Bottom -eq (Get-Floor) } 5 'It did not land on the taskbar.'
        Wait-Until { [Native]::Look((Get-Pet), $drawings).Name -eq 'idle' } 3 'It forgot its party hat.'
        Assert (Test-Look (Get-Stash) 'pile1') 'It forgot its doughnut.'
        if ($Screenshot) { $null = Save-Desktop $Screenshot }
        Start-Night 2
        Write-Host 'Recalls the hat, the doughnut and the night, even after we ended the program the hard way'

        # Leaving in the middle of a night changes nothing.
        $process.Kill()
        $process.WaitForExit()
        Assert ((Read-Save) -eq $expected) "It wrote this in the middle of a night: $(Read-Save)."

        # The stars of a night that is won already belong in the menu.
        [IO.File]::WriteAllBytes($saveFile, (New-Save 0 2 4 @(2, 1)))
        $process = Start-Pet $Path
        Wait-Until { (Get-PetRect).Bottom -eq (Get-Floor) } 5 'It did not land on the taskbar.'
        $title = Read-Title
        Assert ($title -eq 'Play night 1: one doughnut (2 of 3 stars)') "The menu says: $title."
        Write-Host "Brags   in the menu: $title"
        $process.Kill()
        $process.WaitForExit()

        # Three files that are no good: too short, from somebody else, and impossible.
        # And one that we cannot even open. It must start afresh, and not touch them.
        $good = New-Save 2 2 4 @(3, 3)
        $strange = New-Save 2 2 4 @(3, 3); $strange[0] = 77
        foreach ($bytes in $good[0..22], $strange, (New-Save 99 2 4 @(3, 3)), $good) {
            [IO.File]::WriteAllBytes($saveFile, [byte[]]$bytes)
            $before = Read-Save
            # With -eq, PowerShell would look for one array inside the other.
            if ([object]::ReferenceEquals($bytes, $good)) { $locked = [IO.File]::Open($saveFile, 'Open', 'ReadWrite', 'None') }
            $process = Start-Pet $Path
            Wait-Until { (Get-PetRect).Bottom -eq (Get-Floor) } 5 'It did not land on the taskbar.'
            Wait-Until { [Native]::Look((Get-Pet), $bare).Name -eq 'idle' } 3 "It wears a hat from a save file that is no good: $before."
            Assert (-not [Native]::IsWindowVisible((Get-Stash))) "It has a stash from a save file that is no good: $before."
            $title = Read-Title
            Assert ($title -eq 'Play night 1: one doughnut') "The save file is no good, but the menu says: $title."
            $process.Kill()
            $process.WaitForExit()
            if ($locked) { $locked.Close(); $locked = $null }
            Assert ((Read-Save) -eq $before) 'It changed the file before any night was over.'
        }
        Write-Host 'Forgets everything when the file is broken, strange or locked, and starts afresh'
        Write-Host "Passed  $Path"
    }
    catch {
        if ($Screenshot) { $null = Save-Desktop $Screenshot }
        throw
    }
    finally {
        [Native]::mouse_event(4, 0, 0, 0, [UIntPtr]::Zero)
        if ($locked) { $locked.Close() }
        if (-not $process.HasExited) { $process.Kill() }
    }
}

# ---- The flood ----

# Where the surface is. The window of the sea begins 8 pixels above it, for the waves.
function Get-WaterLine { (Get-RectOf (Get-Sea)).Top + 8 }

# From the chin up, a raccoon that stands in shallow water looks like one that swims.
# So also look whether its feet have left the ground, and how deep they are.
function Test-Swims($Drawings) {
    $feet = (Get-PetRect).Bottom
    $feet -lt (Get-Floor) -and [Math]::Abs($feet - (Get-WaterLine) - 32) -le 3 -and [Native]::Look((Get-Pet), $Drawings).Name -like 'swim?'
}

# Lifts a window up through the raccoon, until it stands on it. That is how it gets
# out of the water.
function Lift-Out($Form) {
    $clock = [Diagnostics.Stopwatch]::StartNew()
    while (-not (Test-On $Form)) {
        Assert ($clock.Elapsed.TotalSeconds -lt 8) 'We lifted a window through the raccoon for 8 seconds, and it did not climb on.'
        $pet = Get-PetRect
        $Form.SetBounds($pet.Left + 32 - 400, $pet.Bottom + 20, 800, 120)
        Wait-Briefly 50
        for ($i = 0; $i -lt 8; $i++) { $Form.Top -= 10; Start-Sleep -Milliseconds 16 }
        Wait-Briefly 50
    }
}

# Carries it to some place on that window, no faster than a hand. On the way to the
# bin, we are done as soon as the doughnut is gone. It may have got wet, though.
function Carry-On($Form, $Left, $Top, [switch]$ToBin) {
    for ($i = 0; $i -lt 200; $i++) {
        $pet = Get-PetRect
        if ($ToBin) {
            $snack = Get-RectOf (Get-Snack)
            if (-not [Native]::IsWindowVisible((Get-Snack)) -or [Math]::Abs($snack.Left - $pet.Left) + [Math]::Abs($snack.Top - $pet.Top) -gt 200) { return }
        }
        $x = $Left - $pet.Left; $y = $Top - $pet.Top
        if ([Math]::Abs($x) -lt 20 -and [Math]::Abs($y) -lt 20) { return }
        $Form.Location = New-Object System.Drawing.Point ($Form.Left + [Math]::Max(-30, [Math]::Min(30, $x))), ($Form.Top + [Math]::Max(-30, [Math]::Min(30, $y)))
        Start-Sleep -Milliseconds 20
    }
    throw "It fell off the window on the way to $Left,$Top."
}

# Lifts it out, and up to the doughnut.
function Fetch-Doughnut($Form) {
    foreach ($try in 1, 2, 3) {
        try {
            Lift-Out $Form
            $snack = Get-RectOf (Get-Snack)
            Carry-On $Form $snack.Left $snack.Top
            Wait-Until { $now = Get-RectOf (Get-Snack); $now.Left -ne $snack.Left -or $now.Top -ne $snack.Top } 1 'It is at the doughnut, but does not take it.'
            return
        }
        catch { if ($try -eq 3) { throw }; Write-Host "Again   $_" }
    }
}

function Test-Flood($Path) {
    [IO.File]::WriteAllBytes($saveFile, (New-Save 4 4 10 @(3, 3, 2, 1)))
    Clear-Desktop
    $floor = Get-Floor
    $area = [System.Windows.Forms.Screen]::PrimaryScreen.WorkingArea
    $drawings = @(Get-Drawings 'hatWizard' -Afloat)
    $process = Start-Pet $Path
    $lift = $null
    # A white window for the water to stand in front of. It has no edge to stand on.
    $form = New-StandIn 120 0 420 ($floor + 40)
    $script:clicksBelow = 0
    $form.Add_MouseDown({ $script:clicksBelow++ })
    try {
        Show-Icon
        Wait-Until { (Get-PetRect).Bottom -eq $floor } 5 'It did not land on the taskbar.'
        $null = Read-Title                              # the menu needs some things of its own
        $pictures = [Native]::GetGuiResources($process.Handle, 0)
        Start-Night 5
        $clock = [Diagnostics.Stopwatch]::StartNew()
        Assert (-not [Native]::IsWindowVisible((Get-Sea))) 'It is wet from the start.'
        Wait-Until { [Native]::IsWindowVisible((Get-Sea)) } 6 'No water comes.'
        $dry = [Math]::Round($clock.Elapsed.TotalSeconds, 1)
        Assert ($dry -ge 2 -and $dry -le 4) "The water came after $dry seconds, expected 3."

        Wait-Briefly 1000
        $busy = [Native]::Busy($process.Handle); $from = Get-WaterLine; $clock.Restart()
        Wait-Briefly 4000
        $seconds = $clock.Elapsed.TotalSeconds
        $rise = ($from - (Get-WaterLine)) / $seconds
        $percent = [Math]::Round(([Native]::Busy($process.Handle) - $busy) / $seconds / 10, 2)
        $expected = ($area.Bottom - $area.Top) * 8 * 60 / 65536
        Assert ([Math]::Abs($rise - $expected) -le 1) "The water rises $([Math]::Round($rise, 1)) pixels per second, expected $([Math]::Round($expected, 1))."
        $sea = Get-RectOf (Get-Sea)
        Assert ($sea.Left -eq $area.Left -and $sea.Right -eq $area.Right -and $sea.Bottom -eq $floor) "The water goes from $($sea.Left) to $($sea.Right), and down to $($sea.Bottom). The taskbar should stay dry, and nothing else."
        Write-Host "Water   after $dry seconds, from side to side, rising $([Math]::Round($rise, 1)) pixels per second"
        Write-Host "Cost    $percent percent of one processor core during the flood"
        Assert ($percent -le 10) 'Too busy for a little water.'

        # Look and click through it, at a place where nothing else is.
        $y = $floor - 10
        $x = 150..500 | Where-Object { [Native]::At($_, $y) -eq $form.Handle -and [Native]::At($_ + 40, $y) -eq $form.Handle -and [Native]::At($_ - 20, $y) -eq $form.Handle } | Select-Object -First 1
        Assert $x "A click does not get through the water. At the bottom we hit window $([Native]::At(300, $y))."
        $image = Save-Desktop
        $blue = @(0..39 | Where-Object { $dot = $image.GetPixel($x + $_, $y); [Math]::Abs($dot.R - 148) + [Math]::Abs($dot.G - 181) + [Math]::Abs($dot.B - 214) -le 6 }).Count
        Assert ($blue -ge 25) "White under water should look blue, but only $blue of 40 dots do. The first is $($image.GetPixel($x, $y).Name)."
        Click-At ($x + 20) $y
        Assert ($script:clicksBelow -eq 1) 'A click did not reach the window under the water.'
        Write-Host 'Clear   we can see and click through the water'

        # ---- Swimming ----

        Wait-Until { Test-Swims $drawings } 15 'The water is deep, but the raccoon does not swim.'
        if ($Screenshot) { $null = Save-Desktop $Screenshot }
        Assert ('splash' -in @(Get-Heard $Path).Name) 'It fell into the water without a splash.'
        foreach ($try in 1..8) {
            $from = Get-PetRect; $clock.Restart()
            Wait-Briefly 500
            $to = Get-PetRect; $speed = [Math]::Abs($to.Left - $from.Left) / $clock.Elapsed.TotalSeconds
            $deep = $to.Bottom - (Get-WaterLine)
            if ([Math]::Abs($speed - 60) -le 6 -and [Math]::Abs($deep - 32) -le 2) { break }
            Assert ($try -lt 8) "It should swim 60 pixels per second with its feet 32 pixels deep, but it makes $([Math]::Round($speed)), $deep pixels deep."
        }
        Write-Host "Swims   $([Math]::Round($speed)) pixels per second, up to its chin in the water"
        $form.Close()

        # The box floats, and we can take hold of it under water.
        Wait-Until { [Native]::IsWindowVisible((Get-Box)) -and [Math]::Abs((Get-BoxRect).Bottom - (Get-WaterLine) - 20) -le 2 } 12 'There is no box that floats.'
        Assert (Push-Box 8) 'It did not get out of the water and onto the box.'
        [Native]::mouse_event(4, 0, 0, 0, [UIntPtr]::Zero)
        foreach ($thing in 'Raxcoon', 'RaxcoonSnack', 'RaxcoonBin', 'RaxcoonBox') {
            $window = [Native]::FindWindow($thing, [NullString]::Value)
            Assert ($window -ne [IntPtr]::Zero) "Test setup failed: there is no $thing."
            Assert ([Native]::InFront((Get-Sea), $window)) "$thing does not get wet. It is in front of the water."
        }
        Write-Host 'Floats  the box does, and it carries the raccoon'

        # ---- A wet doughnut, and then five dry ones ----

        $lift = New-StandIn 300 ($floor - 20) 800 120
        Fetch-Doughnut $lift
        $lift.Hide()
        Wait-Until { Test-Swims $drawings } 4 'We took the window away, but it did not fall into the water.'
        Wait-Until { Test-Delivered } 2 'It swims, but it still has the doughnut.'
        Assert ((Get-RectOf (Get-Snack)).Top -lt ($area.Top + $area.Bottom) / 2) 'There is no new doughnut in the upper half.'
        $lift.Show()
        for ($i = 1; $i -le 5; $i++) {
            $sign = if ($i -lt 5) { "$i/5" } else { 'YAY' }
            # It walks on while we carry it, and a floating box is as good as a window to
            # it, until the box falls apart. So begin each trip in the middle of the
            # window, and come down to the bin from above.
            for ($try = 1; $true; $try++) {
                try {
                    $lift.Hide()
                    Wait-Until { Test-Swims $drawings } 7 'There is nothing under it but water, but it does not swim.'
                    $lift.Show()
                    Fetch-Doughnut $lift
                    $bin = Get-RectOf (Get-Bin)
                    Assert ([Math]::Abs($bin.Bottom - (Get-WaterLine) - 4) -le 2) "The bin should float, but it stands $($bin.Bottom - (Get-WaterLine)) pixels deep."
                    Carry-On $lift $bin.Left ($bin.Top - 100) -ToBin
                    Carry-On $lift $bin.Left ($bin.Top - 12) -ToBin
                }
                catch { if ($try -ge 8) { throw }; Write-Host "Again   $_"; continue }

                # The doughnut is gone. In the bin, or in the water? It may have climbed
                # out again already, so ask the sign, and listen for a splash.
                $gone = [Diagnostics.Stopwatch]::StartNew()
                while (($says = Read-Sign) -ne $sign -and $gone.ElapsedMilliseconds -lt 1000) { Start-Sleep -Milliseconds 20 }
                if ($says -eq $sign) { break }
                $last = @(Get-Heard $Path | Where-Object { $_.Name -in 'grab', 'splash' })[-1].Name
                Assert ($last -eq 'splash') "Doughnut number $i is in the bin, but the sign says $says and not $sign."
                Assert ($try -lt 8) "It fell into the water $try times."
                Write-Host 'Again   it fell into the water on the way to the bin'
            }
            if ($Screenshot -and $i -eq 3) { $null = Save-Desktop ($Screenshot -replace '\.png$', '-fishing.png') }
        }
        $over = [Diagnostics.Stopwatch]::StartNew()
        Write-Host 'Won     the fifth night with a window for a boat. The wet doughnut did not count'
        # If we closed the last window, a new box would come. So only put it away.
        $lift.Top = $floor + 10
        Wait-Until { -not [Native]::IsWindowVisible((Get-Sea)) } 3 'The water does not go away.'
        $seconds = [Math]::Round($over.Elapsed.TotalSeconds, 1)
        Wait-Until { (Get-PetRect).Bottom -eq $floor } 1 'The water is gone, but the raccoon is not on the floor.'
        Write-Host "Drains  within $seconds seconds"
        Assert-CleanEnding 'hatCaptain' 'pile3' $over
        $title = Read-Title
        Assert ($title -eq 'Play night 1: one doughnut (3 of 3 stars)') "After the last night comes the first, but the menu says: $title."
        $now = [Native]::GetGuiResources($process.Handle, 0)
        Assert ($now -eq $pictures) "It had $pictures pictures, brushes and so on before the flood, and $now after it."
        $saved = [IO.File]::ReadAllBytes($saveFile)
        Assert ($saved[4] -eq 0 -and $saved[8] -eq 5 -and $saved[12] -eq 15 -and $saved[20] -in 1, 2, 3) "It should have saved the last night, but the file says $(Read-Save)."
        Assert (-not $process.HasExited) "It ended with code $($process.ExitCode)."
        Write-Host "Passed  $Path"
    }
    catch {
        if ($Screenshot) { $null = Save-Desktop $Screenshot }
        throw
    }
    finally {
        [Native]::mouse_event(4, 0, 0, 0, [UIntPtr]::Zero)
        $form.Close()
        if ($lift) { $lift.Close() }
        if (-not $process.HasExited) { $process.Kill() }
    }
}

function Test-Touch($Path) {
    Clear-Desktop
    $floor = Get-Floor
    $drawings = @(Get-Drawings)
    # Somebody is writing in a window behind it. As in Behaviour, it has no edge to
    # land on.
    $form = New-StandIn 120 0 420 ($floor + 40)
    $box = New-Object System.Windows.Forms.TextBox
    $box.Dock = 'Top'
    $form.Controls.Add($box)
    $textbox = $box.PointToScreen([System.Drawing.Point]::new(50, 8))
    Click-At $textbox.X $textbox.Y
    Assert ([Native]::GetForegroundWindow() -eq $form.Handle) 'Test setup failed: the stand-in window has no focus.'
    $process = Start-Pet $Path
    try {
        Wait-Until { (Get-PetRect).Bottom -eq $floor } 5 'It did not land on the taskbar.'
        $clock = [Diagnostics.Stopwatch]::StartNew()
        Wait-Until { Test-Look (Get-Snack) 'dream' } 2 'It has landed, but it does not show what to click.'
        Wait-Briefly 500
        $pet = Get-PetRect
        $dream = Get-RectOf (Get-Snack)
        Assert ($dream.Left -eq $pet.Left -and $dream.Top -eq $pet.Top - 56) "The dream is at $($dream.Left),$($dream.Top), and the raccoon at $($pet.Left),$($pet.Top)."
        Wait-Until { -not [Native]::IsWindowVisible((Get-Snack)) } 13 'The dream never ends.'
        $seconds = [Math]::Round($clock.Elapsed.TotalSeconds, 1)
        Assert ($seconds -ge 9.5) "The dream was over after $seconds seconds, expected 10."
        Write-Host "Dreams  of a doughnut when it has landed, for $seconds seconds"

        # Pass over it on the way to somewhere else. That is not stroking.
        for ($x = 0; $x -lt 64; $x += 8) {
            $null = [Native]::SetCursorPos($pet.Left + $x, $pet.Top + 24)
            Start-Sleep -Milliseconds 20
        }
        $null = [Native]::SetCursorPos(500, 100)
        Wait-Briefly 300
        $look = [Native]::Look((Get-Pet), $drawings).Name
        Assert ($look -notlike 'happy?') 'It is pleased although the mouse only came past.'
        Wait-Briefly 2000                               # it forgets that after 1.5 seconds

        # Stroke it across the face.
        for ($i = 0; $i -lt 60; $i++) {
            $null = [Native]::SetCursorPos($pet.Left + 30 + [Math]::Abs($i % 12 - 6) * 4, $pet.Top + 24)
            Start-Sleep -Milliseconds 20
        }
        $look = [Native]::Look((Get-Pet), $drawings).Name
        Assert ($look -like 'happy?') "We stroked it, but it looks like this: $look."
        if ($Screenshot) { $null = Save-Desktop $Screenshot }
        $clock.Restart()
        Wait-Until { [Native]::Look((Get-Pet), $drawings).Name -eq 'idle' } 5 'It never gets over the stroking, with the mouse lying still on it.'
        $seconds = [Math]::Round($clock.Elapsed.TotalSeconds, 1)
        Assert (-not [Native]::IsWindowVisible((Get-Snack))) 'Stroking it is not clicking it.'
        Write-Host "Pleased when somebody strokes it, and for $seconds seconds more"

        Click-At ($pet.Left + 32) ($pet.Top + 45) -Right
        Wait-Until { Test-MenuOpen } 3 'Right-clicking the raccoon did not open the menu.'
        $line = [Native]::MenuText(0)
        Assert ($line -like 'Play night 1: *') "The menu says: $line."
        [System.Windows.Forms.SendKeys]::SendWait('{ESC}')
        Wait-Until { -not (Test-MenuOpen) } 3 'Escape did not close the menu.'
        Assert (-not [Native]::IsWindowVisible((Get-Bin))) 'Closing the menu began a round.'
        [System.Windows.Forms.SendKeys]::SendWait('still typing')
        Wait-Briefly 200
        Assert ($box.Text -eq 'still typing') "The menu is closed, but the keyboard did not go back to where it was. The box says '$($box.Text)'."
        Write-Host 'Menu    opens on the raccoon, too, and gives the keyboard back when it closes'

        Click-At ($pet.Left + 32) ($pet.Top + 45)
        Assert ([Native]::GetForegroundWindow() -eq $form.Handle) 'It took focus when clicked.'
        Assert (-not [Native]::IsWindowVisible((Get-Bin))) 'One click began a round. It should take two.'
        Start-Dream 1
        Assert ([Native]::GetForegroundWindow() -eq $form.Handle) 'The dream took focus when clicked.'
        Assert (Test-Look (Get-Snack) 'snack') 'The dream did not become a real doughnut.'
        Assert ([Native]::InFront((Get-Bin), (Get-Pet))) 'Now that we have clicked on the raccoon, it can hide the countdown.'
        $heard = (@(Get-Heard $Path).Name | Where-Object { $_ -notmatch 'box|step' }) -join ' '
        Assert ($heard -like 'fall land play*') "This is not how it should sound: $heard."
        Write-Host 'Plays   after a click on it and a click on its dream, and never takes focus'

        # Now it has work to do.
        $clock.Restart()
        while ($clock.Elapsed.TotalSeconds -lt 1.5) {
            $pet = Get-PetRect
            $null = [Native]::SetCursorPos($pet.Left + 30 + [Math]::Abs($clock.ElapsedMilliseconds / 20 % 12 - 6) * 4, $pet.Top + 24)
            Start-Sleep -Milliseconds 20
        }
        $look = [Native]::Look((Get-Pet), $drawings).Name
        Assert ($look -notlike 'happy?') 'It stops playing to be stroked.'
        Click-At ((Get-PetRect).Left + 32) ((Get-PetRect).Top + 45)
        Assert (-not (Test-Look (Get-Snack) 'dream')) 'It dreams during a round.'
        Assert (-not $process.HasExited) "It ended with code $($process.ExitCode)."
        Write-Host 'Busy    during a round, whatever we do to it'
        Write-Host "Passed  $Path"
    }
    catch {
        if ($Screenshot) { $null = Save-Desktop $Screenshot }
        throw
    }
    finally {
        $form.Close()
        if (-not $process.HasExited) { $process.Kill() }
    }
}

# Where our icon is on the screen, or nothing if there is no icon.
# Lifts the raccoon up to a place and keeps the button pressed. Says where it
# took hold of it.
function Lift-Raccoon($Left, $Top, $Steps = 30) {
    $hold = Grab-Thing (Get-Pet) @(@(32, 45), @(40, 30))
    $pet = Get-PetRect
    Move-Mouse ($pet.Left + $hold[0]) ($pet.Top + $hold[1]) ($Left + $hold[0]) ($Top + $hold[1]) $Steps
    $hold
}

function Test-Carry($Path) {
    Clear-Desktop
    $floor = Get-Floor
    $drawings = @(Get-Drawings)
    $process = Start-Pet $Path
    $forms = @()
    $down = $false
    try {
        Wait-Until { (Get-PetRect).Bottom -eq $floor } 5 'It did not land on the taskbar.'
        $focus = [Native]::GetForegroundWindow()
        $down = $true
        $hold = Lift-Raccoon 400 200
        $pet = Get-PetRect
        Assert ($pet.Left -eq 400 -and $pet.Top -eq 200) "We hold it at 400,200, but it is at $($pet.Left),$($pet.Top)."
        $look = [Native]::Look((Get-Pet), $drawings).Name
        Assert ($look -like 'held?') "We hold it up, but it looks like this: $look."

        # It cannot be lost. Drag it into the corners, and it stays on the screen.
        $null = [Native]::SetCursorPos(0, 0)
        Wait-Briefly 200
        $pet = Get-PetRect
        Assert ($pet.Left -eq 0 -and $pet.Top -ge -32 -and $pet.Top -le 0) "In the corner at the top, it is at $($pet.Left),$($pet.Top)."
        $null = [Native]::SetCursorPos(5000, 5000)
        Wait-Briefly 200
        $pet = Get-PetRect
        $width = [System.Windows.Forms.Screen]::PrimaryScreen.Bounds.Width
        Assert ($pet.Right -eq $width -and $pet.Bottom -eq $floor) "In the corner at the bottom, its feet are at $($pet.Right),$($pet.Bottom)."
        $null = [Native]::SetCursorPos(400 + $hold[0], 200 + $hold[1])
        Wait-Briefly 100
        [Native]::mouse_event(4, 0, 0, 0, [UIntPtr]::Zero)
        $down = $false
        Wait-Until { (Get-PetRect).Bottom -eq $floor } 3 'We let go, but it did not fall.'
        Assert ((Get-PetRect).Left -eq 400) 'It did not fall straight down.'
        Write-Host 'Lifts   off the floor with the mouse, hangs there, and falls when let go'

        # Three windows next to each other, like steps, with small gaps.
        $one = [int]($width / 4); $two = [int]($width * 0.72)
        $forms = @(
            New-ExactStandIn 0 37 $one ($floor - 90)
            New-ExactStandIn ($one + 4) 88 $two ($floor - 90)
            New-ExactStandIn ($two + 8) 122 $width ($floor - 90)
        )
        $tops = @($forms | ForEach-Object { [Native]::Visible($_.Handle) })
        $focus = [Native]::GetForegroundWindow()
        $down = $true
        $null = Lift-Raccoon 400 20
        [Native]::mouse_event(4, 0, 0, 0, [UIntPtr]::Zero)
        $down = $false
        $let = Get-Now
        Wait-Until { (Get-PetRect).Bottom -eq 88 } 3 "We dropped it on a window, but its feet are at $((Get-PetRect).Bottom), not at 88."
        Write-Host 'Drops   onto the window we hold it over'

        # Now leave it alone and watch.
        $null = [Native]::SetCursorPos($width / 2, $floor - 150)
        $clock = [Diagnostics.Stopwatch]::StartNew()
        $visits = @(1); $looks = @{}; $seenTop = $false
        $busy = [Native]::Busy($process.Handle)
        while (($visits -join '') -notmatch '0.*2.*0|2.*0.*2') {
            Assert ($clock.Elapsed.TotalSeconds -lt 100) "After 100 seconds it has only been on these windows: $($visits -join ', ')."
            $pet = Get-PetRect
            Assert ($pet.Bottom -lt 200) "It fell off. Its feet are at $($pet.Left + 32),$($pet.Bottom), and it was on these windows: $($visits -join ', ')."
            for ($i = 0; $i -lt 3; $i++) {
                $middle = $pet.Left + 32
                if ($pet.Bottom -eq $tops[$i].Top -and $middle -ge $tops[$i].Left -and $middle -lt $tops[$i].Right) {
                    if ($visits[-1] -ne $i) { $visits += $i }
                    $look = [Native]::Look((Get-Pet), $drawings).Name
                    $looks["$i $look"] = $true
                    if ($Screenshot -and $i -eq 0 -and -not $seenTop) { $seenTop = $true; $null = Save-Desktop $Screenshot }
                }
            }
            Start-Sleep -Milliseconds 15
        }
        $seconds = [Math]::Round($clock.Elapsed.TotalSeconds)
        $percent = [Math]::Round(([Native]::Busy($process.Handle) - $busy) / $clock.ElapsedMilliseconds * 100, 2)
        Write-Host "Walks   along all three, in this order: $($visits -join ', '). That took $seconds seconds"
        Write-Host "Cost    $percent percent of one processor core during the walk"
        Assert ($percent -le 5) 'Too busy for a walk.'
        Assert ($looks['0 crawl1'] -and $looks['0 crawl2']) "On the left one there is no room to stand, but it looked like this: $($looks.Keys -join ', ')."
        Assert ($looks['1 walk1'] -and $looks['1 walk2'] -and $looks['1 idle']) "On the middle one it looked like this: $($looks.Keys -join ', ')."
        for ($i = 0; $i -lt 3; $i++) {
            $seen = [Native]::Visible($forms[$i].Handle)
            Assert ($seen.Left -eq $tops[$i].Left -and $seen.Top -eq $tops[$i].Top) "It moved window $i. Nobody may do that but you."
        }
        Assert ([Native]::GetForegroundWindow() -eq $focus) 'It took focus.'
        $heard = @(Get-Heard $Path | Where-Object { $_.Time -gt $let + 1 }).Name
        $hops = @($heard | Where-Object { $_ -eq 'hop' }).Count
        Assert ($hops -ge $visits.Count - 1) "It was on $($visits.Count) windows one after the other, but hopped only $hops times."
        Assert ('fall' -notin $heard) 'It screams when it hops. It is braver than that.'
        Write-Host "Hops    from one to the next, $hops times, and crawls where it cannot stand"

        # Click it, and it waits until you have clicked its dream, too.
        Wait-Until { (Get-PetRect).Bottom -eq 88 -or (Get-PetRect).Bottom -eq 122 } 60 'It does not come back to where we can click it.'
        $before = Get-PetRect
        $null = [Native]::SetCursorPos($before.Left + 32, $before.Top + 45)
        Wait-Until { $a = (Get-PetRect).Left; Start-Sleep -Milliseconds 120; $a -eq (Get-PetRect).Left } 3 'It does not stop for a mouse on its fur.'
        $pet = Get-PetRect
        Click-At ($pet.Left + 32) ($pet.Top + 45)
        Wait-Until { Test-Look (Get-Snack) 'dream' } 1 'We clicked it, but it does not dream.'
        $pet = Get-PetRect
        Wait-Briefly 1500
        Assert ((Get-PetRect).Left -eq $pet.Left) 'It runs away with its dream.'
        Start-Dream 1
        Write-Host 'Waits   when there is a mouse on its fur, and while it dreams'

        # In a round, your hands are too good. It has to walk.
        Wait-Until { [Native]::Look((Get-Pet), $drawings).Name -notlike 'fall?' } 5 'It never lands.'
        $down = $true
        $null = Grab-Thing (Get-Pet) @(@(32, 45), @(40, 30))
        $held = Get-PetRect
        for ($i = 1; $i -le 20; $i++) {
            $null = [Native]::SetCursorPos($held.Left + 32, $held.Top + 45 + 10 * $i)
            Start-Sleep -Milliseconds 16
            Assert ([Native]::Look((Get-Pet), $drawings).Name -notlike 'held?') 'We picked it up during a round.'
        }
        Write-Host 'Busy    during a round, and nobody can pick it up'
        Assert (-not $process.HasExited) "It ended with code $($process.ExitCode)."
        Write-Host "Passed  $Path"
    }
    finally {
        if ($down) { [Native]::mouse_event(4, 0, 0, 0, [UIntPtr]::Zero) }
        foreach ($form in $forms) { $form.Close() }
        if (-not $process.HasExited) { $process.Kill() }
    }
}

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

# How many dots have the pink of the raccoon's ears? Windows' own plain icon has
# none, and neither has the taskbar.
function Measure-Pink($Image) {
    $count = 0
    for ($y = 0; $y -lt $Image.Height; $y++) {
        for ($x = 0; $x -lt $Image.Width; $x++) {
            $dot = $Image.GetPixel($x, $y)
            if ($dot.A -eq 255 -and [Math]::Abs($dot.R - 0xD9) + [Math]::Abs($dot.G - 0x9A) + [Math]::Abs($dot.B - 0x9A) -lt 24) { $count++ }
        }
    }
    $count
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

        $inFolder = Measure-Pink ([System.Drawing.Icon]::ExtractAssociatedIcon($Path).ToBitmap())
        Assert ($inFolder -gt 10) 'The .exe does not have the face of the raccoon.'
        Show-Icon
        $rect = Get-IconRect $window
        $image = New-Object System.Drawing.Bitmap ($rect.Right - $rect.Left), ($rect.Bottom - $rect.Top)
        [System.Drawing.Graphics]::FromImage($image).CopyFromScreen($rect.Left, $rect.Top, 0, 0, $image.Size)
        $nearClock = Measure-Pink $image
        Assert ($nearClock -ge 4) "The icon near the clock is not the raccoon: $nearClock pink dots."
        Write-Host "Face    in the folder and near the clock, with $inFolder and $nearClock dots of pink ear"
        Open-Menu $window
        Assert ([Native]::GetForegroundWindow() -eq $window) 'The menu opened without focus, so it would not close properly.'
        if ($Screenshot) { $null = Save-Desktop $Screenshot }
        Click-At 500 400
        Wait-Until { -not (Test-MenuOpen) } 3 'The menu stayed open after a click elsewhere.'
        Assert (-not $process.HasExited) 'Closing the menu ended the program.'
        # The click on the icon gave the keyboard to the taskbar. Giving it back
        # there would do nobody any good, and bring up the tooltip of Start.
        Open-Menu $window
        [System.Windows.Forms.SendKeys]::SendWait('{ESC}')
        Wait-Until { -not (Test-MenuOpen) } 3 'Escape did not close the menu.'
        Wait-Briefly 300
        Assert ([Native]::GetForegroundWindow() -ne [Native]::FindWindow('Shell_TrayWnd', [NullString]::Value)) 'Closing the menu of the icon put the keyboard into the taskbar.'
        Write-Host 'Menu    opens from the icon, and closes on a click elsewhere'

        # Sound is the second line. Switching it off must stop what is playing, and
        # switching it on must make a sound.
        foreach ($expected in 'stop', 'grab') {
            Open-Menu $window
            Assert ([Native]::Checked(1) -eq ($expected -eq 'stop')) 'The check mark next to Sound is wrong.'
            [System.Windows.Forms.SendKeys]::SendWait('{DOWN}{DOWN}{ENTER}')
            Wait-Until { -not (Test-MenuOpen) } 3 'Choosing Sound did not close the menu.'
            Wait-Briefly 300
            if ($expected -eq 'stop') { Assert (-not (Test-Awake $Path)) 'Sound is off, but something is still playing.' }
            else {
                $heard = @(Get-Heard $Path)
                Assert ($heard[-1].Name -eq $expected -and (Test-Awake $Path)) "After choosing Sound we heard '$($heard[-1].Name)', expected '$expected'."
            }
        }
        Write-Host 'Sound   goes off and on again, and so does its check mark'

        $second = Start-Process $Path -PassThru -WorkingDirectory (Split-Path $Path)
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
        [System.Windows.Forms.SendKeys]::SendWait('{UP}{ENTER}')       # the last line is Quit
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
    Clear-Desktop
    $drawings = @(Get-Drawings)
    $process = Start-Pet $Path
    $film = @()
    try {
        Wait-Until { (Get-PetRect).Bottom -eq (Get-Floor) } 5 'It did not land on the taskbar.'
        $landed = [Diagnostics.Stopwatch]::StartNew()
        $window = [Native]::FindWindow('RaxcoonTray', [NullString]::Value)
        Show-Icon
        Open-Menu $window
        Wait-Briefly 20000
        Assert (-not $process.HasExited) "It ended with code $($process.ExitCode) while its menu was open."
        Assert (Test-MenuOpen) 'The menu closed by itself.'
        [System.Windows.Forms.SendKeys]::SendWait('{ESC}')
        Wait-Until { -not (Test-MenuOpen) } 3 'Escape did not close the menu.'

        # Two minutes in which nothing happens to it, menu included.
        do {
            Wait-Briefly 500
            Assert (-not $process.HasExited) "It ended by itself with code $($process.ExitCode)."
            Assert ($landed.Elapsed.TotalSeconds -lt 130) "It is still awake after two quiet minutes. It looks like this: $([Native]::Look((Get-Pet), $drawings).Name). We heard: $((Get-Heard $Path).Name -join ' ')."
        } until ([Native]::Look((Get-Pet), $drawings).Name -like 'sleep?')
        $seconds = [Math]::Round($landed.Elapsed.TotalSeconds)
        Assert ($seconds -ge 118 -and $seconds -le 124) "It fell asleep after $seconds seconds, expected 120."
        $process.Refresh()
        Assert $process.Responding 'It stopped responding.'
        Write-Host "Stays   and falls asleep after $seconds quiet seconds"

        $before = [Native]::Busy($process.Handle)
        Wait-Briefly 5000
        $percent = [Math]::Round(([Native]::Busy($process.Handle) - $before) / 50, 3)
        $film = @([Native]::Film((Get-Pet), $drawings, 3000))
        Assert ('sleep1' -in $film.Name -and 'sleep2' -in $film.Name) "It does not breathe. We saw: $($film.Name -join ', ')."
        Assert (@($film | Where-Object { $_.Name -like 'sleep?' -and $_.Feet -ne (Get-Floor) }).Count -eq 0) 'It sleeps in mid-air.'
        Write-Host "Sleeps  breathing in and out, using $percent percent of one processor core"
        Assert ($percent -le 0.5) 'Too busy for a sleeping raccoon.'
        $heard = (@(Get-Heard $Path).Name | Where-Object { $_ -ne 'box' }) -join ' '
        Assert ($heard -eq 'fall land nap') "It should lie down with one rustle and sleep in silence, but we heard: $heard."
        Write-Host 'Heard   one rustle in over two minutes'

        Open-Menu $window
        [System.Windows.Forms.SendKeys]::SendWait('{DOWN}{ENTER}')
        Wait-Until { [Native]::Look((Get-Pet), $drawings).Name -like 'walk?' } 5 'Choosing Play did not wake it up.'
        Assert ('play' -in @(Get-Heard $Path).Name) 'Choosing Play made no sound.'
        Write-Host 'Wakes   when it is time to play'
        Write-Host "Passed  $Path"
    }
    catch {
        if ($Screenshot) { $null = Save-Desktop $Screenshot }
        $film = @()
        throw
    }
    finally {
        if ($Screenshot -and $film) { Save-Strip @($film | Group-Object Name | ForEach-Object { $_.Group[-1] }) $Screenshot }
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

$copy = if ($Check -notin 'Behaviour', 'Gravity', 'Windows', 'Frozen') { Get-ListeningCopy $Exe }
try {
    switch ($Check) {
        'Behaviour' { Assert-Recordings $Exe; Assert-IgnoresStrangers $Exe; Test-Behaviour $Exe }
        'Gravity' { Test-Gravity $Exe }
        'Windows' { Test-Windows $Exe }
        'Box' { Test-Box $copy }
        'Poses' { Test-Poses $copy }
        'Win' { Test-Win $copy }
        'Lose' { Test-Lose $copy }
        'Nights' { Test-Nights $copy }
        'Portals' { Test-Portals $copy }
        'Flood' { Test-Flood $copy }
        'Save' { Test-Save $copy }
        'Touch' { Test-Touch $copy }
        'Carry' { Test-Carry $copy }
        'Tray' { Test-Tray $copy }
        'Stays' { Test-Stays $copy }
        'Frozen' { Test-Frozen $Exe }
    }
}
catch {
    # A check that fails once in fifty times has to explain itself the first time.
    if ($copy) {
        $heard = @(Get-Heard $copy | Where-Object { $_.Name -notlike 'step?' })
        Write-Host "Heard   until it failed: $(($heard | Select-Object -Last 15 | ForEach-Object { '{0} {1:0.0}' -f $_.Name, ($_.Time - $heard[0].Time) }) -join ', '), and it failed at $([Math]::Round((Get-Now) - $heard[0].Time, 1))"
        # It should make a step every 0.27 seconds, or stand still for a reason.
        $steps = @(Get-Heard $copy | Where-Object { $_.Name -like 'step?' })
        Write-Host "Gaps    between its steps: $((1..$steps.Count | Where-Object { $steps[$_].Time - $steps[$_ - 1].Time -gt 0.3 } | ForEach-Object { '{0:0.0}+{1:0.00}' -f ($steps[$_ - 1].Time - $heard[0].Time), ($steps[$_].Time - $steps[$_ - 1].Time) }) -join ' ')"
    }
    throw
}
