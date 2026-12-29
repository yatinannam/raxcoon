# physics.asm

Source: [src/physics.asm](../src/physics.asm). Uses [win64.inc](win64.md), [clock.asm](clock.md) and [window.asm](window.md). Called by [main.asm](main.md).

Gravity, and the floor.

## Fixed point

The pet often moves by less than a pixel per step, but the registers used here only hold whole numbers. So positions and speeds count in 65536ths of a pixel. `65536` means one pixel, and `0A000h`, which is 40960, means 0.625 of a pixel.

To get whole pixels back, shift right by 16 bits.

## physicsStep

- **Inputs:** `petY`, `petSpeed`, `floorY`
- **Output:** `petY`, `petSpeed`, `petResting`
- **Calls:** nothing

One step, a 60th of a second:

1. Add gravity to the speed.
2. Add the speed to the position.
3. At or below the floor? Then stand exactly on it, stop, and rest.

It never touches the screen, so [the self-test](build.md) can check it with made-up numbers.

## findFloor

- **Inputs:** none
- **Output:** 0 in `eax` if it failed
- **Calls:** `MonitorFromWindow`, `GetMonitorInfoA`

Asks for the part of the main screen that the taskbar leaves free. Its bottom edge is the floor.

`SystemParametersInfoA` would do the same in one call, but it can also change system settings. These two can only look.

## startPhysics

- **Inputs:** none
- **Output:** 0 in `eax` if it failed
- **Calls:** `findFloor`

Puts the pet just above the top of the screen, so that it falls into view.

## floorChanged

- **Inputs:** none
- **Output:** none
- **Calls:** `findFloor`, `resetClock`

Called when Windows says that a setting or the screen changed. The taskbar may have moved, so look again and wake the pet up.

## updatePet

- **Inputs:** none
- **Output:** none
- **Calls:** `stepsDue`, `physicsStep`, `movePet`, `wakeNextStep`

Takes the steps that are due and moves the window. While the pet rests it does nothing and sets no timer, so the program sleeps.
