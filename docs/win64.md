# win64.inc

Source: [src/win64.inc](../src/win64.inc). Used by [main.asm](main.md).

Constants, the list of Windows functions the linker should find, and two macros. A macro is a template: the assembler replaces it with real instructions before building.

## WINCALL

Calls a Windows function.

```asm
WINCALL MessageBoxA, 0, ADDR greetingText, ADDR greetingTitle, MB_OK
```

becomes

```asm
xor     rcx, rcx              ; argument 1: no owner window
lea     rdx, greetingText     ; argument 2: address of the text
lea     r8, greetingTitle     ; argument 3: address of the title
mov     r9, MB_OK             ; argument 4: which buttons
call    MessageBoxA
```

(`MB_OK` is a named 0, so this one uses `mov`. Only a literal `0` becomes `xor`.)

In debug builds it also checks that `rsp` is a multiple of 16 just before the call, and stops the program if not.

### Traps

- **Arguments load left to right.** `WINCALL Something, 5, rcx` passes 5 twice, because argument 1 overwrites `rcx` before argument 2 reads it.
- **Arguments 5 and up** must be a register or a small number.
- **The called function may destroy** `rax`, `rcx`, `rdx`, `r8` to `r11` and `xmm0` to `xmm5`.
- **It does not reserve stack space.** The procedure using it does that once, at its start.

## LOADARG

A helper for `WINCALL`. It picks `lea`, `xor` or `mov` for one argument.

## Adding a Windows function

1. Add an `EXTERN name:PROC` line here.
2. Add the name to [allowed-imports.txt](../src/allowed-imports.txt), with a reason. Without this [the build](build.md) deletes the program.
