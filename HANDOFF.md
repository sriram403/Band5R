# LIVE STATUS Jan 2, 2027. The user's list after their second play is built and joined; they play it next.
- The user plays `join13/Play.bat` (press New game): branch `mountain` (copy `join19`). Pushed as its own branch 2027-01-02 (their yes). Not in main: their yes first, then `tools/regression.sh mountain`.
- In it: 26 points and three new mechanics, design/ROUND_2027-01-02.md: nails and jams keep moving, phone messages between players, P2's house seen from the nails, big snowball, lift that loops, tub behind the van and on the lift, ladder in the wood.
- What was built, tested and not: top of notes/CHANGE_LEDGER.md. Known faults: notes/TODO.md.
- Way of working since 2027-01-01: every puzzle or mechanism first as a small thing on the Try list, the user says fun or not, then it goes into the world. FUN FIRST: design/FUN.md.
  Claude builds; GPT and Gemini only give ideas.
- They played it on 2027-01-02 and said: "let's do the traffic thing next, then windmill". No verdict on the single parts was given.
- **NOW: the traffic round**, branch `traffic` (local, on top of `mountain`), copy `join19`. Mode: swarm (whole run). Jobs: design/ROUND_TRAFFIC_2027-01-02.md.
  Five helpers started 15:22, each in its own copy, hand in by 16:10: m-ball `r3-light`, m-lift `r3-bend`, m-tub `r3-toll`, t-red `r3-queue`, m-wheel `r3-rhythm`.
  15:58: the personal Claude account ran out (back 19:30). The main thread now runs on claudeWork and the user said "continue"; light, queue, lorry and windmill got new helpers on claudeWork in the same copies. Never restart the old claudeAgent helpers there.
  Joined so far: rhythm complete (cc778faf), lorry easy + medium (bdbf5449), toll easy + medium (52417fb0), light medium only (0029a93a).
  Then: join here, each part's own check on the joined game, a second reader, `t.py old`, ledger, into join13 only when the user is not playing, the play link.
  m-wheel's old uncommitted test edit is kept in `FindingNaresh/patches/`, beside the copies.
- Beside the traffic, without running games until the traffic is done (PC full; the user: "if we can cramp this as well, then good to go"), copy m-seat `r3-walk`: the windmill, picked A "take it for a walk", first in a test place of its own with nothing but the puzzle. Plan: top of notes/polish/03_puzzle_02_windmill.md; brief: "walk" in the round file. Still open: frame rate with the denser wood (quiet PC, ask the user first).
- Only the newest state stands here, replaced each time. Before: notes/archive/HANDOFF_until_2026-12-31.md.
