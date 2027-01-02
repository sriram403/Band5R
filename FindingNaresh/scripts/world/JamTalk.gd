extends RefCounted
## What the drivers of a knot say, each in his own voice (the user, 2026-12-25: "those msg boxes should also represent
## their character ... if they are arrogant and fast driver they should swear more"). They swear at the situation and the
## driving, never at who somebody is. {who}: the car in his way ("the white car"), {way}: where he goes ("turn right").
## At least two lines each, about eight words; the information stays in every one of them.

const M := TrafficCar.Mind

## Players on foot at the jam: they say "he" of one and "they" of two.
static var helpers := 1

## doubt, hope, works, hero: about whoever gets out to help (the user, 2026-12-25: "we encourage the player like a main character").
const LINES := {
	M.AGGRESSIVE: {
		"van_behind": ["YOUR VAN'S BEHIND ME! MOVE IT!", "BACK WHERE?! MOVE YOUR DAMN VAN FIRST!"],
		"van_beside": ["YOUR VAN'S RIGHT NEXT TO ME! MOVE IT!", "I CAN'T GET OUT! MOVE YOUR DAMN VAN!"],
		"room": ["YEAH, I SEE THE ROOM! I'M NOT BACKING UP!", "I KNOW THERE'S ROOM! I DON'T GO BACKWARDS!"],
		"enough": ["THAT'S ENOUGH! NOW MOVE!"],
		"queue": ["I'M JUST IN THE LINE! SORT IT OUT UP FRONT!"],
		"doubt": ["OH GREAT, WHAT{s} {he} GONNA DO?!", "YOU GONNA FIX THIS?! GOOD LUCK, BUDDY!"],
		"hope": ["JUST DO WHAT {he} SAY{z} SO WE CAN ALL GO!", "FINALLY SOMEBODY GETS OFF THEIR ASS!"],
		"works": ["HOLY SHIT, IT'S WORKING!", "YES! KEEP GOING, DAMN IT!"],
		"hero": ["YOU'RE A FUCKING LEGEND!", "HELL YEAH! THANK YOU!"],
		"want": ["I NEED TO {way}! NOW, DAMN IT!", "LET ME {way}, FOR FUCK'S SAKE!"],
		"turn_taken": ["{who} IS BLOCKING THE FUCKING TURN!", "I CAN'T {way}! {who} IS BLOCKING THE TURN!"],
		"blocked": ["ARE YOU FUCKING KIDDING ME?! MOVE {who}!", "{who} IS IN MY FUCKING WAY!", "GET {who} THE HELL OUT OF HERE!", "WHO THE FUCK PUT {who} THERE?!"],
		"little": ["I CAN'T! {who} IS IN THE FUCKING WAY!", "WHERE TO?! {who} IS RIGHT THERE!"],
		"backing": ["FINE! I'M BACKING UP! HAPPY NOW?!", "BACK?! FUCK'S SAKE... ALL RIGHT!", "ALL RIGHT, ALL RIGHT, I'M BACKING UP!"],
		"back_end": ["I'M NOT GOING BACK ANY FURTHER, DAMN IT!", "THAT'S FAR ENOUGH! SHIT!"],
		"no_room": ["BACK WHERE?! {who} IS RIGHT BEHIND ME!", "LOOK BEHIND ME, DAMN IT! {who} IS THERE!"],
		"going": ["FINALLY! I'M GOING!", "ABOUT FUCKING TIME! I'M OFF!", "MOVE! I'M COMING THROUGH!"],
		"person": ["MOVE! YOU'RE IN MY FUCKING WAY!", "GET OFF THE ROAD! I'M DRIVING HERE!"],
		"aside": ["IT'S CLEAR! GET OUT OF THE WAY!", "MOVE, DAMN IT! I CAN GO!"],
		"clear": ["IT'S CLEAR! I'M GOING, DAMN IT!", "NOBODY IN MY WAY! FUCKING FINALLY!"],
		"gap": ["THERE'S ROOM! I'M GOING IN!", "SCREW THIS, I'M GOING IN!"],
		"thanks": ["FUCKING FINALLY! THANKS!", "THANKS! WHAT A SHITSHOW!"],
		"bump": ["HEY! MY FUCKING CAR!", "HIT MY CAR AGAIN! I DARE YOU!"],
		"help": ["HEY! YOU! HELP US! WE'RE ALL STUCK!", "FINALLY SOMEBODY! GET US OUT OF HERE!"],
		"help_again": ["HELLO?! WE'RE STILL STUCK HERE!", "ARE YOU GONNA HELP US OR WHAT?!"],
		"wrong_lane": ["{who} IS ON THE WRONG SIDE! SEND IT BACK!", "LOOK AT THAT! {who} IS IN MY LANE! WAVE IT BACK!"],
		"phone_again": ["OH MY GOD, HE'S ON HIS PHONE AGAIN! KNOCK ON HIS WINDOW!", "PUT THE FUCKING PHONE AWAY! SOMEBODY HONK AT HIM!"],
		"refuse": ["NO FUCKING WAY! {who} FIRST!", "ME?! HELL NO! {who} HAS TO MOVE FIRST!"],
	},
	M.ARROGANT: {
		"van_behind": ["Your van's behind me. Move it.", "Fine, but your van's behind me. Move it first."],
		"van_beside": ["Your van's right beside me. Move it.", "I can't get past your van. Move it."],
		"room": ["Yeah, I know there's room. I was here first.", "I can see the gap, thanks. I'm still not moving."],
		"enough": ["That's enough. I've moved plenty."],
		"queue": ["I'm only waiting in line. Talk to the ones in front."],
		"doubt": ["And what{s} {he} gonna do about it?", "Oh look, somebody wants to help. Cute."],
		"hope": ["Fine, let {him} try. I've been here for an hour.", "Can't get any worse. Go on."],
		"works": ["Huh. {he} actually know{z} what to do.", "OK. That's not bad."],
		"hero": ["OK, that was good. Really.", "I would have done the same. But thanks."],
		"want": ["I need to {way}. Let me through.", "I want to {way}. Make room."],
		"turn_taken": ["{who} is blocking the turn. Move it.", "Great. {who} is blocking the turn."],
		"blocked": ["Get {who} out of my way.", "{who} is in my way. Do something.", "I'm not waiting for {who} all day, damn it."],
		"little": ["That's it. {who} is in my way.", "How? {who} is right there."],
		"backing": ["Fine. I'll back up. Just this once.", "Backing up. This is ridiculous."],
		"back_end": ["That's it. I'm not going further back.", "That's far enough."],
		"no_room": ["There's no room. {who} is behind me.", "Back where? {who} is right behind me."],
		"going": ["Finally. I'm going.", "Me first. Obviously."],
		"person": ["You're in my way. Move.", "Off the road. I'm driving here."],
		"aside": ["I can go now. Step aside.", "It's clear. Only you're in my way."],
		"clear": ["It's clear. Finally.", "Clear. Was that so hard?"],
		"gap": ["That's my gap.", "I'm going in there. Watch out."],
		"thanks": ["Thanks. Took you long enough.", "OK. Thank you."],
		"bump": ["Hey. That's my car.", "Get your damn hands off my car."],
		"help": ["You there. We're stuck. Do something.", "Somebody has to sort this out. You, for example."],
		"help_again": ["Still stuck. I'm waiting.", "Any time now. We're still stuck."],
		"wrong_lane": ["{who} is on the wrong side. Send it back.", "{who} is in my lane. Wave it back."],
		"phone_again": ["Oh my God, he's on his phone again. Knock on his window.", "He's on his phone. Again. Honk at him."],
		"refuse": ["Not me. {who} has to move first.", "Why me? {who} moves first, then I will."],
	},
	M.CARELESS: {
		"van_behind": ["um, your van's behind me. can you move it?", "i would, but your van's there. behind me"],
		"van_beside": ["um, your van's right next to me. can you move it?", "your van's kinda close. can you move it?"],
		"room": ["yeah there's room, but nah"],
		"enough": ["i think that's enough, right?"],
		"queue": ["me? i'm just in the line"],
		"doubt": ["wait, what{s} {he} doing", "uh, who's that"],
		"hope": ["oh nice, somebody's doing something", "maybe we'll get home today after all"],
		"works": ["whoa, it's working", "oh, we're moving? nice"],
		"hero": ["dude, you're the best", "that was so cool, thanks"],
		"want": ["um, i need to {way}", "i just wanna {way}"],
		"turn_taken": ["um, {who} is blocking the turn", "can't {way}, {who} is blocking the turn"],
		"blocked": ["oh, {who} is in my way", "uh, can {who} move? it's in my way"],
		"close": ["{who} is way too close to me", "whoa, {who} is right next to me"],
		"asleep": ["haha", "lol", "haha no way", "lol... one more video"],
		"sorry": ["oh shit, sorry! was that my turn?", "oh! sorry, sorry! was i in the way?"],
		"little": ["ok, a bit... {who} is there", "uh, i'll try... {who} is there though"],
		"backing": ["oh, back? ok, backing up", "sorry, sorry, going back"],
		"back_end": ["um, i can't go back any further", "that's as far as i can go, sorry"],
		"no_room": ["oops, no room, {who} is behind me", "uh, {who} is right behind me"],
		"going": ["oh, me? ok, going! thanks", "ok ok, i'm going!"],
		"person": ["uh, you're kinda in my way", "oh shit, you're right in front of me"],
		"aside": ["i can go now, if you move", "um, it's free, but you're standing there"],
		"clear": ["oh, it's clear? nice", "huh, nobody in my way now"],
		"gap": ["oh, there's room", "oh, i think i fit in there"],
		"thanks": ["oh, thank you! sorry again!", "thanks! wait, where was i going"],
		"bump": ["ow! what was that?", "oh shit, did i hit something?"],
		"help": ["oh hey, can you help? we're stuck", "um, hi, nobody can move here"],
		"help_again": ["uh, we're still stuck", "so... can somebody wave us out?"],
		"wrong_me": ["oops, i'm on the wrong side. wave me back?", "um, i have to go back into my lane. can you wave me?"],
		"wrong_shut": ["i can't get back into my lane, {who} is there", "um, {who} is in my gap"],
		"wrong_lane": ["uh, {who} is on the wrong side. wave it back?", "isn't {who} in the wrong lane?"],
		"phone_again": ["haha, he's on his phone too. knock on his window", "oh my god, he's on his phone again. like me"],
		"refuse": ["uh, {who} first maybe?", "me? nah, {who} has to move first"],
	},
	M.PASSIVE: {
		"van_behind": ["Your van's behind me. Can you move it?", "I'd back up, but your van's behind me. Can you move it?"],
		"van_beside": ["Your van's right beside me. Can you move it?", "I can't back up, your van's too close. Can you move it?"],
		"room": ["There's room, but I'd rather not."],
		"enough": ["That should be enough room for you.", "I've made room. Is that enough?"],
		"queue": ["I'm just waiting in line. It's stuck further up."],
		"doubt": ["Oh, somebody's getting out. What{s} {he} gonna do?", "Is somebody coming to help us?"],
		"hope": ["Maybe {he}'ll get us out of this hell.", "Let {him} try. Nobody else is doing anything."],
		"works": ["It's working! Keep going!", "Look at that, we're moving!"],
		"hero": ["You saved my day! Thank you!", "Thank God you came along!"],
		"want": ["I need to {way}. No hurry.", "I just want to {way}."],
		"turn_taken": ["I can't turn yet, {who} is blocking the turn.", "{who} is blocking the turn. I'll wait."],
		"blocked": ["I can't go, {who} is in my way.", "I'm just waiting for {who}."],
		"little": ["Just a bit, {who} is still there.", "I can only go a bit. {who} is there."],
		"backing": ["Sure, I'll back up.", "OK, I'm backing up."],
		"back_end": ["I can't go back any further, sorry.", "That's as far back as I can go."],
		"no_room": ["I would, but {who} is right behind me.", "Sorry, no room. {who} has to go back first."],
		"going": ["Thank you, I'm going!", "OK, my turn. Thanks!"],
		"person": ["Careful, you're in front of my car.", "Can you move, please? You're in my way."],
		"aside": ["I can go now, if you step aside.", "It's clear. Can you step aside, please?"],
		"clear": ["It's clear now. Thank you.", "OK, I can go now."],
		"gap": ["There's some room, I'll move up.", "I'll just move up a bit."],
		"thanks": ["Thank you! Have a good day!", "Thanks, that was really nice of you!"],
		"bump": ["Oh! Are you OK?", "Whoa! Did you hurt yourself?"],
		"help": ["Hello! Can you help us? We're stuck!", "Excuse me! Nobody can move. Can you help us?"],
		"help_again": ["We're still stuck. Can you wave us out?", "Please, somebody has to tell us who goes first."],
		"wrong_me": ["I'm on the wrong side! Can you wave me back?", "I have to back up, but I can't see behind me. Wave me back, please!"],
		"wrong_shut": ["I want back into my lane, but {who} is in the gap.", "I can't back up. {who} has to make room first."],
		"wrong_lane": ["{who} is on the wrong side. Can you wave it back?", "{who} has to go back into its own lane first."],
		"phone_again": ["Oh my God, he's on his phone again. Knock on his window!", "He's on his phone again. Can you honk at him?"],
		"refuse": ["{who} has to move first. I'll wait.", "Not yet. {who} first, please."],
	},
	M.CAREFUL: {
		"van_behind": ["Your van's behind me! Can you move it, please?", "I'd hit your van! Can you move it first?"],
		"van_beside": ["Your van's so close! Can you move it, please?", "I'd scratch your van! Can you move it first?"],
		"room": ["There's room, but I don't dare."],
		"enough": ["Is that enough? I'd rather stop here."],
		"queue": ["I'm only in the line! It's stuck further up!"],
		"doubt": ["What{s} {he} doing out there? Is that safe?", "Careful out there! Nobody's looking!"],
		"hope": ["Please let {him} fix this. I really need to pee.", "Maybe {he} can help. I just want to go home."],
		"works": ["Oh my God, we're moving!", "It's working! I can't believe it!"],
		"hero": ["Thank you, thank you! I can finally go home!", "I was so scared we'd be here all night. Thank you!"],
		"want": ["Can I {way}? Is it safe?", "I need to {way}, but I'm scared to."],
		"turn_taken": ["I can't go, {who} is blocking the turn.", "Oh no, {who} is blocking the turn."],
		"blocked": ["Sorry, {who} is in my way.", "I can't get past {who}. Sorry!", "Is {who} going to move? I'll wait."],
		"little": ["Only a little. {who} is so close!", "OK, slowly... {who} is right there."],
		"backing": ["Backing up. Please watch behind me!", "OK, back... slowly, slowly."],
		"back_end": ["I can't go further back, sorry!", "That's enough. I'm scared I'll hit something."],
		"no_room": ["I can't, {who} is right behind me!", "No room! {who} has to go back first."],
		"going": ["OK, I'm going.", "Thank you. OK, I'm going. Slowly."],
		"person": ["Please, you're right in front of me!", "I can't drive, you're in front of me!"],
		"aside": ["I can go. Can you step aside, please?", "It's clear, but you're standing there."],
		"clear": ["I think it's clear. Is it?", "It looks clear. Can I go?"],
		"gap": ["Is that enough room? I'll try.", "There's some room. OK, slowly."],
		"thanks": ["Oh, thank you! Finally!", "Thank you so much! Drive safe!"],
		"bump": ["Hey! Please don't do that!", "Oh no, was that my car?"],
		"help": ["Please help us! Nobody can move!", "Oh, thank God, somebody! Can you help us?"],
		"help_again": ["We're still stuck! Please help us!", "Please, can you wave somebody out of the way?"],
		"wrong_me": ["Oh no, I'm on the wrong side! Please wave me back!", "I can't see behind me! Can you wave me back?"],
		"wrong_shut": ["I can't get back into my lane, {who} is there!", "{who} has to make room, then I can back up!"],
		"wrong_lane": ["{who} is on the wrong side! Please wave it back!", "{who} is coming at me in my lane! Can you wave it back?"],
		"phone_again": ["Oh my God, he's on his phone again! Please knock on his window!", "He's looking at his phone! Can somebody honk at him?"],
		"refuse": ["No, no. {who} has to move first. Sorry.", "I can't. {who} has to move first, please."],
	},
}


## A line for `what`, never the one he said last about it.
static func line(mind: int, what: String, who: String, way: String, last: String) -> String:
	var own: Dictionary = LINES[mind]
	var from: Array = own.get(what, LINES[M.PASSIVE].get(what, LINES[M.CARELESS].get(what, [])))
	var left: Array = from.map(func(t: String) -> String: return _fill(mind, t, who, way)).filter(func(t: String) -> bool: return t != last)
	return "" if left.is_empty() else left.pick_random()


static func _fill(mind: int, t: String, who: String, way: String) -> String:
	var first := t.begins_with("{who}") or t.contains(". {who}") or t.contains("? {who}") or t.contains("! {who}")
	var two := helpers > 1
	if who == "":
		who = "somebody else"
	t = t.format({"he": "they" if two else "he", "him": "them" if two else "him", "s": "'re" if two else "'s", "z": "" if two else "s"})
	if t.begins_with("they") or t.begins_with("he"):
		t = t[0].to_upper() + t.substr(1) if mind != M.CARELESS else t
	var s := t.format({"who": who[0].to_upper() + who.substr(1) if first and who != "" and mind != M.CARELESS else who, "way": way})
	return s.to_upper() if mind == M.AGGRESSIVE else s
