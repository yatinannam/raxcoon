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

**A callback.** Until now we called Windows. `windowProc`, now called `petProc`, is the other way round: we give Windows its address, and Windows calls it. The arguments arrive in the same four registers we use when calling: `rcx`, `rdx`, `r8`, `r9`.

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

This version has since been replaced. To bring it back, run `git switch -c poke 24f7e55`. To return, run `git switch main`.

Then look for `YOUR TURN` in `src/window.asm`. Make the raccoon complain when you click inside the window. You will meet the permission list on the way.

## Milestone 1b: a see-through square

Code: [src/window.asm](src/window.asm) and [src/main.asm](src/main.asm). Walkthroughs: [docs/window.md](docs/window.md) and [docs/main.md](docs/main.md).

### What is new

**Pixels are numbers.** Each one is 4 bytes, written as alpha, red, green, blue. `FFE08A3C` is solid orange: alpha `FF`, red `E0`, green `8A`, blue `3C`. Alpha `00` is invisible. A picture is a long row of these, so drawing is writing numbers into memory.

**Loops.** `drawSquare` has two, one inside the other. The outer one counts rows and the inner one counts columns. A loop in assembly is a counter, a comparison, and a jump back up.

```asm
    xor     edx, edx            ; start at 0
nextPixel:
    ; ... draw one pixel ...
    inc     edx                 ; add 1
    cmp     edx, PET_SIZE
    jl      nextPixel           ; not there yet, so go round again
```

**A second thread.** The emergency exit runs alongside the rest of the program. It has its own registers and its own stack, so nothing the main thread does can disturb it. (In milestone 1c a watchdog takes its place.)

**New instructions:**

| Instruction | Meaning |
|---|---|
| `inc edx` | Add 1 to `edx` |
| `jl label` | Jump if the first number compared was smaller |
| `cmovg eax, edx` | Copy `edx` into `eax`, but only if the first number compared was greater |
| `mov dword ptr [rcx], r10d` | Write 4 bytes to the address held in `rcx` |

The square brackets matter. `rcx` is an address. `[rcx]` is what is stored there.

### r8 or r8d?

They are the same register. `r8` is all 8 bytes and `r8d` is the lower 4, the way `eax` is the lower half of `rax`. Row and column numbers are small, so 4 bytes is plenty, and the instructions are often shorter.

### The bug we avoided

Windows expects each colour to be multiplied by its alpha already. This is called premultiplied alpha. Solid pixels look right either way, so the mistake hides until the first half see-through pixel, which then glows far too brightly. Ours are all fully solid or fully invisible, so we are safe for now. The exercise is not.

### Your turn

The square has since been replaced by a raccoon, and this exercise moved with it. See milestone 2b. To look at the square's code again, run `git show e7f49a5:src/window.asm`.

## Milestone 1c: a way out

Code: [src/tray.asm](src/tray.asm) and [src/main.asm](src/main.asm). Walkthroughs: [docs/tray.md](docs/tray.md) and [docs/main.md](docs/main.md).

### What is new

**Registers that survive a call.** A function may overwrite `rcx`, `rdx` and a few others, so anything kept there is lost after a `call`. Others, such as `rbx`, must be handed back unchanged. That makes `rbx` a safe place to keep something, but the rule applies to us as well: save the old value first, and restore it at the end.

```asm
    push    rbx                 ; save the old value on the stack
    ; ... use rbx freely ...
    pop     rbx                 ; put it back
    ret
```

**New instructions:**

| Instruction | Meaning |
|---|---|
| `push rbx` | Move `rsp` down by 8 and store `rbx` there |
| `pop rbx` | Load `rbx` from there and move `rsp` back up |
| `jne label` | Jump if the two numbers compared were different |

**A mutex.** An object with a name that every program can see. The first copy creates it. The second finds it already there and leaves.

**Text in a register.** "Raxcoon" and its zero byte are exactly 8 bytes, so one `mov` copies the whole word. To the processor, text is only more numbers.

### Why 60h and not 68h?

In milestone 1a the same call to `CreateWindowExA` needed `68h`, and the last 8 were only there for alignment. Now `push rbx` moves `rsp` by 8 first and does that job, so `60h` is enough.

### The bug we avoided

When the taskbar crashes, it forgets every icon. Ours holds the only Quit, so losing it would leave a raccoon that cannot be asked to leave. Windows announces the new taskbar with a message, and we add the icon again when it arrives. The sandbox crashes the taskbar on purpose to check.

### Your turn

Look for `YOUR TURN` in `src/tray.asm`. Teach the raccoon to nap.

## Milestone 2: gravity

Code: [src/physics.asm](src/physics.asm) and [src/clock.asm](src/clock.asm). Walkthroughs: [docs/physics.md](docs/physics.md) and [docs/clock.md](docs/clock.md).

### What is new

**Falling is two additions.** Every step, add gravity to the speed, then add the speed to the position. That is all. The curve you see comes from doing it 60 times a second.

**Fixed point.** After one step the raccoon has moved 0.625 pixels, and these registers cannot hold a fraction. So we count in 65536ths of a pixel, the way a shop counts in cents and not in dollars. 65536 is convenient because it is 2 multiplied by itself 16 times, so converting is a shift by 16 bits.

**New instructions:**

| Instruction | Meaning |
|---|---|
| `shl eax, 16` | Shift left by 16 bits, which multiplies by 65536 |
| `sar eax, 16` | Shift right by 16 bits, which divides by 65536 and keeps the sign |
| `div rcx` | Divide the 16-byte number in `rdx:rax` by `rcx`. The answer goes to `rax`, the remainder to `rdx` |
| `mul rcx` | Multiply `rax` by `rcx`. The 16-byte answer goes to `rdx:rax` |
| `neg eax` | Flip the sign |
| `dec ebx` | Subtract 1 |

### sar or shr?

Both shift right. `shr` fills the gap with zeros, and `sar` fills it with copies of the sign. Above the top of the screen, positions are negative. With `shr`, -64 would turn into 65472, and the raccoon would be somewhere below the floor of the building.

### Why clear rdx before div?

`div` always divides the pair `rdx:rax`. If `rdx` holds leftovers, the number is enormous, the answer does not fit, and the program crashes. `xor edx, edx` before `div` should become a reflex.

### The bugs we avoided

**Falling through the floor.** Testing whether the raccoon is exactly at the floor works while it is slow. At 30 pixels per step it jumps from above the floor to below it, and never matches. So the test is "at or below".

**Tying speed to the screen.** Moving once per screen refresh is simpler, and then the raccoon falls more than twice as fast on a 144 Hz screen. The steps here come from the clock.

### Your turn

Look for `YOUR TURN` in `src/physics.asm`. Make the raccoon bounce.

## Milestone 2b: a raccoon

Code: [src/sprites.asm](src/sprites.asm). Drawing: [sprites/idle.txt](sprites/idle.txt). Walkthrough: [docs/sprites.md](docs/sprites.md).

### What is new

**Numbers in place of colours.** A full colour takes 4 bytes. The raccoon only has 10 of them, plus see-through, so each pixel stores a number from 0 to 15 that says which colour to use. The list of colours is called a palette. It works like painting by numbers.

**Half a byte.** A number from 0 to 15 needs 4 bits, and a byte has 8, so two pixels share each byte. In hexadecimal you can see them: in `35h`, the left pixel is colour 3 and the right one is colour 5. To get the left one, shift right by 4 bits. To get the right one, keep only the lower 4 bits with `and`.

**Looking something up in a list.** `[r8 + rax * 4]` means: start at `r8`, then go `rax` items further, at 4 bytes each. The processor does this sum as part of reading memory. It can multiply by 1, 2, 4 or 8.

**New instructions:**

| Instruction | Meaning |
|---|---|
| `and eax, 0Fh` | Keep only the bits that are also set in `0Fh`, which is the lower 4 |
| `test r10d, 1` | Look at the lowest bit only. It is 1 for odd numbers |
| `movzx eax, byte ptr [rdx + r11]` | Read one byte, and clear the rest of the register |

### Why not write [palette + rax * 4]?

Because a program may be loaded anywhere in memory, addresses inside it are written as a distance from the current instruction. The processor can do that, or add a register times 4, but not both at once. So `lea r8, palette` fetches the address first.

### The bug we avoided

**Drawing past the end.** Each pixel is written to the current row and to the row below. After a row of the sprite, the next free row is two further down, not one. Without the extra step, every row would overwrite half of the one before, and the raccoon would come out squashed. Skip one row too many, and it writes past the end of the picture, over memory that belongs to something else. The self-test puts a known number right after the picture and checks that it survives.

### Your turn

Look for `YOUR TURN` in `src/sprites.asm`. Make a ghost raccoon, first the wrong way and then the right way. The sandbox's Behaviour check will complain that the colours are off, because it compares every pixel with the drawing.

## Milestone 3: standing on windows

Code: [src/world.asm](src/world.asm), [src/physics.asm](src/physics.asm) and [src/box.asm](src/box.asm). Walkthroughs: [docs/world.md](docs/world.md), [docs/physics.md](docs/physics.md) and [docs/box.md](docs/box.md).

### What is new

**Structures of our own.** Until now every structure was one Windows defined. `ACTOR` is ours: a place, a speed, and what is under the feet. There are two of them, the raccoon and the box. `physicsStep` gets the address of one in `rcx` and does not care which.

```asm
    mov     rbx, rcx                    ; rbx = address of an actor
    mov     eax, [rbx].ACTOR.speed      ; read one field of it
```

The assembler turns `.speed` into a distance from the start of the structure. So this one instruction works for the raccoon, the box, and every snack still to come.

**A list.** `surfaces` has room for 64 windows, one after another. To get to the next one, add the size of one. To find number 5, multiply 5 by the size and add the start.

**Keeping things across a call.** Any call may destroy `rax`, `rcx`, `rdx` and `r8` to `r11`. So whatever you still need goes into `rbx`, `rsi`, `rdi` or `r12`, which every procedure has to hand back unchanged. That is why so many procedures here start with a few `push` lines and end with the matching `pop` lines in reverse.

**New instructions:**

| Instruction | Meaning |
|---|---|
| `lea esi, [rdx + rax]` | Add two registers and put the answer in a third. It reads no memory |
| `js label` | Jump if the last answer was negative |
| `jae` and `ja` | Like `jge` and `jg`, but for numbers that have no sign |
| `cmovl eax, ecx` | Copy, but only if the first number compared was smaller |
| `movsx eax, r9w` | Copy the lower 2 bytes of `r9`, and fill the rest with the sign |

### One comparison for two limits

The raccoon falls off if a window moves more than 100 pixels in a step, in either direction. That sounds like two comparisons, "below -100" and "above 100". Add 100 first, and the good range becomes 0 to 200. Now compare without signs: a negative number has its highest bit set, so without a sign it looks enormous. One `ja` catches both ends.

### The bugs we hit

**Landing on thin air.** The list of windows is made 10 times per second while the raccoon stands on one. Suppose the window closes just after the list was made. The raccoon notices at once and lets go, but the old list still says the window is there, so it lands on it again. It would hang in the air until the next list. Now it waits one step before falling, and falling always starts with a fresh list.

**Grabbing the box in the wrong place.** The first version asked for the mouse position when it handled the click. By then a fast hand has moved on, and the box ended up 8 pixels off. The message itself says where the click was, so now we use that. The sandbox found this one, by dragging the box and measuring where it went.

Both are the same mistake: facts from two different moments, used as if they belonged together. When something looks impossible, ask how old each piece of information is.

### Your turn

Look for `YOUR TURN` in `src/box.asm`. Send the box away with a right click, then watch what happens when there is still nowhere to stand. This one is safe to push. The sandbox never right-clicks the box.

The bounce exercise from milestone 2 is still in `src/physics.asm`. It now makes the box bounce too.

## Milestone 4: a rough round

Code: [src/game.asm](src/game.asm), and `drawText` in [src/sprites.asm](src/sprites.asm). Walkthroughs: [docs/game.md](docs/game.md) and [docs/sprites.md](docs/sprites.md).

### What is new

**A program that remembers what it is doing.** `gameState` is one number: no round, playing, or round over. Every step, `updateGame` looks at it and does what fits. This is called a state machine. It sounds grand for a number and a few jumps, but most games are built out of these.

**Making up numbers.** A processor does as it is told, so it cannot be random on request. `nextRandom` takes a number and stirs it: shift it, `xor` it with itself, and do that twice more. The results look random, but the same start always gives the same sequence. We start from the clock at the moment you first choose Play. The self-test always starts from 12345, so a failure can be repeated.

**Sixteen bytes at a time.** The `xmm` registers are four times as wide as `eax`. One of them holds four pixels, so `drawText` fills it with the text colour once, and then paints each row of a dot with a single instruction.

**New instructions:**

| Instruction | Meaning |
|---|---|
| `xor eax, edx` | Flip the bits of `eax` wherever `edx` has a 1 |
| `neg eax` | Turn 5 into -5, and back |
| `jnc label` | Jump if the last shift pushed out a 0 |
| `movd xmm0, eax` | Copy 4 bytes into a wide register |
| `pshufd xmm0, xmm0, 0` | Copy the first 4 bytes over all 16 |
| `movups [rsi], xmm0` | Write all 16 bytes to memory |

### Three uses of xor

`xor` flips bits, and that one trick turns up three times in this milestone.

- `xor pet.facingLeft, 1` turns 0 into 1 and 1 into 0. That is how the raccoon turns around.
- `xor r11d, 31` counts backwards. The numbers 0 to 31 use five bits, and flipping all five turns 0 into 31, 1 into 30, and so on. That is how it gets drawn facing left.
- `xor eax, eax`, which we have used since milestone 0, flips exactly the bits that are set. That always leaves 0.

### The bug we hit

**A head in front of the sign.** The robot in the sandbox won its first round, looked at the sign to celebrate, and reported "?AY". Nothing was wrong with the letters. The raccoon was standing in front of them. Windows puts a new window in front of the older ones, and we had made the bin first. Now the bin comes last. The self-test could never have found this, because it does not look at a screen.

### Your turn

Look for `YOUR TURN` in `src/game.asm`. Make the raccoon run once it has the snack, and then decide whether that made the game better. The robot that plays the game in the sandbox does not mind.

## Milestone 5: become a raccoon

Code: [src/brain.asm](src/brain.asm), and `drawSprite` in [src/sprites.asm](src/sprites.asm). Walkthroughs: [docs/brain.md](docs/brain.md) and [docs/sprites.md](docs/sprites.md).

### What is new

**A table instead of ifs.** The raccoon has six states now. Written as jumps, the rules for getting from one to the next would be spread all over the file. So they are data: seven lines of four bytes, and one short loop that looks for the first line that fits. To change its character, change the table.

**One bit per fact.** "In the air", "on a box", "bored" and three more fit in one register. Checking a whole set of them takes one instruction:

```asm
test    [r10].RULE.unless, r8b      ; do these two have any bit in common?
jnz     nextRule                    ; yes, so this rule does not fit
```

**Saying it shorter.** Most pixels look like their neighbour. "Dark grey, nine times" takes one byte. Nine dark grey pixels take four and a half. This is run-length encoding, and it squeezes 14 drawings into the room that seven and a half would have needed.

**New instructions:**

| Instruction | Meaning |
|---|---|
| `shl eax, cl` | Shift by a number that is only known while running. It has to be in `cl` |
| `not eax` | Flip every bit |
| `test a, b` | Like `and`, but keep only the flags |
| `movsx ecx, word` | Copy 2 bytes into 4, and keep the sign |
| `cmovb` | Like `cmovl`, but for numbers that have no sign |

### The bug we avoided

**A raccoon that hardly ever blinks.** When nothing moves, the program sleeps for up to a second. The clock then says "take one step", so that the world does not jump. For gravity that is right. But the brain counts steps to know when to blink, and it would have counted one for every second that passed. Three seconds between blinks would have become three minutes, and two minutes until bedtime would have become two hours. Now the clock gives two answers: how far the world may move, and how long it really was.

### The bug we hit

**Two names that were one.** The assembler does not care about capital letters. A constant called `QUIET` and a label called `quiet` are the same name to it, and it refused to build. That is why the states are called `IS_SLEEPING` and not `SLEEP`: Windows already has a function called `Sleep`.

### Your turn

Look for `YOUR TURN` in `src/brain.asm`. Draw a wink and put it in the film. There is no code to write, and that is the point.

## Milestone 5b: make some noise

Code: [src/sound.asm](src/sound.asm), and the films in [src/brain.asm](src/brain.asm). Walkthrough: [docs/sound.md](docs/sound.md).

### What is new

**Sound is numbers.** A loudspeaker moves in and out, and a sound says where it should be, 22,050 times per second. The footsteps and the flop do not exist anywhere in the `.exe`. The program works them out when it starts, from a table of nine lines, in less time than one picture takes.

**A circle without a sine.** A tone swings up and down like a weight on a wheel. Two numbers say where the weight is. Moving each by a little bit of the other sends it round:

```asm
mov     rax, r9                     ; a little bit of "up"
imul    rax, r11
sar     rax, 32
sub     r8, rax                     ; comes off "across"
```

**Resources.** Recordings are not code, so they do not go through the assembler. `raxcoon.rc` lists them, and `rc.exe` packs them into the `.exe` next to the manifest. Windows finds them by number.

**Films with sound.** One spare byte in each picture of a film now says which sound it makes when it appears. The feet and the footsteps cannot drift apart, because they are the same line of the table.

**New instructions:**

| Instruction | Meaning |
|---|---|
| `rep movsd` | Copy 4 bytes from `rsi` to `rdi`, and repeat `ecx` times |
| `movsxd rax, r12d` | Copy 4 bytes into 8, and keep the sign |
| `imul r11, r11, 1223861` | Multiply by a fixed number, and choose where the result goes |

### The bug we avoided

**Footsteps on a victory tune.** The function we used then, `PlaySoundA`, plays one sound at a time, and a new one cuts off the old one. A raccoon that takes a step just after winning would have cut off its own tune. So the sounds were numbered from unimportant to important, and one comparison decided who gives way. Milestone 5c shows how that went.

### The hole we found

**A stranger's DLL.** When a program asks for `winmm.dll`, Windows looks next to the `.exe` first. Our tests use that on purpose: they put a `winmm.dll` there that only listens. But anybody could do the same in a downloads folder, with a worse one. Another DLL we use, `dwmapi.dll`, is open to the same trick, so the hole had been there since milestone 3. Now a small structure in `main.asm` tells Windows to look only in its own folder. The tests got a separate raccoon that is still allowed to be fooled.

The first version of that did nothing at all. The setting was in the `.exe`, and Microsoft's own tool showed it. But the structure was 112 bytes long, and Windows quietly ignores it below 148. We only know because the sandbox left a strange `winmm.dll` lying around and watched the raccoon pick it up. A lock is not finished until somebody has rattled the door.

### Your turn

Look for `YOUR TURN` in `src/sound.asm`. Two instructions turn the raccoon into a bear.

## Milestone 5c: listen to the player

Code: [src/box.asm](src/box.asm), `walkPet` in [src/game.asm](src/game.asm) and `hopOnBox` in [src/physics.asm](src/physics.asm).

### What happened

Every check was green, and the game was still annoying. One recorded round with a real player found five problems that 20 virtual machines had not:

| What was annoying | What the numbers said | The rule behind it | Now |
|---|---|---|---|
| The box is slow with the raccoon on it | 480 pixels per second with the raccoon on, up to 3,800 without | `CARRY_SPEED` was 8 | 40 |
| The raccoon jumps off before the doughnut | Every ride in the hand ended after 2.3 seconds | `SIT_STEPS` counted all the time | It counts only while nobody holds the box |
| It does not get back on right away | The box touched it 11 times and was ignored | `BORED_STEPS` | Picking the box up ends it |
| The same | The box was a few pixels above the floor | The feet had to be inside the box | 32 pixels of forgiveness |
| The box lands in silence | It does | Nobody had thought of it | Thump |

### What is new

**A clear rule can still be a bad one.** None of this was a bug. The code did exactly what it was told, and the checks made sure of it. One of them even insisted that the box was slow. Checks tell you whether the program does what you meant. Only a player can tell you whether you meant the right thing.

**The checks came first.** Before changing anything, the robot in the sandbox learned to play the way the player did: slowly, a little above the floor, and picking the raccoon up again at once. It failed on the old rules. That is how we know that it would notice if they came back.

**Look before you land.** Landing sets the speed to 0. So `dropBox` has to keep the speed in `ebx` before it lets the box move, or it could not tell a drop from being put down gently. `ebx` is one of the registers that every function must leave the way it found them, so it survives the call.

### The headphones

The next complaint was about sound: it was not always the same, and wrong in wireless headphones. Measured with silence, on real ones:

| | `PlaySoundA` | A connection for each sound |
|---|---|---|
| A sound starts after | 350 ms, or 900 if they dozed off | about 30 ms |
| 24 footsteps in a row | 11 refused | none refused |

`PlaySoundA` connects, plays and hangs up, every time. Headphones are slow to pick up and slow to hang up, so they were still busy with the right foot when the left one came. Our own rule then said: give way. The clever comparison from milestone 5b was the bug. It is gone, and so are the numbers of importance. The sounds overlap, as they do in the world.

**Letters the other way round.** A `.wav` file is a row of parts, each with a name and a size. `openSound` walks along them until it finds the one called `data`. In the code it looks for `"atad"`, because the first letter goes into the lowest byte, and assembly writes numbers with the highest byte first.

**Half a register.** Writing to `edx` clears the upper half of `rdx`. So `mov edx, 5` does the same as `mov rdx, 5`, and is two bytes shorter. The new sound code had pushed the program over its 20 KB. Teaching `WINCALL` this one trick helped to bring it back.

### Your turn

Look for `YOUR TURN` in `src/box.asm`, in `carryBox`. Three instructions make a doughnut heavy.

## Milestone 5d: a face

Code: `createTray` in [src/tray.asm](src/tray.asm), and the end of [tools/sprites.ps1](tools/sprites.ps1). Drawings: [sprites/icon](sprites/icon).

### What is new

**An icon is many pictures.** An `.ico` file starts with a list: this picture is 16 wide, has so many bytes and starts here. Then come the pictures. Windows looks at the list and takes the best fit. We build that file ourselves, number by number, so you can read how it is made.

**Ask, then load.** `LoadIconA` always hands out the large icon, and Windows then squeezes it to fit near the clock. `LoadImageA` takes a size. So we ask Windows for the size first, and the raccoon keeps its eyes.

**Six arguments.** The first four go in registers. Numbers five and six go on the stack, above the 32 bytes that every call reserves. That is why `createTray` now takes 38h bytes and not 28h.

**Less.** The first picture for shared links had the name, a doughnut, a bin with a second raccoon in it, a city and a taskbar. Each was nice, and together they were noise. The eyes in the name are the joke, and a second pair of eyes ruins it. Now there is the name, and the night.

### The price

The first try cost 4 KB for a 2 KB icon. A program is stored in blocks of 512 bytes, and three parts of it had just spilled into a new one. A few short cuts brought all three back:

| Instead of | Now | Saved |
|---|---|---|
| Asking Windows for our own handle | `__ImageBase`, which the linker already knows | A function, and its name in the `.exe` |
| `mov qword ptr [rsp+20h], 0` | `and qword ptr [rsp+20h], 0` | 3 bytes, 25 times |
| `xor rcx, rcx` | `xor ecx, ecx` | 1 byte, many times |
| Notes for printers inside each `.png` | Nothing | 250 bytes |

All but the first and the last are inside `WINCALL`, so every call got shorter at once.

The price is now 2,560 bytes, and the program without its recordings is over the goal of 20 KB. Everyone agreed that a raccoon should have a face.

## Milestone 6a: the first three nights

Code: [src/nights.asm](src/nights.asm), `changeBox` and `foldBox` in [src/box.asm](src/box.asm), and `walkPet` in [src/game.asm](src/game.asm). Page: [docs/nights.md](docs/nights.md).

### Why

The game had become boring, and the reason was a repair. In milestone 5c, the raccoon learned to stay on the box for as long as you hold it. That felt better, and it also turned the box into an elevator that wins every round. Nobody noticed, because every check was green.

### What is new

**Many answers in one register.** A night can have soggy boxes, windows with powers, both or neither. Each rule is one bit: 1 and 2. `SOGGY or POWERS` is 3. `test nightRules, POWERS` looks at one of them and ignores the rest. The next rule will be 4, then 8.

**Is it going the other way?** Shaking a window means going left, right, left, right. The highest bit of a number says whether it is negative. `xor` gives a 1 where two bits differ, so after `xor eax, swing` the highest bit is 1 exactly when one number is negative and the other is not. `js` jumps then. One instruction answers the question, and nobody had to ask which way is left.

**Landing is not the end.** `updateActor` used to stop when the raccoon landed. A trampoline sends it back up in the middle of the same turn, with some steps still to take. So `bounce` runs right after the landing, and if the raccoon is in the air again, the loop goes on. Landing also sets the speed to 0, so `edi` has to keep it first. That is the trick from the box in milestone 5c again.

**Straight up means straight down.** The first trampoline would have bounced for ever on one spot. `flight` keeps the raccoon moving to the side while it is in the air.

**A call that calls back.** `ReleaseCapture` takes the box out of your hand. Before it returns, Windows calls our own `boxProc` to say so, and that would drop a box we are just folding up. So `foldBox` says "nobody holds it" first, and calls second.

### Bugs

**Names are not what they seem.** The assembler does not care about upper and lower case, so a structure called `NIGHT` and a number called `night` are the same name. And `title` is a word of its own, from the time when listings were printed on paper. They are now `PLAN` and `caption`.

**Late by a puff.** A new box should come 5 seconds after the old one fell apart. It came after 5 and a third, because the wait only began when the dust had settled. The self-test noticed. The two now run at the same time.

**Do the checks check?** To find out, we broke the program in 20 ways, one at a time: a box that never leaves, a trampoline without a limit, a trembling hand that counts as an earthquake. The self-test caught all 20, each with the check that was meant for it.

### The price

| | Before | Now |
|---|---|---|
| The whole program | 70,144 bytes | 73,216 bytes |
| Without the recordings | 22,560 bytes | 25,632 bytes |

3 KB for three nights, four drawings and an ending. It is further over the 20 KB goal, and everyone knew it would be.

### Your turn

Look for `YOUR TURN` in `src/nights.asm`. Make a night of your own, with one line of text and one line in a table.

## Milestone 6b: a raccoon you can touch

Code: [src/touch.asm](src/touch.asm), [src/portals.asm](src/portals.asm), [src/stash.asm](src/stash.asm), `drawSprite` in [src/sprites.asm](src/sprites.asm) and `showMenu` in [src/tray.asm](src/tray.asm). Pages: [touch](docs/touch.md), [portals](docs/portals.md), [stash](docs/stash.md).

### Why

To play, you had to find a tiny icon behind a small arrow, right-click it, and choose Play. Every time. Now the raccoon is the button. There are also reasons to press it again: stars, hats, a stash, and holes in the desktop.

### What is new

**Paint in layers.** `drawSprite` used to fill the whole picture, see-through pixels included. Now it leaves the picture alone where the sprite is see-through, so one sprite can go on top of another. A hat on a raccoon and stars on a sign are the same few lines. The price is that somebody has to wipe the picture first. `clearPicture` does it with `movups`, which moves 16 bytes at once.

**Do not paint outside the frame.** A sleeping raccoon has its head 13 rows further down, and so has its hat. The last rows of the hat would then land behind the picture, in memory that belongs to something else. One comparison catches both ends: `cmp esi, 32` and `jae`. The `a` in `jae` treats numbers as never negative, so a row of -1 looks like four billion, and is just as much too large as 32.

**Two numbers in one register.** When the mouse moves, Windows sends one number, `lParam`, with x in its lower 16 bits and y in the 16 above. `movsx eax, r9w` takes the lower half and keeps the sign. `sar r9d, 16` moves the upper half down, and keeps the sign, too.

**Many answers with one comparison.** Six messages are about the mouse, with the numbers 200h to 205h. Subtract 200h, and ask whether the result is at most 5. That is the trick with `jae` again.

**Move it, and leave the rest alone.** The holes only change where the raccoon is. Its speed stays, and so it shoots out as fast as it fell in. We did not have to write anything for that. We only had to not write something.

### Bugs

**The menu kept the keyboard.** A menu needs focus. When you came from the icon near the clock, nobody was typing anyway. But somebody who right-clicks the raccoon may be in the middle of a sentence, and after the menu had closed, the rest of it went nowhere. Now the program remembers which window had focus, and gives it back. The robot found this one. It pretended to be writing a letter.

**And then it gave too much back.** One machine out of 26 said that the raccoon would not sleep. The same program had passed minutes before, and it is tempting to press the button again. We asked 16 machines instead, and 9 of them agreed. A screenshot showed a sleeping raccoon with a sign saying Start in front of its face. A click on the icon near the clock gives focus to the taskbar. We gave it back to the taskbar, and the taskbar said thank you with a tooltip that never left. Now whoever opens the menu says who gets the keyboard afterwards, and the icon says nobody. A check that fails now and then is still telling you something.

**A click brings things to the front.** Windows asks each window about this with a message of its own, `WM_MOUSEACTIVATE`, and without an answer it assumes yes. From the first click on, the raccoon was in front of its own countdown. A screenshot gave it away: a hole that should have been behind the raccoon was in front of it.

**Yesterday's stars.** The sign says YAY for a second and a half before the stars come out. Press Play during that time, lose the next round, and you got the stars of the round before. That is what a variable does when nobody tells it that the world has moved on.

**Do the checks check?** This time we broke the program in 40 ways. The self-test caught 38. One got away because a check was too weak, and it is stronger now. The other was a line whose removal changed nothing. So we removed it.

### The price

| | Before | Now |
|---|---|---|
| The whole program | 73,216 bytes | 78,336 bytes |
| Without the recordings | 25,632 bytes | 30,752 bytes |

5 KB. More than half of it is 15 new drawings.

### Your turn

Look for `YOUR TURN` in `src/portals.asm`. Let the box fall through the holes, too.

## Milestone 6c: a raccoon that goes places

Code: [src/stroll.asm](src/stroll.asm), `touchPet` and `carryPet` in [src/touch.asm](src/touch.asm), `movePet` in [src/physics.asm](src/physics.asm), and the table in [src/brain.asm](src/brain.asm). Pages: [stroll](docs/stroll.md), [touch](docs/touch.md), [brain](docs/brain.md).

### Why

A question with a screenshot: three windows next to each other, like steps. Can I pick it up, put it there, and watch it walk over all of them? Everything it needed for that was there already, except for a hand and a reason to go.

### What is new

**Imagine it first.** Will a jump reach the next window? You can work that out with a formula. Then there are two descriptions of a jump, the formula and `physicsStep`, and one day they will disagree. So the raccoon makes a copy of itself, lets the copy jump, and looks where it lands. The copy uses the same code as the real one, so the answer is always right. That can be two hundred steps of physics in one go, but only at the end of a window.

**Order matters.** The program usually takes one step at a time. After a hiccup it takes several at once: first all of them to the side, and then all of them down. That does not matter for walking. But a jump taken that way is not the jump the raccoon imagined. Now `movePet` goes to the side and down in turns.

**Out of bits.** The brain keeps its facts in bits, and each line of its table had one byte for them. That is room for eight facts, and seven were taken. Now it has a word, which is two bytes, and room for sixteen. In the code, `al` became `ax` and `r8b` became `r8w`. It is the same register. Only the name says how much of it you mean.

**`mov` leaves the flags alone.** `xor pacing, 1` switches between walking and resting, and says with a flag which one it is now. Then four `mov` instructions load the numbers for one or the other, and the jump between them still uses the flag from the `xor`. Most instructions would have spoiled it.

**Click or drag?** They start in the same way, and only the mouse knows which one it will be. So the button alone does nothing yet, and 4 pixels make the difference.

### Bugs

**The low ceiling.** The left window in the screenshot was 37 pixels below the top of the screen, and the raccoon is 64 tall. With the old rule it would have fallen straight through the first window anybody tried. A raccoon without a head was not an answer, so now it can crawl. Nobody had asked for that. The picture had.

**Names in capitals.** `PRESSED` is a number, and `pressed` was a label. The assembler does not care about capitals, so for it they were the same thing twice.

**Do the checks check?** We broke the program in 36 ways, and the self-test caught 31. All five that got away were the fault of the checks. One let the raccoon leap to a window it should never have reached, and the check did not notice, because it looked only at the end, and by then the raccoon had come back. Now it watches the whole time, and all 36 are caught.

### The price

| | Before | Now |
|---|---|---|
| The whole program | 78,336 bytes | 80,896 bytes |
| Without the recordings | 30,752 bytes | 33,312 bytes |

2.5 KB, and 1.1 of them are four new drawings.

### Your turn

Look for `YOUR TURN` in `src/stroll.asm`. Let it change its mind now and then, and go back the way it came.

## Milestone 6d, part one: a flood, and a raccoon that remembers

Code: [src/flood.asm](src/flood.asm), [src/save.asm](src/save.asm), `climbOut` in [src/physics.asm](src/physics.asm), and `nextNight` in [src/nights.asm](src/nights.asm). Pages: [flood](docs/flood.md), [save](docs/save.md), [nights](docs/nights.md).

### Why

The floor was the one place where nothing could go wrong. In the fifth night, it is the one place you do not want to be. And by now there are hats, stars and doughnuts to lose, so losing all of them with every restart was no longer funny.

### What is new

**Change the floor, and not the rules.** At first this looked like a lot of work: teach gravity, the box, the bin and the raccoon about water. But all of them already ask one question, which is where the floor is. Now `floorUnder` answers it, and the answer is the place where that thing would float. Falling into the water, going up with it, and standing on the ground again when it is gone are all the same few lines as before.

**Paint once, show many times.** The water covers up to half the screen and moves 60 times per second. We never paint it again. `UpdateLayeredWindow` takes a picture, and also the place in the picture where it should begin. Move that place by two pixels, and the waves roll. The whole flood costs about 1% of one processor core.

**Counting without a jump.** Three stars for a quick win, two for a slower one, one for the rest. The old code compared and then chose between three addresses. Now it starts with 3 and takes stars away:

```
mov     ecx, 3
cmp     stepsLeft, THREE_STARS
sbb     ecx, 0
```

`cmp` leaves a 1 in the carry flag if the first number is smaller. `sbb` subtracts its second number, and the carry flag with it. So that is one star less, or none.

**One comparison for two mistakes.** A night from the file must be at least 0 and less than 5. `cmp` and `jae` check both at once, because `jae` never sees a minus sign. To it, -1 is more than four billion. With `jge`, which does see it, a broken file with night -1 would have been let in, and the program would have read whatever lies in front of the table.

**Files.** Opening a file gives you a handle, which is a number that stands for it. You read or write with that number, and then you close it. A program that forgets to close things works well on the first day.

### Bugs

**A guard that did its job.** The new code frees the picture of the water when the flood is over. The build refused to link, and deleted the program: "It uses functions that are not allowed: DeleteObject, DeleteDC". Nobody had written down a reason for them yet. Now there are seven more lines in `src/allowed-imports.txt`, each with its reason. That is why the list exists. A program that can write files should have to ask.

**The same name twice.** `SAVED` was the layout of the file, and `saved` was the place for it in memory. The assembler does not care about capitals. We had learned that in the last milestone, too.

**When the robot is wrong.** The first runs on the virtual machines failed, and the game was right every time:

- The robot saw a swimming raccoon and heard no splash. But the raccoon was only wading. Our drawings all share the same head, so from the chin up, standing in water and swimming look the same.
- It delivered a doughnut, and the sign did not count it. In truth, the raccoon had hopped onto a soggy box on the way, the box had fallen apart, and the doughnut was wet. The list of sounds gave it away: a rustle, and then a splash.
- It delivered the fifth doughnut, and the sign did not say YAY. The raccoon had fallen in and climbed out again within a tenth of a second, and when the robot looked, it was dry. That happened in only one run out of about twenty. Now the robot listens for the splash.
- It gave the raccoon a locked save file, and the raccoon read it. But it was not locked. In PowerShell, `-eq` between two lists does not ask whether they are equal. It looks for the second one inside the first, and finds nothing.

**A suspect with an alibi.** The robot dropped the raccoon into the water three times as often with the release build as with the debug build. Both are made from the same code, so this smelled of a serious bug. We let 24 machines write down every trip. The build made no difference at all. What mattered was the side of the bin: on the right, the soggy box floated just in front of it, at the height of the raccoon's feet, and of course it stepped onto it. The release machines had probably drawn the right side more often. Two things that happen together need not have anything to do with each other. Now the robot comes down to the bin from above.

**Two old checks with bad luck.** They had passed in every run since the last milestone, and then failed on the same evening. One looked at a new box, to see that it was dry, and the raccoon stood in front of a corner of it. The other measured how far a doughnut falls in an earthquake, and the raccoon caught it in mid-air. A check that looks at a living thing has to allow for it being alive. Then we broke the box and the quake on purpose, to be sure that both checks can still fail.

It is tempting to make a check less strict until it passes. We looked for what had happened first, each time. Only then is it safe to say who is wrong.

**Do the checks check?** We broke the program in 76 ways. Seven were meant for the robot, which caught them all. Of the other 69, the self-test missed 12. Two of these it cannot see, and the robot can. The other ten were gaps, such as a file with a negative night. They are closed, and all 76 are caught now.

### The price

| | Before | Now |
|---|---|---|
| The whole program | 80,896 bytes | 84,480 bytes |
| Without the recordings | 33,312 bytes | 36,896 bytes |

3.5 KB, for a night, a hat and a memory.

### Your turn

Look for `YOUR TURN` in `src/game.asm`. Let every doughnut pull the plug a little.
