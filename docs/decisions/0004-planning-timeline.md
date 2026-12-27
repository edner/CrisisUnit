# ADR 0004 — Timeline editing and paused orders

Implemented for CU-004 on 2026-12-27.

## Context

A player can inspect an earlier order while a different team is selected on the map. Moving a command within a queue can invalidate every following route. Conditions also make an exact prediction of start times impossible.

## Decision

Represent each queue in submission order. Each card shows its duration and state. Shared start IDs and prerequisite IDs describe relationships across lanes. Progress uses the shared clock. The inspector holds one order ID, independent of the team selection. Reset clears both the history and the inspected ID.

The controller forwards edit requests to the plan. Before GO the player may add or remove cross-agent prerequisites. The scheduler rejects cycles and protects same-agent edges. During a pause, only a waiting order's minimum delay and condition can change. These edits preserve the compiled graph, reserved endpoints and active route progress. Changing the gate or moving eligibility into the future clears the previous gate timer. Otherwise its elapsed wait is preserved. The scheduler records timing edits and removed links as events.

## Consequences

The timeline shows sequence and duration. Card widths follow their text. Long plans scroll horizontally while agent IDs and the inspector remain visible. Cancelling a command still affects dependent orders and unreleased synchronized peers under [ADR 0003](0003-command-graph.md). Changing a path requires cancellation and a new submission during planning. Reordering and arbitrary mid-run graph edits would require rebuilding and validating routes.
