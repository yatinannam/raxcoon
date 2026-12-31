# tray.asm

Source: [src/tray.asm](../src/tray.asm). Uses [win64.inc](win64.md), [window.asm](window.md), [game.asm](game.md), [nights.asm](nights.md) and [sound.asm](sound.md). Called by [main.asm](main.md) and [touch.asm](touch.md).

The icon near the clock, and its menu with Play, Sound and Quit. Quit is the way out of the program, so the rule here is: no icon, no raccoon.

## createTray

- **Inputs:** none
- **Output:** 0 in `eax` if anything failed
- **Calls:** `RegisterWindowMessageA`, `CreatePopupMenu`, `AppendMenuA`, `openWindow`, `GetSystemMetrics`, `LoadImageA`, `Shell_NotifyIconA`

Builds the menu, opens a hidden window, and adds the icon.

![The face of the raccoon, enlarged](icon.png)

The face is [drawn separately for small sizes](sprites.md#the-icon). So `createTray` first asks how large an icon near the clock is, usually 16 pixels, and then loads the one that fits.

Why a second window? A menu only closes properly if its window has focus, and the pet must never take focus. So the menu belongs to a window that is never shown.

## removeTray

- **Inputs:** none
- **Output:** none
- **Calls:** `Shell_NotifyIconA`

Takes the icon away. Without this it would stay until the mouse passed over it.

## showMenu

- **Inputs:** `rcx` = the window that gets the keyboard afterwards, or 0 for none
- **Output:** none
- **Calls:** `nightTitle` in [nights.asm](nights.md), `ModifyMenuA`, `GetCursorPos`, `GetForegroundWindow`, `SetForegroundWindow`, `TrackPopupMenu`, `PostMessageA`, `startRound`, `switchSound`, `CheckMenuItem`, `PostQuitMessage`

Opens the menu at the mouse and waits for a choice. It opens on a right click on [the raccoon](touch.md), too. Everything else stands still while the menu is open. Play starts a round of [the game](game.md). Its line says which night comes next and what is special about it, so it is written anew each time the menu opens. Sound turns [the noises](sound.md) off or on, and has a check mark while they are on. Quit asks the loop in [main.asm](main.md) to stop.

The menu takes focus, and afterwards gives it to whoever the caller names. You may be typing when you right-click [the raccoon](touch.md), so it names your window. The icon names nobody: a click on it has already given focus to the taskbar, which would only show the tooltip of Start. If you closed the menu by clicking somewhere else, focus is already there, and it stays there.

## trayProc

- **Inputs:** `rcx` = window handle, `edx` = message, `r8` and `r9` = details
- **Output:** the answer in `rax`, usually 0
- **Calls:** `showMenu`, `Shell_NotifyIconA`, `PostQuitMessage`, `DefWindowProcA`

Windows calls this for every message sent to the hidden window. It handles three:

| Message | What it does |
|---|---|
| The icon was clicked | Open the menu |
| The taskbar restarted | Add the icon again, or quit if that fails |
| The hidden window is gone | Quit |

The taskbar sometimes crashes and restarts. When it does, it forgets every icon. Programs that miss the message lose theirs for good, and here that would mean losing Quit.
