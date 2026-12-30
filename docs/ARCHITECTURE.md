# Architecture

## CU-006D · Mission evidence and outcomes

[ADR 0012](decisions/0012-mission-outcomes.md) defines the run boundary. Under `game/scripts/mission/`, MissionEvents keeps idempotent records in independent public and private instances. MissionObjectives reduces named evidence using ordered rules from ExerciseGoals. MissionRun adapts facts from team reports, committed local orders, the line, support and private deterioration. MissionOutcome applies weights and severity ceilings once. LabSession exposes detached objectives, events and final report. CommandPlan cancels outstanding work in one terminal batch and MissionClock rejects further advances until Reset.

CoverCoordinator owns corner occupancy, posture and preview checks. LabSession retains staging, route publication and committed poses. HudCoordinator updates units, contacts and command feedback. ResidenceControls owns floor projection, panel coordination and feature intent dispatch. ObjectiveTracker and MissionDebrief receive detached public data. The playable House enables the controlled family exercise. The original dual-casualty configuration remains available to domain tests.

Godot 4.8 standard + typed GDScript; Compatibility renderer for early performance and portability; no .NET or provider-specific dependencies. 3D orthographic; Blender for original meshes; Git LFS binary sources. Upgrade engine only via ADR and regression.
## Current
`game/scenes/command_lab.tscn` loads `scripts/command_lab.gd`, which handles input, selection, interaction mode and wiring. Both modes share one scheduler and one world adapter. [ADR 0005](decisions/0005-live-command.md) describes atomic live submissions, explicit GO and Resume, and the ownership checks for a future RTS/FPS handoff. The remaining modules live under `game/scripts/`.

- `command_plan.gd` owns actor queues, the round clock, conditions and state transitions. It publishes start, completion, failure and cancellation signals after the transition batch and world updates commit. Listener requests settle before the next clock advance. The plan has no scene or pathfinding dependencies.
- `commands/` contains typed orders and options, named agent groups, event records and graph validation. `plan_edit.gd` builds candidate queues and copies editable orders. The scheduler validates the final graph and the session validates staged routes before publication. [ADR 0003](decisions/0003-command-graph.md) describes shared starts and propagation. The [command contract](COMMAND_SYSTEM.md) documents scheduling semantics.
- `world/lab_session.gd` validates intents, expands selections into orders and advances positions and headings from scheduler time. It validates queued routes from the proposed FIFO order, samples active paths at scheduler boundaries and consumes a batch of transitions before external listeners run. `world/lab_map.gd` defines geometry and routing. `world/move_route.gd` samples the planned path. See [ADR 0002](decisions/0002-lab-navigation.md).
- `presentation/lab_camera.gd` projects screen input onto the board. `lab_world.gd` builds the greybox and meshes. `lab_overlay.gd` draws paths and selection markers and handles projected hit tests. `lab_hud.gd` emits intents and renders the roster and main controls.
- `presentation/order_timeline.gd` owns the inspected order ID, lane controls and mutually exclusive prerequisite and destination pickers. The controller routes destination changes through `LabSession.retarget_move` and pauses keyboard camera movement while the overlay shows the candidate cell. `order_text.gd` derives captions and reasons from the plan. `lab_ui.gd` shares styles and framing measurements with the camera. The controller routes edits through the plan API. See [ADR 0004](decisions/0004-planning-timeline.md).

[Tests](TESTING.md) cover the scheduler, the scene-independent world and viewport input separately.

## CU-006C assistance and evacuation

[ADR 0011](decisions/0011-assistance-and-evacuation.md) keeps the scheduler and MissionClock unchanged. Under `game/scripts/crisis/`, each NPC has a private `care_state.gd` and `health.gd`. `lab_crisis.gd` advances every condition and each registered walker's route using the actor's own board. `medical_support.gd` owns dispatch, assignment and handoff history. The separate negotiation line cannot confirm treatment.

`world/medical_orders.gd` stages contact and transfer reservations, validates action eligibility and applies committed effects. Escort reuses MoveRoute and the existing destination and door checks. `world/team_knowledge.gd` holds assessment time and confirmed milestones in detached reports. The optional `presentation/medical_panel.gd` receives those reports, public order feedback and a support snapshot.

`world/residence_layout.gd` supplies public bounds, agent spawns, partitions, fixtures, doors and exit rectangles. Each DoorSpec supplies a floor, label, opening, two approaches and the interior region. Door IDs index the descriptor array. `crisis/residence_exercise.gd` separately supplies private NPC positions, floors, route and injury durations for the four-person fixture. The layout still uses two levels, one stair connection and a half-unit grid.

## CU-006B residence

The optional `game/scenes/residence.tscn` uses the same controller. [ADR 0010](decisions/0010-residence.md) describes the separate boards in `world/residence.gd`, validation across pending lanes, committed door changes and floor-aware reports. The controller maps toolbar intents to session calls. `presentation/residence_bar.gd` and `residence_view.gd` show the selected public plan. The session queries each actor’s board independently of camera state.

## CU-005C cover

[ADR 0008](decisions/0008-context-cover.md) keeps wall selection and layout in `world/cover_layout.gd`. The current map supplies the wall footprints. The camera projects the pointer. The session validates the candidate against routes and reservations. Each Cover uses a MoveRoute with a slot, including the case where the agent starts at that slot. Cover, Move and Face share one simulation clock. Only confirmed arrivals establish persistent cover. Observe can sample a temporary eye position while physical occupancy stays fixed. The session tracks corner occupancy by cell and height separately from protection. The overlay offsets shared silhouettes and hit targets along the wall while routes and sight retain the exact cell. Only the markers and notice display proposed stances.

The controller tracks keyboard and mouse presses by order reference. The session decides which agents can peek, the tap threshold and the minimum observation time. A held live order retains its normal queue ownership and simulation sampling. The scheduler skips automatic completion until release. A batch release follows the same notification and pause rules as other transitions. No UI timers advance the world.

## CU-005 perception boundary

[ADR 0006](decisions/0006-observation-and-npcs.md) separates private simulation state from the team's last confirmed information. The [lab example](AI_SYSTEM.md#exemplo-no-laboratório) includes a shared sighting and two areas separated by obstacles.

- `world/npc_state.gd` owns private profiles, seeded stress and conversation transitions. `world/team_knowledge.gd` samples all agents through `LabMap.sight` at scheduler boundaries. `LabSession.contacts()` returns detached reports in public discovery order, including frozen last sightings. Frame interpolation samples agent poses without publishing sightings.
- [ADR 0007](decisions/0007-agent-facing.md) defines heading, automatic path turns and stationary Face orders. The session snapshots the initial heading on activation. Route segments or the fixed target and elapsed time determine the current direction. The scene projects this direction onto the ground and rotates each model. Only personal frontal sight qualifies for Observe and Talk.
- Pending Communicate orders reserve a public contact ID. The session validates those reservations together with candidate routes, rechecks sight at departure and during execution, and publishes observations, responses and terminal changes before public signals. The scheduler still operates on generic actions.
- `presentation/contact_marker.gd`, `contact_panel.gd` and the map overlay consume public reports. The controller owns contact focus separately from the team and the inspected order. There are no hidden NPC models, click targets or route blockers.

## CU-006A mission time

[ADR 0009](decisions/0009-mission-clock-and-negotiation.md) specifies the optional mission clock driven by CommandPlan. The session binds its ticks to `crisis/lab_crisis.gd`, which drives a fixture route and an independent `crisis/negotiation.gd` line. The panel in `presentation/negotiation_panel.gd` reads detached reports. Voice events cannot create map observations or occupy actor queues.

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
