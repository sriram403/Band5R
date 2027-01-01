# Polish list: agreed improvements, to do after all milestones

Things the user has tested, **agreed to change**, and asked to leave until
every milestone is built (right now the goal is to check that what's built
works as intended, then move on). Each item says what was agreed.

**For any model working on this project:** don't build these during the
milestones. **Remind the user of this list** when all the milestones are done
(Milestone G), or whenever they ask about it. Add to it whenever the user
agrees a change "for later". When one is built, tick it and say when.

## Online co-op for #12 (user, 2026-12-12)

- [ ] After local split-screen work, handle online co-op separately at polish.
      Check shared list editing, winch, crane, rescue, save and reconnect with
      both players. Preserve shared events and local observations.

## Left from List 17, home to the nails (the user, 2027-01-01: for the final polishing stage)

- [ ] Frame rate of List 17 against List 16: the driver sees wider now. Needs the whole PC for about 5 minutes.
- [ ] Pulling away in third with the clutch slipped a lot stalls (`wheel_clutch`; two fixes failed: bare test map next).
- [ ] Walking out the second way at the crossing, the car just misses the walker (`l14_crossing`).
- [ ] Things bounce off the gap between the front seats and take up to 3 s to lie still.
- [ ] Two far cars overlapped once, 500 m away. A car hit the standing van from behind once (older version).
- [ ] The ground lies over the home road in 12 places (`l10_bump`); a thrown thing misses the bin and a tyre cannot be picked
      out again (`l7_bin`). Both likely real.
- [ ] The automatic test driver, not the game: turning up P2's drive without a blinker takes nearly all its time; it pulls out
      of P1's gate without looking (1 of 4 whole drives); the nails with other cars 8 of 9, the van bumps a car at the start.
- [ ] Sort the other failing older tests: `python tools/t.py doubtful`, each one: old test or real fault?

## Travelling with Naresh (user, 2026-12-12)

- [ ] Revisit the whole trip with [Naresh's character notes](../design/NARESH.md),
      including earlier scenes, the roads between puzzles and the drive after goodbye.
      Ask players what they miss about him. Where did they trust him, laugh with him,
      or choose to stop and look at something because he cared about it?
- [ ] Watch both players' views. Follow his gaze to a bird, hear the pause before
      his next thought, see a remembered trouble return while he stays oblivious.
      Keep some moments beautiful without a clue, reward or danger attached.
- [ ] For each co-op puzzle, watch both views separately. Ask each player for a
      shared memory of Naresh helping and a detail their partner missed. Check
      that optional jokes stay local and neither player misses essential feedback.
- [ ] Try the helper's job by hand, then time it alongside both players' work.
      Can players discover the order without menu spoilers and save time delegating?
      Try a clever shortcut. If the world allows it, the story must keep up.
- [ ] Replay interruptions. A clear order should earn trust. A blocked step should
      take one correction without losing the list. Give players time to stop a silly
      plan. Trim repeated lines or delays that turn affection into irritation.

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
- [ ] **#7 the coast watchtower: the hides' look (main thread, 2026-12-01, from job 1's pictures; the user: look waits
      for the polish stage).** From the lay-by and H2: the fallen hut wall reads as a flat grey board with a window drawn
      on (a billboard), the rowing boat as a dark red box, the low cover as a grey block, the rocks as small lumps. They
      work as cover; make them read as what they are (a broken wall with rubble and a jagged top, a clinker boat on logs,
      real rock clumps). Shots: `FindingNaresh/_shots/test_cw_place_layby.png`, `test_cw_place_h2.png`.
- [ ] **#7 the coast watchtower: where the map turns up (the user: A, 2026-12-01).** When the map's carrier is taken,
      the map appears falling at the box pile, not where they were taken, so it can read as "out of nowhere". At the
      polish stage: the keeper is seen carrying the map to the pile (the spec's first version) or dropping it there.
      Now: lean build, no carry (review #13). Files: `scripts/world/CoastWatch.gd`.

## Estuary observations, Dec 19

Private estuary14 run showed self_list.h:46 messages during teardown and
a sky radiance warning at start. Take20 also reported 47 instances and two resources at shutdown. Player 1 has a limited view of the boat behind the controls. Recheck at polish. Review close wheel
labels and hook stand from both views, and add detail to the tidal basin.

## Parked errors (the user, 2026-12-04: make it work first; non-blocking errors wait for the polish stage)

- [ ] Dec 29, List 13, the nails. When the van stops among them an empty crate can lie over the jack and the brace beside the
  flat wheel. They still work. Push crates further from the van's side (`world/NailAccident.gd` `_kick`, 1.6 m now).
  Picture: `_shots/test_opening_full_swap.png` in the nails helper's copy.
- Dec 22 #16. DONE. Frame rate on the radio mast hill, 50 to 130 (target 110).
  See jobs16/hill_speed.md. Not measured: side by side view, two controllers.
- Dec 22. Treetops 1.35 to 1.5 km off, in their fade band, can come out as
  dark blobs (the outline drawn over the leaves). Green now in normal view,
  still dark through binoculars. Try drawing the outline first.
- Dec 22. Looking south east from the mast still makes about 4,080 draw calls
  (was 10,256). Barn and thicket pieces lead. Join them if more is needed.
- Dec 22 #16. Old mast run without a window: script error in
  Homecoming._end_card after the home scenario. File not changed by #16.

- Dec 21 #15. appdata/tunnel15/walk1.log. Sky radiance warning on load,
  self_list errors after the daylight shot at shutdown. No failed checks.
  Check the viewing angle over the lamp wheel and how much of the near
  bell label is hidden when Naresh stands at the box.

- [ ] #13. Dec 13 salt_heaps had mirror camera interpolation warnings.
  The earlier split-screen captures reported 7 to 9 resources still in
  use at exit. No failed gameplay check attributable to those warnings.

- [ ] Dec 13. QuayWalker chased P1 against the cab wall in the staged
  rescue12_20261213_115703_19184 walk. See stuck_4_creature_QuayWalker.png.
  Recheck cab approach and pursuit during polish.
- [ ] Dec 13, local harbour. Rendered walks report five resources still in use
  on shutdown. See signal12_20261213_110938_17516. The low part of the
  kingfisher dive is hidden behind the safety rail. Check the view at polish.
  Closely spaced horns share a reply. Revisit if separate replies are wanted.


- Dec 13 harbour_save headless appdata/port0.log, port1.log. During the
  scene reload PlayTest.send_window_behind pumped events before Boot
  had built its overlay (Boot.gd:723). Resolved by skipping the window
  helper when headless. finalport0.log has no script errors.
- Dec 13 operation12_20261213_104245_18456. Seven resources still in use
  at recorder exit. Game gone, video verified. GUIDE label overlaps the
  hold prompt at close range around 1:09. Revisit during polish.

- Dec 12, g22 rock12 35 s. Driver sees the crane prompt when touching its
  ladder from inside the van. _enter already rejects seated players. Check
  prompt priority and the ability to get out in tight spaces at polish.
  Harbour recordings also log realtime sky size adjustment and at exit
  57 leaked instances / seven resources still in use. All processes exited.

- Dec 12 workshop pull12, workshop12 and return12. Godot reported five resources
  still in use at exit after recording. No interrupted checks. Revisit at polish.

- Dec 12 crane pre-review, appdata/crane_smoke.log. Driving 40 fps, beach
  10 fps even with one test game. Both missed earlier in the command stage.
  No cause assigned. Other smoke checks passed.

- #12 crane gym, lift12 and handling12. Resource warnings on shutdown after
  successful recordings. Cab post partly covers ballast from the driver's seat.

- **Menu waits (user felt it, measured 2026-12-19):** Main menu / Leave to main menu rebuild the world: 4.5 s
  (scatter 1.9 s, terrain 1.0 s, undergrowth 0.6 s, landmarks 0.45 s, roads 0.3 s); Host / Join build the online
  map in 3.1-3.5 s. A Loading screen now shows at once (0.05 s). **Done 2026-12-19:** the ground and trees are kept
  between rebuilds (LevelBuilder.keep_scenery): Main menu 1.1 s, Leave 1.3 s. Still open: Host / Join 3.1 s (the
  online map is built fresh) and the first start. Check: `_local/rebuild_speed.gd`.

- 2026-12-12 #12 g22. Beach dusk split screen 21 fps alongside Naresh,
  64 fps alone vs target 110. See commands/appdata/alone12.log. Cause unknown.
  Driving 26.9 alongside, 86.3 alone. No change to the targets.

- g22 #12 2026-12-12. Real gym on exit reports ObjectDB leaks and 4-5 resources in use
  in appdata/live_run.log. Sky radiance fallback on startup. Completed recorded walk.
  Separate interactive live quit lacks a scenario summary, use client walk results.
- 2026-12-12 #12 inspection at c310cf0. During decoy_save reload Boot._input
  (Boot.gd 716) read visible on a missing overlay 14 times. All 26 checks
  passed. Empty can snagged once on ShedWalls and Naresh recovered. See
  appdata/v12inspection.log. Road recording also logged resources in use at exit.
- 2026-12-12 #11 drumroute repeat. One collision after both ramps left the drum
  3.48 m from the van filler on the second roll. The scripted walk stopped at step 6.
  Earlier two complete runs passed. Revisit aim tolerance at polish. See
  notes/boat/drum_release_result.md. Release and rolling passed the 5-step input check.
- 2026-12-12 #11, both final boat11 runs. One 0.1 m roller placement warning per run,
  all three logs tucked successfully. Check exit cleanup warnings after DONE at polish.
  The hull partly masks the splash and the gulls are small. See notes/boat/job4_result.md.


Errors and oddities seen while building that did NOT stop a feature working or fail a check. Drill into them here
at the polish stage, if still needed. Each: what, where seen, what is known.

- [ ] **Engine error `p_elem->_root` (self_list.h), 8-9 lines at a test's end** (adoption, tower; seen 4+ times:
      cw_nav, cw_map). Known (r3): reproduced with the `keeper_no_offpatch` plant (the keeper chased off its map),
      on the first unpause only; a second pause / unpause is clean. Inside the engine's physics lists, not a
      navigation line; the engine-error check's pattern is navigation-only, so it does not catch it. Details:
      `notes/adopt/adopt_result_A.md` r3.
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
- [ ] **Online co-op test: P2's view a little less smooth after merging into `main` (2026-12-10).** `tools/net_test.sh 100`
      + NetAnalyze: the smoothness CHECK fails by a hair on merged `main` (P2 walking 9.1 / 6.2 % uneven, limit 6.0 %; the van
      while P2 drives 26 / 19 % uneven, 7 steps backwards) vs Adithiya's branch alone today 4.7 %, 14 %, 0 back. Frame
      timing is identical (~140 fps both), so it is motion, not load. Merged onto main after #8 only: 5.9 % (PASS), van
      10.7 %, 5 back: a gradual nudge from the Bessi puzzles (#8-#10), not one break. Latency checks all pass (P2 13 ms,
      van 103 ms). Also: the snapshot is 1448 bytes, over ENet's 1392 (already parked in `ONLINE_FUTURE.md`).
      Next if needed: bisect #9 / #10 (`c126924`, `60d10cd`), ~4 min per run. User chose A: merge now, polish later.

- [ ] **Parked errors (tower walk, Neon trial, 2026-12-04):**
  - `TowerCreature` chasing a spotted player toward the ramp foot got stuck on the green wooden sign post
    (`@StaticBody3D@2997` at `[1380.8, 28.1, -114.2]`, Job 1 Run 1 `tower_20261204_222610_20660`) — clean walk stays
    unseen; polish later.
  - Step 15 zooms the paper map to 6.0x around `(0.5, 0.5)` before moving the pencil to Bessi, so the pin lands off the
    zoomed viewport (`Job 1 Run 3 fail_15.png`) — cosmetic polish if the zoomed view should track the pencil/Bessi.
  - P1's camera stays pitched up (`+52 deg`, facing the green roof underside) after climbing the ramp until step 15/17
    moves look (`Job 1 Runs 1-2 test_walk_fail.png`) — cosmetic polish.
  - Godot exit leaks (`12-55 ObjectDB instances were leaked at exit`, `5-6 resources still in use at exit`) and
    `Realtime Skies` radiance size / `NavPatch` GPU mesh parsing warnings — pre-existing, non-blocking.
  - Held light item (`TowerShell4`) dips into Terrain when a crouched player looks steeply down at the grass while
    walking (`Job 2 Retry 1 tower_20261204_225725_15648`, tick 23-26) — walk looks level after pickup; game-side
    pitch clamp on crouched `hold_point` parked for polish.
  - Rare 1-tick inverted `Terrain` contact normal `(-0.00, -1.00, -0.05)` on completely flat open grass at exact grid
    seam `x=1360.00` during step 11 (`Job 3 Staged 2 tower_20261204_231705_8524`, `test_navwalk_contact_live_walk_to_[1365.6,_27.8,_-107.5].png`)
    — non-reproducing on adjacent runs (`225725`, `231433`, `231839`); parked for polish (terrain seam / floor-normal
    classification in `NavBench` / `PlayTest`).
- [ ] **Parked polish items (#8 The photo at Bessi beach, 2026-12-08, `g17`):**
  - Optional gravel spur texture strip between the SE Bessi asphalt loop and the south car park west entrance (currently flat, cleared grass).
  - Optional pan-while-zoomed on the zoomed Naresh photo in `PhonePanel.gd` (currently zooms cleanly 1.0x–3.0x from center).
  - Optional small exterior cab-door icon/cord detail for the van dashboard USB phone charger (currently visible on center dash inside cab).
  - Optional saucer mesh under the teacup next to Naresh's note on the Radio Chai Stall counter.
  - [x] `DevMenu.PUZZLES` row 9 (`"The Five Roses"`) legacy blurb fixed in `#9` (`g18-neon`, 2026-12-09).
- [ ] **Parked polish items (#9 The Five Roses at Bessi beach, 2026-12-09, `g18-neon`):**
  - Suppress Naresh's generic `GO` arrival line (`"Here?"`) when he finishes walking autonomously to his packing duffel (`PackDuffel`), before `"All packed!"` (`scripts/naresh/Naresh.gd` / `Evidence.gd`).
  - Optionally clear any active world-inspection note banner the instant a player opens the phone camera viewfinder so the 8 s notebook toast doesn't linger ~0.5 s at the top of the viewfinder (`scripts/player/PlayerRig.gd`).

## #12 command playground 2026-12-12
Parked #12 playground observations. Avatars can overlap props, the crate and levers snap, and peripheral tags can clip. Check contact, animation and labels when integrating harbour assets.

- 2026-12-20 PR 8 headless localhost walk, 100 ms. ENet warned about a 1444-byte unreliable packet
  above the 1392-byte limit. Both sides finished. Check packet size during network polish.
- At the nails (l14_nails, L14_PART=leaves, once in 8 drives): two cars brush by 20 cm for a third of a second, one pulling out past one that stands behind the van. Seen Dec 30.

## Left from the mountain (2027-01-01)
- The face a driver beside them draws back on his own window does not show (`CabToys._draw_back`); guess: his glass hides it. Its check only counts strokes.
- `tools/gen/layout_check.py` holds the old lane tables.
- The driver's far left of the glass stays white up to 40 s after a giant snowball.
