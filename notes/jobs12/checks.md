# Real Naresh gym checks, local g22

## Dec 13. Follow-through on g22

Scope is the rescue, return to work and leaving, about 35 gameplay lines
in three files, plus checks. No change to earlier puzzles.

1. Will the bird get him caught twice? After landing, allow another
   look after 30-60 seconds free of a fresh whistle. The memory chase
   is spent. Deliberately sounding three horns remains dangerous.
2. Can I call him down? Q within hearing range points to the basket
   and he stays up. During the ride he asks to go down.
3. What happens to a queued job? Trying to start while stranded keeps
   the target paused. The player has to restart it after rescue.
4. Does loading lose progress? Test a rebuilt tower with a held load,
   then a journal round trip after landing with the countdown running.
5. Can we return to work? Walk back past the bench, wait for a safe
   detour and return, then queue and complete the axle winch.
6. Can we leave? Check road clearance, Naresh seated and fuel at end_f3.


home12_20261213_231847_7700 passed all 25 steps, 5937 inputs, zero
dropped. Muted private desktop, split screen, simulated pad. Fresh Story
jump, no staged positions, danger, orders or rescue. appdata/videos/home12.mp4,
233.76 s, sampled every 5 s plus key moments. Capture 43 s, whistle on
approach, collect 63-71, landing 77, safe second walk and return 120-145
(also home12-return.mp4, P1 crop), winch 169-186, van 209-231. P1 drives
Naresh through, P2 observes on foot. No online, hardware pad or full run.
Existing resource warnings at exit. For polish consider sightlines past
the shed post and varied repeat dialogue. No further mechanics round.

Isolated harbour_rescue 1797183921 passed. Staged memory chase, slot 3
on D: in a fresh MPG_DATA, load into rebuilt scene, basket operated by
the check, then JSON collect/apply after landing. Each fault ran alone.
Logs in appdata/actual12_1328, prefix harbour_rescuehead.

| Fault | Run | What failed as expected |
|---|---|---|
| harbour_box_trap | 1797183957 | follower body sweep |
| harbour_repeat_trap | 1797183994 | second bird walk woke the patrol |
| harbour_lost_call | 1797184028 | tower whistle reply |
| harbour_forget_rescue | 1797184064 | saved recovery and repeat safety |

## Dec 13. Repeat after whistle, g22

repeat12_20261213_222241_7864. Fresh Fish truck, private desktop, simulated
pad. 9 steps, 203 inputs, zero dropped. Reviewed appdata/videos/repeat12.mp4
every four seconds and 85-92 s in detail. First Q at 28 s, splash line and
second walk at 88 s, Q at 90 s, safe again. No job or actor setup.
harbour_final_whistle 222249_15856 failed the second departure as intended.
No save reload, hardware pad or online run in this pass.

## Dec 13 late. After-work detour and departure

- afterjob12_20261213_220412_13332. Fish truck through real WinchII,
  return, detour to rail and capture. 13 steps, 1184 inputs, zero dropped.
  appdata/videos/afterjob12.mp4 95 s, reviewed every four seconds and
  at the end. No Wait or staged actor changes. Ends at the call for help.
  harbour_one_chance 220721_4828 failed the second walk as expected.
- After this recording, moved protected patrol farther onto shoulder
  only after truck fully clears. operation12 220901_17036 done, Naresh
  seated, end_f3. harbour_block_van 220915_18352 failed on van nose
  as expected. Private desktops, simulated pad. No new save round trip,
  online or whole-game run. Existing shutdown warnings.

## Dec 13 evening. No Wait or commands

- wander12_20261213_214055_18844, ten steps, 283 inputs, zero dropped.
  Fresh Fish truck via menu. Walk to crane, turn, no orders, no forced
  positions or alert. FOLLOW to TAKEN to FOLLOW. Reviewed 78 s recording
  appdata/videos/wander12.mp4 at four second intervals and close at 40-42 s.
- guard12 214204_6888 followed him and he returned on his own. recall12
  214345_13228 Q brought him back mid-walk. drift12 214451_10016 explicit
  ground hold then basket passed. harbour_no_detour 214102_12928 failed
  as intended before separation. Logs in appdata/actual12_1328.
- Private desktop with simulated pad. No online, hardware pad, new save
  round trip or full truck run this evening. Existing shutdown warnings.

## Dec 13. Character moments from the actual Fish truck jump

Scope for review is the harbour distraction, thought and optional catch,
about 70 lines across three gameplay files plus the walks and notes.
Codex Work GPT 6.3 Astra medium. Normal speed, private desktop, simulated
pad. No staged positions or danger after the jump in either recording.

- operation12_20261213_140248_4140. 13 steps, 5657 inputs, none dropped.
  appdata/videos/operation12.mp4, 108.16 s. Reviewed every 5 seconds.
  Bird and memory during queued work, approach and clearance, actual
  winch job, van exits with Naresh seated and expected fuel.
- drift12_20261213_140443_19188. 9 steps, 261 inputs, none dropped.
  appdata/videos_b/drift12.mp4, 68.4 s. Reviewed every 3 seconds and
  closer at 16 (bird), 24 (memory), 37 (smoke), 58 (descent).
  P2 stays at start. P1 walks towards the crane, sees him protected,
  taps V, walks away, boards and returns with him. Earlier regular play
  135923_11668 passed. Recording needs a two-part turn to face him.
- harbour_silent_approach failed the new operation12 lift expectation
  135725_1584. harbour_circle_rocks failed the mover watch 140727_18344
  at the same bluff as 135717_7784. A fixed roadside spot also failed
  on departure 135922_9956. The protected patrol now paces the shoulder.
- harbour_wait, harbour_save and harbour_rescue passed in isolated data
  including the two reloads. Logs under appdata/actual12_1328. Existing
  shutdown warnings. No physical pad, online or whole-game test.
- memory12 140813_7044 passed the warning then approach with the shorter
  lead-in. echo12 140904_2572 passed the answer and repeated horn alert.
  These remain staged checks. All game exits verified.

## Optional rescue, Dec 13. Player accepted 276e068 ("all good")

Codex Work basket12, parent integration and independent review_basket12.
Reviewer confirmed the corrected protection distance. No other blockers.

- Fresh rescue12_20261213_120509_9424, normal speed, 10 steps, 441
  inputs, none dropped. Full take appdata/videos_b/rescue12.mp4, 1434
  frames at 25 fps with audio. Review appdata/videos/rescue12.mp4
  from 18 to 54 s. Inspected both every 3 s, closer at the capture.
  Truck at 0, smoke 5, basket 12, tower 18, down 26, quay 31.
  Real sling, hoist, player inputs, capture, return, attachment, height
  and fuel checked. Staged positions, alerted patrol and tarped van.
- basketload12_20261213_120723_19388, 9 steps, 268 inputs, none
  dropped. P2 alone, direct journal round trip during descent, P1 and
  P2 still on quay, Naresh following P2. Actual journal menu requires
  someone in the van. Both private runs exited. Simulated pad only.
- harbour_rescue in isolated data checks player protection, real catch,
  no rescue from below, slot write, fresh scene, queued winch and
  suspended load. harbour_skip_basket restores the old fetch rule.
  See appdata/harbour_rescue_head.log and appdata/rescue_skip_final.log.
- Existing shutdown resource messages (5 play, 7 record). See POLISH
  for patrol at cab. No online or full run. No push or merge.

## Character moments, Dec 13. Player accepted 6a86032 ("all good")

appdata/videos/characters12.mp4, 62.32 s, 1558 frames with audio.
Inspected both views at three-second intervals and closer during attacks.
Fresh recordings, no dropped inputs. friends12 111253_14900 from 29 s
(walk from van in full take), signal12 111139_18708 from 14 s,
videos_b/echo12 111630_15284 from 16 s, memory12 112004_13892 from 28 s.
Reel at 0 bench, 32 lift, 41.5 horn, 52.3 thought. Last three use staged
positions. P2 stays put and the screen flashes white on capture.
perch12 113002_15060 passed 8 steps including approach and return, 199
inputs, none dropped. orderseat12 112004_8524 passed with WAIT and two
players seated. seatsave12 110732_10948 exercised direct restore only.
The normal journal needs a player in the parked van. Test pad only.

Regression manifest, each plant separately, clean checks pass.
- harbour_wait headless 4/4. harbour_hidden_patrol fails view,
  harbour_random_act fails wait, harbour_instant_thought fails warning
  and duty (appdata/instant12.log). Clean log harbour_wait_head.log.
- signal12 with harbour_hide_line fails Lift and hold (signal12_b_play.log).
- memory12 checks passive warning then approach. The final headless test
  calls the same warning start separated out after recording.
No online, full run or physical controller. See POLISH for rail and shutdown.

## Combined operation, Dec 12-13, ready for player review

Fresh private recording operation12_20261213_104245_18456. All 13 steps,
5661 inputs, none dropped, exit verified. appdata/videos/operation12.mp4
109.5 s, 2737 frames and audio, inspected both views every three seconds.
00:18 order, 00:25 cab, 00:38 sling, 00:43 lift and signal, 01:00 trolley,
01:03 set down, 01:05 unclip, 01:09 guide, 01:25 drive, 01:39 pass.
F1 Story, test pad, no movement of truck in setup. P2 stands by the guide.
Two steering lines, first right of crane then left of truck. 25.6 L at
exit, end_f3. First take hit the crane. No full run or physical pad.
Final headless fresh-scene check appdata/finalport0.log passed 4/4 with
no script errors after skipping window management in headless mode.

Dec 13. First independent review hit personal quota after reporting the
unintended lift. Fresh personal Codex medium review after the guard found
no further blockers and flagged the missing disk load test.
harbour_save in isolated appdata/portcheck0 sets up a rigged truck and
queued target, writes slot 3, then boot.load_slot reloads the scene.
appdata/port0.log shows four checks passed, startup errors below. With
--method-fixture=harbour_block_return appdata/port1.log failed only the
clear walk back past the box drum. That plant passed operation12 on
103657_6632, because navigation could get around it. The new check sweeps
Naresh's real body across the precise snag. No manual journal menu test.

Baseline rock12_20261212_231239_5412 private b. All four steps passed,
2130 inputs, zero dropped, verified exit. Before transfer work.
Required checks in tools/live/operation12.json, load12.json and hand12.json.
Only operation12 starts entirely from the story jump with real approaches.
load12 and hand12 may position players for their individual checks.

- operation12_20261212_232120_1376. 13 steps, 5163 inputs, zero dropped.
  Real drive reached z -698.7, end_f3, Naresh aboard, guide watching on
  foot. Before the grounded-lift guard. Earlier 231917_13852 stopped
  on CartBay on his return. Staggered the drums to clear the path.
- hand12_20261212_232120_8092. Tab, real walk to the axle drum, wind by
  hand and lower onto the pads. Does not repeat the drive or unclip.
- load12_20261212_231917_20120. Paused job, suspended truck, change both
  lift and winch, restore through journal JSON, resume to II. Does not
  exercise the slot picker, file I/O or fresh-scene load.
- snag12_20261213_103529_18168. Both mistakes and reversals passed.
  With harbour_auto_lift 103529_2516 failed Grounded truck blocks the
  axle trolley. Inspected both views. P2 sees the raised truck on the
  planted run. Clean P1 sees the weight or clearance warning, P2 sees
  the grounded truck. The sling is attached before the early winding.

## Harbour, normal speed on private desktops, Dec 12

NO_MAKE=1 bash tools/record_walk.sh NAME --fresh (use LANE=b for b only).
Test pad. Zero dropped inputs. Reviewed split views at two-second intervals.
Each run exited. Times are video times. No full run or online launch.

- quay12_20261212_225254_19948 default, 4 steps, 2436 inputs, 1032 frames.
  13 s opposite doors, 35 s truck by the rail, stationary. Failed earlier at
  the projecting rail. Now must reach z < -673 and stay short of -679.
- rock12_20261212_225700_15884 b, 4 steps, 2137 inputs, 1031 frames.
  19 s basin and boats, 35 s stopped at crane. These two approaches do
  not exhaust off-road paths. Neither advances the story.
- gap12_20261212_230042_14940 default, 3 steps, 3690 inputs, 859 frames.
  Truck pre-turned -1.48 rad about its front axle in test setup only. Actual
  drive from -642 through gap to -696.96, 25.6 L, end_f3. 22 s clearance.
  The line 25 cm to the right previously caught the body. No lifting claim.
- coast12_20261212_230242_20208 b, 3 steps, 18832 inputs, 2435 frames.
  Story jump end_e starts full. P2 passenger and Naresh seated. 1092 m to
  harbour, 65.5 L, village objective, no fuel_low flag. Does not replay #11.
- appdata/legacy12.log, headless step_jumps, 11 passed, zero failures.
  Old decoy scenarios/bundles and named F3 and v8 decoy walks select legacy
  world. Keep these checks distinct from harbour evidence. No checks retired.

Review montage appdata/videos/harbour12.mp4, 1100 frames, 25 fps with audio.
Unsped excerpts coast12 91-97, rock12 13-21 and 30-38, quay12 29-38,
gap12 17-30. Inspected both views including captions.

## Workshop controls, normal speed

Same command below with the walk name substituted. For the default lane
omit LANE entirely. All runs on private test desktops. Pad input emulated.

- workshop12_20261212_222716_3832, b. Ten steps, 190 inputs, none dropped.
  Hand wind the box cart to I, queue II for the axle trolley, signal, pause,
  F6, advance both, F7, finish once, then order Home. Inspected both views
  every two seconds in appdata/videos_b/workshop12.mp4, 34.84 s.
  05 s box cart, 09 s select II, 12 s pause, 16 s restore, 22 s arrival,
  25 s Home. Naresh now reaches the left side by the handle.
- turn12_20261212_222716_12220, default. Five steps, 121 inputs, none dropped.
  Hand winding alongside Naresh keeps the normal rate.
- pull12_20261212_222601_15180, default. Four steps, 31 inputs, none dropped.
  Repeated manual release and full travel after adding both lanes.
- return12_20261212_222159_2120, b. Four steps, 73 inputs, none dropped.
  Solo overshoot, reverse to I, switch with Tab, II on the other cart, Home.
- Negative controls via --method-fixture on the private recorder. Default
  workshop12_20261212_222510_10248 with workshop_short_stop failed Hand wind
  to I and hold beyond it. Lane b turn12_20261212_222510_17240 with
  workshop_double_turn failed One drum rate for two operators.

## Workshop manual pull, normal speed

GYM=workshop LANE=b NO_MAKE=1 bash tools/record_walk.sh pull12 --fresh
passed four steps on a private test desktop. Run pull12_20261212_221812_14424,
31 inputs, zero dropped. P1 starts aimed at the winch. Hold E for 3.2 s,
release for 1.96 s, resume to full travel. Checks include wheel angle,
platform position and shortening cable. The first handle obscured the load
in P1's view, so the handle moved left and P1 now stands slightly right.
Both views inspected in appdata/videos_b/pull12.mp4 (20.48 s) and
appdata/pull12.jpg. Pull 6.56 s, release 9.76 s, resume 11.72 s.
Godot reported five resources in use at exit after recording. No wider tests.
Manual pull only. Workshop/Winch drives Workshop/Platform via _pull(amount).

## Crane gym, normal speed

Use GYM=crane NO_MAKE=1 LANE=b bash tools/record_walk.sh <walk> --fresh.
See TESTING_METHOD.md for isolation. Each JSON step names its required result.
The leading four walks use the game test pad. Solo and camera walks use keyboard.

| Walk | Required work | Evidence |
| --- | --- | --- |
| lift12 | Enter, rig rear, lift, hold, lower, detach and leave | 210543_17376 |
| handling12 | Lift plus wind, braking, capacity, balance and relocated cargo | 211720_15228 |
| cab12 | Shortcuts and panel, wiper, three horn bursts, swap operators | 212950_6084 |
| crane12 | Clean signals and partner truck lift | 215242_15932 after view fix |
| cranesave12 | Tab, orders, restore raised truck and swinging pallet | 213919_1696 |
| craneview12 | Wheel before entering, map before restoring, aim after both | 214846_19480 |

Negative controls, one per run. crane_false_stop failed Coast toward the ballast,
crane_drop_on_load failed Reload suspended truck, crane_stuck_wheel failed Cab
releases wheel, crane_stuck_map failed Reload frees view. See appdata/overlayproof.jpg
for the last pair. Viewer errors use tools/test_spectator_tick.ps1 in both copies.

## Earlier command playground

All walks use the live game, normal speed, no online session. Start the isolated
naresh gym with GYM=naresh bash tools/run_test.sh live inside hidden Git Bash
and wait for [test desktop] and [live] ready before sending a fresh walk.
Each name below is tools/live/<name>.json. Controller input uses the existing
gamepad adapter. Station walks set starting positions before the timed actions.
Use fresh games for separate measurements. All launched game processes are
muted, with the read-only viewer minimized on the taskbar.

| Walk | Evidence | Check |
| --- | --- | --- |
| first12 | 164715_20840 | Both views, original point, delayed launch and arrival while both move |
| manual12 | 164248_364 | Try locked control, release shutter, slide pin, turn, return and reopen |
| direct12 | 165525_21344 | Fresh list with no discovery gate, both humans working during lift |
| reuse12 | 165632_2524 | Save list, recall and assign fresh targets, repeat lift |
| orders12 | 164804_19892 | Go, blocked work, handover, correction, pause, save, advance, restore, one retry, raised cargo |
| solo12 | 165035_18288 | Tab preserves shutter hold and transfers planning |
| edit12 | 165131_15992 | Template targets, replacement across reload, cap, remove, cancel |
| follow12 | 165203_19072 | Preserve Follow after blockage, correction and reload |
| hold12 | 165552_3944 | Reorder, hold, wait for signal, release |

Evidence paths are appdata/playtest/FindingNaresh/live/points/<walk>_20261212_<suffix>.
The recording uses GYM=naresh NO_MAKE=1 bash tools/record_walk.sh orders12 --fresh.

## Final take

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

## Regression controls

Each fixture was run separately with ARGS=--method-fixture=<name> and failed at
the stated check. The same checks passed without fixtures. Logs in appdata/<name>.log.

| Fixture | Walk | Expected failure |
| --- | --- | --- |
| gym_lose_replace | edit12 | Replace survives a reload |
| gym_forget_leader | follow12 | Blocked work retains leader |
| gym_lose_follow | follow12 | Restore work and leader |
| gym_lost_load | follow12 | Restore work and leader |

- workshop_wrong_side, default workshop12_20261212_222829_15664 failed Signal and let Naresh reach the drum.
