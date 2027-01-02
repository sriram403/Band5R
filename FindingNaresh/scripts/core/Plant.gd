class_name Plant
extends RefCounted

## Planted bugs, for proving #6's checks (the test method, notes/method_research/
## FINAL.md port step 8: every check is seen to FAIL on its bug and PASS on the
## clean game). Test only: every plant is off unless the game is started with
## --method-fixture=<name>[,<name>...] (tools/method_run.sh FIXTURE=...). The
## game reads them only at the line each plant breaks; nothing judges by them.
##   walk_wrong_feet  the windmill's feet lift on the side it leans to (r3_walk STONES)
##   walk_butt_any  a butt swings a leg that stands on the ground (r3_walk STONES)
##   walk_stiff     a butt never swings a leg (r3_walk STONES, CABLE, ALONE)
##   walk_tab_holds the one TAB left at its lever gives full wind, not gentle wind (r3_walk ALONE)
##   walk_soft      it falls on somebody and nothing happens to them (r3_walk SILLY)
##   walk_cars_blind  cars do not see it on the road (r3_walk SILLY)
##   walk_through_cars  its feet go through cars (r3_walk SILLY)
##   jam_early      a jam between P2's house and the windmill may stand before the two have met (r5_whole)
##   rush_stays     the fast car that comes while the driver looks away keeps that speed for good (r3_rhythm FAST)
##   past_scolds    a driver who told the van to go past complains when it does (r2_words PAST)
##   van_unseen     a driver in a jam does not notice the van behind him (r2_words GATE)
##   card_all       the wave card draws every sign, whether it works or not (r2_words CARD)
##   title_cut      New game cuts to the player instead of gliding (title)
##   passing_rams   a fast car that just clears the van beside it rams it all the same (l16_headon TURN, case 1)
##   p2_mouth       a queue stands across P2's drive (l17_queue)
##   nails_one_verge  cars know one verge only at the nails, whatever the van stands on (r2_nails)
##   nails_speed    cars at the nails believe the speed the van reads, though it stands (r3_queue speed)
##   nails_far_verge  a van on the verge more than 34 m past the nails counts as out of everybody's way (r3_queue speed)
##   nails_lean     nobody pulls the handbrake of a van that leans on a car (r3_queue loose)
##   nails_box      cars drive onto the verge at the nails with no room to leave it (l17_queue)
##   van_box        the van is one solid box again, thrown things bounce off its open back (l16_shell)
##   second_dumps   second put in with the engine revved up is not slipped: it dies on a hill (m1_hill)
##   dead_rolls     a dead engine in gear does not hold the van on a hill (m1_hill)
##   nails_bend     the nail truck may meet a van behind another car in the middle of the bend (l14_nails_busy)
##   nails_no_back  the nail truck never starts again further back for a van out of a jam (l14_nails_busy)
##   hold_runs      the bar of a hold runs round by itself, whatever the job does (l15_hold)
##   climb_jumps    0.1 s of the way into or out of a seat is left out (l15_doors puts it in)
##   door_brush     who gets in from right before the door does not wait for it: its edge brushes past the eyes (l15_doors)
##   door_late      the cab door opens at a third of its speed (l15_doors puts it in)
##   no_join        the house and van stay thousands of separate pieces (home_cost)
##   block_gone     the closed roads at the start stand open (home_block)
##   sunny_start    the opening sky is half clear again (weather)
##   ww_no_block    the glass pipe never plugs
##   ww_kick_any    any turn of B clears the plug, however weak
##   ww_clot_stays  the small clot never shoots through the glass
##   ww_clot_unsaved  a save puts the small clot back
##   ww_no_marks    no scratches, no old splash
##   ww_needle_sinks  steady pumping on the overflow can't lift the needle
##   ww_hint_tells  hold H gives the kick away
##   ww_solo_drop   the needle falls at once after TAB
##   ww_shutter_stays  a reset leaves the shutter open
##   ww_block_unsaved  a save forgets the plug
##   ww_hiss_on     the split hose hisses on at full strength with the engine off
##   ww_hint_all    hold H gives the whole water works solution at once
##   ww_goal_stuck  the goal says the engine is boiling until the tank is full
##   ww_text_lost   the full tank's text wipes the turbine's off the screen
##   ww_sign_low    the tanks' names sit behind their sight glasses
##   ww_jug_house   no jug: only P2's house is named
##   ww_quiet_turn  a valve turned under pressure with the blue tank empty says nothing
##   ww_hiss_text   split hose: wait until the hissing stops (it never does)
##   ww_pump_on     the pump asks for more after the tank is full
##   ww_jug_word    an empty oil can is called the jug
##   noise_far     hums nobody can hear are worked out again (mast_fps)
##   noise_bursts  every hum fills its whole buffer at once again (mast_fps)
##   far_detail_off  every far-off board and rail is drawn again (mast_fps, far_detail)
##   nails_lorry    the Lorry comes up through the nails and shuts both ways (l14_nails, L14_PART=long)
##   nails_van_far  cars at the nails stop for anything while the van drives, however far off (the same)
##   nails_slot     whoever is round the nails drives into the back of the file standing there (l14_nails)
##   late_detail_off  the van, the people and the jams throw a shadow for every knob again (l14_fps)
##   far_join_off   far places are drawn piece by piece again (far_join)
##   phone_line_early  the phone line stands beside the tarp at the very start (l15_phone)
##   phone_reads_all  one opened chat marks every chat read (l15_phone)
##   no_store_outline  the jack's and the wheel brace's places do not show (l15_phone)
##   fast_one_full  the fast car can't come while home's side track is full (l5_traffic)
##   signal_blind   nobody sees the van's indicator (l6_overtake)
##   driver_cuts    the test driver aims straight at a point ahead and so cuts every bend (l16_headon)
##   turn_locked    an oncoming driver never makes room for the van that turns across his lane (l16_headon)
##   jam_stays      cars nose to nose never back out (l6_jam)
##   soft_view      the 3D picture is drawn at 1600x900 and blown up again (sharp)
##   old_mirrors    the driver's view is not made to take in all three mirrors (l16_mirrors)
##   stale_thoughts a thought stays when it is no longer true (l14_thoughts)
##   wheel_is_pad   a racing wheel or a virtual stick counts as a gamepad (controls)
##   menu_wheel_values  the mouse wheel changes the settings' values again (l13_menu)
##   swap_press     a key held while the devices change hands, or that ended the pause, is a new press (l12_devices)
##   far_join_stale a moved piece stays in the joined far copy (far_join)
##   mast_cloud_early  the storm cloud stands at the far tower from the start of the game
##   zone_first     a zone in the air before a thing on the ground keeps the crosshair (l12_items)
##   puddle_buries  a roll of tape lies under the puddle off the road (l12_items)
##   water_keeps    a thing sunk in the river stays there (l12_items)
##   roof_far       a thing that rode on the van's roof goes back to where it was thrown (l12_stuck)
##   roof_keeps     a needed thing out of reach on a roof stays there (l12_stuck)
##   opening_stays  driving on past P2's house leaves the opening open (l12_stuck)
##   safe_far       a thing lost after a carry goes back to where it first lay (l12_items)
##   safe_in_air    the safe place is taken in mid-air, over water too (l12_items)
##   safe_in_body   a rescued thing is put into the body of whoever stands there (l12_items)
##   van_teleport   into and out of the van's back and its chairs at once, as before List 16 (l16_walk)
##   no_reach_under crouched by the van, its skirt keeps the hand from what lies under it (l12_items)
##   door_needs_hands a door does nothing for whoever carries something (l13_hands)
##   carry_jams     a thing carried by one catches on frames, leaves and the van (l13_hands)
##   ball_thin      a snowball hits only what its own 9 cm touch (l13_hands)
##   arm_torn_in    turned into a wall, a thing carried is torn in at 30 m/s, not drawn in ahead (l13_hands)
##   falls_through  a big thing thrown hard may go through the ground (carry; now and then only)
##   snag_at_once   a thing taken at the end of the reach is let go again at once (l12_items)
##   mast_van_lure  the mast's generator sounds like the van's engine
##   mast_light     the storm keeps the light down after the mast is done
##   mast_dish_low  the dishes hang under the deck again
##   mast_ladder_strike  lightning strikes with someone on the ladder
##   mast_call_lost  a save forgets the radio call
##   mast_pin_wind  the wind moves a pinned dish
##   tunnel_flee   a flare sends the watcher into the wall
##   tunnel_flash  storm lightning lights the tunnel through the rock
##   tunnel_deaf   ignore gallery distractions
##   tunnel_crush  let the gate fall through the van
##   tunnel_echo   ignore the quiet reply
##   tunnel_solo   forget parked actions on reload
##   tunnel_grip   restore the helper without the first tick of holding
##   tunnel_box    use the origin for the striker during setup
##   tunnel_replay keep an empty case on replay
##   tunnel_route  leave the watcher without a route after the torch test
##   estuary_rail   no opening between road and dock
##   estuary_order  offer unusable hold command on catch
##   estuary_catch  parked wheel lets the bridge drift
##   estuary_chain  a taut bow rope releases
##   salt_phone     using the phone also drives the windbreak
##   salt_short     the visible beam stops at 99 metres
##   salt_chase     the far line ignores an escape after detection
##   stale_rejoin    the host keeps the previous joiner's controls after disconnect
##   invite_interrupt a Steam invite can replace offline play
##   heat_always     the van heats even when nothing is interested
##   fog_short       the fog ends 40 m short of the pass (as before #6)
##   seen_h2         Problem watches from hairpin 2 (the user's first ask)
##   hud_heat        the TEMP / COOL bars and "ENGINE HOT" stay up with it watching
##   lean_close      it leans in at the windows from 2.0 m: its face goes through the glass
##   fast_turn       giving up, it sets off before it has turned away
##   round_skip      under the net it gives up without going round the van
##   one_layer_net   the net is one see-through layer (the glass shows through)
##   keeps_interest  once it gives up it stays interested (the heat and leak go on)
##   no_fix          pouring water / coolant never clears "boiled dry"
##   no_power        after the fix the engine has no pull (it never gets over the pass)
##   seat_compare    hold-your-breath looks for a seat equal to the van (never matches)
##   endless_window  every window visit that gives you away restarts its search
##   leave_sees      once it gives up it still sees and takes people
##   jack_no_brake   the jack goes under without the handbrake: it jumps out part way up
##   jack_offset     the jack goes under 4 cm beside its mark (m1_jackplace)
##   jack_paint      the jack's painted shape is 5 cm beside the jack (m1_jackplace)
##   bubble_road     a speech bubble stands in the middle of the road for who drives (m1_bubbles)
##   bubble_big      bubbles are as big, wordy and long-lived as before (m1_bubbles)
##   leak_title      the drops are heard whoever is there, behind the title menu too (r2_van)
##   load_steps      every loading page shows the steps of building the world (r2_van)
##   no_hand         nobody's hand is seen on the misted glass (r2_van)
##   heater_cold     the heater knob never glows (r2_van)
##   leak_faint      a leak is silent and dark again, drips rarely, its puddle grows slowly (m1_leak)
##   leak_stays      a taped leak runs, sounds and warns on (m1_leak)
##   leak_sign_low   the leak sign sits in the back window's glass, and smaller (m1_leak)
##   no_breath_lock  B (the pad's handbrake) toggles the handbrake while you hold your breath
##   cap_text        the radiator's status text hides "Open the radiator cap"
##   marks_unsaved   the van's marks aren't saved
##   marks_pile      a jump back to the ghat keeps the old marks
##   needle_stuck    the dash's temperature needle stays put (GhatWatch H2)
##   free_coolant    coolant creeps up by itself during the encounter (GhatWatch H3)
##   stow_live       a stowed item stays a live body (left behind by a van stowed while awake)
##   tail_flush      the tail lights sit flush with the back doors (they flicker in and out)
##   no_listen       after the hot cap's yelp it comes straight back, no listening first
##   hold_through    holding on after the net is on starts pulling it back off
##   round_through   on its round it walks straight at a stop across the van (and sticks)
##   no_min_warn     when the van stops it walks on and comes at once, however close
##   fog_sees_far    in the ghat's fog it still sees people from ~40 m
##   wheel_unlinked  after a load the ramp loses track of its wheel in the hut (h1, found by a resumed walk)
##   stale_via       on its round it keeps a waypoint chosen elsewhere even when it lies across the van: taken
##                   to the nose by its own circling, it pushes at the van for good (the step-9 hang, 2026-11-25)
##   hud_box         the driver's key line and the warning line sit in fixed boxes again: long ones run past
##                   the split (trial 3, 2026-12-01)
##   keys_kb_only    the map tells the other player to take it off them with "(E)" only, a pad player too
##                   (trial 3, 2026-12-01)
## v8 (TESTING_METHOD v8, 2026-12-01: the stuck rule, the stuck picture, the creature call; proved by
## tools/method/prove_v8.py on the probe walk tools/live/v8probe.json; placed by PlayTest.v8_plant /
## creature_call, which do nothing without them):
##   rock_in_path    an impassable cup `rock_planted` round P1's line (the goal reachable round it)
##   rock_in_path_p2 the same round P2's line
##   naresh_wall     a closed pen `wall_planted` round Naresh's GO goal
##   creature_wall   a closed box `crate_planted` round the called creature
##   van_log         a log `log_planted` across the van's short drive
##   call_in_view    the creature call ignores P2's view (its spot can land in front of P2)
##   shed_patrol     VillageCreature2's old patrol leg through the net shed (FishingVillage._creatures); caught by
##                   PlayTest.t_patrol_legs (v8 fix round, 2026-12-01)
##   pacing_escape   (test code) MoverWatch's best-distance rule off: pacing wider / slower than the 2 s window (0-3 m)
##                   never fails; caught by PlayTest.t_v8_stuckrule pacing_3m / pacing_along (GPT gaps re-check #3)
##   far_box         (test code) a far creature boxed in where it stands (PlayTest.v8_box_far): the remote-creature walk
##                   tools/live/v8elsewhere.json must then show its ELSEWHERE report (v8 fix check, 2026-12-01)
##   wall_deadline   (test code) expect deadlines back on max(wall, game) (LiveControl._w_el); caught by the busy-PC
##                   walk tools/live/v8deadline.json (v8 fix round)
##   until_ignores_fail (test code) a walk's `until` wait no longer ends on a FAIL (LiveControl._do "until"): the run
##                   idles to the wait's max with the inputs cut; caught by tools/live/v8untilfail.json (2026-12-03,
##                   found by idea test 2's stale plant)
##   wait_frames     PlayTest.wait() back on the frame clock (ignores the test speed: k x s game s at k);
##                   v8/tspeed_walk, proved by the short 2x wait in PlayTest.t_v8_wait
## The test speed (2026-12-01: every wait shorter and every mover faster by one factor, Engine.time_scale;
## proved by tools/method/tscale_diff.py, 1x vs 2x in the ghat gym; each plant only shows at 2x):
##   pc_clock        every game timer back on the PC's clock (GameClock.ms = Time.get_ticks_msec, as before)
##   walk_frames     a player's walk paced per frame, not per second
##   stop_frames     Problem's stops round the van timed in frames
##   frame_push      a small sideways push on every loose item, sized per frame, not per second
##   hold_frames     pulling the net on / off timed in frames
## The user's desktop (2026-12-01: "tests take over my mouse and keyboard and pop in front"):
##   gym_forget_leader  forget who to follow when work is blocked
##   gym_lose_follow    forget to resume following after restoring work
##   gym_lose_replace   restore the editor in insert mode instead of replace
##   gym_lost_load  skip restoring the suspended load when loading a training checkpoint.
##   late_test_input  delay test mode until after gym startup. Boot refuses the attempted capture.
##   focus_grab      focus_check.sh simulates a foreground sample without taking desktop input.
## #7, the coast watchtower (notes/watchtower/spec.md; proved by tools/method/prove_cw.py, each plant alone):
##   jump_at_tower   L0: the Puzzles jump's old placement (both at the tower's middle, the van at its ramp)
##   jump_no_kit     L0: the jump skips the kit (P2's binoculars, P1's map and napin)
##   jump_bright     L0 (found building, cw_jump_mood): the jump leaves the mood at 1.0 (the lay-by never reaches 0.62)
##   no_dunes        L1: the dune ridge and the casuarina belt not built (the sea shows from the ground)
##   belt_tall       L1: the belt's trees 32 m tall (they block the deck's view; 22 m, the spec's, never did)
##   no_tower_lane   L1 (found in the deck picture): no lane felled to the lighthouse (a pine hides it from the deck)
##   no_corner_stop  L2: the keeper walks through its corners (no stop, no look out)
##   no_sweep        L2: at a corner its head stays with its body (no sweep)
##   looks_back      L2: the corner sweep swings 150 deg round to the way it came
##   sight_body      L2: its field of view from its body, not its head (as before)
##   fov_wide        L2: a 340 deg field of view (calibrated: the spec's 250 deg can't see 0 / +-30 deg behind)
##   sees_up         L2: no 35 deg limit looking up
##   round_reversed  L2: the round walked the other way (K1 -> K4 -> K3 -> K2); caught by cw_round_corners (job 2: the
##                   ramp's window stays as long, the round being symmetric about the ramp)
##   head_inward     L2 (job 2, tried for cw_ramp_window): on its legs its head looks 60 deg in at the tower; the
##                   window stayed 63 s (the ramp's slab hides anyone on it from the front): not a window plant
##   round_small     L2 (job 2, tried for cw_ramp_window): the round's front leg 12 m before the ramp's foot; the window
##                   still 31.5 s (need 11.6): not enough. cw_ramp_window has no proving plant yet (uncertified)
##   keeper_blind    L2: it sees nothing (sight 0)
##   keeper_fast     L2: it walks its legs at 3.0 m/s
##   spawn_any_story L2: it wakes at any story step (the old rule)
##   no_ramp_funnel  L2: no funnel on the ramp (a chase goes straight at you through the rails)
##   cover_low       L1: every hiding spot's cover half as tall
##   peek_blocked    L1: every cover 2.5 m tall and 1 m wider (no peeking past it)
##   first_far       L1: H1 15 m from the van
##   spot_on_round   L1: B3 moved onto the road-side line of the round
##   float_boat      L1: the upturned boat 0.5 m above its logs
##   rows            L1: the old four grey blocks back, in a line at even spacing
##   sign_post_front L1: the sign's post in front of its card (crosses "take one")
##   boxes_row       L1: the three boxes in a row on the ground, not stacked
##   mist_thick      L3: the mist's fog ends at 300 m (the lighthouse gone from the deck)
##   beams_body      L3: the eye beams fixed to its body, not its head
##   beams_off       L3: the beams never show (strength 0)
##   beam_collide    L3: a collision body inside each beam
##   beam_zfight     L3: each beam solid with a second solid beam a hair off it (z-fighting)
##   beam_hard       L3 (job 4, found in job 3's gulls picture): the beams as job 2 made them: bright to their very
##                   silhouette and cut off where they meet the ground or a trunk (pale slabs with hard straight edges)
##   box_wide        edge 3 (job 4): every cardboard box 1.7 m wide (a box left on the 1.8 m ramp blocks it)
##   load_keeps_deck edge 6 (job 4): a mid-puzzle save loads where it was made (on the deck, the van far off)
##   reset_keeps_pile edge 7 (job 4): a jump back to the tower leaves the boxes where they were (on its pile)
##   keeper_follows_naresh edge 9 (job 4): the keeper doesn't keep its post (a Naresh near it draws it off its round)
##   beam_slab       L3 (job 4, my own slip on the way, seen in the gulls picture): the beams' slant glow capped at 6,
##                   so a beam pointed near you saturates into a flat bright slab
##   box_seen_far    L4 / L7: a still box seen from 10 m (not 3)
##   box_ignored     L4: a box moving in its view is not seen
##   box_caught_takes L4: caught in a box you are taken (the old rule), the box left where you were
##   carry_sees      L4: carrying a box it still sees and takes
##   box_spawn_new   L4: a caught box is replaced by a new one at the stack (four boxes)
##   box_dropped_where_caught L4: it leaves the box where it caught you (but counts it as piled)
##   map_goes_with   L5: taken with the map, the map stays yours (nothing falls)
##   map_pickup_dead L5: the fallen map has no "Pick up the map"
##   map_text_desk   L5: the fallen map's text says it is on the desk at P2's
##   map_desk_too    L5 (review #9): the desk at P2's gives out the map while it lies on the pile (two maps)
##   both_wake_far   L5: both taken, you still wake at the drop points (the both-rule off)
##   drop_inside     L5: taken by the tower you wake at the tower itself
##   box_partner_off L7: no "Put the box over P2" (box your partner gone)
##   both_text_stale L5 (found in the both-taken picture, job 2): the partner taken a moment earlier is moved to the van
##                   but their own take still says "You wake up on the ground by the pass"
##   box_head_out    L7 (found in the partner picture, job 3): the avatar never squats, so a boxed player's head shows
##                   above the box (and a crouched one looks standing)
##   ramp_slow       L2 (job 3, the one climb-side try for cw_ramp_window): the ramp lets you climb only at a
##                   crouch's pace
##   creak_off       L6: two on the ramp never creak
##   creak_single    L6: the ramp creaks for one player too
##   creak_silent    L10: the creak is heard by the keeper but plays no sound (and logs none)
##   gulls_silent    L6: the gulls flush without a sound the keeper can hear
##   gulls_far       L6: their screech carries 200 m (heard from the front leg)
##   gulls_pop       L6: they come back by appearing on the rail, no flight
##   gulls_tame      L6: only someone standing near scares them (no crouched, box or thrown-thing flush)
##   shell_lure      L6: a shell counts as a lure (0.35: it walks over to look)
##   shell_dull      L6: a thrown shell sounds the same on the partner, the van and the ground
##   throw_hits_self L6 (job 3, general): a thrown thing hits its own thrower as it leaves the hand ("Ow! A shell.")
##   shell_from_hand L6 (job 3): a shell flies parallel to the crosshair from the hand (it passes beside a partner 3 m
##                   off instead of hitting them)
##   under_ramp      L6 (job 3): the way to the ramp's foot goes straight, under the deck and the ramp (it sticks)
##   shell_rolls     L6 (job 3): the shells are little balls: one laid on a slope rolls away, clicking
##   stuck_at_entry  L6 (job 3): a chase up the ramp stops at the ramp's entry point (its feet under the funnel box)
##   leave_free      L8: starting the engine before the pin brings nothing
##   drive_free      L8: driving off from where the van stood (engine on since arrival) brings nothing
##   van_unseen      L8: a van moving close by / in its view goes unseen
##   drive_through_free L8 (review #2): driving on past the tower without stopping brings nothing
##   arm_parked_only L8 (review #2, the old rule): only a parked van (engine off) wakes the keeper, so a drive-through
##                   never meets it
##   trigger_on_idle L8: an idling engine after arrival brings it (arriving quietly is punished)
##   keeper_keeps_van L8: switched off, it never loses interest
##   heat_near_only  L8: the van only heats while it is within 60 m (drive away and it's over)
##   no_leash        L8: it follows a running van anywhere (no 150 m leash)
##   pin_no_release  L8 / L9: a good pin doesn't end van mode
##   leave_after_pin L8 / L9: after a good pin, starting the van still brings it
##   pin_old_rule    L9: the old rule: any pin within 300 m of Bessi beach counts
##   pin_any         L9: any pin counts
##   pin_one         L9: one player on the deck is enough
##   pin_unseen      L9 (review #7): nobody has to find the lighthouse through the binoculars first
##   pin_in_sea      L9 (review #1): a pin in the sea near the lighthouse counts
##   pin_tiny        L9: the good pin's circle is 5 m (unreadable on the map)
##   lighthouse_on_map L9: the deck puts the lighthouse on the map
##   keeper_stays    L9: after the pin it stays on its round
##   to_beach_old    L9: 'to_beach' is not done by the lighthouse
##   pad_no_zoom     L9: P2's pad doesn't zoom the map
##   bino_label_low  (job 3, general): the binoculars' zoom label sits on the HUD's controls line (split screen)
##   note_missing    L10: no note from Naresh at the lay-by
##   tower_keys_kb   L10: the watchtower's texts name keyboard keys only
## Adoption part A (notes/adopt/adopt_spec.md §5 + §12; proved by tools/method/prove_cw.py, each plant alone):
##   shell_in_chimney A1: the shells' push out of solid pieces skipped (TowerShell4 back inside the chimney)
##   nav_no_trees    A2: NavPatch skips the scatter tile shapes (trunks and rocks out of the map)
##   nav_tight       A3 (test code): the player's routed profile radius 0.30, less than the body (the path grazes)
##   keeper_no_nav   A4: the keeper's agent never set (today's straight steering)
##   keeper_wrong_map A4 (F2): the keeper's agent bound to another map (the player's, else the world's default)
##   nav_round_wide  A4: the keeper's profile radius 2.0 (r1: NOT reached on the final code, kept: the keeper ignores
##                   the margin by design; removing it needs the user's OK)
##   keeper_no_lastbit A4: the keeper holds at its map's nearest point when its route is used up (no last bit
##                   straight): its round stalls at K4, 0.6 m inside the patch's edge margin (found 2026-12-03).
##                   r1: the round no longer reaches it (fix 2 masks it); r1b: its own scene cw_lastbit catches it
##   keeper_nav_slow A4 (r1b): the keeper 5 % slower while its map is bound (keeper only; the round's time check)
##   keeper_offmap_drag A4: the keeper standing off its map is steered onto it by the agent (not its ordinary way):
##                   dragged sideways into the tower's slanted leg on its K3 -> K4 leg (found 2026-12-03)
##   keeper_no_offpatch A4 (U4): a target off the mapped patch -> the keeper stops at the map's edge (not chosen)
##   nav_lastbit_any A5 (test code): a routed walk's straight finish at any distance (an unreachable goal walked at)
##   nav_lastbit_off A5 (test code): no straight finish (a goal inside the map's margin is never reached)
##   nav_query_early A6: NavPatch queries a map before the engine says it changed (an engine error)
##   nav_leak        A6: NavPatch.free_all frees nothing (maps and regions leak)
##   sidestep_full   A8: the keeper's side-step at the speed it was going (TAKE: ~11 m flung)
##   sidestep_no_lift A8 (r1c): a side-step starts where the keeper stands (no 3 cm lift): caught on the height-map
##                   ground beside the chimney it can't move at all (pinned 3 / 5, found 2026-12-03)
## Adoption F1 (notes/adopt/build_F1.md; test code, proved by prove_cw.py rows nav_held / cw_nav):
##   box_contact_ignored F1: a routed leg reads the player's own slide collisions only (the held / worn box's
##                   contacts not counted: the old observer)
##   observe_skip_on_shot F1: a picture taken inside the observation loop suspends it while physics goes on (the old
##                   pause: the routed leg's first-contact picture and the chase's 8 side pictures awaited in the loop)
## Adoption F2 (notes/adopt/build_F2.md; test code, proved by prove_cw.py rows nav_held / cw_place):
##   instant_turn    F2: the test's players face their aim directly (yaw / pitch written every tick: the old routed
##                   walk, shell aim and look), no look input sent
##   box_obstruct_ignored F2: a routed leg never flags the held box as obstructed (far from the hands, not closing in)
## Adoption C1 (notes/adopt/build_C1.md; test code, proved by prove_cw.py row nav_clear):
##   carry_profile_off C1: a routed leg asked for the "carry" profile routes on the player's body profile instead (the
##                   old carry: the box, held out right in front, brushes the barrel by the chimney)
## #8, "The photo" at Bessi beach (notes/photo/job4_checks_and_plants.md; proved by tools/method/prove_photo8.py):
##   p8_van_on_prom    DevMenu._photo_jump() parks the van on the promenade near photo_spot instead of bessi_van_park
##   p8_photobomb      Bessi._take_photo() skips hiding the camper van, players and tags before PhotoCamera.take()
##   p8_no_ledge_req   Bessi.evaluate_shot() ignores the ledge height check (on_ledge = true always)
##   p8_decoy_matches  Bessi.evaluate_shot() accepts Decoy 1 / ignores cross_aligned (decoy looks like a match)
##   p8_phone_overlap  PhonePanel._update_handset() reverts handset position.y to 60.0 (overlaps top _note banner)
##   p8_no_battery_drain PlayerRig.take_camera_photo() skips deducting 0.04 battery on snaps during #8
##   p8_reload_resets_bat SaveGame.apply() resets P2's phone_battery to 0.16 instead of restoring saved battery
##   p8_old_auto_spot  Bessi._photo_story() restores old solo 1.2 s auto-trigger on photo_spot (ignores buried button)
##   p8_no_dazzle      PlayerRig._trigger_camera_fun_effects() skips apply_flash_dazzle(2.0)
##   p8_no_surf_push   Bessi._update_surf() skips pushing the wading player inland (nudge)
## #9, "The Five Roses" at Bessi beach (notes/roses_neon/job3_checks_and_plants.md; proved by tools/method/prove_roses9.py):
##   r9_jump_wrong_spot     DevMenu._roses_jump() parks the van near photo_spot instead of bessi_van_park
##   r9_corridor_blocked    LevelScatter._in_roses_corridor() & LevelPlaces._beach() ignore the footprint corridor skip
##   r9_old_bridge_order    Roses._symbol("ramp") builds the old flat bridge-pier shape with no angled ramp or jump-arc
##   r9_fifth_rose_blob     Roses._bring_bloom_down() leaves the Base plinth unretracted, bloom high & naresh_seat elevated
##   r9_camp_packing_blocks Evidence._camp() sets Naresh's packing target right next to Evidence_notebook (< 0.8 m)
##   r9_no_sand_crust       Roses starts with SandCrust hidden / already clean (no crusted carvings)
##   r9_no_seal_req         Roses._player_on_seal() bypasses standing-on-seal requirement and step-off reset
##   r9_no_hold_timeout     Roses._tick_mist_relay() skips the 16 s warning and 22 s hold-surge pop
##   r9_no_wrong_blast      Roses.touch() skips knock-back and smoke whiteout on wrong-order touch
##   r9_reload_drops_brush  Roses.after_load() erases rose_brushed_ramp & rose_brushed_wave on mid-puzzle reload
##   r9_no_whistle_hear     PlayerRig.do_whistle() skips Hearing.emit("whistle") and Naresh.react_whistle()
##   r9_no_naresh_pose      Naresh.react_camera_pose() returns early (no camera pose or "Get both of us!")
## #10, "The store shutter" / "Chai for the Shutter" at Bessi Stores (notes/shutter/job3_result.md; proved by tools/method/prove_shutter10.py):
##   s10_jump_van_behind    DevMenu._shutter_jump() dumps the van on the hillside behind the store instead of bessi_van_park
##   s10_pot_leaks_counts   BessiTasks.pot_status_prompt() leaks ingredient names/counts into the pot prompt (violating Q3=B)
##   s10_no_boilover        BessiTasks._update_stove() fails to boil over & scorch past BOIL_OVER_S (11 s, violating Q2=B)
##   s10_any_tea_wins       BessiTasks.evaluate_tea() falsely accepts salty/wrong tea as perfect
##   s10_ignore_boil        BessiTasks.evaluate_tea() falsely accepts raw/unboiled tea as perfect
##   s10_no_runaway         BessiTasks._finish_taste() skips sending Naresh running away after drinking bad tea
##   s10_whistle_ignored    BessiTasks.on_player_whistle() ignores whistling while Naresh is in runaway
##   s10_no_full_lift       BessiTasks._finish_taste() leaves shutter_max_lift stuck at crouch height (1.28 m) after perfect chai
##   s10_no_bench_finish    BessiTasks._on_bench_interact() & _n1() fail to unpack crate / refill torches on BatteryBench
##   s10_reload_trapped     BessiTasks._sync_store() skips Q6=A mid-shut-in reload safety reset (leaves players trapped inside)
##   s10_no_solo_step       PlayerRig._walk() disables solo TAB inactive-partner follow-step during 2-man heavy carry
## #11, "The upturned boat" at Bessi beach (notes/boat/job3_result.md; proved by tools/method/prove_boat11.py):
##   b11_skip_rope          BessiTasks.boat_prep_ready() allows heaving while bow mooring rope is still tied
##   b11_skip_sand          BessiTasks.boat_prep_ready() allows heaving while wet sand berm is still banked
##   b11_tuck_unpried       BessiTasks.tuck_roller() allows tucking palm rollers without prying hull rim up first
##   b11_no_wrong_side      BessiTasks._n2() skips sending Naresh to the seaward (wrong) side on first boat command
##   b11_no_naresh_splash   BessiTasks._n2() skips splashing Naresh on the sea side during wave surges
##   b11_ignore_wave        BessiTasks.attempt_heave() accepts dry-sand heaves outside the wave surge window
##   b11_no_roller_pop      BessiTasks.attempt_heave() skips popping 1 palm roller loose on a dry-sand heave mistake
##   b11_boat_floats        BessiTasks.attempt_heave() slides hull horizontally at inland y instead of hugging the sloping beach
##   b11_no_gull_scatter    BessiTasks._finish_boat_launch() skips scattering the 3 perched sea-gulls on Heave 3
##   b11_freeze_release     Re-pin the exposed drum mid-drop or mid-throw before heave three
##   b11_no_bowl_hit        FuelDrum._physics_process() skips bowling hits on partner, Naresh, and the van
##   b11_no_fuel_gate       BessiTasks._n2() / Story / StormFront skip the >= 20 L van-fuelling gate before StormFront starts
##   harbour_block_van Keep pacing in the path of the departing van.
##   harbour_box_trap Restore the blocked aisle to the workshop.
##   harbour_repeat_trap Reawaken the patrol after the basket rescue.
##   harbour_forget_rescue Lose the safe return on reload.
##   harbour_lost_call Give an ordinary whistle reply on the tower.
##   harbour_final_whistle Never wander again after recall.
##   harbour_one_chance Forget the detour after finishing a job.
##   harbour_no_detour   Watch the bird without leaving the leader.
##   harbour_circle_rocks Let the walker orbit into the cliff by the crane.
##   harbour_silent_approach Skip the bird and memory during normal play.
##   harbour_instant_thought Wake the walker before players can interrupt.
##   harbour_hidden_patrol Put the patrol behind the truck again.
##   harbour_skip_basket Rescue through the deck just by standing below it.
##   harbour_hide_line     Put speech across the crane controls.
##   harbour_random_act    Allow a random act to interrupt a harbour wait.
##   harbour_auto_lift      A trolley approaching a grounded load lifts it by itself.
##   harbour_block_return   Put the box drum across the walk back from the axle winch.
##   F1 menu (t_menu_replay, t_menu_let_go, t_menu_landing):
##   butt_from_start       the head-butt works before the windmill taught it (l12_bonk)
##   windmill_flags_stay   #2 again keeps its story flags: the story runs on
##   ramp_flag_stays       #5 again keeps its story flag
##   harbour_no_reset      #12 again leaves the truck, winches and rescue as they were
##   mast_flares_stay      #16 again keeps the flares used
##   loose_stay            crates, can, shells and fish boxes stay where they were left
##   kit_stays             torches and phones stay empty
##   menu_no_let_go        a row leaves you on the ladder, in the crane, under the box
##   menu_old_landing      the old teleport: P2 in P1's view, faces to a wall
##   workshop_double_turn  A second operator can double the drum speed.
##   workshop_wrong_side   Naresh works opposite the handle.
##   workshop_short_stop   The catch accepts a near miss instead of seating exactly.
## Not bugs, the planted runs' time savers (test only): one_flat / one_corner
## run ghat_heat at one driving profile.

static var _names := {}
static var _read := false


## Every plant this game was started with (LiveControl writes them into a walk run's run.json).
static func all() -> Array:
	on("")
	return _names.keys().filter(func(k): return String(k) != "")


static func on(name: String) -> bool:
	if not OS.is_debug_build():
		return false             # v8 (GPT audit #14): plants act only in the dev (debug) build
	if not _read:
		_read = true
		for a in Args.user():
			if a.begins_with("--method-fixture="):
				for n in a.get_slice("=", 1).split(","):
					_names[n.strip_edges()] = true
	return _names.has(name)
