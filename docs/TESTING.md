# Testing
Run the import, 33 headless suites and ten-frame smoke tests for both scenes from the repository root in a POSIX shell with Godot 4.8 standard installed.

```sh
sh game/tests/run_headless.sh
# If Godot is not on PATH:
GODOT_BIN="/absolute/path/to/Godot" sh game/tests/run_headless.sh
```

The runner checks Godot's exit status, rejects `ERROR` and `SCRIPT ERROR` messages even on exit code zero, and requires a successful completion report from each suite. Use this command for automated validation because a direct Godot script invocation can exit successfully after a runtime error.

The suites cover the original scheduler contract, the command graph, world routing and input through the viewport. The graph suite checks FIFO exclusivity, independent progress, joins and barriers, cycle rejection, deadlines, failure propagation, selective cancellation and matching event sequences across frame sizes. The world suite covers reservation rules, group edits, route failure and replanning from an interrupted position.

The planning HUD suite drives real viewport events. It checks keyboard and pointer edits, cycle rejection, paused timing, progress, cancellation by ID, timeout reasons, scroll boundaries and reset. The graph suite also protects queue predecessors and checks changes to gate deadlines.

## CU-006D

Use the headless command above and run `sh game/tests/run_hud_review.sh` in a desktop session with GODOT_BIN set if needed. To reproduce the clean game check, extract `git archive 489b6e6 game` into an empty folder and run the same headless runner there.

- [Civil protection](../game/tests/test_protection.gd) tests public eligibility, private revalidation, cancelled and concurrent escorts, support ownership and the D1 interruption at (−4.5, −0.2). It turns all sources away, compares two hidden positions, resumes and reopens the door at four step sizes.
- [Mission outcomes](../game/tests/test_mission.gd) covers evidence, duplicate IDs, dependency order, hidden twins, all six outcomes, early closure, cancellation during handoff, Reset and defensive report copies. The full remote path compares objectives, events, duration, people and scores at 0.007, 0.017, 0.23, 0.5, 1, 2 and 10 s.
- [Mission HUD](../game/tests/test_mission_hud.gd) uses scripted simulation inputs and viewport controls for Planning, Live, early confirmation, protection, debrief, Reset and return. At 1152×720, 1920×1080 and 2560×1080 inspect frames 46–49. Check that the tracker clears the dock, the early report preserves unresolved goals and the completed report fits. The runner now exercises 11 suites per size and saves 147 frames. [Results and human walkthrough](reviews/CU-006D_TECHNICAL_REPORT.md).

## CU-006CR

[Comparison and screenshots](reviews/CU-006CR_TECHNICAL_REPORT.md) · [Regression suite](../game/tests/test_medical_reliability.gd) · [Medical HUD](../game/tests/test_medical_hud.gd)

From the repository root, set `GODOT_BIN` to the Godot 4.8 Standard executable. Run these commands separately. The first block intentionally runs the new assertions against the unmodified game from #17. Expect exit 1, 31 failed assertions and no script errors. Use the printed CU6C lines to compare preview and submit reasons, goals, response samples and queues.

```sh
base=$(mktemp -d)
git archive e8ac9b6978afe63a6f34415037abbfe8fa18a052 game | tar -x -C "$base"
git show fabe127:game/tests/test_medical_reliability.gd > "$base/game/tests/test_medical_reliability.gd"
"$GODOT_BIN" --headless --path "$base/game" --editor --import --quit
"$GODOT_BIN" --headless --path "$base/game" --quit-after 600 --script res://tests/test_medical_reliability.gd
```

The second block tests the patch. The graphical runner requires a desktop.

```sh
sh game/tests/run_headless.sh
sh game/tests/run_hud_review.sh
git diff --check fffc5a0 HEAD
git diff --exit-code d27d187 HEAD -- docs/reviews/CU-006C_TECHNICAL_REVIEW.md
```

- Check all 29 existing suites plus Medical reliability, the 400 × 4 scheduler audit, deterministic replays and both ten-frame scene smokes.
- Check 45 frames at each of 1152×720, 1920×1080 and 2560×1080. Frame 43 shows A2 occupying the first exit and A1 escorting to the alternative. Frame 44 confirms evacuation. Frame 45 shows the agent calling at 0.5 s with an unknown condition and a neutral silhouette.
- The archived review at `fffc5a0` includes six Markdown hard breaks. Comparing the entire PR to `e8ac9b6` with `--check` flags lines 3–8 of the original review. The two Git commands above check the corrections and verify the source document byte for byte.

## CU-006C

The [technical report](reviews/CU-006C_TECHNICAL_REPORT.md) maps A–L to test methods, screenshots and a manual exercise. On Godot 4.8 Standard for macOS, the base at `de8068a` passed all 24 previous suites before changes. The worktree and a clean archive of `26101da` passed all 29 suites, import and both ten-frame smoke tests. The scheduler audit compared 400 seeds at 0.25, 0.5, 1 and 2 seconds with identical traces per seed and zero violations. The same runner covers 70 cover cases, 96 crisis replays, four residence steps and eight new care steps.

Run the commands below from the root with GODOT_BIN set when Godot is outside PATH. The last command requires a desktop session.

```sh
sh game/tests/run_headless.sh
dir=$(mktemp -d)
git archive 26101da game | tar -x -C "$dir"
sh "$dir/game/tests/run_headless.sh"
sh game/tests/run_hud_review.sh
```

- [Scenario](../game/tests/test_scenario.gd) exercises larger instance bounds, non-sequential door floors, a vertical opening, new spawns and reset.
- [Health](../game/tests/test_health.gd) checks deadline guards, two independent walkers, private progression, request deduplication, assignment and fractional mission starts.
- [Assistance](../game/tests/test_assistance.gd) checks last-known information, concurrent negotiation, exclusive access, delayed failure, synchronization, pause edits and terminal outcomes.
- [Evacuation](../game/tests/test_evacuation.gd) compares the same inputs at eight step sizes. It covers interruptions, cancellation, reset, two simultaneous escorts and sequential handoffs.
- [Medical HUD](../game/tests/test_medical_hud.gd) drives actual viewport events. Inspect frames 41–44 for assessment, both panels during pause, separated silhouettes and confirmed evacuation. The complete graphical run passed 30/30, with 44 PNGs each at 1152×720, 1920×1080 and 2560×1080 and six stable pointer placements. Windows, export and a human trackpad session remain pending.

## CU-006BR

Godot 4.8 Standard on macOS, 2026-12-30. [Results and screenshots](reviews/CU-006BR_TECHNICAL_REPORT.md) compare the same tests on `1844b27` and `b446635`. To reproduce either revision without switching branches, set `GODOT_BIN` to the executable and run from the repository root. The two targeted suites are expected to fail on `1844b27`.

```sh
revision=b446635
dir=$(mktemp -d)
git archive "$revision" game | tar -x -C "$dir"
"$GODOT_BIN" --headless --path "$dir/game" --editor --import --quit
"$GODOT_BIN" --headless --path "$dir/game" --script res://tests/test_residence.gd
"$GODOT_BIN" --headless --path "$dir/game" --script res://tests/test_residence_hud.gd
```

- `_walker_floors` uses two destinations blocked only on the opposite floor. Both walkers arrive without public contacts at 0.017 s and 2 s steps. `_split_face` tries A1 and A4 after ascent, checks rejection, orders, events, headings and last submission, then accepts A1 and A2 on the same floor.
- `_house_line` opens the panel with I, checks layout, starts the call, switches floors, cycles the door and sends a reply through viewport clicks. In a desktop session run `sh game/tests/run_hud_review.sh`. Check `40-house-line.png` at each size. The bar, history and timeline must remain usable together.
- On `b446635`, `sh game/tests/run_headless.sh` passed in the worktree and clean archive, including 24 suites, 400 seeds × four steps, 70 cover runs, 96 crisis runs, four residence steps and both ten-frame launches. The graphical runner passed 27 runs and all 120 PNG dimensions matched.

## CU-006B

On 2026-12-30 both runners passed from a fresh extraction of `git archive aa7ebdb game` using Godot 4.8.stable.official.6b1d9928d Standard on macOS, Apple M4, Compatibility. The [acceptance matrix](BACKLOG.md#cu-006b-acceptance) maps behaviors to test cases.

| Run | Observed result |
|---|---|
| `sh game/tests/run_headless.sh` | Import, 24 of 24 suites, ten frames each for the residence and the lab. |
| Scheduler audit | 400 seeds × four frame steps, zero violations and identical traces per seed. |
| Replays | 70 cover combinations, 96 crisis runs and the residence scenario at four step sizes. |
| `sh game/tests/run_hud_review.sh` | 27 of 27 graphical runs. Each of 1152×720, 1920×1080 and 2560×1080 yielded 39 PNGs with matching dimensions. |

The [residence suite](../game/tests/test_residence.gd) covers all six doors from both sides, retargeting, closure across a route, active and delayed inspections, hidden movement, floor separation, overlapping landings, cancellation, return and Reset. Four step sizes exercise a shared start and an external call. The [viewport suite](../game/tests/test_residence_hud.gd) switches scenes, checks floor selection, issues commands, pauses on the stairs and returns to the lab.

Use `sh game/tests/run_hud_review.sh` with a desktop session. With CU-006BR, nine suites at three sizes produce 120 PNG files including frames 36–40 for the residence. For a human check, follow the [controls](HUD_SPECIFICATION.md#cu-006b-residence), close D1 after identification, switch floors and confirm that the last sighting stays downstairs. Try cancelling a transfer and repeating it. Compare with the [technical report](reviews/CU-006B_TECHNICAL_REPORT.md).

## CU-006A

Run from the repository root. Set GODOT_BIN to the standard Godot 4.8 executable. The graphical runner opens actual windows and writes into an ignored folder under build. The last command is a diagnostic and has no timing threshold.

```sh
export GODOT_BIN="/absolute/path/to/Godot"
sh game/tests/run_headless.sh
sh game/tests/run_hud_review.sh
"$GODOT_BIN" --headless --path game --script res://tests/audit/profile_contacts.gd
```

The [domain suite](../game/tests/test_crisis.gd) checks idle advances, fractional starts, a frame spanning the end of a round, pause while idle and during movement, synchronized orders, concurrent Talk, interruption, silence, reconnect, stale effects, terminal guards, Reset from a listener, moving ghosts and public report copies. Replays compare the same timestamped inputs across 16 seeds and six step sizes, including a step longer than the exercise. The [viewport suite](../game/tests/test_crisis_hud.gd) tests keyboard and pointer control, selected approach, commitments, scrolling area, selection, timeline, public memory and Reset at the three established sizes.

On macOS with standard Godot 4.8, the worktree and clean game archive of `460e4f4` both passed import, all 22 suites, the 400-seed scheduler audit at four steps and the ten-frame launch. The worktree also passed 24 graphical runs. See the [technical report](reviews/CU-006A_TECHNICAL_REPORT.md) for measurements, initial failures, corrections and four rendered examples.

**Manual follow-up**. Start with GO and no orders. Open Negotiate with I and click Call. Send Keep talking, pause with Tab while waiting and verify that toggling back leaves both clocks frozen. Resume, request information, then offer assistance. Check the claim against Contacts. Try Interrupt and Reconnect during a pending reply. Close the panel and watch C1 leave sight and return. Reset, start the line alongside synchronized Moves and compare the two clocks when the agents stop. Repeat Seek agreement alone to check that refusal remains possible. Record human feedback separately.

## Development integration

On 2026-12-29, both runners completed in a clean `develop/holiday-foundation` worktree at [`1d2836e`](https://github.com/edner/CrisisUnit/commit/1d2836e6baf3f1540fc083aeb77d45447af8043e) on macOS with Godot 4.8.stable.official.6b1d9928d Standard, Apple M4 and the Compatibility renderer. The [merge sequence](PROJECT_STATUS.md#development-baseline) preserved the independently revalidated tree.

```sh
git diff --exit-code f208c0d 1d2836e
sh game/tests/run_headless.sh
sh game/tests/run_hud_review.sh
```

| Check | Result |
|---|---|
| Import, headless suites and startup | 20/20 suites passed and the project ran for ten frames. No engine warnings or errors in either runner log. |
| Scheduler audit | 400 seeds × 4 step sizes (0.25, 0.5, 1, 2 s), identical event traces, zero violations. |
| Cover reliability | 70/70 replays across two initial heights, five outcomes and seven step sizes. See the [regression cases](#cu-005cr-contextual-cover-reliability). |
| Graphical automation | Seven suites passed at each of 1152×720, 1920×1080 and 2560×1080. All six native pointer placements were stable inside and outside the window. |
| Image comparison | All 93 captures had the expected dimensions. 89 matched the prior CU-005CR run byte for byte, including all 21 Cover frames. |

**Visual inspection.** The four differences were confined to hover colors. At 1152×720 they affected a timeline card in `09-sync.png` and Cancel in `10-running.png`. At 2560×1080 they affected a timeline card in `01-links.png` and Gate in `02-reordered.png`. The 1920×1080 set matched in full.

**Scope.** The rerun covered all committed suites and audit scripts. The owner reported separate independent revalidation of `f208c0d`. The original temporary cover audit script was unavailable for this run. Human trackpad checks of Peek timing, posture controls and label readability, plus Windows build and export checks, remain pending.

## CU-005CR contextual cover reliability

[Independent regression suite](../game/tests/test_cover_reliability.gd) runs after the 19 existing suites and in the graphical runner at each resolution. It uses the original lab scene, viewport events and a controlled clock. The [independent review of PR #12](reviews/CU-005C_TECHNICAL_REVIEW.md) supplied the scenarios. The original temporary `audit_cu005c_independent.gd` was unavailable. The following measurements come from our own reproduction before editing production code and from the extended regression suite.

| Check | PR #12 at `3d71490` | CU-005CR at `044c3da` |
|---|---|---|
| T-01 • A1 standing at the west corner, Pair with A1 Low delayed 5 s and A2 Stand, cancel A1 at 3 s | A2 completed. Both stood at (−5.5, 1) | A1 kept its height. A2 stopped at (−4.785787, 1) with `Destination occupied`. No remaining reservation |
| T-02a • Cancel Low 0.10 s into settlement | Only the corner retained Low | Both the corner and straight wall retained Low without protection |
| T-02b • West corner at 0.480553 s, between ticks | Low and occupancy already set | Both still unset. The 29/60 s sample commits the point, Low and occupancy together |
| T-03 • Replace the board with an empty one and pick (−2, −0.25) | Camera hit a removed wall | No mesh or hit. A ground click queues Move |
| T-04 • Lose focus on press | Peek stayed active | Done at the press instant. A paused release waits for Resume |
| T-05 • A2 aims at A1's reserved wall, Delete cancels A1 | Stale reservation error | Same pointer position now offers A2 Stand |
| T-07 • Posture availability | Button enabled with a pending order | Disabled with the reason. Preview remains editable in pause. A1 can switch as soon as A2 leaves |

The initial seven assertions failed on the base. Replay now checks both initial heights and five outcomes (waiting cancellation, waiting failure, delay, failed approach and interrupted settlement) at 0.007, 0.01, 0.03, 0.25, 0.5, 1 and 2 s. The 70 runs compare poses, occupancy, event order, times and reasons. A separate 400-seed scheduler audit checks 0.25, 0.5, 1 and 2 s. Further cases cover blocked in-place swaps, aborted and queued departures, 1 ms render samples, pause, reset and interruptions 2 ms before or after arrival and 100 ms into settlement.

Map tests inject an empty map before scene entry, restore the default, clear the walls and insert a different obstacle. They check the mesh location, nearest pick, route detour, actual contact sources, removed Peek support, an invalidated active route, Cover submission and Reset. The new obstacle originally allowed a previously accepted Move to cross it. The replacement now hides the invalid route and stops the agent at the committed pose.

**Human validation pending.** On a MacBook Air, use the trackpad to test a short tap, held Peek, focus loss and return. Verify the disabled posture control in pause and during Peek, the stationary preview after Delete and the readability of two labels during a shared exit. Automated input and screenshot review do not provide human sign-off.

## CU-005C cover

[Domain tests](../game/tests/test_cover.gd) check the western corner, approaching a wall and settling in place, directional protection, interrupted and completed observation, staged edits, failed barriers, reservation release and the two heights at a shared corner. The replay compares headings, positions, postures, contacts and events through an independent arrival and height swap at 0.01, 0.03, 0.25, 0.5, 1 and 2 s. [Viewport tests](../game/tests/test_cover_hud.gd) drive the real wall pick, zoom, selection, shortcut, layout button, timing, synchronization and reset. Desktop renders also check that the four tags remain clickable and separated from the shields and the numbered preview.

Two additional checks exposed a stale reference to the default walls and a layout overflow when Join showed four IDs. The first run failed two domain checks and one viewport assertion at all three sizes. The active map now supplies the walls, a removed wall fails a synchronized start and compact controls leave room for the second line of Join IDs.

**Shared-corner regressions.** The original control changed a future solo pose or the group formation. Immediate switches now check the torso before a simulation tick, including a group swap in place. The domain tests reject duplicate heights, a third occupant, ordinary Move to the occupied cell, an incompatible reservation and a partial swap. They also cover a delayed second order, paused edits, one member leaving and a replacement arriving. Cancelling during the last 0.25 s initially failed two assertions. The agent now keeps the reserved height at the destination without gaining protection. Two other failing checks exposed the second end of Line. Both endpoints now support a later arrival.

The first shared preview obscured A1’s label at 1152×720. Label placement now reserves the numbered circles. A graphical check caught a script error when the pointer changed the preview between layout and drawing. A later 1920×1080 run showed a stale frame while testing two markers. The capture now starts with the pointer away from the target, sends a scripted hover through the viewport, ignores unrelated pointer motion only while drawing the capture, then restores input and checks all four displayed slots. It leaves the native cursor alone. The runner rejects engine errors even if a suite prints zero failures.

**Cover preview and held Peek.** On `d515dfa` selecting all and opening Cover lowered A2’s torso. Holding the mouse did not start observation until release. The initial viewport regressions reported eight failures per size. Tests now check actual poses while opening, swapping and exiting the preview. They cover a short tap, a held mouse release on and off the button, selection changes, key repeat, focus loss, pause and Planning. The domain tests compare detection and identification, the 0.25 s cutoff, selective cancellation, Reset with reused IDs, release from a signal, a successor queued during pause and a pair held for 2.5 s at all six replay steps.

**Manual review**

1. In Live, select A1 and press Z. Point at the short visible end of the western block near `(-5.5, 1)`. Confirm the numbered point. Press O after arrival and pause with Tab. Check exposure, the stationary feet, the temporary contact and the ghost after resuming. Try cancelling Observe. Move away and check that the shield disappears.
2. Reset and select all four agents. Open Cover and check that all four remain standing. Point at the same end. Try Line with Y. A short wall must reject it without adding any orders. Return to Pair. Swap the two front heights with Shift + Z and confirm the formation still reads Pair. Compare all four markers before and after GO. Check the roster, the standing and lowered silhouettes and two support indicators. Try Line along a longer wall.
3. In Live, send A1 to the western corner with Z. Press Shift + Z to crouch in place. Select A2 standing, press Z and point at A1. Check Join A1. Try Low and confirm rejection, then Stand and confirm arrival. Select both and swap heights without another wall click. Click each label separately and check that a third agent cannot join.
4. Tap Peek for the automatic return. Hold Peek or O past 1.2 s. Check the amber shield and Held card. Release off the button and verify return to cover without another order. Repeat with a short hold and check that a new profile remains unknown.
5. Confirm that a normal click never triggers automatic cover, and that the HUD remains usable on a trackpad. Record human findings separately from the captured frames.

## CU-005R agent facing

[Facing tests](../game/tests/test_facing.gd) exercise the 60° and 90° edges on both sides, rear loss, a shared cell, unobstructed indoor lines of 5.70 and 12 units, and close obstructions. They distinguish a peripheral source from a teammate with frontal sight. They also cover orientation on bends, redirects, synchronized turns, interruption, pause, invalid group targets, edits that change the origin, reset and reacquisition. Replay compares poses, reports and order events at 0.01, 0.03, 0.25, 0.5, 1 and 2 second steps.

[Facing HUD tests](../game/tests/test_facing_hud.gd) use the real viewport and a controlled clock. They check that the model's visor agrees with the heading, that Face and the timeline pickers cannot both own a click and that a selection change during a press cannot issue a stray Move. The desktop run also clicks a displaced label. The projection of a ground click at 2560×1080 initially differed from the requested point by about 0.0014 units. Ground coordinates now use the inspector's 0.01 precision.

**Manual verification**

1. Start in Live with Tab. Select A3 and A4 together, press F and click the ground to their left in world coordinates, near `(-3, 2)`. C1 should become a ghost.
2. Select A2 and move to `(-2.5, 3.5)`. In the original CU-005, C1 at `(3, 2)` stayed hidden even on a clear line, beyond the old 4.5 limit. Press F and click at the ghost's feet. A2 should turn in place, C1 should become solid and the panel should show A2 as the source.
3. Reset and move A2 to `(-4, -2)` in Live. Inspect C3 with N twice. Expect `A2*`, Peripheral and a disabled Talk. Press F, click the C3 label and wait for the turn. Observe should now identify the civilian.
4. In Planning select two agents, set a delay with T and queue Face on a common point. Sync with B and start with Enter. Pause during the turn and check the frozen headings, then resume. Verify that the ordinary ground click still moves after Face or Esc.

## CU-005 hybrid perception

[Contact tests](../game/tests/test_contacts.gd) exercise automatic shared sight, headings and walls, unknown profiles, detached reports, last-visible position and time, observation completion, cancellation, loss, simultaneous observers, exclusive conversations and peaceful outcomes. The replay compares public reports, private states, positions, conversation counts and command events for seeds 0–7 after Reset at steps of 0.03, 0.25, 0.5, 1 and 2 seconds. This complements the separate 400-seed scheduler audit.

[Contact HUD tests](../game/tests/test_contact_hud.gd) drive the lab with viewport events and a controlled clock. They also inject a hidden change to an NPC's position and reaction, then verify that the old pose and marker remain frozen until a different agent reacquires it. A separate case interrupts a conversation out of sight. The raised arm must remain in the last-seen silhouette even when the private state returns to idle. The injection is test-only. Normal NPC movement remains deferred.

**Desktop playtest.** Reset, press Tab, select A2 and click the open tile just to the left of the central obstacle at `(-4, -2)`. Use N to inspect a new contact. Press O, wait for the profile, then send A2 back to `(-2, 2)`. The western markers should turn translucent. Confirm that panning and zooming do not move their world positions or update their last-seen time. Move A1 to the previous lookout and verify the same IDs are solid again. Select a visible label, use V to talk and pause with Tab. Space resumes. Check the result in the inspector. If it says Talk again, repeat once. Try a ghost and an agent without sight separately. Neither should create a new order.

## CU-004L live commands

The eleven previous suites remain in the runner. Two existing viewport cases explicitly return to Planning with Tab before creating a second planned round after completion. The two additional suites check the [mode contract](decisions/0005-live-command.md).

- [Live commands](../game/tests/test_live_commands.gd) verifies detours, sampled redirect origins, group reservations, rejection without partial updates, protected planned moves, explicit dependencies, queue successors, reentrant listeners, reset and barrier deadlines. A mixed plan, redirect, pause, edit and resume must yield the same event trace at 0.03, 0.25, 0.5, 1 and 2 s per step. Separately, the existing audit compares 400 seeds at 0.25, 0.5, 1 and 2 s.
- [Live HUD](../game/tests/test_live_hud.gd) injects viewport events into the real scene with controlled time. It checks Tab repeat, clicks and shortcuts, disarming unfinished picks and drags, group redirects, independent actions during a shared wait, conflict feedback, frozen progress, modifiers, explicit confirmations and layout at all three sizes.

Two regression checks initially failed during development. An observer holding the original Move could still see it as active after a redirect. A failed start check on the final agent could also allow a partial replacement. The final suite requires the original object to be terminal and compares the entire pre-submission snapshot after rejection. Both checks passed on `ac4d6c1`.

**PR #9 regression.** Select A1 and A2, press C, H, B, Enter, advance 0.1 s and pause with Tab. Select A1, press J, T, C, then resume with Space. Let the 10 s deadline expire, return to Planning and queue Observe for A3. Repeat remembering A2, which is cancelled by the cascade. Use G before the deadline as the success control. On `35e8a19` the failed and cancelled IDs remained armed and blocked the next submission. The new viewport assertions failed 12 times across three sizes. On `722f94b` they pass. Planning reports the cleared join, keeps the delay and gate, and accepts the next command. A completed source retains its link. The mode change leaves the graph, clock, positions, routes and events untouched.

For a human session on a Mac, start with A1 selected, press Tab, move with a trackpad click and redirect while moving. Add A2 with Shift, give a group destination and press Tab. Verify the freeze, queue Hold, press B, then Tab again. Try another ground click before Resume. Confirm the clock stayed frozen. Resume and verify both agents finish their moves before the shared Hold. Repeat with one busy and one free agent, then select only the free agent. Record any unintended clicks, unclear instructions or missed confirmations separately from automated results.

## CU-004R2 regressions

[HUD feedback](../game/tests/test_hud_feedback.gd) uses the real scene and viewport helpers. It disables automatic lab processing and advances the clock explicitly. Each scenario starts with A1 and an empty plan. The same cases run at all three headless sizes. The table compares the test-only commit `4a47c79` based on PR #8 with `259e4d6` at each size. The ten existing suites passed on the original base.

| Paused after 0.1 s | Before | After |
|---|---|---|
| UX-001, Move to (−4, 3) and (−4, 4), point at (0, 3), P, Right, wait one frame, move one pixel right, wait one frame, Enter | Cross, route and arrival all moved to (0, 3) | All three stay at (−3.5, 4) |
| UX-002, H O, then T C J, switch to A2 and queue O | The pause hint hid all three applied values | Next Order shows GO +1 s, Wait for G and After #2. A2 receives all three and the controls clear |
| UX-004, H O H, then Q and Shift + Backspace | #2 stayed between #1 and #3 with Cancelled and In agent queue | #1 and #3 are adjacent. History retains #2 and Removed by operator. #3 finishes |
| UX-004 after moving a fourth order twice to the left | #4 stayed between #1 and #2 | The lane shows #1, #2 and #3 followed by History and #4. #3 finishes |

Additional cases cover repeated and off-map motion, HUD motion, bad clicks followed by Enter, an out-of-bounds arrow, a deliberate left click, Esc, Reset while targeting during active progress, modifier toggles, multiple dependency IDs, rejected submissions, visible traversal, cancellation propagation, inspector colors and hover contrast. The test compares revision, clock, event identities and values, orders, dependencies, queues and positions across highlighting, navigation and rejection. The [graph suite](../game/tests/test_command_graph.gd) compares 82 conflict predictions to real edits on independent draft and paused plans. The scheduler audit replays 400 seeds at 0.25, 0.5, 1 and 2 seconds per step.

## CU-004R visual review

The runner includes [independent scheduler coverage](../game/tests/audit/test_cu003r_independent.gd) and the [paused-link regression](../game/tests/audit/probe_cu004_pause_links.gd). It also resizes a headless Godot window to 1152×720, 1920×1080 and 2560×1080. It checks input, button sizes, containment, overlap, scrolling and reset. Rendering and subjective legibility need a graphical run.

Run the following from the repository root in a local desktop session. The script finds a standard Godot.app installation on macOS or uses GODOT_BIN or godot on PATH. Leave the pointer still while the runner moves its own test window.

```sh
sh game/tests/run_hud_review.sh
```

This [capture runner](../game/tests/run_hud_review.sh) requests three window sizes. Each produces `viewport.log`, `feedback.log`, `live.log`, `contacts.log`, `facing.log`, `cover.log`, `reliability.log` and 31 PNGs in a new ignored `build/cu-004r-review/run.*` folder. Compare actual pixel dimensions in the logs with the requested sizes. The feedback suite repeats the one-pixel test with the native pointer inside and outside the window. Check for both `inside=true stable=true` and `inside=false stable=true` per size. Record a missing or unstable placement as pending even if the synthetic checks passed. Capture requires a graphical display. The helper requests a draw after layout so an occluded test window can still render the viewport.

| Frame | Review criterion |
|---|---|
| 01-links | The selected card and its explicit After link are legible across lanes. |
| 02-reordered | The inspected order remains visible after moving earlier. The active head and team selection remain identifiable. |
| 03-shared-start | Unsync is reachable. Feedback explains why removing a shared start is rejected. Check that Remove and Cancel are clearly distinct. |
| [04-retarget](screenshots/cu-004r2-retarget.png) | The amber cross, original route and confirmation instructions are visible together. Check for overlap with labels and the dock. |
| [05-modifiers](screenshots/cu-004r2-modifiers.png) | With A2 selected, the next submission and inspected A1 order are clearly separate. |
| [06-history](screenshots/cu-004r2-history.png) | #1 and #3 remain together. The History label precedes removed #2. |
| [07-picker](screenshots/cu-004r2-picker.png) | Source, Link, Cycle, Shared start, Same lane and Locked are identifiable. |
| [08-cycle](screenshots/cu-004r2-cycle.png) and [09-sync](screenshots/cu-004r2-sync.png) | Each rejection shows its own reason at the inspector. |
| 10-running and 11-finished | The header uses distinct symbols and colors. Compare Planning in 01 and Paused in 04. |
| [12-live-group](screenshots/cu-004l-live-group.png) | Live Command, Running, two active routes and redirected history are visible. |
| [13-tactical-pause](screenshots/cu-004l-tactical-pause.png) | Tactical Planning and Paused appear together. Synchronized Hold orders follow the active moves. |
| [14-live-paused](screenshots/cu-004l-live-paused.png) | Live Command still shows Paused at the same time. Resume is available and edits are locked. |
| [15-sync-conflict](screenshots/cu-004l-sync-conflict.png) | The message identifies A1 and order #1. A3 receives no partial order. |
| [16-detected, CU-005](screenshots/cu-005-detected.png) | Three additional contacts are visible before Observe in CU-005R. The linked CU-005 capture predates directional sight. Focus and agent selection remain separate. |
| [17-observed, CU-005](screenshots/cu-005-observed.png) | Observe now identifies only the frontal western contact. The panel shows the profile and source. |
| [18-last-seen, CU-005](screenshots/cu-005-last-seen.png) | The three ghosts in CU-005R retain their silhouettes and IDs. Last seen shows the round and time. Talk is disabled. |
| [19-reacquired, CU-005](screenshots/cu-005-reacquired.png) | A1 rediscovers the same contact at the test-injected position. Face restores frontal detail without another Observe. |
| [20-communicating](screenshots/cu-005-communicating.png) | A paused conversation shows the target, actor, pose and frozen progress. |
| [21-turn-paused](screenshots/cu-005r-turn-paused.png) | The synchronized group pauses mid-turn with its delay and point preserved. |
| [22-face-pick](screenshots/cu-005r-face-pick.png) | A2 faces away. C1 is a ghost. Both panels explain Face and Esc. |
| [23-a2-c1](screenshots/cu-005r-a2-c1.png) | A2 turned in place. C1 is visible again across a clear line. |
| [24-peripheral](screenshots/cu-005r-peripheral.png) | `A2*` detects C3. The panel shows Peripheral, Talk is disabled and the notice suggests F. |
| [25-cover](screenshots/cu-005c-cover.png) | A1 has arrived near the end of the wall. The shield and corner hint are visible. |
| [26-peek](screenshots/cu-005c-peek.png) | A1 observes from the same position. The shield is amber, C2 is visible and the posture button is disabled during pause. |
| [27-cover-preview](screenshots/cu-005c-cover-preview.png) | Pair shows two heights at the corner and two support points. The delay remains armed until the click. |
| [28-cover-pair](screenshots/cu-005c-cover-pair.png) | Compare the paired silhouettes and separate support labels with the preview. |
| [29-corner-join](screenshots/cu-005c-corner-join.png) | A1 crouches. A2 sees Join A1 and the standing place. |
| [30-corner-swap](screenshots/cu-005c-corner-swap.png) | A1 stands and A2 crouches after a single swap. The timeline retains each arrival. |
| [31-held-peek](screenshots/cu-005c-held-peek.png) | At 2.5 s A1 is still peeking. C2 is visible, the shield is amber, the card reads Held and the posture button is disabled. |

**Human verification remains separate.** On a Mac, repeat UX-001 using a trackpad. Rest a finger on it after the arrow, move lightly over the HUD and beyond the floor, then confirm with Enter. Repeat with a deliberate ground click and an invalid click followed by Enter. Record the cross, stored destination and arrival. Repeat UX-002 and UX-004, including a reordered removal. Check legibility, hover and the difference between inspection and team selection.

For a human playtest, run the lab in Godot. Queue Hold, Observe and Move for A1. Queue a gated Hold for A2 with C then H. Start with Enter and pause immediately. Select A1’s Observe, use L and choose A2’s waiting Hold. Detach the link, move Observe after Move, retarget Move, then remove Observe. Confirm that A1's active Hold remains intact, A2 is unaffected and the timer is frozen. Resume with Space, release A2 with G and verify arrival. Repeat once using keyboard shortcuts only. Check cancellations separately. Record commit, OS, Godot version, actual sizes, unexpected inputs, visual defects and reproduction steps in the review. Keep the reviewer in a separate worktree to avoid changing another agent’s checkout.

## CU-003R reliability checks

The same runner covers the original four suites plus [replanning](../game/tests/test_replanning.gd), the [audit](../game/tests/audit/test_cu003_audit.gd) and the [Reset probe](../game/tests/audit/probe_reentrant_clear.gd). Use separate worktrees or clean archives. The audit keeps the original fuzz, replay, lifecycle and load tests. Each finding now has a mandatory assertion. Performance figures are observations on the test machine.

| Finding | Reproduction and required result |
|---|---|
| F-01 | A start listener releases a gate at 1 s with steps of 0.25, 0.3 and 10 s. A completion listener releases a revised barrier at 1 s. Compare traces at 1/60, 0.1, 0.25, 0.3 and 10 s. |
| F-02 | An injected obstruction at 0.5 s interrupts the route at 0.5 s with steps of 0.1, 0.25 and 1 s. Compare the position with the original path at interruption, within 0.001 units. |
| F-03 | Release at 3 s precedes readiness at 4 s. Both members start at 4 s despite a 2 s gate timeout. |
| F-04 | An oscillating signal does not arm before a peer's 9 s delay. A second gate then holds the group while the first toggles. The first fails at 11 s. |
| F-05 | A failure listener sees terminal dependents and cleared previews. Reset from this listener empties the plan without a script error. Nested start requests cannot interrupt the current notification batch. |
| F-06 | During pause, stage timing, insertion, replacement, move, removal, synchronization and route changes. Reject cycles, invalid targets and active edits without changing the revision, event prefix, positions or queues. Resume on the same clock. |
| F-07 | Cancellation propagates through the FIFO suffix and records the cause ID. Removing an editable order reconnects the surviving lane instead. |
| F-08 | An explicit link can duplicate a FIFO edge. Removing that link preserves FIFO. Reordering changes only the automatic edge. |
| F-09 | A1 is already at its pad. A group Move records -1 for A1, warns the player and blocks B and J from targeting an older Observe. A fresh submission enables both targets. |

### Interpreting the original audit

The [report](reviews/CU-003_TECHNICAL_REVIEW.md) and original scripts are preserved at `36a0b15`. For comparison, extract the two original scripts outside the project and run them against the current working tree after import.

```sh
audit_dir=$(mktemp -d)
for name in test_cu003_audit probe_reentrant_clear
do
    git show "36a0b15:game/tests/audit/$name.gd" > "$audit_dir/$name.gd"
    "${GODOT_BIN:-godot}" --headless --path game --script "$audit_dir/$name.gd"
done
```

The unmodified script still prints four diagnostic markers on CU-003R. F-04 checks time 8 s before group readiness. F-07 describes the approved cancellation rule. F-08 inspects the combined compatibility property. F-09 inspects an older queue entry without invoking B/J. The regular runner directly tests the updated rules and the actual input handlers. See [ADR 0003](decisions/0003-command-graph.md).

## CU-004 graphical checks

Run the viewport suites with rendering enabled. Each run should report zero failures and produce no engine errors.

```sh
for size in 1152x720 1920x1080 2560x1080
do
    for suite in test_command_lab test_planning_hud
    do
        godot --path game --resolution "$size" --script "res://tests/$suite.gd"
    done
done
```

1. Select A2 and A4, press M and B. Use Shift + C and Shift + T on the A4 draft. Press J, select A1 and press O. Verify both IDs in After.
2. Start with Enter. Pause with Space after 1.5 seconds. Inspect A4 for its gate deadline and A2 for its waiting peer. Remove A4’s gate with Shift + C. Resume and pause again to inspect progress and A1’s prerequisite.
3. Resume to completion. Queue twelve Observe orders. Use Q and E to reach both ends of the queue. Check that labels, inspector buttons and the bottom lane remain accessible above the scrollbar. Reset and confirm empty lanes.

## CU-003 graphical checks

1. Select A2 and A4. Save with Shift + F2, select A1, then recall F2. A2 and A4 should be selected.
2. Press T and C, queue Move, then press B and J. Select A1 and queue Observe. The two moves should share a start ID and the observation should depend on both.
3. Press GO. After one second both moves should still be waiting. Press G to start them together. Pause before arrival.
4. Select A2, press X and resume. A2 should stay at the interruption point, its route should disappear and A1's Observe should be cancelled. A4 should finish normally.
5. Repeat from Reset and withhold G. Expect the condition timeout after the initial delay plus 10 simulation seconds, a failed command and cancellation of the remaining blocked orders.

## CU-002 graphical checks

Run F5 and use the [controls](HUD_SPECIFICATION.md). Repeat at 1152×720, 1920×1080 and ultrawide for readability.

1. Pan, zoom at a pad, then press Home. The pad stays under the cursor during zoom and Home restores the view.
2. Pick each agent, toggle with Shift and drag around the team. Verify the roster, rings and labels agree. A roster click must leave the queue unchanged.
3. Select A2 and click the central block. Expect a blocked message and no new order. Click its pad beyond the block to see a detour.
4. Reset, select all and queue Move, then Observe. Press GO. Moves start together and each Observe waits for its own arrival. Pause and verify that both paths and time freeze. Resume and verify arrival and path removal.
5. After completion, click open ground and press GO again. Only the new drafts run. Reset during execution and verify initial positions, selection and empty queue.

Record observed results, engine version and platform in [shared status](PROJECT_STATUS.md). A headless smoke test alone does not validate rendering. Before release run a clean checkout on Mac and Windows and capture screenshots at target resolutions.
