extends RefCounted
## What the drivers of a knot say, each in his own voice (the user, 2026-12-25: "those msg boxes should also represent
## their character ... if they are arrogant and fast driver they should swear more"). They swear at the situation and the
## driving, never at who somebody is. {who}: the car in his way ("the white car"), {way}: where he goes ("turn right").
## At least two lines each, about eight words; the information stays in every one of them.

const M := TrafficCar.Mind

const LINES := {
	M.AGGRESSIVE: {
		"want": ["I HAVE TO {way}! NOW, DAMN IT!", "LET ME {way}, FOR FUCK'S SAKE!"],
		"turn_taken": ["I NEED TO {way}! {who} IS IN THE BEND, DAMN IT!", "HOW DO I {way} WITH {who} STANDING THERE?!"],
		"blocked": ["ARE YOU FUCKING KIDDING ME?! MOVE {who}!", "{who} IS IN MY FUCKING WAY!", "GET {who} THE HELL OUT OF HERE!",
			"WHO THE FUCK PARKED {who} THERE?!"],
		"little": ["AN INCH! {who} IS IN THE FUCKING WAY!", "WHERE TO?! {who} IS RIGHT THERE!"],
		"backing": ["FINE! I'M BACKING UP! HAPPY NOW?!", "BACKWARDS?! FUCK'S SAKE... ALRIGHT!", "ALRIGHT, ALRIGHT, I'M REVERSING, DAMN IT!"],
		"back_end": ["I'M NOT BACKING UP ANY FURTHER, DAMN IT!", "THAT'S FAR ENOUGH BACK! SHIT!"],
		"no_room": ["BACK WHERE?! THERE'S NO FUCKING ROOM!", "LOOK BEHIND ME, DAMN IT! NO ROOM!"],
		"going": ["FINALLY! I'M GOING!", "ABOUT FUCKING TIME! I'M OFF!", "MOVE IT! I'M COMING THROUGH!"],
		"refuse": ["NO FUCKING WAY! THEM FIRST!", "ME?! HELL NO! THEM FIRST!"],
		"person": ["MOVE AWAY! YOU'RE IN MY FUCKING WAY!", "GET OFF THE ROAD! I'M DRIVING HERE!"],
		"aside": ["IT'S CLEAR! STEP ASIDE, DAMN IT!", "OUT OF THE WAY! I CAN GO!"],
		"clear": ["IT'S CLEAR! I'M GOING, DAMN IT!", "NOTHING IN MY WAY! FUCKING FINALLY!"],
		"gap": ["A GAP! I'M GOING IN!", "SCREW THIS, I'M SQUEEZING IN!"],
		"thanks": ["FUCKING FINALLY! THANKS!", "THANKS! WHAT A SHITSHOW!"],
		"bump": ["HEY! MY FUCKING CAR!", "HIT MY CAR AGAIN! I DARE YOU!"]},
	M.ARROGANT: {
		"want": ["I intend to {way}. Arrange it.", "I {way} here. Obviously."],
		"turn_taken": ["I {way} there. Get {who} out of the bend.", "{who} is where I want to {way}. Bloody typical."],
		"blocked": ["Do you know who I am? Move {who}.", "Get {who} out of my bloody way.", "I don't wait for {who}. Damn amateurs."],
		"little": ["Barely. {who} is in my bloody way.", "How far, genius? {who} is there."],
		"backing": ["Fine. I'll reverse. Just this once.", "Backing up. Bloody ridiculous."],
		"back_end": ["That's as far back as I go.", "No further back. I have standards."],
		"no_room": ["There's no damn room behind me. Look.", "Back into what? There's no room."],
		"going": ["At last. I'm going.", "Naturally I go first. Watch and learn."],
		"refuse": ["Me? Make them move first.", "I don't move first. They bloody do."],
		"person": ["You're in my way. Do you mind?", "Off my road. You're in the way."],
		"aside": ["I can go. Step aside, would you.", "It's clear. You're the damn problem now."],
		"clear": ["My way is clear. As it should be.", "Clear at last. How bloody hard was that?"],
		"gap": ["That gap is mine.", "I'll take that gap, thank you."],
		"thanks": ["Thanks, I suppose. Took you long enough.", "Adequate. Thank you."],
		"bump": ["Do you know what this paint costs?", "Hands off my bloody car."]},
	M.CARELESS: {
		"asleep": ["haha", "lol", "haha no way", "lol... one more video"],
		"sorry": ["oh shit, sorry! was that my turn?", "oh! sorry, sorry! was i in the way?"],
		"want": ["um, i need to {way}", "i just wanna {way}, i think"],
		"turn_taken": ["i wanna {way}, but {who} is in the bend", "um, {who} is right where i {way}"],
		"blocked": ["oh, {who} is in my way", "uh, can {who} move? it's in my way"],
		"close": ["{who} is way too close to me", "eek, {who} is right at my door"],
		"little": ["ok, a bit... {who} is there", "uh, i'll try... {who} is there though"],
		"backing": ["oh, back? ok, backing up", "sorry, sorry, going back"],
		"back_end": ["um, i can't go back any further", "that's all the way back, sorry"],
		"no_room": ["oops, no room behind me", "uh, there's something behind me"],
		"going": ["oh, me? ok, going! thanks", "ok ok, i'm going!"],
		"refuse": ["uh, them first maybe?", "me? nah, them first"],
		"person": ["uh, you're kinda in my way", "oh shit, you're right in front of me"],
		"aside": ["i can go now, if you move over", "um, it's free, but you're standing there"],
		"clear": ["oh, my way is clear? nice", "huh, nobody in my way now"],
		"gap": ["ooh, a gap", "oh, i think i fit in there"],
		"thanks": ["oh, thank you! sorry again!", "thanks! ...where was i going?"],
		"bump": ["ow! what was that?", "oh shit, did i hit something?"]},
	M.PASSIVE: {
		"want": ["I'd like to {way}, whenever it suits.", "I'm going to {way}. No hurry."],
		"turn_taken": ["I want to {way}, and {who} is in the bend.", "Once {who} is out of the bend, I'll {way}."],
		"blocked": ["No rush. After {who}.", "I'm just waiting for {who}. All good."],
		"little": ["Just a little, {who} is still there.", "I'll creep up. {who} goes first."],
		"backing": ["Of course, I'm backing up.", "Happy to back up for you!"],
		"back_end": ["I can't get back any further, sorry.", "That's as far back as I can."],
		"no_room": ["I would, but there's no room behind me.", "No room behind me, I'm afraid."],
		"going": ["Thank you, I'm going!", "How kind! Off I go."],
		"refuse": ["Let them go first, please.", "After them, I don't mind."],
		"person": ["Careful there, you're in my way.", "Take your time. You're in front of me."],
		"aside": ["I can go once you've stepped aside.", "It's clear. Mind your feet, please!"],
		"clear": ["My way is clear, thank you.", "All clear for me now. Lovely."],
		"gap": ["There's a little room, I'll move up.", "I'll just move up a bit."],
		"thanks": ["Thank you! Have a lovely day!", "Thank you, that was kind!"],
		"bump": ["Oh! Are you all right?", "Goodness! Did you hurt yourself?"]},
	M.CAREFUL: {
		"want": ["Oh dear. Is it safe to {way}?", "I'd like to {way}, if it's safe."],
		"turn_taken": ["I'd {way}, but {who} is still in the bend.", "Oh dear. {who} is right where I {way}."],
		"blocked": ["Oh dear, {who} is in my way.", "I can't get past {who}. Sorry!", "Is {who} going to move? I'll wait."],
		"little": ["Only a little. {who} is so close!", "Very slowly... {who} is right there."],
		"backing": ["Backing up. Please watch behind me!", "All right, back... slowly, slowly."],
		"back_end": ["Oh no, I daren't go further back.", "That's as far back as I dare."],
		"no_room": ["I can't, there's no room behind me!", "Oh dear, something is right behind me."],
		"going": ["All right, I'm going.", "Thank you. Slowly now, I'm going."],
		"refuse": ["Could they go first, please?", "I'd rather they went first, sorry."],
		"person": ["Please, you're right in my way!", "Oh! I can't drive, you're in front!"],
		"aside": ["I could go. Would you step aside, please?", "It looks clear, but you're standing there."],
		"clear": ["I think my way is clear. Is it?", "It looks clear now. Shall I go?"],
		"gap": ["Is that enough room? I'll try.", "There's a gap. Gently, gently."],
		"thanks": ["Oh, thank you! What a relief!", "Thank you so much! Drive safely!"],
		"bump": ["Oh my! Please don't do that!", "Oh dear, was that my bumper?"]},
}


## A line for `what`, never the one he said last about it.
static func line(mind: int, what: String, who: String, way: String, last: String) -> String:
	var own: Dictionary = LINES[mind]
	var from: Array = own.get(what, LINES[M.PASSIVE].get(what, LINES[M.CARELESS].get(what, [])))
	var left: Array = from.map(func(t: String) -> String: return _fill(mind, t, who, way)).filter(func(t: String) -> bool: return t != last)
	return "" if left.is_empty() else left.pick_random()


static func _fill(mind: int, t: String, who: String, way: String) -> String:
	var first := t.begins_with("{who}") or t.contains(". {who}") or t.contains("? {who}")
	var s := t.format({"who": who[0].to_upper() + who.substr(1) if first and who != "" and mind != M.CARELESS else who, "way": way})
	return s.to_upper() if mind == M.AGGRESSIVE else s
