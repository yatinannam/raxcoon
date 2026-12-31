# portals.asm

Source: [src/portals.asm](../src/portals.asm). Uses [win64.inc](win64.md), [physics.asm](physics.md), [box.asm](box.md), [game.asm](game.md), [nights.asm](nights.md), [sound.asm](sound.md) and [window.asm](window.md). Called by [main.asm](main.md), [physics.asm](physics.md) and [game.asm](game.md).

Two holes in the desktop, for [the fourth night](nights.md).

![The raccoon walks into a purple hole on the floor, falls out of another one up high, and has a doughnut on its head](night-4.gif)

Go into one, come out of the other. One opens on the floor, a quarter of the way across the screen. The other one hangs 240 pixels up, on the other side. You can drag both to anywhere, and they stay there. The windows and the box still work, too.

The raccoon keeps its speed. Drop it into a hole from high up, and it shoots out of the other one just as fast.

## Why it does not go straight back

Both holes work both ways. A raccoon that has just come out of one is standing in it, and would be swallowed again at once, for ever. So `insidePortal` stays 1 until it has left both. Only then can the next trip begin.

If you put one hole right above the other, it falls and falls, faster and faster. After a while it takes such large steps that it misses the lower hole, and lands. We did not plan that. It seems fair.

## createPortals

- **Inputs:** none
- **Output:** 0 in `rax` if it failed
- **Calls:** `createActor` in [window.asm](window.md)

Prepares both when the program starts, without showing them.

## openPortals

- **Inputs:** `nightRules`
- **Output:** both holes
- **Calls:** `closePortals`, `showActor` in [window.asm](window.md), `ShowWindow`

Every round starts with this. It only opens them if it is that kind of night.

## closePortals

- **Inputs:** none
- **Output:** no more holes
- **Calls:** `ShowWindow`, `ReleaseCapture`

When the round is over, so are they, even if you are holding one.

## updatePortals

- **Inputs:** `ecx` = steps taken
- **Output:** the raccoon
- **Calls:** `followMouse` in [box.asm](box.md), `isNear` in [game.asm](game.md), `playSound` in [sound.asm](sound.md), `showActor` in [window.asm](window.md)

Lets them swirl, moves the one in your hand, and swallows the raccoon. The box is still too large for them. Look for `YOUR TURN` in the file to change that.

## portalProc

- **Inputs:** `rcx` = window handle, `edx` = message, `r8` and `r9` = details
- **Output:** the answer in `rax`, usually 0
- **Calls:** `takeHold` in [box.asm](box.md), `ReleaseCapture`, `PostQuitMessage`, `DefWindowProcA`

Windows calls this for messages sent to either of them. It works like the one of [the box](box.md#boxproc).
