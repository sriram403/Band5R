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
		M.PASSIVE: ["Just passing. Safe trip!", "Don't mind me, coming past!", "Lovely van! Bye now!"],
		M.CAREFUL: ["Sorry! Just getting past!", "Oh dear, oh dear, I'm overtaking!", "Passing, very carefully{w}!"],
		M.CARELESS: ["oh, am i overtaking? cool", "bye van", "wait, was that a camper"],
		M.ARROGANT: ["Some of us have places to be.", "Watch how it's done.", "Do they give licences to anyone now?"],
		M.AGGRESSIVE: ["LEARN TO FUCKING DRIVE!", "MY GRANDMA DRIVES FASTER THAN THAT!", "OUT OF THE WAY, YOU ROLLING SHED!"]},
	# the van goes past him
	"overtaken": {
		M.PASSIVE: ["Go ahead, no hurry here.", "Somebody's got somewhere to be!", "After you, my friend."],
		M.CAREFUL: ["Oh my, that was close!", "Please be careful{w}!", "Goodness, overtaking{w}!"],
		M.CARELESS: ["huh, where did they come from", "whoa. fast van", "did we just race"],
		M.ARROGANT: ["In that thing? Unbelievable.", "Enjoy it. It won't last.", "I let them. Obviously."],
		M.AGGRESSIVE: ["OH NO YOU DON'T!", "DID A FUCKING CAMPER JUST PASS ME?!", "YOU WANT A RACE?! YOU'VE GOT ONE!"]},
	# ... far too fast
	"speeding": {
		M.PASSIVE: ["Slow down, friend, live longer!", "Whoa there! The road isn't going anywhere."],
		M.CAREFUL: ["That's far too fast{w}!", "They'll kill somebody like that!"],
		M.CARELESS: ["zoom", "that van is FLYING lol"],
		M.ARROGANT: ["How vulgar.", "They'll be in a ditch by the next bend."],
		M.AGGRESSIVE: ["WHAT THE FUCK WAS THAT?!", "ARE YOU TRYING TO KILL ME?!"]},
	# he is stuck behind the van, which crawls along
	"slow": {
		M.PASSIVE: ["Nice and slow. I like it.", "No rush. I'm enjoying the view."],
		M.CAREFUL: ["Slow is good. Slow is safe.", "Is something wrong with their van?"],
		M.CARELESS: ["are we even moving", "ok i have time for one more video"],
		M.ARROGANT: ["Is this a funeral?", "The pedal on the right. Try it.", "I could walk faster than this."],
		M.AGGRESSIVE: ["DRIVE! IT'S THE PEDAL ON THE RIGHT!", "MOVE THAT FUCKING TIN CAN!", "I'M GROWING OLD BACK HERE!"]},
	# the van sits on his bumper
	"close_behind": {
		M.PASSIVE: ["You're very close, my friend.", "Plenty of road for both of us!"],
		M.CAREFUL: ["They're so close! Why are they so close?", "Please keep back{w}!"],
		M.CARELESS: ["is that van following me", "hi, van in my mirror"],
		M.ARROGANT: ["Back off. This paint is new.", "Any closer and you're paying my insurance."],
		M.AGGRESSIVE: ["GET OFF MY ARSE!", "BACK THE FUCK UP!", "WANT TO SIT IN MY BOOT?!"]},
	# the van comes at him on his side of the road
	"wrong_side": {
		M.PASSIVE: ["Other side, my friend!", "Whoa, whoa, over there please!"],
		M.CAREFUL: ["Wrong side! Oh God, wrong side!", "They're coming right at me!"],
		M.CARELESS: ["are they on my side or am i on theirs", "uh. van. VAN!"],
		M.ARROGANT: ["My lane. Mine.", "I'm not moving. They will."],
		M.AGGRESSIVE: ["WRONG FUCKING SIDE!", "GET OUT OF MY LANE!", "ARE YOU BLIND?!"]},
	# ... and he speeds up at them
	"chicken": {
		M.ARROGANT: ["Let's see who blinks first.", "I never move. Ask anyone.", "They'll swerve. Watch."],
		M.AGGRESSIVE: ["COME ON THEN! COME ON!", "LET'S FUCKING DANCE!", "I'M NOT MOVING! ARE YOU?!"]},
	# he had to go off the road for them
	"swerved": {
		M.PASSIVE: ["Well! The grass is nice too.", "No harm done. Mind your side, friend!"],
		M.CAREFUL: ["I'm in the grass! They put me in the grass!", "My heart. Oh, my heart."],
		M.CARELESS: ["why am i in a field", "whoa. did i sleep"],
		M.ARROGANT: ["I meant to do that.", "Not a word. To anyone."],
		M.AGGRESSIVE: ["YOU PUT ME IN THE FUCKING GRASS!", "I'LL REMEMBER THAT VAN!"]},
	# stuck, the players are there and do nothing: some call for help, some make fun of them
	"call": {
		M.PASSIVE: ["Friends! Could you give us a hand?", "Hello! We could use some help here!"],
		M.CAREFUL: ["Excuse me! Could somebody help us, please?", "Please, we're stuck! Can you help?"],
		M.CARELESS: ["hey can one of you like, direct us", "um, help? anyone?"],
		M.ARROGANT: ["You two. Make yourselves useful.", "Enjoying the show? Sort this out."],
		M.AGGRESSIVE: ["DON'T JUST STAND THERE! DO SOMETHING!", "ARE YOU TWO JUST GOING TO WATCH?!"]},
	# ... and drive past them all
	"left": {
		M.PASSIVE: ["Oh... you're leaving? Safe trip, then.", "Wait, friends! We're still stuck!"],
		M.CAREFUL: ["Please don't leave us here!", "Wait! Come back! Please!"],
		M.CARELESS: ["wait, they can just drive round?", "oh. bye i guess"],
		M.ARROGANT: ["A shortcut. How brave.", "Off they go. Useless, both of them."],
		M.AGGRESSIVE: ["OH, NICE! JUST FUCK OFF, THEN!", "THANKS FOR NOTHING, ARSEHOLES!", "HA! HOPE YOU GET A FLAT!"]},
	# he overtakes somebody and comes at the van himself
	"my_fault": {
		M.PASSIVE: ["Sorry! Sorry! My mistake!", "Oops, I'll tuck back in!"],
		M.CAREFUL: ["Oh no, oh no, I misjudged it!", "Sorry! I shouldn't have!"],
		M.CARELESS: ["oh shit, oncoming", "oops, wrong lane"],
		M.ARROGANT: ["They'll make room. They always do.", "Move over. I'm overtaking."],
		M.AGGRESSIVE: ["MOVE OVER! I'M COMING THROUGH!", "ONE OF US HAS TO BRAKE, AND IT ISN'T ME!"]},
	# the van honked at him
	"honked": {
		M.PASSIVE: ["Hello to you too!", "Yes, yes, I hear you."],
		M.CAREFUL: ["What? What did I do?", "Oh! Sorry! Sorry!"],
		M.CARELESS: ["was that for me", "nice horn"],
		M.ARROGANT: ["Honk again. See if I care.", "How charming. A horn."],
		M.AGGRESSIVE: ["HONK AT ME AGAIN! I DARE YOU!", "SHOVE THAT HORN!", "I'VE GOT ONE TOO, YOU KNOW!"]},
	# the van ran into him: a touch, a real crash
	"touched": {
		M.PASSIVE: ["Oops! No harm done.", "It's only a bumper, friend."],
		M.CAREFUL: ["Oh! You touched my car!", "Was that a scratch? I heard a scratch."],
		M.CARELESS: ["hey. did something bump me", "ow. what was that"],
		M.ARROGANT: ["That is real paint, you know.", "Touch it again and I'll send you a bill."],
		M.AGGRESSIVE: ["THAT'S MY FUCKING CAR!", "DID YOU JUST HIT ME?!", "USE YOUR DAMN BRAKES!"]},
	"crashed": {
		M.PASSIVE: ["Oh my. Is everyone all right?", "Well. That's a day I won't forget."],
		M.CAREFUL: ["My car! Oh, my poor car!", "I'm shaking. Look, I'm shaking!"],
		M.CARELESS: ["whoa. was that me?", "mum is going to kill me"],
		M.ARROGANT: ["You'll hear from my lawyer.", "Do you know what this car costs?"],
		M.AGGRESSIVE: ["WHAT THE FUCK IS WRONG WITH YOU?!", "LOOK AT MY CAR! LOOK AT IT!", "WHO TAUGHT YOU TO DRIVE?!"]},
	# he goes past somebody on foot beside the road
	"passes": {
		M.PASSIVE: ["Hello there! Keep warm!", "Long way to walk, friend!", "Good day to you!"],
		M.CAREFUL: ["Oh, a person. Slowly, slowly.", "Stay on the side, please!", "They must be frozen out there."],
		M.CARELESS: ["was that a person", "oh hi. bye", "who walks out here"],
		M.ARROGANT: ["Pedestrians. How charming.", "No, I don't give lifts.", "Mind the paint."],
		M.AGGRESSIVE: ["GET A FUCKING CAR!", "OFF THE ROAD, LEGS!", "WHAT ARE YOU LOOKING AT?!"]},
	# ... who does something odd: {do}
	"odd": {
		M.PASSIVE: ["Why are you {do}{w}, my friend?", "{do}{w}! Good for you!", "Having fun, {do}{w}?"],
		M.CAREFUL: ["Why are they {do}{w}?", "Is that safe, {do}{w}?", "Oh dear, somebody's {do}{w}."],
		M.CARELESS: ["lol somebody's {do}{w}", "why are they {do}", "did i just see someone {do}"],
		M.ARROGANT: ["{do}{w}. Of course.", "Somebody pays for this road, and you're {do}.", "Why is that person {do}{w}?"],
		M.AGGRESSIVE: ["WHY THE FUCK ARE YOU {do}{w}?!", "WHO GOES {do}{w}?!", "STOP {do}, YOU LUNATIC!"]},
	# ... who stands on the road: he has to swing round them
	"in_road": {
		M.PASSIVE: ["Careful, friend, that's the road!", "I nearly didn't see you!"],
		M.CAREFUL: ["Get off the road, please!", "Oh God, I nearly hit you!"],
		M.CARELESS: ["whoa, person", "oh shit, didn't see you there"],
		M.ARROGANT: ["The road is for cars.", "I could have been scratched."],
		M.AGGRESSIVE: ["GET OFF THE FUCKING ROAD!", "ARE YOU TIRED OF LIVING?!", "NEXT TIME I WON'T SWERVE!"]},
	# he hit somebody or the van; the kind say sorry, the others run
	"hit_person": {
		M.PASSIVE: ["Oh no, I'm so sorry! You all right?", "Goodness! Are you hurt, friend?"],
		M.CAREFUL: ["Oh God, sorry! Are you hurt?", "I hit somebody! I'm so, so sorry!"],
		M.CARELESS: ["omg sorry!! didnt see u", "oh no oh no. are u ok??"],
		M.ARROGANT: ["Oh shit. Nobody saw that.", "They jumped in front of me. Clearly.", "I was never here."],
		M.AGGRESSIVE: ["OH SHIT! OH SHIT! GO GO GO!", "FUCK! FUCK! DRIVE!", "I TOLD YOU TO MOVE! OH SHIT!"]},
	"hit_van": {
		M.PASSIVE: ["Oh no, your lovely van! Sorry!", "That was my fault, friend. Sorry!"],
		M.CAREFUL: ["I touched your van! I'm so sorry!", "Oh dear, is there a dent? Sorry!"],
		M.CARELESS: ["oops. sorry about the van", "omg sorry, i was on my phone"],
		M.ARROGANT: ["Oh shit. Their van. I'm gone.", "It had that dent before."],
		M.AGGRESSIVE: ["OH SHIT, THEIR VAN! GO GO GO!", "WHY WAS IT FUCKING THERE?! GO!"]},
	# he runs and the players come after him
	"chased": {
		M.ARROGANT: ["Are they following me? They're following me.", "Stop following me, you peasants."],
		M.AGGRESSIVE: ["THEY'RE BEHIND ME! SHIT! SHIT!", "LEAVE ME ALONE! IT WAS AN ACCIDENT!"]},
	# out of a jam and on his way: he still thinks about it. To himself, no question to the players
	"after": {
		M.PASSIVE: ["Well, that was an adventure.", "What a day. Dinner will be cold."],
		M.CAREFUL: ["I'm never taking this road again.", "Breathe. It's over. Breathe."],
		M.CARELESS: ["what happened there? why was there traffic, idk", "wait, was that jam because of me"],
		M.ARROGANT: ["An hour of my life, gone. For what?", "Amateurs. All of them."],
		M.AGGRESSIVE: ["WHAT THE FUCK WAS THAT ALL ABOUT?!", "WHY WAS THERE EVEN TRAFFIC HERE?!"]},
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

const FRESH := 14                ## lines that nobody near may use again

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
