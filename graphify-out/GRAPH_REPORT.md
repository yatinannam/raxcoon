# Graph Report - raxcoon  (2026-12-28)

## Corpus Check
- 11 files · ~6,844 words
- Verdict: corpus is large enough that graph structure adds value.
- Unclassified: 4 file(s) not represented in the graph (top: (none) 2, .asm 2)

## Summary
- 108 nodes · 114 edges · 10 communities
- Extraction: 100% EXTRACTED · 0% INFERRED · 0% AMBIGUOUS
- Token cost: 0 input · 0 output

## Graph Freshness
- Built from commit: `24f7e552`
- Run `git rev-parse HEAD` and compare to check if the graph is stale.
- Run `graphify update .` after code changes (no API cost).

## Community Hubs (Navigation)
- README.md
- steps
- Milestones
- build.md
- sandbox.yml
- Raxcoon: a desktop raccoon in pure x64 assembly
- win64.md
- Technical decisions
- Raxcoon
- Milestone 0: a message box

## God Nodes (most connected - your core abstractions)
1. `Raxcoon: a desktop game in pure x64 assembly` - 12 edges
2. `Milestones` - 12 edges
3. `Technical decisions` - 8 edges
4. `Raxcoon` - 8 edges
5. `Milestone 0: a message box` - 6 edges
6. `steps` - 6 edges
7. `with` - 6 edges
8. `Milestone 1a: a window that stays` - 5 edges
9. `Building and sandboxing` - 5 edges
10. `win64.inc` - 5 edges

## Surprising Connections (you probably didn't know these)
- None detected - all connections are within the same source files.

## Import Cycles
- None detected.

## Communities (10 total, 0 thin omitted)

### Community 0 - "README.md"
Cohesion: 0.11
Nodes (14): Data, main.asm, start, The message loop, createMainWindow, What happens when you click the close button, window.asm, windowProc (+6 more)

### Community 1 - "steps"
Cohesion: 0.18
Nodes (11): steps, if, name, run, uses, with, if-no-files-found, name (+3 more)

### Community 2 - "Milestones"
Cohesion: 0.17
Nodes (12): 0. Toolchain, 1. A square on the desktop, 2. Gravity, 3. Land on windows, 4. A rough round, 5. Become a raccoon, 6. The full game, then personality, 7. Pick up and throw (+4 more)

### Community 3 - "build.md"
Cohesion: 0.20
Nodes (5): build.ps1, Building and sandboxing, The permission check, The sandbox, What the sandbox cannot tell us

### Community 4 - "sandbox.yml"
Cohesion: 0.13
Nodes (14): defaults, runs-on, timeout-minutes, run, jobs, build-and-run, name, on (+6 more)

### Community 5 - "Raxcoon: a desktop raccoon in pure x64 assembly"
Cohesion: 0.20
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
Cohesion: 0.33
Nodes (6): Milestone 0: a message box, mov or lea?, The bug we avoided, What is new, Why 28h?, Your turn

## Suggested Questions
_Questions this graph is uniquely positioned to answer:_

- **Why does `Raxcoon: a desktop game in pure x64 assembly` connect `Raxcoon: a desktop raccoon in pure x64 assembly` to `README.md`, `Milestones`, `Technical decisions`?**
  _High betweenness centrality (0.454) - this node is a cross-community bridge._
- **Should `README.md` be split into smaller, more focused modules?**
  _Cohesion score 0.11255411255411256 - nodes in this community are weakly interconnected._
- **Why does `build-and-run` connect `sandbox.yml` to `steps`?**
  _High betweenness centrality (0.268) - this node is a cross-community bridge._
- **Should `sandbox.yml` be split into smaller, more focused modules?**
  _Cohesion score 0.13333333333333333 - nodes in this community are weakly interconnected._