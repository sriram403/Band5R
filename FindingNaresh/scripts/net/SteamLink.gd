class_name SteamLink
extends RefCounted

## Steam for online co-op (2026-12-19): the GodotSteam add-on (addons/godotsteam, GDExtension 4.24, MIT) with Valve's
## free test app Spacewar (480). Steam finds the other PC and carries the game's messages through its own servers, so
## no addresses, router settings or open ports (works behind Jio's shared addresses). Needs the Steam client running
## and signed in on both PCs, two different accounts that are friends.
##
## Everything goes through Engine.get_singleton("Steam") by name, never the `Steam` identifier: a copy of the project
## without the add-on registered (a fresh clone before its first import, a test copy) still parses and runs; Steam is
## then just "not available".
##
## Steam starts when the Play online menu opens (not at game start): only then does Steam show you as "playing
## Spacewar", and only then can a friend's "Join game" from the Steam friends list reach this game.

const APP_ID := 480                 ## Spacewar, Valve's free test app
const LOBBY_FRIENDS_ONLY := 1       ## Steam.LOBBY_TYPE_FRIENDS_ONLY
const FRIEND_FLAG_IMMEDIATE := 4    ## Steam's "regular friends"
const RESULT_OK := 1                ## Steam.Result OK (lobby_created)
const ENTER_SUCCESS := 1            ## Steam.CHAT_ROOM_ENTER_RESPONSE_SUCCESS (lobby_joined)

static var ok := false
static var why := "Steam has not been started"
static var boot_ref: WeakRef        ## the current Boot (a friend's "Join game" starts the online game there)
static var _hooked := false


static func steam() -> Object:
	return Engine.get_singleton("Steam") if Engine.has_singleton("Steam") else null


## Connect to the Steam client (again, if it wasn't running before). True when Steam is ready.
static func start() -> bool:
	if ok:
		return true
	var st := steam()
	if st == null:
		why = "the Steam add-on is missing (run an import once)"
		return false
	var r: Dictionary = st.call("steamInitEx", APP_ID, true)     # true: the add-on runs Steam's callbacks every frame
	var status := int(r.get("status", 1))
	ok = status == 0
	match status:
		0: why = ""
		2: why = "Steam isn't running. Open Steam, sign in, then try again"
		3: why = "Steam needs an update"
		_: why = "Steam: %s" % str(r.get("verbal", "could not start"))
	if ok and not _hooked:
		_hooked = true
		st.connect("join_requested", SteamLink._on_join_requested)
	print("[steam] %s" % ("ready, signed in as %s" % my_name() if ok else why))
	return ok


static func my_name() -> String:
	return str(steam().call("getPersonaName")) if ok else ""


static func name_of(steam_id: int) -> String:
	return str(steam().call("getFriendPersonaName", steam_id)) if ok else "?"


## Friends who are hosting this game right now: [[name, lobby id], ...].
static func friends_hosting() -> Array:
	var out := []
	if not ok:
		return out
	var st := steam()
	var n := int(st.call("getFriendCount", FRIEND_FLAG_IMMEDIATE))
	for i in n:
		var id := int(st.call("getFriendByIndex", i, FRIEND_FLAG_IMMEDIATE))
		var game: Dictionary = st.call("getFriendGamePlayed", id)
		if int(game.get("id", 0)) == APP_ID and int(game.get("lobby", 0)) != 0:
			out.append([name_of(id), int(game["lobby"])])
	return out


## Every Steam friend, to invite: [[name, steam id, status], ...]; status "in the game", "online" or "offline", in
## that order. Offline friends are listed too (greyed): the invite waits in their Steam chat.
static func friends_to_invite() -> Array:
	var groups := {"in the game": [], "online": [], "offline": []}
	if not ok:
		return []
	var st := steam()
	var n := int(st.call("getFriendCount", FRIEND_FLAG_IMMEDIATE))
	for i in n:
		var id := int(st.call("getFriendByIndex", i, FRIEND_FLAG_IMMEDIATE))
		var game: Dictionary = st.call("getFriendGamePlayed", id)
		var status := "offline"
		if int(game.get("id", 0)) == APP_ID:
			status = "in the game"
		elif int(st.call("getFriendPersonaState", id)) != 0:
			status = "online"
		groups[status].append([name_of(id), id, status])
	return groups["in the game"] + groups["online"] + groups["offline"]


## A friend picked "Join game" on us in the Steam friends list (or accepted our invite in Steam): join their lobby.
static func _on_join_requested(lobby_id: int, _friend_id: int) -> void:
	print("[steam] join requested: lobby %d" % lobby_id)
	var b := boot_ref.get_ref() as Boot if boot_ref != null else null
	# Steam stays connected after backing out. Never replace an active game.
	if b != null and (b.menu in ["online", "steam_friends"] or Plant.on("invite_interrupt")):
		b._start_online("steamjoin=%d" % lobby_id)
