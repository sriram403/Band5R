class_name BlockWords
extends RefCounted
## What a driver says to somebody on foot who stands in his way, step by step as his anger grows (Spite). The user,
## 2026-12-25: "lots of text bubbles so it's not looping the same few", "why are you _____ like this, standing or
## sitting, based on what the player does", "describe the weather when stuck".
## Whole phrases filled in from what is true right now, as RoadWords: {do}: what the player does ("crouching there"),
## {w}: the weather (" in this snow", or nothing: every line must read well without it).
## Swearing is at the situation, never at who somebody is.

const M := TrafficCar.Mind
const STANDS := "standing there"
const FRESH := 14                ## lines that nobody may use again so soon
const WORDS := 9                 ## longer than this with the weather in it: without

const LINES := {
	"tells": {
		M.PASSIVE: ["Hi! Can I get past, please?", "Excuse me, why are you {do}?", "Hey, are you OK, {do}{w}?", "Hello! You're on the road.", "Sorry, could you let me through?"],
		M.CAREFUL: ["Um, excuse me? Can I get past?", "Um, why are you {do}{w}?", "Hello? Can you see me?", "Sorry, you're on the road.", "Please don't stand there."],
		M.CARELESS: ["oh hey, you're in the way", "wait, why are you {do}", "um, can i get past", "lol, why are you {do}{w}", "huh, there's a person on the road"],
		M.ARROGANT: ["You're in my way.", "Why are you {do}{w}?", "Can you move?", "This is a road. Move.", "What are you doing, {do}{w}?"],
		M.AGGRESSIVE: ["HEY! MOVE!", "WHY THE HELL ARE YOU {do}?!", "GET OFF THE ROAD!", "WHAT ARE YOU DOING, {do}{w}?!", "OI! OUT OF THE WAY!"],
	},
	"honks": {
		M.PASSIVE: ["Hello? Can you hear me?", "I need to get past, please.", "Aren't you cold, {do}{w}?", "Is everything OK?", "Come on, let me through."],
		M.CAREFUL: ["Is something wrong?", "Sorry, I really need to get past.", "You're making me nervous, {do}.", "Please move. Somebody could hit us.", "Why are you still {do}?"],
		M.CARELESS: ["hello? anyone home", "are you ok, {do}{w}?", "so are you gonna move", "dude, come on", "how long are you gonna stay there"],
		M.ARROGANT: ["Did you hear me? Move.", "Are you done {do}?", "I'm not staying here all day{w}.", "What the hell do you want?", "Some of us have things to do."],
		M.AGGRESSIVE: ["ARE YOU FUCKING KIDDING ME?! MOVE!", "DID YOU NOT HEAR ME, DAMN IT?!", "STOP {do} AND MOVE!", "I'M NOT WAITING HERE ALL DAY{w}!", "HELLO?! MOVE!"],
	},
	"rude": {
		M.PASSIVE: ["Please. I want to go home.", "How long will you be {do}{w}?", "OK, this isn't funny anymore.", "My family is waiting for me.", "I asked nicely. Please move."],
		M.CAREFUL: ["I can't stay here{w}!", "Please stop {do}!", "Did I do something to you?", "I just want to go home{w}!", "Please move! You're scaring me!"],
		M.CARELESS: ["ok, this is getting weird", "are you still {do}", "come on, my phone's dying", "im so bored{w}", "ok, it's not funny anymore"],
		M.ARROGANT: ["I won't ask again. Move.", "You're still {do}? Get lost.", "Are you stupid, or just bored?", "Move, or I'll move you.", "This shit has to stop. Move."],
		M.AGGRESSIVE: ["LAST FUCKING WARNING!", "STOP {do} OR GET HIT!", "I'M STUCK HERE{w} BECAUSE OF YOU!", "MOVE YOUR FUCKING ARSE!", "I SWEAR I'LL DRIVE!"],
	},
	# he knows them from before
	"again": {
		M.PASSIVE: ["Oh, you again! Can I get past?", "Hey, not again!", "You're {do} again? Come on.", "You again? What is it this time?"],
		M.CAREFUL: ["Oh no, you again.", "Not again, please!", "Why me? Why always me?", "Please just let me go this time."],
		M.CARELESS: ["oh, it's you again", "wait, didn't we do this already", "you again lol", "dude, again?"],
		M.ARROGANT: ["You again.", "Again? Really?", "Haven't you got anything better to do?", "Not this shit again."],
		M.AGGRESSIVE: ["YOU AGAIN?! ARE YOU KIDDING ME?!", "I REMEMBER YOU! MOVE!", "NOT THIS SHIT AGAIN!", "HAVEN'T YOU HAD ENOUGH?!"],
	},
	# both of them stand there
	"two": {
		M.PASSIVE: ["Hi, you two! Can I get past?", "Can you both move, please?", "What are you two doing?", "Both of you? Come on, guys."],
		M.CAREFUL: ["There are two of them. Oh no.", "What do you two want?", "Please, can you two move?", "Why are you both on the road?"],
		M.CARELESS: ["oh, there's two of you", "what are you guys doing", "guys, can i get past", "is this a joke or what"],
		M.ARROGANT: ["Both of you. Move.", "Two of you. Great.", "You two. Off the road.", "Did you two plan this?"],
		M.AGGRESSIVE: ["BOTH OF YOU! OFF THE ROAD!", "TWO OF YOU?! OH, FUCK ME!", "WHAT THE FUCK DO YOU TWO WANT?!", "YOU TWO! MOVE! NOW!"],
	},
	# they do something else now
	"change": {
		M.PASSIVE: ["Now you're {do}? OK...", "And why are you {do} now?", "Oh, now you're {do}.", "{do} now? What are you doing?"],
		M.CAREFUL: ["Now you're {do}? Why?", "Why are you {do} now?", "Oh no, now you're {do}.", "What now? You're {do}?"],
		M.CARELESS: ["oh, now you're {do}", "lol, now you're {do}", "wait, why are you {do} now", "ok, so now you're {do}"],
		M.ARROGANT: ["Now you're {do}. Great.", "Oh, now you're {do}. Just move.", "{do} won't help you.", "And now you're {do}. Why?"],
		M.AGGRESSIVE: ["NOW YOU'RE {do}?! WHY?!", "{do}?! I SAID MOVE!", "WHY ARE YOU {do} NOW?!", "OH, GREAT! NOW YOU'RE {do}!"],
	},
	# what he is about to do about it
	"round": {
		M.PASSIVE: ["OK, I'll go round you.", "Stay there, I'll drive round you.", "Fine, I'll go round.", "Don't move, I'm going round you."],
		M.CAREFUL: ["I'll go round. Please don't move!", "OK, I'm going round. Stay there!", "Please stay still, I'm coming past!", "I'll try to get round you."],
		M.CARELESS: ["ok, i'll just go round", "whatever, i'll go round", "there's space, i'll go round you", "fine, going round"],
		M.ARROGANT: ["Fine. I'll go round you.", "Forget it. I'm going round.", "I don't have time for this. Going round.", "Unbelievable. I have to go round you."],
		M.AGGRESSIVE: ["FUCK IT, I'M GOING ROUND!", "I'M GOING ROUND! DON'T YOU MOVE!", "FINE! STAY THERE! I'M GOING ROUND!", "SCREW YOU, I'M GOING ROUND!"],
	},
	"wait": {
		M.PASSIVE: ["OK, I'll wait then.", "Fine. Tell me when you're done.", "I'm turning the engine off, then.", "I can wait. But not all night."],
		M.CAREFUL: ["I can't get past. I'll just wait.", "I'm locking the doors.", "OK, I'll wait. Please don't be long.", "I'll just stay here, then."],
	},
	"push": {
		M.ARROGANT: ["Fine. I'll move you myself.", "I told you to move.", "You had your chance.", "Out of my way. Now."],
	},
	"through": {
		M.ARROGANT: ["Oh, fuck this.", "I've had enough of this shit.", "That's it. I'm driving.", "To hell with this."],
	},
	"ram": {
		M.AGGRESSIVE: ["THAT'S IT! I'M GOING!", "I WARNED YOU!", "FUCK THIS! I'M DRIVING!", "MOVE OR GET HIT!"],
	},
	"nudge": {
		M.CARELESS: ["ok, i'm going now", "can i go? i'm going", "ok, i'm driving", "right, i was driving"],
	},
}

## The way is free: they really stepped aside.
const AT_LAST := {
	M.PASSIVE: ["Thank you! Bye!", "Thanks! Take care!", "OK, thank you!"],
	M.CAREFUL: ["Oh, thank you. Thank you.", "Phew. Thank you!", "Thank you so much!"],
	M.CARELESS: ["oh nice, thanks", "thanks, bye", "cool, thank you"],
	M.ARROGANT: ["Finally.", "Was that so hard?", "About time."],
	M.AGGRESSIVE: ["FUCKING FINALLY!", "ABOUT DAMN TIME!", "WAS THAT SO FUCKING HARD?!"],
}

static var _spoken: Array[String] = []       ## the last ones, oldest first


## In his words, for what is true now. `doing` "": just standing.
static func line(mind: int, about: String, doing := "", weather := "") -> String:
	return _pick(mind, (LINES[about] as Dictionary).get(mind, []), STANDS if doing == "" else doing, weather, doing != "")


## They do something else than before.
static func change(mind: int, doing: String) -> String:
	return _pick(mind, LINES["change"][mind], "standing again" if doing == "" else doing, "", false)


static func at_last(mind: int) -> String:
	return _pick(mind, AT_LAST[mind], "", "", false)


static func is_thanks(mind: int, words: String) -> bool:
	return (AT_LAST[mind] as Array).any(func(t: String) -> bool: return words.contains(t))


static func _pick(mind: int, from: Array, doing: String, weather: String, odd: bool) -> String:
	if from.is_empty():
		return ""
	var left := from.filter(func(t: String) -> bool: return not t in _spoken)
	if left.is_empty():              # all of them lately: the one longest ago
		left = [from.reduce(func(a: String, b: String) -> String: return a if _spoken.find(a) < _spoken.find(b) else b)]
	# what there is to see comes first, but not always
	var on := left.filter(func(t: String) -> bool:
		return (odd and t.contains("{do}")) or (weather != "" and t.contains("{w}")))
	var t: String = (on if not on.is_empty() and randf() < 0.65 else left).pick_random()
	_spoken.erase(t)
	_spoken.append(t)
	if _spoken.size() > FRESH:
		_spoken.pop_front()
	return fill(mind, t, doing, weather)


static func fill(mind: int, t: String, doing: String, weather: String) -> String:
	var s := RoadWords.fill(mind, t, doing, weather)
	return s if s.split(" ").size() <= WORDS else RoadWords.fill(mind, t, doing, "")
