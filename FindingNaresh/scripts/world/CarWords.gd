class_name CarWords
extends RefCounted

## The drivers' lines, by who they are (the user, 2026-12-25: "those msg boxes should also represent their character ...
## if they are arrogant and fast driver they should swear more"). Swearing is at the driving and the situation only:
## no slurs, nothing about who somebody is. Each line still says what matters: who blocks him, where he wants to go.
## {x}: who is in the way ("the white car", "your van"); {way}: left or right.

const KIND := TrafficCar.Mind.PASSIVE
const NERVOUS := TrafficCar.Mind.CAREFUL
const ABSENT := TrafficCar.Mind.CARELESS
const COLD := TrafficCar.Mind.ARROGANT
const PUSHY := TrafficCar.Mind.AGGRESSIVE

const LINES := {
	# somebody on foot stands before him
	"you": {
		KIND: ["You're in my way.", "Hey, you're in my way. Can you move?"],
		NERVOUS: ["Sorry, you're in my way.", "Sorry, can you move, please?"],
		ABSENT: ["oh, you're in my way", "um, can you move? you're in my way"],
		COLD: ["You're in my way. Move.", "Move. I'm trying to drive."],
		PUSHY: ["Are you fucking kidding me?! Move!", "Get out of my fucking way!", "Move your arse! You're in my way!"],
	},
	# {x} stands before him
	"other": {
		KIND: ["I'm waiting for {x}.", "I can't go yet, {x} is in my way."],
		NERVOUS: ["I can't go. {x} is in my way.", "Excuse me, can {x} move, please?"],
		ABSENT: ["oh, {x} is in my way", "can't go, {x} is there"],
		COLD: ["Get {x} out of my way.", "Can somebody move {x}?"],
		PUSHY: ["Are you fucking kidding me?! Move {x}!", "{x} is in my fucking way!", "Somebody move {x}, for fuck's sake!"],
	},
	# waits for a gap to turn {way}
	"gap": {
		KIND: ["I need to go {way}. I'll wait.", "I'm going {way}, when there's room."],
		NERVOUS: ["Is it safe to go {way}?", "I need to go {way}. I can't see a gap."],
		ABSENT: ["i need to go {way}, i think", "can i go {way} now, or"],
		COLD: ["I need to go {way}. Let me in.", "I'm going {way}. Somebody stop."],
		PUSHY: ["I need to go {way}! Let me in!", "Let me the fuck in! I'm going {way}!"],
	},
	# another one is still in the side road's mouth
	"taken": {
		KIND: ["I want to go {way}, but it's full.", "I'll go {way} when they're out."],
		NERVOUS: ["I want to go {way}. Is it free?", "I can't go {way}, somebody's in there."],
		ABSENT: ["i wanted to go {way}. is it full", "can't go {way}, someone's there"],
		COLD: ["I'm going {way}. Get out of there.", "I can't go {way}. Clear the road."],
		PUSHY: ["Clear that fucking road! I'm going {way}!", "I need to go {way}! Move your arses!"],
	},
	"thanks": {
		KIND: ["Thank you!", "Thanks, that's kind!"],
		NERVOUS: ["Oh, thank you so much!", "Phew. Thank you!"],
		ABSENT: ["oh! thanks!", "ah, thanks, sorry!"],
		COLD: ["About time. Thanks.", "Finally. Was that so hard?"],
		PUSHY: ["Fucking finally!", "About fucking time!"],
	},
	# {x} did not move: he goes round
	"round": {
		KIND: ["It's OK, I'll go round {x}.", "Stay there, I'll go round {x}."],
		NERVOUS: ["OK, I'll go round {x}. Please don't move!", "I'll try to go round {x}. Slowly."],
		ABSENT: ["ok, i'll just go round {x}", "um, going round {x} then"],
		COLD: ["Fine. I'll go round {x}.", "Unbelievable. I have to go round {x}."],
		PUSHY: ["Fuck this, I'm going round {x}!", "You won't move? Then I'm going round {x}!"],
	},
	"going": {
		KIND: ["OK, I'm going.", "OK, my turn. Bye!"],
		NERVOUS: ["OK, I'm going. Slowly.", "It's clear. OK, going now."],
		ABSENT: ["oh shit, sorry! my turn? going!", "oh, it's free! going"],
		COLD: ["Finally. I'm going.", "About bloody time. Going."],
		PUSHY: ["Fucking finally! Going!", "Out of my way, I'm going!"],
	},
	# his answers to a sign
	"ok_back": {
		KIND: ["Sure, I'll back up.", "OK, backing up."],
		NERVOUS: ["OK, backing up. Slowly...", "Backing up. Tell me if I hit something!"],
		ABSENT: ["oh, me? ok, backing up", "sorry! backing up"],
		COLD: ["Fine. I'll back up.", "Me? Back up? Fine."],
		PUSHY: ["Fuck's sake, fine! Backing up!", "All right, all right! I'm backing up!"],
	},
	"ok_on": {
		KIND: ["Thank you. Going!", "OK, coming."],
		NERVOUS: ["Is it safe? OK, going.", "OK, going. Slowly."],
		ABSENT: ["oh shit, sorry! going!", "me? ok, going"],
		COLD: ["Finally. Going.", "I was going anyway."],
		PUSHY: ["Fucking finally! Going!", "About fucking time! Going!"],
	},
	"ok_aside": {
		KIND: ["Sure, pulling over.", "OK, I'll make room."],
		NERVOUS: ["OK, pulling over. Slowly.", "Pulling over. Is there a ditch?"],
		ABSENT: ["oh, over there? ok, pulling over", "pulling over, sorry!"],
		COLD: ["Fine. Pulling over.", "Pulling over. Watch my car."],
		PUSHY: ["Fine! I'm pulling over!", "Pulling over! Happy now, damn it?!"],
	},
	"ok_round": {
		KIND: ["OK, I'll turn round.", "Sure, turning round."],
		NERVOUS: ["Turn round? Oh no. OK.", "OK, turning round. Watch out, please!"],
		ABSENT: ["wrong way? ok, turning round", "oh, turning round then"],
		COLD: ["Turn round? Me? Fine.", "Turning round. This is ridiculous."],
		PUSHY: ["Turn round?! Fuck's sake, fine!", "Fucking hell! Turning round!"],
	},
	"ok_later": {
		KIND: ["OK, when there's room.", "Sure, once they've moved."],
		NERVOUS: ["OK, but only when there's room.", "I will, when there's room. I promise."],
		ABSENT: ["ok, when there's room", "sure, once they move"],
		COLD: ["When those idiots make room.", "They move first. Then I'll move."],
		PUSHY: ["I need fucking room first!", "Tell them to make some fucking room!"],
	},
	"no_side": {
		KIND: ["Sorry, no room on that side.", "I can't, there's no room there."],
		NERVOUS: ["There's no room on that side! Sorry!", "I can't, there's no room there."],
		ABSENT: ["um, no room on that side", "there? sorry, no room"],
		COLD: ["There's no room there. Look.", "No room on that side."],
		PUSHY: ["There's no fucking room there!", "Where?! There's no fucking room!"],
	},
	"no_round": {
		KIND: ["Sorry, no room to turn round.", "I can't turn round here, sorry."],
		NERVOUS: ["Turn round here? There's no room!", "I can't turn round, there's no room!"],
		ABSENT: ["um, no room to turn round", "sorry, can't turn round here"],
		COLD: ["There's no room to turn round.", "Turn round? Here? No."],
		PUSHY: ["There's no fucking room to turn round!", "Turn round where?! There's no room!"],
	},
	"no_front": {
		KIND: ["Sorry, no room in front of me.", "I can't, no room in front."],
		NERVOUS: ["There's no room in front of me!", "I'd hit something. No room in front."],
		ABSENT: ["um, no room in front", "can't, sorry. no room in front"],
		COLD: ["There's no room in front. Look.", "Go where? There's no room in front."],
		PUSHY: ["There's no fucking room in front!", "Go where?! There's no fucking room!"],
	},
	"no_back": {
		KIND: ["Sorry, no room behind me.", "I can't, no room behind."],
		NERVOUS: ["There's no room behind me!", "I can't back up. No room!"],
		ABSENT: ["um, no room behind me", "can't, sorry. no room behind"],
		COLD: ["There's no room behind me. Look.", "Back up? There's no room."],
		PUSHY: ["There's no fucking room behind me!", "Back up where?! There's no fucking room!"],
	},
	"you_behind": {
		KIND: ["You're behind me. I can't back up.", "Careful, you're right behind me!"],
		NERVOUS: ["You're behind me! I'll hit you!", "Please move, you're right behind me!"],
		ABSENT: ["oh! you're behind me", "wait, are you behind me?"],
		COLD: ["You're behind me. Move.", "I can't back up. You're standing there."],
		PUSHY: ["You're behind me! Move!", "Get out from behind me, damn it!"],
	},
	"other_behind": {
		KIND: ["Sorry, {x} is behind me.", "I can't, {x} is behind me."],
		NERVOUS: ["I can't, {x} is right behind me!", "I'd hit {x}. It's right behind me."],
		ABSENT: ["um, {x} is behind me", "can't, sorry. {x} is behind me"],
		COLD: ["{x} is behind me. Look.", "Move {x} first. It's behind me."],
		PUSHY: ["{x} is behind me, damn it!", "Move {x} first! It's behind me!"],
	},
}

## In front of a grumble by a fast driver: one step ruder.
const FASTER := {
	KIND: "Come on. ", NERVOUS: "Damn. ", ABSENT: "shit, ", COLD: "Bloody hell. ", PUSHY: "Fuck! ",
}
const GRUMBLES := ["you", "other", "gap", "taken"]

static var _last := {}           ## "mind situation" -> the line last used, by whichever car


## What a driver of this `mind` says about `about`; never the line that was said last.
static func line(mind: int, fast: bool, about: String, x := "", way := "") -> String:
	var lines: Array = LINES[about][mind]
	var key := "%d %s" % [mind, about]
	var k := randi() % lines.size()
	if k == int(_last.get(key, -1)):
		k = (k + 1) % lines.size()
	_last[key] = k
	var t := String(lines[k]).replace("{x}", x).replace("{way}", way)
	if fast and about in GRUMBLES:
		t = String(FASTER[mind]) + (t if mind == ABSENT else _capital(t))
	match mind:
		PUSHY: return t.to_upper()
		ABSENT: return t
	return _capital(t)


static func _capital(t: String) -> String:
	return t.left(1).to_upper() + t.substr(1)
