# HUD
Original mockups remain in README: dark navy/steel, cyan selected/friendly, amber unknown, clear readable typography. Designs are conceptual.
| Region | Purpose |
|---|---|
| Top | incident, objectives, simulation status, pause |
| Left | team roster, subgroups, selected agent, readiness |
| Center | ortho world view, selection, routes, visible contacts, observed vs unknown |
| Right | contextual commands: movement, observation, interaction, communication, equipment, hold |
| Bottom | per-agent timeline, dependency links, GO, pause, cancel, replan |
| Optional | inspect feed, manual control status, mission report |
States must use icons/text in addition to color. HUD must not reveal unobserved NPCs. Use containers and test 1152×720, 1920×1080 and ultrawide. Full timeline editing, prerequisite tooltips and adjustable UI scale remain planned.

## Command lab controls

| Intent | Input |
|---|---|
| Select one | Click an agent, label or roster entry, or press 1–4 |
| Change selection | Shift + click or Shift + number toggles membership. Drag a rectangle to select, Shift + drag to add |
| Select all / clear | Select all or Cmd/Ctrl + A / Esc |
| Pan | WASD, arrows or middle-button drag |
| Zoom / recenter | Wheel at cursor or + and − buttons / Center or Home |
| Plan Move | Left or right click open ground. Queue move targets each agent's training pad |
| Execute / pause | GO starts drafts. Pause, Resume or Space toggles the clock during execution |
| Reset | Restore the initial view, selection and positions. Clear commands, groups and conditions |
| Save / recall a subgroup | Shift + F1–F4 saves the selection. An empty selection clears that slot. F1–F4 recalls the saved agents |
| Delay the next submission | T cycles through 0, 1, 3 and 5 seconds from GO |
| Set / release a condition | C toggles the next submission's wait for G. G sets the round's release signal. The waiting limit is 10 simulation seconds |
| Start together | B links the last editable order of each selected agent at a single start barrier |
| Join dependencies | J remembers the last editable order of each selected agent. Select the recipient and queue an action to wait for all remembered orders. Press J again before queuing to clear the link |
| Cancel | X cancels the first pending order of each selected agent. Shift + X cancels the last. Both propagate to dependent orders |

During a pause, the existing action buttons and map clicks can submit waiting orders. B and J reject an actor who skipped a Move because they were already there. Submit a new order for that actor first. Queue identifies a FIFO predecessor and After identifies explicit prerequisites. Batch editing and reordering are available through the [plan API](COMMAND_SYSTEM.md).

Hover over Commands for shortcuts. T, C and J apply to the next accepted submission. The queue shows one-based order IDs, shared start IDs, delays, conditions, dependencies and failure or cancellation reasons. The advanced timeline is planned for CU-004.

The roster marks selected agents with [x]. Rings and highlighted ID tags follow their positions. Direction arrows and labeled endpoints identify planned paths. Active paths shorten as agents advance. An amber message explains blocked orders. See [planned routes](screenshots/cu-002-routes.png) and [blocked target](screenshots/cu-002-blocked.png).
