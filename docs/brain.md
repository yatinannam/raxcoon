# brain.asm

Source: [src/brain.asm](../src/brain.asm). Uses [win64.inc](win64.md), [physics.asm](physics.md), [box.asm](box.md), [game.asm](game.md) and [sprites.asm](sprites.md). Called by [physics.asm](physics.md).

Decides what the raccoon is doing, and plays the film for it.

## The mind of a raccoon

The raccoon is always in one state. This table picks the next one, 60 times per second. Read it from the top. The first line that fits wins.

| If it is | and | but not | then it is |
|---|---|---|---|
| anything | in the air | | falling |
| falling | | | landing |
| landing | | at the end of the film | still landing |
| anything | undisturbed for two minutes | | sleeping |
| anything | on a box | bored of it | sitting |
| anything | in a round | | walking |
| anything | | | idle |

In the program, each line is four bytes. Every fact, such as "in the air", is one bit.

## The films

| State | Film |
|---|---|
| Idle | Stands still, blinks, glances behind it, blinks twice. 9 seconds |
| Walking | One foot, stand, other foot, stand. Half a second |
| Falling | Arms one way, arms the other way |
| Landing | Flat, for a fifth of a second |
| Sitting | One picture |
| Sleeping | Breathes in and out |

Each picture also says how much lower the head is than usual, so that [the doughnut](game.md) stays on it.

## startFilm

- **Inputs:** `ecx` = the new state
- **Output:** the state, the picture, and how long to show it
- **Calls:** nothing

## think

- **Inputs:** `ecx` = steps that passed since the last time
- **Output:** the raccoon's state and picture
- **Calls:** `startFilm`

Lets the film run on, collects the facts, and goes down the table. It never moves the raccoon. [physics.asm](physics.md) and [game.asm](game.md) do that.
