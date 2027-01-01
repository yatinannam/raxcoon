# game.asm

Source: [src/game.asm](../src/game.asm). Uses [win64.inc](win64.md), [physics.asm](physics.md), [box.asm](box.md), [nights.asm](nights.md), [window.asm](window.md), [sprites.asm](sprites.md), [brain.asm](brain.md), [sound.asm](sound.md), [touch.asm](touch.md), [stroll.asm](stroll.md), [portals.asm](portals.md), [flood.asm](flood.md), [save.asm](save.md), [stash.asm](stash.md) and [clock.asm](clock.md). Called by [main.asm](main.md), [stroll.asm](stroll.md), [tray.asm](tray.md), [touch.asm](touch.md), [portals.asm](portals.md) and [physics.asm](physics.md).

Trash Night: one raccoon, some snacks, one bin, 60 seconds.

![The raccoon, with a doughnut on its head, walking toward a bin with a sign that says 42](round.png)

## How a round goes

1. You click the doughnut that [the raccoon dreams of](touch.md), or choose Play in [the menu](tray.md). The bin appears on the taskbar, at the left or the right. A snack appears in the upper half of the screen, on the other side. The sign says which night it is, such as N1.
2. The raccoon walks by itself. It turns around at the side of the screen, and walks straight off the edge of a window.
3. If it touches the snack, it carries it on its head.
4. If it touches the bin with the snack, that one is done. When [the night](nights.md) wants more, the sign says how far you are, such as 1/2, and the next snack appears.
5. With the last one in the bin you win. The sign says YAY, and then shows one to three stars. The raccoon gets [a hat](nights.md). Next time comes the next night. If a minute passes first, the sign says AWW, and you can try the same night again.
6. The snack is gone at once, and the box in a puff of dust. After 4 seconds the bin leaves, too. The raccoon walks to the nearer side of the screen, piles up [its stash](stash.md), dreams of the next doughnut, and naps.

![Three bins with one, two and three stars](prize-stars.png)

Opening the menu pauses the round. Choosing Play again starts a new one.

`gameState` says where we are: `NO_ROUND`, `PLAYING` or `ROUND_OVER`.

## The rules in numbers

They are all at the top of the file, and they decide whether the game is fun. Change one, build, and see.

| Name | Value | Meaning |
|---|---|---|
| `ROUND_STEPS` | 3,600 | A round lasts 60 seconds |
| `RESULT_STEPS` | 240 | The sign shows the result for 4 seconds |
| `THREE_STARS`, `TWO_STARS` | 1,200, 600 | Three stars for at least 20 seconds left, two for at least 10. Everybody else gets one |
| `SIT_STEPS` | 120 | The raccoon sits on a box that nobody holds for 2 seconds, then walks off |
| `BORED_STEPS` | 180 | After that it ignores the box for 3 seconds, unless you pick the box up |
| `WALK_SPEED` | 2 | 120 pixels per second |
| `BELT_SPEED` | 4 | On top of that, on a wide window in a night when [windows have powers](nights.md#windows-with-powers) |
| `SWIM_SPEED` | 1 | 60 pixels per second, [in the water](flood.md) |
| `MESSAGE_STEPS` | 90 | How long the sign says something other than the seconds |
| `NAP_SOON` | 60 | Back in its corner, it looks around for a second before it sleeps |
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
- **Calls:** `startNight` in [nights.asm](nights.md), `nextRandom`, `holdSign`, `placeSnack`, `showActor` in [window.asm](window.md), `ShowWindow`, `bringBox` in [box.asm](box.md), `endDream` in [touch.asm](touch.md), `hideStash` in [stash.asm](stash.md), `openPortals` in [portals.asm](portals.md), `openFlood` in [flood.asm](flood.md), `playSound` in [sound.asm](sound.md)

Puts everything in place and starts the clock. Every round begins with a new, dry box.

## placeSnack

- **Inputs:** the bin
- **Output:** the snack
- **Calls:** `nextRandom`

Hangs a snack in the upper half of the screen, on the side where the bin is not.

## nextRandom

- **Inputs:** `ecx` = a limit
- **Output:** a number in `eax`, from 0 up to but not including the limit
- **Calls:** nothing

Stirs a number with itself, three times. The method is called xorshift. It is not random at all, but nobody can tell by looking.

## walkPet

- **Inputs:** `ecx` = steps to take
- **Output:** the raccoon
- **Calls:** `strollPet` in [stroll.asm](stroll.md), `isWalking` in [brain.asm](brain.md), `powerUnderfoot` in [nights.asm](nights.md), `keepOnScreen` in [physics.asm](physics.md), `moveToward` in [box.asm](box.md), `showStash` in [stash.asm](stash.md)

Moves the raccoon sideways, if [the brain](brain.md) says it is walking, and keeps track of its patience with the box. While you hold the box, its patience does not run out. It does not check for edges. [physics.asm](physics.md) notices when there is nothing left to stand on.

`flight` remembers how fast it moves to the side in the air. Usually that is 0, and it falls straight down. After a trampoline or a conveyor belt it is not.

After a round, `homeward` is 1. Then the raccoon walks to the nearer side of the screen, and `walkPet` tells [the brain](brain.md) that almost two quiet minutes have passed. So it falls asleep a second later.

Between rounds, [stroll.asm](stroll.md) decides where it goes.

## updateGame

- **Inputs:** `ecx` = steps taken
- **Output:** none
- **Calls:** `showSeconds`, `isNear`, `overHead`, `placeSnack`, `holdSign`, `nextNight` in [nights.asm](nights.md), `foldBox` in [box.asm](box.md), `closePortals` in [portals.asm](portals.md), `floorUnder` in [flood.asm](flood.md), `saveGame` in [save.asm](save.md), `startDream` in [touch.asm](touch.md), `showActor` in [window.asm](window.md), `ShowWindow`, `playSound` in [sound.asm](sound.md)

The referee. Counts down, notices who touched what, counts the snacks, and ends the round. Then it has [the result written down](save.md).

A raccoon that swims needs all four paws. So it cannot take a snack, and loses the one it has. Look for `YOUR TURN` in the file to make the flood a little kinder.

The stars are not text. They are a drawing that is [painted on top](window.md#paintactor) of the bin, the same way as the hat on the raccoon.

## overHead

- **Inputs:** the raccoon, `headDrop`
- **Output:** the snack
- **Calls:** nothing

Puts the snack above the raccoon's head, or as close to it as the top of the screen allows. The doughnut it carries and the one it dreams of both hang there.

## holdSign

- **Inputs:** `signText`
- **Output:** the bin
- **Calls:** nothing

Lets the sign say something else for a second and a half. Then the countdown is back.

## showSeconds

- **Inputs:** `stepsLeft`, `messageLeft`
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
- **Calls:** `startRound`, `PostQuitMessage`, `DefWindowProcA`

Windows calls this for messages sent to the snack, the bin or [the stash](stash.md). A click on the snack starts a round, but only while it is a dream. The others do nothing when clicked. If one gets closed by force, the program ends, because a game with half its pieces missing is no game.
