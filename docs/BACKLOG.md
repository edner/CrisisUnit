# Backlog and acceptance
| ID | Priority | Task | Acceptance criteria |
|---|---|---|---|
| CU-001 | P0 | Foundation | Godot imports, test runner exits 0, docs and shared IDE rules exist |
| CU-002 | P0 | World and selection | Four selectable agents, multiselect, camera pan/zoom, navigation around obstacles, blocked route reported |
| CU-003 | P0 | Command graph | Parallel actors, exclusive per-actor execution, dependency barriers; cancel/failure resolve reliably; tests |
| CU-003R | P0 | Command graph reliability and paused replanning | Same-time listener effects, failure-time movement, group deadlines, committed notifications, atomic pause edits, distinct FIFO and explicit links, safe group targeting. All nine [audit contracts](TESTING.md) and the separate CU-004 integration must pass before technical sign-off |
| CU-004 | P0 | HUD planning | Per-agent lanes with editing, GO/pause/resume, status reasons, keyboard access; no clipped UI |
| CU-004R | P0 | Replan through HUD | Link and unlink waiting orders, reorder a lane, remove without cascading, retarget a pending Move, reject invalid edits atomically, preserve active movement and resume shared starts. Verify keyboard, pointer and [rendered layouts](TESTING.md#cu-004r-visual-review) |
| CU-005 | P0 | Observation and NPC state | Hidden data not shown; observations update; seeded run reproduces state; communication resolution |
| CU-006 | P0 | Mission outcome | One fictional scenario, objective and report, success without force; restart clears state |
| CU-007 | P0 | UX and visual pass | Original greybox upgraded; three human playtests; prioritize readability and controls |
| CU-008 | P0 | Distribution | Build on macOS/Windows using 4.8 templates; verify clean launch, record test hardware/issues |
| CU-009 | P1 | Manual mode | Switch one actor; others continue; exit reconciles queue |
| CU-010 | P1 | Abstract recon equipment | Configurable camera/drone sensor and observation record; resource and visibility tests |
| CU-011 | P1 | Equipment/style variety | Distinct abstract effects and trade-offs; no real procedural replication |
| CU-012 | P2 | Campaign/editor | Deferred until vertical slice validated |
