# Architecture
Godot 4.8 standard + typed GDScript; Compatibility renderer for early performance and portability; no .NET or provider-specific dependencies. 3D orthographic; Blender for original meshes; Git LFS binary sources. Upgrade engine only via ADR and regression.
## Current
`game/scenes/command_lab.tscn` loads `scripts/command_lab.gd`, which handles input, selection, interaction mode and wiring. Both modes share one scheduler and one world adapter. [ADR 0005](decisions/0005-live-command.md) describes atomic live submissions, explicit GO and Resume, and the ownership checks for a future RTS/FPS handoff. The remaining modules live under `game/scripts/`.

- `command_plan.gd` owns actor queues, the shared simulation clock, conditions and state transitions. It publishes start, completion, failure and cancellation signals after the transition batch and world updates commit. Listener requests settle before the next clock advance. The plan has no scene or pathfinding dependencies.
- `commands/` contains typed orders and options, named agent groups, event records and graph validation. `plan_edit.gd` builds candidate queues and copies editable orders. The scheduler validates the final graph and the session validates staged routes before publication. [ADR 0003](decisions/0003-command-graph.md) describes shared starts and propagation. The [command contract](COMMAND_SYSTEM.md) documents scheduling semantics.
- `world/lab_session.gd` validates intents, expands selections into orders and advances positions from scheduler time. It validates queued routes from the proposed FIFO order, samples active paths at scheduler boundaries and consumes a batch of transitions before external listeners run. `world/lab_map.gd` defines geometry and routing. `world/move_route.gd` samples the planned path. See [ADR 0002](decisions/0002-lab-navigation.md).
- `presentation/lab_camera.gd` projects screen input onto the board. `lab_world.gd` builds the greybox and meshes. `lab_overlay.gd` draws paths and selection markers and handles projected hit tests. `lab_hud.gd` emits intents and renders the roster and main controls.
- `presentation/order_timeline.gd` owns the inspected order ID, lane controls and mutually exclusive prerequisite and destination pickers. The controller routes destination changes through `LabSession.retarget_move` and pauses keyboard camera movement while the overlay shows the candidate cell. `order_text.gd` derives captions and reasons from the plan. `lab_ui.gd` shares styles and framing measurements with the camera. The controller routes edits through the plan API. See [ADR 0004](decisions/0004-planning-timeline.md).

[Tests](TESTING.md) cover the scheduler, the scene-independent world and viewport input separately.

## Proposed CU-005 boundary

[ADR 0006](decisions/0006-observation-and-npcs.md) proposes keeping private NPC states in the simulation and projecting public contact reports through a shared team record. Only reports reach the HUD and map. See the [worked example](AI_SYSTEM.md#exemplo-no-laboratório) and proposed behavior before implementing this change.

## Target modules
- Domain: typed Order, ActorState, MissionState, Plan, simulation clock, events; no scene/UI dependencies.
- Command scheduler: validation, graph, shared barriers, cancellation, deterministic event log.
- World: NavigationRegion3D/NavigationAgent3D, interaction points, query and observation abstraction, original level scenes. Collision/path tests required before production.
- NPC: finite states for virtual characters, seeded scenario variations, plausibility not real procedures. Observation data separated from hidden state.
- Presentation: Camera3D, selection, roster, context actions, timeline, objective display, report.
- Input: action map + ownership switch for optional manual mode, no second camera required initially.
- Data: typed resources for unit roles, abstract equipment, objectives and scenarios. Stable IDs, versioned data; no secrets.
- Test: deterministic scheduler, domain assertions, headless load, scenario smoke, visual snapshots and human playtest.
## Interfaces
HUD sends intents → controller validates → domain updates → signals/events → HUD + presentation read state. World adapter reports arrival/blocked. Session owns simulation clock; no independent UI timers for game logic. Keep reusable systems separate from content. Prefer small commits and no premature framework.
## Performance
Target smooth 60 fps at 1080p on M4 16GB (goal, not measured). Start with primitive meshes; profile actual Metal/Compatibility behavior, memory and navigation. Windows as second target.
