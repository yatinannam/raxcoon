<h1 align="center">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="docs/logo-dark.gif">
    <img src="docs/logo-light.gif" alt="Raxcoon. The two Os are the eyes of a raccoon, and they are looking around" width="564">
  </picture>
</h1>

![A night-time desktop. A raccoon walks off a window, rides a cardboard box up to a doughnut, and carries the doughnut to a bin](docs/trash-night.gif)

> "Nice title bar. Would be a shame if someone sat on it."

**A raccoon moves onto your desktop. Your open windows are the level. It wants the doughnut.**

Written entirely in x64 assembly. It takes 82.5 KB: 8,885 bytes of pictures, 2,022 bytes of icon, 47,584 bytes of noises, and the rest is mischief.

## Click the raccoon

| ![Click the raccoon, and it dreams of a doughnut. Click the doughnut, and a round begins](docs/play.gif) | ![A mouse strokes the raccoon. It sits down, closes its eyes, and there is a heart](docs/stroke.gif) |
|:---:|:---:|
| **Click it.** It dreams of a doughnut. **Click the dream**, and the night begins | **Stroke it.** It has earned that. Probably |

## Pick it up

![A hand lifts a raccoon onto the middle one of three windows. It walks along the top, hops to the window on the right, comes back, and climbs onto the left one, where it has to crawl](docs/carry.gif)

Put it on a window, and it goes to see what is on the others. It hops over gaps, climbs up, climbs down, and crawls where the ceiling is low. It looks before it leaps. Mostly.

## Trash Night

60 seconds until sunrise. Doughnuts up high, one bin on the taskbar, and one raccoon that takes no instructions. You cannot steer it. You can only move the world around it.

| ![A raccoon crossing from one window to another over a third](docs/move-bridge.png) | ![A raccoon falling toward a window](docs/move-catch.png) | ![A raccoon on a cardboard box, being lifted to a doughnut](docs/move-lift.png) |
|:---:|:---:|:---:|
| **Build a bridge** | **Catch a fall** | **Be an elevator** |

Fill the bin and the sign says YAY. Otherwise it says AWW, and the raccoon goes to bed without supper.

No windows open? A cardboard box drops in. The raccoon will sit on it, because it is a box. Hold on to the box and it stays. Let go and it has places to be.

## It gets stranger every night

| ![A raccoon carrying a doughnut to a bin with a sign that says N1, then YAY](docs/night-1.gif) | ![A raccoon on a cardboard box that gets soggy and falls apart under it](docs/night-2.gif) | ![A raccoon bouncing higher and higher on a small window](docs/night-3.gif) | ![A raccoon walking into a purple hole and falling out of another one](docs/night-4.gif) |
|:---:|:---:|:---:|:---:|
| **Night 1** | **Night 2** | **Night 3** | **Night 4** |
| One doughnut. Easy | Boxes get soggy. Five seconds, then splat | Your windows wake up | There are holes in your desktop |

On the third night, a small window is a trampoline and a wide one is a conveyor belt. Shake a window from side to side, and there is an earthquake. The doughnut comes loose. On the fourth, whatever goes into one hole comes out of the other, and you decide where they are. [All the powers](docs/nights.md).

![The water rises. The raccoon swims, a window comes up under it, and it carries a doughnut to a floating bin while a box floats by](docs/night-5.gif)

**Night 5.** Somebody left the tap on. The bin floats, the box floats, and the raccoon swims, badly. Fish it out with a window. And keep the doughnuts dry.

Nights 6 and 7 are still being dreamed up. Hold on to the ceiling.

## Riches

| ![Three bins with one, two and three stars](docs/prize-stars.png) | ![Five raccoons with a party hat, a rain hat, a propeller cap, a wizard hat and a captain's cap](docs/prize-hats.png) | ![One doughnut, a pile of three, and a pile of six](docs/prize-stash.png) |
|:---:|:---:|:---:|
| **Stars** for being quick | **A hat** for every night you win | **A stash** next to its bed |

Quit whenever you like. It remembers.

## Moods

| ![Standing, blinking and glancing](docs/mood-idle.gif) | ![Walking](docs/mood-walk.gif) | ![Falling with its arms out](docs/mood-fall.gif) | ![Landing flat](docs/mood-land.gif) | ![Sitting](docs/mood-sit.gif) | ![Sleeping](docs/mood-sleep.gif) |
|:---:|:---:|:---:|:---:|:---:|:---:|
| Up to something | Smells sugar | Regrets | Meant to do that | Is a box owner | Off duty |

After a round it tidies up, walks to a corner and naps. Between rounds it stands around being suspicious, unless you put it somewhere interesting.

## Noises

![A falling raccoon, a flat one, a doughnut, a bin that says YAY and a sleeping raccoon, each above the shape of its sound](docs/noises.png)

The squeak is a real baby raccoon. The flop and the footsteps are arithmetic. Trying to sleep, or in a meeting? Right-click the raccoon, then Sound.

## House rules

These are for the raccoon.

- **Hands off the windows.** It never moves, resizes or closes yours.
- **No snooping.** No internet, no keyboard or mouse hooks, no reading what your windows say.
- **No master key.** It never asks to be administrator.
- **One tiny diary.** It writes a single file of 24 bytes: night, hat, doughnuts, stars. [Where it is, and how to burn it](docs/save.md).
- **Out when asked.** Right-click it and choose Quit. If it ever freezes, a watchdog shows it out within about 15 seconds. Yes, the raccoon has a dog.
- **Only toys from [the list](src/allowed-imports.txt).** If it uses any other Windows function, the build deletes it.

New versions spend their first night in a [throwaway virtual machine](docs/build.md), not on anyone's desktop.

## Let it in

You need Windows 11, or Windows 10 from 2018 or later, and the free Visual Studio Build Tools with "Desktop development with C++".

```powershell
.\build.ps1 -Release -Run
```

A raccoon falls from the sky. Click it. For Sound and Quit, right-click it, or its icon near the clock.

If PowerShell refuses, use `powershell -ExecutionPolicy Bypass -File .\build.ps1 -Release -Run`. If your antivirus growls at a tiny unsigned program, that is its job. Leave it on. All the source is here to read.

## Raccoon school

**Learned:** falling, standing on windows, loving boxes, stealing one doughnut, blinking, squeaking, bouncing, causing earthquakes, wearing hats, falling through holes, parkour, swimming, remembering.

**Still to learn:** gravity the other way round, meeting itself, being thrown, manners.

<details>
<summary>Rummage through the bins</summary>

- [PLAN.md](PLAN.md): where this is going
- [NOTES.md](NOTES.md): what each milestone taught, for people new to assembly
- The code, one page per file: [main](docs/main.md), [clock](docs/clock.md), [physics](docs/physics.md), [world](docs/world.md), [brain](docs/brain.md), [box](docs/box.md), [game](docs/game.md), [nights](docs/nights.md), [portals](docs/portals.md), [flood](docs/flood.md), [touch](docs/touch.md), [stroll](docs/stroll.md), [stash](docs/stash.md), [save](docs/save.md), [sound](docs/sound.md), [window](docs/window.md), [sprites](docs/sprites.md), [tray](docs/tray.md), [win64](docs/win64.md)
- [docs/build.md](docs/build.md): how it is built, checked and sandboxed
- [graphify-out/GRAPH_REPORT.md](graphify-out/GRAPH_REPORT.md): a generated map of the docs and scripts

</details>

## Thanks

Raccoon voice: [Raccoon Chatter](https://opengameart.org/content/raccoon-chatter) by jnargus, [CC BY 3.0](https://creativecommons.org/licenses/by/3.0/), shortened and made quieter. Tunes, books and blanket: [Kenney](https://opengameart.org/users/kenney), CC0. [Which is which](docs/sound.md#credits).
