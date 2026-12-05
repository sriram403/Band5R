"""Adoption builder 2 (B1, B2, R9, leftovers; 2026-12-03): add this job's check rows to tools/method/v8_manifest.json
(once; a row already there is left alone). python tools/method/add_b_rest_rows.py"""
import json
import os

HERE = os.path.dirname(os.path.abspath(__file__))
P = os.path.join(HERE, "v8_manifest.json")
ROWS = [
    {"row": "adopt/stage_worn", "kind": "live+compare", "walk": "stage_worn", "plant": "stage_no_wear",
     "test": "B1: a fresh stage_worn run (STAGE_SHOTS=3), then STAGE=1 AUTOQ=0 FROM_POINT=<fresh>/3 --from step 4: the stage "
             "check PASS (P2 wears TowerBox2: held '', in_box, box TowerBox2) and `stage_cmp_check.py same <fresh> <staged> 3 4` "
             "PASS (hands / box over the step and at its end, the box's landing, events with receipts, the keeper's path). "
             "Plant stage_no_wear (picked up, not worn): executes, STAGE BAD on p2.in_box / box / held before the step's first "
             "input (no step line). (added 2026-12-03, adoption B1)"},
    {"row": "adopt/cmp_total", "kind": "offline", "test": "python tools/method/stage_cmp_check.py total: the archived S1' pair "
             "(tools/method/fixtures/stage_cmp, tower step 10): the walk-total line is not a step outcome -> lines SAME; never "
             "SAME without receipts. Plant env CMP_TOTAL_OLD=1 FAILS. (added 2026-12-03, adoption B2)"},
    {"row": "adopt/cmp_events_old", "kind": "offline", "test": "python tools/method/stage_cmp_check.py phantom: the archived "
             "S4-16 pair (ghat step 16): the tool names the staged-only `cool104` and never calls the step SAME (no receipts "
             "in the old runs -> UNRESOLVED). (added 2026-12-03, adoption B2)"},
    {"row": "adopt/cmp_events", "kind": "live+compare", "walk": "ghat", "plant": "stage_ev_fresh",
     "test": "B2: a fresh ghat producer (STAGE_SHOTS=15, STOP_AFTER step 16) and a staged retry of step 16: "
             "`stage_cmp_check.py same <fresh> <staged> 15` PASS (events SAME with both receipts) and the release's "
             "field-by-field logger check PASS. Plant stage_ev_fresh (the logger left empty at the release, the old way): "
             "STAGE BAD 'event logger state differs from the point' on any point (the phantom cool104 itself shows only on a "
             "point whose cool-down ended in the step before: the archived rs2 pair, row adopt/cmp_events_old). "
             "(added 2026-12-03, adoption B2)"},
    {"row": "adopt/cmp_controls", "kind": "offline", "test": "python tools/method/stage_cmp_check.py controls <fresh> <staged> <i> "
             "on a clean pair with an event in step i (copies in appdata/tmp/cmpctl): the pair SAME; an event dropped (row + "
             "receipt) DIFFERENT; changed DIFFERENT; lost (row gone, receipt kept) UNRESOLVED; the observer receipt deleted "
             "UNRESOLVED; the end state deleted UNRESOLVED. (added 2026-12-03, adoption B2)"},
    {"row": "adopt/stage_capblows", "kind": "live", "walk": "ghat", "plant": "stage_no_capblows",
     "test": "B2 finding: a staged ghat point restores the van's cap_blows (the game save drops it; the ghat compares it "
             "with its own _cap_blows_seen, so a second blow must bring the Problem back). Staged step 16: stage check PASS "
             "and the compare SAME. Plant stage_no_capblows (left at 0): STAGE BAD 'van.cap_blows: 1.0 vs 0'. (added 2026-12-03)"},
    {"row": "adopt/stage_temp", "kind": "live", "walk": "ghat", "plant": "stage_temp_drift",
     "test": "B2 finding: the van is not held, so its temperature runs on through the 0.48 game s hold; the release sets it "
             "back to the point's and checks it (before: cool104 at 103.8 vs 104.0, DIFFERENT). Plant stage_temp_drift (not "
             "set back): STAGE BAD 'van.temp at the release'. (added 2026-12-03)"},
    {"row": "adopt/hold_every_tick", "kind": "live", "walk": "stage_worn", "plant": "stage_hold_blip",
     "test": "R9: the staged hold is compared with its start EVERY tick (coolant, held litres, keeper pos / state / "
             "suspicion, hands, box, inputs, messages). Plant stage_hold_blip (coolant +0.1 at hold tick 10, back at 20): "
             "STAGE BAD 'van.coolant 1.0 -> 1.1 (hold tick 10)' while the old ends-only compare logs none. (added 2026-12-03)"},
    {"row": "adopt/kp_path", "kind": "live+compare", "walk": "stage_worn", "plant": "stage_kp_perturb",
     "test": "R9: python tools/method/stage_cmp_check.py kp <fresh> <staged> 3: the keeper's path sampled every 0.25 game s in "
             "both arms, apart <= 0.5 m at every matched age. Plant stage_kp_perturb (the restored keeper moved 2 m along its "
             "facing at the release, after the stage check) -> 2.0 m apart -> FAIL. (added 2026-12-03)"},
    {"row": "adopt/old_default", "kind": "offline", "test": "R9: python tools/method/old_default_check.py <staged run>: the "
             "run.json receipt of the OLD path's choice (plain default + explicit --from through the rv1 gate, fresh fallback "
             "included) under the run's own identity, re-decided now -> the same. --doctor (the choice flipped) FAILS. Run it "
             "before the next run of that walk. (added 2026-12-03)"},
    {"row": "adopt/snag_verdict", "kind": "live", "walk": "snagsmoke", "plant": "snag_verdict_old",
     "test": "leftover: snagsmoke step 4 replays SnagWatch.surface_verdict on C0's archived tower snag "
             "(fixtures/snag_c0_tower_9_1.json): floor-angle faces are support -> 'piece' (the loose shell). Plant "
             "snag_verdict_old (floor counted) -> 'mixed' -> FAIL. (added 2026-12-03)"},
    {"row": "adopt/snag_query", "kind": "live", "walk": "snagsmoke", "plant": "snag_query_old",
     "test": "leftover: snagsmoke step 3 stands P1 and a still body on the creature layer 32 into the held box, then moves "
             "the box 3 m off: the let-go's last held snapshot names Player1 AND CreatureLayerProbe (every body, full mask). "
             "Plant snag_query_old (the item's own mask 1|2|8|16|64 leaves layer 32 out) -> FAIL. (added 2026-12-03)"},
    {"row": "adopt/snag_shot", "kind": "live+log", "walk": "snagsmoke", "plant": "shot_inside_old",
     "test": "leftover: python tools/method/snag_shot_check.py <snagsmoke run>: every snag side picture's camera outside "
             "any body ('camera inside: nothing'; the placement ray hits from inside). Plant shot_inside_old (the old ray): "
             "picture a starts inside the van (Camper) -> FAIL. (added 2026-12-03)"},
]

# appended as TEXT, one row per line, before the rows list closes: the file is laid out by hand (a json.dump rewrote
# every row; restored, 2026-12-03)
txt = open(P, encoding="utf-8", newline="").read()
m = json.loads(txt)
have = {r["row"] for r in m["rows"]}
new = [r for r in ROWS if r["row"] not in have]
nl = "\r\n" if "\r\n" in txt else "\n"
end = txt.index(nl + ' ],' + nl + ' "dropped"')
add = "".join("," + nl + "  " + json.dumps(r, ensure_ascii=False) for r in new)
txt = txt[:end] + add + txt[end:]
json.loads(txt)                      # still valid JSON
with open(P, "w", encoding="utf-8", newline="") as f:
    f.write(txt)
print("added", len(new), "rows; total", len(json.loads(txt)["rows"]))
