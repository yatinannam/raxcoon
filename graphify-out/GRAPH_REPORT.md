# Graph Report - raxcoon  (2026-12-28)

## Corpus Check
- 12 files · ~10,728 words
- Verdict: corpus is large enough that graph structure adds value.
- Unclassified: 7 file(s) not represented in the graph (top: .asm 3, (none) 2, .manifest 1)

## Summary
- 147 nodes · 192 edges · 14 communities (13 shown, 1 thin omitted)
- Extraction: 100% EXTRACTED · 0% INFERRED · 0% AMBIGUOUS
- Token cost: 0 input · 0 output

## Graph Freshness
- Built from commit: `215c6e31`
- Run `git rev-parse HEAD` and compare to check if the graph is stale.
- Run `graphify update .` after code changes (no API cost).

## Community Hubs (Navigation)
- steps
- Milestones
- Building and sandboxing
- sandbox.yml
- Raxcoon: a desktop raccoon in pure x64 assembly
- win64.md
- tray.asm
- Raxcoon
- Milestone 0: a message box
- build-and-run
- smoke.ps1
- main.asm
- window.asm

## God Nodes (most connected - your core abstractions)
1. `Raxcoon: a desktop game in pure x64 assembly` - 12 edges
2. `Milestones` - 12 edges
3. `Test-Tray()` - 11 edges
4. `Wait-Briefly()` - 8 edges
5. `Test-Stays()` - 8 edges
6. `Technical decisions` - 8 edges
7. `Raxcoon` - 8 edges
8. `build-and-run` - 7 edges
9. `Assert()` - 7 edges
10. `Wait-Until()` - 7 edges

## Surprising Connections (you probably didn't know these)
- None detected - all connections are within the same source files.

## Import Cycles
- None detected.

## Communities (14 total, 1 thin omitted)

### Community 1 - "steps"
Cohesion: 0.18
Nodes (11): steps, if, name, run, uses, with, if-no-files-found, name (+3 more)

### Community 2 - "Milestones"
Cohesion: 0.17
Nodes (12): 0. Toolchain, 1. A square on the desktop, 2. Gravity, 3. Land on windows, 4. A rough round, 5. Become a raccoon, 6. The full game, then personality, 7. Pick up and throw (+4 more)

### Community 3 - "Building and sandboxing"
Cohesion: 0.40
Nodes (5): build.ps1, Building and sandboxing, The permission check, The sandbox, What the sandbox cannot tell us

### Community 4 - "sandbox.yml"
Cohesion: 0.22
Nodes (8): jobs, name, on, push, workflow_dispatch, permissions, contents, branches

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
Nodes (22): Milestone 0: a message box, Milestone 1a: a window that stays, Milestone 1b: a see-through square, Milestone 1c: a way out, mov or lea?, Notes, r8 or r8d?, The bug we avoided (+14 more)

### Community 10 - "build-and-run"
Cohesion: 0.17
Nodes (12): defaults, name, runs-on, strategy, timeout-minutes, run, build-and-run, build (+4 more)

### Community 11 - "smoke.ps1"
Cohesion: 0.47
Nodes (14): Assert(), Click-At(), Get-IconRect(), Open-Menu(), Save-Desktop(), Show-Icon(), Start-Pet(), Test-Behaviour() (+6 more)

### Community 12 - "main.asm"
Cohesion: 0.40
Nodes (5): Data, main.asm, start, The message loop, watchdog

### Community 13 - "window.asm"
Cohesion: 0.33
Nodes (6): createMainWindow, drawSquare, openWindow, paintPet, window.asm, windowProc

## Knowledge Gaps
- **1 thin communities (<3 nodes) omitted from report** — run `graphify query` to explore isolated nodes.

## Suggested Questions
_Questions this graph is uniquely positioned to answer:_

- **Why does `Raxcoon: a desktop game in pure x64 assembly` connect `Raxcoon: a desktop raccoon in pure x64 assembly` to `Milestones`?**
  _High betweenness centrality (0.350) - this node is a cross-community bridge._
- **Should `Raxcoon: a desktop raccoon in pure x64 assembly` be split into smaller, more focused modules?**
  _Cohesion score 0.10526315789473684 - nodes in this community are weakly interconnected._
- **Why does `build-and-run` connect `build-and-run` to `steps`, `sandbox.yml`?**
  _High betweenness centrality (0.273) - this node is a cross-community bridge._
- **Should `Milestone 0: a message box` be split into smaller, more focused modules?**
  _Cohesion score 0.09090909090909091 - nodes in this community are weakly interconnected._
- **Why does `jobs` connect `sandbox.yml` to `build-and-run`?**
  _High betweenness centrality (0.267) - this node is a cross-community bridge._