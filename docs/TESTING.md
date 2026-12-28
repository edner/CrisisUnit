# Testing
Run the import, ten headless suites and smoke test from the repository root in a POSIX shell with Godot 4.8 standard installed.

```sh
sh game/tests/run_headless.sh
# If Godot is not on PATH:
GODOT_BIN="/absolute/path/to/Godot" sh game/tests/run_headless.sh
```

The runner checks Godot's exit status, rejects `ERROR` and `SCRIPT ERROR` messages even on exit code zero, and requires a successful completion report from each suite. Use this command for automated validation because a direct Godot script invocation can exit successfully after a runtime error.

The suites cover the original scheduler contract, the command graph, world routing and input through the viewport. The graph suite checks FIFO exclusivity, independent progress, joins and barriers, cycle rejection, deadlines, failure propagation, selective cancellation and matching event sequences across frame sizes. The world suite covers reservation rules, group edits, route failure and replanning from an interrupted position.

The planning HUD suite drives real viewport events. It checks keyboard and pointer edits, cycle rejection, paused timing, progress, cancellation by ID, timeout reasons, scroll boundaries and reset. The graph suite also protects queue predecessors and checks changes to gate deadlines.

## CU-004R visual review

The runner includes [independent scheduler coverage](../game/tests/audit/test_cu003r_independent.gd) and the [paused-link regression](../game/tests/audit/probe_cu004_pause_links.gd). It also resizes a headless Godot window to 1152×720, 1920×1080 and 2560×1080. It checks input, button sizes, containment, overlap, scrolling and reset. Rendering and subjective legibility need a graphical run.

Run the following from the repository root in a local desktop session. The script finds a standard Godot.app installation on macOS or uses GODOT_BIN or godot on PATH. Keep the pointer outside the window during scripted input.

```sh
sh game/tests/run_hud_review.sh
```

This [capture runner](../game/tests/run_hud_review.sh) requests three window sizes. Each produces a viewport log and four PNGs in a new ignored `build/cu-004r-review/run.*` folder. Compare actual pixel dimensions in the logs with the requested sizes. If the OS constrains a window or applies HiDPI scaling, record the actual dimensions. Capture requires a graphical display. Existing CU-004 screenshots predate the new inspector.

| Frame | Review criterion |
|---|---|
| 01-links | The selected card and its explicit After link are legible across lanes. |
| 02-reordered | The inspected order remains visible after moving earlier. The active head and team selection remain identifiable. |
| 03-shared-start | Unsync is reachable. Feedback explains why removing a shared start is rejected. Check that Remove and Cancel are clearly distinct. |
| 04-retarget | The amber cross, original route and confirmation instructions are visible together. Check for overlap with labels and the dock. |

For a human playtest, run the lab in Godot. Queue Hold, Observe and Move for A1. Queue a gated Hold for A2 with C then H. Start with Enter and pause immediately. Select A1’s Observe, use L and choose A2’s waiting Hold. Detach the link, move Observe after Move, retarget Move, then remove Observe. Confirm that A1's active Hold remains intact, A2 is unaffected and the timer is frozen. Resume with Space, release A2 with G and verify arrival. Repeat once using keyboard shortcuts only. Check cancellations separately. Record commit, OS, Godot version, actual sizes, unexpected inputs, visual defects and reproduction steps in the review. Keep the reviewer in a separate worktree to avoid changing another agent’s checkout.

## CU-003R reliability checks

The same runner covers the original four suites plus [replanning](../game/tests/test_replanning.gd), the [audit](../game/tests/audit/test_cu003_audit.gd) and the [Reset probe](../game/tests/audit/probe_reentrant_clear.gd). Use separate worktrees or clean archives. The audit keeps the original fuzz, replay, lifecycle and load tests. Each finding now has a mandatory assertion. Performance figures are observations on the test machine.

| Finding | Reproduction and required result |
|---|---|
| F-01 | A start listener releases a gate at 1 s with steps of 0.25, 0.3 and 10 s. A completion listener releases a revised barrier at 1 s. Compare traces at 1/60, 0.1, 0.25, 0.3 and 10 s. |
| F-02 | An injected obstruction at 0.5 s interrupts the route at 0.5 s with steps of 0.1, 0.25 and 1 s. Compare the position with the original path at interruption, within 0.001 units. |
| F-03 | Release at 3 s precedes readiness at 4 s. Both members start at 4 s despite a 2 s gate timeout. |
| F-04 | An oscillating signal does not arm before a peer's 9 s delay. A second gate then holds the group while the first toggles. The first fails at 11 s. |
| F-05 | A failure listener sees terminal dependents and cleared previews. Reset from this listener empties the plan without a script error. Nested start requests cannot interrupt the current notification batch. |
| F-06 | During pause, stage timing, insertion, replacement, move, removal, synchronization and route changes. Reject cycles, invalid targets and active edits without changing the revision, event prefix, positions or queues. Resume on the same clock. |
| F-07 | Cancellation propagates through the FIFO suffix and records the cause ID. Removing an editable order reconnects the surviving lane instead. |
| F-08 | An explicit link can duplicate a FIFO edge. Removing that link preserves FIFO. Reordering changes only the automatic edge. |
| F-09 | A1 is already at its pad. A group Move records -1 for A1, warns the player and blocks B and J from targeting an older Observe. A fresh submission enables both targets. |

### Interpreting the original audit

The [report](reviews/CU-003_TECHNICAL_REVIEW.md) and original scripts are preserved at `36a0b15`. For comparison, extract the two original scripts outside the project and run them against the current working tree after import.

```sh
audit_dir=$(mktemp -d)
for name in test_cu003_audit probe_reentrant_clear
do
    git show "36a0b15:game/tests/audit/$name.gd" > "$audit_dir/$name.gd"
    "${GODOT_BIN:-godot}" --headless --path game --script "$audit_dir/$name.gd"
done
```

The unmodified script still prints four diagnostic markers on CU-003R. F-04 checks time 8 s before group readiness. F-07 describes the approved cancellation rule. F-08 inspects the combined compatibility property. F-09 inspects an older queue entry without invoking B/J. The regular runner directly tests the updated rules and the actual input handlers. See [ADR 0003](decisions/0003-command-graph.md).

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
