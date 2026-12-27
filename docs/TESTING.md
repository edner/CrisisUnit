# Testing
Run the import, five headless suites and smoke test from the repository root in a POSIX shell with Godot 4.8 standard installed.

```sh
sh game/tests/run_headless.sh
# If Godot is not on PATH:
GODOT_BIN="/absolute/path/to/Godot" sh game/tests/run_headless.sh
```

The runner checks Godot's exit status, rejects `ERROR` and `SCRIPT ERROR` messages even on exit code zero, and requires a successful completion report from each suite. Use this command for automated validation because a direct Godot script invocation can exit successfully after a runtime error.

The suites cover the original scheduler contract, the command graph, world routing and input through the viewport. The graph suite checks FIFO exclusivity, independent progress, joins and barriers, cycle rejection, deadlines, failure propagation, selective cancellation and matching event sequences across frame sizes. The world suite covers reservation rules, group edits, route failure and replanning from an interrupted position.

The planning HUD suite drives real viewport events. It checks keyboard and pointer edits, cycle rejection, paused timing, progress, cancellation by ID, timeout reasons, scroll boundaries and reset. The graph suite also protects queue predecessors and checks changes to gate deadlines.

## CU-004 graphical checks

Run the viewport suites with rendering enabled. Each run should report zero failures and produce no engine errors.

```sh
for size in 1152x720 1920x1080 2560x1080
do
    for suite in test_command_lab test_planning_hud
    do
        godot --path game --resolution "$size" --script "res://tests/$suite.gd"
    done
done
```

1. Select A2 and A4, press M and B. Use Shift + C and Shift + T on the A4 draft. Press J, select A1 and press O. Verify both IDs in After.
2. Start with Enter. Pause with Space after 1.5 seconds. Inspect A4 for its gate deadline and A2 for its waiting peer. Remove A4’s gate with Shift + C. Resume and pause again to inspect progress and A1’s prerequisite.
3. Resume to completion. Queue twelve Observe orders. Use Q and E to reach both ends of the queue. Check that labels, inspector buttons and the bottom lane remain accessible above the scrollbar. Reset and confirm empty lanes.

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
