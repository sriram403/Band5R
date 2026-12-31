#!/bin/sh
# Take the pictures listed in appdata/looks.json (scenario "looks") and put
# them on one sheet: appdata/tmp/looks.jpg. A first argument names the sheet.
# Exit code: the run's (tools/run_test.sh), or 5 when a picture is missing.
D="$(cd "$(dirname "$0")/.." && pwd)"
rm -f "$D"/FindingNaresh/_shots/test_look_*.png
python "$D/tools/t.py" --draw --shots=_shots looks
rc=$?
python - "$D" "${1:-looks}" <<'PY'
import sys, json, os
from PIL import Image
d, name = sys.argv[1], sys.argv[2]
if d.startswith("/"): d = d[1].upper() + ":" + d[2:]
rows = json.load(open(d + "/appdata/looks.json"))
ims = [d + "/FindingNaresh/_shots/test_look_%s.png" % r["tag"] for r in rows]
gone = [i for i in ims if not os.path.exists(i)]
ims = [i for i in ims if os.path.exists(i)]
if gone:
    print("looks: %d picture(s) missing: %s" % (len(gone), ", ".join(os.path.basename(i) for i in gone)))
if not ims:
    sys.exit(5)
sheet = Image.new("RGB", (1800, 506 * ((len(ims) + 1) // 2)))
for k, i in enumerate(ims):
    sheet.paste(Image.open(i).convert("RGB").resize((900, 506)), ((k % 2) * 900, (k // 2) * 506))
os.makedirs(d + "/appdata/tmp", exist_ok=True)
sheet.save(d + "/appdata/tmp/%s.jpg" % name)
sys.exit(5 if gone else 0)
PY
sheet=$?
[ $rc -ne 0 ] && exit $rc
exit $sheet
