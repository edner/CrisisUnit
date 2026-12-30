# Changelog

## Unreleased — CU-006D · Mission outcomes

- Separated cover, HUD and residence coordination. Interrupted escorts preserve public doorway occupancy.
- Added healthy civilian protection alongside medical evacuation in a controlled House exercise.
- Added evidence-based objectives, independent histories, six outcomes, a weighted evaluation and a frozen report. See [ADR 0012](docs/decisions/0012-mission-outcomes.md) and the [technical report](docs/reviews/CU-006D_TECHNICAL_REPORT.md).

## Unreleased — CU-006C consolidation • 2026-12-30

- Merged [#18](https://github.com/edner/CrisisUnit/pull/18) into the medical feature at `9e0da89`, then [#17](https://github.com/edner/CrisisUnit/pull/17) into `develop/holiday-foundation` at `44899f5` after independent GO and owner approval.
- Verified the [integrated build](docs/PROJECT_STATUS.md#cu-006c-consolidation) against the reviewed tree. Both headless runs passed 30 suites and two scene smokes. [CU6C-04 through CU6C-07](docs/BACKLOG.md#cu-006cr-follow-up) remain open.

## Unreleased — CU-006CR • 2026-12-30

- House checks reachable evacuation areas against public occupancy, reservations and route conflicts. Escort previews and submissions choose the same shortest valid alternative.
- House shows “Calling…” during Talk and keeps unconfirmed conditions private through the full response interval. A terminal contact cannot answer or animate a reply.
- Replanning rejects moves that put local care out of reach or behind an obstruction. Rejected batches preserve the original orders, links, reservations and history.
- Added a [regression suite](game/tests/test_medical_reliability.gd) and a graphical checkpoint for pending dialogue. See the [before and after results](docs/reviews/CU-006CR_TECHNICAL_REPORT.md).

## Unreleased — CU-006C • 2026-12-30

- House now supports independent private NPC conditions, one external support request and four local orders. Use Care or K to inspect confirmed information and act while negotiation continues.
- Added configurable residence bounds, floor geometry, DoorSpec descriptors, initial positions and handoff areas. The original lab remains the starting scene.
- Added five suites and four graphical checkpoints per resolution. [Technical report](docs/reviews/CU-006C_TECHNICAL_REPORT.md) and [ADR 0011](docs/decisions/0011-assistance-and-evacuation.md) cover replay, privacy and limits.

## Unreleased — CU-006BR • 2026-12-30

- Integrated CU-006A through [#13](https://github.com/edner/CrisisUnit/pull/13) into `develop/holiday-foundation` at `38aa449`, retaining the approved history.
- In House, use Ground, Upper and the door controls while negotiating. The panel keeps the timeline clear.
- Mobile NPCs now use the obstacles on their own floor. Live and Planning reject a mixed-floor Face command for the entire selection.
- Added [regressions and captures](docs/reviews/CU-006BR_TECHNICAL_REPORT.md) and archived the [independent review](docs/reviews/CU-006B_TECHNICAL_REVIEW.md).

## Unreleased — CU-006B • 2026-12-30

- [PR #14](https://github.com/edner/CrisisUnit/pull/14) adds **House** alongside the command lab. Switch floors, coordinate four agents and open, inspect or close six doors. Stair transfers reserve the landing and preserve the original floor until completion.
- The team remembers the floor of each sighting. A closed door blocks both movement and sight. Changing the view reveals no occupants.
- This review builds on CU-006A in [PR #13](https://github.com/edner/CrisisUnit/pull/13). See the [technical report and captures](docs/reviews/CU-006B_TECHNICAL_REPORT.md) and [acceptance checks](docs/BACKLOG.md#cu-006b-acceptance).

## Unreleased — Development consolidation • 2026-12-29

- Integrated [#12](https://github.com/edner/CrisisUnit/pull/12), [#11](https://github.com/edner/CrisisUnit/pull/11), [#10](https://github.com/edner/CrisisUnit/pull/10) and [#3](https://github.com/edner/CrisisUnit/pull/3) in order on `develop/holiday-foundation`. Merge [`1d2836e`](https://github.com/edner/CrisisUnit/commit/1d2836e6baf3f1540fc083aeb77d45447af8043e) retains the complete tree reviewed at `f208c0d`, including the independent reports and audit suites.
- **CU-005CR.** A corner admits one standing and one low agent. A delayed, cancelled or failed partner cannot free a height by reservation alone. Conflicting arrivals stop at the last safe pose. Leaving the corner frees the height on actual movement.
- Committed poses and visual interpolation are separate. Cancelling during settlement preserves the reached stance on a corner or straight wall. Picking, rendering, perception and navigation share the same session geometry.
- Losing focus on press ends Peek immediately. Cancelling a reservation refreshes the stationary preview. Stance controls reflect availability during movement, pause and Peek.
- Added the [cover reliability suite](docs/TESTING.md#cu-005cr-contextual-cover-reliability) to both runners. See the [development baseline](docs/PROJECT_STATUS.md#development-baseline) for test results and remaining checks.

## Prototype — CU-005C
- Opening Cover leaves agents in their current poses. Numbered markers and an arrival summary show the proposed formation.
- At a corner in Live, tap Peek or O for a timed observation, or hold until release. Planning keeps its timed Observe.
- A standing and a crouched agent can share one corner, together or on separate orders. Two individually selectable labels share one logical destination.
- Shift + Z changes idle postures immediately or swaps the preview during Cover. Y changes the group formation.
- Added Cover in both modes with a numbered position preview, standing and low poses, and two group layouts.
- Added temporary corner observation, return to cover and a directional wall check for simulated events.
- Added domain and viewport regressions for interrupted observation, group placement, wall changes and the command panel.

## Unreleased — CU-005R
- Agents follow route bends and retain their heading. Face turns an agent or group in place in Live or Planning.
- Frontal and peripheral sight replace the indoor distance limit. Walls still block detection. Observe and Talk require personal frontal sight.
- Added direction markers, contact source hints and replay and viewport tests for the reported A2/C1 sightline.

## Unreleased — CU-005
- Added shared automatic detection, Observe identification and persistent last-seen silhouettes. A new sighting restores the same public contact.
- Added seeded civilian and suspect responses, exclusive Talk orders in both modes and a contact inspector.
- Added headless and graphical coverage for visibility, privacy, dialogue, replay and input.

## Unreleased — CU-004L and CU-004R2

- Tab switches between Live Command and Tactical Planning. Free agents can move or redirect while committed orders stay protected. Returning to Live preserves a paused plan until explicit confirmation.
- Keyboard targets resist pointer jitter. The HUD shows next-order modifiers and link conflicts, separates removed orders from the queue and distinguishes inspection from selection.

## Unreleased — CU-004R
- Enabled paused cross-lane link edits, queue changes, removal without cascading and retargeting of pending moves. Added Unsync for pending shared starts.
- Added keyboard and pointer regression coverage, three simulated layout sizes and an optional desktop screenshot runner.

## Unreleased — CU-004
- Added a scrollable lane per agent, an order inspector, progress indicators and wait, failure and cancellation reasons.
- Added keyboard and pointer controls for cross-agent links, delays, gates and selective cancellation. Paused waiting orders support timing edits.
- Added HUD regression tests and checked the camera and layout at three window sizes.

## Unreleased — CU-003R
- Made listener-driven conditions settle at the same simulation instant and sampled movement before execution checks. Notifications now expose completed cascades and consistent routes.
- Started condition deadlines at group readiness and kept them through signal oscillations.
- Added atomic edits of drafts and paused waiting orders. Revised routes and FIFO edges preserve active movement, explicit links and prior history.
- Protected B/J from skipped group moves. Added the independent audit, reentrant Reset and paused replanning to the regular test run.

## Unreleased — CU-003
- Added typed commands, independent actor queues, saved subgroups, multiple dependencies and synchronized starts.
- Added conditional waits, timeouts, selective cancellation, failure propagation and a simulation event log.
- Integrated interrupted moves with navigation and added graph, world and viewport regression coverage.

## Unreleased — CU-002
- Added isometric pan and zoom, individual and group selection, and visual route planning in the command lab.
- Scheduled moves follow the preview around static obstacles. Blocked group orders leave the queue unchanged.
- Added world and viewport tests. Follow-up GO runs only new orders.

## v0.0.1 — foundation
- Added Godot 4.8 command lab and deterministic scheduler tests.
- Added original design, 30-day plan, backlog, architecture and cross-agent collaboration guidelines.
- Kept original README and mockups intact in repository base.
