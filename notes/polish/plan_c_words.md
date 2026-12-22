# Plan C: words for the F1 menu (Dec 22 2026)

Plan only, nothing built. "Read" = seen in the code, the design page or the
test logs. "Suspect" = worked out, not seen running.

## 0. Rules for the build

- **Length:** a list row fits about 60 characters (seen in the tab pictures).
- **Change what is shown, not what the code looks up.** Read in PlayTest.gd and
  DevMenu.gd:
  - Tests find tabs by `TABS.find("Story")` and so on, and expect Story to be
    one step right of Travel. Give tabs a separate shown name, keep the order.
  - Tests find puzzles 1, 2, 3, 4, 5, 6, 7 by name. DevMenu line 1051 checks
    `e[0] == "The photo"`. Puzzle names 1 to 11 therefore stay as they are.
  - A test needs the storm row to contain "The storm is coming".
  - A test presses B on Travel and needs a row starting with B. There is one.
- **Story rows need their own short text in the menu.** The text in Story.gd is
  what players read on screen, so leave it alone.
- Drop "The" from place names, so pressing a letter finds them.
- P1 and P2 stay, the game uses them on screen.
- Every note is one or two short sentences: what it is, then where you start.

## 1. Window, tabs, bottom lines

| Where | Old | New |
|---|---|---|
| Title | DEVELOPER MENU | TEST MENU |
| Top right | F1 / Esc to close · the game is paused | Game paused. F1 or Esc closes this |
| Info line | game world · P1 near: Homestead · objective: ... · mood 1.00 · 90 fps | P1 is near Homestead · Now: ... · Light: bright day · 90 fps |
| Info line, test map | gym: crane | Practice map: Harbour crane |
| Button | Do it (Enter) | Go (Enter) on Puzzles, Story, Places, Practice maps. Do it (Enter) elsewhere |
| Help line | Left / Right: tab · Up / Down: pick · a letter: jump to it · Enter or double-click: do it | Left / Right: tabs · Up / Down: pick · Letter: find · Enter or double-click: go |
| Tab | Travel | Places |
| Tab | Story | Story |
| Tab | Puzzles | Puzzles |
| Tab | Van | Van |
| Tab | Spawn | Add things |
| Tab | World | Light and weather |
| Tab | Gyms | Practice maps |

## 2. Puzzles tab

| Old | New |
|---|---|
| Solo testing: TAB keeps holding: on / off | Playing alone: TAB keeps your hold (on / off) |
| Reset a puzzle and go there (heading) | Start a puzzle fresh |

Note for the first row: "TAB swaps players. When on, the player you leave keeps
holding what they held, and their screen says HOLDING. TAB back and let go to
release."

Last line of every puzzle note:
- Old: "Puts it back to how you first find it, sets the story to its step and
  puts you both there. Steps: notes/TEST_PUZZLES.md."
- New: "Everything is put back and you both start there." Only true once job A
  is built, so ship them together.

| # | Old name and note | New name | New note |
|---|---|---|---|
| 1 | The water works. Pump and valves; valve B slips twice. Reward: coolant. | same | One pumps, one turns the valves, and neither sees the other's side. Fill the blue tank for coolant. You start by the van at the gate. |
| 2 | The windmill. Hold the starter lever; head-butt the legs back... the napin... | same | One holds the lever, the other head-butts the sliding legs back. Then climb up for the map pin. You start in the van at the closed gate. |
| 3 | The barn maze. Optional (Valley Road): the guide up the silo, the walker in the hedges; snow from the middle. | same | Optional. One guides from the top of the silo, the other walks the hedges. Snow comes halfway. You start by the van at the barn. |
| 4 | The lookout boards. Optional (Ridge Track): pictures on the landmarks, the patrol's riddles, snowballs, the dials. | same | Optional. One finds pictures through the binoculars, the other solves riddles and sets the dials. You start at the lookout. |
| 5 | The ramp jump. Not a puzzle: the old ramp at the gap. 60 km/h... | same | Jump the river at about 60 km/h, then get your wheel out of the hut and back on. You start in the van on the run-up. |
| 6 | The ghat pace notes. Fog on the hairpins... You start in the van at J3. | same | Fog on the hill road. The passenger reads out the bends. Then something sees the van. You start in the van at the foot of the hill. |
| 7 | The coast watchtower. Sneak past the keeper on its round, climb the ramp, pin the lighthouse... | same | Sneak past the creature walking round the tower, climb up and pin the lighthouse on the map. You start by the van at the lay-by. |
| 8 | The photo. Only P2 has the photo: find where it was taken. | same | Only P2 has Naresh's photo. Find the spot and take it again. You start on the promenade. |
| 9 | The Five Roses. Sea-smoke rolls in and the five stone roses rise... | same | Wake the stones in the order of your trip. One holds a stone down while the other finds the next. You start at the dune steps. |
| 10 | The store shutter. Naresh holds the shutter, then slips and shuts you in... | same | Naresh holds the shutter, then shuts you in. Make his chai, get out and carry the battery crate. You start outside the store with him. |
| 11 | The upturned boat. An upturned fishing boat hides a 40 L fuel drum... | same | There is fuel under the boat. Free it, put rollers under it and push with the wave. You start on the sand with Naresh. |
| 12 | Fish truck. Get the van past the broken truck on the harbour road. (Table behind it: The fishing village (the decoy). Naresh as bait on the jetty; the roof key; his refuel mistake.) | The fish truck | A broken truck blocks the harbour road. Lift it with the crane and roll something under it, or find your own way past. You start by the van with Naresh. |
| 13 | The salt pans. Red light, green light with the gantry's watcher. | same | Cross open salt with something watching from a tower. Hide behind salt heaps or a moving wind screen. You start by the van with Naresh. |
| 14 | The swing bridge. Turn the span back across the estuary. | The estuary bridge | Turn the bridge back across the water with a boat tied to it. One works the wheel, one the rope. You start at the landing with Naresh. |
| 15 | The rail tunnel. The flood gate, the dark gallery, the flare gun, the push start. | The Last Lamp (rail tunnel) | A gate blocks the tunnel. One moves a lamp from the road, the other sneaks through the dark passage to raise it. You start by the van with Naresh. |
| 16 | The radio mast. The generator, the three dishes, Naresh's crank, the creatures. | Call Home (radio mast) | Point three dishes in a storm. One climbs, one works the hill, Naresh talks on the radio. You start at the foot of the mast. P2 has the flare gun. |

### Check of 12 to 16 (design sections 12 to 16 against the code)

- **12:** today's game is the harbour (`FishingVillage.use_harbour`). The decoy
  is only used online or with an old start option. The menu shows the new row
  through a special case (`_puzzle`). Keep that switch, or the online version
  gets the wrong words. Done = van past the truck and on the road.
- **13:** old note leaves out the wind screen on rails (SaltCart.gd: unfold it,
  pull the pin, ride the brake, rails broken halfway). Heaps alone still work,
  as agreed. Naresh can take the brake.
- **14:** old note leaves out the boat, stern rope, release chain and the
  parking catch (EstuaryBridge.gd). Named "The estuary bridge" in the design.
- **15:** old note misses the lamp, near and far bells and rail taps. The push
  start is optional, so it is out of the note.
- **16:** Naresh is on the radio now, though he can still crank. Old note misses
  the lightning, wire cage, earth switch and quiet / loud power (CallHome.gd).
- Online keeps the old 14, 15 and 16. The new notes describe local play only.
- 1 to 11 checked against each script's header, the hints and the menu's own
  start positions, not played.

Messages after picking: old "7. The coast watchtower: reset, the story at its
step, you're there." New "7. The coast watchtower is ready."

## 3. Story tab

Headings: "Quick" becomes "Skip ahead". "Jump to an objective" becomes the five
trip headings from Places. Number the shown rows 1 to 41 with no gaps, so the
fish truck is 30. The jump still uses the real step, only the number changes.

| Old | New | Note |
|---|---|---|
| Skip: end the opening | Skip the opening | Carry on as if you had met at P2's house. |
| Skip: the next objective | Skip to the next step | Moves the story on one step. You stay where you are. |

"Moves you" = does the row move you today. New note = what the side panel says.
Today's side panel shows the player hint plus "id: ...": drop the id and use
these.

| New # | Step (code) | Old text | New text | New note |
|---|---|---|---|---|
| 1 | read_letter | Read the note on the porch | Read the note on the porch | By the porch at home. |
| 2 | spare_can | Take the spare fuel can and stow it on the van's rack | Put the spare can on the van | At home, by the garage. |
| 3 | to_windmill | Drive up the lane to the windmill | Drive to the windmill | In the van at home. |
| 4 | windmill | The junction gate has no power. Get the windmill turning | Get the windmill turning | In the van at the closed gate. Puzzle 2. |
| 5 | napin | The ladder's down: climb the windmill | Climb the windmill | At the ladder, windmill turning, map pin still up there. |
| 6 | choose_road | Pick a road to Bessi: Valley Road or Ridge Track | Pick a road: Valley Road or Ridge Track | In the van at the junction, gate open. |
| 7 | refuel | Top up the tank - the pumps at Last Fuel are dead | Find fuel at Last Fuel | At the dead pumps, tank low. |
| 8 | pump_road | Follow Pump House Road north toward the river | Drive towards the river | In the van leaving Last Fuel. The hose bursts on the way. |
| 9 | coolant | The engine is boiling! Get coolant from the water works | Engine boiling: get coolant | By the van at the water works. Puzzle 1. |
| 10 | pour_coolant | Pour the coolant into the van's radiator | Pour the coolant in | At the water works, blue tank full, empty jug on the van. |
| 11 | to_bridge | Carry on north to the old bridge | Drive to the old bridge | In the van leaving the water works. |
| 12 | bridge | The bridge is gone, but someone left a ramp. Get the van over | Jump the river | In the van on the run-up. Puzzle 5. |
| 13 | wheel | Your wheel went through the hut's shutter. Get it back on | Get your wheel back | Over the river, by the hut, wheel off. |
| 14 | cross | Cross the river and drive on to the ghat road | Drive to the hill road | In the van over the river, wheel back on. |
| 15 | ghat | Up the ghat road to the pass. Fog on the hairpins | Up the foggy hill road | In the van at the foot of the hill. Puzzle 6. |
| 16 | hide_van | Something has seen the van. Hide it until it loses interest | Seen! Hide the van | On the hill road, just before it sees you. |
| 17 | ghat_fix | The radiator boiled dry. Fill it, then on over the pass | Fill the dry radiator | By the van next to a spring. The creature has gone. |
| 18 | to_tower | Over the pass towards the sea: stop at the coast watchtower | Drive down to the coast watchtower | In the van at the top of the pass. |
| 19 | tower | Something paces round the watchtower. Get up it without being seen | Get up the watchtower unseen | By the van at the lay-by. Puzzle 7. |
| 20 | stamp_beach | From the top: find the lighthouse at Bessi and put the napin on it | Pin the lighthouse on the map | At the top of the tower. P1 has the map, P2 the binoculars. |
| 21 | to_beach | Down to Bessi beach | Drive down to Bessi beach | In the van near the tower, lighthouse pinned. |
| 22 | photo | Find where Naresh's photo was taken | Find where the photo was taken | On the promenade. Puzzle 8. |
| 23 | roses | Wake the Five Roses | Wake the Five Roses | At the dune steps. Puzzle 9. |
| 24 | naresh | Someone is sitting in the fifth rose | Meet Naresh | At the open roses. |
| 25 | look_around | Naresh is packing up. Look around while he does | Look round his camp | At his camp while he packs. |
| 26 | batteries | Torch batteries for the dark road: in the store with the heavy shutter | Batteries from the store | Outside the store with Naresh. Puzzle 10. |
| 27 | drum | Fuel for the coast road: the drum under the upturned boat | Fuel from under the boat | On the sand with Naresh. Puzzle 11. |
| 28 | storm | The storm is coming. Everyone in the van, north on the coast road | The storm is coming: all in the van | By the van on the coast road with Naresh. |
| 29 | end_e | North on the coast road | Drive to the fishing harbour | By the van on the coast road, storm behind you. |
| 30 | village | Fish truck blocking the coast road | Get past the fish truck | By the van on the harbour road. Puzzle 12. |
| 31 | end_f3 | North on the coast road, to the salt pans | Drive to the salt pans | In the van past the truck, Naresh with you. |
| 32 | salt_pans | Open salt flats, and something on the old gantry watching the road | Cross the salt pans | By the van before the open salt. Puzzle 13. |
| 33 | end_f4 | North on the coast road, to the estuary bridge | Drive to the estuary bridge | In the van past the salt pans. |
| 34 | swing | The estuary bridge is swung open. Turn it back across | Close the estuary bridge | At the bridge landing. Puzzle 14. |
| 35 | end_f5 | Over the bridge and on, to the old rail tunnel | Drive to the rail tunnel | In the van over the bridge. |
| 36 | tunnel | A flood gate is down across the road in the old rail tunnel | Get past the tunnel gate | By the van in the tunnel. Puzzle 15. |
| 37 | end_f6 | Out of the tunnel. Up to the radio mast on the hill | Go up to the radio mast | In the van outside the tunnel. P2 has the flare gun. |
| 38 | mast | Point the mast's three dishes, as the plaque says | Point the three dishes | At the foot of the mast. Puzzle 16. |
| 39 | end_f7 | Down to the van, and take Naresh home | Take Naresh home | By the van near his home. |
| 40 | drive_home | Home along the West Road | Drive home in the sun | By the van outside Naresh's home. He is inside. |
| 41 | the_end | The end of part one | The end | In the van close to home. The ending plays. |

Message after picking: old "Objective: ... (you're at his camp)". New "Now: Look
round his camp." Do not repeat the place, the panel already says it.

The words used today after "you're at" (`STEP_PLACES`), if they are kept:

| Step | Old | New |
|---|---|---|
| photo | the south promenade beside the parked van | the promenade, near the van |
| roses | the dune steps by the Five Roses | the dune steps |
| naresh | the Five Roses | the Five Roses |
| look_around | his camp | Naresh's camp |
| batteries | the store | the store |
| drum | the upturned boat | the upturned boat |
| storm, end_e | the van, at the start of the coast road, pointing north; the storm is behind it | the van at the start of the coast road |
| village | the van, just short of the fishing village, on its last litre | the van on the harbour road |
| fuel | the net shed, open | (never shown now, leave) |
| salt_pans | the van, just short of the salt pans, Naresh in the back | the van before the salt pans, Naresh beside you |
| swing | the swing bridge's controls, the van by the bridge | the bridge landing |
| tunnel | the van inside the rail tunnel, short of the flood gate | the van in the tunnel, before the gate |
| mast | the foot of the radio mast (the van on the road below) | the foot of the mast, van on the road below |
| end_f7 | the van on the road to Naresh's home, him in the back | the van near Naresh's home, him beside you |
| drive_home | the van at Naresh's home, him at home, the West Road ahead | the van outside Naresh's home |

### 3b. Where the 26 rows that don't move you should put everyone

Put the placing in the menu (`go_to_step`), not in `Story.jump_to`: the watchtower
tests call `jump_to` directly and need players to stay where they are.

A step ends by itself when its goal is already met, so a careless spot skips the
row you picked. "Must be true" lists that. Distances are worked out from the
positions in the travel logs. Names in code type are real places in the world.

| New # | Players | Van | Naresh | Must be true, or it skips |
|---|---|---|---|---|
| 1 | At `letter`, facing it | `camper_spawn` | None | Porch note unread |
| 2 | Beside `home_can` | `camper_spawn` | None | Under 40 L in the tank (it starts at 26), no can on the rack, can back at its place. Not the full "fix" |
| 3 | In the van | `camper_spawn`, facing up the lane | None | Over 45 m from the gate |
| 4 | In the van | As puzzle 2 | None | Same as puzzle 2 (job A: clear the finished flags) |
| 5 | At `windmill_ladder` | Lane, 30 m before `windmill_gate` | None | Windmill turning, ladder down, pin back in the chest, pin flag cleared |
| 6 | In the van | `j1`, facing the signpost | None | Gate open, pin found |
| 7 | At `gas_station`, facing the pumps | `j2`, clear of the road | None | Under 40 L in the tank, the three cans back. Suggest 12 L |
| 8 | In the van | `info_pump_house_road12`, facing the river | None | No leak and no "leak fixed" yet. 40 L or more |
| 9 | As puzzle 1 | As puzzle 1 | None | As puzzle 1 |
| 10 | At `radiator_yard`, facing the tap | As puzzle 1, leaking | None | Tank full, jug empty on the rack, leak not fixed. Today's jump fills the tank but leaves the leak alone at this row, so set the leak by hand |
| 11 | In the van | Outside the works gate, facing the bridge road | None | Leak fixed. Over 45 m from `ramp_approach` (works are 93 m off) |
| 12 | In the van | As puzzle 5 | None | As puzzle 5 (job A: clear the jumped flag) |
| 13 | Beside the van, facing `far_hut` | `bridge_far` (already happens) | None | Wheel off and in the hut |
| 14 | In the van | `bridge_far`, facing the hill | None | Wheel on. Over 60 m from `j3` (84 m, so little spare) |
| 15 | In the van | As puzzle 6 | None | As puzzle 6 |
| 16 | In the van | Hill road, about 60 m before `hairpin_1`, facing up | None | Creature not yet out. See below |
| 17 | Beside the van, facing the spring | Hill road by `ghat_spring_2`, engine off, handbrake on | None | Radiator dry, creature gone, both its flags set, tarp off |
| 18 | In the van | `ghat_pass`, facing down to the sea | None | Over 100 m from the tower (345 m) |
| 19 | As puzzle 7 | As puzzle 7 | None | As puzzle 7 |
| 20 | On `coast_tower_deck`, facing the sea | `coast_layby` | None | Lighthouse not pinned. P1 map and pin, P2 binoculars |
| 21 | In the van | `coast_layby`, facing down the road | None | Lighthouse pinned. Over 90 m from the beach (about 850 m) |
| 31 | In the van | Coast road, about 60 m past the fish truck | With you, gets in the back | Truck passed. Over 90 m from `salt_pans_start` |
| 33 | In the van | `salt_pans_end`, facing the bridge | With you, gets in the back | Salt pans crossed. Over 60 m from `swing_near` (230 m) |
| 35 | In the van | Coast road, about 60 m past `estuary_bridge` | With you, gets in the back | Bridge closed and bolted |
| 37 | In the van | `tunnel_out`, facing away from the tunnel | With you, gets in the back | Gate passed. P2 has the flare gun. Nobody within 30 m of `mast_foot` |
| 41 | In the van | `camper_spawn`, facing the house | At home, not with you | See below |

Light: 1 to 21 as the way out (bright, falling to the coast). 31 to 37 storm
light. 41 full sun.

Notes on the hard ones:
- **16:** read: the creature is only made when the van nears the first hairpin
  with its flags clear. Today's jump to this row does not clear them after an
  earlier try, so reset the hill road first. Setting the flags without it leaves the step with nobody
  to hide from. So start just before it and let it happen. Suspect the step on
  screen will read right, because "hide" is already picked and the creature sets
  the rest. Needs one run.
- **17:** the van can be boiled dry on purpose (`Camper.boil_dry`). The spot by
  the spring is on a slope, so check the handbrake holds.
- **41:** read: the ending starts when Naresh is home and the van is within 250 m
  of home, and jumping to this step sets the "Naresh is home" part. So the
  ending should play by itself. Suspect, needs one run.
- **Naresh gets in the back** when P1 sits in the van and he is following (the
  storm test already does this). Give him a few seconds before judging it.
- **"None"** already works: going back before the roses removes him.
- Two tests jump to rows 35 and 37 (`t_lamp_approach`, `t_mast_join`), then place
  the van and players themselves. The second also hands P2 the flare gun, so it
  must cope with P2 already holding it. Run both after the build.

## 4. Places tab (Travel)

Headings: The opening, The way out, Bessi, The way back. "Bessi and the coast"
becomes "Bessi", and the harbour, salt pans and estuary bridge move to "The way
back", because you only reach them after leaving Bessi.

New rows are marked "new" and use places that exist.

| Old name | Old note | New name | New note |
|---|---|---|---|
| **The opening** | | | |
| Homestead | Home: the van, the garage can, the letter on the porch. | Home | P1's house, with the van outside. |
| The porch letter | Mum and Dad's note. | Porch note | Mum and Dad's note. |
| Town Fuel | The working pump in town. | Town Fuel | The pump that works. |
| Roadworks | Where the opening's puncture happens. | Roadworks | Nails on the road, where the tyre goes flat. |
| P2's house | P2's home and drive, on the lane north of town. | P2's house | P2's home, at the top of the steep drive. |
| P2's kitchen | The drawer with the torch batteries. | remove | Never shows, the place does not exist. |
| P2's upstairs window | Where P2 watches for the van. | Upstairs at P2's | The window where P2 watches for the van. |
| **The way out** | | | |
| Windmill junction (J1) | The road choice: Valley Road or Ridge Track. | Junction by the windmill | Valley Road or Ridge Track. |
| The windmill | Puzzle #2: the starter lever, the sliding legs, the junction gate. | Windmill | Puzzle 2. |
| The junction gate | Closed until the windmill turns. | Junction gate | Shut until the windmill turns. |
| Windmill walkway | Up top, by the fan: the chest with the napin. | Top of the windmill | The chest with the map pin. |
| Mirror Lake dock | Valley Road: a Memory Fragment, Naresh's bench. | Mirror Lake dock | Valley Road. Naresh's bench and a Memory Fragment. |
| The billboard | Valley Road: 'Bessi and the 5 Roses'. | Billboard | Valley Road. "Bessi and the 5 Roses". |
| The barn | Valley Road: W2, the hay maze on its west side. | Barn | Valley Road. The maze is behind it. |
| Barn silo top | Above the maze: where the guide stands. | Top of the silo | Where the guide stands. Puzzle 3. |
| Hedge maze: the way in | The front gate, the flag rack. | Maze entrance | The gate and the flags. |
| Hedge maze (the middle) | The courtyard and the bell. | Middle of the maze | The yard with the bell. |
| Pine Ridge lookout | Ridge Track: binoculars on the deck; W4, the code boards. | Lookout | Ridge Track. Puzzle 4. |
| Pine Ridge lookout deck | Up top, with the binoculars. | Top of the lookout | The binoculars are here. |
| Lookout supply box | The picture dials at the ramp's foot. | Box with the picture dials | At the foot of the lookout ramp. |
| The wreck | Ridge Track: the car on its roof. | Wrecked car | Ridge Track. A car on its roof. |
| Last Fuel (J2) | The dead pumps and the cans; the note on the kiosk door. | Junction by Last Fuel | Where the two roads meet again. |
| new `gas_station` | | Last Fuel | Dead pumps, with fuel cans behind the kiosk. |
| Water works | The valves, the pump and the blue tank. | Water works | Puzzle 1. |
| The turbine | It starts when the blue tank fills. | Turbine | Starts when the blue tank is full. |
| Dead bridge hut | The levers, no power, no bridge left to lift. | Hut at the broken bridge | Your side of the river. The levers are dead. |
| The ramp | The old trailer ramp at the gap. Naresh's note on the post. | Ramp | Puzzle 5. Naresh's note is on the post. |
| The hut over the gap | Where your wheel ends up. | Hut with your wheel | Over the river. |
| Far side of the gap | Over the river, towards J3. | Over the river | Where the van lands. |
| Foot of the ghat (J3) | Where the hairpins start. | Foot of the hill road | Puzzle 6 starts here. |
| First hairpin | Fog; the pace notes. | First hairpin | Fog. Something is in the trees. |
| Second hairpin | The glimpse between the trees. | Second hairpin | Still in the fog, near the pass. |
| The pass | The first creature comes for the van here. | Top of the pass | The hill road ends here. The road down to the sea begins. |
| new `coast_layby` | | Lay-by before the watchtower | Where puzzle 7 starts. |
| Coast watchtower | Hiding on foot; stamp the beach from the top. | Coast watchtower | Puzzle 7. A creature walks round it. |
| Coast watchtower deck | The first sight of the sea. | Top of the coast watchtower | First sight of the sea. |
| **Bessi** | | | |
| Bessi south arrival | South promenade beside the car park and bollards. | Promenade by the car park | Where puzzle 8 starts. |
| Bessi south car park | Paved car park with low stone bollards. | Bessi car park | Where the van is parked. |
| Bessi beach | Milestone E. | Bessi beach | The sand by the promenade. |
| The Five Roses entrance | East dune steps and Naresh's note on the driftwood post. | Steps to the Five Roses | Naresh's note is on the post. |
| The Five Roses | The plaza on the dune. | Five Roses | Puzzle 9. |
| new `camp` | | Naresh's camp | Inside the fifth rose. |
| The memorial | On the sand, its spire in line with the lighthouse. | Memorial | The tall stone in Naresh's photo. |
| The promenade | The stalls, lit and empty; a radio in one of them. | Far end of the promenade | Near the lighthouse. Check the spot, see below. |
| The radio stall | The Radio Chai Stall with Naresh's note. | Radio chai stall | Naresh's note is here. |
| Camera stone ledge | The weathered stone perch at the photo spot. | remove | Same place as the next row. |
| The photo spot (E3) | Where Naresh's photo was taken: the lamp just over the spire. | Photo spot | The stone ledge to stand on. Puzzle 8. |
| new `store_door` | | Bessi Stores | Puzzle 10. |
| new `boat_push` | | Upturned boat | Puzzle 11. |
| **The way back** | | | |
| Fishing village | The coast road north. | Fishing harbour | Puzzle 12. The fish truck and the crane. |
| The net shed | In the fishing village. | remove | Not built in today's harbour. |
| new `salt_pans_start` | | Start of the salt pans | Puzzle 13. |
| Salt pans | The coast road. | Middle of the salt pans | Open ground by the creature's tower. |
| new `swing_near` | | Road before the estuary bridge | Puzzle 14. |
| Estuary bridge | The coast road. | Estuary bridge | On the bridge itself. |
| new `tunnel_in` | | Tunnel entrance | The road into the hill. |
| Rail tunnel | Under Tunnel Hill. | Tunnel gate | Inside, by the gate. Puzzle 15. |
| new `tunnel_out` | | Tunnel exit | The road out, below the radio mast. |
| new `mast_road` | | Road below the radio mast | Park here and walk up. |
| Radio mast | The return. | Radio mast | Puzzle 16, on top of the hill. |
| new `mast_platform` | | Top of the radio mast | The platform with the wire cage. |
| Naresh's home | His mother and sister. | Naresh's home | His mother and sister live here. |
| The old watchtower | Tower Road, near the end. | Old watchtower | On the way home. |
| Old watchtower deck | The view of every puzzle site. | Top of the old watchtower | You can see the whole trip from here. |

That is 51 today, minus 1 duplicate, plus 11 new = **61 rows instead of 213**.

Things to check while building:
- `promenade_north` stands 285 m from the beach, near the lighthouse, not at the
  stalls the old note describes. The stalls are near `radio_stall`. If it looks
  empty, drop the row.
- `roses_entry`, `tunnel` and `estuary_bridge` need job B's facing rule.
- The harbour has no place of its own by the truck. `fishing_village` is about
  85 m off. Better: add one point on the road just before the truck.
- `net_shed` still exists online, where the old village runs. Removing the row
  loses that shortcut there only.

Message: old "Teleported both players to The barn." New "You're both at: Barn."

### 4b. Raw places to hide

Hide the whole "All named points" list: 162 rows. 11 get proper rows above, so
**151 are hidden**. Hide them from the list only. Keep the points themselves,
because the game and the tests use them. The teleport test reads the table, not
this list, so hiding does not shrink it. The new rows join that test on their
own. The extra test rows from today (audit.patch) do read the full list.

| Group | Points hidden |
|---|---|
| Opening | camper_spawn, home_can, town_empty, lorry, p2_drive_mid |
| Windmill | windmill_ladder, windmill_lever, windmill_stile |
| Barn and lookout | barn_yard, loft, loft_ladder, maze_back, silo_ladder, lookout_binoculars, lookout_ramp_foot, relay_board_1 and 2 |
| Last Fuel, water works | station_can_a, station_can_b, station_can_empty, kiosk_binoculars, crate0 to 3, pump_handle, radiator_yard, shed_roof, valve_a, valve_b, water_tower_catwalk, power_line_first, power_line_last |
| Old bridge | bridge, bridge_bank, bridge_hut_door, bridge_panel, ramp_approach, ramp_lip, van_start |
| Hill road, coast tower | ghat_fog, ghat_milestone, ghat_spring_1 to 3, coast_arrive, coast_layby_fwd, coast_road_stop, coast_tower_ramp_foot |
| Bessi | bessi_join, bessi_van_park, kiosk, decoy1 and decoy2 (kiosk and spot), fallen_sign, footprints, lighthouse, lighthouse_lamp, mast_boat, mast_top, memorial_spire, naresh_photo_spot, promenade_south, storm_front |
| Roses and camp | rose_ramp, rose_star, rose_water, rose_wave, rose_windmill, roses_entry_note, naresh_seat, pack_spot |
| Store | store, store_bench, store_handle, store_iou, store_pot, store_recipe, store_runaway, store_sink, store_stove, store_window_in, store_window_out, battery_box |
| Boat | boat, boat_pry, boat_rope, boat_sand, boat_van_park, boat_wedge, boatyard_ramp, drum |
| Salt pans | salt_cart_start, salt_gantry, salt_heap_first, salt_pans_end |
| Estuary bridge | swing_brake, swing_chain, swing_controls, swing_crank_a, swing_crank_b, swing_rope, swing_rope_inner, swing_rope_outer, tide_gauge |
| Tunnel | bell_far, bell_near, flare_gun, gallery_creature, gallery_dead_end, gallery_door, gallery_far_door, gallery_fork_1, gallery_fork_2, gate_winch, lamp_far, lamp_near, lamp_stand, tap_rail, tunnel_gate, tunnel_portal, tunnel_selector, tunnel_signals, tunnel_striker |
| Radio mast | dish_1 to 3, dish_crank_1 to 3, dish_screen, dish_target_1 to 3, generator, mast_cage, mast_earth, mast_foot, mast_power, mast_radio |
| Naresh's home, end | naresh_door, naresh_home_road, end_tower_ramp_foot |
| Pick-ups, road boards | fragment_dock, fragment_lookout, fragment_shed, info_home_lane22, info_pump_house_road12, info_pump_house_road150 |

Some are bad landings anyway: `coast_layby_fwd` is a direction, not a place.
In the logs several bridge points put players far down by the water (5 of the
swing ones), and `lighthouse` lands low by the sea.

## 5. Van tab

| Old | New | New note |
|---|---|---|
| Bring the van here (fixed) | Bring the van here, fixed | Parks it near P1 with the handbrake on. Everything works. |
| Fix the van: everything | Fix the van | Full tank, coolant, battery and tyres. Damage gone, tarp off, back on its wheels. |
| Both in: P1 drives, P2 alongside | Both get in | P1 drives, P2 sits beside. |
| Both out | Both get out | You stand beside the van. |
| Tarp: on (take it off) / off (put it on) | Take the tarp off / Put the tarp on | The tarp hides the van from creatures. |
| Headlights: on / off | Turn the headlights off / on | |
| Handbrake: on / off | Let the handbrake off / Put the handbrake on | |
| Flatten the battery | Make the battery flat | Push start: roll faster than 10 km/h, then press X (pad: D-pad up). |

Rows say what Enter will do. Today three say the state and one says both.

| Old message | New message |
|---|---|
| The van is in front of P1, fixed, handbrake on. | The van is here, fixed, handbrake on. |
| The van is fixed: fuel, heat, coolant, leaks, battery, tyres, creature damage. | The van is fixed. |
| Both in the van. / Both out of the van. | Both in the van. / Both out of the van. |
| Tarp on. / off. Headlights on. / off. Handbrake on. / off. | same |
| The battery's flat. | The battery is flat. |

The dock case (van lands about 15 m off) is job B. Until fixed, "here" is not
quite true there.

## 6. Add things tab (Spawn)

| Old | New | New note |
|---|---|---|
| A full fuel can | Full fuel can | In front of P1. |
| An empty fuel can | Empty fuel can | In front of P1. |
| A coolant jug | Coolant jug | In front of P1. |
| A crate | Crate | In front of P1. |
| A cardboard box | Cardboard box to hide in | Press E to pick it up, E again to get under it. |
| A creature, 25 m in front | Creature, 25 m away | In front of P1, looking at them. |
| Binoculars for both | Binoculars for both | Hold the right mouse button or LT to look. |
| Naresh, next to P1 | Naresh, beside P1 | He follows P1. Hold V or D-pad up to give him a job. |
| Naresh: a random act now | Naresh does something silly or helpful | He picks something that fits, about 3 seconds later. |
| Naresh: arm the refuel mistake | hide | Left over from the old village. Keep the action, a test calls it directly. |

Read: the mistake still works if you tell Naresh to refuel, but nothing in
today's harbour sets it off. Design section 12 saves the joke for later. If you
want to keep the row: "Naresh uses the empty can next time".

| Old message | New message |
|---|---|
| A full can at P1's feet. / A empty can at P1's feet. | A full can is in front of P1. / An empty can is in front of P1. |
| A coolant jug at P1's feet. | A coolant jug is in front of P1. |
| A crate in front of P1. | A crate is in front of P1. |
| A creature 25 m in front of P1, facing them. | A creature is 25 m in front of P1. |
| A cardboard box at P1's feet (E to pick it up, E again to get under it). | A cardboard box is in front of P1. |
| Both have binoculars (hold RMB / LT). | You both have binoculars. |
| Naresh is next to P1, following. V / D-Up (hold) gives him jobs. | Naresh is following P1. |
| No Naresh here: spawn him first. | Naresh isn't here. Add him first. |
| No random act fits right now. | Nothing fits right now. Try again in a moment. |
| Naresh: spot_creature (in 3 s). | see the table |

| Code name | New message |
|---|---|
| find_can | Naresh is about to find a fuel can. |
| spot_creature | Naresh is about to spot a creature. |
| hold_door | Naresh is about to hold a door. |
| fix_tyre | Naresh is about to fix the tyre. |
| wander | Naresh is about to wander off. |
| honk | Naresh is about to honk the horn. |
| headlights | Naresh is about to switch on the headlights. |
| tarp_off | Naresh is about to pull the tarp off. |
| drop_it | Naresh is about to drop something. |

## 7. Light and weather tab (World)

| Old | New |
|---|---|
| Mood (sky, fog, birds, traffic, creatures' light) (heading) | Light (heading) |
| The storm (heading) | Storm (heading) |

| Old | New | Value |
|---|---|---|
| 1.0 bright (the start) | Bright day (leaving home, and the drive home) | 1.0 |
| 0.85 Last Fuel | A little grey (Last Fuel) | 0.85 |
| 0.7 the pass | Grey (top of the pass) | 0.7 |
| 0.6 the coast | Dull (coast watchtower) | 0.62, was 0.6 |
| 0.4 dusk | Dusk (Bessi) | 0.4 |
| missing | Storm dark (the way back) | 0.3 |
| 0.2 night | Night (darker than the story gets) | 0.2 |

Checked against Mood.gd and StormFront.gd: way out 1.0, 0.85, 0.7, 0.62, Bessi
0.4, way back 0.3.

Note for all: "Darker light means fewer birds and cars, and creatures see less
far. The story may change it back." Read: on the way back the storm resets the
light all the time, so a pick there may not last.

| Old | New | New note |
|---|---|---|
| Storm: on (turn off) / off (turn on) | Stop the storm / Start the storm | Rain, thick fog, lightning, wind and a wet road. |
| A full gust now | Strong gust of wind | Can tip the van above 45 km/h. Safe below 25. |
| Lightning now | Lightning | A flash, then thunder. |

Messages: "Mood 0.40." becomes "Light: dusk (Bessi)." "The storm is on. / off."
stays. "A gust is coming." and "Lightning." stay.

## 8. Practice maps tab (Gyms)

| Old | New | New note |
|---|---|---|
| The game world | Back to the game | Starts the world again. Unsaved progress is lost. |
| Test maps (heading) | Practice maps | |

| Old | New | New note |
|---|---|---|
| base | Driving and carrying | Flat ground, three slopes, cans and crates. |
| tyre | Flat tyre | Drive over nails and change the wheel. |
| house | P2's house | Kitchen, upstairs and shed. |
| traffic | Cars on the road | Other cars and a lorry. |
| tagging | Pointing things out | Boards at different distances to tag. |
| binoculars | Binoculars | Signs to read from 50 to 400 m. |
| stealth | Hiding on foot | A creature, and cover to hide behind. |
| creature | Hiding the van | A creature comes for the van. Practise the tarp. |
| naresh | Naresh's jobs | A shutter, a lever and a crank for him to work. |
| photo | Lining up a photo | Poles that line up from one spot. |
| storm | Driving in the storm | A straight road with wind from the side. |
| ghat | Hill road | The real hill road with fog, springs and the creature. |
| net | Online play | A shutter one holds while the other goes through. |
| crane | Harbour crane | Practise lifting. |
| workshop | Winch and platform | Practise pulling a platform with the winch. |

Every practice map note ends: "Leaves the game. Unsaved progress is lost."

The board standing in each practice map also reads "GYM: crane / F1 developer
menu", and the on-screen goal reads "GYM: crane - F1 developer menu"
(GymBuilder.gd, Story.gd). Change them to "Practice: Harbour crane" and "F1: test
menu" in the same job, or the words won't match.

## 9. Open

1. Old names for 14 and 15 are also in TEST_PUZZLES.md. Job D should use the
   names above.
2. Row 16 and row 41 of the Story tab need one short run each.
3. "Pin" is used here for the map pin. The game calls it the napin. A: "map
   pin", my pick because it reads at once. B: "napin", as in the game.
