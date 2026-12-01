#!/bin/sh
# Run the Godot console build with the same C:-avoiding data redirect as
# Play.bat. Extra arguments go straight to Godot, e.g.
#   tools/run_game.sh --resolution 1600x900 -- --playtest
MPG="$(cd "$(dirname "$0")/.." && pwd -W 2>/dev/null || pwd)"
MPG_DATA="${MPG_DATA:-$MPG/appdata}"
export APPDATA="$MPG_DATA"
export LOCALAPPDATA="$MPG_DATA/local"
# A quiet test game (--playtest without --show / --headless) must never take the user's keyboard (the user,
# 2026-12-01): Godot activates its window ~4 s before any game script runs, so tools/focus_guard.ps1 starts first
# and hands the keyboard straight back. Plant focus_grab (test only): no guard, to prove tools/method/focus_check.sh.
case " $* " in
*" --show "* | *" --headless "* | *focus_grab*) ;;
*" --playtest"*)
	ready="$MPG_DATA/focus_guard_ready_$$"
	mkdir -p "$MPG_DATA"
	rm -f "$ready"
	powershell.exe -NoProfile -NonInteractive -ExecutionPolicy Bypass -WindowStyle Hidden \
		-File "$MPG/tools/focus_guard.ps1" -Seconds 40 -Ready "$ready" > /dev/null 2>&1 &
	i=0
	while [ ! -f "$ready" ] && [ $i -lt 50 ]; do sleep 0.1; i=$((i + 1)); done
	rm -f "$ready"
	;;
esac
exec "$MPG/tools/godot/Godot_v4.7.1-stable_win64_console.exe" --path "$MPG/FindingNaresh" "$@"
