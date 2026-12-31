# brain.asm

Source: [src/brain.asm](../src/brain.asm). Uses [win64.inc](win64.md), [physics.asm](physics.md), [box.asm](box.md), [game.asm](game.md), [touch.asm](touch.md), [sprites.asm](sprites.md) and [sound.asm](sound.md). Called by [physics.asm](physics.md).

Decides what the raccoon is doing, and plays the film for it.

## The mind of a raccoon

The raccoon is always in one state. This table picks the next one, 60 times per second. Read it from the top. The first line that fits wins.

| If it is | and | but not | then it is |
|---|---|---|---|
| anything | in the air | | falling |
| falling | | | landing |
| landing | | at the end of the film | still landing |
| anything | [stroked](touch.md) | in a round, or on its way to bed | pleased |
| anything | undisturbed for two minutes | | sleeping |
| anything | on a box | bored of it | sitting |
| anything | in a round, or on its way to bed | | walking |
| anything | | | idle |

In the program, each line is four bytes. Every fact, such as "in the air", is one bit.

After [a round](game.md) it does not wait two minutes to sleep. Once it is back in its corner, `game.asm` winds the clock forward.

## The films

| State | Film |
|---|---|
| Idle | Stands still, blinks, glances behind it, blinks twice. 9 seconds |
| Walking | One foot, stand, other foot, stand. Half a second |
| Falling | Arms one way, arms the other way. The third picture squeaks |
| Landing | Flat, for a fifth of a second |
| Sitting | One picture |
| Pleased | Sits with its eyes closed. A heart goes up and down |
| Sleeping | Rustles, then breathes in and out |

Each picture also says how much lower the head is than usual, so that [the doughnut](game.md) and [the hat](nights.md) stay on it, and which [sound](sound.md) it makes when it appears.

The last line of a film says where to go on. Most start again from the top. Falling and sleeping go on after the sound, so that the raccoon squeaks once per fall, and does not rustle with every breath.

## startFilm

- **Inputs:** `ecx` = the new state
- **Output:** the state, the picture, and how long to show it
- **Calls:** nothing

## think

- **Inputs:** `ecx` = steps that passed since the last time
- **Output:** the raccoon's state and picture
- **Calls:** `startFilm`, `playSound` in [sound.asm](sound.md)

Lets the film run on, collects the facts, and goes down the table. It never moves the raccoon. [physics.asm](physics.md) and [game.asm](game.md) do that.
