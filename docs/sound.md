# sound.asm

Source: [src/sound.asm](../src/sound.asm). Recordings: [sounds](../sounds). Uses [win64.inc](win64.md), [box.asm](box.md) and [game.asm](game.md). Called by [main.asm](main.md), [physics.asm](physics.md), [brain.asm](brain.md), [box.asm](box.md), [game.asm](game.md), [nights.asm](nights.md) and [tray.asm](tray.md).

What the raccoon sounds like. Eight sounds are recordings. Four are made by the program itself.

## Which sound, when

In the order of their numbers in `pet.inc`.

| Sound | When | Made of |
|---|---|---|
| `SOUND_STEP1`, `SOUND_STEP2` | Each foot, during a round and on the way to bed | Arithmetic |
| `SOUND_NAP` | It lies down to sleep, once. Also when a box folds up, and when a snack lands in the bin but the night wants more | `nap.wav`, a piece of cloth |
| `SOUND_FALL` | It has been falling for a quarter of a second | `fall.wav`, a real baby raccoon |
| `SOUND_BOX` | The box hits the ground. Also [an earthquake](nights.md#windows-with-powers) | `box.wav`, a book being closed |
| `SOUND_LAND` | The raccoon hits the ground | Arithmetic |
| `SOUND_HOP` | It sits down on the box, bounces off a small window, [falls through a hole](portals.md), or climbs out of the water | `hop.wav`, a book being put down |
| `SOUND_GRAB` | It gets the doughnut | `grab.wav`, steel drums |
| `SOUND_YAY` | The last doughnut is in the bin | `yay.wav`, steel drums |
| `SOUND_AWW` | The minute is over | `aww.wav`, plucked strings |
| `SOUND_PLAY` | A round begins | `play.wav`, plucked strings |
| `SOUND_SPLASH` | The raccoon or the box [meets the water](flood.md) | Arithmetic |

Sounds may overlap, with two exceptions. A new tune ends the old one, because two at once are a mess. And a raccoon that has landed, on the floor or in the water, stops squeaking.

Everything the raccoon does with its body belongs to a picture, so those sounds are in the films in [brain.asm](brain.md). The thump of the box is in [box.asm](box.md). The rest belong to the rules, in [game.asm](game.md).

## A raccoon made of numbers

A sound is a list of numbers that say where the loudspeaker should be, 22,050 of them per second. A pure tone is something that swings up and down. Picture a weight going round in a circle, seen from the side. To move it along, the program needs two multiplications:

```
across = across - speed * up
up     = up + speed * across
```

Make both a little smaller each time, and the tone dies away like a drum. Let the speed slide down, and it goes "doop". Mix in some noise, and it becomes a paw on a shelf. The table `swings` says how much of everything. Change a number, build, and listen.

The splash is a burst of noise and three bubbles. A real bubble rings like a small bell, and the closer it gets to the surface, the higher it sounds. So these three slide up.

## makeSounds

- **Inputs:** none
- **Output:** two footsteps, a flop, a splash and a silence, in memory
- **Calls:** nothing

Runs once, when the program starts. Each sound gets the beginning of an ordinary `.wav` file in front, because that is what Windows expects.

## A line of its own

Windows has a simple function for this, `PlaySoundA`, and the raccoon used to call it. It connects to the loudspeakers, plays one sound, and hangs up. Loudspeakers in a laptop answer within 30 ms. Wireless headphones need 350 ms, and up to a second if they have dozed off. They were also still busy with one footstep when the next one was due, so Windows refused every second step.

Now each sound has its own connection. All of them are opened when the program starts, and stay open. Then a sound starts within about 30 ms, even in wireless headphones, and no sound has to wait for another. An open connection that plays nothing uses no processor time.

There is one more, for silence. It plays during a round, while you hold the box, and for 10 seconds after any other sound. That keeps the headphones awake. Then it stops, because playing for ever, even silence, would empty their battery and keep the PC from going to sleep.

## openSounds and openSound

- **Inputs:** none, and `ecx` = which sound
- **Output:** `voices`. A sound without a connection has 0 for its device
- **Calls:** `FindResourceA`, `LoadResource`, `LockResource`, `waveOutOpen`, `waveOutPrepareHeader`, `waveOutReset`, `waveOutClose`

Find each sound in memory and connect it. This can take half a second, so it happens before the raccoon appears.

## playSound

- **Inputs:** `ecx` = which sound, or 0 for none
- **Output:** none
- **Calls:** `wakeUp`, `stopSound`, `startSound`, `openSounds`

Starts a sound and does not wait for it. On a PC without loudspeakers, nothing happens. When a new round starts, it looks for loudspeakers again.

## startSound and stopSound

- **Inputs:** `ecx` = which sound, or 0 for the silence
- **Output:** none
- **Calls:** `waveOutWrite`, `waveOutReset`, `openSounds`

If you change your headphones, Windows moves the connections along. If one breaks anyway, `startSound` opens all of them again, once.

## wakeUp and keepAwake

- **Inputs:** none, and `ecx` = steps that passed
- **Output:** `awakeLeft`
- **Calls:** `startSound`, `stopSound`

Start the silence, and decide when it may end.

## switchSound

- **Inputs:** none
- **Output:** `soundOff`
- **Calls:** `stopSound`, `playSound`

Turns the sound off or on, for Sound in [the tray menu](tray.md). The program forgets this when it ends. Only your progress is in [the save file](save.md).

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
