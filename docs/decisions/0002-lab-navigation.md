# ADR 0002 — Static navigation in the command lab

Implemented for CU-002 on 2026-12-27. Scope limited to the single-level greybox.

## Context

A queued Move needs a preview before GO, an estimated duration and a reproducible path that freezes with the shared clock. The lab has a flat floor, fixed rectangular obstacles and four actors. The scheduler must remain independent of scene nodes and geometry.

## Decision

Use Godot's built-in `AStarGrid2D` on the X/Z plane. `LabMap` supplies the board and obstacle footprints to navigation, pointer picking and rendering. Cells are 0.5 units apart. Leave clearance for a radius of 0.34, forbid diagonal corner cuts and remove only collinear intermediate points. Reject inaccessible targets without accepting partial paths.

`LabSession` validates the group before enqueueing and keeps each polyline by order ID. `MoveRoute` derives duration from length at 4 units/s. Elapsed time since activation determines the position and remaining line. Completion sets the exact endpoint. The scene and HUD have no movement clock.

## Consequences

The lab can test paths and timing headlessly without a physics step or navmesh bake. Positions snap to the grid. Each actor's current position and pending Move endpoints stay reserved against other actors during planning. A later GO can reuse vacated cells once the current batch finishes. Moving agents can still cross paths. Revisit `NavigationRegion3D` and `NavigationAgent3D` when the world needs irregular terrain, moving blockers or multiple levels. Runtime failures and dependency propagation belong to the command graph work.

## CU-005CR amendment • 2026-12-29

The session owns an immutable `LabMap` snapshot. The default footprints are constructor data. The command lab binds the initial map and handles `map_changed` on replacement. World meshes and the navigation grid use that map's footprints. Pointer hits and visibility use its same obstacle volumes. Only the grid expands obstacles by the actor radius.

Replacement rebuilds the obstacle meshes while keeping the actors, clock and history. The session refreshes perception and revokes missing cover. An active route whose recomputed polyline differs stops at its last confirmed pose and fails at the next execution check. This intentionally conservative check can also reject a newly shortened path. Pending routes are checked before departure. Reset keeps the selected board.

The lab still uses a flat floor and fixed spawns. A future door or level change should publish a coherent geometry revision to these consumers, with explicit floor identity and revalidation of affected paths, occupied slots and sightlines. Interactive doors, transitions between floors and automatic rerouting are outside this amendment.
