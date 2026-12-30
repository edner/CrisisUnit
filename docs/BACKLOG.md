# Backlog and acceptance

**[Integrated on development](PROJECT_STATUS.md#cu-006c-consolidation)** through CU-006C and CU-006CR. Independent revalidation returned GO for CU6C-01 through CU6C-03. [CU-006D](reviews/CU-006D_TECHNICAL_REPORT.md) addresses CU6C-04, CU6C-05, CU6C-07 and DES-04 pending independent review. CU6C-06 stays with CU-006E. The [Art Bible](design/ART_BIBLE.md) and design references are available.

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
| CU-005C | Prototype | [Contextual cover](decisions/0008-context-cover.md) | Pick a wall alone or as a group, preview placements without changing poses, share a corner with one Stand and one Low even on separate arrivals, switch idle postures immediately, reject invalid batches, tap Observe or hold Peek until release, preserve ghosts, reservations and deterministic replay. Verify [input and layouts](TESTING.md#cu-005c-cover). Door interaction follows in CU-006B |
| CU-005CR | P0 | [Contextual Cover Reliability](decisions/0008-context-cover.md) | Maintain one occupant per corner height across independent starts, interruptions and exits. Commit pose and occupancy together. Verify custom map rendering, hits, perception and routing, focus loss, a stationary preview and posture availability with [regressions](TESTING.md#cu-005cr-contextual-cover-reliability) |
| CU-006A | P0 | [Negociação e comportamento dinâmico](decisions/0009-mission-clock-and-negotiation.md) | Mission advances with empty queues. Planning freezes all time. GO, Resume and Reset are explicit. Seeded movement, memory, local Talk and independent negotiations coexist. Validate privacy, partial and adverse outcomes, replays and three layouts. |
| CU-006B | P0 | [Residência, portas e múltiplos pavimentos](reviews/CU-006B_TECHNICAL_REPORT.md) | Both floors share consistent sight and routing rules. Hidden occupants stay private. The lab remains playable. See [acceptance and evidence](#cu-006b-acceptance). |
| CU-006BR | P0 | [Residence Reliability](reviews/CU-006BR_TECHNICAL_REPORT.md) | Use both panels at three window sizes. Respect each walker's private floor and reject mixed-floor Face atomically in Live and Planning. |
| CU-006C | P0 | Assistência médica e evacuação · [Integrated #17](https://github.com/edner/CrisisUnit/pull/17) | Verify [A–L](reviews/CU-006C_TECHNICAL_REPORT.md#cenários-a-a-l) including separate medical and evacuation states, one dispatch, exclusive contact orders, privacy, pause, reset and deterministic replays in both modes. |
| CU-006CR | P0 | Medical & Evacuation Reliability · [Integrated #18](https://github.com/edner/CrisisUnit/pull/18) | Reproduce CU6C-01–03 on the original #17 head `e8ac9b6`. Match preview and submission for occupied or blocked exits. Keep pending dialogue neutral for the entire attempt. Reject unreachable care edits atomically. Keep [regressions](TESTING.md#cu-006cr) passing. |
| CU-006D | P0 | Objetivos, consequências e avaliação | [In review](reviews/CU-006D_TECHNICAL_REPORT.md). Verify separate protection and handoff, public evidence and dependencies, all six endings, severity ceilings, frozen report, Reset, deterministic replays and DES-04 at three sizes. |
| CU-006E | P0 | [Integração e playtest de Fractured Trust](missions/001_FRACTURED_TRUST.md) | Depends on CU-006D and CU6C-04–06. Finish [DES-01](design/FRACTURED_TRUST_LEVEL_DESIGN.md) with exterior staging, garage accesses, social space and distinct upper rooms. Play from briefing through report, reset and replay the scenario. Record human playtest findings and regressions. |
| CU-007 | P0 | UX and visual pass | Original greybox upgraded; three human playtests; prioritize readability and controls. Evaluate a collapsible command history that preserves order IDs and events |
| CU-008 | P0 | Distribution | Build on macOS/Windows using 4.8 templates; verify clean launch, record test hardware/issues |
| CU-009 | P1 | RTS/FPS handoff | Check lane ownership, transfer exclusive control of one actor, let the others continue and reconcile the position and queue on return |
| CU-010 | P1 | Abstract recon equipment | Configurable camera/drone sensor and observation record; resource and visibility tests |
| CU-011 | P1 | Equipment/style variety | Distinct abstract effects and trade-offs; no real procedural replication |
| CU-012 | P2 | Campaign/editor | Deferred until vertical slice validated |

## CU-006CR follow-up

Agreed design scope after [independent review](reviews/CU-006C_TECHNICAL_REVIEW.md). CU-006D implements 04, 05 and 07 for review. CU6C-06 remains pending.

| ID | Dependencies and timing | Acceptance |
|---|---|---|
| CU6C-04 | CU-006D/E after CU-006CR, with door reservations from ADR 0010 | Cancel an escort in a doorway, withdraw the agent and attempt Close. Keep the person recoverable and the doorway physically consistent. Base refusals on public occupancy only. Compare twins with different hidden positions, including cancellation and reopening. |
| CU6C-05 | CU-006D outcomes and CU-006E integration, after CU-006CR | Distinguish safe arrival of a cooperative healthy civilian from medical handoff of an assisted casualty. Use public role, condition and cooperation for eligibility, with domain validation at execution. Verify safe arrival without requesting, reserving or consuming medical support even while it is assigned elsewhere. Require assistance and a support assignment for injured people. Reject unknown, uncooperative or ineligible cases without disclosing private facts. Test shared markers, interruption and separate outcome counts. |
| CU6C-06 | R-05, CU6C-04/05 and DES-01 before CU-006E playtest | Describe stair connections, landing points, labels and furniture type/placement in layout data. Move landings and reorder furniture in fixtures to verify navigation and rendering. For a segmented escort, reserve contact and destination landing across an abstract stair transfer. Commit both floors, poses and knowledge together. On refusal or cancellation leave both actors on one floor with consistent reservations. Verify contention, retry, reset and equal replay traces. |
| CU6C-07 | Extend R-06 after revalidation and before CU-006D expansion | Extract cover coordination from LabSession and HUD coordination from CommandLab incrementally, in separate reviewed changes. Preserve public APIs, input, transaction ordering, privacy and replay traces. Repeat the full runners at each step. |

## CU-006BR follow-up

[Independent findings](reviews/CU-006B_TECHNICAL_REVIEW.md) after the three required corrections. CU-006C delivered the structural part of R-05. DES-01 validation remains open. The other four findings remain deferred. Priorities indicate proposed scheduling, subject to owner review.

| ID | Priority | Dependency and timing | Acceptance |
|---|---|---|---|
| R-04 | P1 | Door completion and scheduler transition ordering under ADR 0010, after CU-006BR | Fail an active Inspect at the instant Close commits. Eliminate the remaining 1/60 s delay without publishing a new sighting or changing other queues. |
| R-05 | P1 | CU-006C · [structural work](../game/tests/test_scenario.gd) integrated | Instance bounds, asymmetric door descriptors, initial positions and evacuation zones. Preserve the original lab. Verify the authored floor plan in CU-006E. |
| R-06 | P1 | Implemented in CU6C-07 for review | Extract cover state and residence input handling incrementally from LabSession and CommandLab. Keep replay traces and HUD behavior stable. |
| R-07 | P2 | DES-03 and a decision on future openings, lane ownership and landing reservations, evaluate in CU-007 | Assess chained Approach → Open → Inspect, Open → Move and group stair transfers with cancellation and atomic rejection tests. |
| R-08 | P2 | R-05 and representative DES-01 geometry, profile in CU-007 | Measure full board rebuilds first. If warranted, update only affected cells and occluders and compare routing and sight against a full rebuild. |

[Gemini’s DES-01 through DES-14 proposals](reviews/CU-006B_GAME_DESIGN_REVIEW.md) from [#15](https://github.com/edner/CrisisUnit/pull/15) remain references for future releases. The current overlay stays in place pending DES-02.

## CU-006B acceptance

**Integrated in [#14](https://github.com/edner/CrisisUnit/pull/14)** after [#16](https://github.com/edner/CrisisUnit/pull/16) resolved R-01 through R-03. Independent revalidation returned GO. The [report](reviews/CU-006B_TECHNICAL_REPORT.md) records the tested revision, controls, limitations and screenshots.

| Acceptance criterion | Evidence | Result |
|---|---|---|
| Open and close all six doors from the accessible side. Change navigation and sight together only on completion. Protect occupied openings and crossing routes. | [Domain tests](../game/tests/test_residence.gd) · `_openings`, `_clearance` | Pass |
| Inspect without crossing. Cancel or close during observation, preserve the last sighting and reacquire the same ID. A delayed inspection must recheck the door. | `_interruptions`, `_delayed_inspection` | Pass |
| Keep floors independent. Reject occupied or reserved landings. Pause, cancel, retry and descend without an early floor change. | `_landings` | Pass |
| Hide unknown occupants and prevent cross-floor Talk. Keep negotiation running alongside orders. Reproduce the same history across four frame steps and reset both floors. | `_run_house` | Pass |
| Keep the original lab playable. Switch scenes and views without revealing hidden people, moving agents or discarding an active plan. Check all three window sizes. | [Viewport tests](../game/tests/test_residence_hud.gd) and [regression runs](TESTING.md#cu-006b) | Pass |
| Use floor and door controls during calls at all three resolutions. Move the NPC using its own floor and reject mixed-floor Face atomically in both modes. | [CU-006BR regressions](TESTING.md#cu-006br) · `_house_line`, `_walker_floors`, `_split_face` | Pass |

Human trackpad testing and Windows export validation are still pending.

## Follow-up from CU-005CR

- **T-06** · [Measured in CU-006A](reviews/CU-006A_TECHNICAL_REPORT.md). Pending Talk reservations are indexed and control checks visit pending lanes. Revisit snapshot allocation with a larger cast if frame profiling warrants it.
- **T-08** · NPC transition guards and invalid-state tests implemented. The defensive lean check remains. Independent corner occupancy and picking extractions remain deferred.
- **Playtest** · Check the residence and stair controls with a trackpad. Final HUD styling and accessibility remain in CU-007.
