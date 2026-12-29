# box.asm

Source: [src/box.asm](../src/box.asm). Uses [win64.inc](win64.md), [window.asm](window.md), [physics.asm](physics.md), [world.asm](world.md) and [clock.asm](clock.md). Called by [main.asm](main.md) and [physics.asm](physics.md).

![The cardboard box, enlarged](box.png)

A cardboard box for when there is nothing else to stand on. It is a small window of our own. It falls and lands by the same rules as the raccoon.

## When it comes and goes

- **It comes** when no window is open, and drops from the sky next to the raccoon.
- **It leaves** after a window has been open for 5 seconds. It stays longer if the raccoon is standing on it, or if you are holding it. The delay is there so that opening the Start menu does not send it away.

## createBox

- **Inputs:** none
- **Output:** 0 in `rax` if it failed
- **Calls:** `createActor` in [window.asm](window.md)

Prepares the box when the program starts, without showing it.

## tidyBox

- **Inputs:** `windowsOpen`
- **Output:** none
- **Calls:** `bringBox`, `hideBox`

Decides whether the box should be here. Runs after every look at the windows.

## bringBox and hideBox

- **Inputs:** none
- **Output:** none
- **Calls:** `moveActor`, `ShowWindow`

Show the box above the screen, ready to fall, and take it away.

## carryBox

- **Inputs:** none
- **Output:** none
- **Calls:** `GetCursorPos`, `keepOnScreen` in [physics.asm](physics.md)

Keeps the box under the mouse pointer while you hold it. It cannot leave the screen or go through the floor.

## boxProc

- **Inputs:** `rcx` = window handle, `edx` = message, `r8` and `r9` = details
- **Output:** the answer in `rax`, usually 0
- **Calls:** `SetCapture`, `ReleaseCapture`, `PostQuitMessage`, `DefWindowProcA`

Windows calls this for every message sent to the box. Pressing the mouse button takes hold of it, and letting go drops it.

While you hold the box, the program "captures" the mouse, which means mouse messages keep coming to the box even if the pointer leaves it. This ends when you let go. It is not a mouse hook: the program hears nothing about the mouse at any other time.
