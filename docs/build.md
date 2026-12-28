# Building and sandboxing

Scripts: [build.ps1](../build.ps1), [tools/smoke.ps1](../tools/smoke.ps1), [sandbox.yml](../.github/workflows/sandbox.yml).

## build.ps1

1. Finds the assembler, linker and Windows SDK.
2. Assembles every `.asm` file in `src`. Warnings count as errors.
3. Links them with no C runtime.
4. Runs the permission check below.
5. Prints the size.

It starts the program only if you pass `-Run`.

Output goes to `%LOCALAPPDATA%\raxcoon\build`. The project may live in a synced folder such as OneDrive, which can lock the `.exe` while it is being written.

## The permission check

A normal program can only reach files, the registry or the network by calling Windows functions, and the finished `.exe` lists the ones it uses. The build compares that list with [allowed-imports.txt](../src/allowed-imports.txt). If anything extra turns up, the build fails and deletes the `.exe`.

We tested it by adding a call to `DeleteFileA`. The build refused, and no program was left behind.

It protects against mistakes. It would not stop code written to hide, which is why the plan bans the tricks that would get around it.

## The sandbox

Every push to `main` starts a new Windows virtual machine at GitHub, builds both versions there, runs them, and checks that each one:

- shows a window titled Raxcoon
- stays open for 3 seconds and keeps responding
- uses less than 100 ms of processor time in those 3 seconds
- closes when asked
- leaves no process behind
- exits with code 0

It saves a screenshot of the machine's desktop, then GitHub deletes the machine. To see it, open the run in the Actions tab and download `desktop`.

`tools/smoke.ps1` does the checking. It refuses to run on a normal PC unless given `-OnThisPc`.

## What the sandbox cannot tell us

Whether the raccoon is fun, or annoying to have around. That needs a person and a desktop. A Windows virtual machine in VirtualBox gives you that without using your real desktop.
