# Polish list: agreed improvements, to do after all milestones

Things the user has tested, **agreed to change**, and asked to leave until
every milestone is built (right now the goal is to check that what's built
works as intended, then move on). Each item says what was agreed.

**For any model working on this project:** don't build these during the
milestones. **Remind the user of this list** when all the milestones are done
(Milestone G), or whenever they ask about it. Add to it whenever the user
agrees a change "for later". When one is built, tick it and say when.

`[ ]` agreed, not started · `[~]` being built · `[x]` done

## Test sheets

- Screenshots in the test sheets: **dropped** (the user, 2026-10-05): the
  recorded walkthrough videos replace them (`notes/TESTING_METHOD.md` v5).

## Puzzles

**Almost every puzzle needs a few changes (the user, 2026-10-05): to be
discussed together some other time.** Don't change puzzles before that
talk; P1 below is the one already agreed. **The talk started 2026-10-05:**
each puzzle's changes (asked, proposed, agreed) are in
`design/PUZZLE_CHANGES.md`.

- [x] **P1. Barn maze (W2): give the guide a job during the hay dust**
      *Replaced 2026-10-08 by puzzle #3's rework (`design/PUZZLE_CHANGES.md` #3):
      the snow replaces the dust and the hay blower; Naresh's sketch replaces the plan.*
      (user, 2026-09-26). Now, when the dust blows over the middle, the guide
      on the loft balcony can only stand and wait while the walker talks.
      Agreed: option 3, both of these:
      1. The dust comes from an old **hay blower in the loft** that starts up;
         the guide goes inside and stops it (holds its crank a few seconds)
         while the walker carries on alone by the landmarks.
      2. A **plan of the maze** pinned up on the balcony: walls and the
         landmarks (red gate, scarecrow, blue drum, cart), no route, drawn
         faint so watching the maze is easier while you can see it. With the
         dust down, the walker describes where they are ("by the scarecrow,
         the gate behind me") and the guide finds it on the plan and guides
         from there until the dust settles.
      Files: `FindingNaresh/scripts/puzzles/BarnMaze.gd` (dust in
      `blow_dust`), the loft in `LevelLandmarks._barn`; test `t_maze`.

- [ ] **The passenger films the jump (the user, 2026-11-04: "later on the
      polishing phase").** From the ramp proposal, S3: the passenger holds up
      a phone during the jump, and the clip can be watched afterwards. Files:
      `puzzles/RampJump.gd` (launch and landing are detected there).

- [ ] **The HUD as a whole (the user, 2026-11-09, Q2: "polish the UI as
      well, we'll talk then").** For now (#6): the TEMP / COOL bars and the
      "ENGINE HOT" banner hide while a Problem is interested (heat shows only
      on the dash needle and the grille steam), and come back otherwise. At
      the polish phase: talk through the whole HUD (bars, banners, prompts,
      the breath bar) with the user. Files: `ui/PlayerHUD.gd`.
- [ ] **A creature stands ~1.5 s against an obstacle before it side-steps (referee note, 2026-12-03, adoption r1c).**
      Seen with the tower keeper at the chimney's corner. Lifting it the moment it snags would remove the pause, but
      it would then slide round with no side-step (a change to how creatures look when blocked). Talk it through at
      the polish phase. Files: `scripts/creatures/Creature.gd` (`_unstick`).

## Parked errors (the user, 2026-12-04: make it work first; non-blocking errors wait for the polish stage)

Errors and oddities seen while building that did NOT stop a feature working or fail a check. Drill into them here
at the polish stage, if still needed. Each: what, where seen, what is known.

- [ ] **Engine error `p_elem->_root` (self_list.h), 8-9 lines at a test's end** (adoption, tower; seen 4+ times:
      cw_nav, cw_map). Known (r3): reproduced with the `keeper_no_offpatch` plant (the keeper chased off its map),
      on the first unpause only; a second pause / unpause is clean. Inside the engine's physics lists, not a
      navigation line; the engine-error check's pattern is navigation-only, so it does not catch it. Details:
      `adopt` `notes/adopt/adopt_result_A.md` r3.
- [ ] **A crouched player's held box rides on the ground** (adoption C1, tower step 10: `held Terrain` on 539 / 539
      ticks; it sweeps loose shells). A game question: should a crouched carrier's box ride clear of the ground?
      Referee's pick: not now (make it work first); the walk works round it test-side. Picture:
      `adopt/FindingNaresh/_shots/test_navwalk_contact_live_walk_to_[1366.2,_27.8,_-106.0].png`.
- [ ] **The tower view's frame-rate verdict** (spec adopt §7 / §10 named one; no threshold or verdict measured yet;
      r2's cw_place gives 1,041 drawn frames in 18.8 wall s). GPT review finding 7, parked by the referee (make it
      work first): measure the tower view with both nav profiles at the polish stage.
- [ ] **A recorded (movie) run ends with an "objects leaked at exit" warning** that normal runs don't print (adoption
      r3, the keeper chase clip). Under the engine-error rule a recorded run would fail that check. Not chased.
- [ ] **The ghat walk's note step: no "[E]" prompt in 1 of 4 fresh test-bot runs** (adoption job). Fix only if it
      shows up in the user's own testing (also in `notes/TODO.md`, Polish stage).
