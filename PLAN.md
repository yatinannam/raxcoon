# Raxcoon: a desktop game in pure x64 assembly

RAX (the x64 register) + raccoon.

A small pixel raccoon that lives on the Windows desktop. In the game, Trash Night, the open windows are the level: the raccoon walks by itself, and the player drags windows around to build its path to the snacks. Between rounds it is a desktop pet that chases the cursor and sleeps when the user is idle. One small `.exe`, written in x64 assembly, using only DLLs that ship with Windows.

## How to work with me

I have never written assembly, and learning it is half the point.

1. Do one milestone at a time. Stop after each one, show me how to see it working, and wait for my go-ahead.
2. Document as we go. After each milestone, add a short section to `NOTES.md`: what is new, which registers and instructions matter, and one bug you hit or avoided. Use small examples. Keep one page per source file in `docs/`, keep the README fun and true, and refresh the Graphify map.
3. Leave me one small exercise per milestone, marked `; YOUR TURN` in the code. The build must work without it. Review my attempt when I ask.
4. Comment why, not what. Every procedure starts with a header listing its inputs, output, and the registers it changes.
5. Commit in small steps and push to `main` on GitHub. The repository is public. Do not publish a release unless I ask.
6. If something in this plan turns out to be wrong, tell me and propose a fix. Do not work around it silently.
7. No emojis anywhere: code, docs, commits or chat.
8. Never put my PC at risk. New code runs on a throwaway virtual machine first (see Safety). Do not run the program on my PC unless I say so for that milestone.

## The game: Trash Night

A round lasts 60 seconds. It starts when the player clicks the raccoon and then the doughnut it dreams of, or from "Play" in the menu.

- There are seven nights. Each wants more snacks than the last or adds a strange new rule. Win one to reach the next.
- Snacks appear one at a time, at different heights on the desktop.
- The raccoon walks along window tops, turns at walls and falls off edges.
- The player drags a window to make a bridge, catch a fall, or lift the raccoon like an elevator.
- The raccoon carries snacks back to its bin on the taskbar.
- The game adds a cardboard box of its own to drag.
- When a round is over, everything goes away and the raccoon takes a nap, next to its stash.
- There are prizes: stars for being quick, a hat for each night, and a stash that grows.

Decisions, and why:

- **The player moves windows and never steers the raccoon.** Steering would need the keyboard, and so would take focus from other apps.
- **It stays a pet between rounds.**
- **It remembers the night, the hat, the stash and the stars, and nothing else.** They are in one file of 24 bytes, `%LOCALAPPDATA%\Raxcoon.save`. This is the only file it may ever write. Agreed on 1 January 2027, when losing a hat had become worse than having a file.
- **No free elevator.** A box that carries the raccoon for ever wins every round. So from night 2 on, boxes fall apart.

## Rules

- **The game never moves, resizes or closes the player's windows.** Only the player does. The game reads where they are, and nothing else about them.
- **Windows only.** Windows 10 and 11, x64. No WSL, no Linux tools.
- **Assembly only** for the program. PowerShell is allowed for build, sprite conversion and test scripts.
- **No C runtime and no third-party libraries.** Link with `/NODEFAULTLIB`.
- **Size target:** under 20 KB for the release `.exe`, not counting recorded sounds, and under 50 KB for those. Print both on every build. This is a goal, not a measured fact, so report the real number. Two exceptions, agreed on 30 December 2026: the icon may go about 2.5 KB over it, and so may the seven nights, by as much as they need. With five nights, prizes, a save file and a raccoon that can be stroked and carried it is 36,896 bytes. Report the real size after each milestone.
- **CPU target:** under 1% while walking, near 0% while asleep.
- **Never run as administrator.**
- **Only listed Windows functions.** `src/allowed-imports.txt` names every function the program may use. The build fails and deletes the `.exe` if it finds another. Never list `LoadLibrary` or `GetProcAddress`, and never use the raw `syscall` instruction, because both get around the list.
- **Privacy:** no network, no keyboard or mouse hooks, no reading of window titles or contents. The program needs only window positions, cursor position and idle time.
- **DLLs only from the Windows folder.** Otherwise a DLL planted next to the `.exe` would run instead. The build checks this too.
- **No packers** such as UPX or Crinkler. Small unsigned assembly programs already risk antivirus false positives, and packing makes that worse. Never tell users to turn off antivirus.
- **Original art only.** Do not copy sprites or characters from other games or desktop pets.
- **Sounds** are home-made, or recordings whose licence allows it: CC0, or CC BY with credit. Write down where each one comes from in `docs/sound.md`. No computer beeps.
- Everything must be free, with no card needed.

## Safety

- The pet is an ordinary program with no administrator rights. It writes one small file with the progress of the game. It changes nothing else on the PC until milestone 8, where "start with Windows" adds one entry for the current user, off by default.
- Every push builds and runs the program on a new Windows virtual machine that GitHub deletes afterwards (`.github/workflows/sandbox.yml`). It also saves screenshots of that machine's desktop.
- `build.ps1` never starts the program unless given `-Run`. `tools/smoke.ps1` refuses to run outside GitHub unless given `-OnThisPc`.
- Windows Sandbox is not available on Windows Home. For hands-on testing away from the real desktop, use a Windows virtual machine in VirtualBox.
- There are always two ways out. Quit in the tray menu is the normal one. If the program gets stuck, a watchdog on a separate thread notices and ends it within about 15 seconds. If either cannot be set up, the pet never appears.

## Tools

- Visual Studio Build Tools with the C++ x64 tools and a Windows SDK. This provides `ml64.exe`, `link.exe` and `rc.exe`. Already installed.
- `cdb.exe` for debugging. It is the command-line version of WinDbg, so it can be scripted. Not installed. Wait until the first crash that needs it.
- Git and PowerShell. Already installed.
- Graphify, for a map of the docs and scripts. It cannot read `.asm` files, so the pages in `docs/` stand in for the assembly code.

Check what is already installed before installing anything. Tell me the download size and ask first.

## Layout

```
raxcoon/
  build.ps1            build.ps1 [-Release] [-Run] [-Test]
  src/
    main.asm           entry point, message loop, shutdown
    window.asm         layered window and drawing
    clock.asm          turns real time into 60 steps per second
    world.asm          finds surfaces to stand on
    physics.asm        gravity, landing, throwing
    brain.asm          state machine
    sprites.asm        frame lookup, scaling, flipping
    tray.asm           tray icon and menu
    box.asm            the cardboard box, and dragging it
    game.asm           rounds, snacks, bin and timer
    nights.asm         what is different every night
    portals.asm        two holes in the desktop, for night 4
    flood.asm          the water, for night 5
    touch.asm          clicking, stroking and carrying the raccoon
    stroll.asm         its walks from window to window
    stash.asm          the doughnuts it has won
    save.asm           remembers the progress, in one small file
    sound.asm          makes some sounds, and plays all of them
    win64.inc          constants, structures, macros
    pet.inc            facts about the raccoon and box that several files need
    raxcoon.rc         version info, icon, manifest
    raxcoon.manifest   PerMonitorV2 DPI awareness, asInvoker
    allowed-imports.txt  the only Windows functions the program may use
  sprites/*.txt        text-grid pixel art, and palette.txt with the colours
  sounds/*.wav         recordings, packed
  tests/selftest.asm   a separate test program, see Testing
  tests/ears.asm       a winmm.dll that only listens, for the sandbox
  tools/sprites.ps1    turns sprites/*.txt into sprites.inc, in the build folder
  tools/smoke.ps1      starts the program in a virtual machine and checks it
  docs/                one page per source file
  graphify-out/        generated map of the project
  .github/workflows/   builds and runs on a throwaway virtual machine
  NOTES.md             what each milestone taught
  README.md
```

Build output goes to `%LOCALAPPDATA%\raxcoon\build`, because OneDrive can lock files in this folder during a build.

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
- The pet must never take keyboard focus. One exception, required by Windows: a tray menu only closes properly if its owner is the foreground window. Use a separate hidden window as the owner, and only while the menu is open. Then give focus back to the window that had it.

### Timing

- Wait with `MsgWaitForMultipleObjectsEx` on a high-resolution waitable timer (`CREATE_WAITABLE_TIMER_HIGH_RESOLUTION`). Never spin. Its plain timeout is too coarse: asking for 16 ms took 27.7 ms on average on the development PC, about 36 steps per second. With the timer it took 17.1 ms.
- Measure time with `QueryPerformanceCounter`.
- Run physics at a fixed 60 steps per second. Cap catch-up steps so waking from sleep does not cause a jump.
- Redraw only when the frame or position changes. Slow the loop down while asleep.

### Finding surfaces

- Call `EnumWindows` on every step while something falls, about 10 times per second while standing on a window, and once per second when all is still. It lists top-level windows from front to back.
- Check the one window under the pet's feet on every physics step. At 10 times per second the pet would trail up to 100 ms behind a dragged window.
- Skip windows that are hidden, minimised, cloaked (`DWMWA_CLOAKED`), tool windows, tiny, or our own.
- Get visible bounds from `DWMWA_EXTENDED_FRAME_BOUNDS`. `GetWindowRect` includes invisible borders and makes the pet float.
- Each window's top edge is a platform. The question is always about one point, the middle of the feet, so check whether a window in front covers that point. There is no need to cut edges into pieces.
- Ignore edges with too little room above them, such as maximised windows. 64 pixels are enough to stand, and 34 to crawl.
- The floor is the bottom of the monitor's work area, so the pet stands on the taskbar.
- Use fixed-size tables with bounds checks. No heap allocation in the main loop.

### Physics

- Fixed-point 16.16 integers for position and speed.
- Land only when moving down and the feet cross an edge between two steps. This stops the pet passing through at high speed.
- While standing, remember the window handle and move with that window. If it closes, hides or jerks away fast, fall.

### Brain

One state at a time: `FALL`, `LAND`, `IDLE`, `WALK`, `SIT`, `PLEASED`, `CHASE`, `SLEEP`, `HELD`, `HOP`, `CRAWL`, `DUCK`, `SWIM`. Keep transitions in a data table, not scattered branches. Use a small seeded random generator so tests repeat exactly.

### Sprites

- 32x32 pixels, 16 colours, stored at 4 bits per pixel. That is 512 bytes per frame, so 30 frames would use 15 KB of the 20 KB target. Compress frames with simple run-length encoding.
- Scale by whole numbers only, chosen from the monitor's DPI. Start at 2x, because 32 pixels is tiny on a 1080p screen.
- Draw facing right and mirror in code for left.
- Text files use one character per pixel, so the art is easy to edit and review.

## Milestones

### 0. Toolchain

Build an `.exe` that shows a message box.

Done when: `build.ps1 -Run` shows it, the program exits with code 0, and the size is printed.

### 1. A square on the desktop

Three steps, each shown and approved on its own, because this is a big jump from a message box.

- **1a.** An ordinary window with a message loop.
- **1b.** A 64x64 coloured square with transparent corners, and the emergency exit. Add the manifest here, so Windows does not blur the pixels on scaled screens.
- **1c.** Tray icon with Quit. Only one copy can run.

Done when: clicks pass through the transparent corners, typing in Notepad is never interrupted, and Quit leaves no process or tray icon behind.

### 2. Gravity

The square falls and lands on the taskbar.

Done when: it falls at the same speed on 60 Hz and faster screens, and rests without jitter.

Then draw one still raccoon and use it in place of the square, so the game is judged on a raccoon.

### 3. Land on windows

The raccoon lands on Notepad's top edge, rides along when Notepad is dragged, and falls when Notepad closes or is minimised.

Done when: it sits exactly on the visible edge, and never stands on an edge hidden behind another window.

Then add one cardboard box: a small window of our own that the player can drag and the raccoon can stand on. It comes when no window is open. When it is pushed into the raccoon, the raccoon hops on, because until milestone 4 it cannot walk there.

### 4. A rough round

The raccoon walks by itself. One snack, the bin, the box and a 60 second timer. Placeholder art.

Done when: a round can be started, won and lost.

**Decision point.** This is the core of the project. Ask me whether it is fun before going further.

### 5. Become a raccoon

Moving sprites for idle, walk, fall, land, sit and sleep. Show me the art as an enlarged image before wiring it in.

Done when: feet touch the surface in every frame, and both directions look right.

### 5b. Make some noise

Footsteps, a squeak, a flop, and tunes for playing, winning and losing. Show me the sounds before wiring them in. A Sound switch in the tray menu.

Done when: the right sound starts at the right moment, no footstep ever cuts off a tune, and the switch silences everything.

### 5c. Listen to the player

What the first recorded round with a real player showed. The box keeps up with the hand even with the raccoon on it. The raccoon stays on the box for as long as I hold it, and gets back on when I take the box again. The box makes a sound when it lands. Sounds are on time and complete, in wireless headphones too.

Done when: a robot that plays the way I did gets through a round without any of my complaints.

### 6. Seven Nights, then personality

One doughnut and one box became boring after a few rounds, and when a round was over, everything just stayed there. So every night gets a twist, and every round gets an ending.

- **6a.** A clean ending, and three nights. Night 1: just the doughnut. Night 2: boxes get soggy. Night 3: windows have powers. A small one is a trampoline, a wide one a conveyor belt, and shaking one is an earthquake.
- **6b.** No more trips to the icon near the clock. Click the raccoon, then its dream, to play. Stroke it, and it is pleased. Stars, hats and a stash. Night 4: two holes in the desktop.
- **6c.** Pick the raccoon up with the mouse and put it on a window. From there it goes for a walk: along the top, over small gaps to the next window, and back. Where it cannot stand up, it crawls. Only between rounds, because a round would be too easy.
- **6d.** Three more nights, one at a time, and a save file. Night 5: a flood, in which everything floats and the floor is never safe. Night 6: gravity turns upside down. Night 7: a time loop, with the raccoon's own earlier rounds as ghosts. The order and the ideas can change after playing the first four.
- **6e.** Between rounds: walks of its own accord, sitting on window corners, chasing a nearby cursor, and sleeping after two minutes without input. Wakes with a stretch when the user returns.

Done when: every night can be won and lost, nothing of a round is left after it, all states can be reached, and it is never stuck in one for an hour-long run except sleep.

### 7. Throw

Picking it up works since 6c. Now letting go of it in full swing throws it. During a round this works once. It bounces once, then lands dizzy.

Done when: it cannot be lost off-screen.

### 8. Behave well

Several monitors, mixed DPI, taskbar on any side, monitor unplugged while running. Hide during full-screen apps and presentations. Tray options: pause, size, and start with Windows (off by default, current user only).

Done when: handle and memory counts stay flat over a one-hour run.

### 9. Ready for release

README with a GIF at the top, the real `.exe` size, build steps, and an honest note about antivirus warnings on unsigned programs. MIT licence. The GitHub Actions workflow already exists; add the self-tests to it.

Done when: a clean clone builds with one command.

### Ideas for later, not now

A raccoon that eats windows (only in our own pictures), hide and seek behind windows, a searchlight to avoid, a doughnut that runs away, a robot vacuum, dropping the snack after a long fall, climbing window sides, stealing a dropped file icon as a pretend toy (never touch the real file), several raccoons, a hat for each season.

## Testing

You cannot see my screen, so make the program check itself.

- `build.ps1 -Test` builds and runs a separate program from the same code, with `tests/selftest.asm` in place of `main.asm`. It opens no window and returns a non-zero exit code on failure. This replaces the original idea of a `--selftest` switch, so that no test code ends up in the raccoon.
- Test at least: landing at high speed, edges hidden by other windows, a window closing underfoot, a moving window, overflowing the platform table, negative monitor coordinates, and mirrored sprites.
- Debug builds log state changes with `OutputDebugStringA`.
- After milestones 1 to 8, give me a manual checklist of at most five steps.
- If it crashes, use WinDbg to find the faulting instruction. Do not guess and patch.

## Prior art

Desktop pets are an old idea. The eSheep remake, for example, already falls to the taskbar and detects windows. Do not claim to be the first. What stands out here is playing on your own windows, pure assembly, tiny size and readable code.

## Status

- [x] 0. Toolchain
- [x] 1a. Window and message loop
- [x] 1b. Transparent square and emergency exit
- [x] 1c. Tray icon with Quit, and only one copy
- [x] 2. Gravity
- [x] 2b. One still raccoon in place of the square
- [x] 3. Stand on windows, and a cardboard box
- [x] 4. A rough round
- [x] 5. Become a raccoon
- [x] 5b. Make some noise
- [x] 5c. Listen to the player
- [x] 5d. A face: the icon, and the name in the README
- [x] 6a. A clean ending, and nights 1 to 3
- [x] 6b. A raccoon you can click and stroke, prizes, and night 4
- [x] 6c. A raccoon you can carry, and that goes for walks
- [x] 6d, part one. Night 5, and a save file
