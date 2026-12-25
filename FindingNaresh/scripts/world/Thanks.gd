class_name Thanks
extends Node
## A driver who was really helped thanks for it, about one in three, each in his own way (the user, 2026-12-25: "few
## cars can also say thank you in their own way so its more like rewarding, not all"). The rest keep their plain line.
##   calm: hazard lights twice. careful: three tiny toots. on his phone: an arm out of the window, too late.
##   arrogant: slows a moment, nearly a compliment. pushy: one long happy horn, in capitals.
## `Thanks.give(car, help)` from whoever knows he is free (CarTalk, JunctionJam); the node lives a few seconds.

const CHANCE := 0.34
const READ := 40.0               ## m from the nearest player; bubbles are read up to 45 m
const SECS := 3.4                ## the words stay up
const LATE := 1.6                ## s until the one on his phone has noticed
const FLASH := 0.7               ## s one blink takes (TrafficCar._show_blinkers)
const TOOTS := [0.0, 0.32, 0.64]
const QUIET := 25.0              ## s he then says nothing more about the road

const M := TrafficCar.Mind
## what the player did: "on" waved him on, "other" waved another car out of his way, "woke" knocked on the sleepy
## one's window, "van" moved the van, "aside" stepped aside. The sleepy one himself is the one who was woken.
const LINES := {
	M.AGGRESSIVE: {
		"on": ["THANKS FOR WAVING ME OUT!", "GOOD FUCKING WAVING! THANKS!", "YOU WAVED ME OUT! YOU'RE THE BEST!"],
		"other": ["YOU MOVED THAT FUCKING CAR! THANKS!", "HE'S OUT OF MY WAY! THANK YOU!", "FINALLY SOMEBODY MOVED THAT CAR! THANKS!"],
		"woke": ["YOU WOKE HIM UP! THANK YOU!", "FINALLY SOMEBODY WOKE HIM UP! THANKS!", "GOOD KNOCK! WHAT A FUCKING IDIOT!"],
		"van": ["YOU MOVED THE VAN! THANK YOU!", "FINALLY SOME FUCKING ROOM! THANKS!", "THANKS FOR MOVING THE DAMN VAN!"],
		"aside": ["THANKS FOR MOVING! YOU'RE ALL RIGHT!", "THANKS FOR LETTING ME THROUGH!", "YOU MADE ROOM! THANK YOU!"],
	},
	M.ARROGANT: {
		"on": ["OK, that waving helped. Thanks.", "You waved me out. Fine. Thanks.", "Good waving. I mean it."],
		"other": ["You got him to move. Not bad.", "That car is gone. Good job.", "You moved him. OK, thanks."],
		"woke": ["You woke him up. Good.", "Somebody had to wake him up. Thanks.", "Good knock. He needed that."],
		"van": ["You moved the van. Good.", "Now I have room. Thanks.", "So you can park. Thanks."],
		"aside": ["You moved. Thank you.", "Thanks for making room.", "You let me past. Good."],
	},
	M.CARELESS: {
		"on": ["oh, you were waving at me. thanks!", "thanks for waving me out!", "oh hey, thanks for the waving"],
		"other": ["oh, you moved that car. thanks!", "oh nice, he's gone. thanks!", "oh, you got him to move. thanks!"],
		"woke": ["thanks for the knock, i was miles away", "oh, thanks for waking me up!", "sorry, i was watching something. thanks for knocking"],
		"van": ["oh, you moved the van. thanks!", "thanks for moving the van", "oh nice, now there's room. thanks"],
		"aside": ["oh, you moved. thanks!", "thanks for letting me past", "oh nice, room. thanks!"],
	},
	M.PASSIVE: {
		"on": ["Thanks for waving me through!", "Thank you for waving me out!", "You waved me out. Thank you!"],
		"other": ["Thanks for moving that car!", "You got that car to move! Thanks!", "You moved him! Thank you so much!"],
		"woke": ["You woke him up! Thank you!", "Thanks for waking him up!", "Thanks for knocking on his window!"],
		"van": ["Thanks for moving the van!", "You moved the van. Thank you!", "Now I have room. Thank you!"],
		"aside": ["Thanks for letting me through!", "Thanks for moving! Take care!", "Thank you for making room!"],
	},
	M.CAREFUL: {
		"on": ["Thank you for waving! I was so nervous.", "Thanks for guiding me out!", "I was scared. Thanks for waving me out!"],
		"other": ["Phew, you moved that car. Thank you!", "He's finally out of my way! Thank you!", "Thank you for making him move!"],
		"woke": ["Oh good, you woke him up. Thanks!", "I didn't dare to knock. Thank you!", "Thank you for waking him up!"],
		"van": ["Phew, now I have room. Thank you!", "Thank you for moving the van!", "Now I can fit past. Thanks!"],
		"aside": ["Thank you for moving! I was so scared.", "Thanks for letting me past!", "Phew. Thank you for making room!"],
	},
}

static var luck := -1.0          ## tests: the dice always fall like this (0 thanks, 1 doesn't; below 0: real dice)
static var _last := ""           ## the last one said, by anybody

var car: TrafficCar
var help := ""
var words := ""
var _t := 0.0
var _wait := 0.0                 ## s until he has noticed
var _toots := 0
var _arm: Node3D


## He is free, and a player did it: `help` is a key of LINES, "" for none. True: he thanks in his own way, so whoever
## asks leaves out the plain line.
static func give(c: TrafficCar, help_: String) -> bool:
	if help_ == "" or of(c) != null or Spite.busy(c) or not _near(c):
		return false
	if (randf() if luck < 0.0 else luck) >= CHANCE:
		return false
	var t := Thanks.new()
	t.name = "Thanks"
	t.car = c
	t.help = help_
	t.words = line(c.mind, help_)
	t._wait = LATE if c.mind == M.CARELESS else 0.0
	c.add_child(t)
	CarBubble.hush(c)                    # his complaint is over
	if c.mind == M.PASSIVE:
		c._blink_t = 0.0                 # two whole flashes
	var road := RoadTalk.of(c)
	if road != null:                     # after that not another word
		road._notes(c)["rest"] = QUIET
		road._notes(c)["after"] = 0.0
	print("[thanks] %s, %s: %s" % [c.name, help_, t.words])
	return true


static func of(c: TrafficCar) -> Thanks:
	var t := c.get_node_or_null("Thanks") as Thanks
	return t if t != null and not t.is_queued_for_deletion() else null


static func line(mind: int, help_: String) -> String:
	var all: Array = LINES[mind][help_].filter(func(s: String) -> bool: return s != _last)
	_last = all.pick_random()
	return _last


## The hazard lights, for TrafficCar._show_blinkers: the lamps only, `_blink` stays what he wants to do.
static func flashes(c: TrafficCar) -> bool:
	if c.mind != M.PASSIVE:
		return false
	var t := of(c)
	return t != null and t._t < FLASH * 2.0 - 0.1


static func _near(c: TrafficCar) -> bool:
	for p: Node3D in c.get_tree().get_nodes_in_group("player"):
		if p.global_position.distance_to(c._pos) < READ:
			return true
	return false


func _physics_process(delta: float) -> void:
	if not car.active or not car.visible or car.wreck != TrafficCar.Wreck.NONE or Spite.busy(car):
		_end()
		return
	_t += delta
	var s := _t - _wait
	if s < 0.0:
		return
	if s > SECS:
		_end()
		return
	CarBubble.say(car, words, 0.3)       # again and again: another one's turn to speak does not wipe it
	match car.mind:
		M.CAREFUL:
			if _toots < TOOTS.size() and s >= float(TOOTS[_toots]):
				_toots += 1
				car.blare(0.1)
		M.AGGRESSIVE:
			if _toots == 0:
				_toots = 1
				car.blare(1.6)
		M.ARROGANT:
			if s < 1.3 and car.speed > 1.5:
				car.speed = move_toward(car.speed, 1.5, 6.0 * delta)
		M.CARELESS:
			if _arm == null:
				_arm = _make_arm()
			_arm.rotation.z = signf(_arm.position.x) * (-0.55 + 0.4 * sin(s * 9.0))


func _end() -> void:
	if CarBubble.read(car) == words:
		CarBubble.hush(car)
	queue_free()


func _exit_tree() -> void:
	if _arm != null:
		_arm.queue_free()


## His arm out of the side window, up over the roof: seen from behind him too.
func _make_arm() -> Node3D:
	var seat: Vector3 = DriverHeads.SEATS[car._kind()][0] if DriverHeads.SEATS.has(car._kind()) else Vector3(0.4, 1.1, 0.0)
	var a := Node3D.new()
	a.name = "WaveArm"
	a.position = Vector3((signf(seat.x) if seat.x != 0.0 else 1.0) * (car.half_width - 0.02), seat.y - 0.08, seat.z)
	for part: Array in [[Vector3(0.11, 0.55, 0.11), 0.27, Color(0.12, 0.12, 0.13)], [Vector3(0.12, 0.19, 0.06), 0.63, Color(0.80, 0.63, 0.50)]]:
		var m := MeshInstance3D.new()
		var b := BoxMesh.new()
		b.size = part[0]
		b.material = ToonMat.make(part[2], 0.0, 0.9)
		m.mesh = b
		m.position.y = part[1]
		m.visibility_range_end = 60.0
		a.add_child(m)
	car.add_child(a)
	return a
