# Building and sandboxing

Scripts: [build.ps1](../build.ps1), [tools/sprites.ps1](../tools/sprites.ps1), [tools/smoke.ps1](../tools/smoke.ps1), [sandbox.yml](../.github/workflows/sandbox.yml).

## build.ps1

1. Finds the assembler, linker and Windows SDK.
2. Turns [the drawings](sprites.md) into data.
3. Assembles every `.asm` file in `src`. Warnings count as errors.
4. Compiles `raxcoon.rc`, which puts the manifest, [the icon](sprites.md#the-icon) and [the recordings](sound.md) inside the `.exe`.
5. Links everything with no C runtime.
6. Runs the permission check below.
7. Prints the size, with and without the recordings.

It starts the raccoon only if you pass `-Run`.

The manifest is a note to Windows. It says the program needs no administrator rights, and that it understands scaled screens, so Windows should not stretch and blur it.

Output goes to `%LOCALAPPDATA%\raxcoon\build`. The project may live in a synced folder such as OneDrive, which can lock the `.exe` while it is being written.

## The self-test

`build.ps1 -Test` also builds a second program from the same code, with [tests/selftest.asm](../tests/selftest.asm) in place of `main.asm`. It runs [the physics](physics.md) on made-up numbers: a fall at 10,000 pixels per step, a floor that rises, positions above the top of the screen. It makes up windows too, and checks landing on them, riding on them, falling off them, and what happens when there are too many. It also draws a tiny test sprite into memory, both ways round, and checks the corners. Then it plays rounds of [the game](game.md): one it wins, one it loses, and a thousand more to see that the snack never turns up in a silly place. It wins every night, wears out boxes, bounces, rides the conveyor belt, shakes a window that does not exist, and falls through [holes](portals.md). It [clicks and strokes](touch.md) the raccoon, and counts stars, hats and [doughnuts](stash.md). It [floods](flood.md) a screen that does not exist, and [saves](save.md) to a disk that is only a few bytes of memory. It never touches your save file. Last, it walks [the brain](brain.md) through every state, two minutes of waiting included, and checks that the feet touch the ground in every picture. It also checks [the home-made sounds](sound.md), and that the right one starts at the right step. It listens instead of playing them. It opens no window. If a check fails, the build says which one.

It is a separate program so that no test code ends up inside the raccoon.

## The permission check

A normal program can only reach files, the registry or the network by calling Windows functions, and the finished `.exe` lists the ones it uses. The build compares that list with [allowed-imports.txt](../src/allowed-imports.txt). If anything extra turns up, the build fails and deletes the `.exe`.

We tested it by adding a call to `DeleteFileA`. The build refused, and no program was left behind.

It protects against mistakes. It would not stop code written to hide, which is why the plan bans the tricks that would get around it.

## Only DLLs from Windows

A program is made of itself and the DLLs it asks for. Windows looks for those next to the `.exe` first, so in a downloads folder, a planted `winmm.dll` would run instead of the real one. The build tells Windows to look only in its own folder, checks that this really ended up in the `.exe`, and deletes the `.exe` if not.

## The sandbox

Every push to `main` starts 32 new Windows virtual machines at GitHub, one for each check and build. Each one runs the self-test first. Each machine is deleted afterwards.

**Behaviour.** With an ordinary window underneath, it checks that the pet:

- lands on the taskbar
- is 64 by 64 pixels, and every one of them matches [the drawing](sprites.md)
- lets clicks through the gaps, even between the tail and the head, and stops them on the raccoon
- never takes focus, neither when it appears nor when it is clicked, so typing is not interrupted
- uses at most 100 ms of processor time in 3 idle seconds, and keeps responding
- closes when asked, with exit code 0

It also takes every recording out of the `.exe` and lets Windows unpack it. And it puts a strange `winmm.dll` next to the raccoon, which the raccoon must ignore.

**Gravity.** It records a fall and works out the gravity from it, which must be within 5% of 2,250 pixels per second every second. It checks that the pet moves at least 50 times a second, lands exactly on the taskbar, and then lies still. Then it docks a bar above the taskbar, which raises the floor, and takes it away again. The pet must follow both times.

**Windows.** It opens an ordinary window and checks that the raccoon:

- stands exactly on its visible edge, without moving
- uses at most 3% of one processor core while standing there
- rides along when the window is dragged, and catches up within 20 ms on average
- stops at the side of the screen when the window goes further
- falls when the window is closed, minimised, maximised, hidden, covered or pulled away
- ignores an edge that is hidden behind another window

**Box.** With every window minimised, it checks that the box drops in and matches [its drawing](box.md). Then it drags the box with real mouse movements. The raccoon must hop on when the box is pushed into it, and ride up, down and sideways. Pulled away in one go, the box must keep up without losing the raccoon. Dropped from 200 pixels it must go thump, and put down gently it must not. Focus must not change. Last, the box must leave a few seconds after a window opens, and come back when it closes.

**Poses.** It keeps looking at the raccoon on the screen and compares what it sees with every drawing, in both directions. The raccoon must wave its arms on the way down, lie flat for a moment, and then stand there blinking and glancing, with its feet on the floor in every picture. Pushed onto the box, it must sit. The flop has to come within a tenth of a second of the picture.

**Win.** It plays a round the way a person did. It chooses Play, pushes the box into the raccoon a little above the floor, and holds it for 4 seconds. The raccoon must stay. Then it lifts the raccoon to the snack and lets go. About two seconds later the raccoon hops off, and must get back on within a second when the box comes again. Then the robot waits for the raccoon to find the bin. It reads the countdown from the screen, dot by dot, and the sign has to say YAY, and then show as many stars as the time deserves. The box must fold up and the bin must leave. The raccoon must dream of the next doughnut and go to sleep in a corner, with the right hat on and the right pile next to it. Nothing may come back. The sounds have to tell the same story: play, hop, grab, yay, two rustles for the box and the nap, and steps 0.27 seconds apart.

**Lose.** It chooses Play and then does nothing. The raccoon must walk at 120 pixels per second, turn at the sides, face the way it goes, and move its feet. Opening the menu must pause the round. After 60 seconds, not counting that pause, the sign has to say AWW. Then everything must be cleaned up, as after a win, but without prizes.

**Nights.** It wins the first night and looks for the second one in the menu. There it holds the raccoon up until the box falls apart, which must take 5 seconds and show all three stages of soggy. A dry box must follow after 5 more. Then it delivers both doughnuts, reads 1/2 on the way, and goes on to the third night. It shakes a real window until the raccoon jumps, and the doughnut must come lower. It catches the raccoon with a small window, which must bounce it more than 330 pixels high. Last, it drops the raccoon on a wide window and measures the conveyor belt: 360 pixels per second.

**Portals.** It wins the first night, and starts each of the next three with a click on the dream. In the fourth, it hangs one hole up high and puts the other over the raccoon, which must fall out of the first. Then it brings all four doughnuts without the box: one trip through the holes to the doughnut, and one to the bin. When the night is won, there may be no hole left.

**Flood.** It starts in the fifth night, with a save file that says so. The water must come after 3 seconds, from side to side, at the right speed, and leave the taskbar dry. Everything must look blue behind it, and clicks must get through. The raccoon must swim at 60 pixels per second, 32 pixels deep, and the box must float and carry it. Then the robot pulls a window up through the raccoon to fish it out, and lifts it to the doughnut. The first time it lets go of it again. That doughnut must be gone, and must not count. Five others must. At the end the water must run out, and leave the raccoon on the floor with the captain's cap on.

**Save.** It wins the first night, and ends the program the hard way as soon as the sign says YAY. The file must be there, with the right 24 bytes, and there may be no other new file. Started again, the raccoon must wear its hat, lie next to its doughnut and go on with the second night. Then it gets four files that are no good: one is too short, one belongs to somebody else, one says night 99, and one is locked. Each time it must start with the first night, without a hat, and leave the file as it was.

**Touch.** It opens a window with a text in it, as if someone were writing. The raccoon must land, and dream of a doughnut for 10 seconds. A mouse that only passes by must not please it. One that strokes it must, and when the mouse lies still, that must end. A right click must open the menu, and when the menu closes, the next letters typed must end up in the text. A click must start a dream, a click on the dream must start a round, and neither may take focus. During the round, the raccoon must ignore all of this.

**Carry.** It picks the raccoon up with the mouse. The raccoon must hang exactly where the mouse is, stay on the screen in every corner, and fall when let go. Then it opens three windows next to each other, like steps, and drops the raccoon on the middle one. Within 100 seconds the raccoon must have been on all three and back, without touching the floor, moving a window, taking focus or screaming. The left window leaves no room to stand up, so it must crawl there. It must wait for a mouse on its fur, and until its dream has been clicked. During a round, nobody may pick it up.

**Tray.** With real clicks on the real taskbar, it checks that:

- the icon is the face of the raccoon, in the folder and near the clock
- right-clicking the icon opens the menu, and clicking elsewhere closes it
- Sound goes off and on again, and its check mark too
- a second copy leaves at once, with exit code 3, and the first one stays
- the icon comes back after the taskbar crashes
- Quit ends the program and leaves no icon behind

**Stays.** It leaves the pet alone for two minutes, 20 seconds of them with the menu open. The watchdog must not end a healthy raccoon. Then the raccoon must fall asleep with a single rustle, breathe, use at most 0.5% of one processor core, and wake up when someone chooses Play.

**Frozen.** It freezes the main thread and confirms the program has stopped responding. The watchdog must end it within about 15 seconds.

### How to listen without ears

These machines have no loudspeakers. So Poses, Win, Lose, Nights, Portals, Flood, Save, Touch, Carry, Tray and Stays use a second raccoon, made of the same parts, that is allowed to load a DLL from its own folder. There it finds a stand-in for `winmm.dll`, the part of Windows that plays sounds. The stand-in comes from [tests/ears.asm](../tests/ears.asm), and it writes down what it was asked to play, and when. The other checks use the real raccoon and the real `winmm.dll`.

All except Frozen also save a picture of what they saw. Open the run in the Actions tab and download one of the `desktop` files. Win also saves the three home-made sounds, and checks that headphones are kept awake during the round and left alone afterwards.

`tools/smoke.ps1` does the checking. It refuses to run on a normal PC unless given `-OnThisPc`, because it moves the mouse and types. Only Behaviour and Frozen can run that way. The others change settings or minimise windows, so they refuse even then.

## What the sandbox cannot tell us

Whether the raccoon is fun, sounds nice, or is annoying to have around. That needs a person and a desktop. A Windows virtual machine in VirtualBox gives you that without using your real desktop.
