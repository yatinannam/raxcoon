# Building and sandboxing

Scripts: [build.ps1](../build.ps1), [tools/sprites.ps1](../tools/sprites.ps1), [tools/smoke.ps1](../tools/smoke.ps1), [sandbox.yml](../.github/workflows/sandbox.yml).

## build.ps1

1. Finds the assembler, linker and Windows SDK.
2. Turns [the drawings](sprites.md) into data.
3. Assembles every `.asm` file in `src`. Warnings count as errors.
4. Compiles `raxcoon.rc`, which puts the manifest inside the `.exe`.
5. Links everything with no C runtime.
6. Runs the permission check below.
7. Prints the size.

It starts the raccoon only if you pass `-Run`.

The manifest is a note to Windows. It says the program needs no administrator rights, and that it understands scaled screens, so Windows should not stretch and blur it.

Output goes to `%LOCALAPPDATA%\raxcoon\build`. The project may live in a synced folder such as OneDrive, which can lock the `.exe` while it is being written.

## The self-test

`build.ps1 -Test` also builds a second program from the same code, with [tests/selftest.asm](../tests/selftest.asm) in place of `main.asm`. It runs [the physics](physics.md) on made-up numbers: a fall at 10,000 pixels per step, a floor that rises, positions above the top of the screen. It also draws a tiny test sprite into memory and checks the corners. It opens no window. If a check fails, the build says which one.

It is a separate program so that no test code ends up inside the raccoon.

## The permission check

A normal program can only reach files, the registry or the network by calling Windows functions, and the finished `.exe` lists the ones it uses. The build compares that list with [allowed-imports.txt](../src/allowed-imports.txt). If anything extra turns up, the build fails and deletes the `.exe`.

We tested it by adding a call to `DeleteFileA`. The build refused, and no program was left behind.

It protects against mistakes. It would not stop code written to hide, which is why the plan bans the tricks that would get around it.

## The sandbox

Every push to `main` starts ten new Windows virtual machines at GitHub, one for each check and build. Each one runs the self-test first. Each machine is deleted afterwards.

**Behaviour.** With an ordinary window underneath, it checks that the pet:

- lands on the taskbar
- is 64 by 64 pixels, and every one of them matches [the drawing](sprites.md)
- lets clicks through the gaps, even between the tail and the head, and stops them on the raccoon
- never takes focus, neither when it appears nor when it is clicked, so typing is not interrupted
- uses at most 100 ms of processor time in 3 idle seconds, and keeps responding
- closes when asked, with exit code 0

**Gravity.** It records a fall and works out the gravity from it, which must be within 5% of 2,250 pixels per second every second. It checks that the pet moves at least 50 times a second, lands exactly on the taskbar, and then lies still. Then it docks a bar above the taskbar, which raises the floor, and takes it away again. The pet must follow both times.

**Tray.** With real clicks on the real taskbar, it checks that:

- right-clicking the icon opens the menu, and clicking elsewhere closes it
- a second copy leaves at once, with exit code 3, and the first one stays
- the icon comes back after the taskbar crashes
- Quit ends the program and leaves no icon behind

**Stays.** It leaves the pet alone for 70 seconds, 20 of them with the menu open. The watchdog must not end a healthy raccoon.

**Frozen.** It freezes the main thread and confirms the program has stopped responding. The watchdog must end it within about 15 seconds.

Behaviour, Gravity and Tray also save a screenshot. Open the run in the Actions tab and download one of the `desktop` files.

`tools/smoke.ps1` does the checking. It refuses to run on a normal PC unless given `-OnThisPc`, because it moves the mouse and types. Gravity, Tray and Stays change desktop settings, so they refuse even then.

## What the sandbox cannot tell us

Whether the raccoon is fun, or annoying to have around. That needs a person and a desktop. A Windows virtual machine in VirtualBox gives you that without using your real desktop.
