# world.asm

Source: [src/world.asm](../src/world.asm). Uses [win64.inc](win64.md), [physics.asm](physics.md), [box.asm](box.md), [portals.asm](portals.md), [stash.asm](stash.md) and [game.asm](game.md). Called by [physics.asm](physics.md), [nights.asm](nights.md) and [stroll.asm](stroll.md).

Finds the windows a raccoon can stand on. It asks Windows where they are and what kind they are. It never asks what they are called or what they show, and it never moves them.

## The list

`surfaces` holds up to 64 windows, from front to back. Each entry is a `SURFACE`, defined in [src/pet.inc](../src/pet.inc): where the window is, whether it counts as a real window, and whether there is room to stand on it.

What ends up where:

| Window | In the list | Stand on it |
|---|---|---|
| Ordinary window | Yes | Yes |
| Less than 64 pixels below the top of the screen | Yes | Yes, but it has to [crawl](brain.md) |
| Maximised, or less than 34 pixels below the top | Yes | No |
| Menu, tooltip or taskbar | Yes | No |
| Hidden, minimised, or on another virtual desktop | No | No |
| Click-through overlay | No | No |
| Our own cardboard box | Yes | Yes |
| The raccoon, the snack, the bin, the stash, the holes and [the water](flood.md) | No | No |

Windows that cannot be stood on still matter, because they can hide an edge that could.

## scanWindows

- **Inputs:** none
- **Output:** `surfaces`, `surfaceCount`, `windowsOpen`
- **Calls:** `EnumWindows`

Makes a fresh list. `EnumWindows` calls `noteWindow` once for each window.

## noteWindow

- **Inputs:** `rcx` = window handle
- **Output:** 1 in `eax` to go on, 0 to stop
- **Calls:** `lookAt`

Adds one window to the list. When the list is full it says stop, so nothing is ever written past the end.

## lookAt

- **Inputs:** `rcx` = window handle, `rdx` = address of a `SURFACE` to fill in
- **Output:** that address in `rax`, or 0 if there is nothing to see
- **Calls:** `GetWindowInfo`, `DwmGetWindowAttribute`

Looks at one window. Two of its questions are less obvious than the rest:

- **Is it cloaked?** Some windows say they are visible when they are not. Those on other virtual desktops do.
- **Where is its visible part?** The usual answer includes an invisible border around the window, and the raccoon would float above it.

## findEntry

- **Inputs:** `rcx` = window handle
- **Output:** its entry in `rax`, or 0
- **Calls:** nothing

Looks a window up in the list.

## isCovered

- **Inputs:** `ecx` and `edx` = a point, `r8` = the entry of the window it is on, `r9` = a window to ignore
- **Output:** 1 in `eax` if another window hides the point
- **Calls:** nothing

Checks every window that comes earlier in the list, because those are in front.

## findSurface

- **Inputs:** `ecx` = x of the feet, `edx` and `r8d` = y of the feet before and after a step, `r9` = a window to ignore
- **Output:** the entry of the window to land on in `rax`, or 0
- **Calls:** `isCovered`

Finds the highest visible edge between the two heights. Falling feet meet that one first.
