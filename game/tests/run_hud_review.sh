#!/bin/sh
# Exercise real Godot windows and preserve frames for human review.
set -eu
root=$(CDPATH='' cd -- "$(dirname -- "$0")/../.." && pwd)
godot_bin=${GODOT_BIN:-godot}
if [ -z "${GODOT_BIN:-}" ] && ! command -v godot >/dev/null 2>&1 && [ -x /Applications/Godot.app/Contents/MacOS/Godot ]; then
    godot_bin=/Applications/Godot.app/Contents/MacOS/Godot
fi
mkdir -p "$root/build/cu-004r-review"
output=$(mktemp -d "$root/build/cu-004r-review/run.XXXXXX")
printf 'Review folder: %s\n' "$output"

run_checked() {
    log=$1
    shift
    status=0
    "$godot_bin" --path "$root/game" "$@" >"$log" 2>&1 || status=$?
    cat "$log"
    if [ "$status" -ne 0 ] || grep -Eq '^(SCRIPT ERROR|ERROR):' "$log"; then
        exit 1
    fi
}

run_checked "$output/import.log" --headless --editor --import --quit
for size in 1152x720 1920x1080 2560x1080
do
    dir="$output/$size"
    mkdir "$dir"
    run_checked "$dir/viewport.log" --resolution "$size" --quit-after 600 \
        --script res://tests/test_planning_hud.gd -- "--capture-dir=$dir"
    grep -Fxq 'Planning HUD: 0 failures' "$dir/viewport.log"
    run_checked "$dir/feedback.log" --resolution "$size" --quit-after 600 \
        --script res://tests/test_hud_feedback.gd -- "--capture-dir=$dir"
    grep -Fxq 'HUD feedback: 0 failures' "$dir/feedback.log"
    run_checked "$dir/live.log" --resolution "$size" --quit-after 600 \
        --script res://tests/test_live_hud.gd -- "--capture-dir=$dir"
    grep -Fxq 'Live HUD: 0 failures' "$dir/live.log"
    run_checked "$dir/contacts.log" --resolution "$size" --quit-after 600 \
        --script res://tests/test_contact_hud.gd -- "--capture-dir=$dir"
    grep -Fxq 'Contact HUD: 0 failures' "$dir/contacts.log"
    run_checked "$dir/facing.log" --resolution "$size" --quit-after 600 \
        --script res://tests/test_facing_hud.gd -- "--capture-dir=$dir"
    grep -Fxq 'Facing HUD: 0 failures' "$dir/facing.log"
    run_checked "$dir/cover.log" --resolution "$size" --quit-after 600 \
        --script res://tests/test_cover_hud.gd -- "--capture-dir=$dir"
    grep -Fxq 'Cover HUD: 0 failures' "$dir/cover.log"
    run_checked "$dir/reliability.log" --resolution "$size" --quit-after 600 \
        --script res://tests/test_cover_reliability.gd
    grep -Fxq 'Cover reliability: 0 failures' "$dir/reliability.log"
    run_checked "$dir/crisis.log" --resolution "$size" --quit-after 600 \
        --script res://tests/test_crisis_hud.gd -- "--capture-dir=$dir"
    grep -Fxq 'Crisis HUD: 0 failures' "$dir/crisis.log"
    run_checked "$dir/residence.log" --resolution "$size" --quit-after 600 \
        --script res://tests/test_residence_hud.gd -- "--capture-dir=$dir"
    grep -Fxq 'Residence HUD: 0 failures' "$dir/residence.log"
    run_checked "$dir/medical.log" --resolution "$size" --quit-after 600 \
        --script res://tests/test_medical_hud.gd -- "--capture-dir=$dir"
    grep -Fxq 'Medical HUD: 0 failures' "$dir/medical.log"
    run_checked "$dir/mission.log" --resolution "$size" --quit-after 600 \
        --script res://tests/test_mission_hud.gd -- "--capture-dir=$dir"
    grep -Fxq 'Mission HUD: 0 failures' "$dir/mission.log"
    for frame in 01-links 02-reordered 03-shared-start 04-retarget 05-modifiers 06-history \
            07-picker 08-cycle 09-sync 10-running 11-finished 12-live-group 13-tactical-pause \
            14-live-paused 15-sync-conflict 16-detected 17-observed 18-last-seen \
            19-reacquired 20-communicating 21-turn-paused 22-face-pick 23-a2-c1 24-peripheral \
            25-cover 26-peek 27-cover-preview 28-cover-pair 29-corner-join 30-corner-swap 31-held-peek \
            32-crisis-paused 33-crisis-partial 34-crisis-agreed 35-crisis-memory \
            36-residence 37-door-inspection 38-upper 39-study 40-house-line \
            41-assessment 42-care-paused 43-escort 44-evacuated 45-calling \
            46-objectives 47-partial 48-protection 49-debrief
    do
        test -s "$dir/$frame.png" || exit 1
    done
done
printf 'Review the 147 frames, pointer positions and actual sizes recorded in %s\n' "$output"
