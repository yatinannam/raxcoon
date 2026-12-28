# main.asm

Source: [src/main.asm](../src/main.asm). Uses [win64.inc](win64.md) and [window.asm](window.md). Built by [build.ps1](build.md).

The program begins here, and spends its whole life in the loop below.

## Data

`nextMessage` holds the message being handled. It lives in `.data?`, which is memory that starts as zeros and takes no room in the `.exe`.

## start

The first instruction Windows runs. There is no `main()` and no C runtime.

- **Inputs:** none
- **Output:** never returns. Exit code 0 after a normal close, 1 if something went wrong
- **Calls:** `createMainWindow` in [window.asm](window.md), `GetMessageA`, `DispatchMessageA`, `ExitProcess`

### The message loop

```
wait for a message        GetMessageA
  0?  quit
 -1?  something broke, exit with code 1
hand it to our window     DispatchMessageA, which calls windowProc
go back and wait again
```

`GetMessageA` puts the program to sleep until something happens. That is why an open but untouched window uses almost no processor time.

The `int 3` at the end never runs. If `ExitProcess` ever did return, it would stop the program there instead of letting it run into whatever bytes come next.
