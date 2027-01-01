# stroll.asm

Source: [src/stroll.asm](../src/stroll.asm). Uses [win64.inc](win64.md), [physics.asm](physics.md), [world.asm](world.md), [brain.asm](brain.md), [game.asm](game.md) and [touch.asm](touch.md). Called by [game.asm](game.md) and [touch.asm](touch.md).

What the raccoon does after you have put it somewhere. It goes for a walk.

![A hand lifts a raccoon onto the middle one of three windows. It walks along the top, hops to the window on the right, comes back, and climbs onto the left one, where it has to crawl](carry.gif)

It walks for 4 to 10 seconds, rests for 1 to 4, and goes on. At the end of a window it hops to the next one, or turns around. After three minutes it has seen enough. Two minutes later it is asleep, wherever that is.

It waits while there is a mouse on its fur, while you press the button, and while it dreams of a doughnut. Otherwise it would be hard to click. [A round](game.md) ends the walk.

## Look before you leap

Is the next window too far away, too high or too deep? There are formulas for that, and they have to agree with the real jump to the pixel. So there are none. Before the raccoon jumps, it imagines the jump: `imagined` is a second raccoon that nobody ever sees, and it falls with the same `physicsStep` as the real one. First it tries a weak hop, then a stronger one, five times. The first one that lands on another window is the one it takes. If none does, it turns around.

| Hop | How high | How far on the same level |
|---|---|---|
| The weakest | 11 pixels | 36 pixels |
| The strongest | 150 pixels | 132 pixels |

It can hop down about as far as up. So wherever it goes, it can get back.

A window that is in front of this one and hides its edge counts as the end, too. Then it climbs onto that.

If you take a window away while the raccoon is in the air, it falls faster than any hop would. Then it notices, and screams.

## putDown

- **Inputs:** the raccoon, and a fresh list of windows
- **Output:** the raccoon, falling, and three minutes of curiosity
- **Calls:** `seedRandom` in [game.asm](game.md), `findSurface` in [world.asm](world.md)

If its feet are up to 32 pixels below the edge of a window, it gets lifted onto it. Nobody puts a raccoon down to the pixel.

## endStroll

- **Inputs:** none
- **Output:** no walk, no hop
- **Calls:** nothing

## strollPet

- **Inputs:** the raccoon between rounds, and the list of windows
- **Output:** the raccoon, one step further
- **Calls:** `isWalking` in [brain.asm](brain.md), `nextRandom` in [game.asm](game.md), `findEntry` and `isCovered` in [world.asm](world.md), `keepOnScreen` in [physics.asm](physics.md), `tryHop`, `glide`

Like [walkPet](game.md#walkpet), it moves the raccoon only to the side.

## glide

- **Inputs:** `rcx` = an actor
- **Output:** the actor, 3 pixels further
- **Calls:** `keepOnScreen` in [physics.asm](physics.md)

The real raccoon and the imagined one both use this.

## tryHop

- **Inputs:** the raccoon, at the end of a window
- **Output:** 1 in `eax` if it jumped
- **Calls:** `glide`, `physicsStep` in [physics.asm](physics.md)
