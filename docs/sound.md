# sound.asm

Source: [src/sound.asm](../src/sound.asm). Recordings: [sounds](../sounds). Uses [win64.inc](win64.md). Called by [main.asm](main.md), [brain.asm](brain.md), [box.asm](box.md), [game.asm](game.md) and [tray.asm](tray.md).

What the raccoon sounds like. Eight sounds are recordings. Three are made by the program itself.

## Which sound, when

From unimportant to important, because that is how they are numbered in `pet.inc`.

| Sound | When | Made of |
|---|---|---|
| `SOUND_STEP1`, `SOUND_STEP2` | Each foot, during a round | Arithmetic |
| `SOUND_NAP` | It lies down to sleep, once | `nap.wav`, a piece of cloth |
| `SOUND_FALL` | It has been falling for a quarter of a second | `fall.wav`, a real baby raccoon |
| `SOUND_BOX` | The box hits the ground | `box.wav`, a book being closed |
| `SOUND_LAND` | The raccoon hits the ground | Arithmetic |
| `SOUND_HOP` | It sits down on the box | `hop.wav`, a book being put down |
| `SOUND_GRAB` | It gets the doughnut | `grab.wav`, steel drums |
| `SOUND_YAY` | The doughnut is in the bin | `yay.wav`, steel drums |
| `SOUND_AWW` | The minute is over | `aww.wav`, plucked strings |
| `SOUND_PLAY` | You choose Play | `play.wav`, plucked strings |

Windows plays one sound at a time for each program, and a new one cuts off the old one. So a sound may only cut off one that is not more important. Otherwise it gives way. That is one comparison, and it is why a footstep never ruins a victory tune.

Everything the raccoon does with its body belongs to a picture, so those sounds are in the films in [brain.asm](brain.md). The thump of the box is in [box.asm](box.md). The rest belong to the rules, in [game.asm](game.md).

## A raccoon made of numbers

A sound is a list of numbers that say where the loudspeaker should be, 22,050 of them per second. A pure tone is something that swings up and down. Picture a weight going round in a circle, seen from the side. To move it along, the program needs two multiplications:

```
across = across - speed * up
up     = up + speed * across
```

Make both a little smaller each time, and the tone dies away like a drum. Let the speed slide down, and it goes "doop". Mix in some noise, and it becomes a paw on a shelf. The table `swings` says how much of everything. Change a number, build, and listen.

## makeSounds

- **Inputs:** none
- **Output:** two footsteps and a flop, in memory
- **Calls:** nothing

Runs once, when the program starts. Each sound gets the beginning of an ordinary `.wav` file in front, because that is what Windows expects.

## playSound

- **Inputs:** `ecx` = which sound, or 0 for none
- **Output:** none
- **Calls:** `PlaySoundA`

Starts a sound and does not wait for it. On a PC without sound, nothing happens.

## switchSound

- **Inputs:** none
- **Output:** `soundOff`
- **Calls:** `PlaySoundA`, `playSound`

Turns the sound off or on, for Sound in [the tray menu](tray.md). The program forgets this when it ends, because it writes nothing to your PC.

## Use your own sounds

Replace a file in `sounds` with another `.wav` of the same name, and build. Windows can play plain ones and ones packed with IMA ADPCM, which are a quarter of the size. This makes one with ffmpeg:

```powershell
ffmpeg -i mine.mp3 -ac 1 -ar 16000 -c:a adpcm_ima_wav sounds\yay.wav
```

## Credits

All recordings were shortened, made quieter, turned into 16,000 samples per second on one channel, and packed.

| Files | Made from | By | Licence |
|---|---|---|---|
| `fall.wav` | `raccoon_chatter_baby_01` in [Raccoon Chatter](https://opengameart.org/content/raccoon-chatter) | jnargus, cut from a video by AntumDeluge | [CC BY 3.0](https://creativecommons.org/licenses/by/3.0/) |
| `play.wav`, `aww.wav` | `PIZZA10` and `PIZZA07` in [85 Short music jingles](https://opengameart.org/content/85-short-music-jingles) | Kenney | [CC0](https://creativecommons.org/publicdomain/zero/1.0/) |
| `grab.wav`, `yay.wav` | `STEEL16` and `STEEL10` in the same collection | Kenney | CC0 |
| `hop.wav`, `box.wav`, `nap.wav` | `bookPlace1`, `bookClose` and `cloth4` in [50 RPG sound effects](https://opengameart.org/content/50-rpg-sound-effects) | Kenney | CC0 |

CC0 asks for nothing. CC BY asks for the credit, so keep it if you copy `fall.wav`. It is inside the `.exe` too: right-click it, choose Properties, then Details.
