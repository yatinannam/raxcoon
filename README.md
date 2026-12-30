<h1 align="center">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="docs/logo-dark.gif">
    <img src="docs/logo-light.gif" alt="Raxcoon. The two Os are the eyes of a raccoon, and they are looking around" width="564">
  </picture>
</h1>

![A night-time desktop. A raccoon walks off a window, rides a cardboard box up to a doughnut, and carries the doughnut to a bin](docs/trash-night.gif)

> "Nice title bar. Would be a shame if someone sat on it."

**A raccoon moves onto your desktop. Your open windows are the level. It wants the doughnut.**

Written entirely in x64 assembly. It takes about 69 KB: 3,377 bytes of raccoon pictures, 2,022 bytes of icon, 47,584 bytes of noises, and the rest is mischief.

## Trash Night

60 seconds until sunrise. One doughnut up high, one bin on the taskbar, and one raccoon that takes no instructions. You cannot steer it. You can only move the world around it.

| ![A raccoon crossing from one window to another over a third](docs/move-bridge.png) | ![A raccoon falling toward a window](docs/move-catch.png) | ![A raccoon on a cardboard box, being lifted to a doughnut](docs/move-lift.png) |
|:---:|:---:|:---:|
| **Build a bridge** | **Catch a fall** | **Be an elevator** |

Get the doughnut to the bin and the sign says YAY. Otherwise it says AWW, and the raccoon looks for someone to blame.

No windows open? A cardboard box drops in. The raccoon will sit on it, because it is a box. Hold on to the box and it stays. Let go and it has places to be.

## Moods

| ![Standing, blinking and glancing](docs/mood-idle.gif) | ![Walking](docs/mood-walk.gif) | ![Falling with its arms out](docs/mood-fall.gif) | ![Landing flat](docs/mood-land.gif) | ![Sitting](docs/mood-sit.gif) | ![Sleeping](docs/mood-sleep.gif) |
|:---:|:---:|:---:|:---:|:---:|:---:|
| Up to something | Smells sugar | Regrets | Meant to do that | Is a box owner | Off duty |

Between rounds it stands around being suspicious. After two quiet minutes, it naps.

## Noises

![A falling raccoon, a flat one, a doughnut, a bin that says YAY and a sleeping raccoon, each above the shape of its sound](docs/noises.png)

The squeak is a real baby raccoon. The flop and the footsteps are arithmetic. Trying to sleep, or in a meeting? Click the icon near the clock, then Sound.

## House rules

These are for the raccoon.

- **Hands off the windows.** It never moves, resizes or closes yours.
- **No snooping.** No internet, no keyboard or mouse hooks, no reading what your windows say.
- **No master key.** It never asks to be administrator.
- **Out when asked.** Right-click its icon near the clock and choose Quit. If it ever freezes, a watchdog shows it out within about 15 seconds. Yes, the raccoon has a dog.
- **Only toys from [the list](src/allowed-imports.txt).** If it uses any other Windows function, the build deletes it.

New versions spend their first night in a [throwaway virtual machine](docs/build.md), not on anyone's desktop.

## Let it in

You need Windows 11, or Windows 10 from 2018 or later, and the free Visual Studio Build Tools with "Desktop development with C++".

```powershell
.\build.ps1 -Release -Run
```

Then right-click the raccoon's icon near the clock, and choose Play. The icon may be hiding behind the small arrow.

If PowerShell refuses, use `powershell -ExecutionPolicy Bypass -File .\build.ps1 -Release -Run`. If your antivirus growls at a tiny unsigned program, that is its job. Leave it on. All the source is here to read.

## Raccoon school

**Learned:** falling, standing on windows, loving boxes, stealing one doughnut, blinking, squeaking.

**Still to learn:** stealing many doughnuts, being thrown, manners.

<details>
<summary>Rummage through the bins</summary>

- [PLAN.md](PLAN.md): where this is going
- [NOTES.md](NOTES.md): what each milestone taught, for people new to assembly
- The code, one page per file: [main](docs/main.md), [clock](docs/clock.md), [physics](docs/physics.md), [world](docs/world.md), [brain](docs/brain.md), [box](docs/box.md), [game](docs/game.md), [sound](docs/sound.md), [window](docs/window.md), [sprites](docs/sprites.md), [tray](docs/tray.md), [win64](docs/win64.md)
- [docs/build.md](docs/build.md): how it is built, checked and sandboxed
- [graphify-out/GRAPH_REPORT.md](graphify-out/GRAPH_REPORT.md): a generated map of the docs and scripts

</details>

## Thanks

Raccoon voice: [Raccoon Chatter](https://opengameart.org/content/raccoon-chatter) by jnargus, [CC BY 3.0](https://creativecommons.org/licenses/by/3.0/), shortened and made quieter. Tunes, books and blanket: [Kenney](https://opengameart.org/users/kenney), CC0. [Which is which](docs/sound.md#credits).
