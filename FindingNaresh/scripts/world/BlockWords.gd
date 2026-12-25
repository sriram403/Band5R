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
		M.PASSIVE: ["Hello! Could I get past, please?", "Excuse me, why are you {do}?", "Enjoying yourself, friend, {do}{w}?",
			"Hello! I'd like to drive there, if I may.", "Is it nice, {do}{w}?"],
		M.CAREFUL: ["Um, excuse me? May I pass?", "Oh! Why are you {do}{w}?", "Is it safe, {do}{w}?",
			"Hello? You do see my car, don't you?", "Sorry, I think you're on the road."],
		M.CARELESS: ["oh hey, ur in the way", "wait, why are u {do}", "is this a crossing or what",
			"lol, {do}{w}?", "huh. a person. on the road"],
		M.ARROGANT: ["You're in my way.", "Why are you {do}{w}?", "This is a road. I am driving on it.",
			"{do}. On my road. Really.", "I assume you're about to move."],
		M.AGGRESSIVE: ["HEY! MOVE!", "WHY THE HELL ARE YOU {do}?!", "THIS IS A ROAD! ROADS ARE FOR CARS!",
			"WHAT ARE YOU DOING, {do}{w}?!", "OI! OUT OF THE WAY!"]},
	"honks": {
		M.PASSIVE: ["No hurry. Whenever you're ready.", "Hello? It's me, the car.", "Take your time{w}. I have tea.",
			"Are you comfortable, {do}{w}?", "Did you hear me, friend? Just checking."],
		M.CAREFUL: ["Sorry, is something wrong?", "I don't want to be rude. Sorry.", "Please, I don't like stopping here{w}.",
			"You're making me nervous, {do}.", "What if somebody comes from behind{w}?"],
		M.CARELESS: ["one sec, got a text", "take ur time, my video's still loading", "u ok, {do}{w}?",
			"so are we just staying here{w}", "how long have we been here{w}"],
		M.ARROGANT: ["I have better shit to do.", "Did I stutter? Move.", "Are you quite done {do}?",
			"I'm not spending my day here{w}.", "My time costs money. Yours, apparently, doesn't."],
		M.AGGRESSIVE: ["ARE YOU FUCKING KIDDING ME?! MOVE!", "DID YOU NOT HEAR ME, DAMN IT?!", "STOP {do} AND MOVE!",
			"I'M NOT SITTING HERE ALL DAY{w}!", "WHO BLOCKS A ROAD BY {do}?!"]},
	"rude": {
		M.PASSIVE: ["Dinner's getting cold, you know.", "How much longer, friend, {do}{w}?", "My tea is finished now, friend.",
			"Shall we both go home{w}?", "I could have walked home by now."],
		M.CAREFUL: ["I really can't stay here{w}!", "Please, please stop {do}!", "Did I do something to you?",
			"My hands are shaking. Please move!", "I just want to get home{w}!"],
		M.CARELESS: ["wait what was i doing", "ok this is getting weird", "u gonna be {do} all day",
			"my phone's at 3 percent, come on", "im so bored{w}"],
		M.ARROGANT: ["I won't say it a third damn time.", "{do}{w}. What a damn waste.", "My patience is over. So is your fun.",
			"Move, or be moved.", "You have a few seconds left."],
		M.AGGRESSIVE: ["LAST FUCKING WARNING!", "STOP {do} OR I'LL MAKE YOU!", "I'M STUCK HERE{w}! FOR THIS SHIT!",
			"THREE! TWO! ONE AND A HALF!", "I SWEAR I'LL DRIVE RIGHT THROUGH!"]},
	# he knows them from before
	"again": {
		M.PASSIVE: ["Oh, hello again! May I?", "We meet again, friend!", "You again, {do} this time?", "Back on the road, are we?"],
		M.CAREFUL: ["Oh dear, you again...", "Not you again, please!", "Again? What did I do?", "Oh no. I remember you."],
		M.CARELESS: ["oh its u again", "wait, didnt we do this already", "deja vu lol", "hey, i know u"],
		M.ARROGANT: ["You again. Of course.", "I remember you. Sadly.", "Again? Learn a new trick.", "Did the last time teach you nothing?"],
		M.AGGRESSIVE: ["YOU AGAIN?! NOT THIS SHIT AGAIN!", "I REMEMBER YOU! MOVE!", "AGAIN?! ARE YOU SERIOUS?!", "HAVEN'T YOU HAD ENOUGH?!"]},
	# both of them stand there
	"two": {
		M.PASSIVE: ["Both of you? Is it a party?", "Hello, you two! Room for a car?", "Two of you! How nice.", "Could you both step aside, friends?"],
		M.CAREFUL: ["Two of you? What do you want?", "Why are you both on the road?", "Oh no, there are two of them.", "Could you both move, please?"],
		M.CARELESS: ["oh there's two of u", "am i seeing double", "is this like a team thing", "hi. and hi"],
		M.ARROGANT: ["Two of you. Twice the nuisance.", "Both of you. Aside.", "Did it take two to plan this?", "Wonderful. You brought a friend."],
		M.AGGRESSIVE: ["BOTH OF YOU! OFF THE ROAD!", "TWO OF YOU?! OH, FUCK ME!", "I'VE GOT ROOM FOR TWO ON THIS BONNET!", "WHAT IS THIS, A FUCKING ROADBLOCK?!"]},
	# they do something else now
	"change": {
		M.PASSIVE: ["Oh, now you're {do}. Lovely.", "Now you're {do}! Good for you.", "{do} now? As you like, friend.", "Ah, {do}. A little change."],
		M.CAREFUL: ["Now you're {do}? Why?", "Oh dear, now you're {do}.", "Wait, why are you {do} now?", "{do}? Is that a bad sign?"],
		M.CARELESS: ["oh, now ur {do}. cool", "lol, {do} now", "wait, {do}? ok", "and now ur {do}. sure"],
		M.ARROGANT: ["Now you're {do}. Great.", "{do}. That changes nothing.", "Oh good. Now you're {do}.", "And now {do}. How clever."],
		M.AGGRESSIVE: ["NOW YOU'RE {do}?! GREAT!", "{do}?! THAT'S NOT MOVING!", "OH, NOW YOU'RE {do}?!", "{do} NOW?! I SAID MOVE!"]},
	# what he is about to do about it
	"round": {
		M.PASSIVE: ["All right, I'll go round you.", "Stay there, friend, I'll drive round.", "I'll squeeze past, don't mind me.", "You win! Going round."],
		M.CAREFUL: ["I'll go round. Please don't move!", "I'm going round, very slowly!", "Stay still! I'm coming past!", "Going round. Oh, I hate this."],
		M.CARELESS: ["ill just go round u", "ok, going round", "whatever, there's space", "round it is"],
		M.ARROGANT: ["I'll go round. This once.", "Fine. Keep your bit of road.", "Going round. Don't get used to it.", "Round you, then. Pathetic."],
		M.AGGRESSIVE: ["FUCK IT, I'M GOING ROUND!", "KEEP YOUR DAMN SPOT! I'M GOING ROUND!", "ROUND YOU, THEN! SHIT!", "STAY THERE! SEE IF I CARE!"]},
	"wait": {
		M.PASSIVE: ["I'll switch off and wait, then.", "Engine off. Wake me when you're done.", "Then we wait{w}. I have a blanket.", "I'll have a little nap, then."],
		M.CAREFUL: ["I can't get past. I'll wait.", "I'll just wait here. Doors locked.", "I'm switching off. Please go soon.", "No room. I'll sit here, then."]},
	"push": {
		M.ARROGANT: ["Fine. I'll move you myself.", "I did ask. Mind your knees.", "You had your chance.", "Aside. Now. Like this."]},
	"through": {
		M.ARROGANT: ["Oh, fuck this.", "Enough of this shit.", "Right. No more manners.", "To hell with this."]},
	"ram": {
		M.AGGRESSIVE: ["THAT'S IT! I'M GOING THROUGH!", "YOU ASKED FOR THIS!", "FUCK THIS! HERE I COME!", "TIME'S UP! JUMP!"]},
	"nudge": {
		M.CARELESS: ["ok lets go", "is it green yet. going", "ok im driving now", "anyway, off we go"]},
}

## The way is free: they really stepped aside.
const AT_LAST := {
	M.PASSIVE: ["Thank you! Safe travels!", "Too kind, friend! Goodbye!", "There we go. Thank you!"],
	M.CAREFUL: ["Oh, thank you. Thank you.", "Phew. Thank you so much.", "Thank you! I was so worried!"],
	M.CARELESS: ["thx byeee", "oh nice, thx", "cool, see ya"],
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
