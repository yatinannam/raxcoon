# game.asm

Source: [src/game.asm](../src/game.asm). Uses [win64.inc](win64.md), [physics.asm](physics.md), [box.asm](box.md), [window.asm](window.md), [sprites.asm](sprites.md), [brain.asm](brain.md), [sound.asm](sound.md) and [clock.asm](clock.md). Called by [main.asm](main.md), [tray.asm](tray.md) and [physics.asm](physics.md).

Trash Night: one raccoon, one snack, one bin, 60 seconds.

![The raccoon, with a doughnut on its head, walking toward a bin with a sign that says 42](round.png)

## How a round goes

1. You choose Play in [the tray menu](tray.md). A snack appears somewhere in the upper half of the screen. The bin appears on the taskbar, on the other side.
2. The raccoon walks by itself. It turns around at the side of the screen, and walks straight off the edge of a window.
3. If it touches the snack, it carries it on its head.
4. If it touches the bin with the snack, you win, and the sign says YAY. If a minute passes first, the sign says AWW.
5. After 4 seconds, the bin packs up and leaves.

Opening the tray menu pauses the round. Choosing Play again starts a new one.

`gameState` says where we are: `NO_ROUND`, `PLAYING` or `ROUND_OVER`.

## The rules in numbers

They are all at the top of the file, and they decide whether the game is fun. Change one, build, and see.

| Name | Value | Meaning |
|---|---|---|
| `ROUND_STEPS` | 3,600 | A round lasts 60 seconds |
| `RESULT_STEPS` | 240 | The sign shows the result for 4 seconds |
| `SIT_STEPS` | 120 | The raccoon sits on a box that nobody holds for 2 seconds, then walks off |
| `BORED_STEPS` | 180 | After that it ignores the box for 3 seconds, unless you pick the box up |
| `WALK_SPEED` | 2 | 120 pixels per second |
| `REACH` | 40 | How close counts as touching, in pixels |

`CARRY_SPEED`, the speed limit for a box with a raccoon on it, is in [box.asm](box.md).

## createGame

- **Inputs:** none
- **Output:** 0 in `rax` if it failed
- **Calls:** `createActor` in [window.asm](window.md)

Prepares the snack and the bin when the program starts, without showing them.

## startRound

- **Inputs:** none
- **Output:** none
- **Calls:** `nextRandom`, `showSeconds`, `showActor` in [window.asm](window.md), `ShowWindow`, `bringBox` in [box.asm](box.md), `playSound` in [sound.asm](sound.md)

Puts everything in place and starts the clock.

## nextRandom

- **Inputs:** `ecx` = a limit
- **Output:** a number in `eax`, from 0 up to but not including the limit
- **Calls:** nothing

Stirs a number with itself, three times. The method is called xorshift. It is not random at all, but nobody can tell by looking.

## walkPet

- **Inputs:** `ecx` = steps to take
- **Output:** the raccoon
- **Calls:** `keepOnScreen` in [physics.asm](physics.md)

Moves the raccoon sideways, if [the brain](brain.md) says it is walking, and keeps track of its patience with the box. While you hold the box, its patience does not run out. It does not check for edges. [physics.asm](physics.md) notices when there is nothing left to stand on.

## updateGame

- **Inputs:** `ecx` = steps taken
- **Output:** none
- **Calls:** `showSeconds`, `isNear`, `showActor` in [window.asm](window.md), `ShowWindow`, `playSound` in [sound.asm](sound.md)

The referee. Counts down, notices who touched what, and ends the round.

## showSeconds

- **Inputs:** `stepsLeft`
- **Output:** the bin
- **Calls:** nothing

Writes the seconds on the sign, and only when the number changes. It rounds up, so the sign never says 0 while you can still win.

## isNear

- **Inputs:** `rcx` and `rdx` = two actors
- **Output:** 1 in `eax` if they touch
- **Calls:** nothing

## propProc

- **Inputs:** `rcx` = window handle, `edx` = message, `r8` and `r9` = details
- **Output:** the answer in `rax`, usually 0
- **Calls:** `PostQuitMessage`, `DefWindowProcA`

Windows calls this for messages sent to the snack or the bin. They do nothing when clicked. If one gets closed by force, the program ends, because a game with half its pieces missing is no game.
