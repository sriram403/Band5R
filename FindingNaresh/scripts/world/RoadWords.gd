class_name RoadWords
extends RefCounted
## What drivers say about what just happened between them and the players (the user, 2026-12-25: "when they hit you,
## drive by you, overtake you, you overtake them and so many different scenarios ... we need dialogue and intelligence
## on that"). RoadTalk notices it, this puts it in the driver's own words.
## Whole phrases filled in from what is true right now: {do}: what the one on foot does ("crouching"), {w}: the weather
## (" in this snow", or nothing). Swearing is at the driving and the situation, never at who somebody is.
## AGAIN: the same thing a second time from the same driver: short, he remembers having said it. After that: nothing.

const M := TrafficCar.Mind

const LINES := {
	# he goes past the players' van
	"overtakes": {
		M.PASSIVE: ["Just passing. Safe trip!", "Don't mind me, coming past!", "Lovely van! Bye now!",
			"Coming past, lovely day for a drive!", "Room for both of us, cheerio!", "Smooth sailing ahead, friend!", "Just nipping by, enjoy the scenery!"],
		M.CAREFUL: ["Sorry! Just getting past!", "Oh dear, oh dear, I'm overtaking!", "Passing, very carefully{w}!",
			"Indicating, mirror, shoulder, okay, passing!", "Deep breath, steady wheel, almost past!", "Please stay in your lane, passing now!", "Oh gosh, wide van, squeezing past!"],
		M.CARELESS: ["oh, am i overtaking? cool", "bye van", "wait, was that a camper",
			"oh sick camper, anyway bye", "passing while eating fries, talent", "wait was that my exit, nah", "zoom past the house on wheels"],
		M.ARROGANT: ["Some of us have places to be.", "Watch how it's done.", "Do they give licences to anyone now?",
			"Excuse me. Important people coming through.", "Do try to keep up.", "A camper van. How tragic.", "Passing. Try not to wobble."],
		M.AGGRESSIVE: ["LEARN TO FUCKING DRIVE!", "MY GRANDMA DRIVES FASTER THAN THAT!", "OUT OF THE WAY, YOU ROLLING SHED!",
			"GET THAT ROLLING TENT OUT OF HERE!", "MOVE IT, YOU FUCKING BRICK!", "PASSING THIS DAMN SNAIL FINALLY!", "HELL YES, EAT MY EXHAUST!"]},
	# the van goes past him
	"overtaken": {
		M.PASSIVE: ["Go ahead, no hurry here.", "Somebody's got somewhere to be!", "After you, my friend.",
			"Off you pop, safe travels!", "Goodness, that camper has spirit!", "Wave as you go past, friends!", "Plenty of road, enjoy the breeze!"],
		M.CAREFUL: ["Oh my, that was close!", "Please be careful{w}!", "Goodness, overtaking{w}!",
			"Whoa, my mirrors shook!", "Steady now, let them go past!", "Oh dear, that breeze pushed me!", "Take the lead, I prefer second!"],
		M.CARELESS: ["huh, where did they come from", "whoa. fast van", "did we just race",
			"yo that camper got turbo or what", "wait when did they get ahead", "fair play, sick overtake tbh", "guess im slow, back to my feed"],
		M.ARROGANT: ["In that thing? Unbelievable.", "Enjoy it. It won't last.", "I let them. Obviously.",
			"Cute. A little burst of speed.", "Overtaking me? Bold choice.", "I'm conserving fuel. Obviously.", "Enjoy the view from the front."],
		M.AGGRESSIVE: ["OH NO YOU DON'T!", "DID A FUCKING CAMPER JUST PASS ME?!", "YOU WANT A RACE?! YOU'VE GOT ONE!",
			"NOT IN THAT FUCKING CRATE YOU DON'T!", "OH HELL NO, GET BACK HERE!", "DAMN CAMPER THINKS IT'S A ROCKET!", "SCREW THIS, FLOORING IT NOW!"]},
	# ... far too fast
	"speeding": {
		M.PASSIVE: ["Slow down, friend, live longer!", "Whoa there! The road isn't going anywhere.",
			"Goodness me, someone's kettle is boiling!", "Careful now, dinner can wait!", "Whoa! Flying by like a comet!", "Easy on the pedal, friends!"],
		M.CAREFUL: ["That's far too fast{w}!", "They'll kill somebody like that!",
			"My word, that shook the whole car!", "Too fast, way too fast!", "Oh heavens, slow down before the bend!", "I nearly dropped my steering wheel!"],
		M.CARELESS: ["zoom", "that van is FLYING lol",
			"bro thinks this is a racetrack", "wait was that a blur or a van", "okay speedrun strats i respect it", "my coffee spilled just watching that"],
		M.ARROGANT: ["How vulgar.", "They'll be in a ditch by the next bend.",
			"Reckless. And in a caravan, no less.", "Tickets exist for a reason.", "Zero class, maximum noise.", "Some people have no respect for tarmac."],
		M.AGGRESSIVE: ["WHAT THE FUCK WAS THAT?!", "ARE YOU TRYING TO KILL ME?!",
			"SLOW THE FUCK DOWN, MANIAC!", "WHAT IN THE BLOODY HELL WAS THAT?!", "YOU'LL WRAP THAT SHIT AROUND A TREE!", "FUCKING ROCKET ON FOUR WHEELS!"]},
	# he is stuck behind the van, which crawls along
	"slow": {
		M.PASSIVE: ["Nice and slow. I like it.", "No rush. I'm enjoying the view.",
			"Lovely pace, time to admire the trees!", "No rush at all, I brought snacks.", "A nice gentle cruise, how relaxing!", "Take your time, the road's all ours."],
		M.CAREFUL: ["Slow is good. Slow is safe.", "Is something wrong with their van?",
			"Nice and steady, I like this speed.", "Good braking distance, very sensible!", "No hurry, better late than dented!", "Staying back, keeping it safe."],
		M.CARELESS: ["are we even moving", "ok i have time for one more video",
			"sick, i can answer all my texts", "pretty sure a snail just passed us", "gonna finish this whole episode back here", "wait is the handbrake still on"],
		M.ARROGANT: ["Is this a funeral?", "The pedal on the right. Try it.", "I could walk faster than this.",
			"I've aged three years behind this van.", "Is the engine actually turned on?", "Fascinating. A parked car that rolls.", "My calendar is weeping right now."],
		M.AGGRESSIVE: ["DRIVE! IT'S THE PEDAL ON THE RIGHT!", "MOVE THAT FUCKING TIN CAN!", "I'M GROWING OLD BACK HERE!",
			"PUSH THE FUCKING GAS PEDAL ALREADY!", "MY WATCH IS TICKING, MOVE THIS SHIT!", "ARE WE DRIVING OR FUCKING CAMPING?!", "GET OUT OF FIRST GEAR, DAMN IT!"]},
	# the van sits on his bumper
	"close_behind": {
		M.PASSIVE: ["You're very close, my friend.", "Plenty of road for both of us!",
			"Bit cosy back there, friend!", "Careful, my bumper is ticklish!", "Give us a smidge of room, pal!", "We can share the road without hugging!"],
		M.CAREFUL: ["They're so close! Why are they so close?", "Please keep back{w}!",
			"Too close! I can see their dashboard!", "Oh no, what if I have to brake?!", "Please back off, my palms are sweaty!", "Too near, way too near!"],
		M.CARELESS: ["is that van following me", "hi, van in my mirror",
			"bro is practically in my backseat", "free headlights right in my eyes, nice", "wait are we towing each other now", "chill van, personal space pls"],
		M.ARROGANT: ["Back off. This paint is new.", "Any closer and you're paying my insurance.",
			"My rear bumper costs more than your van.", "Tailgating is deeply unattractive.", "Back off. You're ruining my mirror view."],
		M.AGGRESSIVE: ["GET OFF MY ARSE!", "BACK THE FUCK UP!", "WANT TO SIT IN MY BOOT?!",
			"GET OUT OF MY FUCKING BOOT!", "BACK OFF BEFORE I SLAM THE BRAKES!", "STOP RIDING MY DAMN BUMPER!", "YOU TRYING TO CLIMB IN MY TRUNK?!"]},
	# the van comes at him on his side of the road
	"wrong_side": {
		M.PASSIVE: ["Other side, my friend!", "Whoa, whoa, over there please!",
			"Whoa there, wrong lane, friend!", "Oops, head back over to your side!", "Careful now, that's my bit of tarmac!", "Easy! Let's not meet bumper to bumper!"],
		M.CAREFUL: ["Wrong side! Oh God, wrong side!", "They're coming right at me!",
			"Head-on! Oh God, pick a lane!", "Wrong side! Brakes, brakes, brakes!", "Oh heavens, steer back over!", "My life just flashed past!"],
		M.CARELESS: ["are they on my side or am i on theirs", "uh. van. VAN!",
			"yo wrong side bro, pretty sure", "wait am i in the wrong country", "uhh that van is getting real big", "hold on, steering with my knee here"],
		M.ARROGANT: ["My lane. Mine.", "I'm not moving. They will.",
			"Kindly return to your own hemisphere.", "You're in my lane. Fix it.", "I pay taxes for this side.", "Bold move. Wrong side, though."],
		M.AGGRESSIVE: ["WRONG FUCKING SIDE!", "GET OUT OF MY LANE!", "ARE YOU BLIND?!",
			"GET BACK IN YOUR FUCKING LANE!", "WRONG SIDE, YOU DAMN MENACE!", "WHAT THE SHIT ARE YOU DOING THERE?!", "MOVE OVER, THIS IS MY FUCKING ROAD!"]},
	# ... and he speeds up at them
	"chicken": {
		M.ARROGANT: ["Let's see who blinks first.", "I never move. Ask anyone.", "They'll swerve. Watch.",
			"I don't flinch. Good luck.", "You'll fold before I do.", "My lane, my terms.", "Watch who gives way first."],
		M.AGGRESSIVE: ["COME ON THEN! COME ON!", "LET'S FUCKING DANCE!", "I'M NOT MOVING! ARE YOU?!",
			"YOU WANT A FUCKING SHOWDOWN?! FINE!", "NOT MOVING AN INCH, BRING IT ON!", "LET'S SEE WHO FUCKING BLINKS!", "SCREW YOUR BRAKES, FULL THROTTLE!"]},
	# he had to go off the road for them
	"swerved": {
		M.PASSIVE: ["Well! The grass is nice too.", "No harm done. Mind your side, friend!",
			"Well, a little picnic on the verge!", "Off-roading today, how exciting!", "Good thing I checked my suspension!", "Whew! Fresh grass smells lovely though."],
		M.CAREFUL: ["I'm in the grass! They put me in the grass!", "My heart. Oh, my heart.",
			"I'm off the tarmac! Oh my nerves!", "Into the verge! Everything is rattling!", "I need a lie-down after that!", "Thank goodness the grass was soft!"],
		M.CARELESS: ["why am i in a field", "whoa. did i sleep",
			"cool, guess im off-roading now", "wait when did the road turn green", "dropped my phone in the footwell, rip", "okay new shortcut unlocked i guess"],
		M.ARROGANT: ["I meant to do that.", "Not a word. To anyone.",
			"Grass on my tyres. Unforgivable.", "I chose the scenic route. Obviously.", "You owe me a full valet.", "Dirt. On these rims. Disgraceful."],
		M.AGGRESSIVE: ["YOU PUT ME IN THE FUCKING GRASS!", "I'LL REMEMBER THAT VAN!",
			"YOU RAN ME OFF THE FUCKING ROAD!", "YOU SHOVED ME INTO THE FUCKING VERGE!", "FUCKING MANIACS, MY POOR SUSPENSION!"]},
	# stuck, the players are there and do nothing: some call for help, some make fun of them
	"call": {
		M.PASSIVE: ["Friends! Could you give us a hand?", "Hello! We could use some help here!",
			"Hello there! Fancy lending a hand?", "Lovely day to help untangle this!", "Friends, a quick nudge would save us!", "Yoo-hoo! Any chance of a hand here?"],
		M.CAREFUL: ["Excuse me! Could somebody help us, please?", "Please, we're stuck! Can you help?",
			"Oh dear, we're completely boxed in!", "Excuse me, could someone wave us out?", "Somebody help, I'm going to miss tea!"],
		M.CARELESS: ["hey can one of you like, direct us", "um, help? anyone?",
			"yo anyone gonna fix this jam or", "lowkey stuck, little help maybe", "hey van guys, got any ideas", "stuck here, battery on four percent"],
		M.ARROGANT: ["You two. Make yourselves useful.", "Enjoying the show? Sort this out.",
			"Don't just gawk. Clear the road.", "Surely one of you can direct traffic.", "Fix this mess. I'm already late.", "Standing around won't move these cars."],
		M.AGGRESSIVE: ["DON'T JUST STAND THERE! DO SOMETHING!", "ARE YOU TWO JUST GOING TO WATCH?!",
			"GET OFF YOUR ARSES AND HELP US!", "DO SOMETHING ABOUT THIS FUCKING JAM!", "STOP GAWKING AND CLEAR THIS SHIT!", "MOVE SOME METAL ALREADY, DAMN IT!"]},
	# ... and drive past them all
	"left": {
		M.PASSIVE: ["Oh... you're leaving? Safe trip, then.", "Wait, friends! We're still stuck!",
			"Oh, off you go! Good luck ahead!", "Well, somebody found a way through!", "Safe journey, we'll catch up later!", "Don't forget about us back here!"],
		M.CAREFUL: ["Please don't leave us here!", "Wait! Come back! Please!",
			"Wait, how did they get past?!", "Oh no, now we're really stuck!", "Come back, we still can't move!", "They left us in this dreadful jam!"],
		M.CARELESS: ["wait, they can just drive round?", "oh. bye i guess",
			"bro really just dipped on us", "wait that worked, sick move tbh", "okay guess we live here now", "rip us, enjoy the open road"],
		M.ARROGANT: ["A shortcut. How brave.", "Off they go. Useless, both of them.",
			"Charming. Abandoning the rest of us.", "Typical. Zero civic duty.", "Go on then. Run along.", "I'll remember that little stunt."],
		M.AGGRESSIVE: ["OH, NICE! JUST FUCK OFF, THEN!", "THANKS FOR NOTHING, ARSEHOLES!", "HA! HOPE YOU GET A FLAT!",
			"OH SURE, JUST FUCKING LEAVE US HERE!", "SCREW YOU GUYS, THANKS FOR SHIT!", "REAL CLASSY, DRIVING OFF LIKE THAT!", "HOPE YOUR FUCKING ENGINE OVERHEATS!"]},
	# he overtakes somebody and comes at the van himself
	"my_fault": {
		M.PASSIVE: ["Sorry! Sorry! My mistake!", "Oops, I'll tuck back in!",
			"Whoops-a-daisy, my bad entirely!", "Oh! Pulling straight back in, sorry!", "Misjudged that gap, apologies, friends!", "Too eager there, tucking right back!"],
		M.CAREFUL: ["Oh no, oh no, I misjudged it!", "Sorry! I shouldn't have!",
			"Oh no, bad gap, bad gap!", "Pulling back! I'm terribly sorry!", "Shouldn't have tried it, oh dear!", "My fault, completely my fault!"],
		M.CARELESS: ["oh shit, oncoming", "oops, wrong lane",
			"whoa ok did not check that lane", "my bad, looked clear on my screen", "oopsie, sneaking back over here", "lol almost made a bad choice"],
		M.ARROGANT: ["They'll make room. They always do.", "Move over. I'm overtaking.",
			"I had plenty of room. Mostly.", "Don't panic. I'm tucking back in.", "Slight miscalculation. Carry on.", "Make space. I'm clearly busy."],
		M.AGGRESSIVE: ["MOVE OVER! I'M COMING THROUGH!", "ONE OF US HAS TO BRAKE, AND IT ISN'T ME!",
			"SHIT, BAD GAP! MAKE SOME ROOM!", "MOVE OVER, I'M ALREADY COMMITTED!", "FUCK IT, SQUEEZING BACK IN!", "DON'T JUST SIT THERE, BRAKE DAMN IT!"]},
	# the van honked at him
	"honked": {
		M.PASSIVE: ["Hello to you too!", "Yes, yes, I hear you.",
			"Cheerful little horn you've got there!", "Wave and a beep, lovely!", "Nice tune, bit loud though!"],
		M.CAREFUL: ["What? What did I do?", "Oh! Sorry! Sorry!",
			"Eek! That gave me such a fright!", "Oh! Did I drift? So sorry!", "Goodness, my heart nearly stopped!", "Please, no sudden horns!"],
		M.CARELESS: ["was that for me", "nice horn",
			"whoa loud, almost dropped my phone", "cool horn, ten out of ten", "wait am i supposed to do something", "haha honk honk, classic"],
		M.ARROGANT: ["Honk again. See if I care.", "How charming. A horn.",
			"Noise won't make you faster.", "How terribly loud and unnecessary.", "Save your horn for someone who cares.", "Keep honking. I'll go slower."],
		M.AGGRESSIVE: ["HONK AT ME AGAIN! I DARE YOU!", "SHOVE THAT HORN!", "I'VE GOT ONE TOO, YOU KNOW!",
			"HONK THAT DAMN THING ONE MORE TIME!", "SHUT THAT FUCKING NOISE UP!", "YEAH, I HEAR YOUR SHITTY HORN!", "STOP FUCKING LEANING ON THAT HORN!"]},
	# the van ran into him: a touch, a real crash
	"touched": {
		M.PASSIVE: ["Oops! No harm done.", "It's only a bumper, friend.",
			"Little love tap! No harm done.", "Just a gentle nudge, all good!", "Boop! We're both still rolling!", "Barely felt it, safe travels!"],
		M.CAREFUL: ["Oh! You touched my car!", "Was that a scratch? I heard a scratch.",
			"Oh dear, did we just scrape?!", "My paint! Please say it's fine!", "That made a horrible clunk!", "Oh no, I'll have to check that!"],
		M.CARELESS: ["hey. did something bump me", "ow. what was that",
			"yo did the road just bump me", "wait was that a pothole or you", "minor tap, we chill i think", "oof my drink just shook"],
		M.ARROGANT: ["That is real paint, you know.", "Touch it again and I'll send you a bill.",
			"Keep your rust off my bodywork.", "That scratch is coming out of your pocket.", "Zero spatial awareness. Truly tragic.", "Watch the paint. It's custom."],
		M.AGGRESSIVE: ["THAT'S MY FUCKING CAR!", "DID YOU JUST HIT ME?!", "USE YOUR DAMN BRAKES!",
			"DON'T FUCKING SCRAPE MY CAR!", "WATCH WHERE YOU'RE POINTING THAT SHIT!", "THAT'S A DENT, YOU DAMN MENACE!", "KEEP YOUR RUSTY BUMPER OFF ME!"]},
	"crashed": {
		M.PASSIVE: ["Oh my. Is everyone all right?", "Well. That's a day I won't forget.",
			"Goodness gracious, what a wallop!", "Well, that's woken me right up!", "Crumpled metal, intact spirits, I hope!", "Oh dear, time to swap details!"],
		M.CAREFUL: ["My car! Oh, my poor car!", "I'm shaking. Look, I'm shaking!",
			"My bumper! My poor little bumper!", "Everything's bent! I'm hyperventilating!", "Oh heavens, the insurance forms!", "I knew today felt unlucky!"],
		M.CARELESS: ["whoa. was that me?", "mum is going to kill me",
			"bro we just wrecked, wild", "rip my car, wait is my phone okay", "okay that was definitely a big bang", "lol insurance is gonna hate this"],
		M.ARROGANT: ["You'll hear from my lawyer.", "Do you know what this car costs?",
			"Unbelievable. Simply unbelievable.", "The waiting list for parts is months.", "My solicitor will enjoy this.", "Total incompetence. Complete ruin."],
		M.AGGRESSIVE: ["WHAT THE FUCK IS WRONG WITH YOU?!", "LOOK AT MY CAR! LOOK AT IT!", "WHO TAUGHT YOU TO DRIVE?!",
			"YOU FUCKING WRECKED MY CAR!", "WHAT THE ACTUAL HELL WAS THAT?!", "LOOK AT THIS DAMN MESS YOU MADE!", "LEARN TO USE YOUR FUCKING BRAKES!"]},
	# he goes past somebody on foot beside the road
	"passes": {
		M.PASSIVE: ["Hello there! Keep warm!", "Long way to walk, friend!", "Good day to you!",
			"Lovely stretch of the legs, friend!", "Fresh air does wonders, cheerio!", "Take care out on the verge, friend!"],
		M.CAREFUL: ["Oh, a person. Slowly, slowly.", "Stay on the side, please!", "They must be frozen out there.",
			"Pedestrian! Giving plenty of room!", "Slowing right down, stay safe there!", "Oh dear, so exposed out on foot!", "Careful now, keep to the verge!"],
		M.CARELESS: ["was that a person", "oh hi. bye", "who walks out here",
			"oh a walker, rare spawn", "bro is getting their steps in", "wait why is someone out here"],
		M.ARROGANT: ["Pedestrians. How charming.", "No, I don't give lifts.", "Mind the paint.",
			"Walking. How terribly quaint.", "Stay well clear of my mirrors."],
		M.AGGRESSIVE: ["GET A FUCKING CAR!", "OFF THE ROAD, LEGS!", "WHAT ARE YOU LOOKING AT?!",
			"STICK TO THE GRASS, DAMN IT!", "WHO THE HELL WALKS OUT HERE?!", "BUY A FUCKING CAR ALREADY!", "STAY CLEAR OF MY DAMN PAINT!"]},
	# ... who does something odd: {do}
	"odd": {
		M.PASSIVE: ["Why are you {do}{w}, my friend?", "{do}{w}! Good for you!", "Having fun, {do}{w}?",
			"Enjoy {do}{w}, friend!", "{do}{w}! Fair enough!", "Nothing beats {do}{w}!"],
		M.CAREFUL: ["Why are they {do}{w}?", "Is that safe, {do}{w}?", "Oh dear, somebody's {do}{w}.",
			"Someone's {do}{w}!", "Please stop {do}, I'm nervous!", "Not safe, {do}{w}!"],
		M.CARELESS: ["lol somebody's {do}{w}", "why are they {do}", "did i just see someone {do}",
			"bro is {do}{w}", "respect for {do} tbh", "new trend just dropped, {do}", "wait someone is {do} lol"],
		M.ARROGANT: ["{do}{w}. Of course.", "Somebody pays for this road, and you're {do}.", "Why is that person {do}{w}?",
			"{do}{w}. How quaint.", "Really? {do} by a road?", "Not even surprised they're {do}.", "{do}{w}. Peak culture."],
		M.AGGRESSIVE: ["WHY THE FUCK ARE YOU {do}{w}?!", "WHO GOES {do}{w}?!", "STOP {do}, YOU LUNATIC!",
			"FUCKING {do}{w}?!", "WHAT THE HELL, {do}?!", "STOP FUCKING {do} OUT HERE!", "BULLSHIT! {do}{w}?!"]},
	# ... who stands on the road: he has to swing round them
	"in_road": {
		M.PASSIVE: ["Careful, friend, that's the road!", "I nearly didn't see you!",
			"Careful, friend, tarmac's for tyres!", "Whoa! Almost gave you a lift!", "Step onto the grass, pal!", "Nearly clipped your boots there!"],
		M.CAREFUL: ["Get off the road, please!", "Oh God, I nearly hit you!",
			"Person on the tarmac! Swerving!", "Oh my heart, please step aside!", "Don't stand in the lane, please!", "Goodness, I nearly braked through the floor!"],
		M.CARELESS: ["whoa, person", "oh shit, didn't see you there",
			"yo watch out, almost tapped you", "wait thats not a traffic cone", "bro standing in the road, bold", "whoa chill, my reflexes arent great"],
		M.ARROGANT: ["The road is for cars.", "I could have been scratched.",
			"This is a carriageway, not a lounge.", "Step aside before you dent my grille.", "The verge is right there. Use it.", "Move. I refuse to scuff my tyres."],
		M.AGGRESSIVE: ["GET OFF THE FUCKING ROAD!", "ARE YOU TIRED OF LIVING?!", "NEXT TIME I WON'T SWERVE!",
			"GET YOUR ARSE OFF THE TARMAC!", "THIS IS A FUCKING ROAD, MOVE!", "YOU WANT A BUMPER TO THE SHINS?!", "STEP ASIDE, DAMN IT!"]},
	# he hit somebody or the van; the kind say sorry, the others run
	"hit_person": {
		M.PASSIVE: ["Oh no, I'm so sorry! You all right?", "Goodness! Are you hurt, friend?",
			"Oh heavens, I'm dreadfully sorry!", "Goodness me, I didn't brake in time!", "Terribly sorry, that was all my fault!", "Oh no, I'm so, so sorry!"],
		M.CAREFUL: ["Oh God, sorry! Are you hurt?", "I hit somebody! I'm so, so sorry!",
			"I hit someone! Oh God, I'm sorry!", "My brakes failed me, I'm so sorry!", "Oh heavens, what have I done?!", "I'm shaking, I'm terribly, terribly sorry!"],
		M.CARELESS: ["omg sorry!! didnt see u", "oh no oh no. are u ok??",
			"omg nooo im so sorry", "bruh i was looking down, my bad", "oh crap sorry, did not see you", "yikes my bad, hope youre good"],
		M.ARROGANT: ["Oh shit. Nobody saw that.", "They jumped in front of me. Clearly.", "I was never here.",
			"They stepped right out. I'm leaving.", "Not my problem. Driving on.", "Nobody saw a thing. Keep moving.", "Ridiculous place to stand. Goodbye."],
		M.AGGRESSIVE: ["OH SHIT! OH SHIT! GO GO GO!", "FUCK! FUCK! DRIVE!", "I TOLD YOU TO MOVE! OH SHIT!",
			"OH SHIT, HIT THEM! FLOOR IT!", "FUCK THAT, I'M OUT OF HERE!", "DAMN IT, THEY JUMPED OUT! GO!", "SHIT! SHIT! DON'T LOOK BACK!"]},
	"hit_van": {
		M.PASSIVE: ["Oh no, your lovely van! Sorry!", "That was my fault, friend. Sorry!",
			"Oh dear, I've bumped your lovely van!", "Dreadfully sorry about the camper!", "My fault completely, poor van!", "Oh no, I scraped your paint!"],
		M.CAREFUL: ["I touched your van! I'm so sorry!", "Oh dear, is there a dent? Sorry!",
			"I hit their camper! I'm so sorry!", "Oh dear, I misjudged the distance!", "Terribly sorry, I'll pay for that!", "My brakes! So sorry about your van!"],
		M.CARELESS: ["oops. sorry about the van", "omg sorry, i was on my phone",
			"oops tapped the camper, my bad", "sorry bout the van, was texting", "oh snap, scratched the house car", "my bad van, slipped on a fry"],
		M.ARROGANT: ["Oh shit. Their van. I'm gone.", "It had that dent before.",
			"Minor scuff. They won't even notice.", "That van had no business being there.", "Not stopping for a camper. Bye.", "That scratch was definitely already there."],
		M.AGGRESSIVE: ["OH SHIT, THEIR VAN! GO GO GO!", "WHY WAS IT FUCKING THERE?! GO!",
			"SHIT, CLIPPED THE CAMPER! MOVE IT!", "FUCK, THAT'S A DENT! FLOOR IT!", "DAMN VAN WAS IN MY WAY! GO!", "OH HELL, SCRAPED IT! OUTTA HERE!"]},
	# he runs and the players come after him
	"chased": {
		M.ARROGANT: ["Are they following me? They're following me.", "Stop following me, you peasants.",
			"Honestly, how petty. Leave me alone.", "Following me? Pathetic.", "I'm not pulling over for a van.", "Lose them. This is beneath me."],
		M.AGGRESSIVE: ["THEY'RE BEHIND ME! SHIT! SHIT!", "LEAVE ME ALONE! IT WAS AN ACCIDENT!",
			"SHIT, THEY'RE STILL ON MY TAIL!", "BACK OFF, IT WAS A DAMN ACCIDENT!", "FUCK, THIS VAN WON'T QUIT!", "STOP CHASING ME, DAMN IT!"]},
	# out of a jam and on his way: he still thinks about it. To himself, no question to the players
	"after": {
		M.PASSIVE: ["Well, that was an adventure.", "What a day. Dinner will be cold.",
			"Well, we got through! Kettle's waiting.", "Nice to stretch the engine again!", "All sorted, what a lovely relief.", "Smooth roads ahead at last!"],
		M.CAREFUL: ["I'm never taking this road again.", "Breathe. It's over. Breathe.",
			"Thank goodness that's finally over.", "Deep breaths. Open road again.", "My shoulders are up by my ears.", "Never again. Taking the bypass next time."],
		M.CARELESS: ["what happened there? why was there traffic, idk", "wait, was that jam because of me",
			"sweet, moving again, lost my streak tho", "finally, my playlist looped three times", "ok back to cruising and scrolling"],
		M.ARROGANT: ["An hour of my life, gone. For what?", "Amateurs. All of them.",
			"Precious time wasted. Truly appalling.", "Finally. Open tarmac as it should be.", "Some people shouldn't hold licences.", "That delay was deeply beneath me."],
		M.AGGRESSIVE: ["WHAT THE FUCK WAS THAT ALL ABOUT?!", "WHY WAS THERE EVEN TRAFFIC HERE?!",
			"FINALLY OUT OF THAT FUCKING MESS!", "WHAT A DAMN WASTE OF FUEL!", "BLOODY TRAFFIC, RUINED MY WHOLE DAY!", "THANK FUCK WE'RE MOVING AGAIN!"]},
}

## The second time.
const AGAIN := {
	"chicken": ["", "", "", "Again? You'll lose again.", "ROUND TWO! COME ON!"],
	"swerved": ["The grass again!", "Not the grass again!", "grass again", "I like this grass.", "THE GRASS AGAIN?! I'LL FIND YOU!"],
	"call": ["Still stuck, friends!", "Please? Anybody?", "still stuck btw", "Still useless, I see.", "STILL WATCHING?! HELP US!"],
	"left": ["There they go again.", "They're leaving us again!", "bye again", "Gone again. Typical.", "THERE THEY GO AGAIN! COWARDS!"],
	"overtakes": ["Me again!", "Sorry, me again!", "oh hey, same van", "Behind me, where you belong.", "AND STAY BEHIND ME!"],
	"overtaken": ["There they go again.", "Oh, not again!", "that van again", "Again? Pathetic.", "YOU AGAIN?!"],
	"slow": ["Still nice and slow.", "Still so slow...", "still behind the van", "Still crawling. Wonderful.", "STILL?! COME ON!"],
	"close_behind": ["Still there, friend?", "They're still there!", "still there huh", "Still there. How sweet.", "STILL ON MY ARSE?!"],
	"wrong_side": ["Other side! Again!", "Not again!", "uh, van again", "Again. My lane.", "AGAIN?! WRONG SIDE!"],
	"honked": ["I heard you the first time!", "I said sorry!", "yes, hi", "Yes. A horn. We know.", "SHUT THAT THING UP!"],
	"touched": ["Again? Careful, friend!", "You did it again!", "ow, again", "That's two bills.", "AGAIN?! ARE YOU SERIOUS?!"],
	"crashed": ["Oh my. Once more?", "Why does this keep happening?", "again??", "My lawyer will love you.", "AGAIN?! WHAT IS YOUR PROBLEM?!"],
	"passes": ["Still walking? Good legs!", "Oh, they're still out here.", "same person. weird", "Still on foot. Tragic.", "STILL WALKING?! HA!"],
	"odd": ["Still {do}! Wonderful.", "Still {do}? Oh dear.", "still {do} lol", "Still {do}. Pathetic.", "STILL {do}?! SERIOUSLY?!"],
	"in_road": ["The road again, friend!", "Please, not the road again!", "person on the road again", "Again on my road.", "GET OFF THE ROAD! AGAIN!"],
}

const FRESH := 40                ## lines that nobody near may use again

static var _spoken: Array[String] = []


## `turn` 0: the first time this driver speaks of it, 1: the second. "" when he has nothing (new) to say.
static func line(mind: int, about: String, turn := 0, doing := "", weather := "") -> String:
	var from: Array = []
	if turn == 0:
		from = (LINES[about] as Dictionary).get(mind, [])
	elif turn == 1 and AGAIN.has(about):
		from = [AGAIN[about][mind]]
	if from.is_empty():
		return ""
	var left := from.filter(func(t: String) -> bool: return not t in _spoken)
	var t: String = (left if not left.is_empty() else from).pick_random()
	_spoken.append(t)
	if _spoken.size() > FRESH:
		_spoken.pop_front()
	return fill(mind, t, doing, weather)


static func fill(mind: int, t: String, doing: String, weather: String) -> String:
	var s := t.replace("{do}", doing).replace("{w}", weather)
	if mind == M.AGGRESSIVE:
		return s.to_upper()
	return s if mind == M.CARELESS else s.left(1).to_upper() + s.substr(1)
