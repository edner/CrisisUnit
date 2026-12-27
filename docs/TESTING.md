# Testing
Run the import, three headless suites and smoke test from the repository root in a POSIX shell with Godot 4.8 standard installed.

```sh
sh game/tests/run_headless.sh
# If Godot is not on PATH:
GODOT_BIN="/absolute/path/to/Godot" sh game/tests/run_headless.sh
```

The runner checks Godot's exit status, rejects `ERROR` and `SCRIPT ERROR` messages even on exit code zero, and requires a successful completion report from each suite. Use this command for automated validation because a direct Godot script invocation can exit successfully after a runtime error.

The suites cover the scheduler, world routing and input through the viewport. The world suite tests that an agent cannot target another agent's occupied cell or pending stop, and that vacated cells become available for the next GO.

## CU-002 graphical checks

Run F5 and use the [controls](HUD_SPECIFICATION.md). Repeat at 1152×720, 1920×1080 and ultrawide for readability.

1. Pan, zoom at a pad, then press Home. The pad stays under the cursor during zoom and Home restores the view.
2. Pick each agent, toggle with Shift and drag around the team. Verify the roster, rings and labels agree. A roster click must leave the queue unchanged.
3. Select A2 and click the central block. Expect a blocked message and no new order. Click its pad beyond the block to see a detour.
4. Reset, select all and queue Move, then Observe. Press GO. Moves start together and each Observe waits for its own arrival. Pause and verify that both paths and time freeze. Resume and verify arrival and path removal.
5. After completion, click open ground and press GO again. Only the new drafts run. Reset during execution and verify initial positions, selection and empty queue.

Record observed results, engine version and platform in [shared status](PROJECT_STATUS.md). A headless smoke test alone does not validate rendering. Before release run a clean checkout on Mac and Windows and capture screenshots at target resolutions.
