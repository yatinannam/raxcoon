# main.asm

Source: [src/main.asm](../src/main.asm). Uses [win64.inc](win64.md), [clock.asm](clock.md), [physics.asm](physics.md), [box.asm](box.md), [game.asm](game.md), [portals.asm](portals.md), [stash.asm](stash.md), [flood.asm](flood.md), [save.asm](save.md), [window.asm](window.md) and [tray.asm](tray.md). Built by [build.ps1](build.md).

The program begins here, and spends its whole life in the loop below.

## Data

`onlyOneName` is the name that tells a second copy the first one is here.

`nextMessage` holds the message being handled. It lives in `.data?`, which is memory that starts as zeros and takes no room in the `.exe`.

## start

The first instruction Windows runs. There is no `main()` and no C runtime.

- **Inputs:** none
- **Output:** never returns. See the exit codes below
- **Calls:** `CreateMutexA`, `GetLastError`, `createTray` and `removeTray` in [tray.asm](tray.md), `CreateThread`, `startClock` and `resetClock` in [clock.asm](clock.md), `makeSounds` and `openSounds` in [sound.asm](sound.md), `startPhysics` and `updateWorld` in [physics.asm](physics.md), `createGame` in [game.asm](game.md), `createBox` in [box.asm](box.md), `createPortals` in [portals.asm](portals.md), `createStash` and `showStash` in [stash.asm](stash.md), `createFlood` in [flood.asm](flood.md), `loadGame` in [save.asm](save.md), `createCanvas` and `createPet` in [window.asm](window.md), `PeekMessageA`, `DispatchMessageA`, `MsgWaitForMultipleObjectsEx`, `ExitProcess`

What happens, in order:

1. Check that no other raccoon is running. If one is, leave quietly.
2. Set up the ways out: the tray icon with Quit, then the watchdog. If either fails, stop here.
3. Start the clock, find the floor, and read [the save file](save.md), if there is one. Then prepare the box, the holes and the stash, show the raccoon, and prepare the snack, the bin and the water. New windows go in front of older ones, so this order keeps the raccoon in front of the holes, the countdown in front of the raccoon, and the water in front of everybody.
4. Run the main loop until it is time to quit.
5. Take the icon away and exit.

| Exit code | Meaning |
|---|---|
| 0 | Closed normally |
| 1 | Something could not be set up, or the main loop broke |
| 2 | It was stuck, and the watchdog ended it |
| 3 | A raccoon was already running |

### The main loop

```
any messages waiting?     PeekMessageA
  WM_QUIT?  leave
  others?   hand them to their window with DispatchMessageA, and look again
take the steps that are due, and move things      updateWorld
sleep until the timer or a message                MsgWaitForMultipleObjectsEx
go round again
```

Up to milestone 1 the loop only had to wait for messages. Now it waits for two things at once: a message, or the moment the next step is due. When everything is still, the next step that matters is a whole second away.

## watchdog

- **Inputs:** none
- **Output:** never returns
- **Calls:** `Sleep`, `SendMessageTimeoutA`, `ExitProcess`

Runs on its own thread, which is a second worker inside the program. Every 5 seconds it sends the main thread an empty message. A healthy main thread answers at once. If there is no answer for 10 seconds, the main thread is stuck, and so is Quit, so the watchdog ends the program.

[The sandbox](build.md) tests both sides. A frozen raccoon must be ended, and a healthy one must be left alone.
