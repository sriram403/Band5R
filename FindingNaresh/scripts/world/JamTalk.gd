extends RefCounted
## What the drivers of a knot say, each in his own voice (the user, 2026-12-25: "those msg boxes should also represent
## their character ... if they are arrogant and fast driver they should swear more"). They swear at the situation and the
## driving, never at who somebody is. {who}: the car in his way ("the white car"), {way}: where he goes ("turn right").
## At least two lines each, about eight words; the information stays in every one of them.

const M := TrafficCar.Mind

const LINES := {
	M.AGGRESSIVE: {
		"want": ["I NEED TO {way}! NOW, DAMN IT!", "LET ME {way}, FOR FUCK'S SAKE!"],
		"turn_taken": ["{who} IS BLOCKING THE FUCKING TURN!", "I CAN'T {way}! {who} IS BLOCKING THE TURN!"],
		"blocked": ["ARE YOU FUCKING KIDDING ME?! MOVE {who}!", "{who} IS IN MY FUCKING WAY!", "GET {who} THE HELL OUT OF HERE!", "WHO THE FUCK PUT {who} THERE?!"],
		"little": ["I CAN'T! {who} IS IN THE FUCKING WAY!", "WHERE TO?! {who} IS RIGHT THERE!"],
		"backing": ["FINE! I'M BACKING UP! HAPPY NOW?!", "BACK?! FUCK'S SAKE... ALL RIGHT!", "ALL RIGHT, ALL RIGHT, I'M BACKING UP!"],
		"back_end": ["I'M NOT GOING BACK ANY FURTHER, DAMN IT!", "THAT'S FAR ENOUGH! SHIT!"],
		"no_room": ["BACK WHERE?! THERE'S NO FUCKING ROOM!", "LOOK BEHIND ME, DAMN IT! NO ROOM!"],
		"going": ["FINALLY! I'M GOING!", "ABOUT FUCKING TIME! I'M OFF!", "MOVE! I'M COMING THROUGH!"],
		"refuse": ["NO FUCKING WAY! THEM FIRST!", "ME?! HELL NO! THEM FIRST!"],
		"person": ["MOVE! YOU'RE IN MY FUCKING WAY!", "GET OFF THE ROAD! I'M DRIVING HERE!"],
		"aside": ["IT'S CLEAR! GET OUT OF THE WAY!", "MOVE, DAMN IT! I CAN GO!"],
		"clear": ["IT'S CLEAR! I'M GOING, DAMN IT!", "NOBODY IN MY WAY! FUCKING FINALLY!"],
		"gap": ["THERE'S ROOM! I'M GOING IN!", "SCREW THIS, I'M GOING IN!"],
		"thanks": ["FUCKING FINALLY! THANKS!", "THANKS! WHAT A SHITSHOW!"],
		"bump": ["HEY! MY FUCKING CAR!", "HIT MY CAR AGAIN! I DARE YOU!"],
	},
	M.ARROGANT: {
		"want": ["I need to {way}. Let me through.", "I want to {way}. Make room."],
		"turn_taken": ["{who} is blocking the turn. Move it.", "Great. {who} is blocking the turn."],
		"blocked": ["Get {who} out of my way.", "{who} is in my way. Do something.", "I'm not waiting for {who} all day, damn it."],
		"little": ["That's it. {who} is in my way.", "How? {who} is right there."],
		"backing": ["Fine. I'll back up. Just this once.", "Backing up. This is ridiculous."],
		"back_end": ["That's it. I'm not going further back.", "That's far enough."],
		"no_room": ["There's no room behind me. Look.", "Back where? There's no damn room."],
		"going": ["Finally. I'm going.", "Me first. Obviously."],
		"refuse": ["No. They move first.", "Why me? Tell them to move."],
		"person": ["You're in my way. Move.", "Off the road. I'm driving here."],
		"aside": ["I can go now. Step aside.", "It's clear. Only you're in my way."],
		"clear": ["It's clear. Finally.", "Clear. Was that so hard?"],
		"gap": ["That's my gap.", "I'm going in there. Watch out."],
		"thanks": ["Thanks. Took you long enough.", "OK. Thank you."],
		"bump": ["Hey. That's my car.", "Get your damn hands off my car."],
	},
	M.CARELESS: {
		"want": ["um, i need to {way}", "i just wanna {way}"],
		"turn_taken": ["um, {who} is blocking the turn", "can't {way}, {who} is blocking the turn"],
		"blocked": ["oh, {who} is in my way", "uh, can {who} move? it's in my way"],
		"close": ["{who} is way too close to me", "whoa, {who} is right next to me"],
		"asleep": ["haha", "lol", "haha no way", "lol... one more video"],
		"sorry": ["oh shit, sorry! was that my turn?", "oh! sorry, sorry! was i in the way?"],
		"little": ["ok, a bit... {who} is there", "uh, i'll try... {who} is there though"],
		"backing": ["oh, back? ok, backing up", "sorry, sorry, going back"],
		"back_end": ["um, i can't go back any further", "that's as far as i can go, sorry"],
		"no_room": ["oops, no room behind me", "uh, there's something behind me"],
		"going": ["oh, me? ok, going! thanks", "ok ok, i'm going!"],
		"refuse": ["uh, them first maybe?", "me? nah, them first"],
		"person": ["uh, you're kinda in my way", "oh shit, you're right in front of me"],
		"aside": ["i can go now, if you move", "um, it's free, but you're standing there"],
		"clear": ["oh, it's clear? nice", "huh, nobody in my way now"],
		"gap": ["oh, there's room", "oh, i think i fit in there"],
		"thanks": ["oh, thank you! sorry again!", "thanks! wait, where was i going"],
		"bump": ["ow! what was that?", "oh shit, did i hit something?"],
	},
	M.PASSIVE: {
		"want": ["I need to {way}. No hurry.", "I just want to {way}."],
		"turn_taken": ["I can't turn yet, {who} is blocking the turn.", "{who} is blocking the turn. I'll wait."],
		"blocked": ["I can't go, {who} is in my way.", "I'm just waiting for {who}."],
		"little": ["Just a bit, {who} is still there.", "I can only go a bit. {who} is there."],
		"backing": ["Sure, I'll back up.", "OK, I'm backing up."],
		"back_end": ["I can't go back any further, sorry.", "That's as far back as I can go."],
		"no_room": ["Sorry, there's no room behind me.", "I would, but there's no room behind me."],
		"going": ["Thank you, I'm going!", "OK, my turn. Thanks!"],
		"refuse": ["Let them go first, please.", "They can go first. I'll wait."],
		"person": ["Careful, you're in front of my car.", "Can you move, please? You're in my way."],
		"aside": ["I can go now, if you step aside.", "It's clear. Can you step aside, please?"],
		"clear": ["It's clear now. Thank you.", "OK, I can go now."],
		"gap": ["There's some room, I'll move up.", "I'll just move up a bit."],
		"thanks": ["Thank you! Have a good day!", "Thanks, that was really nice of you!"],
		"bump": ["Oh! Are you OK?", "Whoa! Did you hurt yourself?"],
	},
	M.CAREFUL: {
		"want": ["Can I {way}? Is it safe?", "I need to {way}, but I'm scared to."],
		"turn_taken": ["I can't go, {who} is blocking the turn.", "Oh no, {who} is blocking the turn."],
		"blocked": ["Sorry, {who} is in my way.", "I can't get past {who}. Sorry!", "Is {who} going to move? I'll wait."],
		"little": ["Only a little. {who} is so close!", "OK, slowly... {who} is right there."],
		"backing": ["Backing up. Please watch behind me!", "OK, back... slowly, slowly."],
		"back_end": ["I can't go further back, sorry!", "That's enough. I'm scared I'll hit something."],
		"no_room": ["I can't, there's no room behind me!", "There's something right behind me!"],
		"going": ["OK, I'm going.", "Thank you. OK, I'm going. Slowly."],
		"refuse": ["Can they go first, please?", "No, no, they go first. Sorry."],
		"person": ["Please, you're right in front of me!", "I can't drive, you're in front of me!"],
		"aside": ["I can go. Can you step aside, please?", "It's clear, but you're standing there."],
		"clear": ["I think it's clear. Is it?", "It looks clear. Can I go?"],
		"gap": ["Is that enough room? I'll try.", "There's some room. OK, slowly."],
		"thanks": ["Oh, thank you! Finally!", "Thank you so much! Drive safe!"],
		"bump": ["Hey! Please don't do that!", "Oh no, was that my car?"],
	},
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
