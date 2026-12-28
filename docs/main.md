# main.asm

Source: [src/main.asm](../src/main.asm). Uses [win64.inc](win64.md) and [window.asm](window.md). Built by [build.ps1](build.md).

The program begins here, and spends its whole life in the loop below.

## Data

`nextMessage` holds the message being handled. It lives in `.data?`, which is memory that starts as zeros and takes no room in the `.exe`.

## start

The first instruction Windows runs. There is no `main()` and no C runtime.

- **Inputs:** none
- **Output:** never returns. See the exit codes below
- **Calls:** `CreateThread`, `createMainWindow` in [window.asm](window.md), `GetMessageA`, `DispatchMessageA`, `ExitProcess`

It arms the emergency exit before it opens a window. If the exit cannot be set up, no window opens.

| Exit code | Meaning |
|---|---|
| 0 | Closed normally |
| 1 | Something could not be set up, or the message loop broke |
| 2 | The emergency exit ended the program |

### The message loop

```
wait for a message        GetMessageA
  0?  quit
 -1?  something broke, exit with code 1
hand it to our window     DispatchMessageA, which calls windowProc
go back and wait again
```

`GetMessageA` puts the program to sleep until something happens. That is why an untouched raccoon uses almost no processor time.

## emergencyExit

- **Inputs:** none
- **Output:** never returns
- **Calls:** `Sleep`, `ExitProcess`

Sleeps for 60 seconds, then ends the whole program.

It runs on its own thread, which is a second worker inside the program. The main thread could be stuck in an endless loop and this one would still wake up on time. [The sandbox](build.md) proves it by freezing the main thread and waiting.

It stays until the tray icon has a Quit that is proven to work.
