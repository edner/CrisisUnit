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
| Add / remove a prerequisite | Inspect the dependent draft. Click Link order and a draft in another lane. With the keyboard, press L, choose with Q or E, then L again. Esc stops picking |
| Cancel the inspected order | Cancel order, Delete or Backspace. Dependents and unreleased synchronized peers are affected |
| Execute / pause | GO or Enter starts drafts. Pause, Resume or Space toggles the clock during execution |
| Reset or Shift + R | Restore the initial view, selection and positions. Clear commands, groups and conditions |
| Save / recall a subgroup | Shift + F1–F4 saves the selection. An empty selection clears that slot. F1–F4 recalls the saved agents |
| Delay the next submission | T cycles through 0, 1, 3 and 5 seconds from GO |
| Set / release a condition | C toggles the next submission's wait for G. G sets the round's release signal. The waiting limit is 10 simulation seconds |
| Start together | B links the last draft of each selected agent at a single start barrier |
| Join dependencies | J remembers the last draft of each selected agent. Select the recipient and queue an action to wait for all remembered orders. Press J again before queuing to clear the link |
| Cancel | X cancels the first pending order of each selected agent. Shift + X cancels the last. Both propagate to dependent orders |

Hover over Team or Queue Action for shortcuts. T, C and J apply to the next accepted submission. Shift + T and Shift + C edit the inspected order independently of team selection.

The [timeline](screenshots/cu-004-plan.png) keeps four agent labels fixed while cards scroll horizontally. Read each lane from left to right. Width follows content. The duration and progress bar show simulation time. Card numbers are one-based. Sync identifies a shared start and After lists prerequisites. Hover for full details. The inspector shows the current blocker, remaining wait, completion time or failure and cancellation reason. See [paused gate](screenshots/cu-004-gate.png) and [movement progress](screenshots/cu-004-progress.png).

The roster marks selected agents with [x]. Rings and highlighted ID tags follow their positions. Direction arrows and labeled endpoints identify planned paths. Active paths shorten as agents advance. An amber message explains blocked orders. See [planned routes](screenshots/cu-002-routes.png) and [blocked target](screenshots/cu-002-blocked.png).
