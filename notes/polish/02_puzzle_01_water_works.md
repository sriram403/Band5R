# Final polish, part 2, puzzle 2: the coolant, at the water works (the file name has the old number)

User, Dec 22 2026: "we gonna polish one last time of each puzzle this should
also cover the text and messages we get the hints, the puzzle flow, nothing
major but lot of minor intricate details, let's do this the same way one thing
at a time". On Dec 22 the user picked A: start with the water works, in a new
thread.

The 16 puzzles go in journey order, one at a time. Each waits for the user's OK
before the next one starts.

## This stage: play and propose, change nothing in the game

1. Read what the puzzle is today: design/PUZZLE_CHANGES.md section 1,
   scripts/puzzles/CoolingStation.gd, the coolant and pour_coolant steps in
   scripts/story/Story.gd, notes/TEST_PUZZLES.md puzzle 1.
2. Play it in watched runs as two players, from F1, Puzzles, row 1. Also from
   the drive in, where the hose bursts, to the coolant poured in and driving on.
   Do the wrong things too: valve at the wrong time, needle out of the green, no
   jug, one player walking off.
3. Collect every word a player meets, in order: goals, hold H hints, notes,
   prompts, pop-ups, what the sound and the machines tell them. For each: is it
   true, short, in Naresh's voice where he wrote it, seen at the right moment,
   readable from where you stand?
4. Look at the flow: what each player does each minute, any dead wait, anything
   unclear, anything that does not show it worked. Small details, not a redesign.
5. Pictures from both players' eyes of each key moment, looked at one by one.
6. Send a short list of what to polish, then numbered A / B questions with a
   pick and a time for the build. Stop for the answer.

## Known already

- The play sheet found no wrong step in puzzle 1, by reading only.
- F1 row 1 starts it clean: tank, valves, crates, oil can, torches, phones.
- Hints that are wrong in other puzzles are listed at the end of
  notes/polish/plan_d_sheet.md (parts 3 and 4). Leave those for their own turn.

## After the answer

Build within the time the user picks. Every fault gets a check that fails with
the fault put back. Rerun menu_replay, puzzle_resets and the water works tests.
Short video. Then the user's OK, then puzzle 2.

## Proposal, Dec 22 22.27 IST, awaiting the user's answers

The user capped this stage at 5 minutes. All texts were read in the code, one
scripted walk and one set of stills were run. Not played: the drive in, the
relief valve bang, one player walking off, the oil can carried to the van,
driving on.

Seen in the game (S) or read in the code (R):

1. S. Hold H gives the whole solution at once, all steps, before any note is read.
2. S. Tank full: the turbine text and the tank text come in the same moment, the
   second replaces the first. Nobody reads about the turbine and the lamps.
   PowerLine.power_on, then CoolingStation._solve.
3. S. The dark level glass runs through the words SLUDGE and COOLANT MIX.
4. S. No jug near: it names only P2's house, never the old can on the bench.
   The tap says the same.
5. S. A valve turned under pressure with the blue tank empty: no word at all, and
   it uses up the long first explanation (gulps counts before the check).
6. S. Opening the hot radiator says "wait until the hissing stops". With the hose
   split it never stops (hiss 0.4 at 60 C, engine off).
7. S. Goal says "The engine is boiling!" until the tank is full.
8. S. Tank full, the pump still says "Pump (press as the lever comes up)".
9. R. An empty oil can at the radiator says "The jug is empty".

Pictures: FindingNaresh/_shots_b/test_live_ww_*.png.
Questions sent: hints by step, goal by step, the can, the build time.

## Build, Dec 22, started 22.33 IST, limit 13 min with the video

User "B, A": 13 min with video; hint by step, goal by step, nudge to look round the pump house.

Built: all nine. Checks ww_polish 0 failures, all nine planted faults caught;
waterworks, puzzle_resets, menu_replay, power and story 0 failures. The old can
to the van and driving on are now played by ww_polish; the drive in and the
relief valve by waterworks. Not checked: online play.
Video appdata/videos/wwpolish.mp4 (tools/live/make_wwpolish.py). The door, the
nearly full tank and the missing jug are set by code in it.
Awaiting the user's OK and push yes, then puzzle 2.

## Round 3, Dec 22, started 23.10 IST: the blockage

Design and as built: design/PUZZLE_CHANGES.md section 1, round 3. The user
finished it, but had to ask how to clear the pipe.

## Round 4, Dec 22, started 23.45 IST, limit 20 min: the mistake teaches the kick

User: teach through the world, and through a mistake they later repeat on
purpose, no hint on the screen. "your picks, 20 min, start the build", then
"swarm it".

Built: a small clot in the glass from the start. B slips once, the partner pumps
on, B turned back with the needle up shoots the clot through and costs blue
water; gently it wobbles. The same scratch on the dial and on valve B's stop, an
old splash by the glass. No text gives it away, hold H only says to look around
the yard and the pump house. Steady pumping with B turned away now climbs.
Details: design/PUZZLE_CHANGES.md section 1, round 4.

Checks: ww_block 0 failures at 23.49. ww_clot (new), its five planted faults and
the other water works tests: see the final line RESULTS R4 in
notes/CHANGE_LEDGER.md. Not checked: online play, real first-time
players, how it sounds.
Video appdata/videos/wwclot.mp4 (tools/live/make_wwclot.py). The door, the valves and the blue tank's level are set by code in it.
Approved by the user Dec 23, push approved too. Then puzzle 2.
