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
		KIND: ["You're in my way, my friend.", "Take your time. You're in my way."],
		NERVOUS: ["Oh dear, you're in my way. Careful!", "Sorry, could you step aside, please?"],
		ABSENT: ["oh! you're in my way, sorry", "huh? oh, someone's in my way"],
		COLD: ["You're in my way. Bloody move.", "I don't brake for pedestrians. Step aside."],
		PUSHY: ["Are you fucking kidding me?! Move away!", "Get out of my fucking way!", "Move your arse! You're in my way!"],
	},
	# {x} stands before him
	"other": {
		KIND: ["No rush. After {x}.", "I'll wait. {x} is in my way."],
		NERVOUS: ["Oh dear. {x} is in my way.", "Excuse me, could {x} move, please?"],
		ABSENT: ["oh, is {x} in my way?", "sorry, can't go... {x} is there"],
		COLD: ["Get {x} out of my bloody way.", "Do you know who I am? Move {x}."],
		PUSHY: ["Are you fucking kidding me?! Move {x}!", "{x} is in my fucking way!", "For fuck's sake, shift {x}!"],
	},
	# waits for a gap to turn {way}
	"gap": {
		KIND: ["Turning {way}. I'll wait for a gap.", "No rush. I'm going {way}."],
		NERVOUS: ["Oh dear. Is it safe to turn {way}?", "I'm turning {way}... when there's a gap."],
		ABSENT: ["oh, was that my gap? going {way}", "um... {way}, i think? any gap?"],
		COLD: ["I'm turning {way}. Somebody bloody stop them.", "They should wait for me. I'm going {way}."],
		PUSHY: ["Give me a fucking gap! Going {way}!", "I'm turning {way}! Let me the fuck in!"],
	},
	# another one is still in the side road's mouth
	"taken": {
		KIND: ["I'd like to turn {way}. After them.", "Turning {way} once it's free."],
		NERVOUS: ["I'd like to turn {way}. Is it free?", "Oh dear, someone's in there. Turning {way}."],
		ABSENT: ["oh, it's taken? i wanted {way}", "sorry, going {way}... is it full?"],
		COLD: ["I'm turning {way}. Clear that bloody road.", "Out of there. I want to turn {way}."],
		PUSHY: ["Clear that fucking road! I'm turning {way}!", "I want to turn {way}! Move your arses!"],
	},
	"thanks": {
		KIND: ["Thank you, my friend!", "Very kind. Thanks!"],
		NERVOUS: ["Oh, thank you so much!", "Phew. Thank you!"],
		ABSENT: ["oh! thanks!", "ah, thanks, sorry!"],
		COLD: ["About bloody time.", "Finally. Was that so hard?"],
		PUSHY: ["Fucking finally!", "About fucking time!"],
	},
	# {x} did not move: he goes round
	"round": {
		KIND: ["Never mind, I'll go round {x}.", "Stay there, I'll drive round {x}."],
		NERVOUS: ["Oh dear. I'll squeeze round {x}. Please don't move!", "I'll go round {x}. Slowly. Very slowly."],
		ABSENT: ["ok, i'll just go round {x}", "um, going round {x} then"],
		COLD: ["Unbelievable. I'll go round {x}.", "Fine. I'll drive round {x}. Bloody pathetic."],
		PUSHY: ["Fuck this, I'm going round {x}!", "Won't move? Then I'm going round {x}, arsehole!"],
	},
	"going": {
		KIND: ["OK, off I go.", "There we are. Going!"],
		NERVOUS: ["OK... going, carefully.", "It's clear. Going now."],
		ABSENT: ["oh shit, sorry! my turn? going!", "oh, it's free! going"],
		COLD: ["At last. I'm going.", "Bloody finally. Going."],
		PUSHY: ["Fucking finally! Going!", "Out of my way, I'm going!"],
	},
	# his answers to a sign
	"ok_back": {
		KIND: ["Of course. Backing up.", "Sure, backing up."],
		NERVOUS: ["OK, backing up. Slowly...", "Backing up. Tell me if I hit something!"],
		ABSENT: ["oh, me? ok, backing up", "sorry! backing up"],
		COLD: ["Me, back up? Bloody fine.", "Fine. Backing up. Just this once."],
		PUSHY: ["Fuck's sake, fine! Backing up!", "All right, all right! Backing the fuck up!"],
	},
	"ok_on": {
		KIND: ["Thank you. Going!", "OK, coming."],
		NERVOUS: ["Is it safe? OK, going.", "OK, going. Nice and slow."],
		ABSENT: ["oh shit, sorry! going!", "me? ok, going"],
		COLD: ["Obviously. Going.", "I was going anyway. Bloody amateurs."],
		PUSHY: ["Fucking finally! Going!", "About fucking time! Going!"],
	},
	"ok_aside": {
		KIND: ["Sure, pulling over.", "OK, I'll make room."],
		NERVOUS: ["OK, pulling over. Careful...", "Pulling over. Is there a ditch?"],
		ABSENT: ["oh, over there? ok, pulling over", "pulling over, sorry!"],
		COLD: ["Pulling over. Mind my bloody paint.", "Fine. Pulling over."],
		PUSHY: ["Fine! Pulling the fuck over!", "Pulling over! Happy now, damn it?!"],
	},
	"ok_round": {
		KIND: ["All right, turning round.", "OK, I'll turn round."],
		NERVOUS: ["Turn round? Oh dear. OK.", "OK, turning round. Watch out, please!"],
		ABSENT: ["wrong way? ok, turning round", "oh, turning round then"],
		COLD: ["Turn round? Me? Bloody ridiculous. Fine.", "Turning round. You'll hear about this."],
		PUSHY: ["Turn round?! Fuck's sake, fine!", "Fucking hell! Turning round!"],
	},
	"ok_later": {
		KIND: ["OK, when there's room.", "Sure, once they've moved."],
		NERVOUS: ["OK, but only when there's room.", "I will, when there's room. Promise."],
		ABSENT: ["ok... when there's room", "sure, uh, once they move"],
		COLD: ["When those bloody amateurs make room.", "Make room first. Then I'll move."],
		PUSHY: ["I need fucking room first!", "Tell them to make some fucking room!"],
	},
	"no_side": {
		KIND: ["Sorry, no room on that side.", "I'd love to. No room there."],
		NERVOUS: ["Oh dear, no room on that side!", "I can't, there's no room there."],
		ABSENT: ["um, no room on that side", "there? sorry, no room"],
		COLD: ["No room there. Use your bloody eyes.", "There's no room on that side. Obviously."],
		PUSHY: ["There's no fucking room there!", "Where?! No fucking room that side!"],
	},
	"no_round": {
		KIND: ["Sorry, no room to turn round.", "I can't turn round here, friend."],
		NERVOUS: ["Turn round here? There's no room!", "Oh dear, no room to turn round."],
		ABSENT: ["um, no room to turn round", "sorry, can't turn round here"],
		COLD: ["No room to turn round. Bloody think.", "Turn round? In this space? No."],
		PUSHY: ["No fucking room to turn round!", "Turn round where?! There's no fucking room!"],
	},
	"no_front": {
		KIND: ["Sorry, no room in front of me.", "I can't, no room in front."],
		NERVOUS: ["Oh dear, no room in front of me!", "I'd hit something. No room in front."],
		ABSENT: ["um, no room in front", "can't, sorry. no room in front"],
		COLD: ["No room in front. Bloody look.", "Forward? There's no room. Obviously."],
		PUSHY: ["There's no fucking room in front!", "Forward where?! No fucking room!"],
	},
	"no_back": {
		KIND: ["Sorry, no room behind me.", "I can't, no room behind."],
		NERVOUS: ["Oh dear, no room behind me!", "I can't back up. No room!"],
		ABSENT: ["um, no room behind me", "can't, sorry. no room behind"],
		COLD: ["No room behind me. Bloody look.", "Back up? There's no room. Obviously."],
		PUSHY: ["There's no fucking room behind me!", "Back up where?! No fucking room!"],
	},
	"you_behind": {
		KIND: ["You're behind me, my friend.", "Careful, you're right behind me."],
		NERVOUS: ["Please, you're behind me! I'd hurt you!", "Oh dear, you're right behind me!"],
		ABSENT: ["oh! you're behind me", "wait, are you behind me?"],
		COLD: ["You're behind me. Bloody move.", "Back up? You're standing there. Brilliant."],
		PUSHY: ["You're fucking behind me! Move!", "Get out from behind me, damn it!"],
	},
	"other_behind": {
		KIND: ["Sorry, {x} is behind me.", "I can't, {x} is behind me."],
		NERVOUS: ["Oh dear, {x} is right behind me!", "I can't, I'd hit {x} behind me."],
		ABSENT: ["um, {x} is behind me", "can't, sorry. {x} is behind me"],
		COLD: ["{x} is behind me. Bloody look.", "Move {x} behind me first. Obviously."],
		PUSHY: ["{x} is fucking behind me!", "Move {x} behind me, for fuck's sake!"],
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
