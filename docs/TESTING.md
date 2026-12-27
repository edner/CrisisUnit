# Testing
From repository root with Godot 4.8 standard installed (use actual executable path if not on PATH):
```sh
godot --version
godot --headless --path game --editor --import --quit
godot --headless --path game --script res://tests/test_command_plan.gd
godot --headless --path game --script res://tests/test_lab_session.gd
godot --headless --path game --script res://tests/test_command_lab.gd
godot --headless --path game --quit-after 10
```
The runners exit nonzero on assertion failures. Check logs for script errors as well. The first suite checks scheduler behavior. The second checks obstacle clearance, group validation, route timing and follow-up orders. The third sends input through the viewport to test the camera, selection, HUD and movement.

## CU-002 graphical checks

Run F5 and use the [controls](HUD_SPECIFICATION.md). Repeat at 1152×720, 1920×1080 and ultrawide for readability.

1. Pan, zoom at a pad, then press Home. The pad stays under the cursor during zoom and Home restores the view.
2. Pick each agent, toggle with Shift and drag around the team. Verify the roster, rings and labels agree. A roster click must leave the queue unchanged.
3. Select A2 and click the central block. Expect a blocked message and no new order. Click its pad beyond the block to see a detour.
4. Reset, select all and queue Move, then Observe. Press GO. Moves start together and each Observe waits for its own arrival. Pause and verify that both paths and time freeze. Resume and verify arrival and path removal.
5. After completion, click open ground and press GO again. Only the new drafts run. Reset during execution and verify initial positions, selection and empty queue.

Record observed results, engine version and platform in [shared status](PROJECT_STATUS.md). A headless smoke test alone does not validate rendering. Before release run a clean checkout on Mac and Windows and capture screenshots at target resolutions.
