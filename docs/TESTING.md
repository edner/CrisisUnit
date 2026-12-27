# Testing
Run the import, four headless suites and smoke test from the repository root in a POSIX shell with Godot 4.8 standard installed.

```sh
sh game/tests/run_headless.sh
# If Godot is not on PATH:
GODOT_BIN="/absolute/path/to/Godot" sh game/tests/run_headless.sh
```

The runner checks Godot's exit status, rejects `ERROR` and `SCRIPT ERROR` messages even on exit code zero, and requires a successful completion report from each suite. Use this command for automated validation because a direct Godot script invocation can exit successfully after a runtime error.

The suites cover the original scheduler contract, the command graph, world routing and input through the viewport. The graph suite checks FIFO exclusivity, independent progress, joins and barriers, cycle rejection, deadlines, failure propagation, selective cancellation and matching event sequences across frame sizes. The world suite covers reservation rules, group edits, route failure and replanning from an interrupted position.

## CU-003 graphical checks

1. Select A2 and A4. Save with Shift + F2, select A1, then recall F2. A2 and A4 should be selected.
2. Press T and C, queue Move, then press B and J. Select A1 and queue Observe. The two moves should share a start ID and the observation should depend on both.
3. Press GO. After one second both moves should still be waiting. Press G to start them together. Pause before arrival.
4. Select A2, press X and resume. A2 should stay at the interruption point, its route should disappear and A1's Observe should be cancelled. A4 should finish normally.
5. Repeat from Reset and withhold G. Expect the condition timeout after the initial delay plus 10 simulation seconds, a failed command and cancellation of the remaining blocked orders.

## CU-002 graphical checks

Run F5 and use the [controls](HUD_SPECIFICATION.md). Repeat at 1152×720, 1920×1080 and ultrawide for readability.

1. Pan, zoom at a pad, then press Home. The pad stays under the cursor during zoom and Home restores the view.
2. Pick each agent, toggle with Shift and drag around the team. Verify the roster, rings and labels agree. A roster click must leave the queue unchanged.
3. Select A2 and click the central block. Expect a blocked message and no new order. Click its pad beyond the block to see a detour.
4. Reset, select all and queue Move, then Observe. Press GO. Moves start together and each Observe waits for its own arrival. Pause and verify that both paths and time freeze. Resume and verify arrival and path removal.
5. After completion, click open ground and press GO again. Only the new drafts run. Reset during execution and verify initial positions, selection and empty queue.

Record observed results, engine version and platform in [shared status](PROJECT_STATUS.md). A headless smoke test alone does not validate rendering. Before release run a clean checkout on Mac and Windows and capture screenshots at target resolutions.
