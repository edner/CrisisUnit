# HUD

## CU-006D · Objectives and debrief

In **House**, select **Objectives** in the residence header. Its fraction counts resolved public objectives. The panel separates evidence from progress and stays above the timeline. Opening it closes Care and Negotiate without interrupting orders or the external line. Open either panel to dismiss Objectives. Use Tab to pause deliberately.

For a healthy civilian use Observe, Assess and Talk, then **Care → Escort**. The Contacts panel retains Protected after safe arrival. The medical path still requires Assist, Escort and Evacuate. **Complete mission** becomes available when the essential goals are resolved. **End early → Confirm end** stops unfinished work. Close the tracker to disarm confirmation.

The final report shows the last confirmed state for each known contact, any separate post-mission finding, the outcome, factors, score ceiling when applicable and scrollable events. **Reset exercise** or Shift + R restarts House. **Return to Lab** opens the original scene. [Captures and exercise](reviews/CU-006D_TECHNICAL_REPORT.md).

Original mockups remain in README: dark navy/steel, cyan selected/friendly, amber unknown, clear readable typography. Designs are conceptual.
| Region | Purpose |
|---|---|
| Top | interaction mode, simulation status, GO, pause, resume, reset |
| Left | team roster, subgroups, selected agent, readiness |
| Center | ortho world view, selection, routes, visible contacts, observed vs unknown |
| Right | contextual commands: movement, observation, interaction, communication, equipment, hold |
| Bottom | per-agent timeline, dependency links, order details, cancel, replan |
| Optional | inspect feed, manual control status, mission report |
States must use icons/text in addition to color. HUD must not reveal unobserved NPCs. Use containers and test 1152×720, 1920×1080 and ultrawide. Adjustable UI scale remains planned.

## Interaction modes

### CU-006C medical exercise

In **House**, click **Care** or press **K**. **Request medical support** becomes available after GO or the first Live action. The dispatch statement is unverified and has no target. **N** cycles team reports. The time beside the condition is the last confirmed assessment or assistance, independent of the last sighting. Hover over a disabled action for its reason.

Use **A1 → D1 → Approach → Open → GO**. Request support. Once D1 opens, click the floor just inside the garage near C1 at (−4.5, −1.5). Face the contact with F if necessary. Select **Assess**, **Assist**, **Escort** and **Evacuate** in sequence, waiting for each order to finish. Teal squares mark handoff areas. Evacuate requires available support. The timeline shows the public target and the order result. After handoff, Contacts retains confirmation and the map removes the silhouette.

**I** controls negotiation independently. Both temporary panels can cover the map. Close either panel to reach the floor. Closing a panel leaves the simulation running. Reset closes both. See the [review walkthrough](reviews/CU-006C_TECHNICAL_REPORT.md).

### CU-006B residence

Choose **House** in the lab header. **Lab** returns to the original scene. Use **Reset** before switching once the clock has started or orders exist. **Ground** and **Upper** (Page Down and Page Up) select a cutaway. G and U on the roster and contact panel identify floors. Selecting a single agent or cycling contacts with N shows the corresponding floor.

- Select A1. Click a door label or cycle doors in the top bar. D1 starts selected. In Planning, press **Approach** (M), **Open**, then **GO**. After opening, use **Inspect** for a timed observation or click open ground to move. **Close** restores the barrier when the doorway is clear.
- Select A4 and **Stairs**. In Live, use **Approach**, wait for arrival and press **Go up**. The view follows a selected agent on completion. **Go down** reverses the trip. A view change alone never transfers anyone.
- The cutaway filters agents, contact markers, routes and picking. The timeline still covers the whole team. Close Negotiate with I to uncover the map controls. [Rendered examples](reviews/CU-006B_TECHNICAL_REPORT.md).

### CU-006A external line

The **Mission** readout under Crisis Unit tracks global time. The large badge tracks the command round. A finished round can coexist with a live mission. Press **GO** or **Enter** with an empty plan to start the mission without an order. The first immediate command in Ready also starts time. Planning freezes an active mission even with no orders. Tab alone never resumes it. Use **Resume** or **Space** to continue, or **GO** for new drafts.

Open **Negotiate** with the header button or **I**. Press **Call**, select an approach and press **Send**. The panel shows the current choice even while the buttons are locked. Scroll the timestamped transcript for previous exchanges. **Last impression** reflects only a heard reply. **Unverified** and **Commitment** remain separate from the Contacts panel. **Interrupt** discards a pending reply. **Reconnect** keeps the transcript. Close or I hides the panel without ending the call.

The temporary overlay covers part of the map. The roster, Contacts, action buttons and timeline remain available. Last seen uses mission seconds even before the first order. **Reset** closes the panel, clears its history and restores Keep talking. See [rendered examples](reviews/CU-006A_TECHNICAL_REPORT.md).

### Mode controls

The header shows the interaction mode on its own button, separate from the clock. Press **Tab** or click that button to switch. Holding Tab toggles once. Switching clears an unfinished drag, link picker, destination pick or Face input. Selection, inspected card, submitted orders, routes, progress, dependencies and history remain intact.

- **TACTICAL PLANNING** is the initial and Reset mode. Entering it during execution freezes the clock immediately. Queue actions, link orders and edit drafts or waiting orders on the existing timeline. [Paused planning](screenshots/cu-004l-tactical-pause.png) keeps active routes visible.
- **LIVE COMMAND** shows Live Action and the available shortcuts. A [ground click](screenshots/cu-004l-live-group.png) issues a Move immediately. Another click redirects a free live Move from its current position. Cards mark these orders with Live. The old ID moves to History with the reason Redirected by operator.
- **Tab never confirms a plan.** Ready accepts immediate actions. Draft requires GO or Enter. [Paused in Live](screenshots/cu-004l-live-paused.png) requires Resume or Space. Until confirmation the timeline is read-only in Live and a click explains the required action. Tab returns to editing. GO and Resume enter Live. Finishing a round leaves the mode unchanged.
- **Conflicts** name the [protected agent and order](screenshots/cu-004l-sync-conflict.png). A planned order, synchronization, dependent, queued successor or ongoing Face, Hold, Talk or Observe blocks replacement for the entire selection. Select free agents to act alongside the running plan. Cancel is an explicit, separate action.

## Cover

Select agents, press **Z** or **Cover** and point at a wall or the ground next to it. The highlighted edge and numbered positions preview each destination. A red cross indicates an invalid placement. Click to commit. Esc or Z exits the pick. Ordinary ground clicks still move.

**Shift + Z** changes posture immediately for idle agents outside a Cover pick. The button names its action, **Crouch**, **Stand up** or **Swap stances** for mixed heights. The button is disabled when the domain rejects the immediate change. Its tooltip explains the conflict. A shared height becomes free when the partner actually moves.

**Cover** previews destinations. Opening, hovering, swapping or cancelling the pick leaves the agents and roster in their current poses. The notice lists the roles on arrival. Changes to reservations refresh the preview under a stationary pointer. The planned stance stays editable during pause. The numbered markers underline the low member. **Shift + Z** now changes only the planned posture, with **Swap preview** for a group and **Plan Low** or **Plan Stand** for one agent. Click the wall to submit. In Planning the order still requires GO or Resume.

**Y** or the Pair / Line button changes the group formation independently. Pair puts the front two on the same corner in opposite postures and spaces the remaining agents behind them. Away from a corner the front positions are separate. Line requires space along one edge. The roster shows each settled role. A shield marks the wall position, a bar marks Low and a hollow circle marks Support. Protection depends on the direction of the simulated event.

To join a crouched A1, select a standing A2, press **Z** and point at A1 or the same corner. Confirm when **Join A1** appears. The same height and a third arrival are blocked. Select both and press **Shift + Z** to swap heights. Each label remains individually selectable. The two silhouettes are offset visually within one logical cell.

In Live, **Observe** becomes **Peek** at an eligible corner. Use the button or **O**. A tap shorter than 0.25 s runs the regular 1.2 s observation. A longer press keeps the agent leaning until release, even beyond 1.2 s. The shield turns amber while exposed. The button reads **Peeking** and the timeline reads **Held**. Release returns the original agents, even after changing selection or dragging off the button. Releasing during pause takes effect on resume. Losing focus releases the gesture. Planning and agents away from corners keep timed Observe.

A held peek needs at least 1.2 s to identify frontal contacts on release. A shorter hold can detect a contact and leave a ghost without revealing the profile. On return the last sighting remains if nobody has current sight. Use **F** to turn in place or move to leave. See [examples and desktop checks](TESTING.md#cu-005c-cover).

## Facing

A small chevron by the feet points along the agent’s projected heading. Cyan matches the selected ring. Other agents have white chevrons. The visor is on the front and the pack is on the back. There is no sight overlay. Agents turn while moving and keep their last heading when they stop.

Press **F** or click **Face**, then click a point on the map or a visible contact label. One or more agents turn in place toward that fixed point. Live requires free agents. In Planning, Face uses the same queue, modifiers and synchronization as other actions. The inspector shows the point. Esc or F cancels the pending click. A selection change, mode change or timeline picker also ends it. After a valid submission the next ground click moves as usual.

## Contacts

The Contacts panel below Team inspects one public contact at a time. A solid amber C label indicates detection, and the focused contact has a ring. Unknown means the team sees a person but has not yet identified the profile. Agent IDs beneath the profile show current sources. An asterisk indicates peripheral sight for that agent. When all sources are peripheral, the panel shows Peripheral and F. Face the contact before using Observe or Talk. Green and Resolved mark a peaceful outcome.

When the last agent loses sight, the same silhouette remains translucent at its last visible pose and position. The label gains a question mark, the ring becomes dashed on focus and Last seen shows mission time and the round if one has started. A ghost cannot be clicked as a contact or addressed with Talk. N can inspect the stored report. A new sighting by any agent replaces it immediately, keeping the public ID and previous identification. No marker exists before first detection.

## Command lab controls

| Intent | Input |
|---|---|
| Select one | Click an agent, label or roster entry, or press 1–4 |
| Change selection | Shift + click or Shift + number toggles membership. Drag a rectangle to select, Shift + drag to add |
| Select all / clear | Select all or Cmd/Ctrl + A / Esc |
| Pan | WASD, arrows or middle-button drag |
| Zoom / recenter | Wheel at cursor or + and − buttons / Center or Home |
| Switch mode | Tab or the mode button. Planning pauses execution |
| Move | Left or right click open ground. Move or M targets each agent's training pad. Immediate in Live, queued in Planning |
| Turn in place | F or Face, then click the map or a visible contact label. Esc to exit |
| Cover | Z or Cover, then click a wall. Y switches Pair and Line. Esc exits the preview |
| Posture | Shift + Z or the stance button changes idle postures. While picking Cover it changes only the preview |
| Observe | Tap O or Observe for 1.2 s. At a corner in Live, hold O or Peek until release |
| Hold | H or Hold. Immediate for free agents in Live, queued in Planning |
| Inspect contacts | Click a visible C label, press N or click Contacts to cycle known reports. Team selection stays separate |
| Identify | Observe identifies contacts in front of each acting agent on completion after at least 1.2 s |
| Communicate | V or Talk addresses the focused contact using one selected agent with frontal sight. The inspector shows the target and result |
| Inspect | Click a card or use the inspector arrows. Q and E follow visible cards left to right, including history, then continue to the next lane and wrap |
| Edit delay / gate | Delay or Shift + T cycles 0, 1, 3 and 5 seconds from GO. Gate or Shift + C toggles the wait for G. Available for drafts and paused waiting orders |
| Add or detach a prerequisite | Inspect the dependent order. Click Link and a card in another lane, or use L, Q/E, L. Choose an existing prerequisite to detach it. Esc exits the picker |
| Change queue order | Earlier / Later or Shift + Q / E moves one slot within the inspected agent’s queue. The active head stays first |
| Remove one order | Remove or Shift + Delete / Backspace reconnects the rest of the lane. Detach explicit dependents and dissolve pending shared starts first |
| Dissolve a shared start | Unsync or U on an editable member releases the whole pending group, preserving its orders |
| Change a Move destination | Retarget or P starts at the saved endpoint. Arrows move the amber cross one cell and Enter confirms it. A click on open ground chooses and confirms the clicked cell. Esc or Exit pick abandons the edit |
| Cancel the inspected order | Cancel order, Delete or Backspace. Dependents and unreleased synchronized peers are affected |
| Execute / pause | GO or Enter starts drafts. Pause or Space enters Planning during execution. Resume or Space explicitly continues a paused round |
| Reset or Shift + R | Restore the initial view, selection, positions and headings. Clear commands, groups and conditions |
| Save / recall a subgroup | Shift + F1–F4 saves the selection. An empty selection clears that slot. F1–F4 recalls the saved agents |
| Delay the next submission | T cycles through 0, 1, 3 and 5 seconds from GO |
| Set / release a condition | C toggles the next submission's wait for G. G sets the round's release signal. The waiting limit is 10 simulation seconds |
| Start together | B links each selected agent’s last editable order at a single start barrier |
| Join dependencies | J remembers each selected agent’s last editable order. Select the recipient and queue an action to wait for all remembered orders. Press J again before queuing to clear the link |
| Cancel | X cancels the first pending order of each selected agent. Shift + X cancels the last. Both propagate to dependent orders |

## Confirmation and feedback

The header pairs the clock with a label, symbol and color. Planning uses a steel diamond, Running a cyan play symbol, Paused amber pause bars and Finished a green check. The home camera and reserved header and dock heights stay fixed.

**Destination.** During Retarget, keyboard panning pauses. Pointer motion alone never moves the cross, including motion over panels, outside the floor or on window focus. The mouse takes control through a ground click. An invalid click or an attempt to step beyond the map leaves the previous cross visible. The inspector explains the rejection and Enter cannot submit a fallback cell. Move the cross with an arrow, click a valid cell or exit. Changing the inspected card, resuming and resetting disarm the picker. The original route stays in place until the world accepts the replacement.

**Next order.** The Planning panel shows clickable T, C and J controls. Armed values appear in amber with the delay from the start of the round, the G requirement and all remembered one-based IDs. They stay visible during planning pauses, agent changes and rejected submissions. Tab preserves these values. A successful planned submission consumes them. Live commands ignore them. GO and Reset clear them. A failed, cancelled or removed prerequisite invalidates the whole remembered join. When returning from Live, Planning explains the cleared join and keeps the armed delay and gate. Successfully completed prerequisites remain valid. Shift + T and Shift + C edit the inspected card independently.

**Timeline.** Each lane shows the actual active and pending queue, then a History separator and terminal cards by stable ID. The white outline identifies inspection and retains the state text and color. The filled cyan roster button identifies team selection. Remove stays amber and Cancel stays coral on hover. Remove repairs the queue and keeps the ID and removal reason in History. Cancel interrupts dependents and unreleased synchronized peers. Only an independent Live Move accepts redirection.

**Links.** Edit drafts and paused waiting orders. The picker marks the source, valid Link targets and existing Unlink targets, including same-lane explicit links made with J. Locked, Same lane, Cycle and Shared start badges explain impediments. Inspect a candidate to read its reason. A rejected choice returns to the source and explains the problem next to the inspector. The [read-only query](decisions/0004-planning-timeline.md) respects FIFO and synchronized starts. Only accepted edits change the schedule.

Hover over Team or Queue Action for more shortcuts.

The [original CU-004 timeline](screenshots/cu-004-plan.png) keeps four agent labels fixed while cards scroll horizontally. Read each lane from left to right. Width follows content. The duration and progress bar show simulation time. Card numbers are one-based. Sync identifies a shared start and After lists prerequisites. Hover for full details. The inspector shows the current blocker, remaining wait, completion time or failure and cancellation reason. See [paused gate](screenshots/cu-004-gate.png) and [movement progress](screenshots/cu-004-progress.png).

The roster marks selected agents with [x]. Rings and highlighted ID tags follow their positions. Direction arrows and labeled endpoints identify planned paths. Active paths shorten as agents advance. An amber message explains blocked orders. See [planned routes](screenshots/cu-002-routes.png) and [blocked target](screenshots/cu-002-blocked.png).
