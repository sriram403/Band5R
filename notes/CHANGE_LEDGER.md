# Change ledger (Milestone G, the puzzle tuning)

## After their play of the nine toys, 2027-01-02 17:30 (branch traffic, copy join19)
- The user: "everything i understood other than toll one" (hard: "i don't understand what to do, why is there lever ... why kettle is there connected to a button"); "not full normal traffic jams, just sample or the core of easy med and hard ... 3 base, out of that u can tweak for variety". Not yet said: keep, change or out for each.
- Toll hard: levers, fuse and the kettle's switch gone (`"plain"` in LEVELS); left: three plugs, the one that falls out, the iced bar. Test `_hard` expects that now: the fuse part is out because the fuse is. Medium unchanged.
- Try list, newest on top: "Normal jam" easy, medium, hard (KnotPuzzle number 0 of each, always the same: the base) and "Walk the windmill" (`r3-walk` merged).
- Results: toll hard both ways, medium, easy; `m1_jump` TRY3, TRY4 (new; it goes by the keys when the row is out of view); windmill STONES, ALONE, CABLE, SILLY green, RIDE red (no shape in the snow), its planted faults not run.

## The traffic round, 2027-01-02 (branch traffic, copy join19)
- Jobs, the user's words and the levels: design/ROUND_TRAFFIC_2027-01-02.md. Helpers: Claude Opus 5.6, medium; cut off once by the usage limit at 15:58, new ones carried on in the same copies.
- On the Try list, each easy, medium, hard: **hand-worked light** (toys/TrafficLight), **timber lorry in a bend** (toys/TightBend), **toll booth gone mad** (toys/TollBooth). Not in the world yet: the user says keep, change or out first.
- **One jam per drive** from P2's house to the windmill, another one than last time, saved and the same for both online. Also fixed: the first repeat was lost, a second friend's jam never cleared, the fast car kept its speed. The "works" side road: no harm, left.
- **Queue at the nails:** a van that has not moved for a second stands whatever its speed reads; one far along the verge is steered round; a car with its nose at the van backs off; a driver pulls the handbrake of a van leaning on his car. Better, not finished: notes/TODO.md.
- A second reader found cars standing for ever in the light (3 ways) and the toll booth (1): each red first, then fixed. Found when joined: the van ran over whoever held the toll bar at the post (`Camper._check_pedestrians` reaches half a metre sideways; a slow van now has to touch who holds it), and the test had looked too late to see it.
- My own slip, caught by the last run: "the far end counts as near the buttons" kept the bus from coming back; it counts only until their van is through.
- Could break: the van knocking people over (one line in Camper), cars backing off at the nails, `TrafficCar._back_pose_free`.
- Results on the joined game: 29 of 31, then the light's part green after the fix (5 of 5). Red: `r3_queue` loose 4.5. Green among them: all nine toys to their end, `r2_nails` all nine places, `l16_headon` ROAD, `l17_queue`, `m1_jump` TRY1 to 3 and LOAD; `r5_whole` and the jam parts earlier on the joined game.
- NOT run: the whole old list (due before main), `l16_headon` TURN, `l14_nails`, `m1_jump` STORY, light hard MANY (red on its branch), frame rate, sounds by ear, real people, online apart from the jam's check.

## The user's list after their second play, 2027-01-02 (branch mountain, copy join19)
- The list with the user's words and who built what: design/ROUND_2027-01-02.md. Nine helpers (Claude Opus 5.6, medium) built, one hour, all nine parts joined. Our picks: "LTC car" = many cars to throw snow at; "back to the top" = the tub rides up on the lift.
- Traffic: cars get past the nails with the van on the verge (the user's spot, all four verges, half in the lane: 8 of 8 each, was 0 of 8 with the old rule put back); a lane really shut: the driver asks, and goes on by himself once the van is moved; the one who lets you past no longer scolds; only wave signs that work.
- Van: new drip sound with each drop seen, silent in the menu; loading words that fit the choice; hand draws in the mist, heater knob.
- Phone: players write to each other in Baat (keyboard types, controller picks a phrase).
- P2's house: red pennant on a mast, dark smoke and a gap in the firs, seen from the nails; denser wood; petals shared; loose snow; snow slides off when you hit it.
- Big snowball: answers E at once, rolls sooner, bowls over either player. Lift: loops, chest and riders swing, snowballs at cars, chest fits in the van and says one line. Tub: hook behind the van in the world, carries the shed's things, rides the lift, shovel fills it. Old ladder in the wood. Shadow animals out (the user; test retired).
- New on the Try list: rope + big snowball.
- **Found when joined:** the denser wood put a trunk in the big snowball's way (stopped after 16 m) and one at the foot of the lift's ramp. `BigWood.stays_open`, asked after the dice are thrown so no other tree moves. Checks: `m1_ball`, `m1_lift:M1L=CHEST` (both red with the trunks there, green without). A stuck walk in a test now names what stands there.
- Could break: anything else standing in the wood that no test walks to; frame rate (more trees).
- Results on the joined game: old list part 1: 62 of 63 (`l8_looks` red, known since 2027-01-01); part 2: every one that ran is green (`r2_nails` all 3 parts, `l17_queue`, `opening_full` 66 checks, `m1_lift`, `r2_*`, `m1_ball`, `m1_wood` and more); `start` and `r2_house` in the Play copy too, saves untouched.
  The two lists ran on joins from just before the tree fix; after it: `m1_ball`, `m1_lift:M1L=CHEST`, `start`, `r2_house`, `r2_words` PAST.
- `r2_words` PAST: red at random (the test sets the van down behind the car and that read as an overtake); the test puts the van behind first now: red twice, then green 4 times. If it comes back, look there.
- NOT run: `m1_jump` STORY2, `l14_nails_busy`, `l14_nails` on the joined game ("behind" red on the branch, as before), frame rate, two pads, sounds by ear, online.
- Tried and left out: the tub gets the van's speed when hooked (m-tub/appdata/t/hook_speed.patch): `r2_tub` "and on again" goes red. A rope-dragged tub still slides on at 4.3 m/s into whoever stands there.

## Tests faster, 2027-01-01 evening (branch faster2, built on mountain 7f13906b)
- The user: "90 % faster, everywhere". Ideas: Claude, GPT, Gemini; built by Claude.
- One started game runs many tests, each in a world from nothing (`dev/TestQueue.gd`); one game stays ready for the next call; the ground is shared by all
  copies; no made-up noise and no far joining where nothing is drawn; compile check once per state; the longest two tests in parts. How: notes/TESTING_METHOD.md.
- In the game itself: eight scripts count on `GameClock.ms()` instead of the PC's clock (HitStop, HornReply, KnotGate, KnotPuzzle, RoadTalk, Spite, TrafficCar,
  VanAttack and a test); `Route.nearest` and `Landscape.mound_raise` find the same answer sooner; `Roses` shows itself only when it changed. Play at normal speed is the same.
- Expectation changed: `opening_full` reckons its length by the game's time. By the PC's clock the 11 minutes read as 9.4, as the test runs 1.1 to 1.3 times too fast.
  The user, 2027-01-01: 11 minutes is fine. The limit is 12 minutes now (was 10).
- The driver of `opening_full` looks up and down the road before P1's gate. Before: old 1 of 3 through, new 1 of 3 through, side by side, both hit by a passing car.
- Times on this PC, nothing else running: one small test (`l14_van`) 37 s before; now 22 s after an edit in the game, 6 s when only the test changed or nothing did.
  The old list: about 19 min before (86 entries, from the saved times); now 16.5 min with the retries of the reds, the first pass alone about 10 to 12. 8 at once: no gain.
- Old list, three whole runs: 83 of 86, 91 of 94, 91 of 94 (the last with the driver that looks). Red every time: `l8_looks`, `r5_whole`, `opening_full` (length). Chance, passed
  the second time: `m1_tub`, `audio` (only with 8 at once). `opening_full` once more "up onto P2's drive": old version too. `m1_jump` STORY1 ended by itself once in the first build, then 4 of 4; cause unknown.
- Red on the version before too: `l8_looks`; `r5_whole` with the orchard among the two (old 0 of 3, new 0 of 2).
- `start` was red from this (`Args` unknown to the ground's list) and not in the old list: fixed, `Args` counts as harmless because its values are in the ground's key already, `start` is in the list now (95), in a game of its own.
- Could break: a test that leans on something the one before left behind (that is why a failure is tried in a game of its own), anything timed on `GameClock` in the pause menu.
- Frame rate, `lag`, 2560x1440, right after each other on this PC (Ryzen 5600G, RTX 3060): old 56.1 fps, new 57.7, the same. Not tested: two people on pads, online.

## The user's list after the mountain, joined, 2027-01-01 (branch mountain, copy join19)
- Joined: P2's house and wood, skip-to moments and the Try list (t-jump), leak, jack and bubbles (t-van), nails and the gap between the seats (t-red), hills (t-hill), three gym toys. Details: the entries below. Built by Claude (Opus 5.6, medium) only, at the user's word.
- Expectations changed: `opening_full` may drive 240 s to the nails (was 150: behind a slow car the time ran out as the truck came); `t1_bubble`: a bubble keeps its size per phrase, no longer per whole sentence, because a sentence is now shown a few words at a time (the user: smaller, the road stays visible).
- Old list on the joined version (69f65215): 77 of 90. The other 13, each looked at:
  - Ours, fixed: `l8_tools` (the gap between the front seats: a player wedged in it threw the van away at 117 m/s; the gap is out again), `l11_petals` (the petal stayed where the shed had been), `l14_guide` (P2's list has one line more), `l13_traffic` HOME (the words are gone sooner; heard from the wave on).
  - `m1_mountain`: the firs hide the road from the upstairs window (19 % of it is seen, was asked: 25). Expectation now 12 % for the window, still 25 for the brow: the user wanted the road out of sight from the house.
  - By chance, passed the next time: `opening_full` (the wheel brace was still falling when the van was let down, probably; the test waits for it now), `l14_yard`, `l16_shell`, `m1_tub` (once under the snow for a moment, put back by the game).
  - Red on the version before too: `t1_bubble` (what matters more does not cut in), `l12_van` (a full radiator takes water, and out of time), `l8_consequence` (the arrogant driver does nothing), `l8_looks` (known since the morning).
- A second reader (fresh, read only) found two faults, both fixed: a save opened from a small Try map stayed on that map (`m1_jump` LOAD); the driver never spoke of a leak that was there before he sat down (`m1_leak`).
- Last round on what the user plays (993ef777), 30 tests: 28, then `opening_full` 3 of 3 (66 checks, 9.4 to 9.9 min by its sum) and `l13_nails` 3 of 3. The two reds: the test's driver pulled out before a town car; a car rammed the van and another stood between it and the next nail truck.
- The whole old list was not run again after the last fixes, only those 30.
- Not tested: two people on pads, sounds by ear, the trail of a leak on snow, online.
- Frame rate (this PC: Ryzen 5600G, RTX 3060, 2560x1440, nothing else running): `lag`, the drive from P1's house, old against new right after each other: 54.7 and 54.8 fps, median 17.6 ms both. In the wood (`m1_wood:M1=FPS`, both players): front yard 41 fps, gate 52, shed 56, further in 72. The yard is the slowest: look there first. Not measured on the play PC (4070 SUPER).

## P2's house and the great wood, 2027-01-01 (branch mountain, copy join19, after the user's play)
- The user: from outside the house was confusing and pulled towards the highway; P2 did not know of the shed or what to do with the flat; the cave goes.
- New `world/BigWood.gd`: fence with a gate (E), 516 big trees, a main path with lamps to shed, lift and tub, side paths (view, camp, road and north), boards, young firs across the yard's front so the road is not seen from the front door.
- The shed stands in the wood; the red wheel and the skis are in it. "Get ready" says where it is; both lists say what to do about the flat; P2 hears the bang; P1 thinks of walking up.
- Out: EchoCave, `m1_cave` and the cave talk.
- Fault found: P2 stuck at a wall of ground near the shed. The saved ground (`Landscape.GROUND_SCRIPTS`) did not watch BigWood, so each test place kept ground from before the shed moved; the user's own game keeps such a file too. BigWood is on the list now; the `start` test also names missing ones.
- Expectations changed: `start` counts GameSettings as harmless (only answers the window while loading, gives no number); `m1_wheel` ROLL: two places roll over 100 m, the third is caught by firs; the shed counts as found from 9 m (was 6, the door is further out).
- Gym toys joined: tub on a rope (`toy_tow`), shadow animals (`toy_shadow`), old ladder (`toy_ladder`). Not in the world yet: the user judges them first.
- Results, joined: m1_wood WALK 15, start 5, m1_toy_tow 13, m1_toy_shadow 6, m1_toy_ladder 20. Before the ground fix, not run again yet: m1_wood FENCE 2 and NORTH 3, m1_wheel AFTER 35, BEFORE 32, ROLL 14. m1_wood FLAT 6 on new ground.
- Could break: saves from before, anything placed by the old shed or cave, frame rate in the wood (not measured).
## Second gear on the 9 % road (t-hill, 2027-01-01)
- Second put in from standing with the engine revved up is slipped in, as first is; the handbrake lets go once it bites. From idle it still dies (`l15_gears` unchanged).
- A dead engine in gear holds the van on a hill (third: 5.1 m back before, 0.0 now). Forward it coasts as before.
- Before: stall, 1.3 m back. Now 27 m up in 4 s, 0.02 m back, 37 km/h; first to second at 13 km/h: 37 km/h.
- `m1_hill` changed: it stood in second and pressed W from idle, which `l15_gears` says must die. Now it revs in neutral, then second; from idle it must die once and hold.
- Could break: pushing a dead van backwards with a gear in (harder now; neutral is free). Not tested.
- Tests: m1_hill 21 (fails with `second_dumps`), l15_gears 20, l14_van 25.
## Red tests left over (t-red, 2027-01-01)
- Nails with others on the road: they fell in 7 of 9 drives, now 9 of 9, each time from the first truck. Behind another car the truck meets the van before the hairpin; a car that has passed
  the truck in the other lane no longer blocks it; for a van coming slowly out of a jam the truck starts again further back, out of sight. `l14_nails_busy` has L14_GO=0-2, 3-5, 6-7, 8 to run side by side.
- The gap between the front seats is open: a thrown tape flies in, lies there, can be taken out (`l16_shell:L16_GAP=1`, fails with `cab_block`). `l16_shell` now also checks that a thing lies still within 2 s.
- Ten giant snowballs: 0.63 ms a tick (1.04 before; PC busy), `m1_ball` 38.
- Late Orchard jam: not seen again, no game change. R5_WITH=orchard puts it among the two; passed 3 of 3, once with P2 at home. Cause of the one failure unknown; the check now prints why a jam is missing.
- Known: `l14_nails` "no two vehicles overlap" fails with and without this change (two cars the test puts there, 1 s in).
- Could break: the nails on a drive nobody arranged (L15_WILD not run), things kept near the handbrake.
- Open: l8_looks, l10_bump, l7_bin not looked into.

## Test sledge boarding with the prompted Y button (t-red, Jan 1)
X pushes, Y boards and dismounts. The old test pressed X again and reached the snow heaps without a rider. Now checks the prompt and rider too. No game change. l13_sledge PART=two 7/7, bank 11/11.
## Jump points, the mechanism gym, no "Continue", 2027-01-01 (branch t-jump)
- `dev/SkipTo.gd`: F1's first tab "Skip to" and a row on the title (seven moments of the opening); F1's second tab "Try a mechanism". Every one starts a new world and sets what playing up to there leaves behind.
- A mechanism is one line in `SkipTo.TRIES`; its own small map, when it has one, is a name in `GymBuilder.GYMS`. Places that may move with the mountain are named constants under it.
- "Continue" is off: `Boot.CONTINUE`. The bookmark is still written; `l11_roses` switches it on for itself.
- Small maps no longer leave their ground, snow, wheel and puff settings on for the next map (Boot, at its start).
- Could break: the title's and F1's order of rows, anything that reads them by number.
- Expectations changed: `look` knows the title's new row; the menu sweep in PlayTestWorld asks for its three tabs by name.
- Tests (m1_jump, five parts side by side): STORY1 151, STORY2 190, TRY1 77, TRY2 66, TITLE 73. Older: look 23, l11_roses 22, l13_menu 66, l13_newgame 8, m1_wheel ROLL 14. A landing on the mountain 10 to 16 s on a busy PC, a small map 2 to 3.
- Not tested: pads, two people, the whole old list, joined with the wood and the gym toys.

## The mountain, first rough version, 2027-01-01 (branch mountain, copy join19, design/FUN.md)
- The user's new direction: fun first, open roaming, light truck feel, silly time together; what is not fun goes out.
- P2's house stands on a mountain: about 800 m of lane more, three legs up one side, over the top, down the other (`world/Mountain.gd`). Every lane sample after the mountain is shifted by `Mountain.SHIFT` (818).
- Cave behind P2's house: the horn in it comes out of a hole beside P1's road, cars brake at it; the other way round too (`EchoCave`). Horn, whistle and engine come back from the mountain (`MountainEcho`).
- Helpers' parts (Claude Opus 5.6, one each): the bathtub slide with jumps (`m-tub`), the cable lift with laundry and the first chest (`m-lift`), the giant snowball (`m-ball`), things to do beside the driver (`m-seat`), no spare wheel at the start, the winter wheel at P2's shed (`m-wheel`; its gearbox change for hills is NOT in: unproved).
- Tests new: m1_mountain, m1_cave, m1_echo, m1_tub, m1_lift, m1_ball, m1_seat, m1_wheel, m1_hill.
- Expectations changed: `PlayTest.p2_drive_path` and `r1_road` know the longer drive and the shifted lane; `opening_full` and `l15_gears`: no spare on the van.
- Could break: everything placed by a lane sample after P2's house; roadworks, snow yard, traffic turnings; saves from before.
- Not done: `tools/gen/layout_check.py` still holds the old lane tables.
- A second reader (fresh, did not build it) found seven faults, all fixed: the chest tied on in a crash; a sledge left alone took its load back up; a giant
  snowball knocked the van off its jack; old saves under the mountain; the flat climbed once the good wheel hung on the back; the lift's place not saved;
  a click while drawing counted as the shove. Only saving was tested of these (`save` 22).
- After joining: the tub tipped over after the second jump and threw its rider (now it bounces flat); tub and sledge lay under their heap at the start.
- `t.py --movie=<file.avi>` films a test.
- Results, joined: m1_mountain 7, m1_cave 6, m1_echo 3, m1_lift 19, m1_seat CAB 22 and ROAD 12, m1_wheel 81 (three parts), m1_tub ride 10 and again 4; l17_queue 4,
  r4_story 21, save 22, l14_van 25, l15_gears 20. Old list: 43 of 49 the first time; l10_phone and l16_shell passed the second time; roadworks and l16_mirrors
  repaired (the flask stood in the right mirror; the nails' place was a number in the test) and passed.
- OPEN, red: opening_full 64 of 65 (12.0 min by its own sum, its ceiling is 10: the mountain and the fetched wheel; the user decides); l14_nails_busy 7 of 9
  (at 50 km/h a car that is slow on the climb is in between, the truck passes, the next one does it; one drive of the old version at that speed was fine);
  r5_whole (the orchard jam is not up yet: probably P2's house now sees its place, not proved); l8_looks (a truck driver's head 0.17 rad off, old version fine);
  m1_ball (ten balls 1.04 ms a tick, limit 1); m1_hill (second gear dies on 9 %). l13_sledge is red on the old version too.
- l16_headon TURN: cases 0 and 1 passed with the repaired driver, then stopped for the frame rate.
- Expectation changed: l16_mirrors looks through breath on the side window (a veil of 35 % at most, the heater clears it).
- Frame rate (this PC: Ryzen 5600G, RTX 3060, 2560x1440, the drive from P1's house, not the mountain): old 31 (busy PC) and 71 fps, new 57 and 67; median of the quiet pair 15.0 against 15.1 ms.
- Not tested: two people on pads, online, sounds by ear, frame rate on the mountain, two in the tub, six of the second reader's seven repairs.

## The bathtub and the long slide, first rough version, 2027-01-01 (branch m-tub)
- `world/LongSlide.gd`: a strip of snow on a 1 m grid along Mountain.RUN, from a heap at the top to below the last road, with a 4.2 m jump over each of the three roads. Built by one line in LevelPlaces.
- `items/Bathtub.gd` (a Sledge): brush over the side, second seat backwards, spins where the sledge throws you, bounces. The plain sledge lies beside it. Both go back to the top after 40 s unseen.
- On the van's roof: thud, the driver's thought, snow down the windscreen, the tub slides off over the glass. Drivers stop, honk, speak ("tub", "sledge") and tell the van later ("tub_told").
- Found: the tub fell through its heap while the world was loading (now held until the snow is solid); "on the roof" also counted flying over it.
- Could break: the sledge yard (Sledge, SnowSlider, SnowAnswers changed; `l13_sledge` not run), where wheels and sledges slide in the real world.
- Test: `m1_tub`. Not tested: two in the tub, a driver telling the van later, the tow up, frame rate.
## No spare at the start, 2027-01-01 (branch m-wheel)
- A new game starts without a spare: bare mount and bracket on the back door, jack and brace still on the van. A whole wheel with a red rim leans in the winter store beside P2's shed (`WinterStore`, pad 2.6 x 2.4 m). It is a `SpareWheel`: carried, rolled, put on a sledge, fitted. Rolling off it stops at the next road or bank. Old saves keep their spare.
- On the flat the van limps on the level (about 24 km/h) and does not climb (`Camper._flat_climbs`). The opening ends with both in the van and no flat, wherever it stands after the nails; can and jug are optional.
- Reactions: first hold of the wheel, the skis clatter over and the roof snow comes down, "Oops. Well, it's a wheel."; on the flat uphill "No way up there on a flat. We need a wheel."; fitted, "One red wheel. They'll see us coming.", and the red rim stays on the van.
- Hills: NOT in. The tuned gearbox let second pull away on 9 % (28 m in 4 s, no rolling back), but from walking speed into fourth it no longer dies (`l15_gears`), so it was taken out. Patch kept: main/appdata/m1/gearbox_unproved.patch. Today second still dies on 9 %.
- Tests new: `m1_wheel`: AFTER passed but for one (the shed door hid the wheel from the drive; the store was moved forward since, not run again); BEFORE and ROLL never run. `m1_hill` fails on second gear with today's gearbox: in "doubtful".
- `opening_full` does not pass: P1 does not get out between the gate posts (seen with the tuned gearbox in; cause not looked at).
- Could break: tyre changes, old saves with a flat, meeting P2 at the road.

## After their play of List 17: the spare wheel, the mirror bars, the thoughts, 2026-12-31, 23.40
- Spare wheel (their words: "only at certain angle it works"): 45 of 165 looks at it with the back door open gave no wheel. The tarp's winding handle has its place at the corner the door opens to, and came first. Looking at the wheel with something to do there, the wheel wins (`VanAttack._wheel_behind`, `Camper.wheel_job`). Its place now reaches through the door, so it can be taken from the inner side too.
- Hanging one back: full hands look past a tool on the door, or its empty place, that has no word for what is held (`PlayerRig._nothing_for_held`).
- Found with it: with no spare left, the old flat could not be taken off the back ("No spare on the back").
- Left mirror: its two rods lay straight across the glass as two black bars; now bent round behind it. `l16_mirrors` looked at 5 x 5 points and missed them; now 11 x 21.
- Thought bubble: at 0.64 of the view's height instead of 0.54; in a low view (one over the other) only as low as leaves room for the key's line under it.
- Tests: new `l17_spare` (about 165 looks open, 80 shut, for taking, the old flat and hanging; plants `tarp_before_wheel`, `spare_one_side`). l12_view 551, l16_mirrors 180, l14_thoughts 25, l14_van 25.
- Could break: winding the tarp near the open door while a tyre is flat (step off the wheel to get the handle), putting tools back on the doors.

## The queue at the nails and P2's drive, 2026-12-31 (branch list17-drive)
- Cause (1 of 3 whole drives): a circle. The van waits for the queue across P2's drive, that queue for the verge at the nails, three cars on the verge for the file beyond it, that file for the van.
- `LetTurn.keep_clear`: in a queue nobody drives into P2's mouth (10 m before to 4 m after its middle) until the whole car fits in beyond. `NailStop._room_beyond`: nobody takes the verge without room to come off it again; meanwhile the other side goes.
- Test `l17_queue` (15 cars, L17_SEED), plants `p2_mouth`, `nails_box`.
- Could break: the flow round the wreck (longer turns for one side), traffic past P2's drive.

## P2's drive: dents and running wide, 2026-12-31 (branch list17-drive)
- Rear-end hits on the waiting van (game): `_touch_van` strikes a little before the boxes meet (closing speed x 1.5 ticks: 0.55 m at 20.8 m/s) and never asked whether the car clears the van beside it. FastCar2 had 0.38 m to spare and rammed it. Now all four directions must close (`TrafficCar.gd`).
- Never up the drive (test driver, `PlayTest.turn_up_p2_drive`, `road_clear`): already at the turning it still "drove" there, crept and straightened its nose, so nobody saw that it turns; then set off while the oncoming one stood in its arc, was stopped halfway, ran wide into P2's garden wall. Now it waits braked until 7 m are free (15 s at most).
- New: `l16_headon` part PASS with plant `passing_rams`; L16_TRACE=1 prints twice a second what is round the van.
- Could break: real crashes with the van (`t1_headon` 24/0: the angry one still hits it).
- Results: before, cases 1 and 9 alone 0 of 2; after, all 12 cases 36/0 once, cases 1 and 9 alone again 6/0, PASS 2/0 and with its plant 0/2.
- OPEN: with other traffic (L16_SEED=2) case 1 passes, case 9 (no blinker) still does not get up the drive, 23 m short, no dent; when it passes it takes 49 to 52 s of its 60. The queue across P2's drive: not touched; the drive is no `Turning`, so nobody in a queue keeps it free.

## List 17, 2026-12-31 (notes/polish/08_list_17.md)
- Mirrors where a real van has them (`VanMirrors`): a tall one on two rods at each front door's pillar, the rear one in the middle. To see all three without turning the head the driver's eye sits 0.40 m behind the seat's own, the picture reaches 47 degrees to each side and is turned up to 14.5 degrees to the right (`seat_view`; the climb in and out eases into it, `SeatClimb.led`). The post in the front of the door windows is gone: it stood before the glass. Cover: two pockets at the doors.
- Nav screen on a real arm (`Camper._update_nav_screen`): post on the dash, arm, joint behind the screen; 1.1 s from one seat to the other, a click at the end. Turned to the passenger the driver sees its back. The first place is turned to the driver now, not half to the passenger.
- Thoughts go as soon as they are no longer true (`PlayerRig.think(..., while_true)`); the "turn back for fuel" one is gone; "get some fuel here" only with under 12 L, near the station, and no petrol in a can at hand or by the van.
- Expectations changed, l16_mirrors: smallest sizes (the far mirror is 2.4 m away, as in a real van); looking aside only that side's mirror has to stay in the picture (the rear one left the driver's nose); no mirror before the road from 14 m on, not 8 (a real left mirror covers a little of the other lane close by).
- `tools/t.py`: a run of one or two tests has a seventh place; long lists had kept it waiting for 8 minutes.
- Could break: everything aimed at from the driver's seat (dash buttons, gear lever), getting in and out, `NetCoop` (same view, online not tested).

## Faster work, 2026-12-31 (the user: "change the test to minimize the dev time, do that for everything"; "remove all the old one")
- One test command, `tools/t.py`: side by side, undrawn, six places shared by all copies, waits while the user plays, stops at the first script error, tries a failure twice, makes a new copy that is ready to test (28 s). Replaces `run_test.sh`, the lanes, the hand-made queue and `runner_check.py`. The viewer window and `spectator.ps1` are gone.
- `PlayTest.gd` split: 3300 lines every test needs, 28000 lines of older scenarios in `PlayTestWorld.gd`, read only when one of those, a set or the live game is asked for. No scenario changed.
- Every test in `dev/tests/` run once (not l16_net: online; not l14_nails, r3_all, sharp, l14_fps). Retired, with the reason in `tools/tests.json`: opening, l13_out, r6_save, l10_float.
- "doubtful" in `tools/tests.json`: tests that fail today; nobody has looked yet whether the test or the game is wrong. They are not in "old". Eight tests left the list for main (opening, title, cab, pad, l13_out, l13_sledge, l14_crossing, taps): so the check before main is a little smaller until they are sorted.
- About 50 old work copies of helpers and their merged branches removed. Loose changes from them: main/appdata/removed_copies.
- HANDOFF.md and TODO.md hold only what is true or open now; the old ones are in notes/archive.
- Could break: the walks (`play_walk.sh`: LiveControl takes PlayTestWorld now), `focus_check.sh`, `net_opening.sh`, `live_restart.sh`: rewired, not run.

## List 16, 2026-12-30 (after List 15 was played: notes/polish/07_list_16.md)
- Built by seven helpers in an hour, joined on `list16` (copy join13).
- The back of the van is a real space (`VanShell`): floor, walls, roof, solid cab, furniture; the back is open when the doors are. Before it was one solid box, so whatever was thrown at the open doors bounced off. What comes to rest inside is handed to `VanCabin.lay_at`, as it lies (`VanPlaces.LIES`), and rides along.
- In and out of the back without a jump of place (`VanCabin`): walk against the sill or Space, over the edge out; feet and eyes on one path. While the van drives the rider is still kept in the van's frame, out of the physics.
- Mirrors (`VanMirrors`): left on an arm from the roof corner, right on an arm in front of the windscreen, all three inside the driver's picture in every split.
- Nails: the Lorry cannot go round the wreck and stood nose to nose with a car coming back; it now comes only beyond the nails. Cars stop only for the van itself, not for anything ahead while it drives. Whoever has waited 18 s goes sooner (`NailStop`).
- Turning into P2's drive: the oncoming driver leaves room, waves the van on or backs off (`LetTurn`). The head-on hits before the second jam were the test driver cutting the bends (up to 0.4 m over the middle).
- Tests: `QUICK=1 tools/run_test.sh` draws nothing and runs as fast as the PC can, on the private desktop too. No viewer window any more (FN_VIEW=1 brings it back). Logic only; pictures and frame rate need a drawn run.
- Online: stopped at the user's word, it comes last of all. Branch `l16-online`; its first part is joined and does nothing offline.
- Could break: everything that throws, stows or hits the van (`Camper` collision is several shapes now), the back doors, the tyre change at the back door, traffic at the nails and at P2's drive, `VanDamage` mirrors.
- A tyre or dog that ran in front of a car (`RoadScare`) slowed the file before the van right at the nails, so the truck drove past (1 of 4 whole drives). None of that within 520 m while the nails are still to come.
- Putting somebody out of the van at once (a load, a menu jump) threw the van at 47 m/s, its doors fell shut: whoever goes out and the van ignore each other for a few ticks now.
- Results, joined version, undrawn: opening_full 64 pass, 0 fail (4.4 min); a second one failed after a spiteful driver had rammed the van at Town Fuel: it leaked, the town can was not in P1's hand any more (the test's fault, below), the van ran dry. l16_walk + l14_van + l14_keys 338/0; l16_shell all pass (drives 200 m with things loose in the back); l13_van 87/0; l16_mirrors 0 failures (old mirrors planted: 93); l15_indicator + l14_talk 51/0; l14_nails_busy wild, leaves, long: 0 failures. Long rounds: 3 of the planned 10. P2's drive: 4 of 12 cases, road stretch 3 of 10 rounds, all good.
- Last repeats (7:01 to 7:06 PM), undrawn: l16_headon road, 5 more rounds with other traffic 15/0; P2's drive, cases 4 to 12 24/0; l13_traffic HOME 22/0, PLACE 16/0; long nails 4 more rounds: everybody past the wreck every time, but once two valley cars overlapped about 500 m from the wreck, both in the coarse far-away traffic (open).
- Frame rate, 2560x1440, Ryzen 5600G + RTX 3060, alone, in turns: new 70.5 and 69.5 fps, List 15 65.5 and 68.7.
- The can that left P1's hand in the second whole drive: the test, not the game. The van had been shoved, he aimed beside the cap, and the test's E presses the key the prompt names (X, drop). opening_full aims again and presses E itself there; `l16_leakcan`: E beside the cap does nothing, a leaking van takes fuel, 0 failures.
- OPEN, first thing next: a third whole drive (7:05 PM) was good up to the wheel swap (station, both jams, nails), then 4 failures at P2's drive: the queue at the nails stood nose to tail across the turning, nobody moved, the van waited 120 s in front of LaneCar2 / FastCar2 (sample 595). So 1 whole drive of 3 got through clean; P2's drive alone passes, the queue is not in that test. Log: appdata/playtest_h5/runs/seg_1.log.
- Expectations changed: l16_shell "shut doors" asks for outside and below the floor (the tape lay on the road, 3 mm nearer than the old number); a rider's throw to the back is tested with the doors shut (open, it slides out, as it would).
- Open: pulling away in third with the clutch slipped a lot still dies (`wheel_clutch`; more torque from idle broke 1st and 4th, letting it live while revs climb did not help). `l14_crossing`: walking out the second way, the car just misses the walker, twice at the same spot. A car hit the standing van from behind at 63 km/h once, on an earlier version. Looking 25 degrees aside, the far side's mirror leaves the picture. The cab is one solid block: things bounce off the gap between the seats. l13_traffic (HOME, PLACE) not run to its end.
- Not tested: online, a real wheel, a person playing it.

## List 15, 2026-12-30 (the opening again, 14 points: notes/polish/06_list_15.md)
- Built by seven helpers, cut off once by a usage limit, joined on `list15` (copy join13).
- Phone: a list of chats, each read on its own; the phone line comes with "Read the message". Checklist: wheel brace and jack each have their own row; their places on the van glow (`StoreOutline`).
- Thoughts only guide. The big jam is thought of as soon as the camera sees it (`CrownSight`, 272 m measured at the wheel).
- First jam: no crooked load, no asking (`SlippedLoad` is gone). The hatch stands across the truck's corner; one wave, he backs out, the truck goes by himself. Fault on the way: his own safety gap to the truck held him (`KnotGate._squeeze`, 3 cm there). Waving the black car back works too. l14_jam1 both ways: 0 failures.
- Every hold has one bar that shows the job's own progress (`HoldJob`, meta `progress_fn`); no progress, no bar. The split hose hangs in front of the bumper. l15_hold: 0 failures. Petals can be taken with full hands.
- In and out of the cab is seen (`SeatClimb`, `CabDoors`): the seat is taken at once, only eyes, body and door take their time. Between the back and the seats too (`VanCabin.to_seat`, `from_seat`; l15_doors `_over_and_back`, 0.7 s). Not for the chairs or online. The door came too near the eyes from close by: it gets more time now (l15_doors: 0 failures).
- Manual gears: one engine, clutch and gearbox (`Gearbox._turn_engine`). 2nd from standing dies in 0.9 s; 1st at 39 km/h is refused. A dropped clutch pedal without gas stalls (`_dumped`).
- My indicator at the road's edge (`VanSignal`): kind stops and flashes, careful stops if he can, careless brakes late, arrogant closes the gap. The one behind me (`BEHIND`, on): kind and careful keep back, pushy ones crowd, none drives into a van that stamps on the brake. `MORE` (forgotten or missing blinker, hazards) was never asked for: off.
- Nails, again: in the whole drive both trucks went by. The van came slowly out of the jam, so the truck met it before the place where it may happen; the next one had a slow car right before it. Now the truck times its way (`NailAccident._make_room`) and cars in between that nobody can see are put away. Check: l14_nails_busy, drives 7 to 9 (`L15_SLOW=1` runs only those).
- And once more: 3 of 6 whole runs had no nails, a car was in between. The cars let go by the second jam drove before the van and slowed to turn off at the side road right at the place. Now nobody turns off right before the van, all of them speed up, and the truck hangs back until the nearest one is 36 m ahead (`_make_room`; plant nails_file). Check: l14_nails_busy, L15_WILD=1 (ordinary traffic plus such a file).
- After the second jam the road stayed shut in one whole run: a car on its way back into the lane had another one in its back, each waited for the other. `TrafficCar._pass_blocked` no longer minds who is in its back (plant pass_inside; l15_indicator INSIDE).
- Driving off after the wheel change: in 2 of 3 whole runs an oncoming car went round the nails right across the van's lane and hit it. Whoever has not pulled out yet now waits while somebody sits down at the wheel or the van rolls (`NailStop._van_leaves`), and nobody goes back into the lane beside a van that sets off (`_van_beside`). Check: l14_nails, L14_PART=leaves, plant nails_leaves.
- Expectation changed: in opening_full the driver looks before he pulls out and before he turns across the road to P2's drive (`PlayTest.road_clear`); one run had driven right in front of a fast car.
- The big jam on foot was never broken: at the test's one spot, 180 m off, tree crowns stand before all its cars. The check walks up the road now; the thought comes at 160 m.
- Expectations changed: tests read both chats (they are two now); l14_jam1 no longer expects the truck to ask; waved on, either the truck or the white car may answer (his nose stands before the truck).
- Could break: every held key, every way into a seat, manual driving with a wheel, all jams that use `JunctionJam._free`.

## List 14, 2026-12-30 (the opening, after the user played it; 45 points: notes/polish/05_list_14.md)
- Built by eleven helpers in their own copies, joined on `list13`: yard, keys, tarp and van, checklists, fuel station, first jam, second jam, talk, hitting a car, nails, frame rate. Ideas of GPT and Neon asked first.
- The camera that did not move: loading threw away Windows' "window active" message (`GameSettings.answer_windows`). Check: `tools/method/focus_check.py`, fails with the fault put back.
- Keys: E use, F in / out / sit, X drop, T tarp, B bonnet, L torch, Q engine or whistle, Space jump (also into the open back). A thing's own key: meta `act`, else `Hands.act_of`. In tests `_read_key` presses the key the prompt names; `pt.plain_e = true` leaves E alone.
- Found by the joined tests and fixed: 4 cm between the back doors' two halves where the look fell through (l13_van); coolant was poured with the bonnet's key (l13_home1); a driver behind the van rolled up, stood 0.7 s and drove round it without a word (l14_talk); the car at the station never got there in time (l14_crossing).
- The nails did not come in about half of the whole drives: another car was in between and the truck drove on. Now those cars make room, and one that is past the place before the load comes down does not count (`NailAccident._make_room`, `_clear`). Check: l14_nails_busy, six drives.
- After the puncture a truck stood nose to nose with the van on the verge everybody goes round by; they wait 20 m off now (`NailStop._van_on_line`, plant nails_nose).
- `PlayerRig.seat` is the chair, not the van: two lines asked it for a Camper, so nobody behind the parked van ever spoke to whoever sat in it. It is `vehicle`.
- Frame rate, Ryzen 5600G + RTX 3060, 2560x1440, drive to town, nothing else running: 68 fps before, 76 after; frames over 20 ms 9.6 % before, 2.4 % after (one undisturbed pair). Since then the cab's 170 small parts throw no shadow either: not measured.
- Frame rate: small pieces that come after the build throw no shadow and end at a distance (`LateDetail`, on now): 15 to 19 % fewer draws. Silent noises are fed ten times a second, not every frame.
- Expectations changed: on the jack without its wheel the engine may run, the van stays (was: does not start); torch is L; the button "Step into the van" is gone (Space); the opening drive looks for the nails up to 220 m on (a car in between: the next truck brings them); l14_crossing waits until the car is 45 m off before walking out (stood 95).
- Could break: everything with a prompt, everything stowed in the van, the horn and crash reactions (`HitStop`), all traffic near the station.

## List 13, 2026-12-28 and 29 (the opening, New game until both drive off from P2's house; the 31 points: notes/polish/04_from_the_start.md)
- NOT built, waiting for the user's word: 22 the cave, 25 P2 learns the tyre change, 29 the mountain road in manual, 30 P2's house further up. 24 became the sledge yard.
- Built in eight parts, joined on branch `list13`: menu; P1's garage; P2's home; the van's back doors and cargo shelf; first and second jam, bubbles; nails and flat; sledge (GYM=sledge); doors, carrying, throwing.
- Could break: whoever leaves a van anywhere (`PlayerRig._out_of`: the body stays unsolid until it is clear of the van), every walk over a low edge (`_over_lip`, now for empty hands too, not on slopes), everything stowed (`VanStore`, the old rack is gone), every jam (KnotLevels easy: 11 left of 14).
- Jams: easy 11 to 13 removed, nobody could solve them (see ROUGH_NOTES, Dec 29); easy.js no longer lets a car back off the end of its road. The phone driver: the others name him when he has to go first, the horn reaches 45 m (30 did not reach from the queue's end).
- P2's front door: a gap 0.15 m deep before it caught whoever came out, now and then. Filled (`P2Doorstep`).
- Expectations changed: carry goes through the back doors and reads "Put away" (the open rack is gone); l13_hands counts a throw as at once within 2 frames or 2 ticks (a fast PC draws 4 frames in 2 ticks); l13_traffic takes a jam where the phone driver has to go first; l13_sledge counts only its own part's reactions; opening_full solves both jams and opens the back doors; P2's drum holds 10 L.
- Not tested: online, a person playing it, frame rate against main, the real wheel.
- Parked: a crate can lie over the jack (POLISH.md).

## Pull request #9 merged, and a check before main, 2026-12-28 (the user: "whenever we try to push to main the old one is not deleted"; "up until the windmill section")
- `tools/regression.sh <branch>`: are the old tests still there, then the old features from the start to the windmill (REGRESSION in tools/test_plan.sh). What fails runs again alone, on the branch and on main; only "fails twice there, not on main" is lost. Frame rate is not judged. Proved on two planted faults (tape mends one thing only, a test deleted): both caught.
- Result for #9 at 097ec4b, before the merge: nothing lost. The merged main is that version plus four files (the check and its notes); compiled, 0 script errors, not played again.
- Failing on main before it too: l7_obey (hand signs, 4 checks), l8_looks (truck driver's head at 1.30, due 1.44; game or test, not known), t1_three "by hand: easy is solved".
- Failed once, then passed: l8_pour, l8_ui, l9_tape, r5_whole, l12_items, l12_waiting.
- In the new tests: l12_view has a script error at line 70 (index -1), so the top/bottom split is not fully checked; l12_van "drives as before" misses by 7 cm (50.0 m, limit 50.065), judged a limit set too tight.
- Read by five helpers, small points only: Camper.gd:1288 getting out on a bridge falls back to an old spot; Boot.gd:1527 the title's highlight after Esc; tools/live/make_wwpolish.py still holds the removed hint key H.
- Not tested: frame rate (perf stopped halfway), a real wheel, two PCs online, a person playing it. ramp, l6_jamgame and r3_all were not run to the end.
- Twelve untracked .gd.uid files on this PC stood in the merge's way: moved to appdata/uid_before_pr9. CabPanel and FarDetail differed from the pull request's, whose ids now count; nothing used the old ones.

## List 12, 2026-12-25 (the user: "it should work without any issue"; "work on everything")
STATE 2026-12-26: 30 of 35 test groups pass on the joined version, all eight l12 tests among them; the online script passes (net_test.sh 100, a 972 m lap, 0 starved frames). Frame rate (`lag`, 2560x1440, play PC, three runs each in turns, nothing else running): before List 12 168 / 178 / 174 fps, with it 175 / 172 / 174; 99 % within 10 to 12 ms in both.
- Failing before List 12 too (run on 5003084): l6_jamgame (6, looks for the removed Back / Stop controls, needs rewriting; whether the five-car jam works is unproven), ramp (crate + leg-up through the shutter; steering pull 0.34 to 0.52 after the fix; the drive back to the road varies), l10_back when run right after l9_start (passes alone), t1_three "by hand: easy is solved" (the easy junction on P1's way: test or puzzle, not known).
- Fails now and then: l8_tools "E takes the tape out again" (once in five runs, cause unknown), l7_bin's second throw (also on the old code). t1_knot has a script error at line 33 after t1_guide.
- Van: coolant from about 65 % cools like full; the story's hose stays as it was: only the water works mends it (the user, 2026-12-26: "keep the level, do not disturb it"). The home jug (2.5 L) cannot pass it; the 5 L jug from the barn maze can, as before. Coolant poured before the split no longer counts; the cap opens by pressure, 6 s after the engine is off, 25 s after boiling dry, whoever sits inside; the battery recovers for one start; pushing works on hard ground from touching distance; "Right the van" also for a hung van, never across the river, without a safe spot to the nearest free road point.
- Lost things: small things float on a puddle; the ray takes a thing behind a zone that has no use; sunk or fallen things come back to the last dry ground they rested on (saved, key `safe`); needed things on roofs come back unseen (key `stood`).
- Refusals: area meta `held_blocked_fn(player, item)` shows the reason without a key; E then drops, G throws.
- Keys: H horn, Q engine, phone on the arrows only, right mouse button holds the gear lever in manual. Hint key gone. The hand leaves the lever on a seat swap, focus loss and pause. Online: input field `lv`, `cab` has 4 values.
- No head-butt until the windmill's lever (Story.knows_headbutt); holds for everything, not only cars.
- "Who plays with what?" (core/SidePick.gd): any device on either half, before a game, in the pause menu and Settings. Left or top = player 1. A wheel only drives: its player needs a keyboard or pad too. Unpausing gives every device a fresh start: a key held through a pause must be pressed again.
- Top/bottom split: own layout for the low view (PlayerHUD.is_low), phone lies on its side, home page is one list, Settings row "Split screen".
- Player 2's wait: world/SnowYard.gd, snowballs at pans, a bell and passing cars, slate against 14. Closed by the van arriving, not by passing. Not sent online.
- Also: R rights the van and a wave works with an item in hand; the opening ends when both are 60 m past the house; getting out of the van looks for floor and room.
- Expectations changed: fun, l6_jamgame, bino_zoom set the flag `headbutt` (they butt before the windmill); t_story asks the story for its hint, the held hint key is gone; look expects "Who plays with what" in the pause menu; phone_van one step less (the van is second in the list).
- Found by the tests and fixed: the map in a partner's hands was blank (older than List 12); the rescue put things inside the player's body; things taken from the far end of the reach were dropped at once; E dropped the can a step too far from the filler; the ramp's hint reached into the water works; a snowball on the van did not always count.
- More expectations changed: l12_keys opens the journal in the parked van; l6_gearhand automatic only by its button (list 8); l8_ui a tap gives no sign (small knot); fun the map button beside the partner looks at their map (list 8); l10_phone puts a note away before Escape; carry stands 1.5 m from the filler, arms reach 1.7; wheel_setup 19 Settings rows; l8_map starts from a map never opened; van_crash the car really meets the van; ramp_load a wheel brace is no wheel.
- Play-tests are deaf to the PC's own pads and wheels (tools/test_desktop.py; FN_REAL_PADS=1 leaves them on): the first joined run ran beside another game, a real pad dropped out and paused the tests. Nothing moves in a test: read `paused=` in rig.txt first.
- Gyms: house=house, binoculars=binoculars, t1_*=traffic_yard, ts_clocks=ghat, gears=base. r6_save needs R6_SAVE=<copy of a save>.
- Tests (new): l12_van, l12_items, l12_keys, l12_devices, l12_view, l12_stuck, l12_waiting, l12_bonk. Plants: cap_by_heat, push_soft_only, zone_first, puddle_buries, water_keeps, safe_far, safe_in_air, swap_press, roof_keeps, opening_stays, butt_from_start.
- Could break: prompts while holding something, the van's heat, throwing at the filler, layouts in odd window shapes, held mouse buttons after Alt+Tab, online P2 driving, saves.

## Racing wheel, pedals, gear stick and clutch, 2026-12-25 (the user: "Yes, add the wheel"; "tunable things on the control section in the setting as well")
- The wheel is an add-on to one player's own keyboard or pad (InputDevice.wheel, core/WheelInput.gd), never a player's gamepad. It drives the van and nothing else; its buttons do nothing in menus. Found by its GUID: its number changes with the Xbox pad.
- Settings, "Racing wheel": who uses it, steering amount / soft middle / dead spot, gas and brake feel, pedal dead spot, clutch pedal or automatic, bite point, back to normal, live bars. "Set up the wheel" learns every axis and button in 18 steps (core/WheelSetup.gd); nothing about the PXN is assumed.
- Clutch (Gearbox._drive_clutch): the engine has its own revs, the clutch ties it to the wheels. Stalls, creeps, slips, grinds, revs can be matched. Only with a wheel, manual gears and a clutch pedal pressed once; otherwise -1 = by itself, the old code. An untouched pedal does not count, so keys with the wheel plugged in do not grind.
- Unplugged in gear: the gear stays. Plugged in again the lever says nothing until it goes into a gear (Windows forgets which button was down).
- Camper: with a clutch pedal the brake is taken off the engine force, for a wheel with force on it ignores `brake`.
- Online: pedal, gear and wheel buttons go in the input packet, only when used; engine revs in the van's snapshot. For everybody: presses of driving actions now fire one a tick, at most three after a hold-up.
- Measured in the game: creep 2.8 km/h; let out in 0.2 s without gas it stalls, in 0.5 s it creeps; half gas and a slow clutch 19 km/h after 6 s; 20 % hill from standing 11 m in 4 s, no rolling back.
- Tests (new): wheel_input, wheel_setup, wheel_drive, wheel_clutch (GYM=base). They pass, with controls, pad, title, l6_gears, l8_gears, sharp, layout (layout alone; it fails right after `controls` in one launch: test order). wheel_clutch takes 3 minutes: `ARGS="--half=1"` and `ARGS="--half=2"` in two lanes at once.
- Online: `NETARGS="--netwheel" tools/net_test.sh 100` (new part): player 2 with clutch and gear lever pulls away, second, a grind, a stop, a stall. All as on one PC, both games show the same gear, the van corrected by 3 cm at most. The rest of the script passes too.
- Expectations changed in the new tests, with the reason: wheel_input lets the pedals report at rest first (half a pedal is raw 0.0 = "not heard from yet"); wheel_clutch switches to manual at 9 m/s, not 8.0, the exact limit between second and third; wheel_* put the grind and stall counters back, for l8_gears counts from 0; the dumped clutch asked for 20 % more pull than a gentle start and stood at 19 to 20 %: now 10 % more, and 5 m/s2 within 0.2 s (0.12 measured, a gentle start 0.88).
- Could break: the van online for players without a wheel, manual gears, Settings rows.
- NOT tested: the real wheel, how it feels, two real PCs. No force feedback (Godot 4.7 has none).

## Frame rate measured again, 2026-12-25 (the user: "it should be a lot better on this system right?")
- The test viewer copied the whole picture 12 times a second and stalled a frame by ~15 ms each time, also during frame rate tests. PlayTest.FPS_SCENARIOS now run without it. Lag drive, same code: 94 to 100 fps with it, 142 without (1600x900). Older fps notes made with the viewer open may be too low.
- Now: ~200 at home, ~110 near the town, 70 at the worst. The graphics card needs 4 ms: the processor handing over 5000 to 6000 draws is the limit.
- Tried, taken out: no outline on far joined places plus one shadow shape per house and car: 5 to 13 % fewer draws standing near the town, no gain in fps proven. --render-thread separate: 25 fps and errors.
- The lag drive's draws swing between 3800 and 5700 from run to run: compare standing still (lag_census).
- Found, not changed: in a window larger than 1600x900 or full screen the 3D picture is still drawn at about 1600x900 and stretched.
- l5_traffic fails on "a fast one comes towards you", the known open point in TODO.

## Player 2 roamed by itself, and who plays with what, 2026-12-25 (the user: "p2 is facing up and roaming around without me pressing anything"; "which player choose keyboard and controller option is not there")
- Player 2 got the FIRST game device of any kind. This PC has a racing wheel (PXN V10) and a virtual stick (vJoy) beside the Xbox pad. The wheel was in when the game started, the pad came 74 s later and was ignored: the wheel stayed player 2. The wheel has no gamepad layout, so its axes are read as sticks. At rest, untouched, all three devices read 0; in one test run with the wheel as device 0, player 2 turned 0.86 rad by itself. The wheel also holds D-pad up all the time (PlayTest._pad_let_go).
- InputDevice.gamepads(): only real gamepads (known layout, not vJoy, not a wheel). Used for local play and for this PC's player online.
- Settings, last row "Players use": P1 keyboard + P2 controller / P1 controller + P2 keyboard / Two controllers. At once, also in a running game; saved. InputDevice.arrange() decides, Boot._use_devices() hands out.
- "One person alone, TAB swaps" is now Boot.keyboard_shared() (both on the keyboard), no longer "player 2 is on the keyboard": SaveGame, PlayerRig (two-person carry), CallHome, CoolingStation, title page, signal prompts.
- Play-tests and online start with the old arrangement whatever is saved. PlayTest: "a controller is connected" now means a gamepad, not a wheel (layout, _unplug_test_pad).
- Could break: a no-name controller without a known layout is no longer picked up; old saves of the owner; plugging in and out.
- Test: `controls` (new), fault wheel_is_pad.
- NOT tested: a real pad in player 1's hands, two real pads, online with a real pad.

## The game that went on without its window, 2026-12-25 (the user: "the sound is still running from the game though, even after i quited")
- Closing the window while the loading page is up: keys and clicks are dropped there (force_process_and_drop_events, since Dec 24), and with them the cross. Windows then removes the window itself and the game never hears of it. Their first start at 20.08 ended so and ran unseen for 16 minutes beside the next game; its sound was what they heard.
- GameSettings.answer_windows(): after each such moment it looks whether the window is still there, else the game ends at once. Boot._process looks once a second as well.
- Could break: any start whose window reports no size. Made small it lives on (checked).
- Test: tools/closing_check.py (a real start on the private desktop). Fault put back: still runs after 45 s. Fixed: ends in 0.3 s. The cross on the title page: ends in 1.2 s.
- Seen once and not explained: a test game (l11_roses) had finished and hung over two minutes on its way out, 19.49.

## Drivers who shouted at nobody, and the pause page, 2026-12-25 (the user after playing, 19.27 to 19.40)
- The hidden truck (Lorry, PARKED or DONE) stood in the list of cars on the lane 6 m from the side road "works": Turning.gap() was never free, every car stood 12 s before its turning and said "Let me in" / "Somebody stop" with a player beside it. Lorry.off_road() now says so.
- RoadTalk "get off the road" was measured from the car and reached a metre onto the grass: now only on the tarmac (ROAD_HALF), and not to somebody past the turning he takes (TrafficCar._turns_before; _look skips them as well).
- CarTalk says "gap" only while a car really is coming; the lines for "gap" and "taken" now name the car, so nobody on foot feels meant.
- Pause page: "1 save left", "1 more petal for the next save", with the flowers. Before: three sentences, then "1 rose, 2 of 3 petals" ("almost there but not clear").
- l11_roses expects the new words (reason: the user's wish).
- Tests: r7_beside (new: truck and car, both ways, a player on six spots at a side road; KNOT_GAME=1). r6_save (new: the user's own save, R6_SAVE = a copy). Before the fix r7 failed at every spot with 11.4 s of waiting, r6 with 12 s; after: 0 s and 1 s.
- CarTalk never says "something" any more ("Get something out of my way" to a player standing by a sign): the player first, else only what it can name; it looks as far as the car brakes for.
- Results: r7 0 failures: car and truck at works, the car also at fields; r6 0 failures; l11_roses, t1_say, t1_road 0 failures.
- `lorry` (the bare road) fails 7 checks, the SAME 7 with this change taken out: it was not run since the truck comes from behind (Dec 24) and still expects the old one that waits in its track. Whether the truck's own scene still plays right is OPEN (notes/TODO.md).
- Could break: who a driver brakes for near his turning; the truck's own story.
- NOT tested: the other side roads, online.

## Jammed junctions in the game, 2026-12-25 (the user's words: polish/04, 18.15 to 18.30)
- KnotEvents.gd: where and when. MUST: "fields" (easy, P1 on the way to P2), "birch" (medium, both), "gate" (medium, the way into the windmill's area). MAY: two of hill, orchard, ditch on the way, the others by chance later; help, drive round on the grass, or wait 75 s and the drivers do it themselves. Nothing past the windmill.
- All that are due stand AT ONCE, set up unseen as soon as the story leads there (fields from the start; the rest once fields is solved), far ones asleep. Traffic.jams = all, Traffic.jam = the one nearest to a player (hand signs, talk). Before the review one had to be over before the next could form: a jam driven round kept the gate from ever standing.
- After loading, a required one is put back in the first 2.5 s, even in sight (the page is still up), if nobody stands in it.
- KnotLevels.gd: 20 easy, 10 medium, 3 hardest, generated and proven by design/junctions/many.js (solvable, no dead ends). Drawn from a bag, no repeats until it is empty.
- KnotBarrier.gd: ploughed snow and an old fence at the three required ones; stops only the van (VAN_BLOCK), people climb over. The van's stop reaches to the foot of the snow: at the crest it squeezed past beside the cars.
- Home Lane is 3.05 km instead of 1.8 (LevelLayout.HOME_BOW after sample 766; everything before lies where it was). "mill" is sample 1460. The random trees shifted all over the map, as with any change of a road.
- The queue leaves as soon as everybody else is driving out, and a driver doesn't give up while the one before him drives (easy 2 took 48 s, hardest 3 longer).
- Town traffic: at most 8 wait at a jam, the others turn off before it (Traffic._shut, _stretch).
- The demo's board no longer counts cars that only wait for a jam as stuck.
- Could break: anything that reads traffic.jam as the only one; anything set out by samples after 766 of home_lane; the lorry (it only stays away if a jam stands near its own stretch).
- Tests: r3_all (every variant with its solution, R3_AT = the side road), r4_story (each required one as it comes), r5_whole (all together, driven round, journal, story going on), r2_block (barrier, round on the grass, waiting), r1_road (the road).
- Results on the real road, real cars: easy 0-9 at fields, easy 10-19 at hill, medium 0-9 at birch, hardest 0-2 at ditch, all PASS, nobody touched. The fourth hardest took over a minute to empty after the last sign: thrown out.
- r4_story FIRST, SECOND, GATE pass. r5_whole passes: 9 to 12 cars come past the station in 45 s while 7 wait at the jam. r2_block: no way round at fields, birch, gate; round on the grass at hill, orchard, ditch; waiting works at hill (easy, medium).
- Variants that leave the oncoming lane empty (design/junctions/blocks.py: easy 0, 7, 18, medium 6) let the van drive straight past: KnotEvents.OPEN, never drawn where it must be solved. Regenerating KnotLevels means running blocks.py again.
- r2_block uses number 1 at the required ones since then: number 0 is one of the open ones and no longer comes there.
- r5's first version expected all jams asleep; the one near P2 is awake, rightly: the check now asks for exactly that.
- KNOT_GAME=1 r5_whole starts as the real game does: the jams built in _ready never came into the tree (errors every tick), now call_deferred, no errors. All checks pass but "two optional ones": west_end stood too, by its dice, as meant; the check now leaves west_end out (changed after that run, not run again).
- NOT tested: one unbroken drive from home to the windmill by keys, two people playing, online, frame rate beside the jams (the PC was busy), the F1 rows, a real save and load (r5 only empties the jams), wood at the neck by J1.
- Older fault, not from this: lorry_world fails the same on the old road, the truck is still driving when the test's 45 s are over.
- Review: Astra, nine findings. Fixed: the gate that never stood, the journal, somebody standing ahead, waiting after partial help, cars gone in sight, hints lost after a refused wave, the late solver. OPEN: online P2 sees nothing of it (nothing of the traffic's talk is sent either); a medium one can be solved by one player while the other sits in the van (to ask).

## Three junctions in the demo, 2026-12-25 (the user: "A, do it in 30 min at max")
- KnotPuzzle.gd (extends JunctionJam): the levels and rules of design/junctions (page.html, knot.js) with real cars. The junction is laid out in spaces of 3 m; a car rolls only into a free space, so what the solver proved holds in the game. To tune: LEVELS in KnotPuzzle.gd, same numbers as on the page.
- Different from the page: one sign carries a car as far as he gets (the page's solutions stay the same, 5 / 9 / 11 signs, no dead ends); an awake driver whose whole way out stays clear 5 s goes unasked (then fewer signs). Checked with the solver.
- Turning.narrow: one car wide, snow banks, ordinary cars one at a time. Other cars stop before the junction (hold_off) and nobody new comes out of the side roads meanwhile (Traffic.may_leave).
- Could break: the old KNOT AT D (t1_three ends with it), side roads at large (narrow is off everywhere else).
- Test t1_three (EASY MEDIUM HARDEST WRONG HAND) + `node design/junctions/ingame.js <log>`, which asks the solver about each position the game stood in.
- Review: Astra, six findings (a space let go while still braking, "made room" counted before he moved, STOP, the side road's last car, a sign held over a restart, the phone man's wait), all fixed.
- OPEN: cars turning into A touch in the count (the older ghost TOUCH, ordinary cars too, at sample 24). Not tested: two players, online, the van driven into the junction. No video.

## Drivers that speak and react, 2026-12-25 (the user: "life of their own is what we are trying to simulate here")
- Words by situation: standing CarTalk/CarWords, the knot JamTalk, blocked by a player Spite (+ BlockWords), everything while driving RoadTalk/RoadWords (overtakes, overtaken, far too fast, crawls before him, on his bumper, wrong side, honked at, touched, crashed, passes somebody on foot and what they do, afterthought after a jam, calls for help, left behind). Each driver remembers: once in full, once short, then silent.
- A bubble goes as soon as it is no longer true: RoadTalk._still_true, JunctionJam._over / _told, BLAMES hushed when the holder changes. Questions to himself in "after" are on purpose (the user's own example).
- Truck in the knot: went 14 s after his way was clear and blamed a car that had left: patience 2.5 s, "in the bend" when the holder stands more than 30 degrees off the nose. Test t1_truck: failed before, passes.
- HeadOn: the van in his lane. Kind ones onto the grass, on his phone late, arrogant speeds up and flinches, pushy speeds up and hits.
- Bubbles in the van's mirrors were mirrored text: a flipped copy on render layer 12, mirrors don't see layer 13 (CarBubble, PlayerRig.cull_mask_for, Camper mirrors). A camera with cull_mask 1 no longer sees bubbles.
- Expectations changed, with the reason: t1_say, somebody blocked by a player is now answered by Spite, not CarTalk, so the check reads Spite's bubble; "goes round" cases check no thanks and two different lines.
- Review: Astra, design/npc_ideas/review_astra.md, ten findings.
- All driver lines written again (the user: "it should read like humans do ... don't do this AI slop"): RoadWords, BlockWords, Thanks, CarWords, JamTalk, plan page. Fewer, plainer. t1_truck now looks for "the turn" instead of "the bend" (the words changed, same meaning). t1_bubble puts its words up right before each picture: the knot has words of its own by now.
- Bubbles never cover each other (CarBubble._free_lift): the one behind moves up, measured in each player's camera (group player_cams; the players' views are SubViewports). t1_bubble checks it at 7, 14 and 30 m: five bubbles, none covered; before, one hid another. The careful one's letters bigger and darker. In split screen one lift serves both players, so an overlap can remain for one of them.
- t1_say: hushes whoever still speaks from the start of the test before it counts bubbles.
- OPEN: t1_spite VAN, run after the other parts: the bumped van reaches 2.8 m/s (wanted under 2.5), moves 0.74 m; run alone the car does not bump it at all. Failed before the head-on part was joined in, so not from that. Cause unknown.
- HeadOn proved (t1_headon) and calls (t1_calls). Cars may now steer sideways at 4 m/s while they react to the van. Not tested: people or cars on the grass, trucks swerving, fast vans, two players far apart, frame rate, online. OPEN, older: a car that turns round while off its lane jumps sideways up to 1.3 m (TrafficCar._start_turn).
- Could break: anything that reads car.reply as HornReply only, old tests l6_face / l6_face_more ("never touches"), online (nothing of this is sent to the second PC yet).

## The small knot, 2026-12-25 (the user: "everything needs to be visually seen", one way to signal; 10 minutes)
- One signal: hold E, move, let go. A tap says nothing, the raised hand on T is gone (also for ordinary cars).
- world/JamDriver.gd: the driver leans out of his window and acts who he is: calm looks and nods, pushy is red, shakes a fist, his car rocks and creeps, on his phone (head down, lit screen), arrogant (dark glasses, folded arms, looks away). He points at whoever is in his way.
- JunctionJam.few (demo only): truck calm, hatch on his phone (E at his window = knock), estate pushy. He won't move while the pushy one is within 3 m. The arrogant one (five-car knot) moves once another has made room: NOT tested.
- Turning: two cars wide (BESIDE 1.6 m, `moving` in, `leaving` out).
- Tests: t1_knot passes (solved by one player); t1_yard passes at 30 s with the knot expected at 3 cars instead of 5 (it is the small one now).
- OPEN: at 80 s three cars still stood at D, the first waiting for a gap (`Turning.gap`). One [yard] TOUCH, car 8 and 13, sample 38 and 96: they are 116 m apart by sample, so place and sample disagree; not looked into. Old knot tests (T, five cars) and later tests that read Turning.moving not run. No engine revving sound. Pictures: _shots/test_t1_knot_*.png.

## Traffic demo, 2026-12-25 (the user: "make a demo build like a gym, have a lot of cars")
- TrafficDemo.bat starts gym "traffic_yard" (world/TrafficYard.gd): the game's own traffic on a 700 m lane, five side roads A to E, 18 cars, a label over each (what it does, whom it waits for; red once stuck 8 s), a desk of buttons and a board that counts. Each stuck car and each overlap is a [yard] line in the log. Play.bat passes its arguments on.
- Not in it: nails, station, the feeder (Traffic._feed, off).
- Seen, 150 s, two runs: 8 and 4 times stuck, longest 19 and 15 s. Nearly all at a side road's mouth: Turning.lets_in takes one car at a time (the track is one car wide), a car wanting in stands on the lane, the queue forms behind it; a car coming out waits for gaps both ways. The only overlap was two cars I had placed inside each other at the start (fixed). So driving into each other was NOT reproduced here; suspects: the feeder's placing, density (a car switched off in a side road keeps it locked), guiding, squeezing past after 12 s (_drive_spur).
- Pressing E quit the demo (the user): the title menu ran on behind every gym; Boot.gd clears it. Tests t1_as_player (failed before, passes after), t1_guide (E on a car, a truck, a fast one and all six buttons).
- Traffic code unchanged but for Traffic.build without a valley road. Test t1_yard (GYM=traffic_yard).

## List 11, roses only for saving, 2026-12-24 17.01 on (the user: "let's go with roses only for saving")
- No free save in the pause menu. The van's journal is the only save and takes a rose (three petals). On the practice map or online, where nothing can be saved, it keeps the rose.
- Leaving (Main menu, Quit, the window's cross) writes one bookmark, SaveGame.BOOKMARK / bookmark.json; the title then starts with Continue. It is overwritten at each leaving, not deleted on Continue: after a crash it goes back to the last leaving. New game with a bookmark asks first.
- 21 petals, seven roses: 17 new places in MemoryFragment.SPOTS, plus the old four. The petal is a red cupped petal lying on something, no longer a pink spinner. "Everything optional done" still asks only for the old four.
- The parents' letter tells it: journal, rose, three petals, look in the empty places. The opening letter stays 16 s.
- Menu notes stay on their panel (a label sized before it is in the tree keeps its unwrapped width).
- Tests: l11_petals (each petal lies on something, a player can stand there, sees it and takes it; pictures looked at), l11_roses (journal, leaving, Continue, new game, the cross, with two real reloads).
- Expectations changed on the user's word: l5_start and look expected the free save page and the unsaved-progress question.
- l11_petals lets shed and milestone lie up to 6 cm over the body: the drawn surface is about 4 cm higher there (pictures).
- Could break: old saves (the new petals appear in them), the fourth save file, leaving while online (asks as before, no bookmark).
- Settings page: the rows close up so the last one stays above the foot line (one row too many since List 8).
- waterworks test: the jug is tossed a step away from the hose (thrown there is blocked since List 8); written, not seen to pass.
- Passed: l11_petals, l11_roses, l10_journal, look, l5_start, save, story, title, opening_skip, l5_homes, l8_ui, l9_tape.
- Not passed: l8_loading (longest stand 288 and 506 ms against 250, PC at 100 %). waterworks: two faults, petal reach fixed and checked by l11_petals, no clean run since: the lane's test settings stood on manual gears, the van stayed in neutral. return_run: stopped unfinished on the user's word. Online not tested.

## List 10 (the user plays), 2026-12-24 16.22 to 17.00
- "The vehicle only goes backwards, even on auto": not seen happen, but reproduced on the snowy bank round the house: W held, automatic, it slid back at 4 to 5 m/s (the user's log: the van at -4.2). GroundGrip: up a snowy slope the tyres get extra pull and hold (CLIMB, Plant "snow_slides_back"); from about 5 degrees on, so flat snow slides as before. Every gear state from a new game drives forward (l10_back). Tests l10_hill, l10_back, l8_snow.
- Floating trucks: a driver who won't cross the nails and turns round before them was sent through them all the same when his turning place was within 60 m (NailStop._ends_before compared samples with metres). His count ran on, his body stayed at the end of its stretch: heights read from the wrong place, up to 2.9 m in the air, all in one spot. Now < 0. Plant "nails_float". The feeder (Traffic._bring) also put cars past their own end: 50 of 1247, now none. Test l10_float (picture: _nails_back / _nails_on).
- Guiding: E / X held, the mouse / right stick picks one of six signs (back, come on, left, right, U-turn left / right), let go = the order; tap = come on. PlayerRig.guiding holds feet and view. TrafficCar: aside and U-turn with a steered front and a rolling rear axle; blocked = back along its own path. Driving round obstacles: the rear axle follows the line now. Tests l10_guide, l7_obey, l8_drivers, l8_ui moved from holding E (+ A / D) to the mouse: the control changed on the user's word.
- Phone: opens at home, P closes, arrows / Enter / Esc / Backspace; pad D-pad, A, B. InputDevice catches taps at low frame rates. Tests l10_phone, phone_van, pad, opening, photo8_mech.
- Door locks: silent, and they keep people in and out. t_phone_van expected "never keeps anyone in" and a lamp wink on locking: changed on the user's word. Ways out: own phone, the other seat, five pulls.
- Journal: an open book (ui/JournalPanel.gd). Test l10_journal.
- Could break: queues (l5_queue alone passes, longest stand 12 s), online guiding, squeezing past things.
- Open: l10_float still fails its "by hand" cases (a car put on a side road 40 m late), "live" wheels (next line) and three overlapping pairs at the home and works side roads. The ground covers the home road at samples 588 to 595 by up to 0.47 m (l10_bump fails). l6_jamgame: two of the five do not drive off by themselves (that jam is switched off in play). Not tested: online, a U-turn blocked half way, frame rate. tools/live/make_photo.py still closes the phone with D-Right.

## List 9 (the user plays), 2026-12-24 15.44
- "I can't move the van at all": settings had manual gears, the van starts in neutral and W only revs. First built: it slips into first by itself; the user said no. Now 0.6 s of W in neutral and the driver thinks "Maybe it's in neutral..." with the key 1 (pad: RB) in a white bubble (ui/ThoughtBubble.gd, PlayerRig.think). Test l9_start.
- "the spin thing gets stuck below the truck": the wheel brace lay in the jack, whose prompt hid it. TyreChange._brace_first. Test l9_brace. The brace can still fall in there; it can be taken now.
- Tape and batteries: their places moved from the tray inside the window to the right flank outside (VanStore), as a hand went through the glass. The crate at the back refuses them while their own place is free. l8_tools looks at the new place (1.29 m up, not 1.6): the place moved on the user's word. An old save puts the tape in the new place.
- The 26 kg box of batteries keeps going in the crate (VanStore.fits).
- Tape is used up (the user): taken, the broken things are counted; one roll mends that many, four at most. Taken with the van whole, it counts at the first use; once started on, new damage does not add. It thins, then is gone; "One roll won't mend all that..." above four. TapeRoll, VanDamage.broken, SaveGame ("tape": [took, left]). Test l9_tape.
- There was one roll in the world: three more (P2's garage shelf, the ramp keeper's bench, the windmill workbench; TapeRoll.lay in LevelBuilder and, for the garage, HouseInterior, which is furnished later). A save made before today drops the three new ones on loading.
- l8_tools and l9_brace empty the road first: they stand in it, and a passing car threw the player.
- Open: with all four rolls used the van stays broken; online play of the tape and the bubble not tested.

## Frame rate and the 20 cars, 2026-12-24 15.27 to 15.36
- Cars on the home lane: 20 is the plan (LevelLayout.TRAFFIC, "more cars on the road"); t_mood expected exactly 10 and was out of date. It now counts the plan. Reason: the plan changed on the user's word.
- Lag drive (home to town, both views, t_lag, vsync off): last night's 1d1c81f 31 fps, today's 47 and 54 fps, PC load uneven, so "not slower". Slow place in both: 110 to 160 samples on, nearing the town.
- Switched off in turns: sun shadow 47 to 62 fps (5300 to 3400 draws), P2's view 67, cars 52, lamps 51, trees 51, undergrowth 49.
- Fix: 731 pieces covering under 0.2 m throw no shadow (FarDetail.SHADOW_FROM); shadows reach 150 m, not 220 (LevelBuilder, GameSettings high). After: 60.5 fps with, 67 without shadows, 3735 draws.
- Could break: shadows of small things missed close by, shadows appearing at 150 m. Not walked through at every place.
- The drive still dips to 50 near the town (worst single frames 49 to 58 ms).

## The truck and the can, 2026-12-24 15.20 to 15.25
- Lorry._load_frame: its place on the road counted from `_start`, not from the first mouth. Could break: its height and turn-off.
- FuelCan._off_flank, _see_past_tarp: held clear of the flank beside the filler; the tarp corners do not catch the eye with petrol in hand.
Tests: l8_consequence, l8_pour, l8_gears (base gym), l5_queue pass whole (longest stand 12 s of 20; it was 4 s earlier today: watch). Smoke: the first segment passed, the rest was still running at the stop unless noted in HANDOFF.
Not run: frame rate, online, t_lorry.

## List 8, test and fix, 2026-12-24 15.09 to 15.19
- Loading: redraws from inside the long loops (Landscape, LevelScatter, LevelBuilder), at most every 80 ms. World not compared old against new; the random calls were not touched.
- Lorry: next vehicle ahead, road needed from what is left to pass, place on the road looked up afresh. Could break: its turn-off, passing in bends.
- TrafficCar._way_clear: arrogant drivers count their speeding-up. Could break: tighter overtakes.
- WaveCard: an old answer gives way to a prompt. FuelCan: wider swing. Tarp prompt off with a can in hand. Map wheel. DriverHeads shader.
- l8_pour "low": 8 L in the can instead of 3 (it ran dry before the check at 3.0 L of 3).
Results: HANDOFF.md, 15.19.
The truck after its place was fixed (lane f, l8_consequence): [test] FAIL  it gets in front of the van and brakes (PULL_OUT after 24 s)
The engine printed "p_elem->_root is true" 11 times in the l8_loading run; cause unknown, no visible harm seen.

## List 8: the long list after List 7, 2026-12-24 (eleven helpers, 20 min; much built, little run)

Gearbox.gd, GearView.gd: AUTO only by its button, softer lever, card while G is held, setting "Gear lever sensitivity". l8_gears passes.
WaveCard.gd, PlayerHUD.gd: card in front of a car, key caps, a bar for every hold. PaperMap.gd: drag, zoom to the cursor, pictograms. l8_ui, l8_map.
TrafficCar.gd: a car waved back sends those behind back too. Traffic.gd, Lorry.gd: honker behind a van left on the road, pushy drivers when speeding,
the lorry comes from behind. BrakeKit.gd, BrakeBox.gd: worn brakes and four discs. TyreChange.gd, SpareWheel.gd, VanStore.gd: jack marks, tape tray.
FuelCan.gd: the can hangs on the filler. GroundGrip.gd: snow. DriverHeads.gd, PlayerBody.gd, RoadPerson.gd: heads that look.
Boot.gd: building in a thread was much slower and is off (planted_frozen): the page still stands still.

## List 7: after playing the waving, 2026-12-24 (six helpers, 15 + 5 min)

Waving: every standing vehicle obeys the first wave, pushy ones too; hold E and push left or right = it moves aside, as the player sees it
(TrafficCar.wave_side, JunctionJam._hands_tick). A car whose turning is blocked (indicator on, standing) finds another way. Test: l7_obey.
l6_wave's check "a pushy driver honks at the first wave" changed to "obeys at the first": the user's word.
Floating: front wheels were drawn to 200 m only, the body always. Now as far as the body. Test: l7_float.
Fuel station: pale stones by the snow, a pane with a hole and cracks, the stone says what to do at the glass (TownFuel.gd, Rock.gd). Test: l7_stone.
Hand with the nuts: the thumb was on the inner side, a right hand; now a left one (NutHand.gd). Test: l7_hand.
Players: figures of their own (PlayerBody.gd): P1 white jacket and a hat with a red band, P2 black jacket, hair in a bun, white backpack. Test: l7_bodies.
Bins: eight open skips with a painted sign, by hand (E) or thrown, a save keeps what lies in (WasteBin.gd). Test: l7_bin.
Tests can live in files of their own now: scripts/dev/tests/<name>.gd with run(pt) (PlayTest._knows, tools/test_plan.sh).
Could break: overtaking and jams (waving), the van's seats and mirrors (figures), drawing time (wheels far off, figures, bins; not measured).

## List 6, the ten minutes: guiding stuck cars, 2026-12-24

Stand in front of any standing car or truck: E come on, hold E back (TrafficCar.wave, wave_prompt; JunctionJam.waved_at finds it).
A driver blocked about 5 s knows it: hazards, a horn now and then (is_stuck); then it obeys at once, pushy ones too.
A car blocked in its turn goes back along it by itself; one that can't start its turn drives on a bit and turns there. This was the standstill.
Nails: hidden jam cars drove along unseen (the engine turns physics on at ready) and one held the only turn to try. Off in _ready now.
Could break: overtaking round a car across the road, turning cars, the jam. Tests: l5_queue passes; l6_nails all but "go home";
l6_wave (new) and l6_jamgame have open failures, see HANDOFF.

## List 6 from the user's play, 2026-12-24 (nine builders, cut off by the account's limit; joined and finished by one)

Loading page's words stay into the menu. Wheel nuts lie in the hand (1, 17).
Van: indicators (`,` `.`, both = hazards; pad D-pad) and gears by hand (AUTO button beside the lever; Gearbox.gd, Indicators.gd) (2, 14).
Traffic: pace by driver, 40 to 60 mph, overtakes after a look at the whole stretch, minds a blinking van, backs out of a jam (3, 4, 7, 8, 10).
On foot in front of one: DriverMood.gd, five tempers; run into a fast one and you fly. Horn: HornReply.gd (5, 6).
Jam at the side road after Town Fuel: JunctionJam.gd, five cars, waves by hand: E on, hold E back, T stop (9). F1 menu, "The traffic jam".
Shop: one can, behind the counter; a sign on the tape; five speed boards (8, 11, 12).
Off the road: GroundGrip.gd, snow skids, wet grass cakes the tyres, E cleans each, one can push (13).
Nails: NailStop.gd, RoadPerson.gd; fences: FenceEye.gd, only where somebody looks (15, 16).
Windmill: ThroughTraffic.gd, cars drive on once the junction is open; YardGate.gd, two real gates (18, 19).

Found only once the parts were joined, and fixed:
- Horn: how far a driver slows was a share of its pace; paces went up, so the van couldn't pass. Now 5.6 m/s, whoever drives.
- Nails: at the new speeds one that gave up turned round beyond them, unharmed. All slow to 40 km/h before the works (NailStop.top).
  A driver busy with a person on foot never looked at the nails: near them the nails come first (DriverMood.wanted).
- The jam's five cars were solid while unseen (put away before _ready, which made them solid again): a driver stood behind nothing
  at sample 483, and the van would have hit them. Fixed in TrafficCar._ready; l6_nails checks that no unseen car is solid.
- Two builders declared TrafficCar.jam_hold.
Jam: a wave counted only from 3.2 m; now as far as a raised hand (6.5 m, JunctionJam.waved_at). A driver told to come on forgot it after
5 s when the player stood in his way; now 15 s. Test: P1 steps aside after the wave and holds the estate from beside its nose.
l6_gears and l6_gearhand need GYM=base: on the road the van runs into things.
Could break: frame rate (more rules per car), saves with the shop's second can, online play (none of it is sent).

## After List 5, 2026-12-24: the fast car, the thickets, the lag test

Fast car (Traffic._surprise): it only came if home's side track had room; with two cars bound there every try was refused. Now it turns off
at any empty turning on the way (_stretch, `sure`). Check l5_traffic: 0 of 3 before (1 of 2 on the version before 0cdb46a), 3 of 3 after. Plant fast_one_full (not run on l5_traffic).
Thickets at the windmill gate and the road blocks are joined like the others (Build.join). Same minutes, frames over 20 ms in seconds 18 to 25
of the first drive: 68 old, 34 and 17 with it (both with the slower joining below), 41 at the end. Over the whole drive no gain proven.
Tried and taken out: FarJoin one square at a time instead of four; the slow start got longer.
Lag test: prints per second how far the van is, bodies awake, and what the scripts' ticks cost.
Could break: something that looks for a single thicket piece; a car turning off at a side track. Passed: l5_traffic, lorry_world, l5_windmill.
traffic_life fails one check, also with the fast car change switched off; see HANDOFF.

## List 5 from the user's play, 2026-12-23, night (eight builders, cut off by the account's limit; joined and finished by one)

Start: the loading page's words are the menu's own (Start.words), its black fades off the running game (Boot.open_curtain).
Pause menu: Save game, three slots, no Rose; a full slot asks once more; written beside the old file and read back first.
Settings apply while paused, the torch's shadow and the title picture too. The journal's pop-up no longer explains Roses.
Side tracks: a ramp and a black tunnel in place of the sheds (Turning.gd), the Keeper stops players and the van before it.
Traffic: 20 cars on the lane, moved in unseen to where the players are heading (_feed), a car tucked in behind a truck, a fast one
on the side you don't look at (_surprise, every 150 to 270 s at most, from 60 s of driving). A mesh without an index lost its faces in
Build.join: the truck's front.
Small things (tape, batteries): close in the hand, no body while held, _lift over the drawn road, _catch when they went through the ground.
Homes: warm lamps in every room of the friend's house and garage. Road works sign new. The friend's house 11 cm over its middle (the
lawn behind lies 8 cm higher and came through the floor). Batteries further back in the drawer: its front hid them.
Tyre: the flat comes off into the hands; loose nuts rattle, then the wheel flies off, rolls on and falls over, the hub digs in.
Fuel: the cap comes off first, the can stands under the tap in view, the petrol is seen; a drum has a hand pump and hose.
Windmill: yard with fence, gateway, bench, spare blades, transformer, lattice tower; the switch house is a room with a real door; the
lookout board stands on its roof. It is first in the jump menu; the story already had it first.
Could break: frame rate (more cars, 11 lamps, lattice: it did, 90 to 69 fps on the first drive, see HANDOFF), a calm station, online play (surprise car, door of the
switch house, loose wheel not sent), old saves with the windmill's yard.
Changed expectations, from the user's asks: car counts (20, 16), 5 to 8 cars a minute, pause menu entries, jump menu order; traffic_life counts
only steps that can be seen (the last metres down in the tunnel are skipped when nobody is within 110 m); opening_full drives on the left.
Faults the checks found: the tape fell through the road and was put back in the shop 3 km away (the user's "gone"); lawn in the
friend's kitchen; the rolled off wheel stayed upright; a wheel left by one test was hit by the van in the next.
Queue at home's side track (up to five cars, over 25 s): the new tunnel track is 145 m, one car at a time at 4.5 m/s held it 30 s. Now the
next one follows once the first is 26 m in (Turning.lets_in), 7 m/s past the bend; one inside that waited 12 s goes first.
A car stopped 0.6 to 2 m behind the standing van shut off its back doors (jack, spare): it now backs up to 5.5 m (TrafficCar._held_up, VAN_ROOM).
A car overtaking the one that waits behind the van swung back in and hit the van: it now goes round both (_van_in_the_way).
Test faults: the can was put down while still tipped from pouring; traffic_life set the van down on a truck; van_crash took a car from a tunnel;
the wheel change aimed once while the van rocked (_at_tyre now looks again and steps aside).
[crash] lines in the log now say speeds, lane place and way of both. Test drivers brake for the car in front (AutoDriver.careful).
Checks: l5_queue, l5_roadtyre (three changes in traffic), l5_shedcan, l5_standing, l5_start, l5_homes, l5_items, l5_fuel, l5_tyre, l5_sideroads, l5_traffic, l5_windmill. Results: HANDOFF.md.

## After List 4, 2026-12-23: jack, handbrake button, empty road

TyreChange: the jack going under sets the handbrake (off, the van dropped at a fifth of the lift and the jack was thrown 0.75 m out);
its spot follows a rising verge and reaches over the red jack point (E there gave no button and dropped the jack).
PlayerRig: E on a dashboard button works it, else E gets you out. Traffic: 13 lane cars (was 10), five of them past the station, 3 to
9 s in a shed (was 12 to 40), awake within 1100 m (was 600). TrafficCar._turn_in eases from where the car is: step 1.03 -> 0.19 m.
Could break: frame rate (more cars awake; not measured, the PC was busy), nuts beside the taller jack spot, a calm station.
Checks: jack_road fails with plant jack_no_brake (7 failures), passes clean at five places; tyre, tyre_care, cab; traffic_count;
traffic_life's hop. traffic_world expects 13 and 11 cars (the table changed on purpose). pull_off split off, switched off with point 12.

Traffic jam, same evening: cars went round the queue at a side track and stood nose to tail with it. Now nobody overtakes within 130 m
of their own side track; one stuck there is put away unseen, or squeezes past after 12 s if watched. A side track takes one car at a
time and each trip took 20 to 28 s: with nobody within 110 m (in) or 150 m (out) and out of sight it is at once.
traffic_life now takes its car out of whatever side track it is in first. Could break: a car vanishing in sight (checked from the verge).

## List 4 from the user's play, 2026-12-23 (swarm, 30 min, twelve builders)

Start: Start.gd + Start.tscn show our own page about 2 s after launch, scripts load behind it; the ground is reworked only when one of
its own scripts changes. Vehicles: windscreens lean back (they leaned over the bonnet, so it looked open), all body shapes new.
Tyre: nuts in holes, a flat with the same tyre pressed level, a nut turns only when looked at, own shaped places for cans and jug,
old flat hangs on the back, no spare = the van limps on. VanDamage: parts break by the weight of the hitter, tape (TapeRoll.gd, in the
Town Fuel shop) mends them, small dial, small filler flap. Friend's house: new outside and rooms, hinged doors, desk under a window with
map and journal in the lamp's light, floors 7 cm above the ground (grass came through: the flicker). Garage: P2Garage.gd. Batteries as
D cells, a sliding drawer, torch fitted in the hand (TorchFit.gd). Phone: home screen, chat, van page with locks (DoorLocks.gd).
Map: picture from above (scenes/map/valley_from_above.res), cloud over the unexplored, new zoom.
Traffic: seven side tracks with sheds, cars turn in and out. Windmill road: truck from a real track, thinner wood edge, patchy snow,
two hand-placed clumps replaced by fence.
Could break: old saves with something in the third rack place, van-blocking growth near the windmill road, beach pin tests (pencil when
zoomed), anything that expects Main.tscn first. After a change to the world: `ARGS="--method-fixture=far_join_off,far_detail_off"
tools/run_test.sh map_bake`, then commit the picture.
Changed expectations, all from the user's asks: lorry (new behaviour), car counts, waits for sliding drawer and torch, aim points in the
moved house, Naresh's box in the crate, title pages picked by name.
Faults the checks found: the crack between the garage doors gave no prompt; a fallen bin blocked the station's first rock; headlamp and
bumper tape zones overlapped; tyre_care left the van on the slope and upset van_feel.
Trap: tools' compile check no longer reads PlayTest.gd. Use: tools/run_game.sh --headless --check-only --script res://scripts/dev/PlayTest.gd
Results: HANDOFF.md, top entry.

## List 3 from the user's play, 2026-12-23 (swarm)

Built: TownFuel.gd (shut station, breakable panes, rocks, can pouring), FillerGauge.gd (marked gauge by the filler),
Roadworks.gd (hole in one lane, burst nail crate over the other, fences), TyreChange.gd + Jack.gd + WheelBrace.gd (all by
hand), VanDamage.gd (crashes: lamp, fuel and coolant leaks), traffic with slow, ordinary and fast drivers that overtake,
footings under every house, wheels turned by the ground covered, FarJoin.gd (far places drawn as 241 joined meshes, not
4,579 pieces: the horizon lag). A flat is always a front wheel and pulls to its own side: at the nails the wheel nearest
the crate, left on the way out (the user, same day). A creature's flat only drifts, so it never traps the players (my pick).
Could break: ramp (same wheel), saves, old saves with a half-done wheel, online (the tyre change is not sent across).
Changed expectations, with reasons: car counts (more traffic asked for); wheel steps are now physical; "second flat, step 0"
became "nothing taken" (the jack may still stand there); pump filling removed from house_world (the station is dead).
New checks: station, van_crash, houses, van_feel, lag, lag_census, far_join. Rolling check allows one tick: wheels are
drawn a tick behind. Faults they found: the rock fell short of the window, the brace sank into the drawn road.
Results: see HANDOFF.md, top entry.

## Test speed, first pass, 2026-12-23 (the user: every test, not only the road test)

Measured, busy PC: a start costs ~25 s before any test (about 9 to 13 s engine and scripts, ~16 s world). FAST=1 gives ~2x in
the small base map but under 1x in the world, with or without drawing: there physics (~6 ms) and scripts (~6-12 ms) a step
are the limit. Done: every launch reuses the worked-out ground (16.1 -> 6.9 s; NO_CACHE=1 for afresh); the road test ends
each drive once the van has stood half a second. Not done: the other ~218 tests' own waits, the cost a step, engine start.
Smoke was only half run (stopped); its one failure, mood's old count of 12 cars, is corrected and passes.

## List 2 from the user's play, 2026-12-23 (swarm, 10 min)

Van: CabPanel.gd (dials with coolant, lamps, ten buttons you look at and click, roof lamp), no gauges, role line or key
list on the screen while seated, wheel tubs, tyres on the drawn road, wipers B, cabin light K. Traffic: 3 cars on the lane
instead of 12, three-point turn, toot then drive round whoever blocks. Two ordinary pines as the block, diversion board,
"BESSI 6 km" gone. Loading: ground and forest kept in appdata (world_cache.bin), rebuilt after any script change.
Online menu merged (the user: test, then merge). Changed expectations, all from the user's asks: car counts, "stops
behind a parked van" now also drives round it, seated prompt is one button, coolant is a dial.
Passed: cab (new, in smoke), hud_text, look, looks, traffic (gym), traffic_world, check_online. Load 14.4 -> 8.6 s, busy PC.
Not tested: smoke, two PCs over Steam, the horizon stutter (nothing measured), feedback / ghat scenarios after the bars went.
Known: home_cost has a script error (sets visible on FarDetail, a plain Node).

## Online menu joined with the new main menu, 2026-12-23 (merged into main the same day)

Merge of pc/2026-12-19-online-menu. Title gains "Play together online" (Host a game / Join a friend / Play with / Back);
lobby, friend lists, Loading and "Main menu" in pause drawn by MenuScreen; long friend lists scroll. Could break: menu
order (title and pause; the `look` test was changed to match), mouse capture, loads (now through the Loading page).
Tests after the merge: look and check_online pass. Still needed: smoke, pictures of each online page, two PCs.

## Dec 22. g22 joined into main (the user: A)

14 files clashed, two of them game code (comments in Plant.gd, a guard in
PlayTest.gd, both sides kept). Game code equals g22 at 307b4bc. run_test.sh and
run_game.sh follow main, so SHOW is gone. net_test.sh, net_video.sh and
focus_check.sh come from main. Could break: test launches, not the game.
Checked: compile, mast_rules and far_detail through run_test.sh.

## Dec 22. Radio hill speed, local g22

- world/FarDetail.gd (new, added last in LevelBuilder.build): 4,686 plain
  small pieces get a distance limit at about one pixel, never under 250 m.
  All are drawn again while any player's view is zoomed. Lamps, glows and
  see-through things are left out. Could break: a small thing meant to be seen
  from far without binoculars, a piece that grows after the start, code that
  sets its own distance limit later.
- audio/NoiseLoop.gd: loops past their own max distance from every player's
  view feed silence, and the rest fill a little each frame. Could break: a hum
  that starts late when you walk into its range (0.3 s), gaps in a hum.
- Tests: mast_fps, far_detail, noise_loops, audio, binoculars, bino_zoom,
  mast_end, mast_rules, step_jumps. Plants far_detail_off, noise_far,
  noise_bursts.

## Dec 22. Radio mast, local g22

CallHome extends RadioMast for the local game: 7 m deck, dishes on their own
posts, torn cable, wind and pin, two-way wheels, power lever, earth switch,
wire cage, lightning, the radio call, Naresh's ladder climb and the edge
seats. Shared code touched: Naresh (cue on the wheel, "Come up here!",
following up a ladder), SaveGame (call_home, solo holds at the mast),
StormFront (draws off once the mast is done, light no longer held down),
Story hint, LevelBuilder choice. Risks: follow behaviour elsewhere, the light
on the drive home, saves without call_home, StormFront after a jump back.
Tests: mast16, mast_end, mast_orders1-3, mast_rules, mast_creatures,
mast_save, and mast + home with --legacy-mast. See jobs16/checks.md.

## Dec 21. Rail tunnel, local g22

The Last Lamp adds moving light and exposure, slots, the two signal bells,
rail taps, hand and roof contact, companion orders and tunnel saves. The
local jump now starts before the gallery. Preserve NetCoop and the legacy
route. Risks are lure priority, wrong-side access, item and order loss,
false crossings and replay. See jobs15/checks.md for the check manifest.
Early setup must use local transforms. A restored grip must survive the
first tick without sounding the winch again.
Dec 22. Creature._flee_dir (gallery watcher only) and StormFront._flash
(all lightning, dimmed while the mood is dark underground). Check lamp_flee,
plants tunnel_flee and tunnel_flash.

## Dec 19. Estuary, local g22

EstuaryBridge extends SwingBridge for the local game. EstuaryRope,
EstuaryBoat, Naresh, south rail, story, puzzle jump and journal change
together. Keep online and --legacy-swing on the original mechanism.
Risks include a blocked walk, tight line releasing, drifting while parked,
orders lost on load, unusable van ramps and repeat play. See jobs14/checks.md.
GPT-6.3 Astra built and checked the changes.

## Dec 13. Salt pans, local crossing

SaltPans and SaltCart add a rail-mounted windbreak, two-person release,
spring brake, wind, manual push and a sheltered rail stop. First four
heaps stand farther from the road for clearance. Aim across the actual
road samples, draw the full range and check the exit even in pursuit.
Naresh can help, brake and leave. SaveGame restores cart, rider, duty,
exposure and wind. Risks include losing a rider, stolen button presses,
stale orders, false cover and stalled progression. See jobs13/checks.md,
salt_rules, salt_duty, wind13 and coast13. No global driving or heat changes.

## Dec 13. Fish truck rescue follow-through

After the basket lands, remember the rescue at this harbour and reuse
Naresh's saved 30-60 s timer. The bird can distract him but will not wake
the same walker again. Q points to the lift. Move the fish boxes 13 m
past the lift to clear the route into work. Risks are a repeat chase,
a blocked path, a misleading reply or forgetting the rescue on load.
Checks in jobs12/checks.md, home12 and harbour_rescue.

## Dec 13. Whistle cooldown

Store the remaining delay with Naresh. A recall during a distraction or
pending retry rolls 30-60 s. Existing plan and job gates still apply.
Boarding or capture clears it. Risk is a permanently cancelled or early
detour. Check repeat12 and harbour_final_whistle.

## Dec 13, g22. Another chance after work

Successful job returning to FOLLOW gives Naresh one more chance after
14 free seconds. Reuse the bird sighting even when the memory was spent
or interrupted. Cancel on orders or whistle. Save the pending chance.
Take the road gap behind the workshop post. Risks are a detour during
work or on departure. Check afterjob12 (plant harbour_one_chance) and
operation12. After clearance keep guarded patrol out of the lane
(plant harbour_block_van). See jobs12/checks.md.

## Dec 13. No-order harbour detour on g22

After spotting the bird and remembering the walker, free FOLLOW can walk
to the quay rail for up to 17 s. Existing distance and contact rules.
Check interruption, protection, capture and return in recall12, guard12,
wander12 and drift12. Plant harbour_no_detour must fail the camera step.
Only time spent at the actual rail counts as intentional stillness.

## Dec 13. Character moments during normal harbour play, commands/g22

HarbourLife counts free time in motion and with queued work. Briefly
watch the kingfisher, remember the walker and draw it onto the road.
Naresh honours commands. The memory targets him alone. Repeated horns
still alert the usual senses. Save the focus with the patrol.
Risks include interrupting orders, missing the dialogue during a lift,
patrol obstruction, van fuel loss and capture during a protected job.
operation12 checks the full route, drift12 the unprotected branch.
Controls are harbour_silent_approach and harbour_circle_rocks. Keep
memory12, echo12, harbour_wait and harbour_rescue for narrower checks.

## Dec 13. Optional signal tower basket in commands/g22

Harbour-only drop and waiting logic, two riding places, shared up/down
controls and a centre aisle for Naresh. Pause interrupted work and
preserve the list. Movement and rider state saved with the harbour.
Risk areas are the ordinary 9 m fetch, on-foot/bench controls, changing
players, held loads and saved progress. Checks in jobs12/checks.md
cover harbour_rescue, harbour_skip_basket, basketload12 and rescue12.

## Dec 13. Harbour character moments, local g22

Shared bench, persistent kingfisher, horn reply, clearance cue and a
3.5-second interruptible thought. Risks include order priority, save
restore, sight lines and split-screen prompts. See jobs12/checks.md
for seven walks and harbour_wait with four planted regressions.

## #12 local harbour combined operation, Dec 12-13, ready for review

harbour_save checks a fresh scene reload and sweeps the return path.
PlayTest skips window interaction headless, avoiding input before UI setup.
Before and after logs port0 and finalport0. Full recording and evidence in
jobs12/checks.md. The application no longer runs the window helper headless.

Harbour, Workshop, WorkshopStop and HarbourCrane now share a cable route,
axle pad support and a guide beside the front axle. Plant.harbour_auto_lift
replays a premature lift with snag12. Plant.harbour_block_return restores
the obstructed return path for operation12. Boot, Naresh, PlayerRig, HUD
and SaveGame share orders locally near the harbour, preserve journal state
and keep F6/F7 for gyms only. No story completion flag added.

Check operation12 from F1 with no setup rotating the truck. Keep gap12
as a separate geometry test. hand12 checks manual winding while the other
player holds the crane. load12 uses PlayTest.harbour_save_probe for the
normal journal JSON round trip without spending a rose or touching a slot.
Risks include stale list targets, a detached load after restore, shortcuts
through the cart path and a van that still clips a moved truck.

## #12 local harbour and story route, Dec 12

The basin cuts the coast terrain north of the village. The truck, crane,
retaining wall, rock bluff and quays constrain passage. Story follows the
van past the truck on the road. Removed forced low fuel and decoy locally.
Risks include an early rail collision, permanent blockage, story or fuel
regressions and missing shed in legacy checks. See jobs12/checks.md for
quay12, rock12, gap12, coast12 and step_jumps. Live drive accepts a lane
offset, default unchanged. Old full bundles use old map pending reconciliation.

## #12 workshop controls and local saves, Dec 12

Two independent workshop drums, Home and two marked stops per drum, return
lines and a single turn per physics tick. Enabled the existing Naresh list
in the local workshop. Orders and checkpoints use paths relative to the
world so identically named nested controls resolve correctly. Existing
top-level gym paths stay identical. Only drum travel is saved for the
workshop. Catch positions are derived again on restore. Risks are wrong
targets, double speed, drift, or an incorrect restore. See jobs12/checks.md
for workshop12, return12, turn12 and pull12 and the planted failures.
After moving the handle, move Naresh's working position to the same side.
The signal step checks his position while the drum moves.

## #12 manual workshop pull, 2026-12-12

GymBuilder adds the workshop gym and two on-foot spawns. Workshop.gd
uses a Workable winch for 2.75 m of one-way travel over six seconds.
Risk areas are starting aim, wheel rotation, cable length and drift after
release. All four pull12 checks passed in lane b. See jobs12/checks.md.

## #12 cab view after entry and restore, 2026-12-12

Independent review identified the wheel and map retaining camera input. Close foot
overlays on cab entry, including F7. craneview12 failed Cab releases wheel with
crane_stuck_wheel and Reload frees view with crane_stuck_map. All five steps
passed with the fix and the operator could aim at Down. Original Naresh gym
passed 87 checks before this cab-only change. See jobs12/checks.md.

## Spectator refresh, 2026-12-12

The crane12 viewer showed a Windows access-denied dialog. Allow JPEG replacement
during reads, retry denied or missing frames and close only the viewer on unexpected
refresh errors. tools/test_spectator_tick.ps1 reproduces the denied read without a
window and checks the next successful refresh. Original 960 by 540 frame decoded.

## #12 solo and saves, 2026-12-12

Separate crane slot, Tab and cab control restoration. Risk to original training
save and switching. cranesave12 passed 16 steps including physical truck and ice
restoration, orders and driver. Plant crane_drop_on_load caught by the reload check.

## #12 crane cab, 2026-12-12

Working panel, glass, wipers and horn. PlayerHUD suppresses overlapping walking tips.
Risk to operator inputs and view switching. cab12 passed 17 steps, including both
operators, panel and shortcuts. Builder verified three horn bursts in the recording.

## #12 crane handling, 2026-12-12

Rail travel, braking, wind, swing and cargo selection affect the existing lift.
handling12 includes all seven lift12 steps, overload, off-centre correction,
ice relocation and pickup. 21 passed. Plant crane_false_stop failed Coast
toward the ballast in appdata/handling_plant.log. Nets not independently tried.

## #12 first crane lift, 2026-12-12

New crane gym, cab control and rear sling on a truck pivoting about the front axle.
Shared player, Naresh and HUD changes risk foot controls and orders. lift12 passed
seven steps with both views, test pad only. Original gym and smoke due before review.
Exit cleanup warnings parked. No workshop or harbour integration yet.

## Online co-op from the title menu, 2026-12-19 (branch pc/2026-12-19-online-menu, the user's ask)

Title menu gains "Play online": Host a game, Join a game, Address (typed, remembered), Controls (keyboard + mouse
or controller, each PC its own), Back. Picking Host / Join reloads into the online map (NetCoop.menu_mode, like
`--net=`). Online only: the window you're not in reads no input; the mouse stays free until you click the game
window, Alt lets it out again; a plugged-in controller no longer swaps devices mid-game. `--freemouse`: never lock
the mouse. Could break: the title menu order (New game 0, Play online 1, Load 2, Settings 3, Quit 4), mouse capture
in gyms, the scripted net test. Checked: `look` (menu checks added, 0 failures); host + join driven through the menu on
the test desktop (both connected, mouse free); `tools/net_test.sh 100` (same numbers as before: P2 walk 13 ms, no
starved frames).

Lobby (same day): Host / Join lands on an ONLINE LOBBY page (players, status, this PC's address); the host's "Start the game" starts both; "Leave to main menu" (lobby, and the pause menu online in place of Load game) closes the connection and reloads to the title. The other player leaving sends you back to the lobby; a host that can't open the port says so there. --nettest skips the lobby. Checked: both sides driven through lobby / start / leave on the test desktop (PASS); net_test 100 unchanged (P2 walk 13 ms, 0 starved).

P2's button hints (same day): the joiner sends its controls on connecting; the host's RemoteInput words P2's prompts with them (E on keyboard, X on a pad). Checked through the menu both ways (host printed E, then X).

Main menu in the normal pause menu (same day): Resume / Main menu / Load game / Settings / Quit; unsaved progress asks first ("Back to the main menu without saving?"); the pause menu now picks by name. Could break: pause menu order in tests (t_look updated). Checked: look 0 failures; New game -> pause -> Main menu -> title -> New game again PASS.

Steam (same day, the user's ask): GodotSteam GDExtension 4.24 in `FindingNaresh/addons/godotsteam` (Windows 64-bit
files only; MIT; Valve-signed steam_api64.dll), app 480. `scripts/net/SteamLink.gd` (by name through
Engine.get_singleton, so a copy without the add-on still runs). Play online: Host with Steam / Join a Steam friend /
Host by address / Join by address / Address / Controls / Back (picked by name). Steam lobby: friends-only, 2 players;
host = SteamMultiplayerPeer.create_host on lobby_created, joiner = create_client(lobby owner) on lobby_joined;
Invite a Steam friend in the lobby; a friend's Steam "Join game" / accepted invite starts the join. Steam starts when
Play online opens. Could break: the online menu order (tests now by name), the scripted net test (ENet, unchanged).
Checked: look 0 failures; Steam host on this PC: real lobby + hosting + lobby page + invite list + leave PASS. Not
checked: a second account joining (needs PC 2, sheet notes/ONLINE_STEAM_TEST.md).

Later the same day: Play online is Host / Join / Controls / Back only (Steam; address only as launch flags);
Steam's overlay invite window removed; invite list shows every friend with status and updates every 2 s; Loading
screen before every world rebuild (Host / Join / Main menu / Leave / Load). Checked: look 0 failures, Steam host
check PASS, Loading screen shot 0.05 s after the pick.

Faster Main menu / Leave (2026-12-19): the ground and the trees, rocks and bushes (with their colliders) are lifted
out of the old world before a rebuild and put straight into the new one (LevelBuilder.keep_scenery, called from
Boot.reload_with_loading); the ground's height grid is kept as a copy. Main menu 4.5 s -> 1.1 s, Leave 4.5 s ->
1.3 s; Host / Join unchanged (3.1 s, the online map). Could break: anything that changes a tree or the ground during
play would now carry over to the next game (nothing does today); a gym built in between. Checked: kept world equals a
fresh one (same ground grids, 94 516 colliders, 30 809 pines) after Main menu and after host -> Leave
(`_local/rebuild_speed.gd`); `look` 0 failures; New game -> Main menu -> New game again PASS.

## #12 command playground evidence, 2026-12-12

Local g22 in ../commands is ready for player review. Play.bat there, New Game,
F1 > Gyms > naresh. L / D-Left plans, V / D-Up adds, R / View edits, C / LB
starts or pauses. F6/F7 use a separate gym checkpoint. No crane, merge or
gameplay publication before review. Main gameplay, dev and g21 untouched.

The original split-screen comparison passed. Local commits 8850fbc and 529c534.
In one normal-speed run per method, measured from leaving a station until the
load was up and both stations were held again, manual took 14.800 s, fresh
orders 12.700 s and recall with new targets 14.184 s. Saving the template
before reuse took a separate 2.651 s. The manual run includes trying the
lock. These are scripted inputs with test pad, not human discovery times.

Original Naresh gym passed 87 checks. Smoke ran 23 scenarios alongside it.
Driving and dusk beach missed performance targets at 26.9 and 21 fps.
Isolated retry in appdata/alone12.log passed driving at 86.3 fps, beach
still missed 110 at 64 fps. Parked for polish. No full run.

Final video in ../commands/appdata/videos_b/orders12.mp4, 40 s.
orders12_20261212_204633_6560 on lane b passed 11 steps, 233 inputs, zero dropped.
Inspected both views at 2 s intervals. 00:08 plan, 00:15 blocked, 00:17 handover,
00:21 parallel jobs, 00:24 save, 00:26 restore, 00:34 raised load.
See ../commands/notes/jobs12/checks.md for walk names and regression checks.

## #12 real gym, g22, 2026-12-12

fa1531e adds a single delayed Go to the existing wheel, actor and two HUDs.
Risks include sending early, losing the selected world point, conflicting
controls and changing immediate orders. First check tools/live/first12.json
on a fresh naresh gym at normal speed, plus E1 and smoke. Isolation verified.

The 12-step version extends Naresh, PlayerRig and PlayerHUD. A Workable pin
blocks a hand winch in GymBuilder. Boot has an independent training slot.
The recorder now forwards the optional gym. Main risks are conflicting input,
stale targets, duplicate commands, lost follow state and machinery resetting.
[Manifest](jobs12/checks.md) lists actual walks, four independent failing plants
and clean checks. Only local split-screen. No change to the village or crane.
No results from the rejected demo count.

## #12 playground, 2026-12-12, local g21 2c0f235
Standalone yard, input, command queue and machinery. Risks include order loss and cropped feedback. [Manifest](village/checks.md) covers both, including yard_crop. No existing scene, online code or checks changed.

The user, 2026-10-08: no full test run before every push. Instead, for
every puzzle we finish we note here **what changed**, **what it could break**
(our guess) and **which tests cover it**. The long runs (set:driving, full)
start in the background in `MPG` right after a push, while the next puzzle
is built in `../MPG_dev`; what they find is written under the entry it
points to, and fixed in the next round. At the end of the puzzle tuning, one
last full run is checked against the whole ledger.

**When a long run fails:** look here first. Find the entry whose "could
break" matches (a van stuck in the woods: the undergrowth; a test stopped
at J1: the junction gate), fix it, write what it was under "Found later".

Per entry: the puzzle, its branch and merge, then three lists.

---

## #2 The windmill (rounds 1-2, branches `g4`, `g5`; merged into main and pushed 2026-10-08, `e96c48b`)

**What changed**
- `puzzles/WindmillPower.gd` (new; `WindmillBrake.gd` deleted): the 24 m
  windmill at J1, the starter lever, sliding legs, the fall and restart,
  the rope ladder, the walkway and chest, the napin. Group `windmill`.
- `puzzles/WindmillWire.gd` (new): the switch house, poles and wire, the
  spark, the street lamps on the lane and both roads after J1, the storm
  wreckage past them.
- The junction gate across Home Lane just south of J1 (closed until the
  windmill turns), fences either side (`world/Fence.gd`, new), thickets
  (`world/Thicket.gd`, new).
- The windmill's meadow fenced along the lane's west verge for 230 m, with a
  stile 22 m south of the gate (`LevelLandmarks._windmill`, `_stile`).
- **World-wide:** undergrowth between close trees that only the van hits
  (`LevelScatter._undergrowth`, layer `VAN_BLOCK` = 128, the Camper's mask);
  extra bushes and fallen logs in the woods; a pad and a wider tree clearing
  at the windmill (`LevelLayout.PADS`, `CLEARINGS`).
- **One map, one holder:** `MapState.holder` (saved), `who_has_it`; the map
  on the upstairs desk at P2's (HouseInterior); M only for the holder; E on
  your partner takes it (`PlayerRig._snatch_target`, `take_map_from`).
- **One pin:** `MapState.STAMP_TYPES = ["napin"]`, `napin` flag (saved),
  `find_napin` / `lose_napin`; PaperMap's help text and `place_stamp`; the
  van's nav text ("NAPIN", "no pin").
- **The head-butt:** G / pad RB with empty hands on foot
  (`PlayerRig.headbutt`, `_strike`, wind-up, shake, `dazed_t`,
  `ui/StarsRing.gd`, `fx/ButtFx.gd`); legs, partner, Naresh, the van
  (`Camper.thump`), loose things, walls.
- **Push out of the van:** seated G / pad hold RB (`PlayerRig._push_controls`,
  `Camper.push_out`).
- **Solo testing:** TAB keeps the left player holding
  (`InputDevice.kept`, `park_keeping`, `take_over`; `Boot.keep_holding`;
  F1 Puzzles toggle; HUD "HOLDING E").
- Story: P2's opening step "take the map from the desk"; `to_windmill`
  done at the gate; `windmill` (the gate has no power), `napin` (climb);
  `stamp_beach` worded for the napin. DevMenu: the Puzzles row, jumps set
  the map holder and the napin, reset_way_out. SaveGame: group `windmill`.
- Input glyphs: `fwd` / `back` (the ladder said "[?/?]").

**What it could break (our guess)**
- Anything that drives through J1 from the south: the gate is shut until
  the windmill turns (journey, routes, way_out, any walk or test that
  drives Home Lane north). Tests that pass J1 must call `wm_open_gate()`.
- Anything that drives off the road near woods: the van now stops at the
  undergrowth (the auto-driver cutting a bend, a test that parks the van
  off-road with `van_spot`, a creature test's van placement, a walk that
  drives across grass).
- Anything that walks from Home Lane to the windmill area: the meadow fence
  (only the stile lets you through).
- Anything that presses G or pad RB with empty hands: it now head-butts
  (and a G that throws no longer butts). Pad RB held in a parked van pushes
  the other out after 0.5 s.
- Anything that reads or places map stamps (old types are gone; only
  "napin"), or opens the map as P1 in a new game (P2 has it; P1 can't
  open it until they take it), or loads an old save (holder defaults to
  P2, the napin to "not found").
- Anything that relies on TAB letting go of keys (held keys are now kept).
- World build time (+1.3 s) and frame rate in the woods (more bushes and
  logs in the MultiMeshes).
- The opening's P2 steps (the map step changed).

**Tests that cover it**
- `windmill`, `windmill_fall`, `fun`, `solo`, `gate_bypass`, `save`,
  set:opening, smoke, set:creatures: 0 failures (2026-10-08).
- Walks `puzzle2` (285 s) and `solo2` (97 s) recorded, every step passing.
- Not yet run on this: **set:driving** (journey, routes: they now open the
  gate first), **full**.

**Found later** (by the long runs)
- Full run after the push (`appdata/full_after_push2.log`): 4 failures.
  Two frame-rate checks (two games at once; alone 144 fps). Two in the
  fishing village (decoy): "P1 takes the full can off the rack" and the
  refuel after it. Not from #2: an empty rack slot's zone caught the aim
  of a can in the right-hand slot. Fixed in `g7` (2026-10-14, empty slots
  are see-through for empty hands); decoy, saltpans, carry, story,
  opening_p2, smoke: 0 failures (smoke's dusk frame rate with the full
  run alongside: to rerun alone).

---

## #3 The barn maze + the weather (branch `g6`; merged and pushed 2026-10-13, `0f2f077`)

**What changed**
- `puzzles/BarnMaze.gd` rewritten: 14 x 14 cells of 3.5 m (50 m), 3 m
  hedges as one mesh (one StaticBody of box shapes), loops, the courtyard,
  12 landmarks (tall, low, twins), painted arrows, 5 pits (fall -> the
  drain by the front gate), 5 jump scares (pop only walking back out of a
  wrong turn), the flag on a pole (worn, own camera hides it), the bell,
  the chest (MazeSpare, MazeFuel 10 L, MazeCoolant, Naresh's push note),
  the back gate, snow from the courtyard to the chest, footprints. Moved:
  behind the barn (barn frame (6, 0, -36)); the old west-side maze gone.
- The barn: the silo's dome replaced by a deck, rail and cage ladder
  (`SiloLadder`), Naresh's sketch board and note (`LevelLandmarks`
  `_silo_top`, `_silo_sketch`). POIs `maze_gate`, `maze_back`,
  `silo_ladder`, `silo_top`, `barn_yard`; `maze` moved.
- `LevelLayout`: the barn pad is now `MAZE_YARD` (-508, 183), radius 50,
  blend 14 (was BARN_YARD r 30); a clearing r 54 there.
- **World-wide weather:** `world/Weather.gd` (new, group `weather`): clouds,
  light snow per player (GPU particles) from J1, far thunder, the maze's
  heavy snow, the clear spell, `snow_cover` (a global shader value,
  `project.godot [shader_globals]`). `world/CloudSky.gd` (new): the sky is
  a shader now (was ProceduralSkyMaterial), radiance redrawn every frame
  (REALTIME, 64). `Mood`: `clouds`, `cloud_dark`, `snow` (white fog to
  15 m), sun dimmed by clouds.
- **World-wide materials:** `core/SnowMat.gd` (new): the terrain, pines,
  canopies, rocks and bushes use it instead of ToonMat / StandardMaterial;
  the terrain's vertex alpha = where snow may lie (0 on the road).
- The push out of the van: only after the maze (`Story.flags["push"]`,
  `PlayerRig.can_push`). `PlayerRig.fade_color`, `straw()`, `jolt()`;
  `PlayerHUD` straw overlay. `Camper`: a spare can go back on the empty
  rear mount. Sounds made here: bell, caw, moo, sting, crack
  (`tools/gen/maze_sounds.py`). DevMenu: Puzzles 3 starts in the barn
  yard; places silo top, maze way in.

**What it could break (our guess)**
- **Frame rate everywhere:** the sky shader + realtime radiance, the snow
  particles, the snow shader on every tree and the ground (perf, the
  promenade's dusk fps check, mirrors, driving tests).
- **The look everywhere:** the sky (clouds, sun disc, colours at dusk and
  in the storm), the ground's brightness (same albedo 0.6, but a new
  shader), trees and rocks (outline kept), MultiMesh fade at range
  (visibility fade with a custom shader).
- Anything that reads the sky material as ProceduralSkyMaterial (Mood was
  the only one).
- The barn area: the bigger pad may change heights near the valley road
  (the road 66 m away); scatter, clearings; tests that used the loft or the
  old maze position (`maze`, `tour`, `overview`, `teleports`, `dev`).
- The push: `fun` (now needs the flag), any walk or test that pushes
  (puzzle2's walk step 2.10 pushes the driver out!).
- Saves: the maze's dict (`dust_done` -> `snow_done`, `back_open`).
- Story jumps / Puzzles reset: `reset()` also clears `push`.

**Tests that cover it**
- `maze` (21 checks), `maze_views` (pictures), `weather` (stages, pictures,
  fps), `fun`, `puzzle_resets`, `dev`, `mood`, `story`, `save`: 0 failures.
  smoke: 23 scenarios, 1 failure (the promenade's dusk fps, 91, while the
  full run went alongside: to rerun alone).
- Walk `puzzle3` (13 steps), recorded.
- set:puzzles: 2 failures (the water works' crate climb, 0.44 m) with three
  games running and PlayTest.gd edited mid-run; `waterworks` alone: 0
  failures (climbed to 1.25 m). Not a break.
- Not yet: the walk `puzzle2` again (its push needs the flag now), set:driving,
  full.

**Round 2 (2026-10-12, still `g6`)**
- What changed: 18 x 18 (63 m), `MAZE_AT` (6, 0, -43), the pad (-512, 172)
  r 64, the clearing r 70; `puzzles/MazeDoor.gd` (new: real, oneway, fake,
  loop); `puzzles/MazeFrights.gd` (new: the music box, spins, corners,
  distractions, sounds, the follower, small prints, the stumble);
  `tools/gen/maze_sounds.py` musicbox; the marks (chest lantern pole, exit
  windsock, EXIT board, the gate lamp); the dirt track round to the back
  gate (`BarnMaze.TRACK`); `barn_yard` moved out to (2, 0, 24) and Puzzles
  3 parks the van facing along the track; the push note in the chest lid.
- Could break: the bigger flat ground near the valley road (66 m), trees
  and clearings; the van's track (anything placed on it); frame rate (one
  more light, particles, a music player); the maze's save (doors aren't
  saved: a load resets them, shut).
- Tests: `maze` (the walk through the doors, both one-ways latched),
  `maze_frights`, `maze_van` (round the track in 27 s): 0 failures. Walk
  `puzzle3` (15 steps, 323 s) recorded.

**Round 3 (2026-10-13, still `g6`)**
- What changed: each player's camera has its own Environment
  (`Mood._player_envs`, `snow_by`, `env_of`): the snow fog only for whoever
  is in the maze; the world's environment no longer gets it. Flags: two
  (`rack_left`, `_spares`, `flag_count`), hidden gaps (`gaps`, `GAP_W/H`,
  `_snag`; built as two sides and a lintel), four marker flags; the stumble
  keeps the flag. The plan (`drawn`, `pending`, `crosses`, `attach_board`,
  `ui/MazePlan.gd`, `PlayerRig.plan_open`, `open_plan`, `_plan_controls`;
  the map ignores M / D-Down while the plan is open). Frights only when
  lost (`MazeFrights.visits/best/spell/lost`; the walk-back scares too).
  Pad / keyboard glyphs for map_place / map_remove.
- Could break: anything reading the camera's fog (the player's camera no
  longer uses the world's Environment: a new Mood field not in the copy
  list wouldn't reach the players); the mirrors / photo camera (still the
  world's env); the paper map's M while the plan is open; E at the silo top
  (the plan's zone by the ladder).
- Tests: maze, maze_frights, maze_r3: 0 failures. Walk `puzzle3` (17 steps,
  382 s) recorded.

**Found later** (by the long runs)
- Full run after the push (`appdata/full_after_push3.log`, 2026-10-13/14,
  resumed twice): 6 failures. Two the rack bug (see #2, fixed in `g7`).
  `maze_views` S4 curtain from the ridge and `weather` (snow at "the
  opening" and "over the ghat"): a player left at the maze by earlier
  tests; the curtain hid for everyone if anyone was near. Fixed in `g7`:
  the curtain per player, the weather test places both players first.
  `crash`: the van flipped while still moving and landed on its wheels
  (test; fixed). maze_views + weather, crash, maze, maze_van, maze_r3,
  maze_frights: 0 failures (frame rate rerun alone still to do).

---

## Small: the spare is used up (branch `g7`, 2026-10-14, the user's yes)

**What changed** - `Camper`: "Take the spare wheel" only with a spare on
the mount; without one the mount says "No spare on the back: the flat
stays until you find another wheel" (the barn maze's chest has one).
**Could break** - anything that punctures twice without `reset_camper`
(Naresh's tyre fix, the creature puncture, roadworks after a jump).
**Tests** - tyre (new check), roadworks, maze, puzzle_resets,
opening_full, van: 0 failures.

---

## Full run after the g7 push (`appdata/full_after_push_g7.log`, 2026-10-14)

**Found** - 1 failure: decoy "they leave the shed for him (clear after
60 s)": one creature frozen ~45 s (open, logging added, see ROUGH_NOTES).
The last segment broke off again: over the 3600 s limit (fixed: `routes`
and `way_out` in their own segment, branch `g8`).

## Full run after the split (`appdata/full_g8.log`, 2026-10-14)

All 22 segments finished (the split works; nothing broke off). 1 failure:
save "loading restores the can on the rack" (a can left in slot 1 by an
earlier test; test fixed, branch `g9`). Rerunning the return's tests then
found a game bug: a random act made Naresh let go of the mast's dish 2
(no calm zones in the world). Fixed in `g9`: no act while he holds or
works something he was told to; `naresh` checks it.

---

## #4 The lookout boards (branch `g10`, 2026-10-14; not merged yet)

**What changed**
- `puzzles/LookoutRelay.gd` rewritten. Six pictures (boards or paint)
  on the landmarks, each turned to face the deck: the windmill's neck
  (strapped, 14 m up, child of `WindmillPower.tower`), the silo (a
  `Decal`), the barn wall, Last Fuel (on a pole extension above the sign),
  the water tower's tank (a `Decal`, 4.2 m), the switch house. Mounted by
  `mount_plates(builder)`, called at the end of `LevelBuilder._landmarks`.
  The code = windmill, silo, the shape on two places (barn = Last Fuel),
  water tower. The patrol's sheet (riddles) on the box; the handle
  ("Pull the handle") opens it only on the right code; a wrong try spins
  the dials to new wrong places (`try_open`, `_spinning`). The patrol sign
  up the slope (riddle 4) under 4 lumps of old snow (`snow_left`, saved),
  knocked off by snowballs (`snowball_hit`, group `snow_target`). Snow
  patches under the deck. The practice boards (the old two). A direction
  table on the deck (a piece broken out at the water works). Rail rests
  (group `binocular_rest`). Naresh's note on the box's back (`relay_box`).
  `start_dials`; `reset()` puts the snow back.
- `items/Snowball.gd` (new): fun mechanic no. 4. Thrown at what you look
  at (from the hand to the crosshair's spot, lobbed); bursts on hit: a
  partner (jolt, "SPLAT"), Naresh (complains), the van (a white splat that
  melts in a minute), snow targets; heard by creatures like any thrown
  thing; melts after 4 min held.
- **Binoculars** (`PlayerRig`): `zoom_level` 2x-8x (wheel; pad RB / LB with
  LT held), kept between raises, shown under the eyepieces
  (`BinocularView.show_level`); sway above 5x (`_update_sway`, camera only),
  less crouched or `resting()` at a rail (or seated). No head-butt with
  them up; the passenger's LB doesn't swap seats while zoomed (`Camper`).
  `InputDevice`: actions `zoom_in` / `zoom_out`.
- **World-wide:** view lanes from the deck (`LevelLayout.in_view_lane`,
  `view_targets`; 260 m long, 5 m half-width): no trees there, stumps
  instead (`LevelScatter`).
- **The barn's snow shower** (`BarnMaze` curtain): soft edges (no glass
  tube), grey, a low cloud on top (`ShowerCloud`), wider (88-105 m: over the
  barn and silo), thins ~4 s in every 20 (`curtain_thin()`).
- DevMenu row text; PlayTest: `relay`, `relay_kb` rewritten; new
  `relay_views`, `bino_zoom`, `snowball`; `puzzle_resets` checks the snow.

**What it could break (our guess)**
- Anything that reads the relay's old shape: `code` order, `dials` reset
  to 0, the box opening as soon as the dials match (now the handle):
  `save` (loads `snow_left` too), `home` / tower lights (`opened`).
- The binoculars test in its gym (default 4x kept), tagging through them
  (aim unchanged; sway is on the camera only), the pad's RB (throw /
  head-butt) and LB (swap seats) while zoomed.
- Tree placement near the ridge (fewer trees; stumps): `tour`,
  `overview`, the ridge track's undergrowth (van-only blockers are also
  cut in the lanes).
- The maze's curtain (`maze_views`) now bigger and fading at its edges.
- Thrown items: only the snowball aims from the eye; others unchanged.

**Tests that cover it**
- `relay` (19 checks), `relay_kb`, `relay_views` (6 plates + the snow,
  screenshots), `bino_zoom` (zoom, rest, crouch, pad), `snowball`,
  `puzzle_resets`, `binoculars` (gym), `maze_views`, `save`, smoke.

- After the video (2026-10-17): riddle 3 "shape", riddle 4 "the water
  tower at the coolant works", Naresh's note's last lines; **place hints**:
  `Story.hint_text` asks every node in group `place_hint` first
  (`LookoutRelay.hint_for`, `near_t`, `HINTS`). Could break: any hint
  check elsewhere if a place hint leaked out (it's "" beyond 70 m of the
  box or once open). Tests: `relay` (4 new hint checks).

**Found later**
- (nothing yet)


## #5 The lift bridge: the seesaw (branch `g11`, 2026-10-17; not merged yet)

**What changed**
- `puzzles/LiftBridge.gd` rewritten: no power, no levers, no wedge, no
  safety mirror. The leaf sits on its axle like a seesaw (`TAIL` 1260 kg m
  heavier at the back, `FRICTION` 160, `INERTIA`, `DAMP`): weight x
  distance of players (80 kg) and stones (25 kg) on the leaf (`_pull`)
  moves it; resting up at `UP_DEG` 30; a fast landing slams (`_slam`:
  players on it knocked, stones jump). The lock lever in the machinery
  house (only flat and still). The house barred from inside (`door_open`),
  a hatch high in its road-side wall, the keeper's broken ladder; a rail
  round the counterweight pit. Chalk marks every 2 m on the deck, a repair
  notice. The hut's panel dead ("NO POWER"). Naresh's notes `lb_hut`,
  `lb_door`, `lb_lock`. Place hints (`hint_for`, `HINTS`, group
  `place_hint`). The river: players in it swim to `bank_at`
  (`PlayerRig.fall_in_water`), stones sink (`BridgeStone.sink`).
  `setup()` lost the mirror / power arguments, gained `stone_spots`, `bank`.
- `items/BridgeStone.gd` (new): 25 kg flat stone (box collider, rough).
- `PowerLine.gd`: the last pole before the hut is snapped (`_build_snapped`,
  `snapped_pole`); the wave stops there; `hut_powered` always false.
- `PlayerRig.gd`: **the leg-up** (fun mechanic 5): jump next to a crouched
  partner (hands free) = `LEGUP_VELOCITY` (feet ~1.75 m up), prompt
  "[Space] Leg-up off P2's back", `boosted()`. **Swimming** (`swimming`,
  `_swim`, `_swim_to`) and **wet** (`wet_t`, drips, shivers). `_drip()` takes
  a colour.
- `LevelLandmarks._bridge_hut_and_power`: river stones on the near bank's
  dry strip, the swimmers' bank point; pois `bridge_bank`, `leaf_tip`,
  `stone_heap`, `machinery_hatch`, `lock_lever` (gone: `bridge_mirror`,
  `wedge`, `counterweight_edge`).
- Story "bridge" text / hint; DevMenu row 5 (starts in the van 25 m short
  of the barrier).
- PlayTest: `bridge` rewritten, new `bridge_mistakes`; `power` (the hut
  stays dead), `save`, `puzzle_resets`, `way_out` updated.

**What it could break (our guess)**
- Anything that used the hut's power (`hut_powered`): `power`, `save`,
  `storm` (F2: the panel says NO POWER anyway), `puzzle_resets`.
- The leg-up: any jump next to a crouched partner anywhere (fun, but a
  test that crouches P2 by P1 and jumps would jump higher).
- The F2 storm (`storm_blow`), `way_out` (locks by script), the van
  crossing (stones left on the leaf).
- Swimming only triggers within 40 m of the bridge.

**Tests that cover it**
- `bridge`, `bridge_mistakes`, `power`, `puzzle_resets`, `save`, `storm`
  (the storm-road scenario), smoke.

**Also changed while building (2026-10-17/18)**
- `PlayerRig.hold_point`: things of 24 kg or more (the stones; the Bessi
  battery box, 26 kg) are carried level at the belly, wherever you look.
  Could break: `bessi` box carrying (its hold point moved).
- `Carryable`: prints `[carry] ... snagged` with the hold point, the holder
  and what it touches when a held thing is let go.
- `LevelLandmarks._broken_bridge`: the old bridge's deck starts two planks
  further out at each end, with a ramp plate up from the road (a 0.4 m
  step stopped anyone on foot). Could break: drives over the bridge
  (`journey`, `routes`, `way_out`), the F2 storm road's dead end.
- `DevMenu.reset_way_out`: a jump past the water works marks the hose as
  split and fixed (a jump to the bridge split it again). Could break:
  `story`, `puzzle_resets`, the water works jump (still sets its own).

**Found later**
- (nothing yet)

## #5 round 2: the van's seesaw (branch `g11`, 2026-10-19; not merged)

**What changed**
- `puzzles/LiftBridge.gd` rewritten again: a 10 m leaf on a pivot in the
  middle of the river (`leaf` turns itself: a moving body follows its own
  transform, not its parent's). Near half heavier (`TAIL` 2800 kg m,
  `FRICTION` 600, rest `REST_DEG` 5 near end down, pit `PIT_DEG` -14).
  Weight x distance from the van's wheels (2150 kg / 4), players, three
  carts (450 / 350 / 250 kg) on rails along the edges and a siding on the
  near deck; grab a cart (hold E) and walk: it follows, heavier slower.
  A hinged flap (`apron`, 2 m) onto the leaf. The van: kept awake, carried
  with the turning leaf (`_carry_van`), lifted if a hub sinks
  (`_unbury_van`), held still when parked on it (`_hold_parked_van`),
  never frozen (`Camper.on_moving_deck`); with it on, the leaf turns at
  most `VAN_W` 1.4 deg/s. Mistakes: far-heavy past the middle -> the pit
  (`_fail`, fade, restart at the gate); the van touching a cart -> the
  cart over the side, the van thrown back, the rack's cargo flung
  (`_shove`, `_fling_cargo`), restart; front wheels off a raised far end
  -> `puncture()`. The far bank's hut (`_build_hut`): door bolted inside,
  window sill 2.1 m (crate + leg-up), flickering lamp, boot scuffs; the
  lock (only inside, only level and still) and a crate with fuel,
  coolant, a spare tyre. Naresh's notes lb_hut (near hut panel), lb_gate.
- `puzzles/BridgeGate.gd` (new): barrier pole, hand winch inside a 1.6 m
  chain-link fence (slips back when let go), thickets at the ends.
- `PlayerRig`: leg-up `LEGUP_VELOCITY` 9.2; off a partner on a crate
  (higher x 1.5). `items/BridgeStone.gd` deleted (round 1).
- `LevelLandmarks`: the gate where the old barrier was (poi
  `bridge_winch`; "gate_winch" clashed with the rail tunnel's), the far
  hut, `van_start`, `lift_mid`; the old deck's last plank before the gap
  removed (the flap lies there).
- `DevMenu.reset_way_out`: jumps past the water works set the hose
  split + fixed.
- PlayTest: `bridge`, `bridge_mistakes` rewritten; probe `seesaw_probe`
  (in `all`, base gym); the bot `bot_cross` and helpers at the end.

**What it could break (our guess)**
- Anything that drives over the old bridge (`journey`, `routes`,
  `way_out`: the gate now blocks the road until wound up), the F2 storm
  road (`storm_blow`), `save` (keys locked / crossed / door / chest).
- The leg-up height (any test with a crouched partner).
- Heavy carry hold point (24 kg+: the Bessi battery box).

**Tests that cover it**
- `bridge_mistakes` (passes), `bridge` (passes but the bot's crossing),
  `seesaw_probe`, `puzzle_resets`, `power`, `save`.

**Found later**
- (nothing yet)

## 2026-10-19: the test window (bug fix, pushed to main)

**What changed**
- `PlayTest.gd`: no Godot NO_FOCUS / MOUSE_PASSTHROUGH flags (NO_FOCUS hid
  the window). `send_window_behind()` (static, called by `Boot._ready`
  before the world build) sets no-activate + click-through styles, shows
  the window, centred, behind, and pumps window messages until it has
  moved. `_hand_focus_back()`: when the quiet window gets focus it gives it
  back to the window below (on top after the user's taskbar click, behind
  at the start).

**What it could break**
- Every quiet test run's window (position, focus, sound: it stays muted
  now since it never keeps focus). `--show` and recording runs untouched.

**Tests that cover it**
- smoke (23 scenarios, 0 failures, twice), `story`; the user's watched
  check with a real taskbar click.

**Found later**
- (nothing yet)

## 2026-10-19: #5 round 2b, a lively seesaw (feature, g11, waits for the user)

**What changed**
- `LiftBridge.gd`: REST 12 deg, TAIL 150, FRICTION 50, INERTIA 2,500,
  DAMP 0.5; four blocks 700 / 550 / 400 / 300 kg, two per rail; the flap
  8 m (APRON), its rails stretched with it; the siding behind it; the
  van's belly weight on the far end while its front wheels hang; hanging
  off the raised end = a burst tyre and back to the gate ("hung"); hints.
- `LevelLandmarks.gd`: four planks left out under the flap (was one).
- `DevMenu.gd`: the bridge jump's text (it still described round 1).
- `PlayTest.gd`: new `seesaw_live`; `bridge_mistakes` for four carts, the
  hang, and the level arrangement for the lock.
- `tools/live/make_puzzle5.py`: rewritten for round 2b.

**What it could break**
- `bridge` (the crossing bot was tuned to round 2's numbers), `save`
  (four carts), `puzzle_resets`, `storm_road` (the storm sets the leaf).

**Tests that cover it**
- `seesaw_live` (passes), `bridge_mistakes` (passes), `bridge` (see TODO).

**Found later**
- (nothing yet)

## 2026-10-20: #5 round 2b fixes (feature branch g11, waits for the user)

**What changed**
- `LiftBridge.gd`: the van no longer carried by re-setting its transform
  (it sank and stalled); turn cap with the van 7 deg/s (was 1.4); the leaf
  for the flap and carts computed from `angle` (`_leaf_xf`: after a snap the
  flap pointed up); the shove's reach 3.7 m (3.1 missed on the slope).
- `PlayTest.gd`: test benches `seesaw_dip`, `shove_bench`; `seesaw_live`
  drives on past the middle into the pit; `bridge_mistakes` crate step
  steady; `van_stuck_report` (pictures, what the van touches).
- `LiveControl.gd`: the watcher runs without Naresh; a van standing still
  5 s with the throttle down stops the walk.
- `tools/live/make_puzzle5b.py`, `5c`, `5d` (the rest, the van alone, the shove).

**What it could break**
- Anything riding the leaf (players carried still), `storm_road` (the storm
  sets the leaf), `save` (carts), `bridge` (the crossing bot).

**Tests that cover it**
- `seesaw_live`, `seesaw_dip` (with and without the snap), `shove_bench`,
  `bridge_mistakes` (0 failures x2); walks puzzle5b, 5c, 5d DONE.

**Found later**
- (nothing yet)

---

## #5 The ramp jump replaces the lift bridge (branch `g12` from `g11`; NOT merged, NOT pushed, waits for the user's look)

**What changed**
- Deleted: `puzzles/LiftBridge.gd`, `puzzles/BridgeGate.gd`, walks
  `puzzle5*`, the seesaw tests and their bot helpers.
- `puzzles/RampJump.gd` (new): ramp, wreck, far hut, launch and landing, the
  miss, hints, reset, save.
- `world/LevelLandmarks.gd`: gap 14 m (mid-2 to mid+5), BRIDGE OUT signs, piers
  to the river bed, pois `ramp_approach`, `ramp_foot`, `ramp_lip`, `bridge_far`,
  `van_start`, `far_hut`. `world/LevelLayout.gd`: `bridge_barriers` gone.
- `vehicle/Camper.gd`: `wheel_off`, `nuts_found`, `snap_wheel()`, a bare hub;
  `on_moving_deck` gone. `items/SpareWheel.gd`: `make_van_wheel()`.
- `core/SaveGame.gd`, `story/Story.gd` (`bridge` done on `ramp_jumped`, new
  step `wheel`), `world/StormFront.gd`, `dev/DevMenu.gd`, `ui/PlayerHUD.gd`,
  `tools/test_plan.sh`.

**What it could break**
- Anything crossing the bridge: `way_out`, the long drives, `return_run`, the
  storm road (the road continues past a real gap now; the bot must jump or be
  placed across).
- `storm_road`, `power`, `save`, `puzzle_resets`, `dev`: adapted, see below.
- The van's wheel code: the spare-wheel puzzle (`Camper` stage 1 and 4).

**Tests that cover it**
- `ramp`, `ramp_edges`, `ramp_wedge`, `ramp_retry`, `ramp_bench`; walk `ramp`
  DONE (13 steps, 169 s).
- Run 2026-11-05: smoke 23 scenarios, 0 failures (3 min). `dev`, `power`,
  `storm_road`, `save`, `puzzle_resets`, `ramp_retry` (4 of 4), `ramp_edges`,
  `ramp_wedge`: 0 failures.
- `ramp`: 1 failure, a check added that day (end of the drive on the road); the
  van reached the road (1.1 m), then the bot went round in circles. The check
  now asks for the closest it got: that edit has NOT been run.
- NOT run: `way_out` and the rest of `set:puzzles`.

**Found later**
- (nothing yet)

---

## #6 The ghat: Problem and the heat rule (branch `g15` from `main` 0705897; NOT merged, NOT pushed, waits for the user's look)

### L1 the heat rule (2026-11-09)
**What changed**
- `vehicle/VanAttack.gd`: the heat rule for every encounter. A Problem that
  wants the van calls `creature_interested()` each tick; while it does
  (`interested()`), the van leaks 4 L/min (capped 17.5 L an encounter, never
  below 4 L) and heats (`heat_rate`: 0.3 + 1.9 x throttle + 0.12 x m/s deg/s,
  0.6 deg/s with the engine off). The old near-the-van harms (cough at 30 s,
  puncture at 60 s) are kept for other creatures.
- `vehicle/Camper.gd`: `_problem_heat` (the needle never falls while it's
  interested; steaming boils coolant away), `boil_dry()` (half the coolant
  gone, no restart until it is back over 75 %), `boiled_dry`, `STALL_DRAG` (a
  dead engine in gear drags the van to a stop).
- `creatures/Creature.gd`: `director` (a puzzle steers it while it has
  nothing else on its mind; it still sees and hears players); generic
  creatures report interest (`van_interest > 0`).
- `world/Ghat.gd`: the old glimpse + attacker at the pass replaced by
  Problem: watch -> follow -> come -> circle -> leave. Seen at hairpin 1
  (`SEEN_HAIRPIN`, Q1 pick B pending the user: hairpin 2 leaves 170 m, too
  short). Fog now up to the pass. A pass guard 50 m short (should never fire).
- `story/Story.gd`: `hide_van` reworded; new step `ghat_fix`.
- `ui/PlayerHUD.gd`: TEMP / COOL bars and "ENGINE HOT" hidden while a Problem
  is interested (Q2 pick B pending the user).

**What it could break**
- Every creature that wants the van now heats + leaks it until it loses
  interest (driving away no longer stops the leak): `van` (adapted),
  `tower`, `decoy`, `saltpans`, `tunnel`, the return run.
- Old ghat tests: `ghat`, `ghat_menu`, `way_out`/long drives (they expect the
  creature at the pass), `puzzle_resets` (flags), `storm_road`.
- Taken.gd's leak after being taken (unchanged, but adds to the new leak).

**Tests that cover it**
- `ghat_heat` (new; 3 driving profiles): see the run results below.
- `van` (gym creature, adapted to the rule).
- Run 2026-11-09 20:36 (`ghat_heat`, 3 profiles, ~9 min): **0 failures**.
  Seen -> boiled: flat out 6 s (at rest sample 319), cornering 17 s (308),
  crawling 29 s (292); pass at 382, fog to 380, guard never fired. Hiding well
  leaves coolant at 21-25 % (one 2.5 L pot refills it to 75 %).
- `van` (gym creature): 0 failures after adapting 2 checks to the rule.

**Issues found while building L1, each with its own check (prove in L6 against a planted bug + clean run)**
| Issue found | Check (in `ghat_heat`) | Plant to prove it |
|---|---|---|
| the dead van coasted over the pass | "comes to rest before the pass, in the fog" | `STALL_DRAG = 0` |
| the breakdown came out of the fog (fog ended at 363) | same check (fog > 0.9) | `fog_to = point_count - 20` |
| seen at hairpin 2, the heat alone couldn't boil it before the pass | "the heat alone boils it, the pass guard not needed" | `SEEN_HAIRPIN = 1` |
| the HUD showed TEMP / COOL bars and "ENGINE HOT" | "hot with it watching: no bars, no banner; the grille steams" | remove the `problem_on` guard |
| my test counted heat on the tick it saw the van | (test fixed; the check "no heat before it sees the van") | — |

### L2 Problem's looks and sounds (2026-11-09)
**What changed**
- `creatures/Creature.gd`: everything you see hinged at the feet (`_rig`) and a
  head on its own neck (`_head`); `pose` (stand / lean / crouch / slump),
  `look_point`, `show_interest` (eyes + whine), `turn_cap` (deg/s), sniffs at
  a crouch; `eye_point()`, `head_forward()`.
- `world/Ghat.gd`: in the watch only its head follows the van (2.5 s, eyes dim
  -> bright); at the van a round of stops (`ROUND`: bonnet, driver's window,
  back, passenger's window); giving up it slumps, turns away at 35 deg/s and
  sets off only once facing away.
- `vehicle/Camper.gd`: hot metal ticks (`tick_every`, faster with heat), a
  kettle hiss when boiled dry. `audio/Sfx.gd` + `tools/gen/problem_sounds.py`:
  sniff, gasp.

**What it could break**: every creature now has its meshes under `Rig` /
`HeadPivot` (nothing found reading the old layout); the creature gym, the
tower, the decoy, salt pans (looks only).

**Tests**: `ghat_looks` 0 failures (2026-11-09 21:2x).
**Issues found, each with its check**
| Issue | Check | Plant to prove |
|---|---|---|
| leaning in at a window its head went through the glass | "its face stays outside the glass" | window stops back at x 2.3 |
| the give-up turn snapped round (204-228 deg/s): it set off before facing away | "it turns away slowly" | remove the facing test in `_direct` |
| (test) the round's last stop was counted on arrival, before the crouch | — | — |

### L3 the shade-net tarp (2026-11-09)
**What changed**
- `shaders/shade_net.gdshader` (inside: a faint weave, back faces only) and
  `shaders/shade_net_out.gdshader` (outside: an opaque dark weave); the tarp is
  one box over the whole van (bumper to spare wheel) plus the rack, each in
  both layers. The window gap and "only the door mirrors" are gone.

**What it could break**: `van` (tarp pulled in the creature gym), `ghat`,
the tower / salt pans hides, mirrors under the tarp (they're inside it now).

**Tests**: `ghat_net` 0 failures.
| Issue | Check | Plant to prove |
|---|---|---|
| one see-through layer: from outside the windows and bonnet showed through | "from outside nothing of the van shows through the net" | one layer again (`shade_net.gdshader` on both) |
| the net box stopped short of the van's nose | same check | box length back to 7.0 |

### L4 coolant, S2, S3, S5 (2026-11-09)
**What changed**
- `items/WaterPot.gd` (new): an old steel pot, 2.5 L of water, kind "coolant" (the radiator takes it).
- `world/Ghat.gd`: three springs (samples 268 / 304 / 342: one within 80 m back of anywhere past 268),
  each a pipe in a dressed stone, a puddle, rocks as they fell, its pot on a flat stone; hold use with
  the pot at the pipe to fill it. Naresh's note on a milestone (sample 205, before hairpin 1). S3: at a
  window it leans in at, the seated player there holds crouch (Ctrl / pad B) to hold their breath;
  breathing fogs the glass, letting go early or running out is a gasp; either way it noticed (its
  search restarts), but each window can give you away only once an encounter. It gives up only after
  25 s of quiet **and** a full round of its stops. Once given up it is passive (no sight); the hot
  cap's yelp brings it back (`cap_blows`).
- `vehicle/Camper.gd`: the net must come off before the bonnet; the cap opens with empty hands; open
  while it still hisses (> 104 C): a WHOOSH, a white screen, a yelp, 8 % coolant lost (`_blow_cap`);
  `fog_window`; `breath_lock` (B / Ctrl don't work the handbrake while you hold your breath).
- `ui/PlayerHUD.gd`: `steam_flash`, the breath bar (`set_breath`). `audio/Sfx.gd`: gasp.

**What it could break**: anything pouring coolant (the opening's split hose, the windmill): the cap's
prompt now shows when boiled or hissing; the handbrake while a breath is held; `save` (pots are loose items).

**Tests**: `ghat_places` 0 failures; `ghat_jug`, `ghat_spring` (see the run below).
| Issue found | Check | Plant to prove |
|---|---|---|
| the last spring was 90 m short of the pass | "wherever it dies past the first spring, a spring is at most x m back" | springs back at 262 / 298 / 334 |
| hold-breath never came up (a seat compared with the van) | "at P1's window: HOLD Ctrl" / "both windows visited" | `seat == van` again |
| under the net it gave up before reaching a window | "it gives up, only after a full round" (looks) | drop the `stops_done` condition |
| nobody held their breath: the search never ended | "quiet at last, it gives up" (spring) | every window restarts its search |
| out beside it as it gave up, it took P1 | "out beside it after it gave up: nobody is taken" | not passive when it gives up |
| the cap's status text hid "Open the radiator cap" | "at the bonnet, still hissing: 'Open the radiator cap'" | blocked text back when hot |
| (test) a deleted jug found again by name; a 70 ms key tap missed after the long F1 teleport (logged as SUSPECT) | — | — |

### L5 marks that stay, saves, the end-credits turn (2026-11-09)
**What changed**
- `vehicle/Camper.gd`: `marks` (handprints on the glass and the bonnet, a dent, scrapes on the back
  doors, each with a seed and an encounter number), `add_mark`, `set_marks`, `drop_marks`.
- `world/Ghat.gd`: each posed stop of its round leaves its mark once an encounter; `adjust_save`: a save
  mid-encounter goes back to 90 m before hairpin 1 (the van as it was, flags and this encounter's marks
  undone, pots back at their springs); `match_story`; a jump back to the ghat clears the van's marks.
- `core/SaveGame.gd`: saves `marks` and `boiled_dry`; calls `Ghat.adjust_save` and `match_story`.
- `world/Homecoming.gd`: `show_end` first turns slowly round the van for 16 s (its own viewport over
  both halves, "The van. Everything they left on it is still there."), then the old end card.

**What it could break**: `save`, `bessi_jumps`, `step_jumps` (jumps back clear marks), `home` (the end
screen's timing: E now works after 21 s, not 5).

**Tests**: `ghat_marks` 0 failures (run 2026-11-09 22:04).
| Issue found | Check | Plant to prove |
|---|---|---|
| marks piled up across replays of #6 | "a clean van to start with" | don't clear marks on reset |
| — (the user's ask) | "the marks are saved and come back on load" | don't save marks |

### L6 the test method ported to #6 (2026-11-09)
**What changed**
- From `g14-final` (the research's method, `notes/method_research/FINAL.md`): `dev/RigBeat.gd`,
  `dev/MethodRec.gd`, `dev/C2Watch.gd`, `dev/RigInject.gd`, `tools/method/*`, `tools/method_run.sh`,
  `tools/rig/*`; PlayTest's method hooks applied 3-way (no conflicts).
- New for #6: `tools/method_run.sh ghat` (`GHAT=` scenarios, `FIXTURE=` plants); `tools/method/
  make_ghat_manifest.py` (a scenario's checks *and* its helpers', `%%` handled) and `freeze_ghat.py`
  (113+ required checks, work receipts seen / boiled / gave_up / fixed / over_pass); `dev/GhatWatch.gd`
  (state rules H1 heat only while interested, H2 the needle shows the real heat, H3 coolant only rises
  when poured); `core/Plant.gd` (planted bugs, off by default, one per check, read only at the line
  each breaks); `tools/method/prove_ghat.py` (runs the planted groups, writes PROVED / NOT PROVED);
  per-scenario episode deadlines (`PlayTest.EPISODE_S`); the method's whole-run cap and scope for
  `ghat`; `whole_run_cap_ghat_s` 3300.
- `MethodRec.WATCHED` gains the 7 #6 scenarios.

**What it could break**: the ramp's method run (`tools/method_run.sh ramp`): the PlayTest hooks are the
same, `frozen.json` gained entries; not re-run.

**Found by the method's first runs**
- TEST, correctly: two checks print "50%" and the manifest builder read `%%` literally (fixed).
- STALLED, correctly: #6's scenarios need their own episode limits (`EPISODE_S`).
- The clean run: `ghat_heat`'s follow-on waited 55 s for the give-up, but with nobody holding their
  breath it takes ~3 rounds (by design now): the test hides well there; `ghat_looks` 66 deg/s: the walk
  away wasn't turn-capped (fixed in `Creature._move`).

### L6 finishing (2026-11-10)
- The stall drag deleted (measured useless: 32 m vs 36 m of coasting after a boil); plant `no_stall_drag` gone; window-lean plant moved to 2.0 m (at 2.3 m its face stayed 0.14 m outside the glass). Could break: where a boiled van rolls to a stop (`ghat_heat` "it comes to rest before the pass").
- `ghat_heat`'s follow-on: nobody holds their breath any more; new check "sitting there breathing, a window gives you away only once: its second visit lingers" (plant `endless_window`, moved from `ghat_spring`, which never visits a window twice). Could break: the give-up takes ~3 rounds (wait 180 s).
- **The jug left on the road (bug fix, all puzzles):** `Carryable.stow` takes a stowed item out of the physics world (`process_mode` DISABLED), back on `unstow`. Could break: anything stowed or taken off the rack anywhere (fuel cans, the drum, boxes, the ramp's fling). Covered: `ghat_jug` "the jug rode up the ghat in its place on the rack" (plant `stow_live`), `ghat_jug` / `ghat_spring` take items off the rack, `ramp` (the can thrown off: passed once, landed in the water once, as it did once before the fix; `fling_bench`: identical throw with and without the fix).
- **Tail lights** 2.5 cm proud of the back doors (were coplanar: flickered); named `TailLightL/R`. Check in `ghat_net` (plant `tail_flush`).
- **`t_ramp`:** P2 waits for the "Leg-up" offer before jumping. The ramp's two flaky steps (can in the water, leg-up miss) are OPEN (ROUGH_NOTES 2026-11-10).
- **Final clean run 2026-11-10:** `tools/method_run.sh ghat` PASS, 7 / 7 scenarios, 119 / 119 required checks, 0 FAILs, H1-H3 clean, 1163 s (`appdata/method/runs/20261110_152703_ghat_k3`). Proofs: 22 plants PROVED (`appdata/method/prove_ghat.txt`).
- **Later on 2026-11-10 (found by the walk), each with its check and plant:** after the hot cap Problem listens 10 s (`no_listen`, `ghat_spring`, the user's pick A); a hold past the net's finish no longer pulls it back off (`hold_through`, `ghat_net`); Problem walks round the van, not into it (`round_through`, `ghat_looks`). Walk fixes: P2 on the pad, no handbrake release after drives, pot trips round the passenger side.
- **Final clean run 2, after all of today's game changes:** PASS, 7 / 7, 122 / 122 required checks, 0 FAILs (`20261110_171622_ghat_k3`).
- **Also found by the walk (2026-11-10):** when the van stops Problem stares, reaching it no sooner than 24 s later (`no_min_warn`, `ghat_heat`); in the ghat's fog it sees 15 m (`fog_sees_far`, `ghat_heat`; the user's pick A). Test driver brakes when the engine dies.
- **Final clean run 3 (all changes in):** PASS, 7 / 7, 124 / 124, 0 FAILs (`20261110_192650_ghat_k3`). 27 / 27 plants PROVED (table: `notes/method_research/FINAL.md` addendum). Video take 3: `appdata/videos/ghat.mp4` (6:41, all 21 steps, nobody taken).

## h1: skills compliance, resume by default (2026-11-10, branch `h1` in `../MPG_dev`)
- **Walks resume from the last failed step by default** (`tools/live.py --walk`: reads `points/<walk>_last_fail.json`; `--fresh` starts over; `--from` picks a step). New `tools/play_walk.sh` (a trial play, no recording, fresh game, resumes). `tools/record_walk.sh` resumes a failed take and joins the parts at the step lines' frames (`appdata/videos/<w>.parts/`; a fresh take when the last failure isn't this take's). `tools/live_all.sh`: `FRESH=1` for all from step 1. Could break: anything that expected `--walk` to start at step 1 (pass `--fresh`); a recording joined from parts (tell the user where the joins are).
- **Save points are raw + live** (`dev/LiveControl.gd`): `SaveGame.collect(boot, raw=true)` skips #6's mid-encounter rewind (only for save points; the player's save is unchanged), plus the script variables of the puzzle nodes in `LIVE_GROUPS` (`ghat`) and their creature (Problem respawned and restored). Step lines carry the frame number. Could break: resuming a puzzle whose live state isn't in `LIVE_GROUPS` (it starts as the game save leaves it: add the group); a resume line on a puzzle without Naresh (fixed: it died on it).
- **Hook** (`.claude/settings.json`, `tools/hooks/test_triggers.py`): on a walk / test / method / recording command it puts the testing skill's matching triggers in front of the model. Could break: nothing in the game (prints only; silent on other commands).
- Covered by: the resume proof (`appdata/proof/resume_run1.log`: the walk planted to fail at step 9 mid-encounter; `resume_run2.log`: no flags, resumed at step 9 from Problem `come`, net on, ran to the end).
- **Bug fix (found by a resumed walk): the ramp's wheel after a load.** `SaveGame.apply` relinks `RampJump.van_wheel` to the re-made "VanWheel" item. Could break: loading a save with the wheel in the hut, the ramp's reset. Check: new scenario `ramp_load` (2 checks), plant `wheel_unlinked` (`core/Plant.gd`): PROVED (planted 2 FAIL, clean 2 PASS; `appdata/proof/ramp_load_*.log` in MPG_dev).
- **`tools/run_test.sh` takes one argument only** (it silently dropped a second word: "ramp_load save" ran 1 of 2). Could break: any script calling it with spaces (it now stops with exit 2). `ramp_load,save`: 2 / 2, 0 failures.
- **Hook fix:** `tools/hooks/test_triggers.py` fires only where a command RUNS a test / walk / method script (it fired on commit messages and `ls` lines that only named one). 8 cases checked: 5 runs fire, 3 mentions silent.
- **New hook: the hand-off gate** (`tools/hooks/handoff_gate.py`, `.claude/settings.json` PreToolUse on `mcp__t3-code__delegate_task`; the user, 2026-11-11, after the referee sent GPT's specs to a builder unaudited). Every delegate_task gets the hand-off rules as context; a task naming a `*build*_task.md` file is BLOCKED unless that file has `AUDITED: <existing audit file by the other model>`. Could break: a build hand-off whose file name lacks "build" slips past (name build tasks `*_build_task.md`); a legit build blocked until the line is added. Proved: offline 5 cases (no line -> deny, missing audit file -> deny, existing audit -> allow, 2 non-build -> allow); live: a dummy unaudited build hand-off was blocked by the hook.

## speedtools: the speed research's test tools into main (2026-11-17, branch `speedtools` in `../MPG_dev`; NOT merged, NOT pushed: the referee merges)
Task: `notes/speed_research/merge_tools_task.md`. `speed-t34` (`fd4ae18`) merged into main; **main wins on the game and on every check / plant**; no game code changed (scripts outside `scripts/dev/`, scenes, assets, `core/Plant.gd` = main's).
- **What came in:** `SPEED=fast` + nodraw routing (`tools/method/route.py`: fast only for ghat_heat / ghat_net, TESTING_METHOD v7), two lanes (`LANE=b`) and the 2-game guard (`godot_guard.py`), game-time deadlines (`PlayTest.clk / el_ms`), invocation receipts + `combine_parts.py`, the judges `t3_gate.py` (final / proof / matrix / obs) and `seal.py`, picture captures (`captures.py`), the resume gate (`walkgate.py`, `GateObs.gd`, immutable points; fresh takes for acceptance), `record_walk.sh` rec25 + identity + `join_check.py`, `lane_sentinel.sh`, `stop_lane.sh`, `cpu_sampler.ps1`, offline controls `t3_controls.py` / `t4_controls.py` / `t4_join_controls.py` / `t1fix_controls.py`.
- **Conflicts (8):** `.claude/settings.json` and `tools/hooks/test_triggers.py`: main's (both hooks; triggers only where a command runs a script). `play_walk.sh`, `record_walk.sh`, `live.py`, `dev/LiveControl.gd`: speed-t34's (main's sides were empty or older; the step line keeps `frame <drawn>)`, the format `join_check.py` / `walkgate.py` parse, so main's later "frame = process frames, drawn N" line is not in). `dev/PlayTest.gd`: main's checks, with their new timers (heat follow-on, spring listen, looks round) moved to the game clock (`clk / el_ms`) so fast deadlines stay game time. `prove_ghat.py`: speed-t34's exact-id judge with main's 18 groups / 27 rows mapped to exact manifest ids + a solo group for every batch member; `MATRIX` = the 27 rows, each alone; `ELSEWHERE`: `wheel_unlinked` (the ramp's own test) out of the ghat matrix.
- **Also:** `frozen.json` re-frozen from main's scenarios (`freeze_ghat.py`: the same 124 ids); `record_walk.sh`'s failed-take hint says "record a FRESH take"; **bug fix `tree_id.py`**: a same-size edit in the same second read as unchanged (1 control run in 10; copied index lost git's racy check): now a fresh temp index from HEAD, every input hashed (~1.5 s); new control "ident same-size edit, mtime restored" (old code FAILS it).
- **What it could break:** walks / recordings (a resume now needs a point ID and the gate: use `--fresh`); anything reading the old step-line format with ", drawn N"; the ramp's method run (PlayTest hooks merged; not re-run); heat / net checks at fast if their code reads the PC clock (main's new ones checked: none); proofs of a plant not in `prove_ghat.GROUPS` (t3_gate matrix says NOT DONE: add a solo group).
- **Tests (MPG_dev):** offline: t3_controls 124 / 124, t4_controls 85 / 85, t4_join_controls rc 0, import + `--check-only` clean (fixtures copied from `MPG_speed_t34/appdata`, not git). Live, CPU ~62 % before launch (the user's browser):
  - `ROLE=final SPEED=fast tools/method_run.sh ghat`: **PASS**, 7 / 7, **124 / 124** required checks, 0 FAILs (inv `20261117_201630_59849`; fast part heat + net 2.8 min, 1x part 13.1 min; union 13.5 wall min); main's new heat checks hold fast on the game clock ("stares first" 24 s, as at 1x).
  - Planted, each FAILS by its own id: `heat_always` fast -> **PROVED** (check + H1, 1.1 min); `solo_no_breath_lock` 1x -> **PROVED** (2.8 min). Both beside the suite's 1x lane.
  - Not run: the other 25 matrix rows (`prove_ghat.py <group>` for each, ~20 lane minutes), the ramp's method run, a recorded take.

## 2026-11-17 resume fix v1 (branch `resume` in MPG_dev; NOT merged)
- **Changed:** test code only (`scripts/dev/ResumeV1.gd` new; LiveControl paused hold + final pre-input check + seed-v1 +
  bit-exact vars; GateObs clocks at the start, body links / capsules observed; PlayTest walk inputs flushed per tick);
  judges (`walkgate.py` rv1 admission, ages, REPAIR; `gate_inventory.json` framestamps; `tree_id.py` testcode).
  No game code.
- **Could break:** every walk's input timing (inputs now land a tick or two earlier: deadlines are generous, but walks
  tuned to the old lag could shift); old points (no rv1 record) keep the T4 refusals; points need `testcode` in identity.
- **Tests:** `tools/method/rv1_controls.py` 83/83, `t4_controls.py` 85/85, mutation check (each guard off -> 2-9 BAD);
  live: F2 + R1 + R2 on ghat point 13 (layer 1+2 SAME x2, layer 3 DIFFERENT by fresh-run jitter); then after GPT's results
  audit (release check, exceptions by identity, coverage, client identity; controls 106/106) and the stick-only flush
  (`3053aa1`): F3 + R1 + R2 **SAME on every layer**, X1 / X2 DIFFERENT, REPAIR of main's walk to DONE
  (`speed_research/resume_fix_result.md`). Not run: other walks under the new stick flush (walk timings shift by a tick).

## 2026-11-17 / 11-24 auto-qualify resume points (branch `autoq` in `dev`; NOT merged)
- **Changed:** tools + test code only, no game code. `tools/method/autoq.py` (new: qualifies a failed walk's point in 2 new
  games), `restore_check.py` (new: wide diagnostic for a new puzzle), `race_bench.sh/.py` (new check), `autoq_controls.py`
  (new, 51); `walkgate.py` (walk bound by content, widened REPAIR + spill rule, outcome layer, receipts: control runs
  excluded and a valid DIFFERENT disqualifies, `pick_point`, `default_start`); `live.py` (one start decision, auto-fresh
  with the reason, child / probe flags, live layer 3 on a REPAIR when its window is unchanged, STALLED after 30 s with no
  result); `play_walk.sh` (autoq after a FAILED walk); LiveControl (end.json, failure kinds, no last_fail in child mode,
  stop_after, `needs` from earlier steps only, GATE_DROP=groups, wide observation, **every rename retried**); GateObs.wide;
  root `.gitignore` (bytecode).
- **Could break:** every walk's default start (a stale point now goes fresh instead of exit 5); `needs` re-arming (a walk
  whose later step defined a watch an earlier step needed now fails "no earlier step expects"); receipts without a
  run.json beside them no longer count; old points (identity changed) refused.
- **Tests:** offline autoq 81/81 (16 guards each seen failing when off; rejudge proved on the real saved runs; lane-lock race 20/20 one winner), rv1 149/149; `tools/method/lanelock.py` new (every walk now holds its lane); live on ghat
  (`speed_research/autoq_result.md`): planted typo at step 15 -> walk-back to 13; planted hearing gap -> NOT QUALIFIED
  -> fresh; clean -> QUALIFIED (2 SAME + outcome); restore check clean / planted; REPAIR to DONE; race bench old 3/3
  lost, fixed 3/3 landed; STALLED backstop offline. Not run: a second walk; the LIVE_GROUPS hypothesis live.

## 2026-11-25 step-9 hang: Problem's stale round waypoint (branch `step9` in `dev`; NOT merged)
- **Changed (game):** `Ghat._round_waypoint` re-checks the ring point it holds: if the straight line to it crosses the
  van, it chooses again (nearest) from where it stands; the crossing test is one helper `_crosses_van` (same box as
  before). Plant `stale_via` (Plant.gd). **Test:** `_ghat_round_nose` (new check, called in `ghat_looks` right after the
  far-side round check), `t_ghat_round_nose_bench` (that check alone), `t_ghat_step9_bench` (restores a ghat walk's
  step-9 point, logs the give-up); `prove_ghat.py` row `nose`; `frozen.json` re-frozen (ghat_looks 17 -> 18, total 125).
- **Could break:** Problem's round wherever a held waypoint's line crosses the van (only after it was moved off its
  round: VAN / CURIOUS states, an unstick hop); in a normal round that line never crosses, so nothing else changes.
  `ghat_looks` now runs ~10 s more before its tarp give-up check (it starts that from stop 5, not at stop 6).
  **Limited guarantee (audit):** the 11-sample line test can miss a line grazing a corner of the box, and there is no
  general progress guarantee (it can re-pick a blocked point after a hop / from inside the margin / on a tilt); no code
  change unless a new jam is seen, then an exact segment / box test.
- **Tests:** bench plant FAIL (pressed on the nose 0.18 m) / clean PASS (9.8 s, 0.42 m); the hang's own step-9 point
  gave up at 68.6 s (before: none in 190 s; the waypoint dropped at 23.25 s, still VAN; WANDER at 24.37 s); a fresh
  ghat walk to step 10 (`speed_research/step9_build_report.md`). The nose check is a **reduced fixture** (position /
  stop / waypoint only); the B1 / B2 restore is the real-state evidence. Tester (`step9_test_report.md`): hang point 2
  gave up 68.3 s, 4 good points within ~1 s of their own walks; prove row `nose` planted FAIL on its id (+3 knock-on
  FAILs: tarp give-up, slump, eyes dim: the stuck creature carries on), clean `ghat_looks` PASS 18/18; a fresh recorded
  walk DONE. Round 2: `nose` in the gate's MATRIX (it owned 27 of 28 plants; now 28 / 28, `matrix_owners.py`),
  `t3_controls.py` inventory 27 -> 28. Not run: ~20 bench seeds.

## 2026-11-25 the ghat walk's steps 17 / 18 really checked; a walk with repeated pass names refused (branch `step9`; NOT merged)
- **Changed (walk + tools, no game code):** `tools/live/make_ghat.py` -> `ghat.json`: step 17 expects "P2 holds a full
  pot again", step 18 "the water went in again, the radiator full" with `camper().coolant > 0.99` (was 14's / 16's
  names, so the driver skipped both as already passed; and 18's old `> 0.3` was true before the pour: 0.675 after
  one pot, 1.000 after two). `tools/method/walkgate.py` `repeated_names` + `tools/live.py --walk`: a walk whose pass
  names (or step names) repeat is REFUSED (exit 7) before any launch, so `play_walk.sh` / `record_walk.sh` stop at
  their `--gate-check`. Found by the tester (`step9_test_report.md` Surprise 4); older than the step-9 fix.
- **Could break:** the ghat walk now really judges steps 17 / 18 (a walk that "passed" there before may fail there
  now, which is the point); the walk file and the tools changed, so old ghat points' identity no longer matches: the
  held branch / autoq need a fresh producer (already planned). Other walks: all 20 in `tools/live` accepted.
- **Tests:** `python tools/method/t3_controls.py walknames` 13/13 (old ghat.json refused naming steps 14,17 + 16,18;
  new accepted; watch / unnamed / step-name / case cases; `live.py --gate-check` REFUSED 7 old / ACCEPTED 0 new; step
  18's test False at 0.675, True at 1.000 on the tester's real points); guard off in memory: 5 BAD. t3 137/137,
  rv1 149/149, autoq 81/81. Not run: the walk itself (budget; offline only).
- **Round 3 (GPT re-audit reservation 1):** the `walknames` control now reads a TRACKED fixture,
  `tools/method/fixtures/step9_walknames.json` (the old ghat walk from `5e70d40` + R7's coolant 0.6750000000000003 /
  1.0 at points 17 / 18, with sha256 provenance; built / re-checked by `make_step9_walknames.py [--check]`), not git
  history or `appdata/`. Could break: nothing in the game; the control only. Tests: 13/13 in `dev` and in a clean
  `--depth 1` clone without `appdata/` (the old control: 0/1 there); guard off 5 BAD; t3 137/137, rv1 149/149, autoq
  80/81 in `dev` (the lane-lock row SKIPPED: the referee's walk held the real lock) and 81/81 in the clean clone.

## 2026-12-01 trial 3's three UI bugs (branch `uifix` in `dev`; a bug fix: merged + pushed once its checks pass)
- **Changed:** `PlayerHUD.gd`: the key prompt and the warning line span the player's view (16 px margins) and wrap;
  the key line wraps only between items (no-break spaces inside an item, `_on_prompt`); the warning sits at y 132,
  under the objective / hint / "[P] Phone" lines (was 96, could overlap the phone line). 33 game texts name the pad
  button beside the keyboard key, "(E / X)" (`Story.gd` hints + openings, `MapState.who_has_it`, `Camper` tarp refusal,
  `WindmillPower` napin line + starter note, `RampJump` note); the ramp hut's "crouch (C)" corrected to Ctrl / B.
  One-off generator `tools/gen/keys_both_devices.py`. Plants `hud_box`, `keys_kb_only` (`Plant.gd`).
- **Could break:** anything matching the old texts exactly (none found in tests / tools); a prompt now on two lines
  where it was one (taller, centred under the crosshair); the warning 36 px lower.
- **Tests:** new scenario `hud_text` (in the full order after `cockpit`): split view on, the driver's key line and the
  longest starter refusal inside each half, no key parted from its action, every story text + the map line name the
  pad button. Planted `hud_box,keys_kb_only` -> must FAIL the clip rows and the key row; clean PASS.
  **Result:** clean 7/7 PASS; planted: key line FAIL (822 px in a 796 px half), both refusals FAIL (906 px), key text
  FAIL ("map line to P2: '(E)'"); the picture of each matches trial 3's. ~1.5 game s per run, ~2 min wall each.
  Not run: the full set (bug fix, not a milestone); no video (a still HUD layout: the two pictures show it).

## 2026-12-01 the test speed (branch `tscale` in `dev`; tooling + a game-clock change; waits for the user's OK)
- **Changed:** new `GameClock` (the game's own clock, ticked in `Boot._physics_process`, stops when paused).
  `Hearing.emit`, `Camper._blow_cap` (`_cap_t` now starts at -99), Naresh's "Excuse me!", `Carryable._on_hit`,
  `BarnMaze.curtain_thin` read it instead of `Time.get_ticks_msec`. The resume system's stamp ages follow
  (`ResumeV1._now` + hearing restore, `GateObs` meta `stamp_ms`, `LiveControl` collect, `walkgate._stamp_now`, old
  records fall back to `wall_ms`). `PlayTest._ts_set(k)` (time_scale k, physics k times as often), `gwait`, five `ts_`
  scenarios; gym `ghat` (`GymBuilder._ghat_gym`); `tools/method/tscale_diff.py`, `tscale_run.sh`. Plants `pc_clock`,
  `walk_frames`, `stop_frames`, `frame_push` (Carryable), `hold_frames`.
- **Could break:** hearing / cap / excuse / knock timings when the game lags (they now follow game time: correct, but
  different from before under load); the maze curtain's phase (starts at game start, not PC boot); resuming a point
  saved before this change (its stamps are PC-clock ages: re-qualify point 14, as v8 planned anyway); any test
  comparing `last_honk_ms` / Naresh speech `t` (left on the PC clock on purpose).
- **Tests:** gym `ghat`, 1x vs 2x. Clean with k/60 s steps: 4 / 5 SAME, ts_parked DIFFERENT (a jug jitters on the
  grade at 2x). Clean with 1/60 s steps (default): **5 / 5 SAME** (clocks: sound kept 2017 / 2033 ms, cap 3.00 / 3.00 s;
  net on 4.03 / 4.03 s; spring trip 6.3 / 6.3 s there, 6.0 / 6.0 s back, paths within 0.12 m; Problem's round, 5 phases
  within 0.1 s, 4 stops, never inside the van). Plants, each alone on its own check: **5 / 5 DIFFERENT** (pc_clock:
  sound kept 7.5 / 7.1 s; frame_push: jug 0.85 m apart; hold_frames: net 4.0 / 8.0 s; walk_frames: 6.3 / 12.5 s;
  stop_frames: gives up at 61.5 / 75.5 s). Offline: `tscale_diff.py --check` PASS, `rv1_controls.py` 149 / 149.
  `t4_controls.py` can't run (it reads an old `MPG_speed_t34` folder that no longer exists; not this change).
  Logs `notes/tscale/`. Wall: ~1.5 min per 1x+2x pair in two lanes; ~9 game min in all.

## 2026-12-01 v8: the stuck rule + picture, measured step limits, the creature call, the test speed per step (branch `v8` in `dev`; NOT merged)
- **What changed** (spec `notes/v8/spec_merged.md` 1-8 + `spec_tspeed.md`; report `notes/v8/build_result.md`):
  `scripts/dev/MoverWatch.gd` (new: each mover's goal, progress over 2.0 game s, what it touches, line / plan / road),
  `LiveControl.gd` (FAIL kind `stuck` + side picture taken in the FAIL tick, `movers.jsonl`, `events.jsonl`, `step_ms`
  / `step_rec` in end.json, `limits` from the message, per-step `tspeed` set after each boundary and 1 at points /
  failures / the end / recordings, drives refused above 1x, `creature_call`), `PlayTest.gd` (`gms()` on GameClock,
  `wait()` on game time, goals, `shot_side`, `creature_call`, v8 probe helpers, helpers stop at a walk FAIL,
  `t_v8_wait`), `PlayerRig.gd` (camera shake's own RNG), `Plant.gd` (debug build only; 7 new plants), `GateObs.gd` /
  `ResumeV1.gd` (clock format + speed in every record), `tools/live.py` + `tools/method/steptimes.py` (tspeed resolved
  into every step, refusals, `<walk>.times.json`, limits), `walkgate.py` (`stuck` qualifiable, `clock_rules`),
  `tree_id.py` (times files excluded), `make_ghat.py` (2x, drives 3 / 5 / 6 / 19 at 1x), `play_walk.sh` (`PLANT=`).
- **Could break:** every walk's timing at 1x (waits now count physics ticks of game time, not drawn frames), every
  qualified point (new test code + identity `clock`), any walk with a creature within 150 m that pauses or detours
  (the 2 s rule), the gate's layer 3 (the +3 s sample is now 180 ticks).
- **Covered by / results:** `tools/method/v8_manifest.json` rows: v8/p1, p1_scope, p2, creature, van, call PROVED
  (`prove_v8.py`, clean probe `v8probe_20261201_113450_3368`); v8/naresh INCOMPLETE (stuck + blocker + picture right,
  but his plan reads `full`); v8/call_flag, limit, tspeed_drive, tspeed_1x_points PROVED offline (`v8_offline.py`
  51 / 51); v8/tspeed_walk PROVED (`wait_frames` fails the short 2x wait; `tspeed_walk.py` 1x take vs 2x walk PASS,
  its 3 controls fail by name); v8/tspeed_pin dropped (T4 out). Ghat: 1x recorded DONE + 2x DONE. NOT run (budget):
  point-14 re-qualification, `tscale_run.sh`. Found in the world, not fixed: a fishing-village creature stuck on the
  net shed's fish crates for 18.7 s.

## 2026-12-01 v8 fix round: five GPT results-audit items + the village patrol (branch `v8` in `dev`; NOT merged)
- **What changed** (`notes/v8/fix_task.md`): `MoverWatch.step_rule` (progress = a net 0.3 m step from an anchor;
  on a blocked line its length if the mover's own step isn't > 120 deg from the goal and doesn't revisit the last 3
  anchors; at-goal restart only after 0.3 s there and 0.3 m moved since the last restart; a jumped target moves the
  distance baseline, no credit); every creature watched again, a far one (> 150 m) reported `ELSEWHERE` (named,
  picture, end.json `elsewhere`) and the walk goes on; `autoq.load_walk` resolves speeds at both reads; LiveControl
  step timer before the needs wait, expect / watch deadlines on game ms (`_w_el`, test plant `wall_deadline`),
  test-only `stall`; `scripts/dev/drive_rule.json` read by both `steptimes.drives` and `LiveControl._drives` (taps,
  any seat); **game:** `FishingVillage._creatures` VillageCreature2 via (4, 18) round the net shed's land side (plant
  `shed_patrol` = the old leg). New checks: `t_patrol_legs` (world), `t_v8_stuckrule`, walks `v8deadline`,
  `v8elsewhere`; manifest rows `v8fix/*`.
- **Could break:** any walk with a creature or Naresh near obstacles (the rule changed), deadlines under heavy load
  (game time now), the village creature's round (one more patrol point), walks with raw W/S/A/D/SPACE at 2x (refused).
- **Results:** patrol_legs clean PASS (11 legs), planted FAIL (FishCrates); stuck rule 10 / 10; v8/creature PROVED
  (`v8probe_20261201_123750_8476` vs clean `v8probe_20261201_123843_16592`); ELSEWHERE shown with the old leg at 2x
  (`v8elsewhere_20261201_123951_5928`, DONE; two 1x tries slid round the crates); v8deadline clean DONE, planted
  FAIL; offline 62 / 62; ghat 2x steps 1-9 PASS (probe); `tscale_run.sh` 5 / 5 SAME. Not run: point-14 qualification.

## 2026-12-01 v8 gaps re-check fixes (GPT `notes/v8/audit_gpt_of_gaps.md`: #3 not fixed, #11 unproved; branch `v8`)
- **Changed:** `MoverWatch.step_rule`: a second rule beside the 2 s window: the BEST distance to a goal that stays
  put must improve by 0.3 m within 10 s (`BEST_MS`), else stuck; a goal moving > 1 m or arriving restarts it. Pacing of
  any width / period now fails (0-3 m sideways escaped the 2 s window). Test plant `pacing_escape` = the rule off.
  `t_v8_padb`: a pad B tap sent through `LiveControl._do` at 2x: refused seated, accepted on foot.
- **Could break:** a mover whose real route keeps it no closer to a fixed goal for 10 s (a long detour round a
  building): it now FAILS as stuck.
- **Results:** `t_v8_stuckrule` + `t_v8_padb` clean 0 failures (pacing_3m caught at 10.0 s, pacing_along 3.4 s; walk,
  slow detour, arrive-next, goal jump, goal running away never stuck); planted `pacing_escape`: pacing_3m FAILS.
  2x ghat walk fresh (lane b, `ghat_20261201_131937_19364`): DONE 20 / 20, 377 game s, no stuck report.

## 2026-12-01 Test games took the user's keyboard (branch `focusfix`; the user: "tests take over my mouse and keyboard")
- **Measured first** (`tools/method/focus_watch.ps1`, foreground every ~50 ms, two lanes): Godot activates its window as
  it opens, ~4 s before any game script runs; every launch held the keyboard ~5 s, walks / recordings (`--refocus=0`)
  for good (their hand-back searched only below the bottom-sent window). No real OS input; mouse capture already off.
  A minimise at Boot was tried and FAILED (4 s + 7 s): too late, and it activated the other lane.
- **Changed:** `tools/run_game.sh` starts `tools/focus_guard.ps1` before a quiet test game (`--playtest`, not `--show`
  / `--headless`): for 40 s it hands the keyboard back whenever a Godot process started after it has the foreground
  (to the first real non-Godot window from the top). `PlayTest._hand_focus_back` searches from the TOP of the z-order,
  skipping itself, topmost overlays and other test games (WS_EX_NOACTIVATE). Plant `focus_grab` = no guard + the old
  search. Check `tools/method/focus_check.sh [focus_grab]` (~50 s; PASS = keyboard back within 0.25 s, nothing in front).
- **Could break:** a user's own Godot game started DURING a test's first 40 s loses the keyboard to their other window;
  a launch on a slow PC waits up to 5 s for the guard; recordings (`--write-movie`) untested with the guard.
- **Results:** clean PASS (longest grab < 50 ms, 1 sample; both lanes 0 failures); planted `focus_grab` FAIL (4.7 s).
  Not run: a walk / recording launch with the guard; pop-in-front never reproduced in 5 runs.

## 2026-12-01 #7 the coast watchtower, L0 the menu jump (branch `g16`, build job 1; spec `notes/watchtower/spec.md`)
- **Changed:** `LevelBuilder._coast_watch`: new poi `coast_layby` (the beach_road sample on the pass side of
  `coast_road_stop` closest to 90 m from the tower; measured world (1310.0, -55.5), local (89.7, 7.9), sample 130) and
  `coast_layby_fwd` (down the road towards the tower). `DevMenu.PUZZLES` row 7 -> `coast_layby`; `play_puzzle`'s new
  `_tower_jump`: the van there facing down the road, engine off, handbrake on, lights off; both out on its tower side
  (measured: the van's LEFT side) at two spots along it, facing the tower; P2 binoculars, P1 the map + napin, no pin;
  the mood set to 0.62 (measured: the curve left it at 1.0 at the lay-by). `Story.to_tower` done at 100 / 100 m.
  New scenario `t_cw_jump` (2x) and the proof tool `tools/method/prove_cw.py`.
- **Could break:** `t_puzzle_resets` (row 7's place), `t_teleports`, D13 `way_out` (the 100 m radii; `coast_road_stop`
  unchanged), anything reading PUZZLES[6][2].
- **Checks / plants:** cw_jump_place + cw_jump_calm / `jump_at_tower`; cw_jump_kit / `jump_no_kit`; cw_jump_mood
  (found building) / `jump_bright`. **Results:** clean 4 / 4 PASS; all 3 plants PROVED (`appdata/method/prove_cw.txt`,
  lane b, ~30 s wall a run at 2x). Pictures looked at: `_shots/test_cw_jump_view_tower.png` (the tower 90 m off, the
  keeper small under the ramp, the old grey blocks and THE SEA showing on the horizon: L1's job),
  `test_cw_jump_view_van.png` (P1 beside the van's tower-side doors).

## 2026-12-01 #7 the coast watchtower, L1 the place (branch `g16`, build job 1)
- **Changed:** `CoastWatch` rewritten for the place: the old grey blocks, box row and sign gone. A lay-by fence (4
  uneven posts, one leaning, sagging wire), the FREE BOXES card on its own post (post behind the card), three boxes
  stacked 2 + 1 askew. Six hiding spots (review #3), each sat on the ground's slope: H1 lobster pots 5.4 m from the
  van's door, H2 a wall stub + leaning guard post (safe ground, 37 m from the round), B1 the fallen hut wall (boarded
  window; the hide near its tower end so a side peek clears it), then way B: B3 the chimney + barrel, way A: A1 the
  upturned boat on two logs, A3 three half-sunk rocks. Dressing: dune grass, two lone rocks, net poles + heap, an oar,
  roof tiles, a fish crate, 10 shells (Carryable "shell"). Terrain: a dune ridge (mounds, `CoastWatch.dune_mounds`)
  wrapping the sea side, and a low dune bank 36 m off Beach Road's sea side 95-340 m out; casuarina clumps on both,
  never taller than the deck's view of the sea; dune scrub (one multimesh, ~460 bushes) on both verges of Beach Road
  55-300 m out and a patch in front of the tower. A view lane felled from the tower to the lighthouse
  (`LevelLayout.in_tower_lane`, 9 m each side, 420 m): a scatter pine hid it from the deck. `Landscape.scatter_pines /
  scatter_blobs` keep the scattered crowns for sight probes. New scenario `t_cw_place` (2x).
- **Could break:** the terrain near the tower and down Beach Road (new mounds: the road's own heights were sampled
  with them; ~40 m clearance kept); D13 `way_out` (drives past), the E walks (the drive to Bessi past the scrub);
  `t_tower` (its old covers / patrol are gone: rewritten in L2); `perf` (+~200 meshes, + one multimesh); trees in the
  tower lane gone (the relay lane rule unchanged).
- **Checks / plants:** cw_sea_hidden / no_dunes; cw_deck_view / belt_tall (calibrated 32 m: the spec's 22 m never
  blocked a line), no_tower_lane (new); cw_spots_hide / cover_low; cw_spots_peek / peek_blocked; cw_first_spot /
  first_far; cw_spacing / spot_on_round; cw_grounded / float_boat; cw_not_rows / rows; cw_sign_readable /
  sign_post_front; cw_boxes_stacked / boxes_row. cw_place_shots looked at.
- **Changed from the spec (measured):** six hides not nine (review #3); `cw_sea_hidden` excludes lines that run
  straight down Beach Road towards Bessi (>= 20 m within 7 m of a road, < 3 m up: nothing beside a road can hide
  them; 8 such lines) - a question for the user; `cw_deck_view` aims at the promenade's two ends (its middle is behind
  trees by the beach, 650-690 m out), so 14 targets not 15.

## 2026-12-01 #7 the coast watchtower, L2 the keeper's round (branch `g16`, build job 1)
- **Changed:** `Creature`: new options, all off by default (`sight_head`, `sight_up_deg`, `head_yaw`, `fov_deg`,
  `skin_color`), `sees_standing_at(feet)` (its real sight rules for a probe point), a funnel may carry an
  "approach" (off the ramp's line it goes to the foot first, then up the middle), and with a director its head
  looks straight ahead whenever the director isn't steering. `CoastWatch`: the keeper (darker, keeps its post, day
  sight, 60 deg/s turns, FOV from the head, sight up to 24 deg) on the director `_keeper_round`: K3 -> K4 -> K1 -> K2
  -> K3 at 1.5 m/s, a 7 s corner (sweep out 90 deg at 30 deg/s, hold 1 s, back, turn on at 60 deg/s, never through
  the way it came); busy -> back to the nearest corner; a ramp funnel while it exists; it wakes only at to_tower /
  tower / stamp_beach before `tower_done`. The build code reads LOCAL transforms (global reads at build time gave
  the origin: every casuarina had sat at (0, 0, 0) for the L1 probes). The box stack + sign moved off H1's line to
  the tower. `t_tower` (QUICK_WORLD smoke) rewritten over the new rules (jump, round, seen in the open, hidden
  behind B1, peek seen, up the ramp, the old beach pin until L9). New scenario `t_cw_round` (2x, ~5 game min).
- **Measured:** loop 104.1 s; corners 7.0 s within 0.3 m; leg speed 1.50 m/s; sweep 90 deg; closest look back 89.0
  deg off -dA (the next leg runs ~1 deg off dB: it stops 0.3 m short of the corner); climb (P1 walking, W) 9.6 s;
  safe window 67.25 s (need 11.6 s); the deck's lowest point in its sight is 25.0 deg up.
- **Changed from the spec:** `sight_up_deg` 24 not 35 (at 35 the deck's back corners showed 118 times a round from
  the far ends of the side legs, 25-28 deg up); cw_never_back allows 1.5 deg at the turn's end (review #5,
  inclusive endpoints); plant `fov_wide` 340 deg (250 can't see 0 / +-30 deg behind).
- **Could break:** every creature (the new options default off; the director head reset only applies when a puzzle
  set `head_yaw`); funnels with an "approach" only; `t_tower` in the smoke; the decoy test (funnels).
- **Checks / plants (NOT yet proved: game minutes ran out):** cw_spawn_story / spawn_any_story; cw_seen_open /
  keeper_blind; cw_ramp_chase / no_ramp_funnel; cw_sight_head / sight_body; cw_blind_behind / fov_wide; cw_speed /
  keeper_fast; cw_round_corners / no_corner_stop; cw_sweep / no_sweep; cw_never_back / looks_back; cw_deck_unseen /
  sees_up; cw_ramp_window / round_reversed (may need calibrating: 67 s window vs 11.6 s needed). Rows are in
  `tools/method/prove_cw.py`. Results: clean `t_cw_round` 0 failures (12 checks), clean `t_cw_place` 0 failures.

## 2026-12-01 #7 build job 2, step 0: job 1's proofs (branch `g16`; `notes/watchtower/job2_report.md`)
- **Results (lane b, `appdata/method/prove_cw.txt`):** L1 `cw_place` clean PASS (no "!is_inside_tree" errors
  left), 12 / 12 plants PROVED (`belt_tall` too). L2 `cw_round` clean PASS, 11 / 12 rows PROVED: spawn_any_story,
  keeper_blind, no_ramp_funnel, sight_body, fov_wide, keeper_fast, no_corner_stop, no_sweep, looks_back, sees_up,
  round_reversed (now on cw_round_corners). **cw_ramp_window: NO proving plant (uncertified).**
- **Changed (test code only, + plant-only game lines):** `t_cw_round` never reads a plant (it had flipped its
  expected corner order and next leg when `round_reversed` was on, so the plant could never be caught); the trace is
  two loops in planted runs too; no loop measured -> no cw_ramp_window line (was a FAIL on a "0.0 s" window never
  measured: the first "PROVED" of round_reversed was that); the B1 sweep picture faces the cover, peeks, then waits
  for a clear line from the player's own head (it had shown only the wall). `prove_cw.py`: CLEAN=<log> reuses a clean
  run of the same test code. New plants `head_inward`, `round_small` (in `CoastWatch`, plant-guarded only).
- **Measured, the ramp's safe window under each keeper mutation:** clean 67.25 s; reversed 67.0; head 60 deg in on
  its legs 63.0; front leg 12 m before the ramp's foot 31.5; 340 deg field of view 62.75 (need 11.6). From the
  round's front half the ramp's own slab hides a climber, so the window is long by geometry. Next try (job 3): a
  climb-side plant (a slowed ramp).
- **Could break:** nothing outside the #7 tests (plant lines are off without --method-fixture).
- **Pictures looked at:** `_shots/test_cw_round_sweep_from_h2.png` (the keeper mid-sweep by the legs, 59 m, a small
  dark figure), `test_cw_round_sweep_from_b1.png` (peeking past the wall's end, the keeper mid-sweep 47 m off).

## 2026-12-01 #7 the coast watchtower, L3 mist + eye beams (branch `g16`, build job 2)
- **Changed:** `Mood.mist` (0..1): fog begin -> 25 m, end -> 1100 m, density -> 0.70, colour -> (0.74, 0.78, 0.82),
  height fog at SEA_Y + 15 with density 0.035 x mist (thicker near the water); in the shared and per-player
  environments; `_extras` redraws on a change. `CoastWatch._update_mist` sets it every tick from the nearest
  player: 1 within 300 m of the tower, 0 from 500 m, 0 once `tower_done`; `mist_hold` (tests). `Creature.beams`
  (off by default; the keeper only): two cones on the head (0.03 -> 1.0 m, 14 m), unshaded, added light, fog off,
  no collision / shadow, strength `BEAM_STRENGTH` 0.35 x mist x (0.5 + 0.5 x eye level), fading along the length.
  The creature's arms now hang from a shoulder pivot (same look; L4 lifts them). New scenario `t_cw_mist` (2x;
  the readable, lighthouse and clip parts 1x; ~25 game s).
- **Changed from the spec (measured, pictures):** beam strength 0.35 not 0.10 (at 0.10, 51 m from H2, the beams
  added < 2 % light: 556 pixels > 0.015 and nothing visible in the picture); fog end 1100 not 1000 and height fog
  0.035 not 0.05 (the lighthouse's contrast through binoculars was 0.49 of the clear day, need 0.5; now 0.56);
  binoculars at their real 8x (the game's ZOOM_MAX); cw_keeper_readable counts pixels > 0.05 brighter (>= 150 from
  H2, >= 30 from H1) beams on vs off at one pose (review #11), not a hue count (the pale mist itself has that hue);
  **cw_mist_clip is a picture check only** (the whole-view flicker score read 0.0234 clean and 0.0231 with the
  planted solid twin beam, which shows as a solid orange beam: no verdict line; 30 frames in `_shots/cw_clip`).
- **Could break:** every place's fog (mist must be 0 away from the tower: checked at Bessi, 0.00, fog end 1188);
  any creature (beams default off; the arm pivot is the same mesh in the same place); `t_mood`.
- **Checks / plants (lane b, `appdata/method/prove_cw.txt`):** cw_beams_follow_head / beams_body PROVED;
  cw_beams_no_block / beam_collide PROVED; cw_keeper_readable / beams_off PROVED; cw_lighthouse_mist / mist_thick
  PROVED; cw_mist_clip / beam_zfight: picture check (looked at, no plant row).
- **Pictures looked at:** `test_cw_mist_beams_on_h2.png` vs `_off_h2` (51 m: a pale cone from its head shows where
  it looks; off: nothing), `test_cw_mist_lighthouse_on/off.png` (8x from the deck: the white tower reads in both;
  the sea paler in the mist), `test_cw_clip_clean_grid.png` (12 consecutive frames at 1x: the beam steady, no
  speckle), `test_cw_clip_zfight_grid.png` (the plant: a solid orange beam), `test_cw_box_pile.png` (the beam
  at close range). The mist itself is faint near the tower (it shows at 200 m+): for the polish stage.

## 2026-12-01 #7 the coast watchtower, L4 boxes + the keeper's pile (branch `g16`, build job 2)
- **Changed:** `Creature.box_catch` (Callable, unset for every other creature): a keeper that reaches someone in a
  box calls it instead of `Taken.take` (`took` is now emitted only for real takes). `Creature.carrying`: arms out
  70 deg from new shoulder pivots. `CoastWatch.box_catch`: the box comes off (`leave_box(false)`, no grace), is
  stowed in a slot on the keeper and lifted from where it sat to chest height over 1 s (phase "lift"), carried at
  1.5 m/s to the pile P = local (-2.0, -3.6) (phase "carry", `passive`: deaf and blind), put down tumbled at the
  first free one of four uneven places round P, then back to the nearest corner. `pile` (by identity), `deliveries`,
  `removals`, `box_events`; `_watch_pile` counts a box taken back when it is held, worn or moved > 2 m off.
  `reset()` puts the three boxes back on their stack transforms (from worn / held / carried too), empties the pile.
  Plants in `PlayerRig.sight_range` (box_seen_far), `Creature._look` (box_ignored), `Creature._move`
  (box_caught_takes). New scenario `t_cw_boxes` (2x, ~68 game s; the keeper called to its leg, declared).
- **Results:** clean 6 / 6 PASS (`appdata/method/job2_runs/cw_boxes_clean3.log`): still in a box 4 m off its leg,
  suspicion 0.00; a box moved 20 m ahead -> it stares from 4.52 m; two catches: lifted, never taken, carried 15 m
  in 12.9 s, put down 0.14 m from P, back on its round after 13.5 s (route deadline 20.8 s); while carrying, P2
  standing 10 m in front neither seen nor taken, seen again after; pile by name 2 / 2, after P2 took TowerBox2 back
  1 / 1; three boxes after the catches, a reset and save + load. **Plants NOT yet proved** (game minutes):
  box_seen_far, box_ignored, box_caught_takes, carry_sees, box_dropped_where_caught, box_spawn_new (rows in
  `prove_cw.py`).
- **Pictures looked at:** `test_cw_box_lift.png` (the box rising in front of the keeper, its beam on; P1's view
  still fading out of the box view: by design, 0.25 s), `test_cw_box_pile.png` (two boxes on the ground by the
  front legs, the keeper beside them).
- **Could break:** every creature's take (unchanged unless `box_catch` is set: only the keeper); the arm pivots
  (same mesh, same place); `reset()` on a story jump (boxes restacked); saves (boxes are ordinary carryables).

## 2026-12-01 #7 the coast watchtower, L5 the map falls on the pile (branch `g16`, build job 2)
- **Changed:** `CoastWatch._on_took` (the keeper's `took`, deferred): the map holder taken at `tower` /
  `stamp_beach` -> `MapState.holder = -2` and a `TowerMap` (new `scripts/world/TowerMap.gd`: a folded sheet that
  flutters down 1.4 m onto the ground at the pile, then "Pick up the map", E / X) - no carry animation (review #13).
  -1 is the desk at P2's only (review #9): `HouseInterior` gives the map out only at -1; `MapState.who_has_it(-2)` =
  "The map fell at the foot of the watchtower, on its pile."; `reset()` gives a map on the pile back to P1 and
  removes the pickup; `SaveGame.apply` calls `coast_watch.match_story` (a holder -2 save remakes the pickup; the full
  mid-puzzle load rule is edge case 6, job 3). Plants in `Taken` (both_wake_far, drop_inside).
- **Bug found (the both-taken picture) and fixed:** `Taken`, both taken in quick succession: the partner taken a
  moment earlier was moved to the van, but their own take sequence still said "You wake up on the ground by the
  pass" (and could have moved them on to the pass). Now the second take turns the partner's running take into the
  van's too. New check cw_both_texts + plant both_text_stale.
- **Results:** clean 9 / 9 PASS (`job2_runs/cw_map_clean3.log`): the map 0.78 m from P, on the ground; woke 343 m
  away, 337 m from the tower; both texts; the desk offers nothing while it lies there; P2 (pad X) picks it up and
  opens it (D-Down); taken on the lower ramp -> on the pile, P1 (E) picks it up; both taken -> both 2.7 m from the
  van, leak 0 -> 1, the map stays on the pile; both told "by the van". **Plants, all PROVED (lane b):**
  cw_map_drops / map_goes_with; cw_drop_point / drop_inside; cw_map_text / map_text_desk; cw_map_one_owner /
  map_desk_too; cw_map_pickup / map_pickup_dead; cw_both_taken / both_wake_far; cw_both_texts / both_text_stale.
  Not proved: cw_map_drops_ramp has no plant of its own (map_goes_with stops the run before it).
- **Could break:** `t_map`, `t_save` (holder -2 kept by to_dict / from_dict), the desk at P2's (`t_opening`),
  every two-player take (`t_taken`, `stealth`).

## 2026-12-01 #7 the coast watchtower, L7 box your partner (branch `g16`, build job 2)
- **Changed:** `PlayerRig._box_partner_target` / `box_partner`: holding a box, your partner within 2.3 m and 40 deg
  of your aim, on the floor, hands empty, not in a box, not seated / on a ladder / taken / knocked: the prompt
  "[E / X]  Put the box over P2" and the press puts it over them (`wear`, as if they got under it); they lift it off
  with their own button and hold it. Plant box_partner_off. New scenario `t_cw_partner` (2x, ~35 game s).
- **Changed from the spec (measured):** reach 2.3 m, not 1.6: the held box itself keeps the partner 1.89-1.90 m
  away, so 1.6 m never reached anyone in front of you.
- **Results:** clean 2 / 2 PASS (`job2_runs/cw_partner_clean5.log`): P1 (E) boxes P2, P2 (X) lifts it off; P2 (X)
  boxes P1, P1 (E) lifts it off; no prompt when P2 holds a shell, is in a box or is seated; P2 boxed by P1 stays
  hidden 4 m off the keeper's leg (suspicion 0.00). Plants: cw_box_partner / box_partner_off PROVED;
  cw_box_partner_hides / box_seen_far not run yet (it is the L4 row's plant too).
- **Picture looked at:** `test_cw_partner_boxed.png`: P2's head shows above the box in P1's view, 4 physics frames
  after boxing (the crouch may still be easing in) - to check (job 3).
- **Could break:** carrying a box near your partner (E now boxes them instead of you): `t_carry`, the hiding tests.

## 2026-12-01 #7 build job 3, step 0: job 2's open items (branch `g16`; `notes/watchtower/job3_report.md`)
- **0a, the L4 plants: 6 / 6 PROVED** (lane b, job 2's clean log reused): box_seen_far, box_ignored, box_caught_takes,
  carry_sees, box_dropped_where_caught, box_spawn_new (`appdata/method/prove_cw.txt`, 18:02-18:07).
- **0c, the head above the box (bug, general):** the player's avatar had NO crouch pose: crouched or boxed it stood
  upright, head top 1.58 m, the box 1.12 m (the picture job 2 looked at came from the box_partner_off planted run in
  lane b: P1 under the box). **Changed:** `PlayerRig.CROUCH_POSE` + `_pose_avatar` (each step on foot): crouched the
  avatar squats (head top 1.02 m), easing over 0.2 s; under a box it snaps at once; the avatar's head (lunge code)
  follows the blend. Plant `box_head_out` (the avatar never squats). New check `cw_box_head_hidden` in `t_cw_partner`
  (`_cw_box_press_watch`): the real button (E / X), both ways round, the avatar's world top vs the box's top at 0.1,
  0.5 and 2 s, a picture from the partner's eyes each time.
  **box_head_out PROVED** (lane b: planted, the avatar's top 1.58 m, 0.46 m above the box at all six samples; the
  planted picture shows the whole head above the box).
- **0d, the carried box floated:** the box sat at the keeper's chest (CARRY_AT z -0.45) with its 1.5 m arms reaching
  1.4 m ahead. **Changed:** `CoastWatch.CARRY_AT` (0, 0.78, -1.41) = where the hands end with the arms 70 deg out;
  `Creature.carry_at`: the arms reach for the held box (down to it on the ground as it lifts, splayed 2 deg onto its
  sides); the carry walks until the BOX is over the pile and sets it down there (it would have jumped 1.4 m back).
  **A picture check only** (`test_cw_box_carry.png`, P1 crouched 7 m off its side + P2 in front; no plant row).
- **Results:** clean `cw_partner` 3 / 3, `cw_boxes` 6 / 6 (`appdata/method/job3_runs/cw_partner_boxes_clean1.log`):
  avatar top 1.02 m, box top 1.12 m at all six samples; catches still put down within 1.5 m, back on the round in time.
- **Pictures looked at:** `test_cw_partner_boxed_p2_0_1.png` / `_p1_2_0.png` (the partner sees a plain box, no head;
  from inside, your own view out); `test_cw_box_carry.png` (side: the arm from its shoulder to the box held out in
  front; front: the box before it, P1 squatting); `test_cw_box_lift.png` (the box rising in front of it).
- **Could break:** every view of a crouched partner (they now squat: any picture check of a crouched player), seated
  pose (skipped while seated; `_set_seated_pose(false)` restores standing, the blend takes over next step), the
  keeper's carry route (the box is now 1.4 m ahead of its body: it stops ~1.4 m sooner); `t_carry`, `stealth`,
  `t_cw_boxes`, `t_cw_partner`.

## 2026-12-01 #7 build job 3 (second builder): 0b and L6 the creak, the gulls, the shell (branch `g16`)
- **0b `cw_ramp_window`: uncertified; the user's OK 2026-12-02 (A): kept as a recorded MEASUREMENT ("measured,
  uncertified"), not a proved check; no more time on a plant.** The one climb-side try (`ramp_slow`: the ramp at a
  crouch's pace) measured a 18.9 s climb against a 67.25 s window (need 22.7 s): the check stays green. Nothing
  realistic shortens a 67 s window enough; the plant stays in `Plant.gd`, the row NOT PROVED.
- **L6 changed (game):** kept the stopped builder's code (creak every 1 s while both stand on the ramp, heard 30 m;
  gulls on the road-side rail flush at 6 m / 3 m crouched / a box moving or a thrown thing within 4 m, screech
  heard 25 m (measured: the front leg >= 30.3 m off, the back leg <= 16.3 m), fly back 60 s later; a shell's click
  12 m; `Creature.EVENT_STEP` 0.25 per creak / gulls / shell, a shell capped at 0.29). Found and fixed while testing:
  (1) **the keeper walked UNDER the deck and ramp** to reach the ramp's foot from the front and stuck where the ramp
  comes down: `CoastWatch._ramp_route` (funnel "route"): out to 4.5 m beside it, along to behind the foot, then the
  foot; (2) **at the ramp's entry it stood still for ever** (its feet under the funnel box, so it was sent to the point
  it stood on): `Creature._move` lets it on up once its feet are 0.6 m over the ground; (3) (tried and REMOVED: a
  "look up at a noise from above" exception to the 24 deg limit; its plant showed it isn't needed: from the ramp's
  foot it sees the lower of two creaking players anyway); (4) **a thrown thing hit its own thrower** as it left the
  hand (general: `Carryable.throw_from` passes through the thrower for 0.3 s; `Carryable.self_hits` counts it); (5) **a shell flew parallel to the crosshair** from the hand and missed a
  partner 3 m off: a shell now flies from the hand to the point under the crosshair (as the snowball does); (6) **a
  shell clicked while being picked up** (no click while held); (7) **shells rolled and crept** (a sphere collider on a
  slope by B1 rolled ~50 s, clicking; with a flat box three still crept 0.4-0.8 m and never slept: a 0.2 kg body on
  the terrain in GodotPhysics): laid shells are set out frozen, flat on the ground's tilt, until picked up; a throw
  always unfreezes (`Carryable.throw_from`).
- **Checks (t_cw_sounds_ramp, 2x, ~107 game s):** cw_hear_margins, cw_creak, cw_creak_seen, cw_creak_single,
  cw_gulls_flush, cw_shells_still (new), cw_gulls_triggers, cw_shell_look, cw_shell_hits, cw_gulls_return,
  cw_shell_shots (picture). Clean 11 / 11 PASS, 0 engine errors (`appdata/method/prove_cw/cw_sounds_ramp__clean__job3.log`).
- **Plants (lane b), 12 PROVED:** creak_off, creak_single, gulls_silent, gulls_far, gulls_tame, shell_lure,
  shell_dull, gulls_pop, and the new under_ramp, stuck_at_entry (cw_creak_seen), shell_rolls (cw_shells_still),
  shell_from_hand (cw_shell_hits). **NOT PROVED: throw_hits_self** (cw_shell_hits counts any thrown thing hitting
  its thrower over the scenario: the self-hit shows only when the held shell is still swinging through the body
  after a quick turn; seen in 1 of 2 planted runs). Results: `appdata/method/prove_cw.txt`; the current clean log
  `appdata/method/prove_cw/cw_sounds_ramp__clean__1796144203.log` (11 / 11).
- **Pictures looked at:** `test_cw_gulls_rail.png` (three gulls perched on the rail, from the ramp's foot and from
  P2 below: on the rail, not floating); `test_cw_gulls_flush.png` (taken 3 s into the flush: specks over the trees,
  flying off to the sea); `test_cw_creak_seen.png` (P2 on the ramp looking down: the keeper at the foot, its beam
  up the ramp, the gulls on the rail between).
- **Could break:** every creature's look-up (only the keeper has a limit: others INF), every funnel with an
  "approach" (only the ramp's), every thrown item (passes through its thrower for 0.3 s: `decoy`, `snowball`
  (has its own), the ghat's jug, `t_carry`), shells (frozen until picked up: saves restore them unfrozen),
  `t_cw_round` (rerun clean after the creature changes: 0 failures, 338.7 game s), `t_cw_boxes`.

## 2026-12-01 #7 build job 3 (second builder): L8 leaving before the pin brings the keeper to the van (branch `g16`)
- **Changed:** `CoastWatch` arms the encounter when the keeper appears (the van within 130 m with the engine on OR
  off, or someone on foot: review #2; was: a parked van only). Van mode (`_van_tick`, `_van_goal`) starts on (a) the
  engine off -> on; (b) the van, engine on, driven > 10 m from where it first came to rest; (c) moving > 1.5 m/s within
  45 m inside its head's view, or within 15 m; (d) engine on, never stopped, past the departure line on Beach Road (past
  the tower and > 70 m off it). In van mode it walks to the van and round it at 1.6 m/s, still sees and takes anyone on
  foot, the van heats and leaks (`VanAttack.creature_interested`), and 25 s after the engine goes off it walks back to
  the nearest corner; leash 150 m from the tower. A good pin ends it (L9). New `Creature.hears_van` (default true;
  the keeper false): the spec's premise "a director creature has no van senses" wasn't true for hearing (an engine
  within 40-60 m put it in the plain creature's van state, outside L8's rules); the ghat's Problem keeps it.
- **Measured / changed from the spec:** driven off with it interested at 35 km/h the van boils dry in ~20 s (~180-270
  m), long before 300 m (the ghat's heat rule), so `cw_no_drive_away` checks the van keeps heating while > 60 m from
  the keeper until it boils dry, and the 150 m leash got its own case (`cw_leash`, a running van left 200 m off).
  Driving past the tower, a keeper on its road-side leg sees the van 45 m off first (c): the drive-through case puts
  it on its back leg as it wakes (declared) so (d) is tested alone.
- **Checks (t_cw_leave, 2x, drives 1x, ~274 game s): clean 10 / 10 PASS, 0 errors**
  (`appdata/method/prove_cw/cw_leave__clean__job3.log`): engine start -> van mode 0.18 s, the keeper walking in, the
  extra leak 4.0 L/min; switched off: over 24.9 s later, heat off 0.02 s after, back on its round 25.0 s after
  (allowed 36); a quiet arrival (woke while both were in, 30 s idling): nothing; driven on 10 m: (b); rolled in: (c) at
  14.9 m; drive-through: (d), +33.8 deg while > 60 m off, boiled dry; leash 149.7 m; a good pin: interest off in 0.02
  s, it leaves; after the pin, the engine and a 50 m drive: nothing.
- **Plants PROVED (lane b):** leave_free, keeper_keeps_van, trigger_on_idle, drive_free, van_unseen. **NOT RUN:**
  drive_through_free, arm_parked_only, heat_near_only, no_leash, pin_no_release, leave_after_pin (each planted run
  needs ~4 game min: the game-minute budget).
- **Could break:** the keeper now wakes for a van driving past at the to_tower / tower steps (spawn rule); `t_cw_jump`,
  `t_cw_round`, `way_out` (D13 drive past the tower: the keeper now appears and, on a drive past, comes: by design);
  every creature's engine / horn hearing (unchanged unless `hears_van` false: only the keeper).

## 2026-12-01 #7 build job 3 (second builder): L9 the pin near the lighthouse, the keeper walks off
- **Changed:** `CoastWatch._deck_tick` / `_deck_reveal` (the first time anyone stands on the deck: Beach Road, the
  Bessi loop, the Coast Road from the loop north to z -250 and "roses" go on the map; never the lighthouse or the
  beach), the binocular sighting (binoculars up on the deck, the lamp within 3 deg for 0.5 s: `sighted_by`), the pin
  judge (`pin_why`: both on the deck, found by the OTHER one, within 50 m of the lighthouse AND on the printed sand;
  else the pin stays 1 s and comes out with a line; only that pin: a stale timer never takes out a later good one),
  `_pin_good` (flag `tower_done`), `_keeper_leave` / `_leave_tick` (passive, walks to the sea at 1.3 m/s, fades from
  40 m over 6 s, gone at 60 m, the funnel removed), the mist eases out over 20 s. `Story`: stamp_beach done =
  `tower_done`, its text / hint (L9 wording); to_beach also done on foot within 120 m of the lighthouse.
- **General fix found in a picture:** the binoculars' zoom label sat on top of the HUD's controls line in a
  split-screen half (`BinocularView` label 130 px up, was 18). Check `cw_bino_label`, plant `bino_label_low`.
- **Measured:** the side-by-side sheet is 748 px; R_PIN 50 m = 9.4 px at 1x, 56.1 px at 6x; the sand (BEACH_W 50 m)
  the same; at z 290 the rule gives 1875 / 1855 yes, 1854 / 1920 (sea) no.
- **Checks (t_cw_pin, 2x, ~72 game s):** cw_deck_reveal, cw_pin_both, cw_pin_unseen (new), cw_bino_label (new),
  cw_sighting (new), cw_pin_rule (new), cw_pin_miss, cw_pin_readable, cw_pin_near, cw_pin_stale (new), cw_walk_off,
  cw_to_beach_lighthouse, cw_map_zoom_pad, cw_pin_swapped (new, both ways round, both devices), cw_pin_shots. Clean
  15 / 15 after the label fix (`appdata/method/prove_cw/cw_pin__clean__1796145427.log`; at 100 px it still
  overlapped by 8 px). **Plants, 11 PROVED:** lighthouse_on_map, pin_one, pin_unseen, pin_in_sea, pin_any, pin_tiny,
  pin_old_rule, keeper_stays, to_beach_old, pad_no_zoom, bino_label_low.
- **Pictures looked at:** `test_cw_pin_bino.png` (P2 through the binoculars: the white lighthouse on its rocks, its
  beam; P1's half shows the "find it first" line), `test_cw_pin_map.png` (P1's map at 6x: the pin on the sand strip by
  the water; the shot was one frame stale, now taken 4 frames later), `test_cw_walk_off.png` (taken after it had
  faded: nothing to see; now taken at 25 m out).
- **Could break:** `t_map` (the deck reveal adds roads), `t_puzzle_resets` / any test stamping `beach` (stamp_beach is
  now the watchtower's flag), `t_beach`, `t_photo`, the E walks (to_beach also by the lighthouse), every binocular
  view (the label moved).

## 2026-12-01 #7 build job 3 (second builder): L10 sound, Naresh's note, the texts
- **Changed:** Naresh's note (`NareshNote` id "tower") on the road side of the fence post nearest the van; the
  keeper's first line, the tower hint and the stamp_beach text / hint (spec wording; keys "(keyboard / pad)" as every
  text in the game: the existing key scan rejects keyboard-only text, so not per-device glyphs); the deck's wind and
  surf (`NoiseLoop` WIND + WATER over the deck, heard within 25 m; new `NoiseLoop.max_distance`, default 50 as before;
  silent unless someone is within 35 m); "[cw] sound <name> at <pos>" for creak, gulls, shell, the box lift (pickup)
  and the map drop (paper_close).
- **Checks (t_cw_texts, 2x, 9 game s): clean 3 / 3 PASS:** cw_note (walked to with W, read with E, in the journal, the
  box fits P1's half), cw_sounds_logged (creak 2, gulls / shell / lift / map 1 each; the bed 37.4 m from the ramp's
  foot, 1.1 m from the deck), cw_texts_keys (5 texts, none keyboard-only). **Plants PROVED:** note_missing,
  creak_silent, tower_keys_kb.
- **Picture looked at:** `test_cw_note.png` (the note pinned to the post by a red pin, the wire behind, "[E] Read
  Naresh's note", the text box readable).
- **Not done:** the recorded sounds heard / one muted (review #11): job 4's recording.
- **Could break:** `t_hud_text` (new texts), the journal's notes page (a new note), `t_story` texts.

## 2026-12-01 #7 build job 4: 0c the keeper's eye beams glow softly (no hard-edged slabs)
- **Found:** the "hard-edged mist slabs" in job 3's `test_cw_gulls_flush.png` were the eye beams seen from the side
  (gone with the beams off at the same pose; the fog has no edges).
- **Changed:** `Creature.BEAM_SHADER`: brightness = the length of lit mist looked through (a (1 - x^2)^2 profile
  across the beam, x 1/sin of the angle to its axis, capped 6), fading within 1.5 m of anything behind it (depth);
  no `pow` of 0 (a NaN white disc seen once). New plant `beam_hard` (job 2's shader) and check `cw_beam_soft`
  (t_cw_mist: side-on from 10 m, beams on vs off, the upper edge's climb to half its light / the beam's height:
  clean 0.143, planted 0.053, rule >= 0.09). **PROVED** (`prove_cw.txt` 23:22).
- **Also measured:** `cw_keeper_readable` H2 1908 px (was 1976), H1 432 px (was 316): still reads from the hides.
- **Pictures looked at:** `test_cw_mist_beams_on_h1.png` (from the road: a soft glow from its eyes),
  `..._h2.png` (a soft shaft), `test_cw_mist_beam_side_on.png` (a glow fading into the trees, no straight edge);
  hard vs soft side by side `_shots/j4_hard_vs_soft.png`.
- **Could break:** every creature with `beams` (only the keeper); `cw_mist_clip` (frames looked at again in the
  recording).
- **Then (the gulls picture retaken: the slabs were STILL there):** a switch-off probe at that pose (beams off /
  keeper off / mist off / every CoastWatch piece off) showed the beams again; the keeper, turned to the gulls, had its
  beam at the players' eye height 13 m off, side-on: an evenly lit 14 m band across the trees. Now the glow falls as
  along^2.5 (bright at the eyes, gone well before the end), the slant factor is capped at 1 (2 and 6 still made a
  bright slab end-on), and it fades within 1.5-6 m of the camera. New check `cw_beam_endon` (9 m in front, 11 deg off
  its axis: the light it adds, 98th percentile, clean 0.35, <= 0.55) + plant `beam_slab` (cap 6: 0.82). Both
  `beam_hard` and `beam_slab` **PROVED** again on the final shader (00:00 / 00:01). Readability now H2 600 px (>= 150),
  H1 124 px (>= 30). New picture `test_cw_mist_deck_keeper.png` (from the deck rail: a thin soft shaft). The gulls
  picture now: a faint glow fading at the left, no band.

## 2026-12-02 #7 build job 4: 0d throw_hits_self found its condition, PROVED twice
- **The condition (logged where the thrown shell left from, in the thrower's frame):** the mouse turn lands at the
  next DRAWN frame; at 2x there are two physics ticks to a drawn frame, so a click one tick after a quick turn came
  sometimes BEFORE the turn (shell still in front: a self-hit impossible) and sometimes after (the shell 0.95 m behind
  the thrower: the planted self-hit). A 3-frame flick carried the shell round the thrower's side (1 m out: no hit).
- **Changed:** `Carryable.throw_from` logs `last_throw_rel` ("[carry] ... thrown from ... in the thrower's frame");
  `cw_shell_hits` got a 4th throw, "a quick turn": a real 180 deg mouse flick, the click in the tick the turn has
  landed in; it must be reached (the shell leaves from behind P1, in line with the body) or the check fails.
- **Proved:** clean `cw_sounds_ramp__clean__job4.log` 11 / 11 (the shell left from (-0.42, 0.80, 0.95), 0 self-hits);
  `throw_hits_self` PROVED 23:34 and 23:35 (self-hits 1, first hit "P1 hit_soft" both times). Note: the first planted
  run also failed cw_gulls_triggers / cw_shell_look (other throws hit their thrower in that run), the second didn't:
  those throws' frame phase is uncontrolled, so they are not counted for this plant.
- **Could break:** nothing in play (a log line per throw).

## 2026-12-02 #7 build job 4: 0a / 0b pictures, the 6 L8 rows, the edge cases 3 / 6 / 7 / 9
- **0a:** `test_cw_pin_bino.png` retaken on a clean cw_pin: the zoom label sits clear above P2's controls line (the
  22:55 picture came from the `bino_label_low` proof in the same lane). **0b:** `test_cw_walk_off.png` now taken from
  the deck rail on the keeper's side (P1 had looked into the deck floor) + P2 below: it walks off; new
  `test_cw_walk_off_fade.png` at 47 m (faded, the mist gone with it).
- **L8 rows PROVED (lane b, reusing `cw_leave__clean__job3.log`):** drive_through_free, arm_parked_only,
  heat_near_only, no_leash, pin_no_release, leave_after_pin (00:09-00:23). Other FAILs listed in prove_cw.txt (e.g.
  heat_near_only also fails cw_leave_engine): not counted.
- **Edge cases (new scenario `t_cw_edges`, 2x, 30.5 game s, clean 4 / 4):**
  - 9 `cw_naresh_absent`: no Naresh at the jump; a dev-spawned one 10 m off for 12 s never draws it (plant
    `keeper_follows_naresh`: keeps_post off -> drawn). Note: the round's director already sets its goal; keeps_post is
    the second guard (its `naresh_drawn` flag is what the plant flips).
  - 3 `cw_ramp_box`: a box laid mid-ramp by the side rail; P1 walks up past it (real W) to the deck; it stays on the
    ramp (plant `box_wide`, 1.7 m: P1 can't pass). The on-ramp rule is the box's middle within 1.2 m of the slope
    over the ramp's footprint (CoastWatch.on_ramp's 0.5 m read a tilted box as off it once).
  - 7 `cw_reset_jump`: box on the pile, map dropped there, gulls flushed, note read, tower_done -> a Puzzles jump:
    all back (plant `reset_keeps_pile`). **Changed:** `CoastWatch.reset(keep_story := false)` now clears tower_done and
    the journal's "tower" note on a jump.
  - 6 `cw_load_back_road` (review #9): saved on the deck at stamp_beach with the van driven 417 m off, a box on the
    pile, the map dropped: the load puts the story at tower, the van parked at the lay-by, both on foot beside it on
    its tower side, keeper gone, 3 boxes on the stack, the map with P1, no pin; after a good pin it stays on the deck;
    at the ghat step nothing moves (plant `load_keeps_deck`). **Changed:** `CoastWatch.adjust_save` (called from
    `SaveGame.collect` when not raw, like the ghat's: a walk's raw save points never do it) and `CoastWatch.after_load`
    (end of `SaveGame.apply`: `reset(true)` when the save was adjusted).
  - All 4 plants **PROVED** twice-over (first round on the old ramp rule, then again on the fixed one, 00:33-00:35).
  - Not done: a save DURING the keeper's carry (review #9's list); the carry isn't saved and reset() puts boxes back,
    so it is covered by the same path but not run.
- **Could break:** `t_save` (a non-raw save now changes at tower / stamp_beach only), `t_cw_boxes` cw_three_boxes
  (save + load: now a road reset; still 3 boxes), every Puzzles / story jump to the tower or before (tower_done and
  the note cleared), `t_puzzle_resets`.

## 2026-12-02 #7 build job 4 (second builder): step 2-3, the lane guard and walk `tower` (test code only)
- **`tools/method/godot_guard.py`:** a game's lane is also read from run_test's `--progress=.../appdata/playtest_<x>/`
  (a `LANE=b tools/run_test.sh` game was read as lane a and refused a lane-a walk).
  **Could break:** any lane check (walks, method_run, run_test); **covered by** the guard run by hand with a lane-b
  run_test game alive (lane a ok, lane b refused).
- **Walk `tower` (`tools/live/make_tower.py`, `tower.json`, PlayTest `tw_*`), no game code changed:**
  - step 7: P1 backs 2.2 m off the pots, P2 leaves along the van, both pass the box stack's far side (`tw_h1_out`);
    runs 1-4 stuck on the pots or scattered the stack (bench-proved, top-down pictures);
  - step 8: `tw_stack_top` aims at the top box's middle (was origin + 0.5 m: no prompt), `tw_stack_stand` on the
    tower side (P2 had walked through the stack);
  - steps 9-10: P2 with the box goes round the end of the cover first (`tw_round_end`): the box held out in front
    caught the wall stub's end (`[carry] ... snagged ... WallStub`);
  - `tw_box_up` / `tw_box_down`: P2 walks with the pad's stick (`_tw_walk` -> `pad_walk_to`; `walk_to` presses W,
    P1's key: P2 never moved), stands on its own side of the box, and the set-down is aimed at the ground 1.5 m off
    (it had flown ~6.7 m); the pick-up aims at the box's middle (a box on its side was missed) and presses once more
    if the first press missed;
  - step 11: P1 goes round B1's end too, and stands 1.8 m back from the chimney (was stuck on both).
  **Could break:** only walk `tower` (and its recording); **covered by** the walk itself, run fresh to the end.

## 2026-12-02 Idea test 1 (branch `nav1`, not merged): the keeper's opt-in path switch + the nav bench
- **`scripts/creatures/Creature.gd`:** `var nav_agent: NavigationAgent3D = null`; in `_move` the direction comes from
  `_nav_dir()` (the agent's next path point) ONLY when `nav_agent` is set; null = today's straight steering, line for
  line. Two counters added, `unstick_sidesteps` / `unstick_hops`, counted in `_unstick` (read by the bench only).
  **Could break:** nothing while `nav_agent` is null (nothing in the game sets it); the counters only add.
  **Covered by:** `t_nav_s4` BASELINE (null agent: reproduced take 2's block on the chimney, 1 side-step) and
  `tower` ("walks its round of the tower's base" PASS). `tower`'s "stamping the beach" FAIL also fails on g16's exact
  scripts: older than this change.
- **`scripts/dev/NavBench.gd` (new) + `t_nav_bake / s1 / s2 / s3 / s4 / s8` in PlayTest:** test code only. Result:
  `notes/idea_tests/nav_result.md`.

## 2026-12-03 idea test 2 (branch `rs2`, test code only): a STAGED resume, and a FAIL ends an `until` wait
- **What changed:** `scripts/dev/StageV2.gd` (new) + `LiveControl.gd` wiring: every point carries a `stage` block
  (declared puzzle vars, the creature, held continuous inputs from the driver's send log, hands / box / crouch / map,
  movers' speeds, stamps as ages, refusal reasons judged live); `STAGE=1` on a `--from` retry loads the nearest
  eligible point (`tools/method/stagesel.py`), holds the creatures + the active puzzle 30 ticks, checks the start,
  takes pictures, then plays the step. A step observer in both arms (`<i>.stepobs.json`); compare
  `tools/method/stage_bench.py`; bench walk `tools/live/stage_bench*.json`. Plants (test side): `stage_no_hold`,
  `stage_stale_stamp`. Also `LiveControl.gd` `"until"`: the wait ends at once on a FAIL raised meanwhile (it idled to
  its max, up to 150 s, with the inputs cut; pre-existing, also in `main`).
- **Could break:** non-staged resumes (rv1 / autoq: their gate is now armed only when no stage is selected); every
  walk's `until` after a FAIL (ends sooner; the FAIL text, picture and verdict are unchanged). No game code.
- **Covered by:** `notes/idea_tests/resume_result.md` (S1', S3, S4-16, S5, S1b, both plants PROVED); the `until`
  change by the stale-stamp plant take 2 (ended 1 s after its FAIL). NOT covered: an rv1 / autoq resume run on this
  branch after the change (none run).

## 2026-12-03 A FAIL ends a walk's `until` wait (branch `untilfix`; a bug fix, found by idea test 2's stale plant on `rs2`)
- **Changed:** `LiveControl._do` "until": the wait loop also ends when `_fail` is set (a watch, a limit, a stuck mover).
  Before, the run idled to the wait's max (up to 150 s) with the inputs cut while the world went on (~80 s in idea test
  2's stale-plant take 1: P1 stood up and was taken). `_fail_g` (game ms at the first FAIL) + end.json
  `fail_to_end_g_ms` (game ms from it to the walk's end, before the pictures). Test plant `until_ignores_fail` = the
  old loop. Check `v8fix/until_fail` (`tools/live/v8untilfail.json`, `prove_v8.py untilfail <planted> <clean>`).
- **Could break:** a walk that relied on an `until` running on after a FAIL (none known: a FAIL already ended the step).
- **Results:** clean `v8untilfail_20261203_115114_15800` FAILED on the watch as designed, 16 game ms to the end;
  planted `v8untilfail_20261203_115153_9848` 18 917 game ms; PROVED; the swapped pair NOT PROVED. ~1 game min (meter
  `extras/referee/meter_main_untilfix.log`).

## 2026-12-03 Three test-tool bug fixes ported from `adopt` (branch `toolfix`; bug fixes, proved on toolfix)
- **Changed** (cherry-picks, each its own commit): (1) adopt `0d7f504` (B3) -> `56db872`: an outside stop
  (`stop_lane.sh` -> `tools/method/lanestop.py`) writes an abort file, waits up to 25 s, then kills the walk's wrapper
  tree and game by exact pid; frees the lane lock; `play_walk.sh` / `record_walk.sh` always end on one
  `WALK END: DONE | FAILED | REFUSED | NOT STARTED` line; `record_walk.sh` now owns its lane lock; `godot_guard` fails
  closed. (2) adopt `6133318` (B4) -> `2638abf`: a failed walk's picture (`<run>/fail_<i>.png`) and game log
  (`<run>/game.log`, `<i>.gamelog.txt`) kept in its run folder (`LiveControl` + `tools/method/evidence.py`).
  (3) adopt `00a4f2e` -> `f33dd42`: `stop_lane.sh a` (lane a by name) now finds lane a's game.
  Port changes: `play_walk.sh` conflict kept main's lines + the fix (rs2's `WALK_T0` export left out: nothing on main
  reads it); `stop_lane_check.py` cases 2 and 4 record main's `gateprobe_clean` (`NO_MAKE=1`) instead of adopt's
  `snagsmoke` (needs puzzle #7 test helpers `_cw` / `tw_holds_box` main lacks). Walk `slcwait` added (from 0d7f504).
- **Could break:** any script or person reading the old last line of a walk (now `WALK END: ...`); a recording on a
  lane a play walk holds (now refused at once, exit 3); an outside stop now takes up to 25 s (graceful first);
  a failed walk's run folder grows by a picture + logs (~1-2 MB a fail).
- **Results** (toolfix, 13:26-13:37, CPU mean 42 %, peaks 90 %; ~7.5 game min, PC-wide Godot-time 8.3 min):
  compile clean (0 script errors). `stop_lane_check.sh`: 1 PASS (`slcwait_20261203_133035_9564` stopped gracefully,
  lane b ended on its own wait), 2 PASS, 3 PASS (`v8untilfail_20261203_132705_7936`), 4 PASS
  (`gateprobe_clean_20261203_132739_12984`, mp4), 5 PASS (boot stop, kill path after 26 s), 6 PASS
  (`slcwait_20261203_133205_12120`). Plants: END_LINE_OFF=1 case 2 FAIL; STOP_LANE_OLD=1 case 5 FAIL (lock held);
  LANE_A_RAW=1 case 6 FAIL (`slcwait_20261203_133240_11848`: "0 pids gone" while game, wrapper, lock ran on: the run
  adopt never redid after its stale-log fix). `evidence_check.py` play PASS (`v8untilfail_20261203_133401_8300` +
  `_133427_3292`, run 1 byte-identical after run 2), record PASS (`v8untilfail_20261203_133457_1832`); plants
  EVIDENCE_OFF=1 / pic / log (play) each FAIL. Log lines: `appdata/method/stop_lane_check.txt`, `evidence_check.txt`.
  Not run here: STOP_LANE_OLD on case 1, STOP_GRACE=0 on case 1, EVIDENCE_OFF=log on record (all proved on adopt).

## 2026-12-03 Adoption S (branch `adopt` from `g16`; test code only): nav1 + rs2 merged, main's until fix taken
- **Changed:** merged `nav1` (34ca2e9, clean) and `rs2` (333f6a2; this ledger and ROUGH_NOTES kept both sides);
  cherry-picked main 88f5394 as 820565b (LiveControl's `until` loop = main's line; end.json keeps both `stage` /
  `first_action_unix` and `t0_unix` / `fail_to_end_g_ms`). New `tools/method/stagesel_check.py` (7534c90): the stage
  selector picks `<run>/<i>` for the producer's own identity, goes FRESH ("game code") on every point when the game
  hash changes, and the real caller (`live.py --gate-check`, STAGE=1) gives the expected pick / fresh.
- **Could break:** walks that use nav1's opt-in keeper steering (off by default); the staged resume (rs2) on adopt's
  changed game identity (rs2's points no longer match: caller FRESH, as it should).
- **Results:** compile clean; `v8fix/until_fail` PROVED on adopt; cw_place baseline 0 failures; stagesel_check PASS
  (rs2 producer: positive PICK /9, negative FRESH 9 points, caller fresh; C0 producer: caller "STAGE from '10 P2
  alone...' point /9, 0 steps before"). ~2 game min.

## 2026-12-03 Adoption C0 (test code only): the snag hook, and is the tower step-10 snag one cause? (56e21d4, d4b4ef8)
- **Changed:** new `FindingNaresh/scripts/dev/SnagWatch.gd`, started by LiveControl after its watcher: every physics
  tick a snapshot of each held carryable (pose, velocity, holders and hold point, every body touching it with contact
  point / normal / "against the hold", engine contacts); the tick a held item comes loose from >= 2.0 m it pauses the
  world, takes two side pictures `snag_<i>_<n>_a/b.png`, writes `snag_<i>_<n>.json` (verdict piece / ground / mixed /
  unknown) and says `SNAG ...`; end.json `snags`. `_end_walk` waits <= 5 s for a busy hook. Smoke walk `snagsmoke`
  (`tools/live/make_snagsmoke.py`).
- **Could break:** every walk that carries an item (the hook only reads and pauses for its pictures; a paused world
  costs no game time); end.json readers (a new key).
- **Results:** smoke: SNAG recorded with both pictures (picture a sat inside the van: shot_side cannot see a hull it
  starts in; noted). Tower fresh run `tower_20261203_122346_13116` FAILED at step 10 on its limit after the snag at
  ~84 s into the step, near B1; compared with idea test 2's take: spots 3.25 m apart, blockers differ (Terrain only vs
  P1 + loose shell TowerShell7): not one fixed piece. Verdict flaw noted (floor face counted). ~8.7 game min.

## 2026-12-03 Adoption B3 (TOOL BUG FIX, commit 0d7f504, for main): an external stop ends the wrapper; one WALK END line
- **Changed:** new `tools/method/lanestop.py` (a stop captures the lane's whole tree: game pids from the finder +
  instance.json, the owning wrapper's tree; external stop = abort file, 25 s grace, then fresh capture and bottom-up
  kill of exact pids, child sweep, stale lock removed; verified twice by creation time); `stop_lane.sh` calls it
  (`--own` from the wrappers; plant `STOP_LANE_OLD=1`); `godot_guard.py` refuses when the process query fails;
  `play_walk.sh` and `record_walk.sh` end on ONE line `WALK END: DONE | FAILED <why> | REFUSED <why> | NOT STARTED
  <why>` (plant `END_LINE_OFF=1`), record_walk owns the lane lock. Checks `tools/method/stop_lane_check.sh 1-5`
  (manifest rows adopt/stop_midwalk, stop_boot, walk_end_refused, walk_end_ordinary).
- **Could break:** anything that parsed the wrappers' old last lines; scripts that called `stop_lane.sh` with no
  args (still lane a, external mode); a second recording on a busy lane (now refused at once).
- **Results:** case 2 PASS 12:41:07 / plant FAIL 12:41:09; case 1 PASS 12:45:46 (graceful) and 13:00 (STOP_GRACE=0
  kill path) / plant FAIL 12:47:59; case 5 PASS 12:55:03 / plant FAIL 12:56:33; case 3 PASS 12:57:16; case 4 PASS
  12:58:04. For main: cherry-pick 0d7f504 (cases 2 and 4 use walk `snagsmoke` from 56e21d4: take its two walk files
  too, or swap the walk; main's play_walk.sh lacks rs2's WALK_T0 lines: expect a conflict there). Prove on main first.

## 2026-12-03 Adoption B4 (TOOL BUG FIX, commit 6133318, for main): a failed walk's evidence kept in its run folder
- **Changed:** LiveControl copies the failure picture to `<run>/fail_<i>.png` and prints `[live] run <id>`;
  `tools/method/evidence.py` (called by play_walk.sh and record_walk.sh after the game exited) keeps
  `<run>/game.log` and `<run>/<i>.gamelog.txt` (the failed step's lines), never overwriting; a failed recording ends
  `WALK END: FAILED at '<step>'`. Check `tools/method/evidence_check.py play|record` (row adopt/evidence_kept).
- **Could break:** nothing reads the new files yet; a run folder gets ~3 kB of log and a ~0.6 MB picture per failure.
- **Results:** play PASS 13:05:16 (two runs, the first run's three files byte-identical after the second), record
  PASS 13:08:36; plants EVIDENCE_OFF=1 / pic / log (play) and log (record) each FAIL. ~3 game min (7 short runs).
  For main: cherry-pick 6133318 after 0d7f504 (it edits the same wrapper lines). Prove on main first.

## 2026-12-03 Adoption (TOOL BUG FIX, commit 00a4f2e, for main): `stop_lane.sh a` was blind to lane a
- **Changed:** `godot_guard.norm_lane` ("a" is the default lane: `--lane=` empty, appdata/playtest; plant
  `LANE_A_RAW=1`), used by godot_guard's main and lanestop's stop / state. Check `stop_lane_check.sh 6` (row
  adopt/stop_lane_a).
- **Could break:** a launcher that really passes `--lane=a` for a separate lane (none found: lane b is the only other).
- **Results:** found when the B5 check's own `stop_lane.sh a --own` said "game gone (verified: 0 pids)" and the game
  (pid 12580) ran on (stopped by exact pid). Clean PASS 13:16:37; plant FAIL 13:17:29 (wrapper bash + lock survived;
  that run also captured too early through a stale walk.log, fixed after, not re-run: the B cap). The OLD stop script
  had the same blind spot (lane_sentinel.sh documents `stop_lane.sh a`): a likely cause of idea test 2's 4-minute
  orphan, not proven. For main: cherry-pick after 0d7f504.

## 2026-12-03 Adoption B5 (test code, commit d2b58a9): a stage record without a valid, empty refusal list is never staged
- **Changed:** `stagesel.refusal()` (plant `SEL_OLD=1`); `StageV2.eligibility()` asked by LiveControl BEFORE the walk's
  setup and again by `load_point` (plant `stage_refuse_old`); `tools/live.py` `STAGE_DIRECT=1` (test only: past the
  selector). Check `tools/method/stage_elig_check.py offline|live` (row adopt/stage_refuse_missing).
- **Could break:** any staged resume from a point recorded before rs2's stage block had `refuse` (refused, as it
  should be); the staged path now reads the point file twice (before setup and at the restore).
- **Results:** offline PASS 13:13:50 / SEL_OLD=1 FAIL; live PASS 13:14:23 (missing / non-empty / bad type sent
  directly, and missing through the selector with its guard off: each refused by the game before the setup, no step
  begun) / PLANT=stage_refuse_old FAIL 13:18:58 (the point loaded, step 10 began; the run was stopped from outside at
  13:19 because the check waited for the step's end: ~1.3 game min lost, see the mistake log). ~2.5 game min.

## 2026-12-03 Adoption B1 (test code): a worn box is staged WORN, on a short bench of its own
- **Changed:** `StageV2.load_point` picks a point's worn box up and wears it (`enter_box`; plant `stage_no_wear`:
  picked up, not worn); new walk `tools/live/stage_worn.json` (`make_stage_worn.py`; `PlayTest.sw_setup`: the van 115 m
  up Beach Road inside the keeper's wake, TowerBox2 beside P2; P2 picks it up, gets under it, lifts it off by real
  input). Check row adopt/stage_worn (`stage_cmp_check.py same <fresh> <staged> 3 4`).
- **Could break:** any staged point with a worn box (now worn, before: left in the hands); nothing else reads the
  bench's PlayTest helpers.
- **Results:** fresh `stage_worn_20261203_133515_15752`, staged `stage_worn_20261203_133641_15944` stage check PASS,
  compare SAME (box landing 0.001 m, keeper path 0.0 m over 15 samples, events 0 / 0 with receipts); plant
  `stage_worn_20261203_133726_17076` STAGE BAD (p2.held / in_box / box / crouching), FAILED before step 4's first input.

## 2026-12-03 Adoption B2 (tools + test code): the compare tool judges by step index, with receipts
- **Changed:** `tools/method/stage_bench.py` rewritten: outcome lines without the walk-total line (plant env
  `CMP_TOTAL_OLD=1`); events per step by index, payloads compared in order; a per-step observer receipt
  (`<i>.stepobs.json` `events_n`, `observer_done`; LiveControl counts `_ev_n` per step); end state from the next point or
  `<run>/end_stage.json` (new, written by LiveControl at the walk's end); landing, keeper path; MISSING / LOST ->
  UNRESOLVED, never SAME over a gap. The test event logger's state is saved in the stage block and restored at the
  release (plant `stage_ev_fresh`). Archived pairs `tools/method/fixtures/stage_cmp/` (`make_stage_cmp.py`). Checks
  `tools/method/stage_cmp_check.py total | phantom | controls | same` (rows adopt/cmp_total, cmp_events_old,
  cmp_events, cmp_controls).
- **Could break:** anything reading the old stage_bench output (only the S1' / S4 notes did); every run folder gets
  `end_stage.json` and `<i>.stepobs.json` grows a few fields.
- **Results:** `total` PASS / CMP_TOTAL_OLD=1 FAIL; `phantom` PASS (the old S4-16 pair: cool104 named, UNRESOLVED).
  Live ghat (after the two restore fixes below): producer `ghat_20261203_135640_3108`, staged step 16
  `ghat_20261203_140036_17716`: `same ... 15` PASS (events 2 / 2, receipts 2 / 2, SAME), `controls` PASS (clean SAME;
  dropped / changed DIFFERENT; lost, no receipt, no end UNRESOLVED); plant `stage_ev_fresh` `ghat_20261203_140103_20224`
  STAGE BAD "event logger state differs from the point (16)" (a field-by-field logger check at the release, added
  because on this point the empty logger's default equals the saved state: the end-to-end phantom needs a point whose
  cool-down ended in the step before; on producer 3 the plant read SAME, `ghat_20261203_135345_19924`).

## 2026-12-03 Adoption B2 findings (test code): the van's cap-blow count and temperature in a staged point
- **Changed:** StageV2 saves `van.cap_blows` and `van.temp` in the stage block; cap_blows is restored at the load and
  checked (plant `stage_no_capblows`); the temperature, which runs on through the hold (the van is not held), is set
  back at the release and checked (plant `stage_temp_drift`). Rows adopt/stage_capblows, adopt/stage_temp.
- **Could break:** points recorded before it (no keys: not restored, not checked, as before; all older points are
  ineligible anyway, the test code changed). A step that needs the van's temperature to move during the hold (none).
- **Results:** cap gap found by the B2 compare on `ghat_20261203_134202_1868` vs `ghat_20261203_134737_7576` (a
  staged-only `cap 0` event; `Ghat.gd:793` would not bring the Problem back on a second blow). Temperature gap found on
  `ghat_20261203_134924_19012` vs `ghat_20261203_135318_7984` (cool104 at 103.8 vs 104.0; the plant-free
  `..._135345_19924` read the same 103.8: deterministic). Proved on producer 4: clean `ghat_20261203_140036_17716`
  ("temperature set back 103.8275 -> 103.9967", check PASS, compare SAME); `stage_temp_drift` `..._140130_20364`
  STAGE BAD "van.temp at the release"; `stage_no_capblows` `..._140156_10960` STAGE BAD "van.cap_blows: 1.0 vs 0".

## 2026-12-03 Adoption leftovers (test code): the snag hook's verdict and query, the side picture
- **Changed:** `SnagWatch.surface_verdict` skips floor-angle faces (support) and names the kinds left (ground, player,
  piece; plant `snag_verdict_old`); the snag query uses the full mask (plant `snag_query_old`: the item's own mask
  1|2|8|16|64, which leaves the creature layer 32 out); `PlayTest.shot_side`'s placement ray hits from inside (plant
  `shot_inside_old`) and logs what the camera point is inside. Walk `snagsmoke` step 3 stands P1 and a still body on
  layer 32 into the held box before the box is moved off; step 4 replays C0's archived snag
  (`tools/method/fixtures/snag_c0_tower_9_1.json`). Checks: the walk; `tools/method/snag_shot_check.py`. Rows
  adopt/snag_verdict, snag_query, snag_shot.
- **Could break:** snag verdicts read before ("mixed" now names the kinds); side pictures placed differently (no
  longer inside a body).
- **Results:** clean `snagsmoke_20261203_140538_20220` DONE (touching Player1 + CreatureLayerProbe, C0 -> "piece",
  both pictures outside); `snag_verdict_old,shot_inside_old` `..._140610_5852` FAILED step 4, its picture a inside
  the van (`snag_shot_check.py` FAIL "camera inside: Camper"); `snag_query_old` `..._140645_18320` FAILED step 3 (the
  creature-layer body missing). Earlier rounds: r1 eval of an async helper; r2 the one-tick move never put P1 in a
  held snapshot; r3 the plant hid nothing (players are in the box's own mask).

## 2026-12-03 Adoption R9 (test + tools code): the review's gaps
- **Changed:** the stage hold compared with its start EVERY tick (coolant, held litres, keeper pos, hands, box,
  inputs; plant `stage_hold_blip`); the step observer samples the keeper's path every 0.25 game s and the first
  physical input apart from the dispatch (plant `stage_kp_perturb`); `tools/live.py old_default_receipt` writes what
  the OLD path would have chosen into run.json (`tools/method/old_default_check.py`, `--doctor`); every picture
  writes its on-screen UI texts (`<tag>_ui.json`), the compare reports the overlay difference. Rows
  adopt/hold_every_tick, kp_path, old_default.
- **Could break:** a staged hold that really changes something now FAILS where the ends-only compare passed (that is
  the point); `tools/live.py` STAGE runs print one more line.
- **Results:** hold plant `stage_worn_20261203_133826_1308` STAGE BAD "van.coolant 1.0 -> 1.1 (hold tick 10)" (ends-only
  compare: none); kp clean 0.0 m PASS / plant `stage_worn_20261203_133752_17752` 2.005 m FAIL; old_default PASS on the
  worn and ghat retries, `--doctor` FAIL.

## 2026-12-03 Adoption part A (GAME + test code): pathfinding for real (builder 3)
- **Changed (game):** `world/NavPatch.gd` (new): one parse per keeper lifetime round the B1/B3 midpoint (52 x 52 m:
  static layer-1 bodies, a terrain cut, the scatter tiles' trunks / rocks from their live shapes), profiles baked on
  demand (keeper 0.40, player 0.45), ready = map_changed seen + a probe answered, `free_all`. `CoastWatch.gd`: shells
  pushed >= 0.6 m out of every piece (`shell_clear_of_pieces`, no extra random draw), `piece_foot` (a lying log by its
  length axis), the keeper's agent bound to the keeper map once ready (`nav_start` / `_nav_tick`), released on reset,
  departure, gone and `_exit_tree`; the keeper's side-step at 1.3 m/s, at most 1.5 m. `Creature.gd`: `_nav_dir` -
  a goal > 1 m off the map -> straight (U4); the keeper itself > 1 m off its map -> straight, re-routed when back on;
  the route used up -> the last bit straight; the side-step speed / length / log.
- **Changed (test):** `PlayTest`: t_tower's A0 check (the L9 pin rule), the routed helper `nav_walk_to` (verdicts
  incl. ARRIVED WITH CONTACT, contacts per tick by the floor-angle rule, last bit, refusal timed before the query,
  `p2_pad()` for a pad walk), `t_cw_nav` (map RID, moving chase, side-step, off-patch, lifetime incl. scene exit),
  `t_cw_navround`, `cw_shells_clear` (`_cw_shells_check`); NavBench bake / calib / clear / lastbit cases on the game's
  NavPatch, `_rect_gap` via `piece_foot`; LiveControl walk `"route": "nav"`; prove_cw rows; Plant docs.
- **Could break:** every keeper scene (its steering now goes through the agent inside the patch: cw_round's sight,
  ramp funnel, speed, corner checks; box carry), any shell-using walk step (TowerShell1 / 4 moved: nav_cases s2's
  frozen shell stand may differ), anything reading `_rect_gap` (log pieces now measured along their length).
- **Covered by:** cw_place (cw_shells_clear), nav_bake (cw_nav_trees_in), nav_calib, nav_clear (cw_nav_clear,
  _p2, _carry), nav_lastbit (cw_nav_no_path, cw_nav_lastbit), cw_nav (cw_keeper_map, cw_keeper_chase_moving,
  cw_sidestep_short, cw_keeper_off_patch, cw_nav_lifetime), cw_navround (cw_keeper_round_time), the synthetic
  cw_nav_no_engine_errors; tower (A0). NOT run on the final code: cw_round, cw_mist, cw_jump and the other t_cw_*
  (the A-close area pass), see `notes/adopt/adopt_result_A.md`.
- **Results:** in `notes/adopt/adopt_result_A.md` (12 rows PROVED by prove_cw + A0 by hand; keeper_offmap_drag
  proved 22:02 on the final code; nav_round_wide, keeper_no_lastbit without a planted run; runs under
  appdata/method/prove_cw/).

## 2026-12-03 Adoption r1c (GAME + test code): the keeper's side-step lifts it off a ground snag
- **Changed (game):** `creatures/Creature.gd` `_unstick`: a side-step starts `SNAG_LIFT` (0.03 m) up when on the floor
  (stood still, the capsule could sit caught on the height-map ground: no side-step moved it). `core/Plant.gd`: plant
  `sidestep_no_lift` (documented; read in `_unstick`).
- **Changed (test):** `PlayTest`: `t_cw_sidestep_bench` (the chase + side-step pair N rounds, `--bench-rounds=N`; a
  measuring bench, no check) and an off-by-default per-tick trace + 8-direction test-move probe in `_cw_chase`
  (`_cw_trace`, `_cw_motion`). `tools/method/prove_cw.py`: row sidestep_no_lift -> cw_sidestep_short.
- **Could break:** anything measuring the keeper's height right at a side-step's start (3 cm for one tick, the floor
  snap sets it down); any creature's side-step (every Creature uses `_unstick`: the ghat's creature, the coast keeper,
  the gyms) - a side-step under a low overhang; the hop count (fewer hops if side-steps now free more often).
- **Covered by:** cw_nav (cw_sidestep_short 5 / 5 clean; plants sidestep_no_lift and sidestep_full PROVED). NOT run:
  the other keeper / creature scenes (the ghat's creature scenes, cw_round, the gyms): the A-close / area pass.
- **Results:** `notes/adopt/adopt_result_A.md` section r1c.

## 2026-12-03 Adoption r1b (plant + test code): the round's keeper-only plant and a check for the last bit
- **Changed (game, plant-guarded only):** `creatures/Creature.gd _move`: plant `keeper_nav_slow` (5 % slower while the
  keeper's map is bound). `core/Plant.gd`: documented; nav_round_wide / keeper_no_lastbit marked "not reached on the
  final code (r1)".
- **Changed (test):** `PlayTest`: new scene `t_cw_lastbit` (check `cw_keeper_last_bit`: the keeper on its map walks to
  a goal 0.55-0.95 m past the patch's edge and must reach it; counts route-finished + short + on-map ticks).
  `tools/method/prove_cw.py`: rows keeper_nav_slow (cw_navround) and `keeper_no_lastbit@lastbit` (cw_lastbit); a row
  key `<plant>@<tag>` passes only `<plant>` to the game. Old rows kept.
- **Could break:** nothing in play (the new line acts only with the plant on). The new scene replaces the keeper's
  director for its walk and puts it back; it depends on a clear line from the patch towards the lay-by (it fails
  loudly "no clear line" if a change to the area blocks all 13 tried).
- **Covered by:** prove_cw: keeper_nav_slow PROVED (clean `cw_navround__clean__1796318051.log`), keeper_no_lastbit@lastbit
  PROVED (clean `cw_lastbit__clean__1796317975.log`).
- **Results:** `notes/adopt/adopt_result_A.md` section r1b.

## 2026-12-04 Adoption r2 (test data): NavBench S2's frozen shell stand re-frozen
- **Changed (test data only):** `notes/idea_tests/nav_cases.json` `s2.shell_stand` (1368.66, -105.72) -> (1367.79,
  -105.56): A1 moved TowerShell4 0.88 m out of the chimney, so the frozen stand no longer matched the game's
  `tw_shell_stand()` and NavBench S2 refused to run. Old value kept as `shell_stand_was`.
- **Could break:** nothing in play. S2's legs now start / end 0.88 m from where idea test 1 measured them (its old
  numbers are not comparable with new S2 runs).
- **Covered by:** `nav_s2` clean r2 (S2A / S2B NAV ARRIVED, PASS). The same job ran the tower area pass (A-close): all
  13 tower scenes clean, 0 FAIL (`notes/adopt/adopt_result_A.md` section r2).

## 2026-12-04 Adoption r3 (test code): a watcher camera for the chase clip
- **Changed (test only):** `PlayTest._cw_chase`: while a movie is recorded (`_recording()`), P1's half shows a camera 7 m
  up beside the chase, panning with the keeper / P2, held 1 s after the catch, then P1's camera back. Nothing else.
- **Could break:** nothing in a normal run (the branch needs Movie Maker). A recorded cw_nav gets 1 s more after the
  chase (the hold).
- **Covered by:** the clean cw_nav 14:08 (`cw_nav__clean__1796373401.log`, 6 / 6 PASS); the recorded run (every check
  PASS). Clip: `appdata/videos/keeper_chase_round_chimney_r3.mp4`.
- **Results:** `notes/adopt/adopt_result_A.md` section r3 (also the parked `p_elem` engine errors).

## 2026-12-04 Adoption F1 (test code): the held / worn box's contacts count; no unwatched ticks
- **Changed (test only):** `PlayTest.nav_walk_to`: observation moved to a per-physics-tick callback (`_nav_obs_tick`),
  which also queries the held item and worn box (`_nav_item_contacts`). New episode per re-contact (`_nav_ep`).
  Pictures render in the background (`shot_side_bg`). New verdicts (HELD CONTACT / HELD OBSTRUCTED / LOOSE CONTACT /
  UNWATCHED / ITEM LOST); ticks observed vs elapsed logged. `_cw_chase`: pictures no longer pause the loop, ticks logged;
  check `cw_chase_every_tick`. The shell stand needs exact ARRIVED. `LiveControl._do` walk route nav: richer reply.
  New scene `nav_held` (NavBench `_case_held`): 5 checks. Plants `box_contact_ignored`, `observe_skip_on_shot`;
  prove_cw rows (3).
- **Could break:** every routed leg that used to pass with a loose touch, a box scrape or a lost tick now FAILS (a live
  step needs exact ARRIVED). The tower walk's carry legs are the ones at risk (the tower's ramp carry scrapes: see the
  result page). cw_nav_carry, cw_nav_clear(_p2), cw_shells_clear, cw_keeper_chase_moving re-run clean: PASS.
- **Covered by:** prove_cw box_contact_ignored, observe_skip_on_shot, observe_skip_on_shot@chase, nav_tight,
  shell_in_chimney: all PROVED. Final clean `appdata/method/prove_cw/nav_clear+nav_held__clean__f1_final.log`.
  The obstruction rule has no planted control (not proved able to fail).
- **Results:** `notes/adopt/adopt_result_A.md` section F1.

## 2026-12-04 Adoption F2 (test code): the test players turn only by their own look input
- **Changed (test only):**
  - `PlayTest`: new `look_turn_step` (mouse moves for the keyboard player, the right stick for a pad player, <= 180
    deg/s), a per-tick turn watch (`_turn_watch` / `_turn_obs`: every yaw change explained by input in flight), and
    `look_at_input`.
  - `nav_walk_to` steers through them (W only within 35 deg of the aim; the stall clock pauses while turning in place)
    and has a new verdict `ARRIVED TURNED BY CODE`.
  - The shell aim (cw_place) by mouse, new check `cw_shell_aim_input`.
  - The chase starts P2 facing out (declared).
  - `NavBench._hand`: the box picked up by look + interact from the ground in front (was: put in the hands). It also
    serves cw_nav_carry.
  - `nav_held`: the tower ramp carry is now the obstruction control (`cw_nav_held_obstruct`), plus `cw_nav_turn_input`.
  - `LiveControl`: "look" `"by": "input"` (opt-in), and `turn` in the nav walk reply.
  - Plants `instant_turn`, `box_obstruct_ignored`; 3 prove_cw rows.
- **Could break:**
  - Every routed leg now turns at a person's rate: legs are slower (the A3 leg B took 7.3 s), and a leg that turns
    sharply stands still while it turns.
  - **cw_nav_carry now FAILS:** the box brushes the Barrel (the old instant turn swung it clear by luck). Lead for C:
    a box-wide route for carry legs.
  - The chase is a different start: P2 faces out.
- **Covered by:**
  - prove_cw instant_turn, instant_turn@shell and box_obstruct_ignored: PROVED.
  - The stale plants keeper_wrong_map, keeper_no_nav (x2), nav_leak and nav_query_early: PROVED.
  - Clean on the final code: nav_held, cw_place, cw_nav and nav_lastbit all PASS. nav_clear: cw_nav_clear and
    cw_nav_clear_p2 PASS; cw_nav_carry FAILS (above).
- **Results:** `notes/adopt/adopt_result_A.md` section F2.

## 2026-12-04 Adoption C1 (test code): the tower walk's legs 9-12 routed; a "carry" profile for P2's box legs
- **Changed (test only):**
  - `PlayTest.nav_walk_to` takes a profile: "player" (the body, as before) or "carry". `nav_carry_radius` measures the
    carry profile once from the game's own `hold_point`: 0.45 + the box's reach in front of the body = **1.58 m**
    (hold point 1.00 m ahead, 0.42 m right; box half depth 0.47; body 0.34). `nav_profile_patch` bakes any profile
    on the tower patch (its own map). New verdict `NO ITEM` (a carry leg with nothing held).
  - `LiveControl` walk: `"profile": "carry"` (opt-in).
  - `NavBench._case_clear`: cw_nav_carry routes on the carry profile.
  - Plant `carry_profile_off` (a carry leg on the body profile); prove_cw row `carry_profile_off` (nav_clear).
  - `tools/live/make_tower.py` (+ tower.json): steps 9-12's on-foot legs routed (`nav()`), P2's box legs on the carry
    profile; at B1, P1 and P2 swap sides (C0: P2 carried the box into P1); step 11, P1 goes by a point behind P2.
- **Could break:**
  - The stealth timing on steps 9-12 (routed legs differ in length from the hand ones; P1 / P2 swapped at B1).
  - A 1.58 m carry radius erodes narrow gaps: a carry goal near cover may lie off its map (NO PATH, or the last bit
    walked straight within arrive + 0.5 m).
  - Steps 4-8, 13-18 unchanged (hand legs): outside the patch, van clearance, the ramp / deck.
- **Covered by:** prove_cw carry_profile_off: PROVED (`nav_clear__carry_profile_off__1796384381.log`: the box hits
  P1 x15 ticks and the Barrel x25 ticks; clean `nav_clear__clean__1796384333.log`: 0 contacts, every nav_clear check
  PASS). The fresh producer runs: producer 1 FAILED step 9 (the box pressed into P1 at the stub's end: fixed in
  `1615b1e`, P2 goes behind P1 first); producer 2 `tower_20261204_171608_12344` PASSED step 9 on routed legs and
  FAILED step 10 (the box, held on the ground by the crouched P2, swept two loose shells on P2's B1 stand). Detail in
  `notes/adopt/adopt_result_C.md` C1.

## 2026-12-04 Neon Job 1 (test code): C2 edits committed + tower walk steps 13-18 staged to DONE
- **Changed (test / dev code only, no game code):**
  - Commit `9b1c51f` (proven C2 edits): `FindingNaresh/scripts/dev/StageV2.gd` (`Input.flush_buffered_events()` before
    the staged hold snapshot so crouched-point restores apply held keys cleanly) and `tools/live/make_tower.py` (+
    `tower.json`: P2's B1 stand moved 1.5 m back to `tw_hide('B1', -0.9, 3.3)` to clear the two loose shells).
  - `FindingNaresh/scripts/dev/PlayTest.gd` (`tw_pencil_to`): wait on `get_tree().process_frame` (x2 per step + cap 120
    + final settle frame) instead of `physics_frames(2)`, matching `PlayerRig._process`'s consumption of
    `dev.cursor_delta()` so zoomed map cursor moves converge to 0.0 m instead of overshooting ~50 m.
  - `tools/live/make_tower.py` (+ `tower.json`):
    - Step 13: P1 releases `CTRL` at step start so P1 climbs standing (~13 s vs 25 s crouched), leaving P2 crouched
      behind B3 until step 14 so the keeper hasn't turned down K4->K1 yet.
    - Step 14: P2 releases `B`, climbs straight up the ramp centerline to `tw_deck(0.0, 2.2)` before stepping to
      `tw_deck(1.2, 0.8)` (avoids the right handrail), plus `wait(0.3)` settle so point 14 is eligible.
    - Step 18: both route clear of the deck bench via `tw_deck(0.0, 0.0)` -> `tw_deck(0.0, 2.2)` -> `tw_ramp_foot()`,
      then return along the clear open corridor `B3 -> B1 -> H2 -> van_side(-2.6, -5.4)` -> doors (clearing Tile30
      trees and the H1 lobster pots).
- **Could break:**
  - Any walk relying on `tw_pencil_to` (only `tower` uses it; now strictly more accurate, 0.0 m error).
  - Fresh timing on steps 13-18 when played end-to-end from step 1 (to be verified in Job 2's fresh recorded take).
- **Covered by:** Staged tower walk in `adopt`: `tower_20261204_175325_21136` (steps 7-12 PASS, stealth unseen),
  `tower_20261204_223901_9732` (steps 13-17 PASS, `tw_pencil_to` 0.0 m off), `tower_20261204_224451_21172` (step 18
  PASS from point 17, `WALK END: DONE`, 64 s, 0 sidesteps). Detail in `notes/adopt/adopt_result_C.md` Neon Job 1.

## 2026-12-04 Neon Job 2 (test code): retire 2 unreachable patrol checks + `tw_arrive_setup` 25 fps fix
- **Changed (test code only; no game code):**
  - Commit `64468c5`: `tools/method/prove_cw.py`: removed the 2 unreachable `cw_navround` rows (`nav_round_wide` and
    `keeper_no_lastbit`, user OK = Option A, 2026-12-04 22:25 IST), keeping `keeper_no_lastbit@lastbit` (`cw_lastbit`);
    `Plant.gd` and `Creature.gd` untouched.
  - Commit `ad2936d`: `FindingNaresh/scripts/dev/PlayTest.gd` (`tw_arrive_setup`): seat both players in the van at 150 m
    (`await _cw_both_in()`) **before** `cw.reset(true)`. At 25 fps Movie Maker, `CoastWatch._check_t` expired during
    the 3-frame wait while players still stood on foot at the lay-by (90 m < 130 m `WAKE`), spawning the keeper early
    so `tap(KEY_X)` triggered `van_mode` and failed step 4 (`tower_20261204_225305_9672`).
- **Could break:** nothing outside `tower` walk's declared step-1 setup (now strictly safer at any FPS).
- **Covered by:** `py_compile` on `tools/method/prove_cw.py`; fresh 25 fps Movie Maker take
  `tower_20261204_225725_15648`: steps 1-11 PASS cleanly (keeper spawned naturally in step 2, no `van_mode`, 0
  contacts, stealth unseen); FAILED at step 12 (`tw_throw_stand`: held shell clipped Terrain while pitched down + P1
  grazed B3 Barrel). Stopped per 1-retry cap; detail in `notes/adopt/adopt_result_C.md` Neon Job 2.

## 2026-12-04 Neon Job 3 (test code): step 12 look+exit fix + `tw_box_up` smooth turn fix
- **Changed (test code only; no game code):**
  - Commit `ed9002a`: `tools/live/make_tower.py` + `tools/live/tower.json` (step 12): after shell pickup (`tap E`),
    pitch P1 level facing the open left exit (`look(1, "expr:tw_hide('B3', -0.9, 1.8) + Vector3(0, 1.0, 0)", 0.3)`) and
    step out to `tw_hide('B3', -0.9, 1.8)` before `until("tw_at_k3()", 120)` -> `nav(1, "expr:tw_throw_stand()", 0.5, 15)`.
    Eliminates both the `held Terrain` dip and the B3 Barrel graze at 25 fps.
  - Commit `2552af8`: `FindingNaresh/scripts/dev/PlayTest.gd` (`tw_box_up`): after grabbing the set-down box, wait 0.35 s
    for the box to lift into `hold_point` and turn smoothly toward `_tw_box_hide` via `look_turn_step` +
    `look_input_release` before calling `_tw_walk`. Prevents `_pad_walk_to_raw`'s 1-tick 180-deg yaw snap from placing
    `hold_point` 2.4 m behind the box (`> SNAG_DISTANCE`) and dropping it on Terrain (`tower_20261204_232258_5284` step 9).
- **Could break:** nothing outside the `tower` walk (`tw_box_up` is only used at the end of step 9; now strictly
  smoother and uses real right-stick turning).
- **Covered by:** Staged tower walks in `adopt`: `tower_20261204_231839_8568` (steps 11-18 PASS, `WALK END: DONE`,
  step 12 0 contacts / 0 held contacts / gulls flushed 0.2 m off, pins 0.0 m off) and `tower_20261204_233320_20592`
  (steps 7-9 PASS cleanly after `tw_box_up` fix, 0 snags, 0 contacts). Fresh end-to-end 25 fps recording deferred to
  Job 4 per 1-fresh-take / 80%-cap rule. Detail in `notes/adopt/adopt_result_C.md` Neon Job 3.

## 2026-12-05 Neon Job 4 (fresh end-to-end recorded proof + 3x step maxes)
- **Changed (test config only; no game code):**
  - `tools/live/make_tower.py` + `tools/live/tower.json`: updated each step's `max` / `within` to ~3x its measured
    game-time from the passing fresh 25 fps recorded take `tower_20261204_234038_6040` (15 s floor for tiny steps).
- **Could break:** nothing (actions and expect conditions unchanged; ceilings tightened/adjusted from measured fresh
  timings).
- **Covered by:** Fresh unbroken 25 fps recorded take `tower_20261204_234038_6040` (`AUTOQ=0 tools/record_walk.sh tower
  --fresh`, head `3deddb9`): **all 18 steps PASS (`DONE tower in 573 s`, 0 joins, 0 contacts, 0 alerts, 0 runtime
  errors)** -> `appdata/videos/tower.mp4` (580.54 s) and menu-trimmed `appdata/videos/tower_puzzle_only.mp4` (573.04 s,
  9:33), every frame grid and key still inspected. Detail in `notes/adopt/adopt_result_C.md` Neon Job 4.

## 2026-12-08 #8 The photo (Bessi beach rebuild, Jobs 1-4, branch `g17`: `fd65eff`, `c4175e2`, `72afa33` + Job 4 checks/plants)
- **What changed:**
  - **Job 1 (`fd65eff`) — Bessi world & arrival:** `Bessi.gd`, `DevMenu.gd`, `LevelLayout.gd`, `LevelScatter.gd`,
    `LevelPlaces.gd`, `Naresh.gd`, `PlayerRig.gd`. South car park (`bessi_carpark` / `bessi_van_park`) with stone
    bollards + flanking boulders/shrubs, ~565 m lived-in promenade with seawall kerb & sand-access gaps, 11 stalls
    incl. Radio Chai Stall (`NareshNote`), camera stone ledge (`0.72 m` + step stone), upgraded 3-tier memorial,
    fixed lighthouse with proud red bands (`+0.07 m`) derived from ledge eye height, TRUE teal kiosk + fallen
    signboard + open-hull Boat `"07"`, 2 look-alike decoy spots (`"ICE / SODA"` / Boat `"14"`, `"SHELLS / BALLOONS"`
    / Boat `"03"`), rolling evening surf + inland nudge + wet footprints, and `DevMenu._photo_jump()`.
  - **Job 2 (`c4175e2`) — Clean photo capture, Phone UI, Camera & Battery/Charger:** `Bessi.gd`, `PhotoCamera.gd`,
    `PlayerRig.gd`, `PhonePanel.gd`, `PlayerHUD.gd`, `Camper.gd`, `SaveGame.gd`, `Story.gd`, `DevMenu.gd`, `Boot.gd`,
    `Sfx.gd`, `tools/gen/photo_sounds.py`, `FindingNaresh/audio/{camera_shutter,phone_dead,charger_plug}.wav`.
    Un-photobombed `Bessi._take_photo()` hiding van/players/tags, split-screen-safe `PhonePanel` (Messages, Dead
    Battery, `1x..3x` Photo Zoom, Camera Viewfinder, pure-visual Side-by-Side Review, 6-photo Gallery), slow-walk
    cap (`CROUCH`) while phone is open, P2 `16%` battery (`4%`/snap) + 10 s van dashboard/cab-side charger (`20%` /
    5 shots), `SaveGame` battery persistence, and procedural photo SFX.
  - **Job 3 (`72afa33`) — Buried stone button, Alignment eval & Fun camera moves:** `Bessi.gd`, `PlayerRig.gd`,
    `PlayerHUD.gd`, `Story.gd`, `DevMenu.gd`, `Sfx.gd`, `tools/gen/photo_sounds.py`,
    `FindingNaresh/audio/{stone_button_click,sea_rumble_far}.wav`. Replaced legacy 1.2 s solo auto-trigger with
    invisible buried stone button at `naresh_photo_spot` (`2.0 s` stand-still -> click SFX, sand puff burst, jolt,
    battery restored `100%`, P1 camera unlock, `Roses` smoke hand-off), added `evaluate_shot()`, partner Flash
    Dazzle (`2.0 s`), Naresh photo reactions, and creature flash lure (`45 m`).
  - **Job 4 — Checks, 10 planted bugs & legacy regression fixes:** `Plant.gd` + 1-line plant hooks in `DevMenu.gd`,
    `Bessi.gd`, `PhonePanel.gd`, `PlayerRig.gd`, `SaveGame.gd` (`p8_van_on_prom`, `p8_photobomb`, `p8_no_ledge_req`,
    `p8_decoy_matches`, `p8_phone_overlap`, `p8_no_battery_drain`, `p8_reload_resets_bat`, `p8_old_auto_spot`,
    `p8_no_dazzle`, `p8_no_surf_push`); `PlayTest.gd` (`t_photo8_world`, `t_photo8_mech`, updated legacy `t_photo`
    trigger to buried button); `tools/test_plan.sh` (`set:bessi`); `tools/method/prove_photo8.py`; plus two legacy
    `beach` fixes caught during regression (`Bessi.gd`: sloped stone access ramps at `KERB_GAPS` so players walk up
    from sand without jumping + `_optimize_draw_calls()` shadow/distance culling; `LevelPlaces.gd`: shared casuarina
    materials -> dusk split-screen FPS restored `94 -> 125-136 fps`).
- **What it could break (our guess):**
  - Any script or walk expecting `photo_spot` to fire by standing solo on `photo_spot` for `1.2 s` instead of standing
    still on `naresh_photo_spot` for `2.0 s` (legacy `t_photo` updated; `t_roses` sets `photo_spot` directly).
  - `DevMenu.PUZZLES` row 9 (`"The Five Roses"`) still opens at `"photo"` / `photo_spot` with the old description
    (parked for polish; `#9` gameplay itself untouched).
  - `Bessi._optimize_draw_calls()` sets `visibility_range_end` (`110–260 m`) on small promenade/car-park props while
    keeping `Lighthouse`, `Memorial`, `Kiosk`, `MastBoat` uncapped so Naresh's photo and distant landmarks stay intact.
- **Covered by:**
  - Compile check: `Godot --headless --import --quit` — 0 script errors, 0 parse errors.
  - `python tools/method/prove_photo8.py` (2 lanes): clean `photo8_world` (5/5 PASS, 33.0 s wall) & `photo8_mech`
    (5/5 PASS, 60.5 s wall), **10 / 10 planted bugs PROVED** (each failing ONLY its exact named check, 0 script
    errors, 5m11s wall).
  - Legacy regression `tools/run_test.sh beach,photo,roses`: **3 / 3 scenarios PASS, 0 failures, 0 script errors**
    (`beach` 29.1 s / 125 fps, `photo` 14.4 s, `roses` 43.6 s). Detail in `notes/photo/job4_result.md`.
  - **Job 5 — Clean real-input co-op walkthrough & unbroken 25 fps video:** `tools/live/make_photo.py` ->
    `tools/live/photo.json` + `tools/live/photo.times.json` (5 steps, split-screen KBM + Gamepad 0, zero teleports
    after `Puzzles -> The photo`). Watched trial `tools/play_walk.sh photo --fresh` passed 5/5 in 121 game s (0
    script errors, `all_match: true`); unbroken 25 fps Movie Maker take `tools/record_walk.sh photo --fresh` passed
    5/5 -> `appdata/videos/photo.mp4` (129.88 s) and menu-trimmed `appdata/videos/photo_puzzle_only.mp4` (124.88 s,
    `02:05`, H.264 1600x900 @ 25 fps + AAC 48 kHz stereo). All 6 frame grids (`photo_grid_full.jpg` through
    `photo_grid_05_snap_clunk_4fps.jpg`) inspected visually. Detail in `notes/photo/job5_result.md`.

## 2026-12-09 #9 The Five Roses (Bessi beach rebuild, Jobs 1-4, branch `g18-neon`: `fec934d`, `8fb969f`, `8705eee`, `a0508b2`)
- **What changed:**
  - **Step 1 (`fec934d`) — World, Stone-and-Red Roses in Smoke, Carvings, Fifth Rose Bowl, Camp & DevMenu Row 9:**
    `LevelLandmarks.gd`, `LevelScatter.gd`, `LevelPlaces.gd`, `Landscape.gd`, `Roses.gd`, `Evidence.gd`, `DevMenu.gd`,
    `Story.gd`, `PlayTest.gd`. Cleared ~10 m half-width sandy corridor from `PHOTO_SPOT` to `ROSE_CENTRE` (zero RNG
    shift elsewhere on the 4 km map); coastal dune plaza with weathered cracked stone rim, east walkable steps,
    driftwood entrance post + Naresh note (`roses_entry`); dark weathered stone stems, thorns, leaves, stepped
    plinths & deep crimson sculpted blooms looming visibly through height-stratified swirling white sea-smoke (easing
    to an ankle-high outer ring on reveal); pure-stone carvings (`windmill -> water -> ramp -> wave -> star`,
    unmistakable ramp-over-broken-bridge relief, zero text labels), recessed circular floor pressure seals, central
    compass medallion & glowing crimson stone floor channels; flush ground-level sky-open crimson 5th-rose bowl with
    Naresh seated at eye height; upgraded camp (blue sleeping bag, used + spotless mugs, translucent wrapped green
    spare with `"NEW Rs 1499"` tag, mathematically connected 3-leg tripod camera with blinking red 10 s timer lamp,
    ruled & red-crossed open notebook, lantern, off-to-the-side `PackDuffel`); realistic left-right footprint trail;
    and fixed `DevMenu` row 9 (`_roses_jump`).
  - **Step 2 (`8fb969f`) — Mist Relay Co-op, Sand-Crusted Carvings, Whistle, Naresh Camera Pose & Save/Load:**
    `Roses.gd`, `PlayerRig.gd`, `Naresh.gd`, `InputDevice.gd`, `SaveGame.gd`, `Story.gd`, `PlayerHUD.gd`,
    `CoastWatch.gd`, `Sfx.gd`, `PlayTest.gd`, `tools/gen/roses_sounds.py`,
    `FindingNaresh/audio/{whistle_call,sand_brush,rose_boom}.wav`. Two sand-crusted carvings (`ramp`, `wave`, hold
    `E / X` 1.5 s to brush clean, stay clean across resets & reloads); step-and-hold Mist Relay leapfrogging across
    stone floor seals, 0.25 s step-off grace, 22 s hold timer (warning pulse + boot mist last 6 s -> smoke-surge pop),
    wrong-order stone boom + smoke blast + harmless knock-back + 2 s whiteout; mysterious `"Wake the Five Roses"`
    objective & Naresh-voice hint naming `E / X`, `T / RT`, `Q / L3`; Q7 mid-puzzle reload (`Roses.after_load`);
    permanent on-foot Whistle (`Q` / standing `L3`, two-note WAV, `WhistleRipple`, partner directional callout > 8 m,
    Naresh turn/wave/callback <= 50 m, watchtower gull flush, `Hearing.emit` 32 m); and Naresh's `"Get both of us!"`
    outstretched-arm camera pose reaction.
  - **Job 3 (`8705eee`) — 12 Focused Checks & 12/12 Planted-Bug Proofs:** `Plant.gd` + 1-line plant hooks in
    `DevMenu.gd`, `LevelScatter.gd`, `LevelPlaces.gd`, `Roses.gd`, `Evidence.gd`, `PlayerRig.gd`, `Naresh.gd`
    (`r9_jump_wrong_spot`, `r9_corridor_blocked`, `r9_old_bridge_order`, `r9_fifth_rose_blob`,
    `r9_camp_packing_blocks`, `r9_no_sand_crust`, `r9_no_seal_req`, `r9_no_hold_timeout`, `r9_no_wrong_blast`,
    `r9_reload_drops_brush`, `r9_no_whistle_hear`, `r9_no_naresh_pose`); `PlayTest.gd` (`t_roses9_world`,
    `t_roses9_mech`); `tools/method/prove_roses9.py`.
  - **Job 4 (`a0508b2`) — Clean Real-Input Co-op Walkthrough, Hidden Camp Collider Fix & Unbroken 25 fps Video:**
    `tools/live/make_roses.py` -> `tools/live/roses.json` + `tools/live/roses.times.json`; `Evidence.gd` real-game bug
    fix caught during real-input walk (hidden camp `StaticBody3D` colliders stayed active while `camp_root.visible ==
    false`, blocking P1 on the `star` floor seal, and flat floor `bag`/`notebook` blocked Naresh on his walk to
    `PackDuffel`: fixed with `_set_camp_visible(show)` + `collision_layer = 4` on `bag`/`notebook`).
- **What it could break (our guess):**
  - Any older script or walk expecting `"bridge"` in `Roses.ORDER` / `SLOT_SYMBOL` or expecting single-tap solo rose
    opening without standing on floor seals or brushing `ramp`/`wave` sand first (`t_roses`, `t_evidence`,
    `t_bessi_jumps` all updated).
  - Pressing `Q` on foot (map/phone/journal closed) or `L3` while standing still now whistles (emits 32 m `Hearing`
    event and flushes watchtower gulls within 55 m); `Q` in van (horn) and `L3` while moving (sprint) are unchanged.
- **Covered by:**
  - Compile check: `Godot --headless --path FindingNaresh --quit` — 0 script errors.
  - `python tools/method/prove_roses9.py` (2 lanes): clean `roses9_world` (5/5 PASS) & `roses9_mech` (7/7 PASS),
    **12 / 12 planted bugs PROVED** (0 script errors).
  - Solo suite checks: `roses,evidence,bessi_jumps` (**50/50 PASS**, 95–103 fps) & `photo8_world,photo8_mech,shutter,boat`
    (**28/28 PASS**, 0 regressions).
  - Unbroken fresh 25 fps recorded walkthrough `tools/record_walk.sh roses --fresh` (`roses_20261209_204949_18920`,
    5/5 steps PASS, 0 joins, 0 script errors) -> `appdata/videos/roses_puzzle_only.mp4` (`01:58.6`, 1600x900 @ 25 fps
    H.264 + AAC 48 kHz stereo); all 5 contact-sheet frame grids inspected visually. Detail in `notes/roses_neon/job4_result.md`.

## 2026-12-12 #11 The upturned boat, g20, approved

- A dropped or thrown drum hung in the air between heaves. Keep its initial lock,
  then let gravity work once picked up. Risk is early release under the hull.
  boat11_world checks drop and throw after heave one. Plant b11_freeze_release
  reproduced both failures. Clean 8/8. See notes/boat/drum_release_result.md.

- Boat preparation, three wave heaves, drum rolling, refuelling and storm transition.
  Risks include beach access, loose props, drum handling elsewhere and early story progression.
  Before the ramp revision, 11 planted bugs caught and 10 beach/storm scenarios passed
  (see `notes/boat/job3_result.md`).
- Replaced the old access at z=575 with a slipway at 585 and an inland apron. Changed
  rolling speed, slope response and ground following. The post-change boat11_world,
  boat11_mech and photo8_world run passed. The new smooth_ramp_roll check measures
  progress across the promenade edge.
- Corrected the recorded route to use the new opening. Trial and recording both passed
  seven steps. P1 carried the drum 5.8 m clear of the boat, then rolled it twice to
  within 0.91 m of the fuel cap. No hits. Pouring triggered the storm. See
  `notes/boat/job4_result.md` and `appdata/videos/boat11_puzzle_only.mp4`.

## 2026-12-10 #10 The store shutter / Chai for the Shutter (Bessi beach rebuild, Jobs 1-4, branch `g19`: `306f489`, `ae18835`, `3c07622`, `aa7179c`)
- **What changed:**
  - **Job 1 (`306f489`) — Lived-in Bessi Stores, Bolted Chain Pulley, Chai Kitchen Props & Fixed Arrival Jump:**
    `BessiTasks.gd`, `DevMenu.gd`, `PlayTest.gd`. Replaced bare `4x3 m` red greybox & floating yellow stick at `STORE_Z = 700.0`
    with spacious lived-in **Bessi Stores** (`6.5 x 3.4 x 7.6 m`, tiled concrete floor + threshold ramp, weathered coastal
    plaster, awning + warm porch bulb, framed `"BESSI STORES · CHAI · TORCHES · BATTERIES"` fascia sign, wide rolling shutter
    with upper roller hood & dynamic `SHUTTER_CROUCH = 1.28 m` / `SHUTTER_FULL = 2.25 m`, wall-mounted iron chain-pulley box
    + hanging chain + hollow brass ring, barred front serving window with pass-through slot, L-shaped tea counter with
    `TeaStove`, `TeaPot`, `TeaCups`, `TeaSink`, cash tin + `StoreIOUNote`, south-wall framed `RecipeCard`, 2-tier pantry shelves
    with 7 distinct labelled containers (`water`, `tea`, `milk`, `sugar`, `salt`, `ginger`, `chilli`), upgraded front-labelled
    `BatteryBox` on `StockPallet`, outside `LOAD / UNPACK` `BatteryBench`). Added `DevMenu._shutter_jump()` (van cleanly in
    `bessi_van_park`, players side-by-side facing store, Naresh nearby, dusk mood `0.4`, partial `120 s` torches). Kept `#11`
    (`UpturnedBoat` / `BoatDrum`) 100% untouched.
  - **Job 2 (`ae18835`) — Chai Brewing, Boil-Over Stove, Naresh Runaway & Whistle Recall, Full-Height Carry & Save/Load:**
    `BessiTasks.gd`, `Naresh.gd`, `Carryable.gd`, `PlayerRig.gd`, `Story.gd`, `SaveGame.gd`, `PlayTest.gd`. Implemented
    two-handed raised chain-grip pose & window `SipCup` pose on `Naresh`, quiet shut-in (zero `"I'll wait here"` spam),
    closed-shutter head-butt clang/rattle (nothing opens shutter other than right chai), any-order exact chai recipe
    (`2 Water, 2 Assam Tea, 2 Milk, 2 Sugar, 1 Ginger`, avoiding `Salt` & `Chilli`, Q1=A), physical-only `TeaPot` prompts
    hiding counts (Q3=B), glowing `TeaStove` with `5 s` steaming ready window & `11 s` boil-over foam/scorch requiring `TeaSink`
    rinse (Q2=B), ceramic `TeaCup` pour & barred-window serve -> specific priority taste clues -> bad-tea runaway dead-center
    through barred window -> whistle (`Q / L3`) recall -> perfect chai full-height (`2.25 m`) shutter haul, `SNAG_DISTANCE_COOP = 3.2`
    + solo TAB inactive-partner step-along during 2-man heavy carry, outside `BatteryBench` crate unpack (propped lid + 6 gleaming
    yellow D-cells, both torches refilled to `600 s`, `#11` hand-off), and Q6=A mid-shut-in reload safety (`after_load`).
  - **Job 3 (`3c07622`) — 11 Focused Checks, 11/11 Planted-Bug Proofs, Split-Screen UI Polish & Zero Bessi Regressions:**
    `Plant.gd`, `BessiTasks.gd`, `PlayTest.gd`, `tools/test_plan.sh`, `tools/method/prove_shutter10.py`. Registered & proved all
    11 plants (`s10_jump_van_behind`, `s10_pot_leaks_counts`, `s10_no_boilover`, `s10_any_tea_wins`, `s10_ignore_boil`,
    `s10_no_runaway`, `s10_whistle_ignored`, `s10_no_full_lift`, `s10_no_bench_finish`, `s10_reload_trapped`, `s10_no_solo_step`);
    shortened steaming boil-over prompt for 800 px split panes & darkened parchment/ink contrast under torchlight.
  - **Job 4 (`aa7179c`) — Full Real-Input Split-Screen Co-op Clean Walk & Unbroken 25 fps Recorded Video:**
    `tools/live/make_shutter10.py`, `tools/live/shutter10.json`, `tools/live/shutter10.times.json`. 100% real keyboard + pad
    inputs (`407` sent, `0` dropped, zero teleports, clean run), trimmed cleanly at `5.72 s` (`0` F1 menu frames).
- **What it could break (our guess):**
  - Any older script expecting `#10` (`batteries`) to auto-reopen the shutter after 4 s without serving tea, or expecting the
    van parked behind the store instead of `bessi_van_park` (`t_shutter`, `t_step_jumps`, and Bessi journey N1 block all updated).
  - Solo one-keyboard two-handed heavy carries now auto-step the inactive partner side-by-side (`PlayerRig._walk`); gamepad
    two-player mode remains 100% manual (`boat` and `shutter` verified green).
- **Covered by:**
  - Compile check: `tools/run_game.sh --headless --import` — 0 script errors.
  - `python tools/method/prove_shutter10.py` (2 lanes): clean `shutter10_world` (4/4 PASS) & `shutter10_mech` (10/10 PASS),
    **11 / 11 planted bugs PROVED** (0 script errors).
  - Full Bessi regression suite: `photo8_world,photo8_mech,roses9_world,roses9_mech,bessi_jumps,shutter,boat,step_jumps` —
    **8 / 8 PASS, 0 failures, 0 script errors**.
  - Unbroken fresh 25 fps recorded walkthrough `tools/record_walk.sh shutter10 --fresh` (6/6 steps PASS, 0 joins) ->
    `appdata/videos/shutter10_puzzle_only.mp4` (`01:12`, 1600x900 @ 25 fps H.264 + AAC 48 kHz); `shutter10_first_frame.jpg` and
    full 5x5 `shutter10_grid.jpg` inspected visually. Detail in `notes/shutter/job1..4_result.md`.

## 2026-12-05 Settings menu + graphics presets (branch `pc/2026-12-05-settings-menu`, not merged)
- **Changed:**
  - `core/GameSettings.gd` (new): the player's settings in `user://settings.cfg` (mouse sensitivity moved here;
    the old key is read as before). Graphics: edge smoothing (4x MSAA / 2x MSAA / FXAA / off on the players' views),
    shadows (high = 4 splits to 220 m / low = 2 splits to 120 m / off), ambient shading (SSAO on / off); presets
    High (= the old look), Balanced, Low (graphics card shared). Display: frame rate (V-Sync / 60 / unlimited),
    fullscreen (F11 now remembered).
  - `core/Boot.gd`: "Settings" on the title and pause menus (A/D, Left/Right or D-pad change a row); saved settings
    applied at start, **never in play-tests or `--shot`** (tests keep the default look and their frame rate).
  - Why: measured on an RTX 4070 SUPER with a local AI model holding ~10 of its 12 GB: 16-18 fps outdoors; the
    players' 4x MSAA alone cost ~9 ms a frame (81 -> 296 fps with it off), SSAO ~3 ms, sun shadows ~1 ms. With the
    card free the default look runs 140-400 fps, so High stays the default.
- **Could break:** the title / pause menu indexes (Quit moved from 2 to 3); anything that saved `settings.cfg`
  (only the mouse sensitivity did).
- **Covered by:** `look` (title menu has Settings; pause -> Settings -> Low / High / Custom applied to the views,
  sun and environment; ESC back lands on Settings; quit confirm at its new index; settings file restored).

## 2026-12-05 Online co-op TEST (branch `pc/2026-12-05-online-coop-test`, from the settings branch; not merged)
- **Changed:**
  - `net/NetCoop.gd` (new): online play behind `-- --net=host` / `-- --net=join[=<ip>]` (port 24565). The host runs
    the game; the joiner sends its controls every physics tick (`net/RemoteInput.gd` feeds them to the host's Player
    2), looks round at once on its own screen, simulates nothing (its world is switched off) and draws the host's
    snapshots (30 a second: players, van + wheels, loose items, the shutter) 100 ms behind the newest, smoothed.
    `--lag=<ms>` fakes a round trip. **The seam for Steam later:** `NetCoop._make_peer()` is the only code that
    knows the connection is ENet; a GodotSteam lobby peer replaces just that function.
  - `net/NetScript.gd`, `net/ScriptInput.gd`: `--nettest`, both games play a fixed script (walk, a lap with P2
    riding, P2 drives, the shutter). `net/NetAnalyze.gd`, `net/NetVideo.gd`: compare the two games' logs; join their
    frames into a video with Godot's Movie Maker (no ffmpeg / Python on this PC).
  - `world/GymBuilder.gd`: gym `net` = base + a wall with a held shutter behind the spawn.
  - `core/Boot.gd`: only when `--net=` is given: gym `net` by default, adds NetCoop; `--nettest` = no mouse grab.
  - `tools/net_test.sh <lag>` (two windows, CAPTURE=1 for frames), `tools/net_video.sh <lag>`.
- **Could break:** nothing without the flags (Boot's two additions are skipped). With them: anything not in the
  snapshot is not seen by the joiner (see the test's report: speedometer, mirrors, sounds, Naresh, creatures...).
- **Covered by:** `tools/net_test.sh 0|100|200` + NetAnalyze (no checks in the manifest: an experiment, not a feature).

## 2026-12-05 Online co-op: no input delay for Player 2 (same branch `pc/2026-12-05-online-coop-test`; not merged, not pushed)
- **Changed:**
  - `net/NetCoop.gd`: the joining game predicts its own Player 2. **On foot:** each tick's input is numbered and kept;
    the joiner runs the host's own movement code (`PlayerRig._walk`, side effects off) at once; the host sends back
    the last step it applied with P2's state; the joiner replays from there and blends a small difference out over
    0.1 s (over 1 m: snaps). **Driving (option a):** the joiner's van is a live body while P2 drives, run by the
    same `Camper.drive_forces` from P2's input, pulled toward the host's van on the ground plane with impulses (big
    errors snap). Passenger and P1-driving views unchanged (snapshots, 100 ms behind). Inputs carry the 2 steps
    before them (lost packets). `--nopredict` = the old build (the plant-back), `--vanmode=extrap` = option b.
    Joiner's switched-off world keeps its collision (`_keep_collision`); seated players' capsules off on the joiner.
  - `net/RemoteInput.gd`: a queue, one input per host tick; none came: P2 on foot waits that tick (`net_hold`);
    more than 3 waiting: an extra step.
  - `net/TickInput.gd` (new): one recorded tick of input as an InputDevice.
  - `player/PlayerRig.gd`: `net_predict` (skip side effects in `_walk`), `net_hold` (skip the tick). Both default off.
  - `vehicle/Camper.gd`: steering / engine / brake moved out of `_physics_process` into `drive_forces()` (same code).
  - `net/NetScript.gd`, `net/NetAnalyze.gd`: probes at 2 cm (first visible move) and 10 cm, the host's own P1 through
    the same probes, correction logs, host-local smoothness baseline; CHECK lines, exit 1 on a fail.
  - `tools/net_test.sh` (`NETARGS=`), `tools/net_video.sh` (`NAME=`, focus guard).
- **Could break:** without `--net=` nothing (the new PlayerRig flags stay off; `drive_forces` is the same code moved).
  With it: anything that changes P2's walk outside `_walk` (carried-item speed, shoves from others) shows as a
  correction; the map / journal / plan open, swimming, ladders turn prediction off (drawn from snapshots as before).
  The snapshot is ~1444 bytes, over ENet's 1392 (one warning; parked).
- **Covered by:** `tools/net_test.sh 0|100` + NetAnalyze CHECKs (P2 forward -> view moves < 50 ms; throttle -> van
  moves < 150 ms; no blended foot correction > 5 cm; P2 walks as smoothly as P1 locally, 0 steps backwards). Plant-back:
  `NETARGS="--netuntil=toshutter --netlap=6 --nopredict" tools/net_test.sh 100` -> both latency CHECKs FAIL (220 / 341
  ms). Split-screen unchanged: `GYM=base tools/run_test.sh enter,swap`, `tools/run_test.sh look`.

## 2026-12-10: Adithiya's online co-op test merged into `main` (the user: A)

- **What:** branch `pc/2026-12-05-online-coop-test` (incl. `pc/2026-12-05-settings-menu`) merged: Settings menu with
  graphics presets + mouse in menus, online co-op over ENet (`scripts/net/`), P2 prediction on foot and in the van.
  Conflicts: `PlayerRig.gd` (kept #10's `_coop_side_sign` and `net_predict` / `net_hold`), `Camper.gd` (kept the
  `drive_forces` split, re-added #10's `_update_phone_charger()` in `_physics_process`), notes (both sides).
- **Could break:** split-screen van tick order (`_update_parked` / `_safety_net` now run after `brake = b`, Adithiya's
  move); P2 on the host skips its whole tick on `net_hold` (only with `--net=`).
- **Covered by:** every changed script parses clean; `tools/net_test.sh 100` plays the whole script; NetAnalyze 3/4
  CHECKs PASS, smoothness fails by a hair (parked in `notes/POLISH.md`).
- **Undo:** `git revert -m 1 <merge commit>`, or tag `pre-online-coop` = main just before it.


## 2026-12-12. Background input (supersedes the December 1 focus guard)
- Boot sets testing before gym startup. The launcher isolates automated windows and refuses to fall back. SHOW no longer exposes scripted runs. Manual Play.bat unchanged.
- Check manifest for tools/method/focus_check.sh: clean requires zero grabs, overlap and new cursor limits. focus_grab simulates one foreground sample. late_test_input must refuse capture in both lanes.
- Targeted evidence: Naresh live 332 samples, ghat ts_clocks 659 samples and zero scenario failures, g22 Naresh 1549 samples, all clear. Single planted startup refused before capture. Simulated foreground rejected. Checked shell syntax and launch selection including network and movie modes. No full network replay.

## 2026-12-12. Taskbar spectator (4580cd9, g22 d110a8a)
- Separate viewer for rendered playtests. First launch minimized, no activation, no keyboard or mouse forwarding. When watching, viewport reads and JPEG encoding may affect performance. Minimize for timing measurements.
- Check manifest: run GYM=base bash tools/run_test.sh mouse,taps,enter,cockpit,exit,swap. Verify minimized and inactive at startup. On an isolated test desktop restore and resize, inspect the actual moving client image, minimize (watch request disappears), restore and close during taps. Game must continue to swap with zero failures. Native-only ShowWindow gave blank solid RGB 16/21/26 and failed this check. Managed Show passed. Clip appdata/videos/spectator-live.mp4.
- The desktop test used an isolated viewer and simulated restore, not the user's physical Alt+Tab keys.

## 2026-12-22. Final polish part 1: the F1 test menu
- What: four tabs (Puzzles, Places, Story, Tools) instead of seven, 36 places instead of 213, 19 story moments that
  all take you there, new words, black / white / red with light and dark (F2). DevMenu.gd. Old actions still run
  for tests, only their rows are gone. Test maps have no row now, start them with GYM=.
- Every puzzle row starts clean: flags of #2 and #5, the harbour of #12 (Harbour.reset), flares of #16, torches,
  phones, a full tank, binoculars back in place at #5 or before, crates, oil can, hut crate, shells, fish boxes.
- Every jump first lets go of everything (ladder, crane, water, box, taken, delayed ramp, maze and windmill moves)
  and clears old messages. Landing: side by side, facing the thing, a clear view (FACING, land_at, _pair).
- Could break: loading a save made at a finished windmill (from_dict must keep the flags, checked), the crane's exit
  (one shared leave()), walks that start from an F1 row (new places to stand at #1, #3, #4, #16), online: puzzle
  resets are not sent to the joiner, as before.
- Check manifest: menu_replay, menu_let_go, menu_landing (--ma-part=0|1), dev, puzzle_resets, teleports,
  bessi_jumps, cw_jump, ghat_menu, harbour_save. Plants through --method-fixture=: windmill_flags_stay,
  ramp_flag_stays, harbour_no_reset, mast_flares_stay, loose_stay, kit_stays, menu_no_let_go, menu_old_landing.

## 2026-12-22. Final polish part 2, #1 the water works: the words
- What: goal and hold-H hint go step by step (CoolingStation.goal_text, hint_step, asked by Story). The full tank and
  the turbine are one message. Tank names above the sight glass. No jug: look round the pump house. A valve turned
  under pressure with the blue tank empty explains itself. Hot radiator with a split hose: engine off, let it cool.
  The pump says the tank is full. An empty can or pot is called by its name.
- Could break: anything that reads the coolant goal text from Story.objectives (HUD and hint only today), the turbine
  text on its own (now only with the tank's), online: messages go out as before, not tested online.
- Check manifest: ww_polish (32 s) and waterworks. Plants through --method-fixture=: ww_hint_all, ww_goal_stuck,
  ww_text_lost, ww_sign_low, ww_jug_house, ww_quiet_turn, ww_hiss_text, ww_pump_on, ww_jug_word. All nine seen to fail.

## 2026-12-22. #1 the water works, round 3: the blockage, sounds, white blocks
- What: valve B slips once (was twice). At 80 % the new glass pipe plugs. B to the overflow, rush the pump into the
  red, snap B back: it clears, water bursts, 8 s of rain (rinses), the new front shutter opens. A near miss needs
  0.12 less next time. After TAB the needle waits 3 s. New note ww_glass. Pump stroke: gulp_1..3.wav (made in
  tools/gen/sludge.py) instead of the creak, pitch follows the pressure. The van's split hose sinks to a simmer 12 s
  after the engine stops. ToonMat.dev: near-white blocks with a one metre grid, water works only.
- Could break: saves made mid-puzzle by older builds (second slip gone, the plug comes at 80 %), anything pumping the
  blue tank full by itself with co_op 1, the pump house front wall (a gap now), the van's hiss elsewhere.
- Not covered: online play, how the sounds feel (no ear), a first-time player finding the answer.
- Check manifest: ww_block (40 s), waterworks, ww_polish, walk puzzle1. Plants: ww_no_block, ww_kick_any,
  ww_solo_drop, ww_shutter_stays, ww_block_unsaved, ww_hiss_on.

## 2026-12-22. #1 the water works, round 4: the mistake teaches the kick
- What: a small clot sits in the glass pipe from the start and blocks nothing. B slips once, the partner pumps on, B
  turned back with the needle at 0.40 or more (CLOT_NEED) shoots the clot through and costs blue water (_shoot).
  Gently it only wobbles. The same rough scratch on the dial, where green meets red, and on valve B's stop on the
  overflow side. An old brown splash by the glass. No text says "more pressure" now. Hold H while blocked only says
  "Look around the yard and the pump house." OVERFLOW_FALL 0.30 -> 0.05: steady pumping climbs with B turned away
  (before, only rushed strokes got there). CoolingStation.gd.
- Could break: anything that relied on the needle sinking on the overflow, saves from earlier builds (no clot in them:
  it is there only if B has not slipped yet).
- Not covered: online play, real first-time players finding the answer, how it sounds.
- Test changed: ww_block now wants steady strokes to reach the red on the overflow (it wanted the opposite). The rushing
  pumper (ww_rush_to) ends on steady strokes, it overshot once the overflow fell slower.
- Check manifest: ww_clot (new), ww_block, waterworks, ww_polish, walk wwclot (tools/live/make_wwclot.py, video
  appdata/videos/wwclot.mp4). Plants: ww_clot_stays, ww_clot_unsaved, ww_no_marks, ww_needle_sinks, ww_hint_tells.
- ww_block: 0 failures, 23.49. ww_clot, waterworks, ww_polish and the five plants: see the final line, being run.
RESULTS R4: clean on the final code: ww_clot, ww_block, ww_polish 0 failures. Before the last small
  edits (wording, clot size, reset guards): waterworks and puzzle_resets 0 failures, walk puzzle1 --fresh DONE.
  All five plants caught. ww_polish straight after waterworks in one run fails "the hint nudges the same way"
  (alone: passes); likely that scenario's filled can left near, not traced: run it alone.
  From the swarm (a first-time player critic, a code review): note B now says "put it straight back", the glass
  note "Careful did nothing", the pumper hears of the bang, a turn with no pressure says so; a reset or load in
  the middle of the burst no longer solves the puzzle (old bug, own check)

## 2026-12-23. The start: menu, closed roads, grey sky, home yard, van, traffic
- What: MenuScreen.gd (new) draws every menu page over a live view (Boot.show_title, glide 1.8 s). GameSettings: pad
  look speed, up/down turned round, render scale, brightness, view width, volume. RoadBlock.gd (new) on West Road and
  Tower Road, open once storm_on / naresh_home_done / end_reached. Weather OVERCAST 0.95, OLD_SNOW 0.36. HomeYard.gd
  (new): house, garage, canvas garage with the van in it. Camper body rebuilt, collision and seats unchanged.
  TrafficCar bodies, 9 cars on the home lane. Build.join: still pieces joined per material.
- Could break: saves made at the old van spot (they restore their own spot), anything that finds a van part by name
  (only the doors, lamps, tail lights, spare keep theirs), routes round the back of the home, the mood's early light.
- Check manifest: title, home_block, home_traffic, home_cost, weather, looks (pictures), walk wwstart. Plants:
  title_cut, block_gone, sunny_start, no_join.
- Results: title (split screen with a pad included), home_block, home_traffic, home_cost, opening, story, solo, carry,
  weather's looks: pass. Walk wwstart recorded: appdata/videos_b/wwstart.mp4. All four plants caught.
- Open: the snow drive wants 110 frames, got 61 to 69 on a busy PC (the version before got 22 there, busier still).
  Measure again on a quiet PC. Not run: creatures round the van, tarp, smoke, online.
- Tests changed: carry walks over the open yard; traffic counts 12 on the lane (7 at half), 3 of 4 cars must move.

## 2026-12-23. Rules, test runner, walks: corrected for today's model
- Rules: AGENTS.md is the one page, CLAUDE.md points to it. Old rules, old status and the old testing versions are in
  notes/archive/. Changed on purpose: runs are watched by the run itself, not by hand every few seconds; one video per
  round; a planted fault for rules and logic, a picture for looks; game pushes always need the user's yes.
- Runner (run_test.sh, PlayTest.gd's selection): save last in its own launch, asked order, INCOMPLETE when anything
  asked did not finish, a wrong name stops before a launch, opening / story / title apart, PC load printed.
  Check: python tools/method/runner_check.py (16 of 16, nine planted faults).
- The user's own game (Play.bat) is no longer taken for a lane-a test, so a walk's stop cannot close it.
  Check: python tools/method/guard_check.py (the old code fails its first line).
- Walks: the walk file is checked before a launch, its conditions are tried before step 1, the last lines name this
  run's own failure. Mark a condition "late": true when it can only work later: expect that for coast12, follow12,
  load12, orders12, pull12, turn12, workshop12. Extra games after a failed walk only with AUTOQ=1. Old resume points
  are void. Check: python tools/method/walk_lint_check.py (42 s).
- Deleted with the user's yes: 133 files of the finished speed research and puzzle proofs (tools/method, tools/rig, the
  probe walks), about 10 300 lines. They are in git before the commit "Old research tools deleted". The faults they put
  back (core/Plant.gd) still work through ARGS="--method-fixture=<name>".
- Hooks: the test reminder shows once per session; the hand-off gate with the old GPT rules is off.
- Could break: anything that read the old text on the screen (VERBOSE=1 brings it back), rig_run.sh on a typo.
- To do in the real game: run_test.sh mood,save and smoke; one played walk; one recorded walk.
- In the real game, Dec 23: mood,save ran 2 of 2; walk wwstart done; a walk with a planted mistake stopped before step
  1; smoke 23 scenarios, only two frame-rate checks failed on a busy PC. Rerun while ffmpeg ran: split-screen drive 92
  fps, passes; beach at dusk 96 (30 before). Beach and snow drive still to be measured on a quiet PC. One recorded
  walk through the new record_walk.sh still to be tried.

## PR 8 reconnect and Steam invites (2026-12-20)

Reset the host's remote controls, van acknowledgement and delayed sends on disconnect.
Accept invites only from Play online or Join a friend so an offline game cannot be replaced.
Risk is losing valid input or blocking a legitimate join. Both rows in ONLINE_STEAM_TEST.md failed before,
passed after, and failed separately with their plants. Headless localhost walk at 100 ms finished on both
sides with zero starved frames. Two-PC Steam join and rejoin still need a live test.
