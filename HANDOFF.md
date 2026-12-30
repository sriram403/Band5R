# LIVE STATUS Dec 30, evening IST. List 16 (the back of the van open and real, mirrors, nails, P2's drive) is joined on branch `list16`, copy `join13`. Local, NOT in main, NOT pushed (ask).
The user plays it from join13/Play.bat. What was built, tested and is open: "List 16" in notes/CHANGE_LEDGER.md; their words: notes/polish/07_list_16.md.
Online comes last of all, once the whole game is finished (the user). Branch `l16-online`.
NEXT: the talk about moving to UE5 (nothing built for it), then their play and changes.

# LIVE STATUS Dec 30, 17.41 IST. List 15 is joined on branch `list15`, copy `join13`. Local, NOT in main, NOT pushed (ask).
The user plays it from join13/Play.bat. What was built and tested: "List 15" in notes/CHANGE_LEDGER.md; their words: notes/polish/06_list_15.md.
Whole run (opening_full): last three, 17.31 to 17.39: the nails came in all three, two clean to the end. One could not turn into P2's drive (3 failures): an oncoming car and the van stood nose to nose at the turn.
FIRST OPEN: the cars at the nails can lock up for good after the van has left (TownCar2 at 17 m waited for the Lorry, both ways stood behind it, run of 17.31). In every whole run the test van drives near the middle of the road at samples 263 to 297 and is hit head-on: test driver or road, not looked at. l15_doors fails 1 or 2 limits when several games run at once.
OPEN FIRST (List 16): the queue at the nails can block the turning into P2's drive for 2 minutes and more (1 of 3 whole drives; ledger).
Open: wheel_clutch "third slipped a lot" (dies now; test or model?); l10_phone's passenger-lock part presses the old key; frame rate, online and the real wheel not tested. `VanSignal.MORE` stays off (nobody asked for it). P2 learns the tyre change (proposal first); the cave, the mountain road, P2's house further up wait for their word.
NEXT: their play, their changes; then the next section when they say so.

# LIVE STATUS Dec 30, 14.35 IST. Lists 13 and 14 (the opening, New game until both drive off from P2's house) are built on branch `list13`, copy `join13` next to main. Local, NOT in main, NOT pushed (ask).
The user plays it from join13/Play.bat and says what to change. What was built, what the tests found, what could break: "List 14" and "List 13" in notes/CHANGE_LEDGER.md; the user's own words: notes/polish/05_list_14.md.
Not built, waiting for their word: the cave, P2 learns the tyre change, the mountain road in manual, P2's house further up. Not tested: online, a person playing it, the real wheel.
NEXT: their play, their changes; then their yes for main (ask about tools/regression.sh: it runs older areas too, and they want only the opening), then their yes for a push.

# LIVE STATUS Dec 28, 14.55 IST. Pull request #9 (List 12 and the racing wheel, Adithiya) is merged into main and pushed with the user's yes. New rule: before anything goes into main, `tools/regression.sh <branch>`.
Names: puzzle 1 on the road = the windmill, puzzle 2 = the coolant (the place is still called the water works). The user, Dec 28.
SCOPE (the user, Dec 28, 15.33): only the opening, New game until both drive off from P2's house; fun for both all the way. No puzzles after it. New ideas are discussed and settled with the user first (papers: appdata/ideas13), then built. List 13 is being built by seven helpers in their own copies; traffic jam, P2's snow place and P1's wheel are held back until the ideas are settled.
The coolant puzzle will be replaced by a new co-op one (the user, Dec 28): PARKED, ideas in design/COOLANT_NEW.md. NOW (the user, Dec 28): they play from the beginning and name changes, first the stretch up to the windmill. The windmill puzzle gets changed too, after that; how is not decided. No games of ours while they play.
Details, faults that were there before too: "Pull request #9 merged" in notes/CHANGE_LEDGER.md. NEXT: the user plays from New game and names changes.

# LIVE STATUS Dec 26, 21.40 IST. List 12 (van repair, lost tape, keys, right-mouse gears, bonk at the windmill, any device either side, top/bottom view and phone, player 2's snowballs) is built and tested on branch pc/2026-12-25-list12, with the racing wheel work in it. Pushed for a pull request with the user's yes; not in main.
Details, open faults: "List 12" in notes/CHANGE_LEDGER.md. NEXT: the user plays from New game and says what to change; look at the easy junction on P1's way and the ramp jump's shutter.

# LIVE STATUS Dec 25, 23.35 IST. Racing wheel, pedals, gear stick and clutch are built, with a setup page and tuning in Settings. Not committed, NOT pushed (ask).
Details: "Racing wheel, pedals" in notes/CHANGE_LEDGER.md. All tests pass, online too (pretend wheel). NEXT: the user sets up the real wheel (Settings, Racing wheel, Set up the wheel) and says how it drives.

# LIVE STATUS Dec 25, late evening IST. Player 2 no longer gets a racing wheel or virtual stick as controller; Settings has "Players use" (who has keyboard / controller). Not committed, NOT pushed (ask).
Details: "Player 2 roamed by itself" in notes/CHANGE_LEDGER.md. NEXT: the user plays with their Xbox pad.

# LIVE STATUS Dec 25, 20.45 IST. Closing the window while loading now really ends the game (it ran on unseen, with sound). Pushed (the user: "make sure this bug is not on the main too").
Decided by the user: at the medium jams one player may solve it alone, for now. NEXT: they play from New game.

# LIVE STATUS Dec 25, 19.50 IST. After the user's first play with the jammed junctions: drivers no longer wait for, or shout at, nobody; new pause page. Pushed with the user's yes, together with the jammed junctions.
They had pressed Continue: an old save near P2's house, past the first jam. The first jam is seen with New game.
Details: "Drivers who shouted at nobody" in notes/CHANGE_LEDGER.md. NEXT: they play from New game.

# LIVE STATUS Dec 25, 19.16 IST. Jammed junctions are in the main game up to the windmill. Local commits, NOT pushed (ask).
P1 must solve an easy one on the way to P2; both meet two medium ones on the longer road to the windmill (the second shuts the way in); two optional ones between them. 33 variants. F1, Puzzles, "Jammed junction" jumps to one.
How it works, tests, open points: "Jammed junctions in the game" in notes/CHANGE_LEDGER.md.
NEXT: the user plays from the start. Asked: must BOTH players have a job at the medium ones? Then online (P2's PC sees nothing of it), one whole drive by keys with a video. Nothing past the windmill until they say so.

# LIVE STATUS Dec 25, 18.12 IST. Traffic v1 pushed with the user's yes ("good enough for the v1 of traffic, we still need to work on this").
In the main game now: the drivers (lines, tempers, thanks, head-on), side roads two cars wide. NOT placed in the main game yet: the knots and the three junctions (demo only; JunctionJam.auto is off).
FIRST NEXT: a short run of the main game up to the windmill with this traffic; it was only run in the demo (the user's demo was open at the push). Then: which junction goes where, their next changes.

# LIVE STATUS Dec 25, 18.05 IST. The three junctions (easy, medium, hardest) are in the traffic demo with real cars: buttons EASY, MEDIUM, HARDEST on the desk (TrafficDemo.bat). The user plays and tunes them. Local commit, NOT pushed (ask).
How it works, tests, open points: "Three junctions in the demo" in notes/CHANGE_LEDGER.md. NEXT: their changes, then which one becomes the wedding at D (my pick: hardest).

# LIVE STATUS Dec 25, 17.25 IST. Three junction puzzles (easy 5 signs, medium 9, hardest 11) on a page the user can play and tune: design/junctions/junctions.html. They tune first; then the chosen one is built at D as the wedding. knot.js = rules and solver, search.js finds new ones, page.html + `node build.js` = the page.

# LIVE STATUS Dec 25, 17.06 IST. Traffic demo: drivers speak and react to everything between them and the players, all lines in everyday speech. The user plays it next (TrafficDemo.bat). Local commit, NOT pushed (ask).
Details, tests, open points: "Drivers that speak and react" in notes/CHANGE_LEDGER.md. Rule for every spoken line: would somebody really shout this out of a car window?
NEXT: the wedding knot at D, chosen by the user 17.04 (gate 2, who does what and how it is tested, then build). WAITS FOR THEIR YES: Grandmother's Footsteps, road regulars (design/npc_ideas/plan.html); a new way to give hints.

# LIVE STATUS Dec 25, 15.01 IST. Traffic demo: drivers you can read, the small knot of three at D, side roads two cars wide. The user plays it next (TrafficDemo.bat). Local commit, NOT pushed (ask).
Details and open points: "The small knot" in notes/CHANGE_LEDGER.md.

# LIVE STATUS Dec 25, 00.20 IST. Working on the traffic alone, in its own demo (TrafficDemo.bat). The user plays it first, then says what to change. Nothing in the traffic itself changed yet. Local commit, NOT pushed (ask).
What it is, what was measured, suspects: "Traffic demo" in notes/CHANGE_LEDGER.md. Read the [yard] lines in appdata/FindingNaresh/logs after they play. List 11 is pushed (5928a04).

# LIVE STATUS Dec 24, 17.25 IST. List 11: roses only for saving, 21 petals, a bookmark on leaving (Continue on the title). Local commit, NOT pushed (ask). List 10 is pushed (cb3e103).
Numbers, tests and open points: "List 11" in notes/CHANGE_LEDGER.md. Asked: open up some empty houses for petals (a new part, needs the proposal first).

# LIVE STATUS Dec 24, 17.00 IST. List 10 (the user plays) built and tested: van sliding back on snow, floating trucks, guiding by mouse + real steering + U-turns, phone keys, silent door locks, the journal. Local commit, NOT pushed (ask).
Waiting for the user: how saving should work (roses only, or not). Numbers and open points: "List 10" in notes/CHANGE_LEDGER.md.

# LIVE STATUS Dec 24, 15.49 IST. The user is playing and sends faults (List 9 in notes/CHANGE_LEDGER.md): neutral (a thought bubble), the brace stuck in the jack, tape and batteries now outside on the right flank; a roll of tape is used up on up to four things: all built and tested. Push approved by the user 15.44.
Another game of theirs runs beside this one: low frame rates prove nothing now.

# LIVE STATUS Dec 24, 15.36 IST. Frame rate measured and raised (47 to 60 fps on the drive to town); the 20 cars are the plan. Local commit, NOT pushed (ask).
Numbers and what was tried: "Frame rate and the 20 cars" in notes/CHANGE_LEDGER.md. Next lever if needed: the rest of the draws near the town, P2's view.
Smoke was stopped by hand at the frame rate test; "the lit promenade at dusk keeps the frame rate" had failed at 73 fps before the fix: rerun it, and the rest of smoke.

# LIVE STATUS Dec 24, 15.25 IST. The truck and the fuel can fixed; l8_consequence and l8_pour pass whole. Local commit, NOT pushed (ask).
Truck: TrafficCar._load_frame never looks before `first`, and it starts 200 m before it; Lorry overrides it from `_start`.
Can: kept off the flank (FuelCan._off_flank); the tarp corner hid the filler and E put the can down (_see_past_tarp).
This closes OPEN 1, 2 and 4 of the entry below (minds went back to 17% this time; 57% once before, watch it). l5_queue and l8_gears: see CHANGE_LEDGER, "The truck and the can".

# LIVE STATUS Dec 24, 15.19 IST. List 8 tested and fixed for 10 minutes. Local commit, NOT pushed (ask).
Pass: l8_tools, l8_snow, l8_brakes, l8_map (wheel zooms right out), l8_looks (faces have colour, picture looked at), l8_ui, l7_obey.
l8_drivers: the arrogant oncoming overtaker now pulls out (9.6 s before meeting the van), the careful one does not.
OPEN 1: the truck: it thought it was 300 m behind the van, its place on the road (progress) stuck at the start of its path. Now looked up afresh in Lorry._position_on_road. STILL FAILS after that (PULL_OUT for 24 s, 15.19): print progress, _s and the van distance each second again, that is what showed the first cause.
OPEN 2: l8_consequence "slowed down: back to normal" gave 13% and 57% in two runs: chance or a fault, unknown.
OPEN 3: loading moves all through; longest still stretch 262 ms (was 885, check wants 250).
OPEN 4: l8_pour: petrol runs in from square, tyre, low, far. The can still cut 4 to 10 cm into the van while swinging over; the arc went from 0.34 to 0.46 after that run, not run. "behind": the can drops out of the hands between player and wheel, cause unknown.
OPEN 5: cause of the flat hung flat not found. l8_gears not rerun since the settings row; l5_queue not rerun since the overtaking change. Frame rate not measured.
Still from before: side-road jam by hand, reckless driver at the nails, t_lorry / t_lorry_world / l6_gearhand expect the old ways.

# LIVE STATUS Dec 24, 15.01 IST. List 8 built on main, only partly tested. Local commit, NOT pushed (ask). Last state tested more widely: 477bd38.
What: "List 8" in notes/CHANGE_LEDGER.md; the user's words: "List 8" in notes/polish/04_from_the_start.md.
Passed: l8_gears (before the settings row went into the menu), l8_brakes (60 mph: 38.9 m before, 35.2 worn, 26.4 with four discs), l8_looks.
All but one or a few checks: l8_ui (a held flat: the prompt line not back yet), l8_map (wheel out stops short of the whole valley),
l8_pour (pours from square, tyre, low, far, lip 4.0 to 4.3 cm against 4; "behind" the tarp's prompt wins over the filler; the can cuts the van while swinging over).
Changed after their run: A and D on the wave card (showed "?"), the drivers' shader (they were black shapes). Look at both.
OPEN 1: loading still freezes; the build in a thread was 2 to 3 times slower and is off (Boot.gd, planted_frozen). Next: pauses between steps in LevelBuilder.build.
OPEN 2: l8_consequence: the lorry did not get in front in 24 s and no pushy drivers when speeding, in run 1 or 2, before the last edits. Rerun.
OPEN 3: not run: l8_tools (jack marks, hanging the flat, tape tray; cause of the flat hung flat not found), l8_snow, rest of l8_drivers, l7_obey, l5_queue.
t_lorry, t_lorry_world and l6_gearhand still expect the old ways. The side-road jam and the nails: untouched. Frame rate not measured.
The user's screenshot of the stuck car never arrived.
A test whose file does not parse hangs its game and holds a turn (8 min lost today): check.sh does not compile test files. Fix that first.

# LIVE STATUS Dec 24, 14.25 IST. List 7 built on main: left/right waves, players' figures, bins, stone, hand, wheels. Local commit, NOT pushed (ask).
What and why: "List 7" in notes/CHANGE_LEDGER.md; the user's words: "List 7" in notes/polish/04_from_the_start.md.
Passed: l7_obey, l7_stone, l7_bodies, l7_bin, l7_hand, l6_wave, l6_shop, l6_nuts, enter, mirrors, l5_queue. traffic_life fails only "nothing comes or goes ... at the shed", as it did this morning (suspect the test).
OPEN 1: the jam at the side road by hand (l6_jamgame): two cars stay; auto stays false. Left/right does nothing on its cars yet.
OPEN 2: l6_wave overlapped -0.80 m in two runs, then passed (0.91 m) without a fix for it: cause unknown, watch it.
OPEN 3: l7_float: a car set down on the verge at valley_road hangs 0.21 m (3 of 894 spots); some far cars on home_lane 557 to 642 sit 0.5 m low.
OPEN 4: the general driving polish (softer braking and starting) was not done. The player still walks while steering a car aside.
OPEN 5: a held can hides the partner's face; seated hands may cover a button; pump island 3 (16 cm) stands between the van and the window.
OPEN 6: l6_nails passed the reckless driver at 13.45 and failed at 14.23: FastCar1 stood 32 s at -44 m, blocked, and the parked ones waited for it.
Likely the test: for its picture it puts P1 7 m in front of the car parked at -50, so at -43 beside the lane. Unproven: log what blocks it.
NOT run: frame rate (new figures, far wheels, bins), opening_full, network, figure in the box or knocked flying, gamepad for left/right.

# LIVE STATUS Dec 24, 13.45 IST. List 6: players wave any stuck car; standstill and nails fixed. Local commit, NOT pushed (ask).
What and why: "List 6, the ten minutes" in notes/CHANGE_LEDGER.md. Passed: l5_queue (longest stand 4 s), l6_nails but one check (OPEN 3).
OPEN 1: l6_wave: "the two never overlap" -0.80 m (truck mid-turn, hatchback behind), cause unknown, check first; its set-up also waves the truck while it still moves.
"one in its lane too" was a wave that lingered (TrafficCar.wave, _waved = 0): fixed at 13.45, only compiled.
OPEN 2: l6_jamgame by hand still FAILS with JunctionJam._faces_hatch in (13.46): two cars stay, the van's lane is not free. auto stays false until it passes whole.
OPEN 3: l6_nails "the parked ones get in, turn round and go home (1)": one of two within the test's 62 s, 2 of 3 runs; passed once.
Not tested: hazards and horn of stuck drivers, a pushy driver who is stuck. The rest below still holds; its OPEN FIRST and OPEN 1 are done.

# LIVE STATUS Dec 24, 13.26 IST. List 6 built and joined on main, NOT pushed (ask). Waits for the user's play.
What, why and the faults found while joining: "List 6" in notes/CHANGE_LEDGER.md. The user's words: "List 6" in notes/polish/04_from_the_start.md.
Joined in the work folder agent-a9e6804e73f575435, tested there, then brought into main. Results: the ledger's last lines on List 6.
OPEN, FIRST: l5_queue fails on the joined game: a real standstill on the home road before the works (SlowCar3 stood 109 s, the van got to 451 of 505
in 118 s). It ran with the unseen solid cars already fixed. Log: agent-a9e6804e73f575435/appdata/playtest_b/runs/seg_1.log.
The last l6_jamgame by hand: white car, lorry, grey car and van leave, hatch and pickup stay (0.46 m apart); 45 s is the test's wait.
OPEN 1: nobody tries the nails any more (l6_nails, "one reckless driver has a flat", fails 4 of 4 since the approach slowdown NailStop.top and
DriverMood.wanted near the nails; passed before them, when the arrogant one crossed unharmed). It takes the turn-round instead: log why (_give_up, _turn_before, FenceEye).
OPEN 2: the jam at the side road. Parked cars moved 1.1 m back, white one stops 7.6 m short (JunctionJam._limit). JunctionJam.auto is false: no jam forms by
itself until l6_jamgame passes whole, both by hand and left alone. By hand from F1, "The traffic jam". auto's own start (_try) has never been run.
Passed on the joined game: van_crash, l6_overtake, l6_jam, l6_fastroad, l6_face, l6_face_more, l6_horn, l6_indicator, l6_fences, l6_mud, traffic_life,
l6_yard_gate, l6_through, l6_shop, station; in GYM=base l6_gears, l6_gearhand. The loading page and wheel nuts: tested before joining only.
NOT run: opening_full, frame rate (measure on a quiet PC: many new rules per car), two PCs, smoke. No video made.
Nothing of List 6 is sent online yet.
Work folders of List 6 (nine) are merged: ask before removing, with the older ones.
NEXT: 1. the user's play. 2. the push question. 3. the frame rate. 4. the journal question (save free or a Rose).

# LIVE STATUS Dec 24, 11.19 IST. Fast car fixed, last stretch lighter; local commit, NOT pushed (ask). Waits for the user's play.
What and numbers: "After List 5" in notes/CHANGE_LEDGER.md. No overall fps gain proven: 73 now, 82 for the old version three minutes earlier, the user's browser running.
First 2 s: mostly FarJoin joining far places in the background just after loading (done about 2 s into the test's drive). The title menu likely hides it; not measured from the menu.
OPEN: traffic_life fails "nothing comes or goes in front of somebody standing at the shed", 4 of 4 today at 11.13 to 11.17 (also with the plant fast_one_full), passed once at 10.59.
Suspect the test: it sets a player down beside a hidden car, which then rightly shows. Not run without the thicket join.
The merged thickets (gate, road blocks) not looked at in a picture. Last stretch still 16 to 19 ms a frame: next biggest are the sun's shadow (about 700 draws), P2's home (about 400), the harbour, the water works.
NEXT: the user's play and list; the push question; journal save free or a Rose; the finished work folders.

# LIVE STATUS Dec 24, 11.02 IST. Stutter measured on a quiet PC; the game is unchanged. Waits for the user: A / B below.
First drive now, one clean run: 74 fps, 7.8 % of frames over 20 ms (List 5 before the fix 69 and 13.1 %, List 4 90 and 1.1 %). Logs: appdata/playtest/lag_dec24.
Lamps are not the main cause: off for the whole drive 85 fps and 3.0 %, but a run with them on (profile) gave 79 and 4.5 %, and the slow last stretch is the same. Left as they are, homes stay lit.
Two slow places in every run: seconds 0 to 2 (physics 20 to 40 ms a frame; the scripts' own ticks look small, so likely the physics engine itself, unproven)
and seconds 18 to 26 (18 ms a frame, drawing; "views on the processor" goes from 2 to 7 ms; what stands there not looked at yet: lag_census with --lag_at).
Traffic checks: l5_queue, l5_standing, l5_roadtyre, l5_shedcan, traffic_life pass. l5_traffic FAILS on "a fast one comes towards you", 2 of 2 runs;
with the two files from before 0cdb46a it failed 1 of 2, so likely chance and older than that fix, unproven. Suspect: Traffic._surprise finds no spare car or no hidden place in the test's 16 s.
NEXT: 1. A (pick): 15 min on the two slow places and the fast car. B: leave it, the user's play first. 2. and 3. as in the entry below.

# LIVE STATUS Dec 24, 00.40 IST. List 5 built and joined on main, pushed at the user's word. Next: the stutter (their pick B, 10 min), in a new thread.
Eight helpers, cut off by the account limit; joined, tested and finished by one. What and why: "List 5" in notes/CHANGE_LEDGER.md.
Video: appdata/videos/list5.mp4. Passed on the joined game: l5_start, l5_homes, l5_items, l5_fuel, l5_sideroads, l5_windmill, l5_traffic, l5_standing,
l5_tyre, l5_queue, l5_roadtyre, l5_shedcan, windmill, windmill_fall, menu_replay, tyre, tyre_care, jack_road, van_crash, save, house, pickups, station,
traffic_world, traffic_count. traffic_life passed, then failed twice from its own set-up (fixed in the test, not run again).
opening_full NEVER passed in one go: every part passed in some run, the last failures were the test's driver. Stopped at the user's word.
Real faults the runs found, fixed: queue at home's side track; a car parked against the van's back doors; an overtaker swinging into the van.
OPEN, FIRST: Quiet PC, first drive (lag, one run): 69 fps, 13.1 % of frames over 20 ms; after List 4 it was 90 fps and 1.1 %. First pass done 00.35: side road paths worked out while loading (13 ms freezes), small car parts without shadows and not drawn far off, far cars tick in turns. Measured only while the user's own game ran: 52 and 56 fps before, 60 after; slow frames 24 and 33 % before, 16 % after. MEASURE AGAIN on a quiet PC. Traffic checks not run after it. Next suspects: lamps (52 to 63 with them off, same run), 100 ms physics frames in the first 4 s.
Test drivers now brake for the car in front (AutoDriver.careful, set by drive_until).
NOT run: look, smoke, two PCs. Not sent online: switch house door, loose wheel, surprise car.
Ask the user: the journal in the van still costs a Rose to save, the pause menu saves free: keep or drop.
Worktrees: lagfix, coop-menu, twelve of List 4 and eight of List 5 are merged: ask before removing.
NEXT: 1. the stutter: lamps, first seconds, a clean measurement, the traffic checks. 2. what the user names from their play. 3. the windmill puzzle: proposal first (notes/polish/03_puzzle_02_windmill.md). Fixes from the user's play come before it.

# LIVE STATUS Dec 23, 22.36 IST. Jack, handbrake button and traffic fixed after the user's play. NOT pushed (ask).
Jack: jumped out part way up when the handbrake was off (now set as the jack goes under); its spot was sunk in a rising verge and gave
no button at the red jack point. E on a dashboard button works it. More cars, short rests out of sight. The 1 m hop is gone.
Checks: jack_road (new, plant jack_no_brake), cab, traffic_count (new), pull_off (new, split off traffic_life). Details: "After List 4" in the ledger.
Traffic jam at the side tracks fixed (22.46): 13 to 15 cars a minute over the four spots of traffic_count, was 6. See the ledger.
OPEN: point 12 (Traffic.PULL_OFF false): the called car stands far up in its shed and sets off when the van does, 97 m off; it must
be at the mouth before the engine starts. Also sea bands on the map, start 20 to 27 s, coarse smoke puffs. jack not sent online.

# LIVE STATUS Dec 23, 22.12 IST. List 4 built and joined on main, waiting for the user's play. NOT pushed (ask).
Built by twelve helpers in 30 min (21.40 to 22.10). What and why: "List 4" in notes/CHANGE_LEDGER.md. Video: appdata/videos/list4.mp4.
Passed on the joined game: opening_full, house, house_doors, house_world, pickups, station, tyre, tyre_care, van_feel, phone_van, lorry_world, lag, map_bake, start;
traffic_life but for one check. van_crash, cab, map, map_zoom, photo8_mech, opening, lorry (gym), home_traffic, ramp_climb passed before joining only.
Quiet PC, first drive: 90 fps, 1.1 % of frames over 20 ms (was 92 and 1.7 %); the slow ones sit in the first second (physics 20 to 29 ms).
OPEN: a car hops 1 m sideways as it leaves the lane for a side track (traffic_life fails on it; suspect: TrafficCar._turn_in sets _dodge to 0);
point 12, the car that catches the van at the station (Traffic.PULL_OFF false, it arrives too late); traffic_world after traffic_life finds 0 of 2 town
cars (suspect: put away by the test before; alone it passed before joining); the start is about 27 s on a busy PC, only the logo is gone early.
Not run: smoke, opening_p2, opening_save, home_block and gate_bypass (two clumps became fence), ramp, two PCs, map with a pad.
Ask the user: point 18, the red ring round the van's filler was taken for the "emergency-looking thing"; right?
Worktrees: lagfix, coop-menu and the twelve in .claude/worktrees are merged: ask before removing. Swarm scripts: appdata/swarm.
NEXT: the user plays, then the push question.

# LIVE STATUS Dec 23, 21.38 IST. List 4 given, goes to a new thread, swarm.
The list: "List 4" in notes/polish/04_from_the_start.md (35 points, up to the windmill road). List 3 played and pushed (9330167).
Measured on a quiet PC: drive 92 fps, 1.7 % of frames over 20 ms. Slow start: before our own loading begins, the scripts are
read: 5.7 s, of it 2.1 s test code, now left out (Boot.gd TEST_CODE). Left: 3.6 s of scripts (idea: an exported build with
compiled scripts), then the world: 12.3 s the first time after any script change, 5.9 s after that (landmarks 2.0, scatter 1.3).
The user's own start: 20.9 s, with other work running. Tell the user when to pause their other project and when to go on.

# LIVE STATUS Dec 23, 21.03 IST. List 3 built, waiting for the user's play.
Lag at the horizon, own doors, houses, wheels, crashes, Town Fuel, nail road, tyre change by hand.
Local commits on main, NOT pushed (ask). What and why: "List 3" in notes/CHANGE_LEDGER.md.
Passed: opening_full (last run 0 failures), opening_save, tyre, van_feel, van_crash,
houses, far_join, traffic_world, mood, smoke but for two: ignition click (failed in the full smoke, passes in two shorter reruns, cause
unproven) and beach frame rate (wants 110; 90 in smoke, 20 to 45 later with another game on the PC: decide on a quiet PC).
Quiet PC, same drive: 74 -> 80 fps, frames over 20 ms 10.6 -> 4.7 %.
OPEN: station test, the first of three rocks gives no prompt there (it does in opening_full), cause unknown; ramp hut, P2 can't climb in off P1's back (a23c3f8 fails too); the shed can pick-up missed once in three openings;
first 3 s of driving still uneven; tyre change not sent online; home_traffic not run; no video made.
Worktrees lagfix and coop-menu are merged: ask before removing.

# LIVE STATUS Dec 23, 19.42 IST. List 2 built, the user plays it.
Van buttons and dials, traffic, fallen pines, faster loading, online menu merged.
Local, not pushed (ask). Tests and gaps: "List 2" in notes/CHANGE_LEDGER.md.
OPEN: horizon stutter unproven (suspect: the van's mirrors, every second frame);
the rest of the on-screen text must become physical (AGENTS.md, The game).

# LIVE STATUS Dec 23, 16.24 IST. List 1 built, the user plays it.
Menu over the live game, both wrong ways shut, grey sky, new home, van and
traffic. Local commit, not pushed: game pushes need the user's yes. What, tests
and gaps: last entry of notes/CHANGE_LEDGER.md. Video: appdata/videos_b/wwstart.mp4.
Second job, the user's ask: rules, test scripts and methods corrected (four helpers).
Rules now: AGENTS.md. Method: notes/TESTING_METHOD.md. Last entry of CHANGE_LEDGER.
NEXT: the user plays and names changes. Push to main: yes, once they have played.
When they are not playing: try the new scripts in the real game (list in the ledger).
Old research tools deleted with the user's yes, Dec 23.

# LIVE STATUS Dec 23. Windmill paused. The user plays from the start.
New way of polishing: the user plays the main build (Play.bat, New game) and says
what to change, up to the first puzzle first. Change those, then they play on.
Their list and the rules: notes/polish/04_from_the_start.md. The windmill proposal
is unanswered and kept for when they reach it. NEXT: wait for their points.
No runs active.

# LIVE STATUS Dec 23 13.50 IST. Windmill proposal sent, waits for the picks.
Played once, nothing in the game changed. The idea (the stuck leg), ten small
faults and the questions: notes/polish/03_puzzle_02_windmill.md. NEXT: the
user's picks and time limit, then build there. First trace the one failed step
(the shove out of the van at the end of the run). No runs active.

# LIVE STATUS Dec 23. Water works approved. Next: puzzle 2, the windmill, new thread.
The user, Dec 23: "all good", all my picks. That is a yes to push everything up
to and with this commit. Later game changes need their own yes.
Development blocks going forward, on each puzzle as it is reached: white, black
and red, not only white (the user: "keep it in this theme: white, black, red").
Red only at the focal point. Now: ToonMat.dev(tint). The water works itself has
white and grey blocks with red wheels and pump. Final look stylised, later.
NEXT: the windmill in its own thread, the same way as puzzle 1: play it, propose
in about 5 minutes, wait for the user's picks and their time limit, build, video.
No runs active.

# LIVE STATUS Dec 22. Water works round 4 built and tested, approved Dec 23.
The mistake teaches the kick. Started 23.45, 20 min limit. The user finished
round 3 but had to ask how: teach through the world and a mistake they later
repeat on purpose, no hint on the screen. As built: design/PUZZLE_CHANGES.md
section 1, round 4. Checks and results: last entry of notes/CHANGE_LEDGER.md,
line RESULTS R4. Video: appdata/videos/wwclot.mp4 (tools/live/make_wwclot.py).

# LIVE STATUS Dec 22. Water works round 3 built, played, replaced by round 4.
The blockage, new pump and van sounds, white blocks. Started 23.10, 25 min limit.
Video appdata/videos/wwblock.mp4. Play.bat, New game, F1, Puzzles, row 1. What
changed and checks: last entry of notes/CHANGE_LEDGER.md. Not pushed, ask first.
NEXT: the user's words on play, sound and blocks. White blocks on the other
puzzles only if they say yes. Then puzzle 2.

# LIVE STATUS Dec 22 23.02 IST. Water works round 3 plan sent, awaits approval.
The user dislikes its look and sounds and finds it lacks a real puzzle. Idea
accepted (the blockage), the plan is in design/PUZZLE_CHANGES.md section 1,
round 3. NEXT: record the answers there, build only after a yes, in the time the
user picks. White development blocks now, stylised looks at the final build.
The nine fixes (72bf65a) are local. No push yes was given. No runs active.

# LIVE STATUS Dec 22. Water works polish built, awaits the user's look.
User "B, A": 13 min with video, all picks. Nine word and sign fixes in, tested,
committed locally. Not pushed: needs the user's yes. Video
appdata/videos/wwpolish.mp4. What changed and checks: last entry of
notes/CHANGE_LEDGER.md. No runs active.
NEXT: the user's OK, the push question, then puzzle 2, the windmill, the same
way: propose in about 5 minutes, ask the user for every time limit.

# LIVE STATUS Dec 22 22.27 IST. Water works proposal sent, waits for answers.
F1 menu approved by the user ("menu is good, push main to github") and pushed,
GitHub main is at ee7e0b2. Later game changes need their own yes.
Nine small faults and the questions: end of
notes/polish/02_puzzle_01_water_works.md. No game change made, no runs active.
The user sets every time limit: ask first, never announce one.
NEXT: the user's answers, then build in the time they pick.

# LIVE STATUS Dec 22 22.17 IST. F1 test menu rebuilt, approved and pushed.
User: "all ur pick, but 5th u only get 20 at max, and reduce the unwanted and
unnessassry option in the dev". Built 21.59 to 22.17 with three builders and a
fresh reviewer. Four tabs, 36 places, 19 story moments, every puzzle row starts
clean, every jump lets go first, light and dark. What changed, checks and
plants: last entry of notes/CHANGE_LEDGER.md. Video appdata/videos/f1_menu.mp4.
Plans: notes/polish/plan_a to plan_d. New play sheet: notes/TEST_PUZZLES.md,
written from the code, #12 and #14 not yet played with it.
Saved as 67747b8. User picked A and A at 22.20: push only after they have tried
the menu, and start the water works in a new thread.
NEXT: notes/polish/02_puzzle_01_water_works.md, play and propose, no game change.
One puzzle at a time. Hints already found wrong are at
the end of notes/polish/plan_d_sheet.md. The full run waits.
Old notes that point to ../commands, ../dev or appdata/archive point to
nothing now, all deleted on the user's word. Branches g20, g21, g22 and
fix/pr8-rejoin stay here. GitHub main is at 5766a40, later commits are local.

# LIVE STATUS Dec 22. g22 joined into main, local only.
User "A" to the join, 21.23 IST. main was merged into g22 here, 14 files
clashed, tested, then main moved forward to the same commit. Game code is the
same as g22 at 307b4bc. Test launchers follow main (no SHOW, private desktop
only). #12 to #16 and the speed fix are now in main. Not pushed, no branch or
folder removed. Next, ask first: the one full run, then the push.
Leave _shots14 and every *.gd.uid.

# LIVE STATUS Dec 22. Radio hill speed done, local g22.
Started 21.04 IST with a 25 min limit, done inside it. mast_fps 132, 129, 127
(was 50 to 56, target 110). FarDetail.gd and NoiseLoop.gd. Evidence in
notes/jobs16/hill_speed.md. Next, ask first: joining g22 into main (files
clash), then the one full run. No push or merge. No runs active.
Leave _shots14 and every *.gd.uid.

# LIVE STATUS Dec 22 21.05 IST. Radio hill speed, handed to a new thread.
User "25 min, start with the step 1", "do it in a new thread". Task and facts
in notes/jobs16/hill_speed.md. No game code changed for it yet. No runs active.
After it: ask about joining g22 into main, then the full run. No push or merge.
Leave _shots14 and every *.gd.uid.

# LIVE STATUS Dec 22. #16 Call Home approved, the last puzzle of the talk.
User "okay all good here, what's next". Offered the slow hill fix, then the merge
and one full run. Await the pick. Notes below are from the build.
User "go with 60 minutes, start the build". Started 14.59, stop 15.59 IST.
Claude Opus 5.6 built and checked it alone, no independent review.
New: puzzles/CallHome.gd, world/MastSeats.gd. Old mast stays online and with
--legacy-mast. Evidence and limits in notes/jobs16/checks.md. Video
appdata/videos/mast16/mast16.mp4. Play.bat > F1 > Puzzles > 16.
Took 57 of the 60 min. Full walk 0 failures. Open: frame rate 50 to 55 on the
hill, target 110 (old mast 65), so mast_fps fails; in POLISH.md.
Next: player feedback. No push or merge. Leave _shots14 and every *.gd.uid.

# LIVE STATUS Dec 22. #16 Gate 2 approved, awaiting the time budget choice.
A on 1-14, 15B: Claude Opus 5.6 builds on medium. Offered A 60 min, B 35 min
(no sitting together, planted faults or restart save check), C cut together.
Log times: #14 about 30 min, #15 about 50 min of active work, both with gaps.
Start test plan step 1 once the user picks. No game push or merge.

# LIVE STATUS Dec 22. #16 Gate 2 role view shown.
Claude Opus 5.6 wrote it from source, no runs. See design/PUZZLE_CHANGES.md
section 16, 15 A / B picks, facts, call text and test plan. Record the replies
there, then build in the order of the test plan. Pick 15 decides who builds.
No build, push or merge before the reply. Leave _shots14 and every *.gd.uid.

# LIVE STATUS Dec 22. #16 Gate 1 all A. Gate 2 role view in a new thread.
User "ur pics, show me the role by role plan in a new thread". Show the role
view and test plan from design/PUZZLE_CHANGES.md section 16, then wait.
No build, push or merge. No runs active. Leave _shots14 and both .uid files.

# LIVE STATUS Dec 22 14.50 IST. #15 approved. #16 Gate 1 awaiting answers.
User "approve it, start the radio mast proposal". Claude Opus 5.6 wrote it.
See design/PUZZLE_CHANGES.md section 16. Record answers, then the role view
(Gate 2). No build, push or merge. No runs active. Limits of #15 stay open
in notes/jobs15/checks.md. Leave _shots14 and both .uid files untouched.

# LIVE STATUS Dec 22 14.21 IST. #15 local g22, awaiting player review.
User continued here on Claude Opus 5.6 after the Codex limit, 30 min cap.
Fixed the flare snag and lightning underground. See notes/jobs15/checks.md.
Watch appdata/videos/tunnel15/tunnel15.mp4. Play.bat > F1 > Puzzles > 15.
Next: player feedback, then #16 Gate 1 if approved. No push or merge.
Leave _shots14, PersonnelBasket.gd.uid and SaltCart.gd.uid untouched.

# LIVE STATUS Dec 21 17.06 IST. #15 both gates approved, local build underway.
User "ur pics" accepts 14 A picks. See notes/jobs15/PLAN.md. Base run
stopped on window trim. Use private fullscreen. Keep untracked files below.

# LIVE STATUS Dec 21 17.04 IST. #15 Gate 1 approved. Await Gate 2.
User "do it" accepts all four A choices. GPT-6.3 Astra prepared the role
view in design/PUZZLE_CHANGES.md section 15. Record replies before build.
Same g22 scope and restrictions below. Notes only. No game run.

# LIVE STATUS Dec 20 13.45 IST. #15 Gate 1 awaiting answers.
Started 13.44 on commands/g22 b9ab205. GPT-6.3 Astra inspected F6 source
and sampled ../main/appdata/videos/f6.mp4. See design/PUZZLE_CHANGES.md
section 15. Record answers there before role view. No gameplay edits or runs.
Keep restrictions and untracked files below.

# LIVE STATUS Dec 20 13.43 IST. #14 approved. #15 rail tunnel Gate 1 next.
User chose A to approve the bridge and move on. Local commands/g22 6b899e7.
Inspect F6, the approach from the bridge and the exit toward the radio mast.
Prepare the #12 scene format proposal with the current game-dev workflow.
Wait for Gate 1 approval before roles, Gate 2 agreement before building.
No push, merge, checkout or deletion. No runs active. Preserve the baseline
shots and both untracked UIDs listed below. See notes/jobs14/checks.md.

# LIVE STATUS Dec 20 11.57 IST. #14 local g22 awaits player review.
Resumed 11.53. Gates 1 and 2 all A. See design/PUZZLE_CHANGES.md section
14 and notes/jobs14/checks.md. GPT-6.3 Astra built, tested and reviewed.
Watch appdata/videos/bridge14/bridge14.mp4 (59.6 s). Play.bat > F1 >
Puzzles > The swing bridge. Stop for player feedback. No push, merge,
checkout or deletion. No runs active. Leave PersonnelBasket.gd.uid and
SaltCart.gd.uid untouched. FindingNaresh/_shots14 holds old baseline images.
Use the #12 scene format in game-dev for future proposals.

# LIVE STATUS Dec 19 14.29 IST. #13 approved. #14 estuary bridge Gate 1 next.
User chose A, approve #13 and move on. Local g22 de27f3d. No push or merge.
Inspect F5 and propose #14 only. Await Gate 1 before roles and Gate 2 before build.
Skills me, project-memory, game-dev, first-principles-solving, testing-and-verification, two-model-research.
Keep both untracked PersonnelBasket.gd.uid and SaltCart.gd.uid untouched.
No tests active. #13 evidence in notes/jobs13/checks.md.

# LIVE STATUS Dec 19 14.21 IST. #13 playable in commands/g22. Await review.
Both gates agreed. No more puzzles, merge or push pending player review.
Skills me, project-memory, game-dev, testing-and-verification, first-principles-solving, two-model-research, ui-design, motion-graphics.
Watch appdata/videos/crossing13/salt-pans-review.mp4, 69 s. See
notes/jobs13/checks.md and notes/TEST_MILESTONE_F.md F4 for the test
limits, route IDs and final export. No active tests. Preserve untracked
FindingNaresh/scripts/world/PersonnelBasket.gd.uid. Main and dev untouched.

# LIVE STATUS Dec 19 14.09 IST. Resumed #13, commands/g22
Skills me, game-dev, testing-and-verification, project-memory, first-principles-solving, ui-design, motion-graphics, two-model-research.
Both gates agreed. Heap-only, recovery, save and duty passed. Re-record
wind13 and coast13 at 1920x1080 in private desktops. No push or merge.

# LIVE STATUS Dec 13 #13 build in progress, commands/g22
Skills project-memory, game-dev, testing-and-verification, me, two-model-research.
Plan in notes/jobs13. Cart and Naresh in separate hands, parent integrates
track, sight, saves and test evidence. No merge, push, delete or checkout.
Keep untracked PersonnelBasket.gd.uid intact. Review before next puzzle.

# LIVE STATUS Dec 13 23.44 IST. #13 Gates 1 and 2 agreed. Build next in commands/g22.
Skills project-memory, game-dev, testing-and-verification, me, two-model-research.
Second "ur pics" accepts all six A choices in design/PUZZLE_CHANGES.md section 13.
Begin with working windbreak, wind and brake. Then finish the approved local
co-op crossing, Naresh, sight and chase progress. Test plan and baseline in
notes/TEST_MILESTONE_F.md F4. No gameplay edits yet. No tests active.
Keep PersonnelBasket.gd.uid untouched. No merge, push or delete.

# Dec 13 23.42 IST. #13 Gate 1 agreed, Gate 2 awaiting review
Skills project-memory, game-dev, testing-and-verification, me, two-model-research.
User "ur pics" understood as all four recommended A choices. See commands/g22
design/PUZZLE_CHANGES.md section 13 for decisions and pending role choices.
No gameplay build until Gate 2 agreement. No merge, push or deletion. Keep UID.

# Dec 13 23.36 IST. #13 Gate 1 awaiting review on commands/g22
Skills project-memory, game-dev, testing-and-verification, me, two-model-research.
See notes/TEST_MILESTONE_F.md F4 inspection and appdata/videos/salt13-current.mp4.
Proposal only. Two players free a rail-mounted salt screen, one controls its
speed from the footboard while the other matches it in the van. Lose cover at
a break in the track, time the dash and collect the rider. Keep heap route,
optional Naresh calls and recoverable mistakes. Await choices. No games active.
No build, merge, push or deletion. Preserve PersonnelBasket.gd.uid.

# Dec 13 23.30 IST. Next section #13 salt pans, Gate 1.
User said "alright move to next section" after #12 whole picture. This supersedes
the prior stop on thread changes only. Continue in commands/g22 at 9f462c5 plus
this note, same personal Codex account. No merge, push, delete or build approval.
Skills project-memory, game-dev, testing-and-verification, me, two-model-research.
Inspect and record current salt pans, check the arrival and Naresh, then propose
a co-op design. Check tarp repetition against main/design/PUZZLE_CHANGES.md
line 1668. Hold for review. No games active. Preserve PersonnelBasket.gd.uid.

# Dec 13 23.15 IST. LIVE g22 companion flow, local only
Skills project-memory, game-dev, testing-and-verification, me, two-model-research.
Six questions in notes/jobs12/checks.md. Keep curiosity after rescue with the
whistle delay. One memory chase per stop, deliberate horns independent.
23.26 IST complete. home12 231847_7700 passed 25 steps. Review appdata/videos/home12.mp4
and home12-return.mp4 (P1 2:00-2:25). Isolated harbour_rescue and four fault
controls verified. Games closed. Await user review. Six rounds, no further stage.
No merge, push, deletes or next thread. Leave PersonnelBasket.gd.uid alone.

# Dec 13 23.09 IST. New thread requested for Naresh flow on commands/g22.
Start from 2dbe4ae. User wants internal what-if checks starting with
post-rescue wandering and recapture. Show done / build now / polish,
then build and verify the useful flow. Up to six rounds, stop early if
complete. Explain any necessary extension and why it matters for future
puzzles. No tests active, no merge or push. Keep existing basket UID.
Skills project-memory, game-dev, testing-and-verification, me, two-model-research.

# Dec 13 22.22 g22. User approved repeat distractions after a whistle.
22.26 IST. repeat12 passed two recalls, no job. See notes/jobs12/checks.md. Games closed. Await review.
Skills game-dev, testing-and-verification, project-memory. Local only.

# Dec 13 22.00. g22. User approved another chance to wander after work.
22.11 IST. Recorded afterjob12 and passed operation12. See notes/jobs12/checks.md. All games closed. Await review. No merge or push.

# Dec 13 21.38 IST. User requests a real detour and capture without Wait.
21.46 g22 local. All four routes passed. Review appdata/videos/wander12.mp4.
See notes/jobs12/checks.md. No active games, no merge or push.
Skills project-memory, game-dev, testing-and-verification, me, two-model-research.

# Dec 13 14.09 IST. Natural harbour moments ready for player review.
Codex Work g22. Started 13.54. See notes/jobs12/checks.md for both fresh
movies and proof. Play.bat > New Game > F1 > Story > Fish truck. No
active games. Hold for review, no merge or push. Existing untracked
PersonnelBasket.gd.uid left alone.

# Dec 13 13.35 IST. #12 reopened for missing character moments.
Investigation only, 13.28 start. Player log preserved in appdata/actual12_1328.
Correct copy, WinchII done, GO/WAIT twice, FOLLOW then SEATED. No speech
or patrol telemetry in that log. No game edits, merge or push. Await direction.

- natural12_20261213_133028_11324, operation12 plus observations. All
  13 steps in 101 s, 5987 inputs, zero dropped. Clearance call confirmed.
  No remembered, greeted, spotted or active patrol through departure.
- quiet12_20261213_133353_18176, 38 s, 96 inputs, zero dropped. Walk
  P1 to crane prompt, leave P2 at start, no orders, stand for ~20 s.
  Memory visible on both sides (appdata/actual12_1328/memory.jpg), then
  patrol active. Both runs isolated normal speed with simulated pad, no
  placements after Story jump. Earlier roadside12 camera expression failed,
  removed that look for quiet12. All exited. No natural capture demonstrated.
- Naresh._random_acts returns throughout planning area. HarbourLife resets
  waiting on movement, orders (including WAIT), queued steps, speech,
  sitting or rigging. Memory needs >18 s idle, empty cab and central road.
  Leaving free state during 3.5 s warning can consume the one chance.
  Third close horn blast also alerts. Creature needs WANDER, <1.5 m
  and both humans at least 12 m away. Recommend brief observations on
  approach without interrupting orders. Keep danger avoidable.

# Dec 13 12.11 IST. Player accepted rescue 276e068 ("all good").
All planned local #12 stages accepted. Await merge and push decisions.
main has separate changes. Preserve them. No next stage agreed yet.

# Dec 13 12.09 IST. Optional rescue ready for player review, commands/g22.
Watch appdata/videos/rescue12.mp4. Both rides passed, all five save
checks passed, old shortcut failed twice. See notes/jobs12/checks.md.
No active runs or helpers. Hold for player review. No merge or push.

# Dec 13 11.52 IST. Optional rescue started in commands/g22 on Codex Work.
Basket12 builds the hoist. Parent handles capture, recovery, saves and proof.
Scope around 9 game and test files, 600 lines plus notes and walk data.

# Dec 13 11.51 IST. Player accepted character moments 6a86032 ("all good").
Next is optional basket rescue in commands/g22. Codex Work, same account for helpers.
See notes/handoff_village.md and notes/jobs12/checks.md. No gameplay push or merge.

# Dec 13 11.32 IST. Character moments ready for player review in commands/g22.
11.31 half-hour report. Seats, bird and wait passed, reel inspected, local commit next, nothing needed.
See notes/jobs12/checks.md. No active games or helpers. Wait for acceptance before rescue. No merge or push.

# Dec 13 11.01 IST. Character moments in progress, personal Codex g22, five skills below. Jobs sit12 and bird12. Parent handles reactions, saves, checks and recording. No rescue or push.

# Dec 13, 10.58 am IST. User accepted combined operation 0e1d0ea ("all good").

Personal Codex g22. Skills project-memory, testing-and-verification, game-dev,
me and two-model-research. See notes/handoff_village.md and notes/jobs12/checks.md.
Fresh recording appdata/videos/operation12.mp4 passed, reviewed. No active
games or helpers. Next is character moments in a fresh same-account
thread. Rescue later. No push, merge or deletion.

# Dec 13, 10.34 am IST. Resumed on personal Codex. The first reviewer hit
quota after finding the unintended lift. Fix and replay snag12, negative
controls, fresh review and acceptance recording pending. No live games.

# Combined operation in progress, Dec 12, 11.10 pm IST

Personal Codex g22. Skills project-memory, testing-and-verification, game-dev,
me, two-model-research. Gates accepted. Baseline rock12_20261212_231239_5412
passed on private b, process gone. Fresh medium Standard jobs in notes/jobs12
transfer12 and orders_world12. Parent owns real-input walks and recording,
then independent review. Only commands. No merge, push or deletion.

11.18 pm. Pending the builders' completion notices before game launches.
Parent has prepared operation12 (F1 start through end_f3), hand12 (Tab),
load12 (journal JSON via PlayTest) and snag12 (wrong and early). Untested.
First run load12 and operation12 on separate lanes with NO_MAKE=1 AUTOQ=0
bash tools/play_walk.sh NAME, Git Bash, private desktop only. Then hand12
and snag12, independent review and fresh operation12 recording. See checks.md.

# Harbour accepted, Dec 12 at 11.10 pm IST. User said "all good" on 1e48259.

Dec 12, 11.08 pm IST. commands/g22. Skills project-memory, testing-and-verification,
game-dev, me, two-model-research. Read notes/handoff_village.md, notes/jobs12/checks.md
and notes/TEST_MILESTONE_F.md. Personal Codex including helpers. Four recordings and
step_jumps passed. Review clip appdata/videos/harbour12.mp4. No active runs or helpers.
Next, new thread for combined operation. No merge or push.

# Workshop progress

Dec 12, 10.41 pm IST. User accepted workshop 6036ab1 ("everything good").
Next is the harbour layout on g22, then combined operation. No merge or push.

Dec 12, 10.26 pm IST. g22 workshop ready for review. See notes/handoff_village.md
and notes/jobs12/checks.md. Personal Codex approved by user. No merge or push.
Fresh review found double winding and a save test gap. Fixed and tested both.

Dec 12, 10.14 pm IST. User explicitly approved personal Codex for this workshop including helpers after work credits ran out. Manual pull assigned. Parent wiring the existing order list and a separate workshop save. No merge or push. Skills project-memory, testing-and-verification, game-dev, me, two-model-research.

Dec 12, 10 pm IST start. g22 baseline first12_20261212_220129_20200 passed 4 steps. Prove one manual pull first, then platform choices, stop marks, delegation, recovery and save. Review before harbour. Local only.

Live status and evidence in [village notes](notes/handoff_village.md).

- Dec 12, 9.59 pm IST. Crane accepted. New work thread requested for workshop. No outstanding helpers or tests. No merge or push approval.

- Dec 12, 9.51 pm IST. Cab, solo and suspended saves passed. Fixed viewer access denial and two camera traps. Wider shared-system check running, then crane-only recording. Nothing needed.

- Dec 12, 9.21 pm IST, started 8.55 pm. Truck lift, overweight refusal, alignment correction and ice relocation passed. Work helper building cab controls, wipers and horn. Next solo and suspended-load saves. Nothing needed.

In T3 Code, the user requests a new thread after every finished stage (2026-12-12). Hand off the next agreed task automatically on the same account, verify it started, link it and stop the old thread. Keep review gates. Do not chain empty threads.
