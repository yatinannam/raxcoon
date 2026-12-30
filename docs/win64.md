# win64.inc

Source: [src/win64.inc](../src/win64.inc). Used by every source file.

Constants, structures, the list of Windows functions the linker should find, and two macros. A macro is a template: the assembler replaces it with real instructions before building.

## WINCALL

Calls a Windows function. It works for our own procedures too, because they follow the same rules.

```asm
WINCALL PeekMessageA, ADDR nextMessage, 0, 0, 0, PM_REMOVE
```

becomes

```asm
lea     rcx, nextMessage      ; argument 1: where to put the message
xor     edx, edx              ; argument 2: any window
xor     r8d, r8d              ; arguments 3 and 4: any kind of message
xor     r9d, r9d
mov     qword ptr [rsp+20h], PM_REMOVE    ; argument 5 goes on the stack
call    PeekMessageA
```

With no arguments, as in `WINCALL DefWindowProcA`, it leaves the registers alone. That is handy for passing on exactly what we were given.

In debug builds it also checks that `rsp` is a multiple of 16 just before the call, and stops the program if not.

### Traps

- **Arguments load left to right.** `WINCALL Something, 5, rcx` passes 5 twice, because argument 1 overwrites `rcx` before argument 2 reads it.
- **Arguments 5 and up** must be a register or a small number.
- **The called function may destroy** `rax`, `rcx`, `rdx`, `r8` to `r11` and `xmm0` to `xmm5`.
- **It does not reserve stack space.** The procedure using it does that once, at its start.

## LOADARG

A helper for `WINCALL`. It picks `lea`, `xor` or `mov` for one argument. A plain number goes into the lower half of the register, which clears the upper half too and saves a byte or two each time. A value that is in the right register already is left there.

## Structures

`WNDCLASSEX`, `BITMAPINFOHEADER`, `NOTIFYICONDATA`, `MONITORINFO`, `WINDOWINFO` and `MSG` are blocks of memory whose layout Windows defines. Every field has to sit at exactly the right distance from the start. Get one wrong and Windows reads the wrong bytes without complaining.

So the `.ERRNZ` lines check the total size of each one, and stop the build if it is wrong.

## Adding a Windows function

1. Add an `EXTERN name:PROC` line here.
2. Add the name to [allowed-imports.txt](../src/allowed-imports.txt), with a reason. Without this [the build](build.md) deletes the program.
