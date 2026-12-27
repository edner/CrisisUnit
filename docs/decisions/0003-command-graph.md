# ADR 0003 — Command graph and shared simulation time

Implemented for CU-003 on 2026-12-27.

## Context

A single earlier dependency cannot express a join across multiple agents. Starting commands separately also allows part of a synchronized group to move before a peer's route or condition has been validated.

## Decision

Keep typed orders and a pending FIFO queue per actor. Each pending predecessor is a required dependency. Collapse each synchronized start into one vertex for topological validation. Reject edits that introduce a cycle or an internal edge within a synchronized start. Validate again at GO before transitioning drafts.

Advance the simulation to successive delay, timeout and completion boundaries within each frame. Evaluate all participants before releasing a start and publish their common start time. A timed-out condition or rejected world check fails its order. Propagate cancellation iteratively through dependent orders and unreleased barriers. Once released, a barrier imposes no further coupling.

The world adapter supplies validation callbacks and applies committed transitions before the public signals. Only the world owns routes, positions and reservations. The plan records a sequence of typed events against the round clock. The HUD reads the same state and forwards input.

## CU-003R amendment — 2026-12-27

The owner approved [D-1 through D-3](../reviews/CU-003_TECHNICAL_REVIEW.md) after the independent review. These rules govern the scheduler and take precedence over earlier pause restrictions.

- **D-1.** Collapse each waiting barrier to one vertex. Arm its simulation timestamp once all FIFO predecessors, explicit prerequisites and minimum delays are satisfied. Every named gate measures its configured timeout from this shared origin. A gate that is false at or beyond its deadline fails the group. Oscillating a signal does not rearm it. A standalone order is a one-member vertex.
- **D-2.** Stage a batch against editable records and private lane arrays. A paused insertion enters WAITING. Compile the resulting pending graph, including active prerequisites. The session validates routes and reservations from the proposed lane order, retaining the exact active paths. Publish the batch once or discard it. Preserve elapsed time, round, active and historical orders and the prior event prefix. Removing the last pending order ends the round at the current time.
- **D-3.** Store the FIFO predecessor separately from explicit prerequisites. Reordering recomputes FIFO only. Cancelling still propagates through both kinds of edge and unreleased peers. Removing a draft or waiting order instead repairs the queue and requires resolving its explicit children and synchronization first.

Simulation checks run at exact command boundaries and absolute 60 Hz ticks when the world supplies an execution check. The world samples paths before checks. Commit terminal states, queue changes and world updates for the whole batch before delivering signals. Apply listener requests after delivery and revisit eligibility at the same instant. Reset takes priority over queued requests. Reject nested execution and structural edits during dispatch.

## Consequences

A delayed head blocks its own queue. Cancelling it cancels that queue's dependent suffix, which prevents movement from a stale planned origin. Terminal orders remain addressable until Reset. Each accepted edit batch advances a revision number. Consumers retain order IDs and read fresh pending records after edits. Full historical snapshots and persistent undo remain out of scope. The current event log lives in memory for the session.
