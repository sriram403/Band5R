# Final polish: the user plays from the start

Agreed Dec 23, 2026. This replaces going puzzle by puzzle from my proposals.

The user: "i want to polish as i play the game going forward ... i'll start the
main build, and play the game and until we get to the first puzzle i'll let you
know what are the things to change and we change those things first. still in dev
stage".

## How it goes
1. The user starts Play.bat and plays a new game from the porch.
2. They say what to change. Every point goes in the list below, in their words.
3. Those points are changed and tested first, one stretch of the road at a time.
4. Then they play on to the next stretch.

- First stretch: the start of the game up to the first puzzle.
- Still the development stage: blocks and rough looks stay. Blocks in white,
  black and red, red only at the focal point.
- Own ideas are marked as suggestions. Game pushes need the user's yes.
- The windmill proposal is paused, not dropped: 03_puzzle_02_windmill.md. Bring
  it up again when the user reaches the windmill.

## The user's points, first stretch

### List 1, Dec 23, 2026 (limit 40 minutes)
The user's words, cut short: "block the player so they cannot go in opposite
direction", "a fully professional menu ... the whole menu is a game, or we are
seeing the first frame of the game inside the menu", "it shouldn't be sunny ...
overcast ... the snow hasn't started yet", "create a tent for the van ... make
the house look like a house ... lived-in", "make the van cooler", "throw
everything up" (the Road to Bessi board), "cars and trucks come by, not so busy".

1. Menu over the live game: New game, Load, Settings, Controls, Quit. New game
   hides it and the view glides into player 1. No loading in between.
2. The wrong way is shut at both ends: a fallen tree on West Road, a council
   truck across Tower Road. Both cleared once the storm is on, for the way home.
3. Sky closed and grey, old snow lying in patches, none falling.
4. The van under a canvas garage. New house, garage, yard, drive, town houses.
5. New van look. Walking inside it: dropped, nothing to do in there (the user).
6. The homestead board is gone. The boards at Last Fuel and the water works stay
   until the user gets there.
7. Cars, pickups, vans, trucks pass the drive, about one every 12 seconds.

## List 3, Dec 23, 20.04 (played up to the friend's house)
1. Lag at the horizon: first. 2. Each seat uses only its own door.
3. Houses on the ground. 4. Wheels turn exactly as the van moves, engine off too.
5. Careful driving: all three mirrors matter, one or two careless seconds can mean
   a crash; oncoming traffic when overtaking; a crash damages the van, fuel and
   coolant leak.
6. Town Fuel looks like a station, emptied (the cold?). Door shut, a window: a rock
   through it, take the can, pour it there. Filling must be visible, the filler clear.
7. Nail road: it makes sense, nails clearly there, no way round, not seen in time.
   After the puncture the van only pulls right, so they stop.
8. Tyre change done over: the jack is fetched and cranked, nuts turn one by one,
   progress is seen on the thing itself, E never puts you in the seat there.
9. Added 20.35: the flat is a front wheel, either one; left flat pulls left, right
   flat pulls right; that wheel is the one changed.

## List 4, Dec 23, 21.30 (played on to the windmill road). Swarm, in a new thread
The user's points, tidied. "Mock-up polish, not the final or graphical polish, but clear."

**Speed.** 1. The start takes too long, mostly the Godot logo. 2. Verify there is no lag.

**Vehicles.** 3. The van looks as if its bonnet (hood) stands open: fix the shape; look at every car, truck and other
vehicle, nothing absurd on any. 4. Wheel nuts do not sit right: they must fit their holes. 5. A flat must look like the
other tyres, only flat, not a black lump. 6. Back doors: jack and wheel brace must look clean and readable. 7. A nut turns
only while you look at that nut. 8. Behind the van it must be plain where each thing goes: fuel can, coolant jug (now it
looks as if they go anywhere). 9. Always a spare on the back; think through what happens with no spare left.

**Damage and traffic.** 10. Damage shows as parts breaking and small scratches, not big ones; broken parts are mended only
with tape. 11. Size of damage follows the vehicle: car minor, truck major. 12. Pulling off from the station, a vehicle
comes up on that side: without looking in the side mirror the van is hit. 13. Other drivers think for themselves, but
brake-check one at speed and it runs into you, and that damage shows. 14. Cars always buzz past while we are in the
station: calm it. 15. Cars visibly go round in a loop, as both ends are shut: they need somewhere to go to and come from.
16. The middle of the road near P2's house is empty: cars come and go there too, standing there must be a bad idea.
17. The truck on the windmill road: not real now, it appears and vanishes. It should come from somewhere, brake-check the
van, then tear off like an arrogant, crazy driver. The truck and the track itself must look real.

**Town Fuel.** 18. The red emergency-looking thing on the wall does not belong to petrol: change it. 19. The fuel meter is
far too big: realistic size. 20. The shop can be looted: tape in it, as a reward, to mend the van.
(The nails: may stay as they are, the user scrapped clearing them.)

**P2's (the friend's) house.** 21. Change the house; interior lived in. 22. Redo every thing you pick up. Battery size is
wrong, the dryer (or drawer, the word is unclear) is bad, how the batteries go in the torch is unclear. 23. The desk stands
in the middle upstairs: place it properly. 24. Map and journal are hard to find: where they are must be clear. 25. Doors
are real doors; flicker (z-fighting) somewhere here or on the phone: find it. 26. P2's garage looks like a garage, and
what is in it makes sense: coolant, empty can, why a red drum. Resources matter: nothing is just handed out.

**Phone, both players.** 27. Messages like WhatsApp: icon and look. 28. "Put the door closing thing on the phone menu": an
optional control to close and lock doors, for those who want the simulation.

**Map.** 29. Rebuild it as a real top-down picture of our own world, places as they look from above. 30. Cloud over what is
unexplored; it clears where you have been. 31. Remove "500 m", "Rose valley road map", "no pin yet / you can only look" and
anything that tells what is coming: hint slightly only. Keep north and "M to put away". 32. Zoom in and out is bad: redo.

**Road to the windmill.** 33. A green bush stands in front of the side road: remove it. 34. The forest begins all at once:
let it thicken gradually. 35. Trees carry a little snow, not fully.

**Whole game, for later (the user: "not gonna develop everything" now).** Searching rooms and buildings for coolant, cans,
filled or empty; nails or a sharp branch can puncture again. Keep in design, do not build all of it now.

**Answered.** What is behind the closed road at P2's house: it is the way home, opened once the storm is on.
**Ours from before.** Station's first rock without a prompt, shed can missed once, ignition click missed once, ramp hut
climb, uneven first 3 s of driving, nail road fences with the van, home_traffic test, beach speed, a video.

## List 5 (the user, 2026-12-23, 23.10, after playing; 30 min, then a new thread for the windmill puzzle)

**Start and menu.** 1. The words on the loading page (title and the rest) are the same as in the menu: keep them standing, only the
loading bar goes, and the real game behind fades in slowly in place of the background; no black moment. 2. A save option in the game.
3. Every setting changes the running game at once (graphics above all).
**Side roads.** 4. Cars line up at their sheds "like zombies". Make it a road that goes down underground, which only they use: whoever of
us goes that way is stopped, and says in a message bubble that they should go and get Naresh.
**Traffic.** 5. The road is much too empty: constantly vehicles, both ways, real traffic, not a jam. The thinking: if you don't overtake
you are slow; if you overtake all the time you may get hit. Look in the mirrors and ahead; a car can be hidden behind an oncoming
truck. Only good drivers survive. 6. A trick to try: while a player looks to one side, bring in a fast vehicle on the side they are not
looking at, never in front of their eyes. Not annoying. 7. Trucks seen from the side: the front hood is invisible.
**Station and things to pick up.** 8. The tape must be noticed (it merges with its surroundings), not shouted. 9. Tape put down (to open
a door) is gone for good: fix. 10. The tape jitters when picked up from the desk. 11. By the second, 16 litre fuel point lies a
spanner-like thing that looks as if you could take it: makes no sense. 12. The battery must be noticed too; in the hand it hangs low
and catches on things. 13. The screen part of putting the batteries in the charger is ugly: clean it. 14. All things to collect are
easy to notice. 15. Taking the journal: the book itself disappears from its place.
**Homes and sign.** 16. Every home is lit warm and cosy inside; the world must never be dull. 17. The road work sign (lane, 60 m): keep
it, make it decent.
**Tyre and van.** 18. The wheel pulled off goes into the hands, not onto the ground. 19. Driving off with loose nuts: the wheel flies off
and rolls on a way. 20. Something clips through under the nav panel, above the cabin button.
**Fuel.** 21. Pouring into the can is still not clear, the can is held far too low: the bar and the sinking can are good, but the cap
must open first and the liquid be seen going in.
**Windmill.** 22. E on the door really opens it, and the doorway is clear. 23. The whole windmill place looks too simple: build it
properly, to suit its puzzle. 24. Order: the windmill comes first, then the water works, in the jump menu and in the story.
Dropped by the user: a push off the nails.

## List 6 (the user, 2026-12-24, 12.12, after playing to the windmill). "Swarm it"

Their words, tidied (dictated: "harden" = honk, "drug" = truck, "keep left side" = the road works with the nails).

**Loading page.** 1. "Finding Naresh, Bessi and the 5 Roses" must not go into black. The words stay exactly where they are, into the main
menu; only the loading bar goes, and the game appears behind them. Faked, but it feels seamless.
**Indicators and overtaking.** 2. Our van has indicators; the car behind sees them and does not overtake. 3. Cars overtake even us when we
are slow, after looking whether somebody behind is overtaking already and whether the oncoming lane is clear. 4. "You always need to be
on point"; the traffic much more intelligent, not one simple rule for all.
**You on foot in front of one.** 5. Now the truck just stops, then turns. Each car and truck has its own behaviour. Aggressive: acts as if to
hit you: backs up (if no car is behind it), speeds up, brakes again, just to scare. It never hits on purpose while scaring; by accident it
can, and then you fly. Passive: goes round you, or just stops. The driver need not get out.
6. If I honk, people move, but not everybody respects the horn. Many kinds of driver: arrogant, careless and so on.
**Speeds.** 7. By Town Fuel some drive really fast: walking there you must take care, they can hit you. Some cars go 40 mph, some 60 on the
normal road. 8. The road has a speed limit, on a board; the player is not held to it. Within the limit our van tends not to get damaged;
over it, aggressive drivers and trucks may hit us or we them. Not scripted; it only teaches that the limit may be a good thing.
**Jams.** 9. When traffic jams at a junction I can get out and clear it: a mini game for that; then back into the van and on.
10. One car overtakes into the oncoming traffic and blocks it. Real intelligence: no jams; and if stuck they get out by themselves, each in
their own character.
**Town Fuel shop.** 11. Show the player they can look around: not the fuel can in front of the mirror; only the partly filled can, behind the
counter at the back. 12. The tape is still not clear: a sign on the counter above it, "useful to repair cars / whenever something breaks".
**Off the road.** 13. You may drive on the green, no invisible wall, but the world makes it hard. Snow: the van skids all the time, the road is
cleaner than the ground. Rain: on the grass you get stuck in mud, stop, clean each tyre with E, then get back on the road.
**Gears.** 14. A manual gear option: first, second and so on, moved physically with the mouse or the stick, and by shortcut buttons.
**Road works with the nails.** 15. Other cars go through the nails, I cannot. They must not: they see the nails; some park on the green verge,
a small driver gets out, scratches their head and looks at the nail; the road stays clear for me to try. Some aggressive ones go through, get
a puncture, have no spare, and stand broken down, far enough that our van doesn't hit theirs. 16. Cars must not pass through fences or the
black and white barriers. They need that collision only while somebody looks at them (speed).
**Tyre.** 17. Nuts laid on the ground look as if I must pick them up, but they go back by themselves. Keep them in his hand instead.
**Windmill.** 18. Once the junction has power and is open, the cars behind me don't come through: they stop at the windmill and turn round. They
should go on along the road and leave somewhere further. 19. The fence door into the windmill yard still doesn't open, it only looks open. It
must look like a door, and I open it and go in.

## List 7, 2026-12-24, after playing the waving (15 min, then 5 more for testing)
In their words, shortened: some cars and trucks float; some trucks or tractors don't obey; a car stuck in one place with its indicator on;
every car standing on the road should obey, and move left and right too, not only back and forth; polish the driving a little further on all
aspects; the stone and the throwing at the fuel station must be obvious; the hand at the wheel brace looks like a right hand on the left side;
both players should have a character like the NPCs have; bins on the way and near puzzles for punctured tyres and waste, a choice, never a must.

## List 8, 2026-12-24, their play after List 7 (20 min)
In their words, shortened: loading looks stuck at "building the world", show that it still loads, no tricks. Gears: too sensitive, a setting;
AUTO a button, not a gear; holding G shows the lever in a small window bottom left. Oncoming cars overtake too, some without an indicator.
Brake suddenly; a disc brake set from a store, wheel by wheel. The van left on the road: a car comes, honks; an arrogant one may hit it.
The flat at the town fuel station hung flat, not upright. The fuel can floats when poured from another side. The tape needs a clear home inside
the van, with an icon. Far over the limit: more arrogant drivers. Show where the jack goes. Progress while hanging the flat.
Map: drag, zoom, clear icons, windmill, places I passed look familiar, opens on my or P2's home; I see it when my partner has it.
Waves "not working" and unclear, a clear UI in front of a car. Snow barely drivable, all skidding, but able to get back to the road.
The brake-testing truck must not wait for us, it comes naturally. Heads follow the partner; some drivers look at people and puzzles.

## List 11, 2026-12-24
In their words, shortened: no saves except by roses; scatter the petals so players search the empty, abandoned and open buildings.
Answer to the choice: "let's go with roses only for saving".

## Traffic, 2026-12-25
In their words, shortened: a lot of work on the traffic system alone. Vehicles constantly get stuck when they make their turns; why do they collide with each other? First a demo build like a gym with a lot of cars; let me guide them and understand what is built, then we work on from there.

After trying the knot at D: one way to signal only, hold E and the mouse; no tap E for "come on". What is T, "stop", for, when they already stand? Which one is pushy, calm, arrogant, on his phone:
everything must be seen, all drivers look the same. That they creep forward was not visible. Head-butting a bonnet: nobody would think of it; teach the player first what a head-butt works on and what not.

## 2026-12-25, 15.17, after playing the small knot (the user's words)
"this is so much better damn, we'll keep the head butt on the windmill puzzle itself, u can work on ur fixes as well, but also when the person is on the phone, when i get close to him we should remove the traffic UI and have only E in the UI to show up to distract him or something and then i can get back in front of the car and guide him, he can say sorry in text bubble, if possible can we have a text bubble when they get stuck on the npc so it's even clear whether they gonna move, what's blocking them and so on.. also their indicator should show which way they want to move so i would clear the traffic according to that, and this could be a mini game like small puzzle we have to solve by clearing the traffic". Then: "swarm it".
Decided: the head-butt is taught at the windmill puzzle, not early at home.
15.24: "those msg boxes should also represent their character you know, like if they are arrogant and fast driver like that they should swear more, like \"ARE YOU FUCKING KIDDING ME!!, MOVE AWAY\" like this, each msg box is also their personality visually".
15.27: "also think about what if people are standing in front once the npc swears, just to be spiteful, the arrogant driver should behave then in his own way compared to patient driver, they should try to go around, run through us and so on, when arrogant driver rush drives and slightly crashes into our car or even pushed us while we blocked, then it should drive crazy and run away in the car, like how real world people would do, these kind of mini intricate details need to happen, the npc car is not just a car to fill the space, they have life of their own is what we are trying to simulate here". This changes the older rule in DriverMood that nobody hits a person on purpose.
15.33: "also remove those text on the top left corner, for hint, we would figure out some other way". Done: name, "on foot", the task and "(hold H for a hint)" are gone. OPEN: a new way to give hints. The H key shows nothing meanwhile; PlayTest's "holding H shows the hint" only reads hidden text now, so it proves nothing.

## 2026-12-25, from about 15.50: drivers that think (the user's words, shortened)
- "when i block the car ... it's also saying yeah thank you for leaving the way, and it drives around me ... only trigger when i moved away". Done.
- "few cars should also thank me in their own way, not all"; the knot "is not really that big, make it much more complex and interesting"; first lots of text bubbles, no looping of the same few, weather, surroundings, built on the spot ("why are you _____ like this").
- "how can we make this into an intelligent AI system for car NPC ... use neon, astra and u, swarm it, give me ur plan first, visually ... at least 10 unique ideas from each ... pick the top 3 out of 30 ... use psychology not only game dev". The plan: design/npc_ideas/plan.html. WAITS FOR THEIR YES (the bigger knot, Grandmother's Footsteps, road regulars).
- "even when they hit you, drive by you, overtake you, you overtake them and so many diff scenarios ... we need dialogue and intelligence on that asap".
- "make sure that bubbles don't pop up when they don't have to, like when they already left, there shouldn't be any text related to confusion or doubt, unless it's intentional, like 'what happened there, why was there traffic today, idk'".
- "when we go on the oncoming road they should be able to drive off from the road on the npc side, and certain npc would speed up even further to make us scared and crash into us, according to their characteristics; if we are not helping while the traffic is stuck they can call for help, one driver, or if we don't care and drive past them by taking a short cut they should call for us; certain npc call for help, certain npc just mock us".
- General (now in the skills library, me/references/idea-list.md): catch every idea and question, add my own on top, think a few steps ahead, solve everything, show at the end what was done. "Swarm it if the job is swarmable."
- 16.35: "make sure all the text bubbles are readable and everyday word use, it should read like humans do", about "I'd wave, but you're standing there in this snow. Take your time. Get warm soon.": "what the hell is this ... don't do this AI slop text there". Done: every line written again.
- 17.04: "A" (the wedding knot). 17.08: "the junction give me ur easy, medium and hardest you can create with actual solution, so i could tune it and see how well u create them". Made: design/junctions/junctions.html (playable, solution, tuning, solver). WAITS for their tuning before anything is built in the game.
- 17.38: "right now i can only see knot at D, there is no button for medium easy and hard thing how to access that then"; "A, do it in 30 min at max". Done: three buttons on the demo's desk.
- 18.10, after playing: "okay, push to our main game then, we still need to work on this, but this is good enough for the v1 of traffic". Pushed.
- 18.15 to 18.30, the junctions into the main game: "fix that ordinary car issue" (cars that only wait counted as stuck on the demo's board); "put this easy when p1 meeting p2 create junction and they have to solve it ... let the player know by the thought bubble saying maybe i should help ... some npc says like what is he gonna do ... maybe he is gonna help us from this hell ... so we encourage the player like a main character"; "then p1 and p2 when they are going to the windmill, now medium one"; then easy, medium, hard as random events, mostly optional; "make variety ... few hard, more medium and more and more easy ... but randomized"; "make sure all of the variety is actually solvable in those game roads, you can create new junctions to the map, new road as needed"; "we can just drive around them too ... first 2 should be they have to do it kind of thing ... around windmill section, if they want to enter into that area they have to solve this medium traffic because the main car is blocking the path to enter"; nothing past the windmill, "we'll go section by section".
- 19.27 to 19.45, after playing (Continue, an old save): "where the fuck i'm, where is p1 house, where is my truck"; "when the first truck came there was no one in front of them but before they turn they asked me to step away ... what did you check then"; the pause page: "don't put these kind of full text, it should be easy to read always", then of "1 rose, 2 of 3 petals": "it's almost there but not clear". Done, see the ledger.
- 20.24: "the sound is still running from the game though, even after i quited": fixed, see the ledger. Medium jams, must both have a job: "B, for now" (no, one can do it alone).

## List 12, 2026-12-25, about 23.35, after playing (the user's words, shortened)
- Phone: everything on the arrow keys. Split view with a horizontal divide: "the UI is not really that good for that screen, phone is not clearly visible".
- Gears: hold the right mouse button and move the lever. H horn, Q engine.
- "if van broke down and i have the correct parts, like tape, coolant, fuel can ... it should work without any issue"; after damage, coolant and repair it still ran badly.
- "when p1 inside the van p2 cannot put coolant on it even the engine off".
- No bonking the car until the windmill unlocks it.
- "when the tape fell into the oil that leaked from the van i can't pick it up, also check for other stuff like this".
- Something that makes P2 enjoy the waiting time.
- Controls swappable like It Takes Two: either side of the screen with keyboard, pad or the PXN wheel; "don't fix the P1 for keyboard or joystick and p2 for joystick or keyboard, that should be customizable".
- First "we'll discuss this" for the phone and the split view, then "work on everything": built with my picks, theirs to change after playing.

## List 13, 2026-12-28, about 15.10, after playing home to P2's house (the user's words, sorted, close to verbatim)
STATE: written down, nothing built. Rule: the traffic parts are developed in the traffic gym first.

**Menu**
1. The control screen and settings look bad: make them good and professional. Scrolling changes the settings' values: it must not.
2. The menu says "play together", not "play together online". Inside it: a choice of online or local co-op.

**P1's home and garage**
3. The van's right tyre is off at the start. P1's first task: put it on. All tools on the desk; garage cleaned up, professional.
4. Teach it visually first, not through UI or text; "you have to teach them visually as well as text".
5. Then teach where tools go: open the van's back door, everything is kept inside, not outside. Label everything: fuel, coolant, brakes, torch, tape.
6. Players can go in at the back, walk about inside while driving, take the short way to the driver's seat.
7. Less fuel: an empty or half can at home. Full fuel only at really abandoned places, fuel stations and the like.
8. At home they learn every van thing: tyre and puncture, tape for repairs, fuel, coolant. The van starts under a tarp (make it look professional); take it off, open the bonnet, work on the parts.
9. Brakes on hold: they only get stored. At most four "bricks" [brake discs?]. The disc is hard to see: make it easy to see and pick up.
10. A door should open while holding the tape as well. Carried things get blocked by doors when you move a certain way: solve.
    KEEP: a heavy brake disc breaks the window ("those kind of things which are sandbox ... really cool").

**Traffic (in the gym first)**
11. One quick, easier traffic puzzle right as P1 leaves home for the main road.
12. Drivers ask for help a second or two after you arrive; it must always be clear that you are stuck and must do something.
13. A tutorial goal may be shown there: get in front of the vehicle in the junction.
14. The text bubbles are hard to see: make them pop.
15. Whom to move is unclear, as some characters (arrogant) don't move. The one on his phone is unclear: show the phone clearly, a bubble like "oh my god, he is on his phone again", make it clear you must distract him. "I think we have to remove the phone one for [this one?]"
16. The easy one makes no sense: the truck wanted to go the wrong way. Whoever is in a wrong lane moves when told; if there is no way to the right side, work out how.
17. P1 alone gets one jam at home and one a few blocks after the fuel station. Not three.
18. Driving fast uses more fuel than driving slowly.

**The nails and the puncture**
19. Now players think they must avoid it and lose time, and the drivers go away: it looks like a jam to clear. Instead: normal driving at any speed, then an accident happens right in front, a second before; nails, no way to avoid them.
20. Show clearly that most traffic can be driven round: a bubble like "I'm not doing this again", not negative.
21. Make it clear which tyre is flat. The van pulls gradually to that side; steering still works both ways.

**P2's home**
22. More for P2 to do while P1 drives: once they have the torch, a cave behind the house with a few things useful for the trip (we work out what).
23. The map on the desk does not look like a map; map and journal clear to take, by environmental storytelling, no light on them.
24. The snowball place is unclear and not professional: the player builds it for himself, plays with it, throws at oncoming traffic.
25. Idea: only P2 learns the tyre change, then helps P1 when it goes flat before P2's house. How to teach it without a van? "I think this one should make more sense."
26. The road at both houses blends into the ground: make it much clearer.
27. The slope at P2's is there to teach the handbrake, but you can leave the van on the road. The van must come up to the house; both carry something to it.
28. More to do in the sandbox. Throwing is not fun: delay, hard to hit. Make it fun.

**Added 15.33 (the user):**
29. The way to P2's house goes up and down like in the mountains. Driving in manual, you must really pick the gear: first pulls the van up a slope much harder than second or third, as it has the torque. TO DISCUSS, not built.
30. P2's house moves a bit further up the mountain; P1 drives round the mountain to it. P2 can get the binoculars or the head-butt already here, to have things to play with. Mechanics that come later may move forward: "nothing is fixed in this game yet"; GPT, Neon and Claude are free to switch things round. TO DISCUSS, not built.
31. (15.53) Speech bubbles: players don't look up and miss them. Bring them down into the normal view, make it clear they come out of the driver, and type the words out instead of showing the full text at once. IN WORK with the first jam.
