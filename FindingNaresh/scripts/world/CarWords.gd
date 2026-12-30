class_name CarWords
extends RefCounted

## The drivers' lines, by who they are (the user, 2026-12-25: "those msg boxes should also represent their character ...
## if they are arrogant and fast driver they should swear more"). Swearing is at the driving and the situation only:
## no slurs, nothing about who somebody is. Each line still says what matters: who blocks him, where he wants to go.
## {x}: who is in the way ("the white car", "your van"); {way}: left or right;
## {v}: what the one he waits for is ("truck").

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
		KIND: ["I'm waiting for {x}.", "I can't go, {x} is in my way."],
		NERVOUS: ["I can't go. {x} is in my way.", "Excuse me, can {x} move, please?"],
		ABSENT: ["oh, {x} is in my way", "can't go, {x} is there"],
		COLD: ["Get {x} out of my way.", "Can somebody move {x}?"],
		PUSHY: ["Are you fucking kidding me?! Move {x}!", "{x} is in my fucking way!", "Somebody move {x}, for fuck's sake!"],
	},
	# the players' van stands before him and somebody sits in it: engine running, engine off, nobody at the wheel.
	# {me}: himself ("white car"), {w}: the weather
	"van_on": {
		KIND: ["Hello in the van! Can you drive on, please?", "I'm the {me} behind you. Can you move the van?"],
		NERVOUS: ["Sorry, are you going to drive on?", "Why did the van stop? I can't get past."],
		ABSENT: ["um, are you driving or not", "hey van, can you go"],
		COLD: ["Your engine's running. So drive.", "Move the van. You're blocking me."],
		PUSHY: ["Drive the fucking van!", "Your foot's asleep?! Drive!"],
	},
	"van_off": {
		KIND: ["Did your engine die? You're blocking me.", "Is the van OK? I can't hear your engine."],
		NERVOUS: ["Oh no, did your van break down?", "Can you start the van, please? I'm stuck."],
		ABSENT: ["is your van asleep", "um, maybe turn the engine on"],
		COLD: ["Try starting the engine.", "This isn't a car park. Start the van."],
		PUSHY: ["Start the fucking engine!", "Start that van and move!"],
	},
	"van_alone": {
		KIND: ["Is nobody driving your van?", "Can you get your driver? The van's in my way."],
		NERVOUS: ["Where's your driver? I can't get past.", "Is somebody coming back to drive the van?"],
		ABSENT: ["wait, who's driving that van", "you know you're in the other seat, right"],
		COLD: ["Find your driver. The van's in my way.", "Wrong seat. Somebody has to drive the van."],
		PUSHY: ["Who the hell is driving that van?!", "Get behind the wheel and move the van!"],
	},
	# waits for a gap to turn {way}
	# about the cars, never as if a player on foot were meant (the user, 2026-12-25: "they asked me to step away")
	"gap": {
		KIND: ["I'm turning {way}. I'll let that {v} go first.", "There's a {v}. Then I'll go {way}."],
		NERVOUS: ["I'm turning {way}, but there's a {v}.", "Too many cars. I just want to go {way}."],
		ABSENT: ["i'm going {way}, after that {v}", "so many cars. i need to go {way}"],
		COLD: ["I'm turning {way}, once that {v}'s gone.", "All these cars. I only want to go {way}."],
		PUSHY: ["Too many fucking cars! I'm going {way}!", "Come on, drive! I need to go {way}!"],
	},
	# another one is still in the side road's mouth
	"taken": {
		KIND: ["I'm going {way}, right after that {v}.", "I'll go {way} when that {v}'s through."],
		NERVOUS: ["There's a {v} in there. I need to go {way}.", "I can't go {way} yet, there's a {v}."],
		ABSENT: ["i'm going {way}, after that one", "can't go {way}, there's a {v} in there"],
		COLD: ["I'm going {way}, once that {v} moves.", "That {v}'s slow. I need to go {way}."],
		PUSHY: ["Drive, you idiot! I need to go {way}!", "That fucking {v}! I'm going {way}!"],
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
const GRUMBLES := ["you", "other", "gap", "taken", "van_on", "van_off", "van_alone"]

static var _last := {}           ## "mind situation" -> the line last used, by whichever car


## What a driver of this `mind` says about `about`; never the line that was said last.
static func line(mind: int, fast: bool, about: String, x := "", way := "", weather := "", me := "car") -> String:
	var lines: Array = LINES[about][mind]
	var key := "%d %s" % [mind, about]
	var k := randi() % lines.size()
	if k == int(_last.get(key, -1)):
		k = (k + 1) % lines.size()
	_last[key] = k
	var t := String(lines[k]).replace("{x}", x).replace("{way}", way) \
		.replace("{v}", x if x != "" else "car").replace("{w}", weather).replace("{me}", me)
	if fast and about in GRUMBLES:
		t = String(FASTER[mind]) + (t if mind == ABSENT else _capital(t))
	match mind:
		PUSHY: return t.to_upper()
		ABSENT: return t
	return _capital(t)


static func _capital(t: String) -> String:
	return t.left(1).to_upper() + t.substr(1)
