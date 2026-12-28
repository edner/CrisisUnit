# HUD
Original mockups remain in README: dark navy/steel, cyan selected/friendly, amber unknown, clear readable typography. Designs are conceptual.
| Region | Purpose |
|---|---|
| Top | incident, objectives, simulation status, GO, pause, resume, reset |
| Left | team roster, subgroups, selected agent, readiness |
| Center | ortho world view, selection, routes, visible contacts, observed vs unknown |
| Right | contextual commands: movement, observation, interaction, communication, equipment, hold |
| Bottom | per-agent timeline, dependency links, order details, cancel, replan |
| Optional | inspect feed, manual control status, mission report |
States must use icons/text in addition to color. HUD must not reveal unobserved NPCs. Use containers and test 1152×720, 1920×1080 and ultrawide. Adjustable UI scale remains planned.

## Command lab controls

| Intent | Input |
|---|---|
| Select one | Click an agent, label or roster entry, or press 1–4 |
| Change selection | Shift + click or Shift + number toggles membership. Drag a rectangle to select, Shift + drag to add |
| Select all / clear | Select all or Cmd/Ctrl + A / Esc |
| Pan | WASD, arrows or middle-button drag |
| Zoom / recenter | Wheel at cursor or + and − buttons / Center or Home |
| Plan Move | Left or right click open ground. Move or M targets each agent's training pad |
| Queue other actions | Observe or O, Hold or H |
| Inspect | Click a card or use the inspector arrows. Q and E cycle through order IDs and reveal the card |
| Edit delay / gate | Delay or Shift + T cycles 0, 1, 3 and 5 seconds from GO. Gate or Shift + C toggles the wait for G. Available for drafts and paused waiting orders |
| Add or detach a prerequisite | Inspect the dependent order. Click Link and a card in another lane, or use L, Q/E, L. Choose an existing prerequisite to detach it. Esc exits the picker |
| Change queue order | Earlier / Later or Shift + Q / E moves one slot within the inspected agent’s queue. The active head stays first |
| Remove one order | Remove or Shift + Delete / Backspace reconnects the rest of the lane. Detach explicit dependents and dissolve pending shared starts first |
| Dissolve a shared start | Unsync or U on an editable member releases the whole pending group, preserving its orders |
| Change a Move destination | Retarget or P starts a cell picker. Click open ground or use arrows and Enter. Esc or Exit pick abandons the edit. The amber cross marks the candidate cell |
| Cancel the inspected order | Cancel order, Delete or Backspace. Dependents and unreleased synchronized peers are affected |
| Execute / pause | GO or Enter starts drafts. Pause, Resume or Space toggles the clock during execution |
| Reset or Shift + R | Restore the initial view, selection and positions. Clear commands, groups and conditions |
| Save / recall a subgroup | Shift + F1–F4 saves the selection. An empty selection clears that slot. F1–F4 recalls the saved agents |
| Delay the next submission | T cycles through 0, 1, 3 and 5 seconds from GO |
| Set / release a condition | C toggles the next submission's wait for G. G sets the round's release signal. The waiting limit is 10 simulation seconds |
| Start together | B links each selected agent’s last editable order at a single start barrier |
| Join dependencies | J remembers each selected agent’s last editable order. Select the recipient and queue an action to wait for all remembered orders. Press J again before queuing to clear the link |
| Cancel | X cancels the first pending order of each selected agent. Shift + X cancels the last. Both propagate to dependent orders |

Edits apply to drafts and paused waiting orders. Q/E traverses stable IDs, while the lane shows the actual queue sequence. An active order keeps its path and timing until completion or explicit cancellation. A Removed card remains in history. Cancel also stops dependent orders. A rejected edit leaves the schedule intact and shows an amber notice. When choosing a destination, arrows move the cross by one map cell, keyboard panning pauses and Enter confirms the cell. A rejected destination keeps the picker open. Changing the inspected card, resuming or resetting disarms it.

Hover over Team or Queue Action for shortcuts. T, C and J apply to the next accepted submission. Shift + T and Shift + C edit the inspected order independently of team selection.

The [original CU-004 timeline](screenshots/cu-004-plan.png) keeps four agent labels fixed while cards scroll horizontally. Read each lane from left to right. Width follows content. The duration and progress bar show simulation time. Card numbers are one-based. Sync identifies a shared start and After lists prerequisites. Hover for full details. The inspector shows the current blocker, remaining wait, completion time or failure and cancellation reason. See [paused gate](screenshots/cu-004-gate.png) and [movement progress](screenshots/cu-004-progress.png).

The roster marks selected agents with [x]. Rings and highlighted ID tags follow their positions. Direction arrows and labeled endpoints identify planned paths. Active paths shorten as agents advance. An amber message explains blocked orders. See [planned routes](screenshots/cu-002-routes.png) and [blocked target](screenshots/cu-002-blocked.png).
