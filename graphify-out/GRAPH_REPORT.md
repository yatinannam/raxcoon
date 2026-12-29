# Graph Report - raxcoon  (2026-12-29)

## Corpus Check
- 15 files · ~13,237 words
- Verdict: corpus is large enough that graph structure adds value.
- Unclassified: 10 file(s) not represented in the graph (top: .asm 6, (none) 2, .manifest 1)

## Summary
- 175 nodes · 237 edges · 18 communities (15 shown, 3 thin omitted)
- Extraction: 100% EXTRACTED · 0% INFERRED · 0% AMBIGUOUS
- Token cost: 0 input · 0 output

## Graph Freshness
- Built from commit: `c3d619f2`
- Run `git rev-parse HEAD` and compare to check if the graph is stale.
- Run `graphify update .` after code changes (no API cost).

## Community Hubs (Navigation)
- steps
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
- Milestone 0: a message box
- build.ps1
- clock.asm

## God Nodes (most connected - your core abstractions)
1. `Milestones` - 12 edges
2. `Raxcoon: a desktop game in pure x64 assembly` - 12 edges
3. `Test-Tray()` - 11 edges
4. `Wait-Until()` - 9 edges
5. `Test-Behaviour()` - 9 edges
6. `Assert()` - 8 edges
7. `Wait-Briefly()` - 8 edges
8. `Test-Stays()` - 8 edges
9. `Technical decisions` - 8 edges
10. `Raxcoon` - 8 edges

## Surprising Connections (you probably didn't know these)
- None detected - all connections are within the same source files.

## Import Cycles
- None detected.

## Communities (18 total, 3 thin omitted)

### Community 1 - "steps"
Cohesion: 0.18
Nodes (11): steps, if, name, run, uses, with, if-no-files-found, name (+3 more)

### Community 2 - "Milestones"
Cohesion: 0.17
Nodes (12): 0. Toolchain, 1. A square on the desktop, 2. Gravity, 3. Land on windows, 4. A rough round, 5. Become a raccoon, 6. The full game, then personality, 7. Pick up and throw (+4 more)

### Community 3 - "Building and sandboxing"
Cohesion: 0.33
Nodes (6): build.ps1, Building and sandboxing, The permission check, The sandbox, The self-test, What the sandbox cannot tell us

### Community 4 - "physics.asm"
Cohesion: 0.29
Nodes (7): findFloor, Fixed point, floorChanged, physics.asm, physicsStep, startPhysics, updatePet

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
Cohesion: 0.09
Nodes (22): Milestone 1a: a window that stays, Milestone 1b: a see-through square, Milestone 1c: a way out, Milestone 2: gravity, Notes, r8 or r8d?, sar or shr?, The bug we avoided (+14 more)

### Community 10 - "build-and-run"
Cohesion: 0.10
Nodes (20): defaults, name, runs-on, strategy, timeout-minutes, run, jobs, build-and-run (+12 more)

### Community 11 - "smoke.ps1"
Cohesion: 0.39
Nodes (17): Assert(), Click-At(), Get-Floor(), Get-IconRect(), Get-WindowRect(), Open-Menu(), Save-Desktop(), Show-Icon() (+9 more)

### Community 12 - "main.asm"
Cohesion: 0.40
Nodes (5): Data, main.asm, start, The main loop, watchdog

### Community 13 - "window.asm"
Cohesion: 0.29
Nodes (7): createMainWindow, drawSquare, movePet, openWindow, paintPet, window.asm, windowProc

### Community 14 - "Milestone 0: a message box"
Cohesion: 0.33
Nodes (6): Milestone 0: a message box, mov or lea?, The bug we avoided, What is new, Why 28h?, Your turn

### Community 16 - "clock.asm"
Cohesion: 0.40
Nodes (5): clock.asm, resetClock, startClock, stepsDue, wakeNextStep

## Knowledge Gaps
- **3 thin communities (<3 nodes) omitted from report** — run `graphify query` to explore isolated nodes.

## Suggested Questions
_Questions this graph is uniquely positioned to answer:_

- **Why does `Raxcoon: a desktop game in pure x64 assembly` connect `Raxcoon: a desktop raccoon in pure x64 assembly` to `Milestones`?**
  _High betweenness centrality (0.298) - this node is a cross-community bridge._
- **Should `Raxcoon: a desktop raccoon in pure x64 assembly` be split into smaller, more focused modules?**
  _Cohesion score 0.10526315789473684 - nodes in this community are weakly interconnected._
- **Why does `Notes` connect `Milestone 0: a message box` to `build.md`, `Milestone 0: a message box`?**
  _High betweenness centrality (0.281) - this node is a cross-community bridge._
- **Should `Milestone 0: a message box` be split into smaller, more focused modules?**
  _Cohesion score 0.09090909090909091 - nodes in this community are weakly interconnected._
- **Why does `build-and-run` connect `build-and-run` to `steps`?**
  _High betweenness centrality (0.232) - this node is a cross-community bridge._
- **Should `build-and-run` be split into smaller, more focused modules?**
  _Cohesion score 0.09523809523809523 - nodes in this community are weakly interconnected._