# Graph Report - raxcoon  (2026-12-28)

## Corpus Check
- 10 files · ~5,322 words
- Verdict: corpus is large enough that graph structure adds value.
- Unclassified: 3 file(s) not represented in the graph (top: (none) 2, .asm 1)

## Summary
- 95 nodes · 98 edges · 10 communities
- Extraction: 100% EXTRACTED · 0% INFERRED · 0% AMBIGUOUS
- Token cost: 0 input · 0 output

## Graph Freshness
- Built from commit: `114680a4`
- Run `git rev-parse HEAD` and compare to check if the graph is stale.
- Run `graphify update .` after code changes (no API cost).

## Community Hubs (Navigation)
- Milestone 0: a message box
- steps
- Milestones
- build.md
- sandbox.yml
- Raxcoon: a desktop raccoon in pure x64 assembly
- win64.md
- Technical decisions
- Raxcoon
- build-and-run

## God Nodes (most connected - your core abstractions)
1. `Raxcoon: a desktop raccoon in pure x64 assembly` - 11 edges
2. `Milestones` - 11 edges
3. `Technical decisions` - 8 edges
4. `Raxcoon` - 8 edges
5. `steps` - 6 edges
6. `with` - 6 edges
7. `Milestone 0: a message box` - 6 edges
8. `build-and-run` - 5 edges
9. `Building and sandboxing` - 5 edges
10. `win64.inc` - 4 edges

## Surprising Connections (you probably didn't know these)
- None detected - all connections are within the same source files.

## Import Cycles
- None detected.

## Communities (10 total, 0 thin omitted)

### Community 0 - "Milestone 0: a message box"
Cohesion: 0.14
Nodes (11): Data, main.asm, start, Why the lines starting with a dot?, Milestone 0: a message box, mov or lea?, Notes, The bug we avoided (+3 more)

### Community 1 - "steps"
Cohesion: 0.18
Nodes (11): steps, if, name, run, uses, with, if-no-files-found, name (+3 more)

### Community 2 - "Milestones"
Cohesion: 0.18
Nodes (11): 0. Toolchain, 1. A square on the desktop, 2. Gravity, 3. Land on windows, 4. Become a raccoon, 5. Personality, 6. Pick up and throw, 7. Behave well (+3 more)

### Community 3 - "build.md"
Cohesion: 0.20
Nodes (5): build.ps1, Building and sandboxing, The permission check, The sandbox, What the sandbox cannot tell us

### Community 4 - "sandbox.yml"
Cohesion: 0.22
Nodes (8): jobs, name, on, push, workflow_dispatch, permissions, contents, branches

### Community 5 - "Raxcoon: a desktop raccoon in pure x64 assembly"
Cohesion: 0.22
Nodes (9): How to work with me, Layout, Prior art, Raxcoon: a desktop raccoon in pure x64 assembly, Rules, Safety, Status, Testing (+1 more)

### Community 6 - "win64.md"
Cohesion: 0.25
Nodes (5): Adding a Windows function, LOADARG, Traps, win64.inc, WINCALL

### Community 7 - "Technical decisions"
Cohesion: 0.25
Nodes (8): Brain, Finding surfaces, Physics, Sprites, Technical decisions, Timing, Window, x64 calling convention

### Community 8 - "Raxcoon"
Cohesion: 0.25
Nodes (8): Build it, House rules, If your antivirus growls, Look around, Progress, Raxcoon, What it does today, What it plans to do

### Community 9 - "build-and-run"
Cohesion: 0.33
Nodes (6): defaults, runs-on, timeout-minutes, run, build-and-run, shell

## Suggested Questions
_Questions this graph is uniquely positioned to answer:_

- **Why does `Raxcoon: a desktop raccoon in pure x64 assembly` connect `Raxcoon: a desktop raccoon in pure x64 assembly` to `Milestone 0: a message box`, `Milestones`, `Technical decisions`?**
  _High betweenness centrality (0.475) - this node is a cross-community bridge._
- **Should `Milestone 0: a message box` be split into smaller, more focused modules?**
  _Cohesion score 0.14285714285714285 - nodes in this community are weakly interconnected._
- **Why does `build-and-run` connect `build-and-run` to `steps`, `sandbox.yml`?**
  _High betweenness centrality (0.300) - this node is a cross-community bridge._
- **Why does `jobs` connect `sandbox.yml` to `build-and-run`?**
  _High betweenness centrality (0.299) - this node is a cross-community bridge._