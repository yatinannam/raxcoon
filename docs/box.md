# box.asm

Source: [src/box.asm](../src/box.asm). Uses [win64.inc](win64.md), [window.asm](window.md), [physics.asm](physics.md), [world.asm](world.md), [game.asm](game.md), [nights.asm](nights.md), [flood.asm](flood.md), [sound.asm](sound.md) and [clock.asm](clock.md). Called by [main.asm](main.md), [physics.asm](physics.md), [portals.asm](portals.md), [touch.asm](touch.md) and [game.asm](game.md).

![The cardboard box, enlarged](box.png)

A cardboard box for when there is nothing else to stand on. It is a small window of our own. It falls and lands by the same rules as the raccoon.

## When it comes and goes

- **It comes** when no window is open, and always during [a round](game.md). It drops from the sky next to the raccoon.
- **It leaves** after a window has been open for 5 seconds. It stays longer if the raccoon is standing on it, or if you are holding it. The delay is there so that opening the Start menu does not send it away.
- **It folds up** when a round ends, in a puff of dust. It then stays away until you have opened a window, or play again. Otherwise it would drop from the sky a moment later, and nothing would ever be over.

## Soggy boxes

From [the second night](nights.md) on, boxes do not last.

![A dry box, a damp one, one with a hole and sagging corners, a cloud of dust, and the last of the dust](box-life.png)

A box can carry the raccoon for 5 seconds in all. It gets damp, then soaked, and then it falls apart, even in your hand. Without a raccoon on it, nothing happens to it. After 5 more seconds, a dry one drops in.

Before this, one box was enough to win every round: push it under the raccoon and be an elevator. That still works, but now you need a plan for the way back.

## createBox

- **Inputs:** none
- **Output:** 0 in `rax` if it failed
- **Calls:** `createActor` in [window.asm](window.md)

Prepares the box when the program starts, without showing it.

## tidyBox

- **Inputs:** `windowsOpen`, `gameState`
- **Output:** none
- **Calls:** `bringBox`, `foldBox`

Decides whether the box should be here. Runs after every look at the windows.

## bringBox

- **Inputs:** none
- **Output:** none
- **Calls:** `showActor`, `ShowWindow`

Drops a new, dry box from above the screen.

## foldBox

- **Inputs:** none
- **Output:** none
- **Calls:** `ReleaseCapture`, `playSound` in [sound.asm](sound.md)

The box is gone from this moment. Nobody can stand on it or hold it. Its window stays a third of a second longer, to show the dust.

## changeBox

- **Inputs:** `ecx` = steps taken
- **Output:** the picture of the box
- **Calls:** `foldBox`, `showActor`, `ShowWindow`

Lets time pass for the box. It gets soggier while the raccoon is on it, its dust settles, and the wait for a new one gets shorter.

## carryBox

- **Inputs:** `ecx` = steps taken
- **Output:** none
- **Calls:** `followMouse`

Brings the box to the mouse pointer while you hold it.

An empty box keeps up with any mouse. With a raccoon on it, the box moves at most 40 pixels per step, which crosses a wide screen in less than a second. Without a limit, a quick hand would pull the box out from under the raccoon.

The limit used to be 8, to make the box feel heavy and rounds last longer. It felt like mud instead. A game may be difficult, but not because the mouse stops working.

## takeHold

- **Inputs:** `rcx` = window handle, `r9` = where on it the click was
- **Output:** `grabX`, `grabY`
- **Calls:** `SetCapture`

Remembers where your hand is, so that the box does not jump to the pointer. [The holes](portals.md) use this and the next one, too. You have only one mouse, so there is only one hand to remember.

## followMouse

- **Inputs:** `rcx` = an actor, `edx` = how far it may go
- **Output:** the actor
- **Calls:** `GetCursorPos`, `moveToward`, `floorUnder` in [flood.asm](flood.md), `keepOnScreen` in [physics.asm](physics.md)

Brings something to the mouse pointer. It cannot leave the screen, go through the floor, or dive.

## dropBox

- **Inputs:** `edx` = steps to take, `r8d` = 1 if the list of windows is fresh
- **Output:** none
- **Calls:** `updateActor` in [physics.asm](physics.md), `playSound` in [sound.asm](sound.md)

Lets the box fall or rest while nobody holds it, and goes thump when it lands, or splash in [deep water](flood.md). Put down gently, from less than about 8 pixels, it lands in silence.

## moveToward

- **Inputs:** `ecx` = where we are, `edx` = where we want to be, `r8d` = how far we can go
- **Output:** where we end up in `eax`
- **Calls:** nothing

## boxProc

- **Inputs:** `rcx` = window handle, `edx` = message, `r8` and `r9` = details
- **Output:** the answer in `rax`, usually 0
- **Calls:** `takeHold`, `ReleaseCapture`, `PostQuitMessage`, `DefWindowProcA`

Windows calls this for every message sent to the box. Pressing the mouse button takes hold of it, and letting go drops it. Taking hold also ends the raccoon's boredom with the box, so it gets back on when you offer.

While you hold the box, the program "captures" the mouse, which means mouse messages keep coming to the box even if the pointer leaves it. This ends when you let go. It is not a mouse hook: the program hears nothing about the mouse at any other time.
