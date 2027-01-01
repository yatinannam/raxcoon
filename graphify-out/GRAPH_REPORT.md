# Graph Report - raxcoon  (2027-01-01)

## Corpus Check
- 29 files · ~52,247 words
- Verdict: corpus is large enough that graph structure adds value.
- Unclassified: 24 file(s) not represented in the graph (top: .asm 20, (none) 2, .manifest 1)

## Summary
- 448 nodes · 963 edges · 41 communities (40 shown, 1 thin omitted)
- Extraction: 100% EXTRACTED · 0% INFERRED · 0% AMBIGUOUS
- Token cost: 0 input · 0 output

## Graph Freshness
- Built from commit: `d4a31907`
- Run `git rev-parse HEAD` and compare to check if the graph is stale.
- Run `graphify update .` after code changes (no API cost).

## Community Hubs (Navigation)
- build.md
- game.asm
- brain.asm
- Building and sandboxing
- physics.asm
- Raxcoon: a desktop raccoon in pure x64 assembly
- win64.md
- tray.asm
- Notes
- Milestone 0: a message box
- build-and-run
- smoke.ps1
- main.asm
- window.asm
- world.asm
- build.ps1
- clock.asm
- box.asm
- sprites.asm
- sound.asm
- Milestone 2: gravity
- Notes
- Milestone 1a: a window that stays
- Milestone 1b: a see-through square
- Milestone 1c: a way out
- Milestone 3: standing on windows
- Milestone 4: a rough round
- Milestone 5: become a raccoon
- Milestone 5b: make some noise
- Notes
- nights.asm
- Milestone 6a: the first three nights
- portals.asm
- touch.asm
- Milestone 6b: a raccoon you can touch
- stash.asm
- stroll.asm
- Milestone 6c: a raccoon that goes places
- flood.asm
- save.asm
- Milestone 6d, part one: a flood, and a raccoon that remembers

## God Nodes (most connected - your core abstractions)
1. `Assert()` - 32 edges
2. `Test-Flood()` - 32 edges
3. `Get-PetRect()` - 30 edges
4. `Wait-Until()` - 27 edges
5. `Wait-Briefly()` - 26 edges
6. `Test-Win()` - 21 edges
7. `Test-Nights()` - 21 edges
8. `Test-Portals()` - 21 edges
9. `Get-RectOf()` - 20 edges
10. `Get-Floor()` - 20 edges

## Surprising Connections (you probably didn't know these)
- None detected - all connections are within the same source files.

## Import Cycles
- None detected.

## Communities (41 total, 1 thin omitted)

### Community 0 - "build.md"
Cohesion: 0.21
Nodes (13): Click the raccoon, House rules, It gets stranger every night, Let it in, Moods, Noises, Pick it up, Raccoon school (+5 more)

### Community 1 - "game.asm"
Cohesion: 0.14
Nodes (14): createGame, game.asm, holdSign, How a round goes, isNear, nextRandom, overHead, placeSnack (+6 more)

### Community 2 - "brain.asm"
Cohesion: 0.33
Nodes (6): brain.asm, isWalking, startFilm, The films, The mind of a raccoon, think

### Community 3 - "Building and sandboxing"
Cohesion: 0.25
Nodes (8): build.ps1, Building and sandboxing, How to listen without ears, Only DLLs from Windows, The permission check, The sandbox, The self-test, What the sandbox cannot tell us

### Community 4 - "physics.asm"
Cohesion: 0.14
Nodes (14): Actors, climbOut, findFloor, Fixed point, floorChanged, followSurface, hopOnBox, keepOnScreen (+6 more)

### Community 5 - "Raxcoon: a desktop raccoon in pure x64 assembly"
Cohesion: 0.06
Nodes (32): 0. Toolchain, 1. A square on the desktop, 2. Gravity, 3. Land on windows, 4. A rough round, 5. Become a raccoon, 5b. Make some noise, 5c. Listen to the player (+24 more)

### Community 6 - "win64.md"
Cohesion: 0.33
Nodes (6): Adding a Windows function, LOADARG, Structures, Traps, win64.inc, WINCALL

### Community 7 - "tray.asm"
Cohesion: 0.40
Nodes (5): createTray, removeTray, showMenu, tray.asm, trayProc

### Community 8 - "Notes"
Cohesion: 0.50
Nodes (4): Milestone 5d: a face, Notes, The price, What is new

### Community 9 - "Milestone 0: a message box"
Cohesion: 0.33
Nodes (6): Milestone 0: a message box, mov or lea?, The bug we avoided, What is new, Why 28h?, Your turn

### Community 10 - "build-and-run"
Cohesion: 0.06
Nodes (31): defaults, name, runs-on, steps, strategy, timeout-minutes, run, jobs (+23 more)

### Community 11 - "smoke.ps1"
Cohesion: 0.14
Nodes (79): Assert(), Assert-Began(), Assert-CleanEnding(), Assert-IgnoresStrangers(), Assert-Recordings(), Assert-Steps(), Carry-On(), Clear-Desktop() (+71 more)

### Community 12 - "main.asm"
Cohesion: 0.40
Nodes (5): Data, main.asm, start, The main loop, watchdog

### Community 13 - "window.asm"
Cohesion: 0.25
Nodes (8): createActor, createCanvas, createPet, openWindow, paintActor, petProc, showActor, window.asm

### Community 14 - "world.asm"
Cohesion: 0.25
Nodes (8): findEntry, findSurface, isCovered, lookAt, noteWindow, scanWindows, The list, world.asm

### Community 16 - "clock.asm"
Cohesion: 0.40
Nodes (5): clock.asm, resetClock, startClock, stepsDue, wakeAfter

### Community 17 - "box.asm"
Cohesion: 0.14
Nodes (14): box.asm, boxProc, bringBox, carryBox, changeBox, createBox, dropBox, foldBox (+6 more)

### Community 18 - "sprites.asm"
Cohesion: 0.29
Nodes (7): Change the raccoon, clearPicture, drawSprite, drawText, From drawing to screen, sprites.asm, The icon

### Community 19 - "sound.asm"
Cohesion: 0.17
Nodes (12): A line of its own, A raccoon made of numbers, Credits, makeSounds, openSounds and openSound, playSound, sound.asm, startSound and stopSound (+4 more)

### Community 20 - "Milestone 2: gravity"
Cohesion: 0.33
Nodes (6): Milestone 2: gravity, sar or shr?, The bugs we avoided, What is new, Why clear rdx before div?, Your turn

### Community 21 - "Notes"
Cohesion: 0.40
Nodes (5): Milestone 2b: a raccoon, The bug we avoided, What is new, Why not write [palette + rax * 4]?, Your turn

### Community 22 - "Milestone 1a: a window that stays"
Cohesion: 0.40
Nodes (5): Milestone 1a: a window that stays, The bug we avoided, What is new, Why 68h this time?, Your turn

### Community 23 - "Milestone 1b: a see-through square"
Cohesion: 0.40
Nodes (5): Milestone 1b: a see-through square, r8 or r8d?, The bug we avoided, What is new, Your turn

### Community 24 - "Milestone 1c: a way out"
Cohesion: 0.40
Nodes (5): Milestone 1c: a way out, The bug we avoided, What is new, Why 60h and not 68h?, Your turn

### Community 25 - "Milestone 3: standing on windows"
Cohesion: 0.40
Nodes (5): Milestone 3: standing on windows, One comparison for two limits, The bugs we hit, What is new, Your turn

### Community 26 - "Milestone 4: a rough round"
Cohesion: 0.40
Nodes (5): Milestone 4: a rough round, The bug we hit, Three uses of xor, What is new, Your turn

### Community 27 - "Milestone 5: become a raccoon"
Cohesion: 0.40
Nodes (5): Milestone 5: become a raccoon, The bug we avoided, The bug we hit, What is new, Your turn

### Community 28 - "Milestone 5b: make some noise"
Cohesion: 0.40
Nodes (5): Milestone 5b: make some noise, The bug we avoided, The hole we found, What is new, Your turn

### Community 29 - "Notes"
Cohesion: 0.40
Nodes (5): Milestone 5c: listen to the player, The headphones, What happened, What is new, Your turn

### Community 30 - "nights.asm"
Cohesion: 0.15
Nodes (13): A night is a line in a table, bounce, feelShaking, feelWindows, nextNight, nights.asm, nightTitle, powerUnderfoot (+5 more)

### Community 31 - "Milestone 6a: the first three nights"
Cohesion: 0.33
Nodes (6): Bugs, Milestone 6a: the first three nights, The price, What is new, Why, Your turn

### Community 32 - "portals.asm"
Cohesion: 0.29
Nodes (7): closePortals, createPortals, openPortals, portalProc, portals.asm, updatePortals, Why it does not go straight back

### Community 33 - "touch.asm"
Cohesion: 0.22
Nodes (9): A click, or the start of something bigger?, carryPet, startDream, showDream and endDream, takeAway, The dream is a snack, touch.asm, touchPet, updateTouch (+1 more)

### Community 34 - "Milestone 6b: a raccoon you can touch"
Cohesion: 0.33
Nodes (6): Bugs, Milestone 6b: a raccoon you can touch, The price, What is new, Why, Your turn

### Community 35 - "stash.asm"
Cohesion: 0.50
Nodes (4): createStash, hideStash, showStash, stash.asm

### Community 36 - "stroll.asm"
Cohesion: 0.29
Nodes (7): endStroll, glide, Look before you leap, putDown, stroll.asm, strollPet, tryHop

### Community 37 - "Milestone 6c: a raccoon that goes places"
Cohesion: 0.33
Nodes (6): Bugs, Milestone 6c: a raccoon that goes places, The price, What is new, Why, Your turn

### Community 38 - "flood.asm"
Cohesion: 0.17
Nodes (12): A floor that rises, closeFlood and letFall, createFlood, flood.asm, floorUnder, One picture, many cut-outs, openFlood, paintFlood (+4 more)

### Community 39 - "save.asm"
Cohesion: 0.33
Nodes (6): Believe nothing, loadGame, openSave, save.asm, saveGame, The only file it writes

### Community 40 - "Milestone 6d, part one: a flood, and a raccoon that remembers"
Cohesion: 0.33
Nodes (6): Bugs, Milestone 6d, part one: a flood, and a raccoon that remembers, The price, What is new, Why, Your turn

## Knowledge Gaps
- **1 thin communities (<3 nodes) omitted from report** — run `graphify query` to explore isolated nodes.

## Suggested Questions
_Questions this graph is uniquely positioned to answer:_

- **Why does `Notes` connect `Notes` to `build.md`, `Milestone 0: a message box`, `Milestone 2: gravity`, `Notes`, `Milestone 1a: a window that stays`, `Milestone 1b: a see-through square`, `Milestone 1c: a way out`, `Milestone 3: standing on windows`, `Milestone 4: a rough round`, `Milestone 5: become a raccoon`, `Milestone 5b: make some noise`, `Notes`, `Milestone 6a: the first three nights`, `Milestone 6b: a raccoon you can touch`, `Milestone 6c: a raccoon that goes places`, `Milestone 6d, part one: a flood, and a raccoon that remembers`?**
  _High betweenness centrality (0.339) - this node is a cross-community bridge._
- **Should `game.asm` be split into smaller, more focused modules?**
  _Cohesion score 0.14285714285714285 - nodes in this community are weakly interconnected._
- **Should `physics.asm` be split into smaller, more focused modules?**
  _Cohesion score 0.14285714285714285 - nodes in this community are weakly interconnected._
- **Should `Raxcoon: a desktop raccoon in pure x64 assembly` be split into smaller, more focused modules?**
  _Cohesion score 0.06060606060606061 - nodes in this community are weakly interconnected._
- **Should `build-and-run` be split into smaller, more focused modules?**
  _Cohesion score 0.0625 - nodes in this community are weakly interconnected._
- **Should `smoke.ps1` be split into smaller, more focused modules?**
  _Cohesion score 0.14166666666666666 - nodes in this community are weakly interconnected._
- **Should `box.asm` be split into smaller, more focused modules?**
  _Cohesion score 0.14285714285714285 - nodes in this community are weakly interconnected._