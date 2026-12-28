# Raxcoon: a desktop raccoon in pure x64 assembly

RAX (the x64 register) + raccoon.

A small pixel raccoon that lives on the Windows desktop. It walks along the tops of open windows, falls when a window closes, chases the cursor, and sleeps when the user is idle. One small `.exe`, written in x64 assembly, using only DLLs that ship with Windows.

## How to work with me

I have never written assembly, and learning it is half the point.

1. Do one milestone at a time. Stop after each one, show me how to see it working, and wait for my go-ahead.
2. After each milestone, add a short section to `NOTES.md`: what is new, which registers and instructions matter, and one bug you hit or avoided. Use small examples.
3. Leave me one small exercise per milestone, marked `; YOUR TURN` in the code. The build must work without it. Review my attempt when I ask.
4. Comment why, not what. Every procedure starts with a header listing its inputs, output, and the registers it changes.
5. Commit after each milestone. Do not push, create a repository, or publish a release unless I ask.
6. If something in this plan turns out to be wrong, tell me and propose a fix. Do not work around it silently.

## Rules

- **Windows only.** Windows 10 and 11, x64. No WSL, no Linux tools.
- **Assembly only** for the program. PowerShell is allowed for build, sprite conversion and test scripts.
- **No C runtime and no third-party libraries.** Link with `/NODEFAULTLIB`.
- **Size target:** under 20 KB for the release `.exe`. Print the size on every build. This is a goal, not a measured fact, so report the real number.
- **CPU target:** under 1% while walking, near 0% while asleep.
- **Never run as administrator.**
- **Privacy:** no network, no keyboard or mouse hooks, no reading of window titles or contents. The program needs only window positions, cursor position and idle time.
- **No packers** such as UPX or Crinkler. Small unsigned assembly programs already risk antivirus false positives, and packing makes that worse. Never tell users to turn off antivirus.
- **Original art only.** Do not copy sprites or characters from other games or desktop pets.
- Everything must be free, with no card needed.

## Tools

- Visual Studio Build Tools with the C++ x64 tools and a Windows SDK. This provides `ml64.exe`, `link.exe` and `rc.exe`.
- WinDbg for debugging.
- Git and PowerShell.

Check what is already installed before installing anything. Tell me the download size and ask first.

## Layout

```
raxcoon/
  build.ps1            build.ps1 [-Release] [-Run] [-Test]
  src/
    main.asm           entry point, message loop, shutdown
    window.asm         layered window and drawing
    world.asm          finds surfaces to stand on
    physics.asm        gravity, landing, throwing
    brain.asm          state machine
    sprites.asm        frame lookup, scaling, flipping
    tray.asm           tray icon and menu
    selftest.asm       tests, debug build only
    win64.inc          constants, structures, macros
    raxcoon.rc         version info, icon, manifest
    raxcoon.manifest   PerMonitorV2 DPI awareness, asInvoker
  sprites/*.txt        text-grid pixel art
  tools/sprites.ps1    turns sprites/*.txt into src/sprites.inc
  NOTES.md
  README.md
```

## Technical decisions

### x64 calling convention

This is the most common source of crashes. Follow it everywhere.

- First four integer arguments: `rcx`, `rdx`, `r8`, `r9`. The fifth starts at `[rsp+20h]` at the moment of the call.
- Reserve 32 bytes of shadow space for every call.
- `rsp` must be 16-byte aligned at every `call`. On entry to a procedure it is off by 8.
- Preserve `rbx`, `rbp`, `rdi`, `rsi`, `r12` to `r15`, and `xmm6` to `xmm15`.
- Use `PROC FRAME` with correct unwind directives for every non-leaf procedure, above all for callbacks that Windows calls.
- `ml64` has no `INVOKE`. Write one small, documented macro for API calls and use it everywhere.
- In debug builds, check stack alignment inside that macro.

### Window

- Borderless popup with `WS_EX_LAYERED`, `WS_EX_TOPMOST`, `WS_EX_TOOLWINDOW` and `WS_EX_NOACTIVATE`.
- Draw into a 32-bit top-down DIB with premultiplied alpha, then call `UpdateLayeredWindow`.
- Fully transparent pixels should let clicks through to the window beneath. Verify this in milestone 1.
- The pet must never take keyboard focus.

### Timing

- Wait with `MsgWaitForMultipleObjectsEx`. Never spin.
- Measure time with `QueryPerformanceCounter`.
- Run physics at a fixed 60 steps per second. Cap catch-up steps so waking from sleep does not cause a jump.
- Redraw only when the frame or position changes. Slow the loop down while asleep.

### Finding surfaces

- Call `EnumWindows` about 10 times per second. It lists top-level windows from front to back.
- Skip windows that are hidden, minimised, cloaked (`DWMWA_CLOAKED`), tool windows, tiny, or our own.
- Get visible bounds from `DWMWA_EXTENDED_FRAME_BOUNDS`. `GetWindowRect` includes invisible borders and makes the pet float.
- Each window's top edge is a platform. Cut away the parts hidden by windows in front of it.
- Ignore edges with too little room above them, such as maximised windows.
- The floor is the bottom of the monitor's work area, so the pet stands on the taskbar.
- Use fixed-size tables with bounds checks. No heap allocation in the main loop.

### Physics

- Fixed-point 16.16 integers for position and speed.
- Land only when moving down and the feet cross an edge between two steps. This stops the pet passing through at high speed.
- While standing, remember the window handle and move with that window. If it closes, hides or jerks away fast, fall.

### Brain

One state at a time: `FALL`, `LAND`, `IDLE`, `WALK`, `SIT`, `CHASE`, `SLEEP`, `DRAGGED`. Keep transitions in a data table, not scattered branches. Use a small seeded random generator so tests repeat exactly.

### Sprites

- 32x32 pixels, 16 colours, stored at 4 bits per pixel.
- Scale by whole numbers only, chosen from the monitor's DPI.
- Draw facing right and mirror in code for left.
- Text files use one character per pixel, so the art is easy to edit and review.

## Milestones

### 0. Toolchain

Build an `.exe` that shows a message box.

Done when: `build.ps1 -Run` shows it, the program exits with code 0, and the size is printed.

### 1. A square on the desktop

A 64x64 coloured square with transparent corners. Tray icon with Quit. Only one copy can run.

Done when: clicks pass through the transparent corners, typing in Notepad is never interrupted, and Quit leaves no process or tray icon behind.

### 2. Gravity

The square falls and lands on the taskbar.

Done when: it falls at the same speed on 60 Hz and faster screens, and rests without jitter.

### 3. Land on windows

The square lands on Notepad's top edge, rides along when Notepad is dragged, and falls when Notepad closes or is minimised.

Done when: it sits exactly on the visible edge, and never stands on an edge hidden behind another window.

**Decision point.** This is the core of the project. Ask me whether it is fun before going further.

### 4. Become a raccoon

Sprites for idle, walk, fall, land, sit and sleep. Show me the art as an enlarged image before wiring it in.

Done when: feet touch the surface in every frame, and both directions look right.

### 5. Personality

Random walks, sitting on window corners, chasing a nearby cursor, and sleeping after two minutes without input. Wakes with a stretch when the user returns.

Done when: all states can be reached, and it is never stuck in one for an hour-long run except sleep.

### 6. Pick up and throw

Drag the raccoon with the mouse. Let go to throw it. It bounces once, then lands dizzy.

Done when: it cannot be lost off-screen.

### 7. Behave well

Several monitors, mixed DPI, taskbar on any side, monitor unplugged while running. Hide during full-screen apps and presentations. Tray options: pause, size, and start with Windows (off by default, current user only).

Done when: handle and memory counts stay flat over a one-hour run.

### 8. Ready for GitHub

README with a GIF at the top, the real `.exe` size, build steps, and an honest note about antivirus warnings on unsigned programs. MIT licence. GitHub Actions workflow that builds and tests on Windows.

Done when: a clean clone builds with one command.

### Ideas for later, not now

Climbing window sides, stealing a dropped file icon as a pretend toy (never touch the real file), several raccoons, sounds, seasonal hats.

## Testing

You cannot see my screen, so make the program check itself.

- `raxcoon.exe --selftest` in debug builds runs without a window and returns a non-zero exit code on failure.
- Test at least: landing at high speed, edges hidden by other windows, a window closing underfoot, a moving window, overflowing the platform table, negative monitor coordinates, and mirrored sprites.
- Debug builds log state changes with `OutputDebugStringA`.
- After milestones 1 to 7, give me a manual checklist of at most five steps.
- If it crashes, use WinDbg to find the faulting instruction. Do not guess and patch.

## Prior art

Desktop pets are an old idea. The eSheep remake, for example, already falls to the taskbar and detects windows. Do not claim to be the first. What stands out here is pure assembly, tiny size, readable code and personality.

## Start

Read this whole file. List anything you think is wrong or risky. Then check my installed tools and begin milestone 0.
