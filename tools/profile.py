"""Which function takes the time: python tools/profile.py <log of a run with --engine="-d --profiling">  [rows]
The engine writes the cost of every function once a second; this adds those seconds up (the last block, the whole run, is left out)."""
import collections, re, sys
from pathlib import Path

text = Path(sys.argv[1]).read_text("utf-8", "replace")
rows = int(sys.argv[2]) if len(sys.argv) > 2 else 40
parts = re.split(r"^FRAME: ", text.split("ACCUMULATED", 1)[0], flags=re.M)[1:]


def add_up(title, some):
    own, whole, calls = (collections.Counter() for _ in range(3))
    for p in some:
        for m in re.finditer(r"^\d+:(\S.*?)\n\s*total: ([\d.]+)/\S+ %?\s*self: ([\d.]+)/.*?calls: (\d+)", p, re.M):
            k = re.sub(r"^.*/|::\d+(?=::)", "", m[1])
            whole[k] += float(m[2]); own[k] += float(m[3]); calls[k] += int(m[4])
    n = max(1, len(some))
    print(f"== {title}: {n} samples, {1000 * sum(own.values()) / n:.2f} ms of script in each")
    for k, v in own.most_common(rows):
        print(f"{1000 * v / n:8.3f} ms own  {1000 * whole[k] / n:8.3f} with what it calls  {calls[k] / n:8.1f} calls  {k}")


took = lambda p: float(p.split()[1])
add_up("building", [p for p in parts if took(p) > 1.0])
add_up("playing", [p for p in parts if took(p) < 0.06 and "Boot._physics_process" in p])
