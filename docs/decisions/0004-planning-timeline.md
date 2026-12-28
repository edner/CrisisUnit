# ADR 0004 — Timeline editing and paused orders

Implemented for CU-004 on 2026-12-27.

## Context

A player can inspect an earlier order while a different team is selected on the map. Moving a command within a queue can invalidate every following route. Conditions also make an exact prediction of start times impossible.

## CU-004R amendment — 2026-12-27

The [scheduler amendment](0003-command-graph.md) and [revalidation R-01](../reviews/CU-003R_REVALIDATION.md) supersede the editing limits below. Show the actual pending FIFO order with stable card IDs. The inspector addresses a single order independently of team selection. Allow planning edits while paused on WAITING orders. The controller sends an intent to the existing graph or world API and rereads the plan after validation. Discarding an invalid edit preserves the clock, prior events, active progress and original route previews.

Make Remove and Cancel separate controls. Remove repairs the lane, preserves history and rejects unresolved references. Unsync explicitly releases an entire pending start group. Detaching a user link preserves any coincident FIFO constraint. Cancel still propagates through dependent orders. Keep the route picker exclusive with the link picker and let Escape exit without deselecting the team. Keyboard users can choose a cell and confirm it without a mouse.

## Initial CU-004 decision (historical)

Represent each queue in submission order. Each card shows its duration and state. Shared start IDs and prerequisite IDs describe relationships across lanes. Progress uses the shared clock. The inspector holds one order ID, independent of the team selection. Reset clears both the history and the inspected ID.

The controller forwards edit requests to the plan. Before GO the player may add or remove cross-agent prerequisites. The scheduler rejects cycles and protects same-agent edges. During a pause, only a waiting order's minimum delay and condition can change. These edits preserve the compiled graph, reserved endpoints and active route progress. Changing the gate or moving eligibility into the future clears the previous gate timer. Otherwise its elapsed wait is preserved. The scheduler records timing edits and removed links as events.

## Initial consequences (historical)

The timeline shows sequence and duration. Card widths follow their text. Long plans scroll horizontally while agent IDs and the inspector remain visible. Cancelling a command still affects dependent orders and unreleased synchronized peers under [ADR 0003](0003-command-graph.md). Changing a path requires cancellation and a new submission during planning. Reordering and arbitrary mid-run graph edits would require rebuilding and validating routes.
