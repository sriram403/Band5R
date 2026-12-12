# Milestone E: your test checklist

## #12 crane gym, before the workshop

Use local split screen at normal speed. Start from New Game, F1, Gyms, crane.
One person takes the cab. The other walks to the truck. Try these separately.

1. From each view, watch the ground player attach the rig. Lift the rear,
   hold it still, lower it, then detach. The front stays on the ground.
2. Try a poor balance and correct it. Check the load reacts to turning,
   wind and braking. A mistake must leave a way to try again.
3. Try another suitable load and check capacity matters. Check both cab
   controls and shortcuts, wipers clearing the glass and the horn from outside.
4. Switch players with Tab while holding a load. Save, change the height,
   reload and check the actual load, rig, controls and ongoing orders.
5. Recheck the original command gym and smoke. Record a clean lift from both
   views. Judge discovery and enjoyment separately in player review.

Keep the workshop, harbour route, danger, rescue and online tests for their stages.

Milestone E is tested one part at a time. This page grows as each part is
ready; each part says what to do, what should happen, and what to tell me.

Two players (P1 on keyboard + mouse, P2 on the controller), split screen.
Note anything that feels wrong, slow, confusing or ugly, with the step number.

**Jumping to a step (F1 → Story):** pick the step in the list (scroll down:
the Bessi steps are 19 to 26) and press Enter. For every Bessi step this now
**puts you both where that step happens**, with the van close by and, from
"Naresh is packing up" on, **Naresh at your side, following you**. No
separate Travel needed.

---

## E1. Naresh in his test map (the Naresh gym)

### #12 local command playground, acceptance sheet on g22

Use the same entry below. No controller means F2 for both views and
Tab to switch. Use normal speed. These are required checks, not results.

1. Compare the two views and ordinary Follow command with the main baseline.
   In the first build, L (pad D-Left), aim at ground and use V (D-Up).
   Both should see the pending job. Turn away. C (LB) starts it once.
   Move both players. Naresh must walk to the original spot and wait.
   Check cancellation separately. See tools/live/first12.json for the keyboard path.
2. After the first visual pass, try the mechanism by hand and read its effect.
   Check that a correct first guess works without mandatory practice.
3. Fill 12 steps, try a thirteenth, reorder, change and remove. Watch the
   partner edit, request control and transfer it. Neither loses their position.
   Save a list, recall it, choose replacement targets and launch when ready.
4. Pause mid-job, check the machine and completed steps, resume. Block a real
   target, inspect both views, insert the missing action and check one retry,
   no repeated completed work and the original remaining order. Repeat across
   a save and reload. Try switching players while holding the lever.
5. From matching starting positions to the same machinery state and both
   people back at work, time a manual run and a delegated run. Include initial
   targeting, list preparation and travel. Record simultaneous hands on both
   stations and actual movement of the third mechanism. Report first use and
   reuse separately. Save a fresh clean take and inspect both halves.

### Try the g22 build

From spawn look ahead and right, past the van to the three gates.
The drum and red pin are on the wall between shutter and lever. Both people
can try the controls with E or X. V or D-Up alone still opens the ordinary wheel.

- L or D-Left starts a list. Aim and tap V or D-Up to add an order. Aim at
  the ground for Go, a device for its action, Naresh for Wait or Let go.
- C or LB starts, pauses or resumes. To fix a blocked row, aim at the missing
  control, add it and resume. The other player requests with L or D-Left,
  then the editor uses their own L or D-Left to hand over.
- R or View opens Edit. V or D-Up cycles, C or LB selects. Keyboard arrows
  select rows or options. Save list remembers actions. Recall needs fresh targets.
- On foot with empty hands, F6 saves this training session and F7 restores it.
  It uses its own slot. Human spring controls need hands to stay up.
- [Walks and failure checks](jobs12/checks.md). The video stages the three
  actors near the wall before using the real controls.

### Original E1 checks

Start `Play.bat`, **New game**, then **F1** (developer menu) → **Gyms** tab →
**naresh**, Enter. You start in a flat yard with the van, Naresh (green, red
cap) a few steps in front of you, some cans and crates, a long stone wall with
three doorways, a red disc, and a creature asleep in a pen far off.

**Giving him jobs (your key: V on the keyboard, D-pad Up on the controller).**
Look at something and **hold** V: a small wheel of jobs opens round the
crosshair. Move the mouse (or the right stick) towards one, let go. A quick
**tap** gives the first job on the wheel. The driver can't give jobs (eyes on
the road); the passenger can.

What you can look at, and the jobs:

| Look at | Jobs |
|---|---|
| Naresh | Follow me · Wait here (· Let go, while he holds something) |
| The ground | Go and wait there |
| A can, crate, jug, box | Refuel the van with it (a can with fuel) · Bring it to me · Store it on the van |
| The van's fuel filler (driver's side, behind the cab) | Refuel the van (a full can on the rack) · Get in the back |
| The van | Get in the back (or Get out, if he's in) |
| The shutter handle, the lever, the crank | Hold it / Work it |

1. Look at Naresh, **tap V**. **Expect:** "Naresh: On it!" (or similar) at the
   bottom of your screen; he follows you. Walk around, run, go round the
   stone blocks. **Expect:** he keeps up, stops 2-3 m behind you, walks round
   walls rather than into them.
2. Tap V on him again: **Wait here**. Walk away. **Expect:** he stays put.
3. Look at the ground 10-20 m away, tap V: **Go and wait there**. **Expect:**
   he walks there and says "Here?".
4. Look at a **fuel can**, **hold** V. **Expect:** a wheel with three jobs.
   Point at **Bring it to me**, let go. **Expect:** he fetches it and puts it
   in your hands.
5. Put it down (E). Hold V on it, **Store it on the van**. **Expect:** he
   carries it to the rack at the back of the van and puts it there. Try the
   cardboard box too (it goes in the right-hand, any-item slot).
6. With a full can on the rack: stand by the fuel filler (the flap on the
   driver's side, behind the cab), look at it, tap V: **Refuel the van**.
   **Expect:** he takes the can off the rack, pours it in (you hear it), puts
   the empty can back. Sit in the van: the fuel gauge went up.
7. **The shutter** (the left doorway in the long wall): look at its yellow
   handle, tap V (**Hold the shutter**). **Expect:** "Got it! Go on, I've got
   it." and the shutter goes up; walk through. Come back, tap V on him: **Let
   go**. **Expect:** it drops. (You can hold it up yourself with E too.)
8. **The lever gate** (middle doorway): the red lever is 4 m off, so one
   person can't hold it and walk through. Give him the lever, walk through.
9. **The crank gate** (right doorway): **Work the crank**. **Expect:** about 8
   s of cranking, "It's done!", and that gate stays up for good.
10. **The van:** look at the van, tap V: **Get in the back**. **Expect:** he
    walks to the passenger door and sits on the bench in the back (on the
    right, leaving room beside him; he talks about his friend). Drive off with
    him: he rides along. Then from the **passenger** seat look round at him
    (turn right round) and tap V: **Get out**.
11. Tell him to **follow**, then get in the driver's seat. **Expect:** he gets
    in the back by himself. Get out and walk off: he gets out and follows.
12. **The driver:** in the driver's seat press V. **Expect:** a note, "Only
    the passenger can give Naresh jobs from the van."
13. **P2 on the controller:** do a few of the above with D-pad Up.
14. **Random acts:** F1 → **Spawn** → **Naresh: a random act now** (in real
    play they come every 3 to 6 minutes). **Expect:** a line 3 s before
    ("Ooh, what's that over there?"), then something: he wanders off to show
    his friend something, honks the horn, finds the fuel can hidden behind
    the grey wall, pulls the tarp off the van, switches the headlights on at
    dusk, holds a door for you, fixes a flat, tags a creature, drops what he's
    carrying. Try it a few times, in different situations (near the van, with
    him carrying something, standing at the shutter...).
15. **The red disc** ("TIMED ZONE"): stand on it with him: no random act
    starts there (a timed puzzle step, later, is like this).
16. **Being taken:** wake the creature with the post by the start (E). Tell
    Naresh to wait near the creature's pen (the fence far off to the east),
    and walk well away (more than 12 m). **Expect:** the creature drifts over
    to him and takes him in a puff of smoke; a while later you read "Over
    here! By the tall platform! My friend's with me, don't worry." even from
    far away. He's on top of a tall grey block about 300 m off. Walk (or
    drive) over to it. **Expect:** he climbs down and follows you.
17. Try the same with you standing next to him: **Expect:** the creature
    circles him, but doesn't take him (it may come for you, of course).
18. Bump into him slowly with the van, then faster. **Expect:** at walking
    pace he's in the way; faster, he's knocked over, gets up: "Ow! I'm fine!"

*Tell me:*
- Is V / D-pad Up comfortable? Is the wheel quick enough, and clear?
- Does he feel like a helpful, slightly chaotic friend, or annoying?
- His walking: does he ever get stuck, or wander somewhere silly?
- The random acts: which are funny, which are annoying? (They're every 3-6
  minutes for now; we'll tune that together, as agreed.)
- Anything he should say differently.

### Decisions to confirm (provisional, my choices): approved by you for now, 2026-09-27
1. **A quick tap = the first job** on the wheel, so the everyday ones are
   one tap: "Follow me" / "Wait here" on him, "Go and wait there" on the
   ground, "Refuel" on a can with fuel.
2. **Jobs reach 60 m**: you can send him to a spot, or at something, up to 60
   m away, as long as you can see it.
3. **After a job he goes back to following** if he was following you, else
   he waits where he is.
4. **"Bring it to me"** puts it straight into your hands if they're empty,
   else at your feet.
5. **Following you into the van:** when the one he follows gets in, he gets
   in the back by himself; he gets out when they get out and walk off. If you
   drive off without him (more than 45 m), he shouts "Hey! Wait for me!" and
   waits there, alone (so the creatures can get him).
6. **When he's taken**, he shouts every 25 s, to both of you wherever you
   are, until one of you comes within 9 m; then he climbs down by himself.
7. **"Drop it"** (a bad random act) ends the job: he says "I dropped it." and
   you tell him again (nothing is ever lost: it lies where he dropped it).
8. **What he says** shows at the bottom of the screen of anyone within 40 m
   (or in the van with him), and over his head when you're further than 7 m.

---

## E2. Bessi beach, the arrival

*Approved by you, 2026-09-27 (and the decisions below, for now).*

Start `Play.bat`, **New game**, **F1** → **Travel** → **Coast watchtower** (or
drive there from wherever you are). Get in the van and drive down the Beach
Road into Bessi (or F1 → Travel → **Bessi beach**, then walk).

1. Drive into Bessi, P2 in the passenger seat watching the nav. **Expect:**
   about 400 m from the roses the nav screen starts flickering **"NO
   SIGNAL"** / "searching...", and stays like that everywhere in Bessi. Drive
   back up the road: it comes back.
2. Park and walk to the beach (east, towards the sea). **Expect:** the light
   slowly turns to **dusk** (it takes about half a minute); it stays dusk.
3. The **promenade**: a paved walk along the row of coloured stalls, lamp
   posts between them. **Expect:** the stalls and lamps are lit, warm, and
   there is nobody at all. Walk along it, and step on and off it from the
   sand (no jumping needed).
4. **The radio:** one stall, near the north end by the memorial, has a small
   red radio on its counter. **Expect:** soft music (a plucked tune over a
   drone, like an old transistor radio) as you get near; it fades away as
   you walk off. *I made this tune myself (no samples); I can't hear it, so
   please tell me how it sounds.*
5. **The memorial** has moved onto the sand: a pale stone column with a
   pointed spire, on steps.
6. **The lighthouse:** on the rocks just off the north end of the beach,
   white with red bands. At dusk its lamp glows and a soft beam turns (one
   turn every 8 s).
7. F1 → Travel → **The photo spot (E3)**, look north. **Expect:** the
   memorial's spire right in front of the lighthouse, its lamp just showing
   over the spire's tip. Step a few metres to the side: the two separate.
   (This is the spot Naresh's photo will be taken from in E3.)

*Tell me:*
- Does the empty, lit promenade feel right (eerie but still warm)?
- The radio tune: nice, annoying, too loud, too quiet?
- The lighthouse: size, place, the beam (too much? too faint?).
- Is the nav's "NO SIGNAL" noticeable enough?

### Decisions to confirm (provisional, my choices)
1. **The memorial moved** onto the sand, 130 m in front of the photo spot,
   so that the lighthouse stands exactly behind its spire (the E3 clue).
2. **The lighthouse** is on rocks just off the north end of the beach, out
   of reach (it's a landmark, not a place to go), about 28 m tall.
3. **The nav loses its signal within about 400 m of the roses**, and gets it
   back outside.
4. **Dusk comes at the beach** and stays (the mood never brightens on the
   way out).
5. **The radio tune** is my own, procedurally made (`tools/gen/radio.py`), so
   there's nothing to credit; a proper recording can replace it at the polish
   stage if you like.

---

## E3. The photo (where was it taken?)

*Approved by you, 2026-09-27, with its decisions.*

Start `Play.bat`, **New game**, then **F1** → **Story** → jump to **"Down to
Bessi beach"**, and **F1** → **Travel** → **Bessi beach**. P2 on the
controller. (Or play through from the coast watchtower.)

1. On the beach. **Expect:** the objective changes to **"Find where Naresh's
   photo was taken"**; a few seconds later P2 gets "Your phone buzzes: a
   photo from Naresh's mother" and P1 gets "P2's phone buzzes...".
2. **P2:** open the phone (D-pad right). **Expect:** a real picture of this
   beach at dusk: the lighthouse with its beam, a green kiosk with a boat's
   mast rising out of its roof, and Naresh at the right edge, alone, with
   empty space beside him. "me and him at Bessi!" **P1's** phone only says it
   went to P2. Only P2 can see it: P2 describes it, P1 looks.
3. Use the binoculars and tags (T / RT) to point things out to each other:
   the lighthouse, the memorial, the kiosk and the boat's mast all have names
   on their tags.
4. Walk along the promenade until both line up: the lighthouse right behind
   the memorial's spire **and** the mast coming out of the kiosk roof. Face
   the memorial. **Expect:** after a moment, both get "This is it. The
   lighthouse right behind the spire, the mast coming out of the kiosk roof.
   He stood exactly here." and the objective moves on (E4 comes next).
5. Try a couple of steps off it, or looking the other way: nothing happens.
6. If you want to skip the search: F1 → Travel → **The photo spot (E3)**.

*Tell me:*
- Was the photo clear enough to find the spot from P2's description?
- Too easy (it's about 2 m wide), too hard?
- The kiosk and the boat: do they look right there?

### Decisions to confirm (provisional, my choices)
1. **The second pair is a kiosk and a boat on the sand**, north-east of the
   spot (the design page said "a mast on a stall roof"; behind the stalls the
   view is full of trees, so they're on the open sand, against the sea and
   sky).
2. **The photo is a real snapshot** of the place, taken in the game at the
   moment it arrives (so it has the same dusk light as the beach), with
   Naresh standing at the edge.
3. **Found = standing within 2 m of the spot, looking towards the memorial,
   for about a second.** Either player can find it, not only P2.
4. **The photo goes to P2 only**, as you decided; P1 gets a text saying so.

---

## E4. The Five Roses and Naresh

*Approved by you, 2026-09-27, with its decisions.*

This is in the normal `MPG` folder now (`Play.bat`), merged after your E3
approval. Carry on from E3 (standing on the photo spot), or **F1** → **Story** → jump to
**"Find where Naresh's photo was taken"**, then **F1** → **Travel** → **The
photo spot (E3)**, face the memorial and wait a second.

1. **Expect:** the roses on the dune are gone at first (only the stone
   plaza). When you find the photo spot you get "He stood exactly here";
   **about 6 seconds later**: "Out at sea, a low white bank of smoke rolls
   in..." Look out to sea: the smoke comes in low over the water and up the
   beach to the dune. *(The smoke is still a thin block-out; tell me how it
   should look.)*
2. After about 12 s, a deep rumble, and **the Five Roses rise out of the
   smoke** on the plaza (about 10 s).
3. Walk up. Each rose has a stone plaque at its foot, facing the middle,
   with a carving: a windmill, a water drop, a bridge, a wave, a star.
   *(They aren't in order round the ring.)*
4. Touch one in the wrong order (E). **Expect:** a boom, the smoke surges,
   "the roses close again".
5. Touch them in the order you travelled: **windmill, water drop, bridge,
   wave, star**. **Expect:** each one's rose opens above it, petal by petal.
6. After the star: the fifth rose's bloom comes down its stem to the plaza
   and opens, and **someone is sitting in it**, cross-legged.
7. Walk up close. **Expect:** Naresh gets down: "You came! He said you
   would." and follows you. (His jobs from E1 work from here on: V / D-up.)

*Tell me:*
- The smoke and the rising: impressive enough, too slow, too fast?
- The carvings: can you tell every symbol at a glance?
- Is the order puzzle clear from the hint (hold H)?
- Meeting him: does it land?

### Decisions to confirm (provisional, my choices)
1. **The roses are hidden (sunk) until the photo spot is found**; the dune
   itself is still there to see from the coast tower.
2. **The carvings are touched with E**, in any rose's plaque; a wrong one
   closes them all, nothing else happens.
3. **The fifth bloom comes down to the plaza** (the blooms are 35 m up, too
   high to reach), with Naresh where the flower's heart was.
4. **He gets up when anyone comes within 7 m**, and follows that player.
5. **The rumble is my own sound** (`tools/gen/rumble.py`), like the radio.

---

## E5. The evidence (found, never told)

*Approved by you, 2026-09-27, with its decisions.*

In the normal `MPG` folder (`Play.bat`). Carry on from E4 (Naresh just got
up out of the rose), or **F1** → **Story** → jump to **"Someone is sitting in
the fifth rose"**, **F1** → **Travel** → **The Five Roses**, and walk up to him.

1. After "You came! He said you would.", a few seconds later: **"Hang on, let
   me pack up. My friend's gone for a walk, he'll be back in a bit."** He goes
   to his camp by the fifth rose (a lantern on the plaza stones). Objective:
   "Naresh is packing up. Look around while he does".
2. Look at things (E) and read what you see, nothing more:
   - **the sleeping bag**: slept in; one torch, one bottle, one mug;
   - **the other sleeping bag**: still rolled in its plastic, the price tag on;
   - **the camera** on its little tripod: the self-timer set, the last
     picture is the one from the photo;
   - **the notebook**: the last page, every "we" written after a
     crossed-out red "I";
   - **the footprints**: one trail of prints in the sand from the promenade
     (the photo spot) up to the roses.
3. After you've looked at three of them (or two minutes): **"All packed! He
   says he'll catch us up."** and he follows you. Objective moves on (E6 next:
   the stall shutter).

*Tell me:*
- Does it land (without anyone saying it)? Too subtle, too obvious?
- Anything you'd add or take away from the camp?

### Decisions to confirm (provisional, my choices)
1. **The camp is on the plaza** at the foot of the fifth rose (its bloom came
   down there), lit by his lantern.
2. **He's done packing after 3 of the 5 things are seen**, or after two
   minutes, so nobody is stuck if they don't look.
3. **The descriptions never say "alone", "friend" or "imagined"** (a test
   checks that): only what you'd see.
4. **The footprints are there from the start** (a faint trail from the photo
   spot to the dune), before the roses rise.

---

## E6. Naresh's two jobs: the store and the boat

*Approved by you, 2026-09-27, with its decisions.*

In the normal `MPG` folder (`Play.bat`). Carry on from E5, or **F1** →
**Story** → jump to **"Torch batteries for the dark road"**, then **F1** →
**Travel** → **Bessi beach** (Naresh comes along).

**N1, the store** (the red "BESSI STORES" on the stall row):
1. The shutter is down. Its yellow handle is outside, to one side: hold E
   and it rolls up about 1.2 m; let go and it drops.
2. The box of batteries inside takes **two** to carry, so you both have to
   go in: look at the handle and give Naresh the job (V: **Hold the
   shutter**). Crouch (Ctrl / B) and go under.
3. **Expect:** once you're both inside, after a couple of seconds: "Oops! My
   friend was telling me something..." and it slams down, you're shut in.
   A few seconds later he opens it again: "Sorry! Sorry. Got it."
4. Both pick up the box (E / X) and carry it out under the shutter.
   **Expect:** "A whole box of torch batteries. Fresh ones in both your
   torches now..." and the objective moves on.

**N2, the boat** (on the sand by the water, an upturned blue boat):
5. The fuel drum is under it. It takes **three** pushing at once from the
   land side: you two holding E / X, and Naresh (V on the boat: **Work the
   boat**). The prompt shows how many are on it ("2 of 3").
6. **Expect:** the first time he goes round to the **sea side** and pushes
   back: "Pushing! Is it moving? It's not moving." Nothing moves.
7. Tell him again (V on the boat). **Expect:** "Oh! THAT way. Right." He
   comes round to your side; with all three, it rocks, then slides off down
   the sand. Under it: a full blue fuel drum (40 L), two to carry, and it
   pours into the van like a can.

*Tell me:*
- Were both clear from the hints (hold H)? Too easy, too fiddly?
- Is his slip at the shutter funny or annoying? The wrong-way push?
- Anything else you'd want him to do here?

### Decisions to confirm (provisional, my choices)
1. **The store's box takes two**, so Naresh has to hold the shutter (else
   one of you could hold it and the other fetch it, and he'd never be needed).
2. **"Push the boat" became an upturned boat lying on the drum** (the design
   page had a boat grounded on a sand bar with the drum aboard; pushing it off
   the drum ties the reward to the push, and nobody has to wade out).
3. **While three push, the boat rocks in place; when it gives, it slides
   off in one go** (people pushing a hull that slides away kept losing
   their grip).
4. **Both slips happen once each** (the design's "scripted this once").

---

## E7. The storm starts (the end of Bessi)

In the normal `MPG` folder (`Play.bat`). Two ways in:

- **To see the storm arrive:** F1 → Story → **24. "Fuel for the coast
  road..."**, Enter. You're both at the upturned boat on the beach, Naresh
  with you, the drum still under the boat. Free it (you two hold E / X on the
  boat, V on the boat for Naresh, and V again when he goes to the wrong side).
  About 6 s later the storm comes (step 1 below).
- **To go straight to the drive:** F1 → Story → **25. "The storm is
  coming..."**, Enter. You're both next to the van at the start of the coast
  road, Naresh with you, the storm already over the ghat behind you. Get in
  (Naresh climbs into the back by himself) and drive north (step 4 below).

1. With the batteries and the drum both done, about 6 s later: **"Back the
   way you came the sky has gone black. Lightning over the ghat, a wall of
   rain on the road. Behind you the roses are sinking into the sand."** and
   Naresh: **"My friend says we should go north."**
2. Look west, back up the Beach Road. **Expect:** a black bank of cloud
   over the road towards the ghat, grey rain under it, lightning flashing in
   it every few seconds and distant thunder a moment later. The light goes
   darker.
3. On the dune: **the roses sink** back into the sand (a rumble). The plaza
   and his camp stay.
4. Objective: **"The storm is coming. Everyone in the van, north on the
   coast road"**. Have Naresh follow you: when you get in, he climbs into the
   back. Drive north on the coast road (it leaves the loop going north,
   past the lighthouse). **Expect:** a few hundred metres up it, the
   objective becomes "North on the coast road (Milestone F comes next)".
   *(Without Naresh in the back, it doesn't count.)*
5. **Save and load** (if you have a Memory Rose to spend in the journal): in
   the parked van write the journal (J / RB), then load it (ESC → Load).
   **Expect:** everything as it was: the roses (up, open or gone), the
   storm, Naresh (in the back, following, or sitting in the rose), the drum
   and the box, the photo on P2's phone.

*Tell me:*
- Does the storm feel like it's time to go? Too subtle, too much?
- The thunder: I made it myself (like the radio); how does it sound?
- Is it clear that north (the coast road) is the way?

### Decisions to confirm (provisional, my choices): approved by you for now, 2026-09-29
1. **The storm comes 6 s after both jobs**, whichever you do last.
2. **The storm is a scene over the Beach Road, not weather yet**: the cloud,
   the rain curtains and the lightning stand there; driving into it (the
   storm that can throw the van) is Milestone F.
3. **Bessi ends when the van is on the coast road north of the beach with
   Naresh in the back** (someone in the front).
4. **The thunder is my own sound** (`tools/gen/thunder.py`).
