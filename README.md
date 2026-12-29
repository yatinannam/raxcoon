# Raxcoon

![A pixel art raccoon, looking sideways with its paws together](docs/raccoon.png)

> "Nice title bar. Would be a shame if someone sat on it."

A tiny desktop game where your open windows are the level, and a raccoon would like your snacks.

It is written entirely in x64 assembly. The name is `RAX`, a register inside your processor, plus raccoon. The raccoon thinks it was named first.

## The game: Trash Night

*This is the plan. See [what works today](#what-works-today) before you get your hopes up.*

You have 60 seconds until the sun comes up. Snacks are scattered across your desktop. The raccoon wants all of them, and has no sense of danger whatsoever.

You cannot steer it. Nobody can steer a raccoon. What you can do is move the world around it:

- Drag a window under its feet to **make a bridge**
- Slide one below it to **catch a fall**
- Lift the one it is standing on, and you have built **an elevator**

Get the snacks to the bin on the taskbar and they count. Drop the raccoon from too high and it lets go of one, and looks at you.

No windows open? It brings its own cardboard boxes.

Between rounds it lives on your desktop, chases your cursor, and naps when you leave.

## What works today

![The raccoon, with a doughnut on its head, walking toward a bin with a sign that says 42](docs/round.png)

**You can play a round.** Choose Play in the tray menu, and the raccoon starts walking. There is one doughnut, somewhere up high. There is one bin, on the taskbar, with a sign counting down from 60. Get the raccoon to the doughnut, and the doughnut to the bin.

The raccoon turns around at the sides of the screen, and walks off every edge it meets. A box is always there to help. With a raccoon on it, it is heavy, and after two seconds the raccoon gets bored and steps off. The sign says YAY if you make it and AWW if you do not. There is no score yet, and one doughnut is a very small crime.

**The rest of the time** it just lives here. It falls out of the sky, lands on the first window it meets, and sits on the edge with its paws together, up to something. Drag the window and the raccoon rides along. Close it, minimise it or yank it away, and down goes the raccoon, onto the next window or the taskbar.

No windows open? Then a cardboard box drops in. You can drag it. Push it into the raccoon and the raccoon hops on, because it is a box. Lift it and you have an elevator. Between rounds, open a window and the box sees itself out after a few seconds.

The raccoon obeys gravity at exactly 60 steps per second, on any screen. You can click straight through the gaps around it, even the one between its tail and its head. It stays until you right-click its icon near the clock and choose Quit. If you cannot find the icon, look behind the small arrow. Raccoons like it there.

It only walks during a round, and it does not blink. It only knows about your main screen. But the whole program, game included, is 14,848 bytes. The picture at the top of this page is 6,591, and it cannot even fall. The target for the finished game is under 20 KB, with no libraries beyond what ships with Windows.

## House rules

A raccoon in your house should have rules. These ones are for the raccoon.

- **It never moves, resizes or closes your windows.** Only you do.
- **It does not go online.** It has no network code.
- **It does not read your screen.** It knows where your windows are, never what they are called or what they say.
- **It does not watch your typing.** No keyboard or mouse hooks.
- **It leaves when asked.** If it ever freezes and cannot hear you, a watchdog shows it out within about 15 seconds. Yes, the raccoon has a dog.
- **One raccoon at a time.** A second one sees the first, and backs out of the door.
- **It never asks to be administrator.** Never give a raccoon the master key.
- **It keeps to the list.** Every Windows function it may use is named in [allowed-imports.txt](src/allowed-imports.txt), with a reason. If the finished program uses any other, the build deletes it.

New versions also spend their first night in a [throwaway virtual machine](docs/build.md), not on anyone's real desktop.

## Build it

You need Windows 11, or Windows 10 from 2018 or later, and the free Visual Studio Build Tools with "Desktop development with C++".

```powershell
.\build.ps1             # build it, start nothing
.\build.ps1 -Release    # without the debug checks
.\build.ps1 -Run        # build it and let it in
```

If PowerShell refuses to run scripts, use `powershell -ExecutionPolicy Bypass -File .\build.ps1`.

The program lands in `%LOCALAPPDATA%\raxcoon\build`.

## If your antivirus growls

Tiny unsigned programs written in assembly are unusual, and antivirus software is suspicious of unusual things. That is its job, so please leave it switched on. All the source is here if you would rather read it and build your own.

## Look around

- [PLAN.md](PLAN.md): where this is going, one milestone at a time
- [NOTES.md](NOTES.md): what each milestone taught, for people new to assembly
- [docs/main.md](docs/main.md): how the program starts, the loop it lives in, and the watchdog
- [docs/clock.md](docs/clock.md): how time becomes steps
- [docs/physics.md](docs/physics.md): gravity, and the floor
- [docs/world.md](docs/world.md): how it finds windows to stand on
- [docs/box.md](docs/box.md): the cardboard box
- [docs/game.md](docs/game.md): the rules of Trash Night, and the numbers to change if you disagree with them
- [docs/window.md](docs/window.md): the see-through window and the picture in it
- [docs/sprites.md](docs/sprites.md): how a text file becomes a raccoon, and how to redraw it
- [docs/tray.md](docs/tray.md): the icon near the clock, and the way out
- [docs/win64.md](docs/win64.md): the macro that makes calling Windows bearable
- [docs/build.md](docs/build.md): how it is built, checked and sandboxed
- [graphify-out/GRAPH_REPORT.md](graphify-out/GRAPH_REPORT.md): a generated map of the docs and scripts

## Progress

- [x] Move in
- [x] Open a window
- [x] Become see-through, in places
- [x] Learn to leave when asked
- [x] Discover gravity
- [x] Look like a raccoon
- [x] Stand on a window
- [x] Get a cardboard box
- [x] Steal one snack
- [ ] Move like a raccoon
- [ ] Steal many snacks
- [ ] Be thrown, forgive you
- [ ] Learn manners

Desktop pets are an old and noble tradition, and this is not the first. It may be one of the few that makes you rearrange your spreadsheets to feed it.
