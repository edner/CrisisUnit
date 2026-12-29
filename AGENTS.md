# Crisis Unit — shared agent instructions
Start here, then read docs/PROJECT_STATUS.md, ROADMAP.md and the relevant design/architecture docs. The owner (Edner Pizarro) decides creative direction and scope. README.md is the historical public concept; current implementation scope lives in docs/ and ROADMAP.md.
- Godot 4.8 stable, standard edition, typed GDScript. Open game/project.godot. No model APIs or mandatory external plugins.
- Work from the latest agreed branch. One small task/branch at a time; avoid concurrent edits to the same files. Never modify main directly, force push, introduce secrets or add dependencies without approval.
- Keep domain logic separate from HUD and scene presentation. Use deterministic, abstract game mechanics, original fictional settings and placeholders; do not reproduce existing game content or real-world operational procedures.
- Read acceptance criteria before changes. Import, run headless tests, smoke test, then visually playtest when possible. Never claim a test passed unless run.
- Update docs/PROJECT_STATUS.md (task, commit, files, tests, limitations and next task) and an ADR for major decisions; keep docs canonical rather than duplicating them in chat.
- Code and UI identifiers in English; planning docs may be in Portuguese. Preserve original README and concept images.
- Review changes with git diff; only commit scoped changes. Use Git LFS for large binary source assets; commit .uid files, not .godot cache.
