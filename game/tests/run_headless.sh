#!/bin/sh
set -eu

project_dir=$(CDPATH='' cd -- "$(dirname -- "$0")/.." && pwd)
godot_bin=${GODOT_BIN:-godot}
log_dir=$(mktemp -d)
trap 'rm -f -- "$log_dir/engine.log" "$log_dir/output.log"; rmdir -- "$log_dir"' EXIT
trap 'exit 1' HUP INT TERM

run_godot() {
    status=0
    "$godot_bin" --headless --path "$project_dir" --log-file "$log_dir/engine.log" "$@" \
        >"$log_dir/output.log" 2>&1 || status=$?
    cat "$log_dir/output.log"
    if [ "$status" -ne 0 ]; then
        return "$status"
    fi
    if grep -Eq '^(SCRIPT ERROR|ERROR):' "$log_dir/output.log"; then
        printf '%s\n' 'Godot reported an error despite exiting successfully.' >&2
        return 1
    fi
}

run_suite() {
    run_godot --quit-after 600 --script "res://tests/$1.gd"
    if ! grep -Fxq "$2: 0 failures" "$log_dir/output.log"; then
        printf 'Suite did not report completion: %s\n' "$1" >&2
        return 1
    fi
}

run_godot --editor --import --quit
run_suite test_command_plan 'Command plan'
run_suite test_command_graph 'Command graph'
run_suite test_lab_session 'Lab session'
run_suite test_command_lab 'Command lab'
run_suite test_planning_hud 'Planning HUD'
run_suite test_hud_feedback 'HUD feedback'
run_suite test_replanning 'Replanning'
run_suite audit/test_cu003_audit 'CU-003 audit'
run_suite audit/probe_reentrant_clear 'Reentrant clear'
run_suite audit/test_cu003r_independent 'Independent scheduler'
run_suite audit/probe_cu004_pause_links 'Paused links'
run_suite test_live_commands 'Live commands'
run_suite test_live_hud 'Live HUD'
run_suite test_contacts 'Contacts'
run_suite test_contact_hud 'Contact HUD'
run_suite test_facing 'Facing'
run_suite test_facing_hud 'Facing HUD'
run_suite test_cover 'Cover'
run_suite test_cover_hud 'Cover HUD'
run_suite test_cover_reliability 'Cover reliability'
run_suite test_crisis 'Crisis'
run_suite test_crisis_hud 'Crisis HUD'
run_suite test_residence 'Residence'
run_suite test_residence_hud 'Residence HUD'
run_suite test_scenario Scenario
run_suite test_health Health
run_suite test_assistance Assistance
run_suite test_evacuation Evacuation
run_suite test_medical_reliability 'Medical reliability'
run_suite test_mission 'Mission outcomes'
run_suite test_protection 'Civil protection'
run_suite test_medical_hud "Medical HUD"
run_suite test_mission_hud "Mission HUD"
run_godot --quit-after 10 res://scenes/residence.tscn
run_godot --quit-after 10
