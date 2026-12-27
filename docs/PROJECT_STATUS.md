# Shared status — 2026-12-27

## CU-002 — World and selection

Implemented locally in `c740080` on `feature/cu-002-world-selection`, based on `develop/holiday-foundation` at `5adfcb5`. Ready for owner review. No merge to main.

The lab supports four selectable agents, group placement, isometric pan and zoom, click-to-plan movement and previews around six static obstacles. Blocked requests leave the queue intact. GO starts new orders together and preserves completed history. See [controls](HUD_SPECIFICATION.md), [command behavior](COMMAND_SYSTEM.md) and [ADR 0002](decisions/0002-lab-navigation.md).

**Changed files** include `game/scripts/command_lab.gd`, `command_plan.gd`, the new `scripts/world/` and `scripts/presentation/` modules, `game/tests/test_lab_session.gd`, `test_command_lab.gd` and their Godot UIDs. The accompanying documentation updates cover architecture, commands, HUD, testing, local setup, decision record, screenshots and changelog.

**Validation** on macOS 26.6.2, Apple M4, Godot 4.8.stable.official.6b1d9928d, Compatibility renderer

- Editor import, all three [headless suites](TESTING.md) with zero failures, and ten-frame main scene smoke succeeded. Repeated successfully from a clean archive of the implementation commit with the tracked project settings.
- Automated graphical run with viewport input verified pan and zoom, individual and box selection, HUD input, blocked feedback, group movement, pause/resume and arrival at distinct destinations. Inspected captures at 1152×720, 1920×1080 and 2560×1080. The HUD and board fit at the default zoom. Evidence includes [four planned routes](screenshots/cu-002-routes.png) and [blocked click](screenshots/cu-002-blocked.png).

**Limits** include static obstacles and grid-snapped destinations. Agents may cross in transit. Overlaid paths and tags can overlap. No runtime replanning, cancellation or full timeline yet. The scheduler still uses frame deltas and one earlier dependency per order. Human playtests, Windows, exports and performance measurements remain pending.

**Next task** is CU-003, the command graph and its failure and cancellation tests, followed by CU-004 for the timeline.

### PR #2 review fixes

Commit `43e44f9` updates `lab_session.gd`, adds an occupancy regression to `test_lab_session.gd`, and adds the [headless runner](TESTING.md). Move destinations must stay clear of other agents' current positions and pending stops. Vacated cells become available for the next GO. The rule applies to destinations and agents can still cross along their routes.

On Godot 4.8 stable and macOS, the occupancy regression failed against the old implementation and passed with the fix. Import, all three headless suites, the smoke test and the rendered command lab input suite passed with the tracked project settings. The runner returned status 1 when a temporary copy of the world suite logged a script error while reporting zero assertion failures.

## Foundation history
Stage: foundation, v0.0.1 command lab. Owner: Edner. Existing public README with two mockup embeds is the original concept, preserved remotely.
Implemented: four primitive operators; orthographic 3D scene; roster selection; typed abstract command scheduler with parallel actors and sequential dependencies, GO, pause, reset, move/observe/hold demo; basic text queue; headless tests; shared planning and model-neutral workflow.
Validated locally using Godot 4.8 stable official: editor import, scheduler tests (0 failures), headless main scene smoke. Not validated: GUI interaction, Mac/Windows performance/export, actual local Antigravity/Codex configuration, model benchmark. No navigation, combat, NPCs, full timeline, recon tools or manual control yet. Scheduler currently accepts only one backward dependency and is frame-driven; cancellation and immutable plan revisions are pending.
Next: CU-002, then CU-003 and CU-004. Start from a clean feature branch; log commit, tests, screenshots and unresolved bugs here. Do not overwrite history.

Publication checkpoint: GitHub connector denied branch creation (403 Resource not accessible by integration); no remote changes or PR created. Original main head inspected: da2952455cd340a8ea9d358474d7f88df9de0895. Prepared files can be applied as an overlay on a fresh clone. Review before committing; do not overwrite README.

2026-12-27: owner authorized GitHub App on personal account; branch develop/holiday-foundation created successfully. Foundation is ready for publication and PR review. Next local setup: clone the development branch, open root in Codex and Antigravity and game/project.godot in Godot 4.8, run tests. CU-002 is the next development task; no changes to main.
