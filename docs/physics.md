# physics.asm

Source: [src/physics.asm](../src/physics.asm). Uses [win64.inc](win64.md), [clock.asm](clock.md), [world.asm](world.md), [box.asm](box.md), [brain.asm](brain.md), [game.asm](game.md), [nights.asm](nights.md), [portals.asm](portals.md), [flood.asm](flood.md), [touch.asm](touch.md), [stroll.asm](stroll.md), [stash.asm](stash.md) and [window.asm](window.md). Called by [main.asm](main.md) and [stroll.asm](stroll.md).

Gravity, landing, and riding on windows.

## Actors

The raccoon and [the box](box.md) follow the same rules, so everything here works on an `ACTOR`, defined in [src/pet.inc](../src/pet.inc). It holds a place, a speed, and the window under its feet. `rcx` says which actor is meant.

## Fixed point

An actor often moves by less than a pixel per step, but the registers used here only hold whole numbers. So heights and speeds count in 65536ths of a pixel. `65536` means one pixel, and `0A000h`, which is 40960, means 0.625 of a pixel.

To get whole pixels back, shift right by 16 bits.

## physicsStep

- **Inputs:** `rcx` = an actor, plus the floor and the list of windows
- **Output:** the actor
- **Calls:** `floorUnder` in [flood.asm](flood.md), `findSurface` in [world.asm](world.md)

One step of falling, a 60th of a second:

1. Add gravity to the speed.
2. Add the speed to the height.
3. Did the feet pass the edge of a window on the way? Then stand on it.
4. If not, are they at or below the floor? Then stand on that. In [the fifth night](flood.md), it may be water.

It never touches the screen, so [the self-test](build.md) can check it with made-up windows.

## followSurface

- **Inputs:** `rcx` = an actor standing on a window, `rdx` = where that window is now, or 0 if it is gone
- **Output:** the actor
- **Calls:** `keepOnScreen`

Moves the actor along with the window. It falls off if the window:

- is gone, or has no room left above it
- moved more than 100 pixels in one step
- is no longer under its feet, because one of them moved, or [the raccoon walked](game.md) off the edge
- is so far under water that the actor floats

If only one side of the window moved, the window was resized, and the actor stays where it is.

## keepOnScreen

- **Inputs:** `rcx` = an actor
- **Output:** the actor
- **Calls:** nothing

Stops at the left and right edges of the main screen. A window dragged off the side slides on below the raccoon.

## hopOnBox

- **Inputs:** none
- **Output:** the raccoon
- **Calls:** `lookAt` in [world.asm](world.md)

If the box gets pushed into the raccoon, or the raccoon walks into the box, it hops onto the middle of it. During a round it ignores the box for 3 seconds after leaving it, unless you pick the box up.

The bottom of the box may be up to 32 pixels above its feet. Nobody drags a box along the taskbar without lifting it a little.

## findFloor

- **Inputs:** none
- **Output:** 0 in `eax` if it failed
- **Calls:** `MonitorFromWindow`, `GetMonitorInfoA`

Asks for the part of the main screen that the taskbar leaves free. Its bottom edge is the floor.

`SystemParametersInfoA` would do the same in one call, but it can also change system settings. These two can only look.

## startPhysics

- **Inputs:** none
- **Output:** 0 in `eax` if it failed
- **Calls:** `findFloor`, `startFilm` in [brain.asm](brain.md)

Puts the raccoon just above the top of the screen, so that it falls into view.

## floorChanged

- **Inputs:** none
- **Output:** none
- **Calls:** `findFloor`, `keepOnScreen`

Called when Windows says that a setting or the screen changed. The taskbar may have moved, so look again, and wake up whoever was standing on it. [The stash](stash.md) goes along.

## updateActor

- **Inputs:** `rcx` = an actor, `edx` = steps to take, `r8d` = 1 if the list of windows is fresh
- **Output:** the actor
- **Calls:** `findEntry`, `lookAt` and `isCovered` in [world.asm](world.md), `followSurface`, `physicsStep`, `floorUnder` in [flood.asm](flood.md), `climbOut`, `bounce` in [nights.asm](nights.md)

Lets one actor ride, fall or float. If the raccoon lands, `bounce` may send it straight up again. Its window follows later, when `updateWorld` calls `showActor`.

## climbOut

- **Inputs:** the raccoon, in the water
- **Output:** the raccoon, just above a window, if there is an edge between its head and its feet
- **Calls:** `findSurface` in [world.asm](world.md), `playSound` in [sound.asm](sound.md)

This is how you fish it out: pull a window up through it. The box does not count, because `hopOnBox` takes care of that.

## movePet

- **Inputs:** `ecx` = steps to take, `edx` = 1 if the list of windows is fresh
- **Output:** the raccoon
- **Calls:** `walkPet` in [game.asm](game.md), `updateActor`, `carryPet` in [touch.asm](touch.md)

Moves the raccoon to the side and down, in turns. After a hiccup there are several steps to take at once. All of them to the side first, and then all of them down, would make a different hop from the one the raccoon [imagined](stroll.md#look-before-you-leap).

## updateWorld

- **Inputs:** none
- **Output:** none
- **Calls:** `stepsDue`, `scanWindows`, `tidyBox`, `feelWindows`, `updateFlood`, `changeBox`, `carryBox`, `dropBox`, `walkPet`, `updateActor`, `hopOnBox`, `updatePortals`, `think`, `updateGame`, `updateTouch`, `keepAwake`, `showActor`, `wakeAfter`

Brings everything up to date, then decides when to wake up again. The less there is to do, the less it does:

| What is going on | Looks for windows | Wakes up |
|---|---|---|
| Something is falling, the raccoon swims, or you hold the box | Every step | Every step |
| Something stands on a window | 10 times per second | Every step, to check that one window |
| Everything is still on the floor | Once per second | Once per second, or when it is time to blink |

During a round it always wakes up for every step. It does so afterwards, too, until the dust has settled and the raccoon is back in its corner.
