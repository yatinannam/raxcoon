# flood.asm

Source: [src/flood.asm](../src/flood.asm). Uses [win64.inc](win64.md), [physics.asm](physics.md), [box.asm](box.md), [game.asm](game.md), [nights.asm](nights.md) and [window.asm](window.md). Called by [main.asm](main.md), [game.asm](game.md), [physics.asm](physics.md), [box.asm](box.md) and [brain.asm](brain.md).

Somebody left the tap on, in [the fifth night](nights.md).

![The water rises. The raccoon swims, a window comes up under it, and it carries a doughnut to a floating bin while a box floats by](night-5.gif)

The water comes after three seconds and rises for the whole round. At the end, two fifths of the screen are under water. When the round is over, somebody pulls the plug.

## What the water does

| | In the water |
|---|---|
| The raccoon | Swims, up to its chin, at half its usual speed. It cannot take a doughnut, and the one it carries falls apart. A new one appears |
| The box | Floats, and can still carry the raccoon. It gets [soggy](box.md#soggy-boxes) as fast as ever |
| The bin | Floats. Everybody would be lost otherwise |
| Your windows | Nothing. They are as good as on dry land, and a little blue |

To get the raccoon out, pull a window up through it. It climbs onto any edge between its head and its feet.

## A floor that rises

Everything in this game that falls asks where the floor is. In the fifth night, [floorUnder](#floorunder) answers with the place where that thing would float. So the rest of the program did not have to learn about water. It only had to stop believing that the floor is the same for everybody.

How deep something sinks is in its `ACTOR`, in `sinks`: 32 pixels for the raccoon, 20 for the box and 4 for the bin.

## One picture, many cut-outs

The water is a single window in front of everything, as wide as the screen. Painting half a screen 60 times per second would be a lot of work, so we paint it once, when the round begins. The picture is 64 pixels wider than the screen, and the waves repeat after 64 pixels. To make them move, the program only tells Windows which part of the picture to show. To make the water rise, it moves the window and shows more of it.

Measured in [the sandbox](build.md#the-sandbox), the whole flood takes about 1% of one processor core.

The window lets every click through. Windows does this for any window with the styles `WS_EX_LAYERED` and `WS_EX_TRANSPARENT`.

## The flood in numbers

They are at the top of the file.

| Name | Value | Meaning |
|---|---|---|
| `DRY_STEPS` | 180 | Three seconds without water |
| `RISING` | 8 | How fast it comes up, in 65536ths of the screen per step. So the night is as hard on a large screen as on a small one |
| `DRAINING` | 300 | And how fast it runs out |
| `WAVE_STEPS` | 4 | The waves move by 2 pixels every so many steps |

## createFlood

- **Inputs:** none
- **Output:** 0 in `rax` if it failed
- **Calls:** `openWindow` in [window.asm](window.md)

Prepares the window when the program starts, without showing it. It comes last, because newer windows are in front.

## openFlood

- **Inputs:** `nightRules`, the size of the screen
- **Output:** the picture of the water
- **Calls:** `closeFlood`, `paintFlood`, `CreateCompatibleDC`, `CreateDIBSection`, `SelectObject`

Every round starts with this. It only paints the water if it is that kind of night. If there is not enough memory for the picture, the night stays dry, because water that nobody can see would not be fair.

## paintFlood

- **Inputs:** the empty picture
- **Output:** foam on the waves, light below it, and short lines of light further down
- **Calls:** nothing

## updateFlood

- **Inputs:** `ecx` = steps taken
- **Output:** `seaDepth`
- **Calls:** `showFlood`, `closeFlood`

Lets the water rise during the round, and run out after it. It comes before anything else moves, because it decides where the floor is.

## showFlood

- **Inputs:** `seaDepth`, `waveTime`
- **Output:** the window
- **Calls:** `UpdateLayeredWindow`, `ShowWindow`

## closeFlood and letFall

- **Inputs:** none, and `rcx` = an actor
- **Output:** no more water, and nobody left floating in the air
- **Calls:** `ShowWindow`, `DeleteDC`, `DeleteObject`

The picture can take several megabytes, so it does not stay for longer than a round.

## floorUnder

- **Inputs:** `rcx` = an actor
- **Output:** how far down it can go, in `eax`
- **Calls:** nothing
