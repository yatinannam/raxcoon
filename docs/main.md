# main.asm

Source: [src/main.asm](../src/main.asm). Uses [win64.inc](win64.md). Built by [build.ps1](build.md).

The program begins and ends here.

## Data

`greetingTitle` and `greetingText` are the words in the message box. They live in `.const`, which is read-only. Each ends with a zero byte, because that is how Windows knows where text stops. `13, 10` starts a new line.

## start

The first instruction Windows runs. There is no `main()` and no C runtime.

- **Inputs:** none
- **Output:** never returns. Exit code 0 if the box was shown, 1 if Windows could not show it
- **Calls:** `MessageBoxA`, `ExitProcess`

What happens, in order:

1. Reserve 40 bytes of stack. The reason for that number is in [NOTES.md](../NOTES.md).
2. Show the message box and wait for the user.
3. `MessageBoxA` leaves 0 in `eax` if it failed. If so, jump to `failed` and exit with code 1.
4. Otherwise exit with code 0.

The `int 3` at the end never runs. If `ExitProcess` ever did return, it would stop the program there instead of letting it run into whatever bytes come next.

### Why the lines starting with a dot?

`.allocstack` and `.endprolog` produce no instructions. They record how `start` set up the stack, so that Windows and debuggers can walk back through it after a crash.
