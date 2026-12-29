# Codex + Antigravity — shared workflow
GitHub is the source of truth. Clone once, git lfs install, open the REPO ROOT in either IDE and game/project.godot in Godot. To alternate sequentially: save, run tests, git status, commit and push feature branch; pull the same branch in the other environment. For simultaneous work use separate git worktrees + branches; never two agents editing one working tree. Read AGENTS.md and PROJECT_STATUS.md every session; project rules are not chat memory.
## Choosing models
Start with the strongest available Codex coding model (Astra/Ada if shown in account); use strongest reasoning/coding Claude in Antigravity for architectural review and debugging; Gemini for visual/HUD review and alternate solutions; lightweight models for low-risk documentation/tests. Exact model names, availability and usage limits change; verify installed selectors rather than treating old model names as facts. No dependency on providers in game or repository. Edner is final reviewer.
## Benchmark
From identical base commit, each candidate implements the same small task (e.g., command cancellation or roster UI). Separate worktrees. Ask for tests, diff and screenshot. Score: correctness 40%, maintainability 25%, time 15%, consumption 10%, visual/UX 10%. Record actual model/version, time, cost if visible, test results, bugs and merge decision in docs/MODEL_BENCHMARK.md. Keep best, not all.
## Cycle
Choose one backlog ID → read acceptance → inspect existing code → implement small change → run/test/play → review diff → document results → PR. Use local Godot CLI; optional MCP can be evaluated later with explicit permissions and documented setup. Never assume access to engine through a model. No required proprietary model tools.
## Prompt starter
Read AGENTS.md and docs/PROJECT_STATUS.md. Implement CU-XXX only, preserve approved contracts and original assets, run docs/TESTING.md, update status with evidence and limitations, leave other tasks untouched.
