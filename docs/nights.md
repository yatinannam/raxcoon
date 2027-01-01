# nights.asm

Source: [src/nights.asm](../src/nights.asm). Uses [win64.inc](win64.md), [game.asm](game.md), [box.asm](box.md), [physics.asm](physics.md), [world.asm](world.md), [flood.asm](flood.md), [sprites.asm](sprites.md) and [sound.asm](sound.md). Called by [game.asm](game.md), [physics.asm](physics.md), [box.asm](box.md), [save.asm](save.md) and [tray.asm](tray.md).

What is different every night. Win one, and the next has another rule. Lose, and you try the same one again. After the last night comes the first.

| Night | Doughnuts | What is different | The hat for winning |
|---|---|---|---|
| 1 | 1 | Nothing. Learn how it works | A party hat |
| 2 | 2 | [Boxes get soggy](box.md#soggy-boxes) | A rain hat |
| 3 | 3 | Boxes get soggy, and windows have powers | A cap with a propeller |
| 4 | 4 | Boxes get soggy, and there are [two holes in the desktop](portals.md) | A wizard's hat |
| 5 | 5 | Boxes get soggy, and [the water rises](flood.md) | A captain's cap |

![The five hats, on a raccoon that stands, sits and is pleased](prize-hats.png)

Two more are planned. Which night you have reached, and the hat, are in [the save file](save.md).

## A night is a line in a table

Each line holds the text for the menu, the number of doughnuts, the rules, and the hat. Every rule is one bit, so a night can have any mix of them. The rest of the program asks `nightRules` which ones hold right now. Outside a round it is 0, and then a window is only a window.

To make your own night, look for `YOUR TURN` in the file. It takes two lines and no code.

## Windows with powers

| Do this | And this happens |
|---|---|
| Put a small window under the raccoon, at most a third of the screen wide | A trampoline. Every bounce is higher, up to 390 pixels |
| Put a wide window under it, at least half the screen wide | A conveyor belt. It runs three times as fast, and flies on when the window ends |
| Shake a window from side to side | An earthquake. The raccoon and the box jump, and the doughnut comes 120 pixels down |

Nothing happens to the windows themselves. The program only reads where they are, as always.

Windows has a shake of its own, which minimises all the other windows. It is called "Title bar window shake", in Settings, System, Multitasking. Windows 11 comes with it turned off. If yours is on, an earthquake also clears your desk.

## The rules in numbers

They are at the top of the file. Speeds are per step, and there are 60 steps in a second.

| Name | Value | Meaning |
|---|---|---|
| `BOUNCE_LEAST`, `BOUNCE_MOST` | 10, 22 | The slowest and fastest start of a bounce: 80 and 390 pixels high |
| `BOUNCE_MORE` | 4 | How much faster it goes up than it came down |
| `BOUNCE_ACROSS` | 3 | How far it drifts to the side |
| `TOSS_PET`, `TOSS_BOX` | 14, 8 | How hard an earthquake throws |
| `QUAKE_REST` | 120 | At most one earthquake every 2 seconds |
| `LOOSEN` | 120 | How far the doughnut comes down each time, in pixels |
| `SWING_LEAST` | 30 | A swing shorter than this, in pixels, does not count |
| `TURNS_NEEDED` | 4 | So many turns make an earthquake |
| `TURN_PATIENCE` | 30 | Each turn must come within half a second of the last |

## startNight

- **Inputs:** `night`
- **Output:** `nightRules` and `snacksWanted`
- **Calls:** nothing

## nextNight

- **Inputs:** `ecx` = the stars for this one
- **Output:** the next `night`, `bestStars` and a hat
- **Calls:** `wearHat`

Only a better result replaces an old one.

## wearHat

- **Inputs:** `ecx` = the night it was won in, or 0 for no hat
- **Output:** `hatWon`, and the raccoon with the hat on
- **Calls:** nothing

It wears the hat until it wins another one.

## nightTitle

- **Inputs:** `night`
- **Output:** the address of the text for [the menu](tray.md), in `rax`
- **Calls:** nothing

If you have won this night before, it adds how well that went, such as "(2 of 3 stars)".

## powerUnderfoot

- **Inputs:** the raccoon, `nightRules`
- **Output:** `TRAMPOLINE`, `BELT` or 0 in `eax`
- **Calls:** nothing

What can the window do that the raccoon stands on? The floor and the box can do nothing.

## bounce

- **Inputs:** `ecx` = how fast the raccoon came down
- **Output:** the raccoon, back in the air if that was a trampoline
- **Calls:** `powerUnderfoot`, `playSound` in [sound.asm](sound.md)

## feelWindows

- **Inputs:** `ecx` = steps taken
- **Output:** none
- **Calls:** `lookAt` in [world.asm](world.md), `feelShaking`

Finds the window in front, because that is the one somebody could be shaking. It also lets a loose doughnut come down, 4 pixels per step.

## feelShaking

- **Inputs:** `rcx` = where the front window is now, `edx` = steps since the last time
- **Output:** none
- **Calls:** `quake`

Adds up how far the window went. When it turns around, it asks whether that was far enough and soon enough. Four good turns in a row are an earthquake. Resizing a window is not shaking it, and neither is a trembling hand.

## quake

- **Inputs:** none
- **Output:** the raccoon, the box and the doughnut
- **Calls:** `playSound` in [sound.asm](sound.md)

A box in your hand stays there. A hand is stronger than an earthquake.
