# Testing
From repository root with Godot 4.8 standard installed (use actual executable path if not on PATH):
```sh
godot --version
godot --headless --path game --editor --import --quit
godot --headless --path game --script res://tests/test_command_plan.gd
godot --headless --path game --quit-after 10
```
Test runner exits nonzero on assertion failures. Do not confuse headless smoke with visual validation. Manual: F5, choose A1/A2, queue different actions, GO; both begin simultaneously; queue second action on same agent and confirm waits; pause, resume, reset. Check camera, readability and no debugger errors. For every feature record steps, expected and actual, engine version and platform. Before release run clean checkout, test on Mac and Windows, and capture screenshots at target resolutions.
