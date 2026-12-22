# Helper brief: F1 menu, preparation (Dec 22 2026)

The user said "swarm it". Four helpers prepare the build side by side. Each
does ONE job below and writes ONE file.

FIRST: read in full D:\mine\Agentics\Skills\skills\me\SKILL.md and
D:\mine\Agentics\Skills\skills\game-dev\SKILL.md (its references only if your
job triggers them).
READ NEXT: notes/polish/01_findings.md, then
FindingNaresh/scripts/dev/DevMenu.gd, then what your job names.
All paths are under D:\mine\Agentics\T3_Code_Works\FindingNaresh\main.

SCOPE: read only, except your one output file. Do not edit game code, tests or
any other note. Do not run the game or Godot. No git changes, no commit, no
push. Never touch *.gd.uid. No helpers of your own. No web. Nothing on C:.
BUDGET: about 10 minutes. Stop in a usable state.
KEY RULES: puzzles, saves, solo TAB, player freedom and online play must stay
as they are. Say what you read in the code and what you only suspect. The build
has not been approved yet, so you plan, you do not build.
STOP: when your file is written. Reply in under 200 words: the file path, the
three most important things, anything you could not settle.

## Job A, replay faults. Write notes/polish/plan_a_replay.md
For every item in findings section A: the cause (file and line), the smallest
fix, what else the fix could break (saves, rejoin online, the reset order), and
a check that fails today and passes after. Prefer a reset on the puzzle itself
over special cases in the menu. Cover #12 in most detail (Harbour.gd,
HarbourCrane.gd, FishingVillage.gd, checkpoint and restore_checkpoint).

## Job B, awkward moments and landing. Write notes/polish/plan_b_jump.md
Findings sections B and C: cause, smallest fix, what it could break, and a
check for each. Aim for one clean "let go of everything" step before any jump.
For landing, a rule plus per-place facing: both players side by side, facing
the thing, nothing at their noses. Give a table of the 51 places with the
facing target and the clear distance needed.

## Job C, words. Write notes/polish/plan_c_words.md
New wording for every row of every tab, name and note, old beside new. Plain
words the user reads fast, today's puzzle names, no builder's words, no code
names, no emoji. Check puzzles 12 to 16 against design/PUZZLE_CHANGES.md
sections 12 to 16 and the code. For the Story tab, also say for each of the 26
rows that do not move you where the players, van and Naresh should be, using
places that exist. Propose which raw places to hide.

## Job D, the play sheet. Write notes/polish/plan_d_sheet.md
A full replacement for notes/TEST_PUZZLES.md, 1 to 16, checked against the
code and hints in Story.gd and the puzzle scripts, not against old notes. Plain
steps with landmarks, "you should see" lines, how to reset with F1. No compass
points, no code names. End with a list of what was wrong in the old sheet, and
any in-game hint that does not match the puzzle (for part 2, do not fix).
