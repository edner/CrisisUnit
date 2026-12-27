# Shared status — 2026-12-26
Stage: foundation, v0.0.1 command lab. Owner: Edner. Existing public README with two mockup embeds is the original concept, preserved remotely.
Implemented: four primitive operators; orthographic 3D scene; roster selection; typed abstract command scheduler with parallel actors and sequential dependencies, GO, pause, reset, move/observe/hold demo; basic text queue; headless tests; shared planning and model-neutral workflow.
Validated locally using Godot 4.8 stable official: editor import, scheduler tests (0 failures), headless main scene smoke. Not validated: GUI interaction, Mac/Windows performance/export, actual local Antigravity/Codex configuration, model benchmark. No navigation, combat, NPCs, full timeline, recon tools or manual control yet. Scheduler currently accepts only one backward dependency and is frame-driven; cancellation and immutable plan revisions are pending.
Next: CU-002, then CU-003 and CU-004. Start from a clean feature branch; log commit, tests, screenshots and unresolved bugs here. Do not overwrite history.

Publication checkpoint: GitHub connector denied branch creation (403 Resource not accessible by integration); no remote changes or PR created. Original main head inspected: da2952455cd340a8ea9d358474d7f88df9de0895. Prepared files can be applied as an overlay on a fresh clone. Review before committing; do not overwrite README.

2026-12-27: owner authorized GitHub App on personal account; branch develop/holiday-foundation created successfully. Foundation is ready for publication and PR review. Next local setup: clone the development branch, open root in Codex and Antigravity and game/project.godot in Godot 4.8, run tests. CU-002 is the next development task; no changes to main.
