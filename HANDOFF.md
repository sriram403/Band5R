# LIVE STATUS Jan 2, 2027. The traffic round is built and joined; they play the nine toys next, then the windmill.
- The user plays `join13/Play.bat` (press New game): branch `mountain` (copy `join19`). Pushed as its own branch 2027-01-02 (their yes). Not in main: their yes first, then `tools/regression.sh mountain`.
- In it: 26 points and three new mechanics, design/ROUND_2027-01-02.md: nails and jams keep moving, phone messages between players, P2's house seen from the nails, big snowball, lift that loops, tub behind the van and on the lift, ladder in the wood.
- What was built, tested and not: top of notes/CHANGE_LEDGER.md. Known faults: notes/TODO.md.
- Way of working since 2027-01-01: every puzzle or mechanism first as a small thing on the Try list, the user says fun or not, then it goes into the world. FUN FIRST: design/FUN.md.
  Claude builds; GPT and Gemini only give ideas.
- They played it on 2027-01-02 and said: "let's do the traffic thing next, then windmill". No verdict on the single parts was given.
- **NOW: the traffic round is done**, branch `traffic` (local, on top of `mountain`), copy `join19`; in the Play copy `join13` (detached at the same commit). Results, what broke and what is not tested: top of notes/CHANGE_LEDGER.md. Open faults: notes/TODO.md.
  They play the nine on the Try list and say keep, change or out; the kept ones are the base, variations come on top.
  After their next play read the new queue line in join13/appdata/FindingNaresh/logs (`[nails] ... van at`): it shows whether the handbrake was off.
  Helpers and this thread run on claudeWork since 15:58; the old claudeAgent helpers in m-* and t-red are not to be restarted.
  Played 17:00: all understood but the hard toll, which is simpler now. Three normal jams and the windmill are on top of the Try list. Waits for keep, change or out.
- NEXT: the windmill toy, copy m-seat (`r3-walk`, c7b13f72): it walks in the real game, two red points and the planted faults left: notes/TODO.md. NO test game until the user says they are done playing (it lagged, 16:47). Then the longer old list (`t.py old`, 16 min), before anything goes into main.
- Beside the traffic, without running games until the traffic is done (PC full; the user: "if we can cramp this as well, then good to go"), copy m-seat `r3-walk`: the windmill, picked A "take it for a walk", first in a test place of its own with nothing but the puzzle. Plan: top of notes/polish/03_puzzle_02_windmill.md; brief: "walk" in the round file. Still open: frame rate with the denser wood (quiet PC, ask the user first).
- Only the newest state stands here, replaced each time. Before: notes/archive/HANDOFF_until_2026-12-31.md.
