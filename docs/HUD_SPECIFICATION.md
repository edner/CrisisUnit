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
| Reset | Restore the initial view, selection, queue and agent positions |

The roster marks selected agents with [x]. Rings and highlighted ID tags follow their positions. Direction arrows and labeled endpoints identify planned paths. Active paths shorten as agents advance. An amber message explains blocked orders. See [planned routes](screenshots/cu-002-routes.png) and [blocked target](screenshots/cu-002-blocked.png).
