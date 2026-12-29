# Graph Report - raxcoon  (2026-12-29)

## Corpus Check
- 20 files · ~22,619 words
- Verdict: corpus is large enough that graph structure adds value.
- Unclassified: 14 file(s) not represented in the graph (top: .asm 10, (none) 2, .manifest 1)

## Summary
- 253 nodes · 421 edges · 19 communities (17 shown, 2 thin omitted)
- Extraction: 100% EXTRACTED · 0% INFERRED · 0% AMBIGUOUS
- Token cost: 0 input · 0 output

## Graph Freshness
- Built from commit: `b5f497fd`
- Run `git rev-parse HEAD` and compare to check if the graph is stale.
- Run `graphify update .` after code changes (no API cost).

## Community Hubs (Navigation)
- build.md
- game.asm
- Milestones
- Building and sandboxing
- physics.asm
- Raxcoon: a desktop raccoon in pure x64 assembly
- win64.md
- tray.asm
- Raxcoon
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

## God Nodes (most connected - your core abstractions)
1. `Wait-Briefly()` - 15 edges
2. `Assert()` - 14 edges
3. `Wait-Until()` - 14 edges
4. `Test-Box()` - 14 edges
5. `Test-Win()` - 14 edges
6. `Test-Lose()` - 14 edges
7. `Start-Round()` - 13 edges
8. `Get-PetRect()` - 12 edges
9. `Test-Windows()` - 12 edges
10. `Raxcoon: a desktop game in pure x64 assembly` - 12 edges

## Surprising Connections (you probably didn't know these)
- None detected - all connections are within the same source files.

## Import Cycles
- None detected.

## Communities (19 total, 2 thin omitted)

### Community 1 - "game.asm"
Cohesion: 0.18
Nodes (11): createGame, game.asm, How a round goes, isNear, nextRandom, propProc, showSeconds, startRound (+3 more)

### Community 2 - "Milestones"
Cohesion: 0.17
Nodes (12): 0. Toolchain, 1. A square on the desktop, 2. Gravity, 3. Land on windows, 4. A rough round, 5. Become a raccoon, 6. The full game, then personality, 7. Pick up and throw (+4 more)

### Community 3 - "Building and sandboxing"
Cohesion: 0.33
Nodes (6): build.ps1, Building and sandboxing, The permission check, The sandbox, The self-test, What the sandbox cannot tell us

### Community 4 - "physics.asm"
Cohesion: 0.17
Nodes (12): Actors, findFloor, Fixed point, floorChanged, followSurface, hopOnBox, keepOnScreen, physics.asm (+4 more)

### Community 5 - "Raxcoon: a desktop raccoon in pure x64 assembly"
Cohesion: 0.11
Nodes (18): Brain, Finding surfaces, How to work with me, Layout, Physics, Prior art, Raxcoon: a desktop game in pure x64 assembly, Rules (+10 more)

### Community 6 - "win64.md"
Cohesion: 0.33
Nodes (6): Adding a Windows function, LOADARG, Structures, Traps, win64.inc, WINCALL

### Community 7 - "tray.asm"
Cohesion: 0.40
Nodes (5): createTray, removeTray, showMenu, tray.asm, trayProc

### Community 8 - "Raxcoon"
Cohesion: 0.25
Nodes (8): Build it, House rules, If your antivirus growls, Look around, Progress, Raxcoon, The game: Trash Night, What works today

### Community 9 - "Milestone 0: a message box"
Cohesion: 0.05
Nodes (43): Milestone 0: a message box, Milestone 1a: a window that stays, Milestone 1b: a see-through square, Milestone 1c: a way out, Milestone 2: gravity, Milestone 2b: a raccoon, Milestone 3: standing on windows, Milestone 4: a rough round (+35 more)

### Community 10 - "build-and-run"
Cohesion: 0.06
Nodes (31): defaults, name, runs-on, steps, strategy, timeout-minutes, run, jobs (+23 more)

### Community 11 - "smoke.ps1"
Cohesion: 0.25
Nodes (35): Assert(), Clear-Desktop(), Click-At(), Get-Bin(), Get-Box(), Get-BoxRect(), Get-ExpectedLook(), Get-Floor() (+27 more)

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
Cohesion: 0.25
Nodes (8): box.asm, boxProc, bringBox and hideBox, carryBox, createBox, moveToward, tidyBox, When it comes and goes

### Community 18 - "sprites.asm"
Cohesion: 0.40
Nodes (5): Change the raccoon, drawSprite, drawText, From drawing to screen, sprites.asm

## Knowledge Gaps
- **2 thin communities (<3 nodes) omitted from report** — run `graphify query` to explore isolated nodes.

## Suggested Questions
_Questions this graph is uniquely positioned to answer:_

- **Why does `Notes` connect `Milestone 0: a message box` to `build.md`?**
  _High betweenness centrality (0.303) - this node is a cross-community bridge._
- **Should `Raxcoon: a desktop raccoon in pure x64 assembly` be split into smaller, more focused modules?**
  _Cohesion score 0.10526315789473684 - nodes in this community are weakly interconnected._
- **Why does `Raxcoon: a desktop game in pure x64 assembly` connect `Raxcoon: a desktop raccoon in pure x64 assembly` to `Milestones`?**
  _High betweenness centrality (0.214) - this node is a cross-community bridge._
- **Should `Milestone 0: a message box` be split into smaller, more focused modules?**
  _Cohesion score 0.046511627906976744 - nodes in this community are weakly interconnected._
- **Should `build-and-run` be split into smaller, more focused modules?**
  _Cohesion score 0.0625 - nodes in this community are weakly interconnected._