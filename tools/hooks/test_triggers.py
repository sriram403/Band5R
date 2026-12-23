"""PreToolUse hook (.claude/settings.json): the first time in a session that a command starts a test, a walk or a
recording, put the few rules that are easy to forget in front of the model. Once per session, then silent (it used to
repeat on every run, with a resume rule that no longer held; rewritten 2026-12-23)."""
import json
import os
import re
import sys

TEXT = ("Testing (notes/TESTING_METHOD.md): run the change's own scenarios, not a set. Is the user playing? Then start "
        "no game. Run in the background, wait for the end, look at the pictures, read the failures. "
        "Scenarios done must equal scenarios asked. A video for the user is a --fresh take that you watched first.")
STARTS = r"(?:^|[;&|(\n])\s*(?:\w+=\S*\s+)*(?:bash\s+|sh\s+)?(?:\S*/)?tools/(?:run_test|play_walk|record_walk|looks|run_game)\.sh"


def main() -> int:
    try:
        data = json.load(sys.stdin)
    except ValueError:
        return 0
    cmd = str((data.get("tool_input") or {}).get("command", ""))
    if not re.search(STARTS, cmd, re.M):
        return 0
    seen = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "appdata", "tmp", "hook_seen.txt")
    sid = str(data.get("session_id", ""))
    try:
        with open(seen, encoding="utf-8") as f:
            if sid and sid in f.read().split():
                return 0
    except OSError:
        pass
    try:
        with open(seen, "a", encoding="utf-8") as f:
            f.write(sid + "\n")
    except OSError:
        pass
    print(json.dumps({"hookSpecificOutput": {"hookEventName": "PreToolUse", "additionalContext": TEXT}}))
    return 0


if __name__ == "__main__":
    sys.exit(main())
