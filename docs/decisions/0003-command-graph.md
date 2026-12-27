# ADR 0003 — Command graph and shared simulation time

Implemented for CU-003 on 2026-12-27.

## Context

A single earlier dependency cannot express a join across multiple agents. Starting commands separately also allows part of a synchronized group to move before a peer's route or condition has been validated.

## Decision

Keep typed orders and a pending FIFO queue per actor. Each pending predecessor is a required dependency. Collapse each synchronized start into one vertex for topological validation. Reject edits that introduce a cycle or an internal edge within a synchronized start. Validate again at GO before transitioning drafts.

Advance the simulation to successive delay, timeout and completion boundaries within each frame. Evaluate all participants before releasing a start and publish their common start time. A timed-out condition or rejected world check fails its order. Propagate cancellation iteratively through dependent orders and unreleased barriers. Once released, a barrier imposes no further coupling.

The world adapter supplies validation callbacks and consumes terminal signals. Only the world owns routes, positions and reservations. The plan records a sequence of typed events against the round clock. The HUD reads the same state and forwards input.

## Consequences

A delayed head blocks its own queue. Cancelling it cancels that queue's dependent suffix, which prevents movement from a stale planned origin. Terminal orders remain addressable until Reset. Configuration changes and new commands apply during planning. Versioned edits during execution and the advanced timeline remain future work. The current event log lives in memory for the session.
