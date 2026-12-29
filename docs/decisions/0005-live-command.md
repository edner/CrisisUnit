# ADR 0005 — Live commands and tactical planning

Implemented for CU-004L on 2026-12-28.

## Context

An operator needs to move a free agent while a synchronized plan is executing. Replacing an active route without consulting its queue can invalidate a later move or release a dependent too early. Starting a draft or unpausing the simulation as a side effect of changing input modes can execute unconfirmed orders.

## Decision

The scene controller owns the interaction mode. The command plan owns simulation time and per-agent queues. Start and Reset in Tactical Planning for compatibility with the planning lab. Tab or the header button changes mode. Entering Tactical Planning freezes a running round immediately. Leaving it never starts or resumes anything. GO or Enter explicitly starts drafts. Resume or Space explicitly resumes a paused round. Both enter Live Command. Finishing a round leaves the interaction mode unchanged. Selection, group definitions, pending modifiers and inspection survive a mode change. Unconfirmed pickers and incomplete pointer gestures are disarmed.

| Current state | Tab into Live Command | Explicit action |
|---|---|---|
| No pending orders | Ready for a new immediate submission | Click ground or choose an action |
| Draft orders | Keep drafts parked and retain reservations | GO or Enter starts the plan |
| Paused round | Keep the clock frozen and the timeline read-only | Resume or Space continues that round |
| Executing round | Live input is already available | Tab or Pause freezes and returns to planning |

In Live Command the session expands a click into the same grid routes, group offsets and reservations used by planning. The scheduler accepts a restricted batch of independent insertions. An idle agent accepts a new action. Only a standalone immediate Move can yield to another Move. An active planned command, a shared start, a queued successor or an explicit dependent protects its lane. A blocked member rejects the entire selection. Explicit cancellation remains a separate operation with the existing cascade semantics.

The scheduler stages the affected lanes privately, compiles the graph and checks every new departure before the session publishes routes. A redirect retires the old ID with the reason `Redirected by operator` and starts a new ID at the sampled position. All participants share a timestamp and one revision. Listeners see the whole committed batch. Unrelated active paths, waits and the existing round clock survive. The same 60 Hz checks and event boundaries advance all movement. A command issued with no open round begins a new one under the usual clock rules.

## Future RTS/FPS handoff

`CommandPlan.control_state(actor)` reports ownership of a lane. `can_dispatch()` and `accepts_live(actor, action)` restrict immediate commands. The session validates the actor selection and the world. CU-009 can use this boundary to request exclusive manual input for one agent, require explicit resolution of protected orders, and reconcile the sampled position and pending routes before returning control to RTS. Other agents stay on the shared clock. Camera perspective and input ownership remain separate decisions. This change implements no FPS input, camera or second movement loop.

## Consequences

Planning edits still use the [paused edit contract](0003-command-graph.md). The [timeline](0004-planning-timeline.md) keeps stable IDs, including redirected moves. Session history grows with redirects until Reset. Reservations cover positions and destinations. Agents may still cross along their paths. The [test guide](../TESTING.md#cu-004l-live-commands) records the handoff, rollback and replay checks.
