# touch.asm

Source: [src/touch.asm](../src/touch.asm). Uses [win64.inc](win64.md), [physics.asm](physics.md), [game.asm](game.md), [tray.asm](tray.md), [box.asm](box.md), [stash.asm](stash.md), [stroll.asm](stroll.md), [window.asm](window.md) and [sprites.asm](sprites.md). Called by [window.asm](window.md), [physics.asm](physics.md) and [game.asm](game.md).

What the raccoon makes of your mouse.

| ![Click the raccoon, and it dreams of a doughnut. Click the doughnut, and a round begins](play.gif) | ![A mouse strokes the raccoon. It sits down, closes its eyes, and there is a heart](stroke.gif) |
|:---:|:---:|
| Click it, then click its dream | Stroke it |

| Do this | And this happens |
|---|---|
| Click the raccoon | It dreams of a doughnut, for 10 seconds |
| Click the doughnut in the dream | [A round](game.md) begins |
| Move the mouse over it, to and fro | It is pleased, and stays so for a second and a half after you stop |
| Press, move, and let go somewhere else | It hangs from your hand, falls, and [goes for a walk](stroll.md) |
| Right-click it | [The menu](tray.md) opens |

It also dreams by itself, once when it has landed for the first time, and after every round. That way nobody has to read this page to find out where to click.

During a round it has work to do. Then only the right click still counts. Carrying it to the doughnut by hand would be a very short game.

## A click, or the start of something bigger?

Both begin with the same message, `WM_LBUTTONDOWN`. What the mouse does next decides. `petHeld` keeps track:

| `petHeld` | What it means |
|---|---|
| 0 | Nobody holds it |
| `PRESSED` | The button is down. Let go now, and it was a click |
| `CARRIED` | The mouse has moved by more than 4 pixels since then. Let go now, and it falls |

The 4 pixels are there because hands shake. Windows uses the same number for its own icons.

Pick it up on its way to bed, and it stays up. It drops its [doughnuts](stash.md) right there.

## The dream is a snack

There is never a real doughnut and a dream of one at the same time. So the dream borrows the snack's window, and needs none of its own. `dreamLeft` says which of the two it is. When it is 0, the doughnut is real, and clicking it does nothing.

## What counts as stroking

Windows sends a message whenever the mouse has moved over the raccoon. `touchPet` adds up how far, and [the brain](brain.md) is pleased from 100 pixels on. Three things do not count:

- **A mouse that lies still.** Windows sends the same message when the picture under the mouse changes, and a pleased raccoon changes its picture all the time. It would stroke itself for ever.
- **A mouse that jumps.** If it left on one side and came back on the other, it did not touch any fur in between. More than 48 pixels at once is a jump.
- **A mouse that passes by.** After a second and a half without a stroke, everything is forgotten.

This is not a mouse hook. Windows only tells the raccoon about the mouse while it is on the raccoon.

## touchPet

- **Inputs:** `edx` = message, `r9` = where on the raccoon the mouse is
- **Output:** none
- **Calls:** `startDream`, `takeHold` in [box.asm](box.md), `ReleaseCapture`, `putDown` and `endStroll` in [stroll.asm](stroll.md), `showStash` in [stash.asm](stash.md), `GetForegroundWindow`, `showMenu` in [tray.asm](tray.md)

## carryPet

- **Inputs:** none
- **Output:** the raccoon, at the mouse pointer
- **Calls:** `followMouse` in [box.asm](box.md)

Its head may go above the top of the screen, but not its feet. So it cannot get lost, and can still be put on a window that is close to the top.

## takeAway

- **Inputs:** none
- **Output:** empty hands, and no walk
- **Calls:** `endStroll` in [stroll.asm](stroll.md), `ReleaseCapture`

A round begins, so the player has to let go.

## updateTouch

- **Inputs:** `ecx` = steps that passed
- **Output:** none
- **Calls:** `startDream`, `showDream`, `endDream`, `ShowWindow`

Lets time pass for the dream and for the stroking.

## startDream, showDream and endDream

- **Inputs:** none
- **Output:** `dreamLeft`, and the snack
- **Calls:** `overHead` in [game.asm](game.md), `showActor` in [window.asm](window.md), `ShowWindow`

The first begins a dream, or makes one last longer. The second keeps it above the raccoon's head, whatever the head does. The third makes the snack a real one again.
