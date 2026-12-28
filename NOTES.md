# Notes

What each milestone taught. Written for someone who has never read assembly.

## Milestone 0: a message box

Code: [src/main.asm](src/main.asm). Walkthrough: [docs/main.md](docs/main.md).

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

Look for `YOUR TURN` in `src/main.asm`. Make the raccoon ask a question, and react when the answer is No.
