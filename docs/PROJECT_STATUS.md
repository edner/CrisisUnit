# Shared status — 2026-12-30

## CU-006D — Mission Objectives, Consequences & Evaluation

**Ready for independent review.** Branch `feature/cu-006d-mission-outcomes` from `f04244e` on `develop/holiday-foundation`. Verified #18 and #17 with the reviewed tree. [Technical report](reviews/CU-006D_TECHNICAL_REPORT.md) · [ADR 0012](decisions/0012-mission-outcomes.md) · [Testing](TESTING.md#cu-006d).

**Implementation.** `8e07832` and `1d92d03` extract cover, HUD and residence coordination. `6c0e807` updates care, public knowledge, interrupted doorway checks and markers. `cc97d28` adds game/scripts/mission, clock and scheduler closure, crisis events and the House exercise. `489b6e6` adds the tracker and debrief in presentation, controller wiring, both runner updates and final test coverage. The three new suites are test_protection, test_mission and test_mission_hud.

**Results.** Godot 4.8 Stable Standard on macOS. Base 30/30. Each extraction passed 30 headless and 30 graphical runs, with 135 identical frames between extractions. Final worktree and clean game archive passed 33/33 headless suites, prior replays, 400 seeds × four steps with zero violations, the seven-step outcome replay and both ten-frame launches. Desktop 33/33, 147 dimensions verified, six stable pointer placements.

**Limits and next task.** Provisional scoring and controlled roles on the current map. Escorts stay on one floor. Human trackpad testing, Windows and export remain pending. Await independent review before integration. CU-006E has not started. The entries below preserve previous milestones.

## CU-006C consolidation

**Integrated on `develop/holiday-foundation` with owner approval.** The owner reported an independent **GO** from ChatGPT for `45dff177` after reproducing and verifying the fixes for 31 regression assertions and nine HUD failures. The revalidation passed 30 suites, the 400-seed audit, replays and both smokes. This closes CU6C-01 through CU6C-03 from the [original conditional review](reviews/CU-006C_TECHNICAL_REVIEW.md). [Correction report and screenshots](reviews/CU-006CR_TECHNICAL_REPORT.md) · [Reproduction](TESTING.md#cu-006cr).

| PR | Destination | Parents in order | Merge |
|---|---|---|---|
| [#18](https://github.com/edner/CrisisUnit/pull/18) · CU-006CR | `feature/cu-006c-medical-evacuation` | `e8ac9b6` + `45dff177` | [`9e0da89`](https://github.com/edner/CrisisUnit/commit/9e0da896221c1875d8c555ef77a08a9d6c00b6f6) |
| [#17](https://github.com/edner/CrisisUnit/pull/17) · CU-006C | `develop/holiday-foundation` | `de8068a` + `9e0da89` | [`44899f5`](https://github.com/edner/CrisisUnit/commit/44899f5ff2197dc95e79966594b1e6d4e62cddf0) |

**Integration checks.** Both merge trees match `45dff177` exactly. On Godot 4.8 Standard for macOS, `run_headless.sh` passed before and after merging #17. Both runs covered import, 30/30 suites, 400 seeds × four steps with identical traces and zero violations, replays and both ten-frame smokes. On `9e0da89`, `run_hud_review.sh` passed 30/30 graphical runs with 135 verified frame dimensions across three resolutions. The consolidation update changes only this file, ROADMAP, BACKLOG and CHANGELOG. The game and the full review archive remain unchanged.

**Graphical checks.** Two earlier runs stopped on four Planning HUD and five Live HUD assertions. Both captures showed extra Observe orders. Adding that input in temporary probes on the pre-feature baseline `de8068a` reproduced the same assertion failures. With the original scripts, the base and #17 passed three paired Planning HUD runs and one paired Live HUD run with byte-identical comparison frames. The source of the extra input was not established. No production code or test was changed.

**Next.** [CU6C-04 through CU6C-07](BACKLOG.md#cu-006cr-follow-up) remain open. Plan incremental modularization under CU6C-07 before expanding CU-006D. CU-006D has not started.

## CU-006CR — Medical & Evacuation Reliability

**Implementation in `fabe127`.** Under `game/scripts/`, `world/lab_session.gd` and `world/medical_orders.gd` validate alternative exits and projected care origins. `world/npc_state.gd`, `crisis/lab_crisis.gd`, `world/team_knowledge.gd`, `command_lab.gd` and `presentation/contact_panel.gd` keep pending House dialogue neutral. Under `game/tests/`, both runners include the new checks in `test_medical_reliability.gd` and `test_medical_hud.gd`.

**Verification.** Base 29/29, then 31 failing assertions with the added regression suite. Patch 30/30 in the worktree and a clean archive, including 400 seeds × four steps, matching replays and both smokes. Graphical runs 30/30 with 135 verified frame dimensions. Only the archived review contributes whitespace warnings to the full branch comparison.

## CU-006C — Medical Assistance & Evacuation

**Original delivery.** Branch `feature/cu-006c-medical-evacuation` started from `de8068a` after verification of #13, #14, #15 and #16. [Technical report](reviews/CU-006C_TECHNICAL_REPORT.md) · [ADR 0011](decisions/0011-assistance-and-evacuation.md) · [Test protocol](TESTING.md#cu-006c).

**Changes.** `854e8b4` introduces instance bounds, configurable spawns, floor geometry, DoorSpec and evacuation areas in the world and presentation scripts. `26101da` adds private condition, care state, support and residence exercise modules under `game/scripts/crisis/`, a medical order adapter, NPC and TeamKnowledge integration under `world/`, a Care panel, controller and marker changes, five suites and both runner updates. Use House and K. Assessment, assistance, escorted arrival and evacuation require separate local orders. External support and negotiation advance independently on MissionClock.

**Validation.** Godot 4.8 Stable Standard on macOS. Base 24/24. Implementation 29/29 in the worktree and a clean archive, import and both ten-frame smokes. Zero violations and matching traces across 400 seeds × four steps. Passed 70 cover cases, 96 crisis runs, four residence steps and eight care steps. All 30 graphical runs passed, with 132 verified image dimensions and six stable pointer placements. Four examples are in `docs/screenshots/cu-006c-*.png`.

**Limits.** Same-floor escorts, one pending local action per person and one support team. The panels still cover parts of the map. Human trackpad testing, export and Windows validation remain pending. Full DES-01 remains for CU-006E. Entries below describe earlier revisions.

## CU-006 consolidation

**Integrated on `develop/holiday-foundation`.** The owner reported an independent GO for CU-006BR after reproducing R-01 through R-03 on the original version and verifying the corrections with all 24 suites. The [original review](reviews/CU-006B_TECHNICAL_REVIEW.md) and [correction report](reviews/CU-006BR_TECHNICAL_REPORT.md) preserve the evidence at each stage.

| PR | Delivery | Destination | Parents in order | Merge |
|---|---|---|---|---|
| [#13](https://github.com/edner/CrisisUnit/pull/13) | CU-006A | `develop/holiday-foundation` | `4faec85` + `e2d068f` | [`38aa449`](https://github.com/edner/CrisisUnit/commit/38aa449932bac002c5838ba8dc94071fbacffccc) |
| [#16](https://github.com/edner/CrisisUnit/pull/16) | CU-006BR | `feature/cu-006b-residence` | `050429d` + `295e5ef` | [`1aa121e`](https://github.com/edner/CrisisUnit/commit/1aa121e37f5969ee467cad8440bc1730508da750) |
| [#14](https://github.com/edner/CrisisUnit/pull/14) | CU-006B + CU-006BR | `develop/holiday-foundation` | `38aa449` + `1aa121e` | [`ed24276`](https://github.com/edner/CrisisUnit/commit/ed242769e013f75a301555ab1a419edb8071883d) |
| [#15](https://github.com/edner/CrisisUnit/pull/15) | Art Bible and design | `develop/holiday-foundation` | `ed24276` + `77ea139` | [`331ad6b`](https://github.com/edner/CrisisUnit/commit/331ad6bdc313b6a6222ada6608f2cde95728bceb) |

Both #14 and #15 were retargeted to development. The full trees of #16 and #14 match `295e5ef`. The [Art Bible v0.1](design/ART_BIBLE.md), [design review](reviews/CU-006B_GAME_DESIGN_REVIEW.md) and supporting material added exactly six Markdown files, eight PNGs and two SVGs under `docs/`. The game tree remains `7712bd8573ba680e4c33d6926e58779e3c8a3ccc`.

**Integration checks.** On macOS with Godot 4.8 Standard, clean archives of `1aa121e` before #14 and `331ad6b` after #15 passed import, all 24 [headless suites](TESTING.md#cu-006br) and ten-frame launches of both scenes. Both runs covered 400 seeds at four steps with identical traces and zero violations, 70 cover runs, 96 crisis runs and the four-step residence replay. Before #14, all 27 graphical runs passed. All 120 images matched their window sizes. The negotiation panel cleared the residence bar at 1152×720, 1920×1080 and 2560×1080.

**Pending.** [R-04 through R-08](BACKLOG.md#cu-006br-follow-up), human trackpad testing and Windows export validation remain open. The panel can still cover part of the map. DES-01 through DES-14 remain proposals. The next planned milestone is CU-006C, pending a separate start decision. No CU-006C work has begun.

## CU-006BR — Residence Reliability

[PR #13](https://github.com/edner/CrisisUnit/pull/13) merged into `develop/holiday-foundation` at [38aa449](https://github.com/edner/CrisisUnit/commit/38aa449932bac002c5838ba8dc94071fbacffccc) with both parents and the full approved tree of `e2d068f`. The entries below describe the earlier review state.

**Integrated through #16 and #14.** The correction started at `050429d`. Tests in `1844b27` reproduce R-01–R-03 from [Claude’s independent review](reviews/CU-006B_TECHNICAL_REVIEW.md). Fixes in `b446635` keep the toolbar usable during calls, select the walker’s own board privately and reject mixed-floor Face before submission. Under `game/scripts/`, changes cover `command_lab.gd`, `presentation/negotiation_panel.gd`, `crisis/lab_crisis.gd` and `world/lab_session.gd`. Both residence suites and `run_hud_review.sh` include the new checks and capture.

**Evidence.** [Before and after](reviews/CU-006BR_TECHNICAL_REPORT.md) and [validation](TESTING.md#cu-006br) cover 24 passing suites in the worktree and clean archive, two smoke launches, 400 seeds × four steps, 96 crisis runs, multi-floor replays and 27 graphical runs. No toolbar intersection at any of the three window sizes.

## CU-006B — Residence, doors and multiple floors

**Integrated in [PR #14](https://github.com/edner/CrisisUnit/pull/14)** with the CU-006BR corrections after CU-006A landed in development.

**Revisions.** [Implementation 761c063](https://github.com/edner/CrisisUnit/commit/761c0634a5e3c3c0dabd600f7a2579fb884b17ab) and [evidence aa7ebdb](https://github.com/edner/CrisisUnit/commit/aa7ebdb762e564474700d61380a6c1e9d9f8e9e7) share game tree `dcc608f5823193e8e796b6d2ed9aa099ca9fd5df`. The publication update changes documentation only.

**Scope and files.** Start the original lab and choose **House**. The new `game/scenes/residence.tscn` shares the command controller. Under `game/scripts`, `world/residence.gd` owns both boards, six openings, inspections and transfers. The session, order edits, NPC state, crisis path and team reports track the actor’s floor. The residence bar and view, camera, HUD, world, overlay and order text project one floor at a time. [ADR 0010](decisions/0010-residence.md) records the decision. See the [technical report](reviews/CU-006B_TECHNICAL_REPORT.md) for controls and four captures.

**Verification.** Both [test runners](TESTING.md#cu-006b) passed again on a clean archive of `aa7ebdb` on macOS with Godot 4.8 Standard. Import, 24 headless suites and ten-frame launches of both scenes passed. The scheduler reproduced identical traces across four steps for 400 seeds with zero violations. All 27 graphical runs passed. All 117 PNG dimensions matched the three window sizes. See the [acceptance matrix](BACKLOG.md#cu-006b-acceptance).

**Limits and next task.** Fixed furnishings are public. The exercise uses placeholder occupants. Wait for Open before planning a crossing. A stair transfer ends one agent’s lane and reserves the destination landing. Human trackpad testing and Windows export remain pending. CU-006C is planned and has not started.

## Earlier milestones

## CU-006A — Crisis simulation, negotiation and dynamic NPC behavior

**Integrated in [PR #13](https://github.com/edner/CrisisUnit/pull/13)** from `feature/cu-006a-crisis-simulation` into `develop/holiday-foundation`. Original baseline verified at `4faec8563a206222a208c7bff3530a9998de5880`. Implementation [460e4f4](https://github.com/edner/CrisisUnit/commit/460e4f42f0a46460c133e2f3c5e5418651cba231) has game tree `ccb7f0e211c898b11808227d3809f4aed6c19ded`.

**Behavior and files.** Under game/scripts, command_plan and the new crisis/ modules drive global time, an autonomous walker and a seeded external line. The world adapter, NPC state and team knowledge preserve local Talk and last sightings. The controller, lab HUD, contact panel and negotiation panel expose [GO without orders and Negotiate](HUD_SPECIFICATION.md#cu-006a-external-line). [ADR 0009](decisions/0009-mission-clock-and-negotiation.md) records ownership. The [mission brief](missions/001_FRACTURED_TRUST.md), design, AI, architecture, controls, roadmap and backlog separate the lab exercise from CU-006B–E.

**Evidence.** Both test runners include the new crisis viewport suite. The headless runner also includes the domain suite. The audit folder adds a contact profiler. Import, 22 suites, 400 seeds × four scheduler steps, 96 crisis replays and ten-frame smoke passed in the worktree and a clean archive. All 24 graphical runs passed. The [technical report](reviews/CU-006A_TECHNICAL_REPORT.md) links the screenshots and describes T-06 timings, T-08 guards and failed checks corrected during development.

**Limits and next task.** One moving civilian, one independent exercise voice, one floor and a provisional overlay. No human trackpad playtest, Windows validation or export. CU-006B added the separate two-floor residence. The following baseline entries describe earlier commits.

## Development baseline

**Consolidated on `develop/holiday-foundation`.** Merge `1d2836e6baf3f1540fc083aeb77d45447af8043e` brings the command graph, planning HUD, Live Command, perception, facing and contextual cover through CU-005CR into the development branch. The owner confirmed independent revalidation at `f208c0d858896f5055b4a3da7dbcd9f6e5efbcd5` and resolution of T-01, T-02 and T-03.

| PR | Source | Destination | Merge |
|---|---|---|---|
| [#12](https://github.com/edner/CrisisUnit/pull/12) | `feature/cu-005c-context-cover` | `feature/cu-005r-agent-facing` | [`33204aa`](https://github.com/edner/CrisisUnit/commit/33204aa46960f1864a6c45e335663f6ab714c39e) |
| [#11](https://github.com/edner/CrisisUnit/pull/11) | `feature/cu-005r-agent-facing` | `feature/cu-005-observation-npcs` | [`ac03040`](https://github.com/edner/CrisisUnit/commit/ac030407b00063c1a152a022ed0ebe4a33b9eeca) |
| [#10](https://github.com/edner/CrisisUnit/pull/10) | `feature/cu-005-observation-npcs` | `feature/cu-003-command-graph` | [`0bf02d4`](https://github.com/edner/CrisisUnit/commit/0bf02d4c3674df15422b40d68b50020903cba785) |
| [#3](https://github.com/edner/CrisisUnit/pull/3) | `feature/cu-003-command-graph` | `develop/holiday-foundation` | [`1d2836e`](https://github.com/edner/CrisisUnit/commit/1d2836e6baf3f1540fc083aeb77d45447af8043e) |

Each destination was an ancestor of its incoming head. All four merges retained both parents without conflicts and produced the same full tree as `f208c0d` (`06f374e15f0a304f0a3f411f26c93fafb029db32`). This preserves the published reviews, tests, audit scripts, README and artwork. The follow-up documentation covers this status, [test evidence](TESTING.md#development-integration), [changelog](../CHANGELOG.md) and [roadmap](../ROADMAP.md).

**Verification on develop.** Import, 20 headless suites, the ten-frame launch and 21 graphical suite runs passed. The scheduler produced identical traces for 400 seeds at four step sizes with zero violations. All 70 paired cover replays passed.

**At consolidation.** The lab had one level and stationary NPCs. T-06 and T-08 were recorded as [follow-ups](BACKLOG.md#follow-up-from-cu-005cr). Human trackpad testing and Windows export validation were pending.

## CU-005CR — Contextual Cover Reliability

**Integrated through [PR #12](https://github.com/edner/CrisisUnit/pull/12).** The [independent review by Claude](reviews/CU-005C_TECHNICAL_REVIEW.md) records a CONDITIONAL GO on `3d7149015b04d3217d52efed10726c609842ad3b`, before these fixes. The branch retains that history followed by `044c3da` (implementation and regression tests) and `ee52c75` (documentation). The review and refreshed screenshots are documentation only. The validated `game/` tree is `1d5e80f556a42b098d15ebe147c881e386b01d79`.

**Behavior.** Pair checks the height actually occupied before entry. A delayed or interrupted partner cannot promise a free place. A conflicting approach stops at the last safe sample. A queued or interrupted exit keeps the height until actual movement. Corner and straight-wall arrivals commit posture together with position. Protection still requires 0.25 s of settlement. Render samples cannot change occupancy or perception. The camera, meshes, sight and navigation share the session map. Focus loss at press time retracts Peek, cancellation refreshes the preview under a stationary pointer and the stance button follows actual availability. See [ADR 0008](decisions/0008-context-cover.md) and [ADR 0002](decisions/0002-lab-navigation.md).

**Files.** Under `game/scripts/`, the change covers `world/lab_session.gd`, `world/lab_map.gd`, `world/move_route.gd`, `command_plan.gd`, `command_lab.gd` and presentation scripts for the camera, world, overlay, HUD and timeline. Both runners in `game/tests/` include `test_cover_reliability.gd`. [Testing](TESTING.md#cu-005cr-contextual-cover-reliability) records the seven initial failures, their corrected results and additional cases. The temporary independent cover script was unavailable. The 19 pre-existing suites and published audit scripts are unchanged.

**Automation.** Godot 4.8.stable.official.6b1d9928d Standard on macOS, Apple M4. `sh game/tests/run_headless.sh` passed import, all 20 suites and the ten-frame startup both in the worktree and in a clean archive of `044c3da`. The 400-seed replay at four steps produced identical event traces and zero violations. Pair replay passed 70 combinations of initial height, interruption and frame size. No engine errors or warnings in the final logs.

**Graphical checks.** `sh game/tests/run_hud_review.sh` passed seven suites at each of 1152×720, 1920×1080 and 2560×1080 with Compatibility. All six native pointer placements were stable. Verified dimensions for 93 PNGs and inspected the 21 Cover frames. Checked preview labels, shared silhouettes, paused and held Peek, and disabled posture controls. The final 21 cover frames matched the inspected images byte for byte.

**Limits and next action.** Human trackpad playtesting, timing and label readability remain pending. Replacing the single-level board can invalidate an entire route, even if a shorter path becomes available. T-06 performance profiling and T-08 incremental modularization are [backlog items](BACKLOG.md#follow-up-from-cu-005cr). Fractured Trust is context only for CU-006.

## CU-005C — Contextual cover prototype

**Prototype history.** The cover prototype grew from CU-005R (`6cf60cb` and `d284bbb`) on `feature/cu-005c-context-cover` and shipped to development with the reliability fixes in [PR #12](https://github.com/edner/CrisisUnit/pull/12). Commit `3b9ca08` adds explicit wall selection, separate solo and team choices, numbered previews and a temporary observation at a corner. See [ADR 0008](decisions/0008-context-cover.md) and [controls](HUD_SPECIFICATION.md#cover).

**Cover and Peek in `34c3b30`.** The [Cover preview](screenshots/cu-005c-cover-preview.png) lists arrival poses without changing any bodies. In Live, the [Peek button or O](screenshots/cu-005c-held-peek.png) starts observation at a corner. Tap for 1.2 s or hold to control the return. At least 1.2 s is required to identify a frontal contact on release. The 0.25 s tap threshold uses the simulation clock. A paused release waits for Resume. The original order references remain valid across selection changes and are discarded on Reset.

**Shared corner.** Commit `c70d471` lets a standing agent [join a crouched member](screenshots/cu-005c-corner-join.png) at the same corner, including separate orders. Select both and press Shift + Z to [swap heights in place](screenshots/cu-005c-corner-swap.png). Shift + Z also switches an idle selection immediately. During a Cover pick it changes the preview. Y selects Pair or Line. The two silhouettes are separated only for display and picking.

**Files.** Under `game/scripts/world/`, `cover_layout.gd`, `lab_map.gd`, `move_route.gd` and `lab_session.gd` handle placement, geometry, route reservations and sampling. `command_lab.gd` and the camera, HUD, overlay and world scripts handle the pick and presentation. `game/tests/test_cover.gd` and `test_cover_hud.gd` join the standard runners. Commit `e23effc` updates the capture helper in `test_planning_hud.gd` and the cover viewport test to check the preview rendered after layout. The held gesture uses `command_plan.gd`, `commands/command_order.gd` and `commands/plan_edit.gd` for release within the original live batch. The session owns the tap and identification rules. `presentation/order_text.gd` and `order_timeline.gd` display Held in place of a countdown. The HUD review runner includes the new frame.

**Verification.** Standard Godot 4.8.stable.official.6b1d9928d on a MacBook Air M4. `sh game/tests/run_headless.sh` passed import, 19 suites and the ten-frame launch, including a clean archive of `34c3b30`. The scheduler audit reported zero violations and identical traces over 400 seeds × four steps. [Cover regressions](TESTING.md#cu-005c-cover) reproduce the previous posture and mouse issues. Six replay steps cover simultaneous release, contact memory and independent execution. Tests also cover key repeat, cancellation, a paused release, a signal callback and simulated loss of focus.

**Graphical review.** `sh game/tests/run_hud_review.sh` passed six suites at 1152×720, 1920×1080 and 2560×1080. Window placement skipped the inside pointer check at 1152×720. A separate graphical run of `test_hud_feedback.gd` at that size confirmed both positions. All six pointer placements were stable across these runs. Captured 93 frames, inspected the 21 cover frames and included seven examples. No engine warnings or errors in the final logs.

**Limits and next action.** Human trackpad playtest of the tap threshold, labels and spacing remains pending. The direct switch requires idle agents and an unpaused simulation. Only Cover can join an occupied corner. A third agent, duplicate height or ordinary Move to the occupied cell is rejected. The lab checks directional protection by geometry, without gunfire or damage. Review the [door inspection proposal](GAME_DESIGN.md#proposta-para-portas) before adding functional doors. CU-006 remains the next scheduled mission milestone.

## CU-005R — Agent facing and indoor sight

**Integrated through [PR #11](https://github.com/edner/CrisisUnit/pull/11).** Branch `feature/cu-005r-agent-facing` starts at `5ac5d24` from [PR #10](https://github.com/edner/CrisisUnit/pull/10). Commit `6cf60cb` implements the [facing decision](decisions/0007-agent-facing.md). In the reported case, A2 can [recover C1](screenshots/cu-005r-a2-c1.png) by turning in place across 5.70 unobstructed units. The lab no longer has a distance cutoff. Walls and heading still matter.

**Implementation.** Under `game/scripts/world/`, `lab_map.gd`, `lab_session.gd`, `move_route.gd` and `team_knowledge.gd` sample headings and distinguish frontal and peripheral sources. `commands/command_order.gd` and `commands/plan_edit.gd` keep fixed Face points across edits. `command_lab.gd` and the presentation scripts for the HUD, contact panel, overlay, world, order text and timeline implement [F or Face](HUD_SPECIFICATION.md#facing). The scheduler and camera are unchanged.

**Automated checks.** Godot 4.8.stable.official.6b1d9928d standard on a MacBook Air M4. The baseline passed 15 suites. `sh game/tests/run_headless.sh` passed import, 17 suites and the ten-frame smoke in both the working tree and a clean archive of the committed game. Zero scheduler violations and identical traces across 400 seeds × four steps. The [new suites](TESTING.md#cu-005r-agent-facing) check the reported sightline, six replay steps, personal vision, group validation, redirects, interruption, pause and input ownership. Contact tests retain the eight-seed replay at five steps.

**Graphical checks.** `sh game/tests/run_hud_review.sh` passed five suites at 1152×720, 1920×1080 and 2560×1080. All six pointer checks were stable. No engine errors in the final runs. Generated 72 frames, inspected the 12 new facing frames and included four examples. The first graphical pass showed a movement hint during Face. The corrected panel and notice both describe turning.

**Limits and next step.** A human trackpad playtest is pending. Check the 120° frontal arc, 30° on each side and 0.4 s manual turn during that playtest. The current lab has fixed NPCs, no sight overlay and no outdoor distance model or specialist units. CU-006 retains mission objectives, departure and reporting.

## CU-005 — Hybrid perception and NPC communication

**Integrated through [PR #10](https://github.com/edner/CrisisUnit/pull/10).** Branch `feature/cu-005-observation-npcs` builds on [PR #9](https://github.com/edner/CrisisUnit/pull/9) integrated at `b370245` and preserves the design commits `2604822` and `a768fcf`. The owner chose automatic detection and reacquisition, with Observe identifying contacts and a frozen last sighting when everyone loses vision. See [ADR 0006](decisions/0006-observation-and-npcs.md), the [scenario](AI_SYSTEM.md) and [HUD controls](HUD_SPECIFICATION.md#contacts).

**Implementation in `56e7ca1`.** Under `game/scripts/world/`, `npc_state.gd`, `team_knowledge.gd`, `lab_map.gd` and `lab_session.gd` handle seeded responses, public contact reports, wall occlusion, sight updates and conversations. `commands/command_order.gd` and `commands/plan_edit.gd` retain public targets through edits. `command_lab.gd` and the presentation scripts for markers, panel, lab HUD, overlay, world, order text and timeline render the same public identity in Live and Planning. The scheduler remains unchanged.

**Automation.** Standard Godot 4.8.stable.official.6b1d9928d, macOS, MacBook Air M4. `sh game/tests/run_headless.sh` passed import, all 15 suites and the ten-frame startup smoke, including a run from an archive of the committed game without editor cache. The 13 earlier suites caught a preview cleanup regression during development. Both failing assertions passed again after removing unstarted, aborted Move previews. The 400-seed scheduler audit reported zero violations and matching events at four step sizes. The [new domain and viewport suites](TESTING.md#cu-005-hybrid-perception) include eight NPC seeds at five step sizes, reset, hidden state, reacquisition and simultaneous interaction checks. No engine errors in the final runs.

**Graphical review.** `sh game/tests/run_hud_review.sh` passed four viewport suites at 1152×720, 1920×1080 and 2560×1080 using Compatibility. All six native pointer placements were stable. Generated 60 PNGs and inspected the 15 new contact frames. The panel fits between Team and the timeline. The ghost, disabled Talk and restored public ID are visible. [Five examples](TESTING.md#cu-004r-visual-review) are included.

**Limits and next step.** A human playtest is pending. The original CU-005 used circular sight within 4.5 units, superseded by CU-005R. NPCs remain fixed and non-blocking. Tests move one NPC while hidden to verify the memory boundary. CU-006 covers mission objectives, departure and reporting. CU-007 retains the timeline follow-up.

## CU-004L — Live Command Mode (integrated)

**Technical review complete for [PR #9](https://github.com/edner/CrisisUnit/pull/9).** The owner authorized [PR #8](https://github.com/edner/CrisisUnit/pull/8), merged into `feature/cu-003-command-graph` at `3eb8106`. Its tree matches the reviewed `2f7497a`. The separate branch `feature/cu-004l-live-command` starts at that merge. Commit `ac4d6c1` implements the following changes.

- `game/scripts/command_lab.gd` and the presentation scripts `lab_hud.gd`, `order_timeline.gd` and `order_text.gd` separate mode from clock state. Tab into Planning pauses immediately. Switching back preserves drafts or pause until explicit GO or Resume. The [HUD guide](HUD_SPECIFICATION.md#interaction-modes) covers clicks, shortcuts and conflict feedback.
- `command_plan.gd`, `commands/command_order.gd`, `commands/plan_edit.gd` and `world/lab_session.gd` share the scheduler, routes, reservations and history between modes. Free agents can act during a plan. Only independent immediate moves can redirect. [ADR 0005](decisions/0005-live-command.md) documents atomic batches and future control ownership.
- `game/tests/test_live_commands.gd` and `test_live_hud.gd` join the regular runners. `test_command_lab.gd` and `test_hud_feedback.gd` explicitly enter Planning for a second round. `test_planning_hud.gd` requests a draw for graphical captures. See [test cases and evidence](TESTING.md#cu-004l-live-commands).

**Automation.** MacBook Air M4, macOS, standard Godot 4.8.stable.official.6b1d9928d, Compatibility. `sh game/tests/run_headless.sh` passed import, 13 suites and the ten-frame startup smoke with no engine errors. The audit replayed 400 seeds at four step sizes with zero violations and matching events. The mixed live and planned replay matched at five step sizes. `sh game/tests/run_hud_review.sh` passed all three viewport suites at 1152×720, 1920×1080 and 2560×1080, producing 45 PNGs. The native pointer was stable inside and outside at each size.

**Capture inspection.** Reviewed the 12 new frames across those sizes. The mode and clock remain distinct, the map retains its framing, live routes and synchronized successors share the existing timeline, and the conflict names the protected agent and order. [Four original frames](TESTING.md#cu-004r-visual-review) are included. Longer histories still scroll.

**Final review.** The owner reported the version working. A separate viewport probe on `35e8a19` exposed a remembered J prerequisite that could fail or be cancelled by a timeout cascade in Live and prevent the next planned submission. Commit `722f94b` fixes the controller in `game/scripts/command_lab.gd` and adds failure, cancellation and successful completion cases in `game/tests/test_live_hud.gd`. [Reproduction and results](TESTING.md#cu-004l-live-commands) cover all three sizes. The 13 suites, replay, smoke and graphical runs passed again. All four published examples matched the new PNGs byte for byte.

**Limitations and next step.** The full trackpad protocol was not recorded. Reservations protect destinations, and paths may still cross. Repeated redirects retain history until Reset. CU-009 manual control remains a design direction only.

## CU-004R2 — Planning HUD confirmation and feedback (historical)

**Merged in [PR #8](https://github.com/edner/CrisisUnit/pull/8).** CU-004R2 was developed on `fix/cu-004r2-hud-feedback` from the reviewed head `c8b0e60` of `fix/cu-004r-paused-planning`. The PR targeted `feature/cu-003-command-graph` at `238e082`.

- `4a47c79` adds viewport reproductions to `game/tests/test_hud_feedback.gd`. On the reviewed base they produced 27 failed assertions across three sizes. [Before and after](TESTING.md#cu-004r2-regressions) records the actual destinations, hidden modifiers and misplaced history.
- `259e4d6` updates `game/scripts/command_lab.gd`, `commands/command_graph.gd` and the presentation scripts `lab_hud.gd`, `lab_ui.gd`, `link_picker.gd`, `order_text.gd` and `order_timeline.gd`. A ground click explicitly takes control from the keyboard. Next Order stays visible, the timeline separates history and the inspector explains link conflicts. [HUD controls](HUD_SPECIFICATION.md#confirmation-and-feedback) and [ADR 0004](decisions/0004-planning-timeline.md) describe the decisions.
- The same commit extends `test_command_graph.gd`, `test_planning_hud.gd`, `test_hud_feedback.gd`, `run_headless.sh` and `run_hud_review.sh`. Reset during a paused destination pick also exposed an invalid progress lookup. Clearing stale progress before refreshing the inspector fixed the engine error.

**Automation.** On macOS Apple M4, standard Godot 4.8.stable.official.6b1d9928d, `sh game/tests/run_headless.sh` passed import, eleven suites and the ten-frame startup smoke. There were no engine errors. All 82 link predictions matched edits on independent plans. The 400-seed replay had zero violations and identical event traces at all four frame sizes. `sh game/tests/run_hud_review.sh` passed both viewport suites at 1152×720, 1920×1080 and 2560×1080 using Compatibility. All six native pointer placements were stable. Each repeated the injected one-pixel motion.

**Capture inspection.** Reviewed 33 local frames, eleven at each requested size. The map fits at home zoom, the cross stays visible, the modifier IDs and inspector describe different orders, and the three-card removal fits with the history separator at 1152×720. Longer lanes still scroll. The focus outline, phase symbols, distinct link errors and Remove/Cancel colors were visible. The [review guide](TESTING.md#cu-004r-visual-review) links six representative frames. The complete capture set and logs remain local.

**Human test.** A human Mac trackpad session remains pending. Follow the [desktop review](TESTING.md#cu-004r-visual-review). This change kept the existing camera framing, click convention and scheduler. Proportional timing, adaptive layout, drag and drop, Undo/Redo and CU-005 remained outside this review.

## CU-004R — Paused planning through the HUD (historical)

**Implementation ready for visual review.** PR #6 merged into `feature/cu-003-command-graph` at `238e082`. On `fix/cu-004r-paused-planning`, commit `a15b7fc` reconciles this graph with the existing CU-004 integration and the independent review at `d56111a`. Commit `9cb70be` implements the [R-01](reviews/CU-003R_REVALIDATION.md) controls and regressions. The scheduler, graph and world adapter are unchanged from the audited implementation.

- `game/scripts/command_lab.gd` and the presentation scripts `order_timeline.gd`, `order_text.gd`, `lab_overlay.gd` and `lab_hud.gd` expose waiting-order links, Earlier/Later, Remove, Unsync and Retarget. [Controls](HUD_SPECIFICATION.md) and [ADR 0004](decisions/0004-planning-timeline.md) document the behavior.
- `game/tests/test_planning_hud.gd`, `audit/probe_cu004_pause_links.gd`, `run_headless.sh` and `run_hud_review.sh` cover the new interactions and the local capture workflow.
- Linux, Godot 4.8.stable.official.6b1d9928d. Import, all ten headless suites and a ten-frame smoke passed. The updated link regression reported six failed assertions on the previous integration and zero on CU-004R. The audit replayed 400 plans at four step sizes with zero invariant violations and matching event traces. Window-size simulation checked 1152×720, 1920×1080 and 2560×1080 with input and layout assertions.
- The graphical runner passed shell syntax validation and capture correctly rejected a headless invocation. This environment could not open the local display. No CU-004R rendered frames, Mac/Windows run, export or human playtest were verified here.

**Next action** — Run the [desktop review](TESTING.md#cu-004r-visual-review) on the Mac. Check legibility, the Remove/Cancel distinction, the destination cross and keyboard-only operation. Document any defects before visual sign-off. The next gameplay milestone is CU-005, with separate hidden NPC state and player observations, deterministic seeded replay and a communication outcome.

## Earlier review and milestone records

The following entries describe their respective commits. See the [development baseline](#development-baseline) for current integration and test results.

## CU-003R — Independent revalidation (2026-12-27)

Reviewed pinned commits `5556b29` (CU-003R) and `15a411e` (integration with CU-004). See [independent report](reviews/CU-003R_REVALIDATION.md). No production changes or merges. **GO** for domain reliability; **CONDITIONAL GO** for completion of CU-004. Both headless runners passed (7/8 suites), original untouched audit passed all contracts with four historical markers, 400 seeds × four steps had zero violations, and an independent scheduler probe passed on both. A viewport probe reproduced R-01: paused waiting orders can be linked in the domain but not in the HUD. The report documents proposed acceptance criteria for exposing paused revision controls; actual graphical window/human playtest and Windows/macOS validation remain pending. The entries below preserve historical implementation records, not the current scheduler verdict.

Next: verify PR #6 base/head and integrate the reliability fix by owner decision; address R-01 on CU-004 integration and validate the HUD before CU-005.


## CU-004 — HUD planning

Implemented in `1eef80d` with an ultrawide test correction in `7995819` on `feature/cu-004-hud-planning`. The branch starts at `1ce3cd0` from [CU-003 PR #3](https://github.com/edner/CrisisUnit/pull/3) to keep the HUD review separate.

Four scrollable lanes show duration, state, prerequisites, shared starts and progress. The inspector explains wait, failure and cancellation reasons. The [controls](HUD_SPECIFICATION.md) support timing changes to drafts and paused waiting orders, draft links across agents and cancellation by order ID. [ADR 0004](decisions/0004-planning-timeline.md) explains the editing boundaries.

Changes cover `game/scripts/command_lab.gd`, `command_plan.gd`, the HUD and camera in `presentation/`, new `lab_ui.gd`, `order_timeline.gd` and `order_text.gd`, plus the headless runner, graph and viewport tests and new `test_planning_hud.gd`.

**Validation** on macOS, Apple M4, Godot 4.8.stable.official.6b1d9928d, Compatibility renderer

- Import, five [headless suites](TESTING.md) and ten-frame smoke passed from a clean archive of `7995819`. Tests include link cycles, protected queue edges, deadline changes, pause and resume, cancellation and long queues.
- Automated graphical checks passed at [1152×720](screenshots/cu-004-plan.png), [1920×1080](screenshots/cu-004-gate.png) and [2560×1080](screenshots/cu-004-progress.png). The board and controls fit at home zoom. The zoom test separates projection rounding from cursor drift.
- A separate local audit ran 400 seeds at four step sizes on both `1ce3cd0` and `7995819`. Both had zero contract failures and the same nine observations. Two edge cases merit review before extending simulation callbacks or dynamic obstacles. A condition set inside a start listener can release at different times depending on frame size. A moving agent that fails an injected execution check can retain its previous sampled position.

**Limits** include submission-order lanes, protected FIFO edges, no route changes during execution and session-only history. Human playtests and Windows validation remain pending.

**Next task** is CU-005 for observation, NPC state and communication.

## CU-003R — Command graph reliability and replanning

Technical review pending. `fix/cu-003r-command-reliability` builds on CU-003 `1ce3cd0` and the original [independent review](reviews/CU-003_TECHNICAL_REVIEW.md) at `36a0b15`. Implementation `f5ead31` and regressions `a96750e` cover the nine findings under the [approved decisions](decisions/0003-command-graph.md). See the [command API](COMMAND_SYSTEM.md) and [evidence by finding](TESTING.md).

**Changed files** include `game/scripts/command_plan.gd`, `commands/command_graph.gd`, `command_order.gd`, new `plan_edit.gd`, `world/lab_session.gd`, `command_lab.gd` and `presentation/lab_hud.gd`. The runner now executes `test_replanning.gd` and both scripts under `game/tests/audit/`. The viewport suite covers skipped actors and paused submissions.

**Validation** on macOS, Apple M4, Godot 4.8.stable.official.6b1d9928d, Compatibility renderer

- Before changes, the independent audit reproduced all nine observations. The original Reset probe logged an out-of-bounds error despite exit code zero.
- Clean archive of `a96750e` passed import, seven suites and ten-frame smoke. All 400 seeded plans had identical event traces at 0.25, 0.5, 1 and 2 s steps, with zero invariant violations. The start listener released at 1.0 s in all three runs. Mid-route failure occurred at 0.5 s with 0.000 units of measured position error. Reset completed without a script error. The graphical lab run passed at 1152×720.
- Unmodified Opus scripts on the revised code reported zero contract failures and four historical markers. [Testing](TESTING.md) explains why F-04, F-07, F-08 and F-09 require the revised checks. All nine current contracts passed.
- Separate branch `integration/cu-003r-cu-004` at `15a411e` preserves CU-004 `3f539b6`. Its scheduler, command types, world adapter, audit and replanning tests match CU-003R. Integration reconciled overlapping controller and HUD changes, the runner and a prior assertion that froze the entire graph on pause. The clean archive passed import, eight suites and smoke. Automated graphical runs passed at 1152×720, 1920×1080 and 2560×1080.

**Limits** include 60 Hz polling for injected execution checks between command boundaries, in-memory history until Reset and possible crossings in transit. The lab exposes paused submissions through existing inputs. Structural batch edits and lane reordering are scheduler APIs. Windows, exports and human playtesting remain unverified.

**Next task** is independent technical sign-off on CU-003R. Keep further CU-004 feature development and consolidation on hold pending approval.

## Previous milestones

### CU-003 — Command graph and synchronization

Implemented in `703c6a1` after the CU-002 merge `ad89a22` and published on `feature/cu-003-command-graph` for review against `develop/holiday-foundation`. The lab supports independent queues, saved subgroups, multiple dependencies, shared starts, delays, named conditions, selective cancellation, failure reasons and an in-memory event log. See the [command contract](COMMAND_SYSTEM.md), [controls](HUD_SPECIFICATION.md) and [ADR 0003](decisions/0003-command-graph.md).

Changes span `game/scripts/commands/`, `command_plan.gd`, `command_lab.gd`, `presentation/lab_hud.gd`, `world/lab_session.gd`, `world/lab_map.gd`, the headless runner and the graph, world and viewport suites.

**Validation** on macOS 26.6.2, Apple M4, Godot 4.8.stable.official.6b1d9928d, Compatibility renderer

- Import, all four [headless suites](TESTING.md) with zero failures and ten-frame smoke passed locally and from a clean archive of `703c6a1`. The graph test compared event traces for 0.1 s and 10 s steps.
- Automated graphical playthrough passed at 1152×720. A2 and A4 started together after release. Cancelling A2 while paused removed its route and cancelled the dependent Observe. A4 resumed and finished independently. See [planned synchronization](screenshots/cu-003-sync.png) and [selective cancellation](screenshots/cu-003-cancel.png).

**Limits** include static geometry, possible crossings in transit, session-only event history and planning between rounds. A cancelled order also cancels its dependent queue suffix. The lab exposes four group slots and one manual release signal. The domain accepts named groups and conditions. Human playtests and Windows validation remain pending.

### CU-002 — World and selection

Implemented in `c740080` on `feature/cu-002-world-selection` and merged into `develop/holiday-foundation` by PR #2 at `ad89a22`.

The lab supports four selectable agents, group placement, isometric pan and zoom, click-to-plan movement and previews around six static obstacles. Blocked requests leave the queue intact. GO starts new orders together and preserves completed history. See [controls](HUD_SPECIFICATION.md), [command behavior](COMMAND_SYSTEM.md) and [ADR 0002](decisions/0002-lab-navigation.md).

**Changed files** include `game/scripts/command_lab.gd`, `command_plan.gd`, the new `scripts/world/` and `scripts/presentation/` modules, `game/tests/test_lab_session.gd`, `test_command_lab.gd` and their Godot UIDs. The accompanying documentation updates cover architecture, commands, HUD, testing, local setup, decision record, screenshots and changelog.

**Validation** on macOS 26.6.2, Apple M4, Godot 4.8.stable.official.6b1d9928d, Compatibility renderer

- Editor import, all three [headless suites](TESTING.md) with zero failures, and ten-frame main scene smoke succeeded. Repeated successfully from a clean archive of the implementation commit with the tracked project settings.
- Automated graphical run with viewport input verified pan and zoom, individual and box selection, HUD input, blocked feedback, group movement, pause/resume and arrival at distinct destinations. Inspected captures at 1152×720, 1920×1080 and 2560×1080. The HUD and board fit at the default zoom. Evidence includes [four planned routes](screenshots/cu-002-routes.png) and [blocked click](screenshots/cu-002-blocked.png).

**Limits** include static obstacles and grid-snapped destinations. Agents may cross in transit. Overlaid paths and tags can overlap. No runtime replanning, cancellation or full timeline yet. The scheduler still uses frame deltas and one earlier dependency per order. Human playtests, Windows, exports and performance measurements remain pending.

#### PR #2 review fixes

Commit `43e44f9` updates `lab_session.gd`, adds an occupancy regression to `test_lab_session.gd`, and adds the [headless runner](TESTING.md). Move destinations must stay clear of other agents' current positions and pending stops. Vacated cells become available for the next GO. The rule applies to destinations and agents can still cross along their routes.

On Godot 4.8 stable and macOS, the occupancy regression failed against the old implementation and passed with the fix. Import, all three headless suites, the smoke test and the rendered command lab input suite passed with the tracked project settings. The runner returned status 1 when a temporary copy of the world suite logged a script error while reporting zero assertion failures.

## Foundation history
Stage: foundation, v0.0.1 command lab. Owner: Edner. Existing public README with two mockup embeds is the original concept, preserved remotely.
Implemented: four primitive operators; orthographic 3D scene; roster selection; typed abstract command scheduler with parallel actors and sequential dependencies, GO, pause, reset, move/observe/hold demo; basic text queue; headless tests; shared planning and model-neutral workflow.
Validated locally using Godot 4.8 stable official: editor import, scheduler tests (0 failures), headless main scene smoke. Not validated: GUI interaction, Mac/Windows performance/export, actual local Antigravity/Codex configuration, model benchmark. No navigation, combat, NPCs, full timeline, recon tools or manual control yet. Scheduler currently accepts only one backward dependency and is frame-driven; cancellation and immutable plan revisions are pending.
Next: CU-002, then CU-003 and CU-004. Start from a clean feature branch; log commit, tests, screenshots and unresolved bugs here. Do not overwrite history.

Publication checkpoint: GitHub connector denied branch creation (403 Resource not accessible by integration); no remote changes or PR created. Original main head inspected: da2952455cd340a8ea9d358474d7f88df9de0895. Prepared files can be applied as an overlay on a fresh clone. Review before committing; do not overwrite README.

2026-12-27: owner authorized GitHub App on personal account; branch develop/holiday-foundation created successfully. Foundation is ready for publication and PR review. Next local setup: clone the development branch, open root in Codex and Antigravity and game/project.godot in Godot 4.8, run tests. CU-002 is the next development task; no changes to main.
