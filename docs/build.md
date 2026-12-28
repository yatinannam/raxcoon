# Building and sandboxing

Scripts: [build.ps1](../build.ps1), [tools/smoke.ps1](../tools/smoke.ps1), [sandbox.yml](../.github/workflows/sandbox.yml).

## build.ps1

1. Finds the assembler, linker and Windows SDK.
2. Assembles every `.asm` file in `src`. Warnings count as errors.
3. Compiles `raxcoon.rc`, which puts the manifest inside the `.exe`.
4. Links everything with no C runtime.
5. Runs the permission check below.
6. Prints the size.

It starts the program only if you pass `-Run`.

The manifest is a note to Windows. It says the program needs no administrator rights, and that it understands scaled screens, so Windows should not stretch and blur it.

Output goes to `%LOCALAPPDATA%\raxcoon\build`. The project may live in a synced folder such as OneDrive, which can lock the `.exe` while it is being written.

## The permission check

A normal program can only reach files, the registry or the network by calling Windows functions, and the finished `.exe` lists the ones it uses. The build compares that list with [allowed-imports.txt](../src/allowed-imports.txt). If anything extra turns up, the build fails and deletes the `.exe`.

We tested it by adding a call to `DeleteFileA`. The build refused, and no program was left behind.

It protects against mistakes. It would not stop code written to hide, which is why the plan bans the tricks that would get around it.

## The sandbox

Every push to `main` starts two new Windows virtual machines at GitHub. Each builds both versions, runs one set of checks on them, and is then deleted.

**Behaviour.** With an ordinary window underneath, it checks that the pet:

- is 64 by 64 pixels, solid in the middle and see-through at all four corners
- lets clicks through at the corners, and stops them in the middle
- never takes focus, neither when it appears nor when it is clicked, so typing is not interrupted
- uses at most 100 ms of processor time in 3 idle seconds, and keeps responding
- closes when asked, with exit code 0

It also saves a screenshot. Open the run in the Actions tab and download `desktop`.

**Emergency exit.** It freezes the main thread, confirms the program has stopped responding, and checks that it still ends itself after about 60 seconds.

`tools/smoke.ps1` does the checking. It refuses to run on a normal PC unless given `-OnThisPc`, because it moves the mouse and types.

## What the sandbox cannot tell us

Whether the raccoon is fun, or annoying to have around. That needs a person and a desktop. A Windows virtual machine in VirtualBox gives you that without using your real desktop.
