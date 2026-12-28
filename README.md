# Raxcoon

```
    /\_____/\
   /         \
  | ##o# #o## |     "Nice title bar.
   \    v    /       Would be a shame if someone sat on it."
    '-.___.-'
```

A small raccoon who intends to live on your Windows desktop, written entirely in x64 assembly.

The name is `RAX`, a register inside your processor, plus raccoon. The raccoon thinks it was named first.

## What it does today

It shows a message box announcing that it has moved in.

That is all. It is still unpacking. But the whole program is 3,072 bytes, which is shorter than most emails about scheduling a meeting.

## What it plans to do

- Walk along the tops of your open windows as if it pays rent
- Fall off when you close the one it is standing on, and take it personally
- Chase your cursor
- Get picked up, thrown, and land dizzy
- Fall asleep when you leave, and stretch when you come back

The target is under 20 KB, with no libraries beyond what ships with Windows.

## House rules

A raccoon in your house should have rules. These ones are for the raccoon.

- **It does not go online.** It has no network code.
- **It does not read your screen.** It will know where your windows are, never what they say.
- **It does not watch your typing.** No keyboard or mouse hooks.
- **It never asks to be administrator.** Never give a raccoon the master key.
- **It keeps to the list.** Every Windows function it may use is named in [allowed-imports.txt](src/allowed-imports.txt). If the finished program uses any other, the build deletes it. Today the list has two entries: one to say hello and one to leave.

Each new version also spends its first night in a [throwaway virtual machine](docs/build.md), not on anyone's real desktop.

## Build it

You need Windows 10 or 11 and the free Visual Studio Build Tools with "Desktop development with C++".

```powershell
.\build.ps1             # build it, start nothing
.\build.ps1 -Release    # the small one
.\build.ps1 -Run        # build it and let it in
```

If PowerShell refuses to run scripts, use `powershell -ExecutionPolicy Bypass -File .\build.ps1`.

The program lands in `%LOCALAPPDATA%\raxcoon\build`.

## If your antivirus growls

Tiny unsigned programs written in assembly are unusual, and antivirus software is suspicious of unusual things. That is its job, so please leave it switched on. All the source is here if you would rather read it and build your own.

## Look around

- [PLAN.md](PLAN.md): where this is going, one milestone at a time
- [NOTES.md](NOTES.md): what each milestone taught, for people new to assembly
- [docs/main.md](docs/main.md): the program, explained
- [docs/win64.md](docs/win64.md): the macro that makes calling Windows bearable
- [docs/build.md](docs/build.md): how it is built, checked and sandboxed
- [graphify-out/GRAPH_REPORT.md](graphify-out/GRAPH_REPORT.md): a generated map of the docs and scripts

## Progress

- [x] Move in
- [ ] Find the floor
- [ ] Discover gravity
- [ ] Stand on a window
- [ ] Look like a raccoon
- [ ] Develop a personality
- [ ] Be thrown, forgive you
- [ ] Learn manners

Desktop pets are an old and noble tradition, and this is not the first. It may be one of the few where you can read every instruction the pet is made of.
