# Graph Report - raxcoon  (2026-12-28)

## Corpus Check
- 11 files · ~8,628 words
- Verdict: corpus is large enough that graph structure adds value.
- Unclassified: 6 file(s) not represented in the graph (top: (none) 2, .asm 2, .manifest 1)

## Summary
- 126 nodes · 141 edges · 14 communities (13 shown, 1 thin omitted)
- Extraction: 100% EXTRACTED · 0% INFERRED · 0% AMBIGUOUS
- Token cost: 0 input · 0 output

## Graph Freshness
- Built from commit: `311b44a3`
- Run `git rev-parse HEAD` and compare to check if the graph is stale.
- Run `graphify update .` after code changes (no API cost).

## Community Hubs (Navigation)
- steps
- Milestones
- Building and sandboxing
- sandbox.yml
- Raxcoon: a desktop raccoon in pure x64 assembly
- win64.md
- Technical decisions
- Raxcoon
- Milestone 0: a message box
- build-and-run
- smoke.ps1
- main.asm
- window.asm

## God Nodes (most connected - your core abstractions)
1. `Raxcoon: a desktop game in pure x64 assembly` - 12 edges
2. `Milestones` - 12 edges
3. `Technical decisions` - 8 edges
4. `Raxcoon` - 8 edges
5. `build-and-run` - 7 edges
6. `steps` - 6 edges
7. `with` - 6 edges
8. `Milestone 0: a message box` - 6 edges
9. `Start-Pet()` - 5 edges
10. `Test-Behaviour()` - 5 edges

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
Cohesion: 0.18
Nodes (10): How to work with me, Layout, Prior art, Raxcoon: a desktop game in pure x64 assembly, Rules, Safety, Status, Testing (+2 more)

### Community 6 - "win64.md"
Cohesion: 0.33
Nodes (6): Adding a Windows function, LOADARG, Structures, Traps, win64.inc, WINCALL

### Community 7 - "Technical decisions"
Cohesion: 0.25
Nodes (8): Brain, Finding surfaces, Physics, Sprites, Technical decisions, Timing, Window, x64 calling convention

### Community 8 - "Raxcoon"
Cohesion: 0.25
Nodes (8): Build it, House rules, If your antivirus growls, Look around, Progress, Raxcoon, The game: Trash Night, What works today

### Community 9 - "Milestone 0: a message box"
Cohesion: 0.12
Nodes (17): Milestone 0: a message box, Milestone 1a: a window that stays, Milestone 1b: a see-through square, mov or lea?, Notes, r8 or r8d?, The bug we avoided, The bug we avoided (+9 more)

### Community 10 - "build-and-run"
Cohesion: 0.18
Nodes (11): defaults, name, runs-on, strategy, timeout-minutes, run, build-and-run, check (+3 more)

### Community 11 - "smoke.ps1"
Cohesion: 0.71
Nodes (6): Assert(), Click-At(), Start-Pet(), Test-Behaviour(), Test-EmergencyExit(), Wait-Briefly()

### Community 12 - "main.asm"
Cohesion: 0.40
Nodes (5): Data, emergencyExit, main.asm, start, The message loop

### Community 13 - "window.asm"
Cohesion: 0.40
Nodes (5): createMainWindow, drawSquare, paintPet, window.asm, windowProc

## Knowledge Gaps
- **1 thin communities (<3 nodes) omitted from report** — run `graphify query` to explore isolated nodes.

## Suggested Questions
_Questions this graph is uniquely positioned to answer:_

- **Why does `Raxcoon: a desktop game in pure x64 assembly` connect `Raxcoon: a desktop raccoon in pure x64 assembly` to `Milestones`, `Technical decisions`?**
  _High betweenness centrality (0.399) - this node is a cross-community bridge._
- **Should `Milestone 0: a message box` be split into smaller, more focused modules?**
  _Cohesion score 0.11764705882352941 - nodes in this community are weakly interconnected._
- **Why does `build-and-run` connect `build-and-run` to `steps`, `sandbox.yml`?**
  _High betweenness centrality (0.301) - this node is a cross-community bridge._
- **Why does `jobs` connect `sandbox.yml` to `build-and-run`?**
  _High betweenness centrality (0.292) - this node is a cross-community bridge._