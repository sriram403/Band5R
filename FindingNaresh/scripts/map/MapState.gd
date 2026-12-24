class_name MapState
extends Node

## The shared paper map: what the players have discovered and the stamps
## they have placed. One instance for the session; both players' maps draw
## from it, and it is what the save system will serialise.
##
## The map starts almost blank. Features appear as the players travel near
## them (roads chunk by chunk, landmarks from further off since they are seen
## from a distance), and reading an info board sketches in a whole area.

signal changed

## One pin, the napin (puzzle #2, the user 2026-10-07: "only one pin is
## enough"), found in the chest on the windmill; the nav points at it.
const STAMP_TYPES := ["napin"]
const ROAD_CHUNK := 12            ## centreline samples per revealable road piece
const ROAD_REVEAL_M := 55.0       ## reveal a road piece when a player is this close
const LANDMARK_REVEAL_M := 160.0  ## landmarks are big; you notice them from further off
const BOARD_REVEAL_M := 600.0     ## an info board sketches in everything this close to it

## World rectangle the paper covers (x0, z0, x1, z1).
const BOUNDS := Rect2(-2000, -2000, 4000, 4000)

var roads: Array = []        ## [{name, surface, pts: PackedVector2Array, chunks: Array[bool]}]
var river_pts := PackedVector2Array()
var river_chunks: Array = []
var lakes: Array = []        ## [{pos: Vector2, r: float, revealed: bool}]
var landmarks: Array = []    ## [{id, label, icon, pos: Vector2, revealed: bool}]
var stamps: Array = []       ## [{type: String, pos: Vector2}]: at most one, the napin
## Who has the one paper map: -1 nobody (on the desk at P2's house), else the
## player's index. Only they can open it; the other takes it off them (E).
var holder := 0
var napin := false           ## found the napin: the map can be pinned
var _tick := 0.0

## Where the players have been, on or off the road: squares of BEEN_M (x + z * BEEN_N). The cloud over the map
## is open there and over every piece above that is known.
const BEEN_M := 32.0
const BEEN_N := 125
const BEEN_OPEN_M := 45.0
var been := {}
const VISIT_SQ := 2               ## been within this many squares of a place = been there
## The story's step -> the landmark it is about.
const GOALS := {"read_letter": "homestead", "to_windmill": "windmill", "windmill": "windmill", "napin": "windmill",
	"choose_road": "gas_station", "refuel": "gas_station", "pump_road": "facility", "coolant": "facility",
	"to_bridge": "bridge", "bridge": "bridge", "to_tower": "coast_tower", "tower": "coast_tower",
	"to_beach": "beach", "photo": "beach", "roses": "roses", "naresh": "roses", "village": "fishing_village",
	"salt_pans": "salt_pans", "end_f3": "salt_pans", "end_f4": "estuary_bridge", "swing": "estuary_bridge",
	"end_f5": "tunnel", "tunnel": "tunnel", "end_f6": "radio_mast", "mast": "radio_mast", "drive_home": "naresh_home"}
const CLOUD_N := 200              ## the cloud's own little picture, 20 m a dot; 255 = clear
var _open := PackedByteArray()
var _opened := {}                 ## what is cut out of the cloud already
var _cloud_tex: ImageTexture = null


func setup(b: LevelBuilder) -> void:
	for r in b.network.roads:
		var pts := PackedVector2Array()
		for p in r.points:
			pts.append(Vector2(p.x, p.z))
		if r.closed and pts.size() > 0:
			pts.append(pts[0])
		var chunks := []
		chunks.resize(int(ceil(pts.size() / float(ROAD_CHUNK))))
		chunks.fill(false)
		roads.append({"name": r.name, "surface": r.surface, "pts": pts, "chunks": chunks})
	for p in b.river.points:
		river_pts.append(Vector2(p.x, p.z))
	river_chunks.resize(int(ceil(river_pts.size() / float(ROAD_CHUNK))))
	river_chunks.fill(false)
	for pond in ([] if b is GymBuilder else LevelBuilder.PONDS):
		var c: Vector3 = pond["pos"]
		lakes.append({"pos": Vector2(c.x, c.z), "r": Landscape.pond_water_radius(float(pond["radius"])), "revealed": false})

	var marks := [
		["homestead", "P1's home", "home1"], ["windmill", "Windmill", "windmill"], ["dock", "Mirror Lake", "dock"],
		["billboard", "Billboard", "sign"], ["barn", "Red barn", "barn"], ["lookout", "Lookout", "tower"],
		["wreck", "Wreck", "wreck"], ["gas_station", "Last Fuel", "fuel"], ["facility", "Water works", "tank"],
		["radio_mast", "Radio mast", "mast"], ["bridge", "Old bridge", "bridge"], ["roses", "Bessi", "roses"],
		["p2_home", "P2's home", "home2"], ["town_fuel", "Town fuel", "fuel"], ["coast_tower", "Coast tower", "tower"],
		["beach", "Bessi beach", "beach"], ["fishing_village", "Fishing village", "boat"],
		["salt_pans", "Salt pans", "salt"], ["estuary_bridge", "Estuary bridge", "span"],
		["tunnel", "Rail tunnel", "tunnel"], ["naresh_home", "Naresh's home", "house"],
		["end_tower", "Watchtower", "tower"],
	]
	for m in marks:
		if b.poi.has(m[0]):
			var p: Vector3 = b.poi[m[0]]
			landmarks.append({"id": m[0], "label": m[1], "icon": m[2], "pos": Vector2(p.x, p.z), "revealed": false})

	# What the players know leaving home: the homestead, the lane up to the
	# windmill, and that the windmill is where the roads split.
	if b is GymBuilder:
		return
	reveal_around(Vector2(b.poi["homestead"].x, b.poi["homestead"].z), 90.0)
	_reveal_road("home_lane")
	_reveal_landmark("windmill")
	_reveal_landmark("p2_home")     # everybody knows where their own home is


# --- discovery -----------------------------------------------------------------

## Called with everyone's positions a few times a second.
func explore(positions: Array) -> void:
	var any := false
	for pos in positions:
		var p := Vector2(pos.x, pos.z)
		var sq := Vector2i(((p - BOUNDS.position) / BEEN_M).floor())
		if BOUNDS.has_point(p) and not been.has(sq.x + sq.y * BEEN_N):
			been[sq.x + sq.y * BEEN_N] = true
			any = true
		for r in roads:
			var pts: PackedVector2Array = r["pts"]
			var chunks: Array = r["chunks"]
			for c in chunks.size():
				if chunks[c]:
					continue
				var mid := pts[mini(c * ROAD_CHUNK + ROAD_CHUNK / 2, pts.size() - 1)]
				if mid.distance_to(p) < ROAD_REVEAL_M + ROAD_CHUNK:
					chunks[c] = true
					any = true
		for c in river_chunks.size():
			if not river_chunks[c] and river_pts[mini(c * ROAD_CHUNK, river_pts.size() - 1)].distance_to(p) < 90.0:
				river_chunks[c] = true
				any = true
		for l in lakes:
			if not l["revealed"] and (l["pos"] as Vector2).distance_to(p) < float(l["r"]) + 80.0:
				l["revealed"] = true
				any = true
		for m in landmarks:
			if not m["revealed"] and (m["pos"] as Vector2).distance_to(p) < LANDMARK_REVEAL_M:
				m["revealed"] = true
				any = true
	if any:
		changed.emit()


## Sketch in everything within `radius` of a point (info boards).
func reveal_around(p: Vector2, radius: float) -> void:
	for r in roads:
		var pts: PackedVector2Array = r["pts"]
		var chunks: Array = r["chunks"]
		for c in chunks.size():
			if pts[mini(c * ROAD_CHUNK + ROAD_CHUNK / 2, pts.size() - 1)].distance_to(p) < radius:
				chunks[c] = true
	for c in river_chunks.size():
		if river_pts[mini(c * ROAD_CHUNK, river_pts.size() - 1)].distance_to(p) < radius:
			river_chunks[c] = true
	for l in lakes:
		if (l["pos"] as Vector2).distance_to(p) < radius:
			l["revealed"] = true
	for m in landmarks:
		if (m["pos"] as Vector2).distance_to(p) < radius:
			m["revealed"] = true
	changed.emit()


## The miller's map from the windmill: both roads from J1 to Last Fuel and
## what is along them.
func reveal_valley() -> void:
	_reveal_road("valley_road")
	_reveal_road("ridge_track")
	for id in ["dock", "billboard", "barn", "lookout", "wreck", "gas_station"]:
		_reveal_landmark(id)
	for l in lakes:
		l["revealed"] = true
	changed.emit()


func _reveal_road(road_name: String) -> void:
	for r in roads:
		if r["name"] == road_name:
			(r["chunks"] as Array).fill(true)


func _reveal_landmark(id: String) -> void:
	for m in landmarks:
		if m["id"] == id:
			m["revealed"] = true


func is_revealed(id: String) -> bool:
	for m in landmarks:
		if m["id"] == id:
			return m["revealed"]
	return false


## Has anybody really been there (not only read about it or seen it from afar)?
func visited(m: Dictionary) -> bool:
	if m["id"] == "homestead" or m["id"] == "p2_home":
		return true
	var c := Vector2i((((m["pos"] as Vector2) - BOUNDS.position) / BEEN_M).floor())
	for y in range(-VISIT_SQ, VISIT_SQ + 1):
		for x in range(-VISIT_SQ, VISIT_SQ + 1):
			if been.has(c.x + x + (c.y + y) * BEEN_N):
				return true
	return false


## The landmark the story is sending the players to now, "" when it is none of them.
func goal_id() -> String:
	var st := get_tree().get_first_node_in_group("story") as Story if is_inside_tree() else null
	if st == null or st.objectives.is_empty():
		return ""
	return GOALS.get(String(st.current().get("id", "")), "")


func revealed_fraction() -> float:
	var total := 0
	var seen := 0
	for r in roads:
		for c in r["chunks"]:
			total += 1
			seen += 1 if c else 0
	return float(seen) / maxf(1.0, total)


# --- the cloud -----------------------------------------------------------------

## The cloud's cut-outs as a small texture. Only what is new since the last call is cut.
func cloud() -> ImageTexture:
	var n := _opened.size()
	if _open.is_empty():
		_open.resize(CLOUD_N * CLOUD_N)
	for k in been:
		if not _opened.has(k):
			_opened[k] = true
			_cut(BOUNDS.position + (Vector2(int(k) % BEEN_N, int(k) / BEEN_N) + Vector2(0.5, 0.5)) * BEEN_M, BEEN_OPEN_M)
	for i in roads.size():
		_cut_line("r%d_" % i, roads[i]["pts"], roads[i]["chunks"], 40.0)
	_cut_line("w", river_pts, river_chunks, 40.0)
	for i in lakes.size():
		if lakes[i]["revealed"] and not _opened.has("l%d" % i):
			_opened["l%d" % i] = true
			_cut(lakes[i]["pos"], float(lakes[i]["r"]) + 30.0)
	for m in landmarks:
		if m["revealed"] and not _opened.has(m["id"]):
			_opened[m["id"]] = true
			_cut(m["pos"], 70.0)
	if _cloud_tex == null or _opened.size() != n:
		var img := Image.create_from_data(CLOUD_N, CLOUD_N, false, Image.FORMAT_L8, _open)
		if _cloud_tex == null:
			_cloud_tex = ImageTexture.create_from_image(img)
		else:
			_cloud_tex.update(img)
	return _cloud_tex


## 0 = under the cloud, 1 = clear.
func clear_at(p: Vector2) -> float:
	cloud()
	var c := Vector2i(((p - BOUNDS.position) / BOUNDS.size * CLOUD_N).floor()).clampi(0, CLOUD_N - 1)
	return _open[c.y * CLOUD_N + c.x] / 255.0


func _cut_line(key: String, pts: PackedVector2Array, chunks: Array, r: float) -> void:
	for c in chunks.size():
		if chunks[c] and not _opened.has(key + str(c)):
			_opened[key + str(c)] = true
			for i in range(c * ROAD_CHUNK, mini((c + 1) * ROAD_CHUNK, pts.size()), 4):
				_cut(pts[i], r)


## Clear out to r metres, then closing softly over the next 60.
func _cut(at: Vector2, r: float) -> void:
	var m := BOUNDS.size.x / CLOUD_N
	var c := (at - BOUNDS.position) / m
	var far := (r + 60.0) / m
	for y in range(maxi(0, floori(c.y - far)), mini(CLOUD_N, ceili(c.y + far))):
		for x in range(maxi(0, floori(c.x - far)), mini(CLOUD_N, ceili(c.x + far))):
			var d := Vector2(x + 0.5, y + 0.5).distance_to(c) * m
			var v := int(255.0 * (1.0 - smoothstep(r, r + 60.0, d)))
			if v > _open[y * CLOUD_N + x]:
				_open[y * CLOUD_N + x] = v


# --- stamps --------------------------------------------------------------------

func add_stamp(type: String, world_xz: Vector2) -> void:
	# one pin: putting it somewhere new moves it
	stamps.clear()
	stamps.append({"type": type, "pos": world_xz})
	changed.emit()


func find_napin() -> void:
	napin = true
	changed.emit()


## F1 back to the windmill or before: the napin is in its chest again.
func lose_napin() -> void:
	napin = false
	stamps.clear()
	changed.emit()


## "P2 has the map" / "The map is on the desk at P2's" for player `i`.
func who_has_it(i: int) -> String:
	# -2: fallen on the watchtower keeper's pile (#7 L5); -1 only is the desk at P2's (review #9)
	if holder == -2 and not Plant.on("map_text_desk"):
		return CoastWatch.MAP_AT_PILE
	if holder < 0:
		return "The map is on the desk upstairs at P2's house."
	if Plant.on("keys_kb_only"):
		return "P%d has the map. Go and take it off them (E)." % (holder + 1)
	return "P%d has the map. Go and take it off them (E / X)." % (holder + 1)


## Remove the stamp nearest to a point, if one is within `radius` metres.
func remove_stamp_near(world_xz: Vector2, radius: float) -> bool:
	var best := -1
	var best_d := radius
	for i in stamps.size():
		var d := (stamps[i]["pos"] as Vector2).distance_to(world_xz)
		if d < best_d:
			best_d = d
			best = i
	if best < 0:
		return false
	stamps.remove_at(best)
	changed.emit()
	return true


# --- save support ----------------------------------------------------------------

func to_dict() -> Dictionary:
	var rd := {}
	for r in roads:
		rd[r["name"]] = (r["chunks"] as Array).duplicate()
	var lm := {}
	for m in landmarks:
		lm[m["id"]] = m["revealed"]
	var lk := []
	for l in lakes:
		lk.append(l["revealed"])
	var st := []
	for s in stamps:
		st.append({"type": s["type"], "x": (s["pos"] as Vector2).x, "z": (s["pos"] as Vector2).y})
	return {"roads": rd, "river": river_chunks.duplicate(), "lakes": lk, "landmarks": lm, "stamps": st,
		"holder": holder, "napin": napin, "been": been.keys()}


func from_dict(d: Dictionary) -> void:
	# A save from before a road was re-laid has a different number of pieces
	# for it; that road then starts undiscovered rather than half-drawn wrong.
	for r in roads:
		var saved: Array = d.get("roads", {}).get(r["name"], [])
		if saved.size() == (r["chunks"] as Array).size():
			r["chunks"] = saved.duplicate()
	var river: Array = d.get("river", [])
	if river.size() == river_chunks.size():
		river_chunks = river.duplicate()
	var lk: Array = d.get("lakes", [])
	for i in mini(lk.size(), lakes.size()):
		lakes[i]["revealed"] = lk[i]
	for m in landmarks:
		m["revealed"] = d.get("landmarks", {}).get(m["id"], m["revealed"]) or m["id"] == "p2_home"
	been.clear()                  # an older save has none: the known roads and places are clear all the same
	for k in d.get("been", []):
		been[int(k)] = true
	_open.clear()
	_opened.clear()
	stamps.clear()
	# saves from before the one pin had stamps of five kinds: none kept
	holder = int(d.get("holder", 1))
	napin = bool(d.get("napin", false))
	for s in d.get("stamps", []):
		if napin and s["type"] == "napin":
			stamps = [{"type": "napin", "pos": Vector2(float(s["x"]), float(s["z"]))}]
	changed.emit()
