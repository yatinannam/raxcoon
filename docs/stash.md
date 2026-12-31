# stash.asm

Source: [src/stash.asm](../src/stash.asm). Uses [win64.inc](win64.md), [physics.asm](physics.md), [game.asm](game.md), [window.asm](window.md) and [sprites.asm](sprites.md). Called by [main.asm](main.md) and [game.asm](game.md).

The doughnuts it has won, in a pile next to its bed.

![One doughnut, a pile of three, and a pile of six](prize-stash.png)

Every doughnut in the bin counts, even in a night that was lost. The raccoon brings them home in secret. The pictures show 1, 3 and 6. After that, it eats the rest.

`stashed` is the number so far. Like [the nights](nights.md), it is forgotten when you quit, because the raccoon writes nothing to your PC.

## createStash

- **Inputs:** none
- **Output:** 0 in `rax` if it failed
- **Calls:** `createActor` in [window.asm](window.md)

Prepares the pile when the program starts, without showing it.

## showStash

- **Inputs:** `stashed`, and the raccoon in its corner
- **Output:** the pile
- **Calls:** `showActor` in [window.asm](window.md), `ShowWindow`

Puts it next to the raccoon, on the side that is still on the screen. If there is nothing to show, it shows nothing.

## hideStash

- **Inputs:** none
- **Output:** none
- **Calls:** `ShowWindow`

Every round begins with a tidy floor.
