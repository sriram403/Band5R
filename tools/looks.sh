#!/bin/sh
# Take the pictures listed in appdata/looks.json (scenario "looks") and put
# them on one sheet: appdata/tmp/looks.jpg. A first argument names the sheet.
D="$(cd "$(dirname "$0")/.." && pwd)"
rm -f "$D"/FindingNaresh/_shots/test_look_*.png
"$D/tools/run_test.sh" looks 2>&1 | grep -E "ERROR|FAIL|test desktop|failure|gd:|compile" 
python - "$D" "${1:-looks}" <<'PY'
import sys, json, os
from PIL import Image
d, name = sys.argv[1], sys.argv[2]
if d.startswith("/"): d = d[1].upper() + ":" + d[2:]
rows = json.load(open(d + "/appdata/looks.json"))
ims = [d + "/FindingNaresh/_shots/test_look_%s.png" % r["tag"] for r in rows]
ims = [i for i in ims if os.path.exists(i)]
sheet = Image.new("RGB", (1800, 506 * ((len(ims) + 1) // 2)))
for k, i in enumerate(ims):
    sheet.paste(Image.open(i).convert("RGB").resize((900, 506)), ((k % 2) * 900, (k // 2) * 506))
sheet.save(d + "/appdata/tmp/%s.jpg" % name)
PY
