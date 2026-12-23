extends SceneTree

# No Steam account needed. Exercise the actual disconnect and Steam callback paths.
class LobbyProbe extends Boot:
	var joins := []
	func enter_lobby() -> void:
		menu = "lobby"
	func _start_online(mode: String) -> void:
		joins.append(mode)

func _initialize() -> void:
	var b := LobbyProbe.new()
	var net := NetCoop.new()
	net.boot = b
	net.is_host = true
	b.players.assign([PlayerRig.new(), PlayerRig.new()])
	b.devices.assign([null, null])
	net._setup_devices()
	net.rx_input([{"q": 600, "th": 1.0, "pc": {"use": 4}}, {"q": 601, "th": 1.0}])
	net.remote.poll()
	net._van_q = net.remote.applied_q
	net._on_peer_gone(2)
	var fresh := net.remote.queued() == 0 and net.remote.throttle() == 0 and net._van_q == 0
	net.rx_input([{"q": 1, "pc": {"use": 1}}])
	net.remote.poll()
	fresh = fresh and b.players[1].dev == net.remote and b.devices[1] == net.remote
	fresh = fresh and net.remote.applied_q == 1 and net.remote.just_pressed("use")
	print("rejoin: ", "PASS" if fresh else "FAIL")
	SteamLink.boot_ref = weakref(b)
	for page in ["", "pause", "menu_confirm", "lobby", "loading", "title"]:
		b.menu = page
		SteamLink._on_join_requested(42, 7)
	var safe := b.joins.is_empty()
	for page in ["online", "steam_friends"]:
		b.menu = page
		SteamLink._on_join_requested(42, 7)
	safe = safe and b.joins == ["steamjoin=42", "steamjoin=42"]
	print("invite: ", "PASS" if safe else "FAIL")
	for p in b.players:
		p.free()
	net.free()
	b.free()
	quit(0 if fresh and safe else 1)
