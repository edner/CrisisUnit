# Local development — Mac / Windows
1. Install Git, Git LFS and Godot 4.8 stable standard (not .NET) from official sources.
2. Clone the shared branch:
   ```sh
   git clone --branch develop/holiday-foundation https://github.com/edner/CrisisUnit.git
   cd CrisisUnit
   git lfs install
   git lfs pull
   ```
3. In Codex, open the cloned repository root. In Antigravity, open exactly the same folder. Use one IDE at a time or separate worktrees/branches for parallel changes.
4. In Godot Project Manager, import game/project.godot and press F5. On macOS use the Godot application directly or its executable in Contents/MacOS for headless commands.
5. Run docs/TESTING.md commands using the Godot executable. Read AGENTS.md and docs/PROJECT_STATUS.md for the current branch and next task before starting.
6. Before switching IDEs: save files, inspect git status, commit scoped changes, update status and push using your authenticated Git client. Do not directly change main; use pull requests.
