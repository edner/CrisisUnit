# Backlog and acceptance
| ID | Priority | Task | Acceptance criteria |
|---|---|---|---|
| CU-001 | P0 | Foundation | Godot imports, test runner exits 0, docs and shared IDE rules exist |
| CU-002 | P0 | World and selection | Four selectable agents, multiselect, camera pan/zoom, navigation around obstacles, blocked route reported |
| CU-003 | P0 | Command graph | Parallel actors, exclusive per-actor execution, dependency barriers; cancel/failure resolve reliably; tests |
| CU-003R | P0 | Command graph reliability and paused replanning | Same-time listener effects, failure-time movement, group deadlines, committed notifications, atomic pause edits, distinct FIFO and explicit links, safe group targeting. All nine [audit contracts](TESTING.md) and the separate CU-004 integration must pass before technical sign-off |
| CU-004 | P0 | HUD planning | Per-agent lanes with editing, GO/pause/resume, status reasons, keyboard access; no clipped UI |
| CU-004R | P0 | Replan through HUD | Link and unlink waiting orders, reorder a lane, remove without cascading, retarget a pending Move, reject invalid edits atomically, preserve active movement and resume shared starts. Verify keyboard, pointer and [rendered layouts](TESTING.md#cu-004r-visual-review) |
| CU-004L | P0 | [Live Command Mode](decisions/0005-live-command.md) | Tab into Planning freezes the simulation and preserves the round. GO and Resume explicitly confirm execution. Click to move or redirect one or more free agents while other lanes execute. Protect queued and synchronized work atomically. Show mode, clock and conflicts separately. Verify [replays and three layouts](TESTING.md#cu-004l-live-commands) |
| CU-005 | P0 | [Observation and NPC state](AI_SYSTEM.md) | Automatic team sight, Observe identification, frozen last-seen ghosts and automatic reacquisition. Hidden state stays private. Seeded replay and peaceful communication pass [acceptance tests](TESTING.md#cu-005-hybrid-perception) |
| CU-005R | P0 | [Agent facing and indoor sight](decisions/0007-agent-facing.md) | Follow turns, retain heading and turn in place with F in both modes. Use frontal and peripheral sight, wall occlusion and team memory with no distance cutoff or sight overlay. Verify [replay, the A2/C1 case and three layouts](TESTING.md#cu-005r-agent-facing) |
| CU-005C | Prototype | [Contextual cover](decisions/0008-context-cover.md) | Pick a wall alone or as a group, preview placements without changing poses, share a corner with one Stand and one Low even on separate arrivals, switch idle postures immediately, reject invalid batches, tap Observe or hold Peek until release, preserve ghosts, reservations and deterministic replay. Verify [input and layouts](TESTING.md#cu-005c-cover). Doors remain a [proposal](GAME_DESIGN.md#proposta-para-portas) |
| CU-005CR | P0 | [Contextual Cover Reliability](decisions/0008-context-cover.md) | Maintain one occupant per corner height across independent starts, interruptions and exits. Commit pose and occupancy together. Verify custom map rendering, hits, perception and routing, focus loss, a stationary preview and posture availability with [regressions](TESTING.md#cu-005cr-contextual-cover-reliability) |
| CU-006 | P0 | Mission outcome • Fractured Trust | One fictional scenario with an objective, peaceful outcome and report. Restart clears state |
| CU-007 | P0 | UX and visual pass | Original greybox upgraded; three human playtests; prioritize readability and controls. Evaluate a collapsible command history that preserves order IDs and events |
| CU-008 | P0 | Distribution | Build on macOS/Windows using 4.8 templates; verify clean launch, record test hardware/issues |
| CU-009 | P1 | RTS/FPS handoff | Check lane ownership, transfer exclusive control of one actor, let the others continue and reconcile the position and queue on return |
| CU-010 | P1 | Abstract recon equipment | Configurable camera/drone sensor and observation record; resource and visibility tests |
| CU-011 | P1 | Equipment/style variety | Distinct abstract effects and trade-offs; no real procedural replication |
| CU-012 | P2 | Campaign/editor | Deferred until vertical slice validated |

## Follow-up from CU-005CR

- **T-06 • Performance.** Profile hundreds of redirects and longer queues with fixed actor and contact counts. Measure allocations and frame time in `_sync_contacts`, `talk_conflict` and `control_state`. Publish contact snapshots on knowledge changes and index pending reservations if profiling confirms history scans dominate. Compare contact privacy, event traces and UI latency before and after each change.
- **T-08 • Gradual modularization.** Keep the defensive eligibility check in `lean`. Add transition guards and invalid-state tests to `NpcState.begin` and `complete` before expanding NPC behavior. Extract corner occupancy and picking into separate, tested components one responsibility at a time. Keep scheduler ownership in the session and camera input in presentation.
- **CU-006 • Fractured Trust.** This is the working mission context for the future fictional scenario, peaceful outcome, departure and report. Scope and narrative remain for the owner to decide. CU-005CR introduces no mission systems.
