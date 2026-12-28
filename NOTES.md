# Notes

What each milestone taught. Written for someone who has never read assembly.

## Milestone 0: a message box

This code has since been replaced. To bring it back, run `git switch -c hello e397d6a`. To return, run `git switch main`.

### What is new

**Registers** are a handful of 8-byte slots inside the processor. Nearly every instruction reads or changes one. The ones that matter here:

| Register | Job in this program |
|---|---|
| `rcx`, `rdx`, `r8`, `r9` | Arguments 1 to 4 when calling a function |
| `rax` | Where a function leaves its answer |
| `rsp` | Points at the top of the stack |

`eax` is the lower half of `rax`. `MessageBoxA` returns a 4-byte number, so the code checks `eax`.

**Instructions** used so far:

| Instruction | Meaning |
|---|---|
| `mov rcx, 1` | Put 1 in `rcx` |
| `xor rcx, rcx` | Make `rcx` zero, in fewer bytes than `mov rcx, 0` |
| `lea rdx, name` | Put the address of `name` in `rdx`, without reading what is there |
| `sub rsp, 28h` | Reserve 40 bytes of stack. The `h` means hexadecimal |
| `test eax, eax` | Compare `eax` with zero, and remember the result |
| `jz label` | Jump to `label` if that result was zero |
| `call name` | Run a function, then come back |

### mov or lea?

This trips up everybody once.

```asm
mov rdx, greetingText    ; the bytes stored at greetingText
lea rdx, greetingText    ; the place where greetingText lives
```

Windows wants to know where the text is, so it needs `lea`. In a `WINCALL` line, writing `ADDR greetingText` picks `lea` for you.

### Why 28h?

Windows has two rules about the stack:

1. Before calling a function, leave 32 free bytes for it to use. This is called shadow space.
2. At every `call`, `rsp` must be a multiple of 16.

When `start` begins, `rsp` is 8 bytes off, because the call that got us there pushed an 8-byte return address. So we reserve 32 + 8 = 40 bytes, which is `28h`, and both rules hold.

### The bug we avoided

Reserving `20h` looks right, since 32 bytes is exactly the shadow space. But then `rsp` is not a multiple of 16. Some Windows functions do not care and others crash far away from the mistake, so it can seem to work for weeks.

Debug builds check this before every call and stop on the spot. We tested the check by reserving `20h` on purpose. The program stopped with code `0x80000003`, which means "breakpoint", before the message box appeared.

### Your turn

Bring the old code back as shown above, then look for `YOUR TURN` in `src/main.asm`. Make the raccoon ask a question, and react when the answer is No.

## Milestone 1a: a window that stays

Code: [src/main.asm](src/main.asm) and [src/window.asm](src/window.asm). Walkthroughs: [docs/main.md](docs/main.md) and [docs/window.md](docs/window.md).

### What is new

**The message loop.** A message box does its job and leaves. A window has to stay and react. Windows sends your program messages such as "you were clicked" and "you are closing". Your program waits for one, deals with it, and waits again, until it is told to quit.

**A callback.** Until now we called Windows. `windowProc` is the other way round: we give Windows its address, and Windows calls it. The arguments arrive in the same four registers we use when calling: `rcx`, `rdx`, `r8`, `r9`.

**New instructions:**

| Instruction | Meaning |
|---|---|
| `cmp edx, 2` | Compare `edx` with 2, and remember the result |
| `je label` | Jump if the two were equal |
| `js label` | Jump if the last result was negative |
| `jmp label` | Always jump |
| `movzx eax, ax` | Keep the lowest 2 bytes of `eax` and clear the rest |
| `add rsp, 68h` | Give back the stack space reserved at the start |
| `ret` | Return to whoever called us |

`start` never returned, so it never needed the last two. Every procedure that returns must put `rsp` back exactly where it found it. `ret` reads the return address from there.

### Why 68h this time?

`CreateWindowExA` takes 12 arguments. Four fit in registers and the other eight go on the stack, 8 bytes each.

32 bytes of shadow space + 64 for those eight = 96. Add 8 for alignment and you get 104, which is `68h`.

### The bug we avoided

`GetMessageA` looks like it answers yes or no: a message, or time to quit. It has a third answer, -1, for an error. Code that only checks for zero treats the error as a message, fails again, and spins at full speed forever. That is what `js failed` is for.

### Your turn

Look for `YOUR TURN` in `src/window.asm`. Make the raccoon complain when you click inside the window. You will meet the permission list on the way.
