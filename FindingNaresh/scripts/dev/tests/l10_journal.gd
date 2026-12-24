extends RefCounted
## The travel journal as an open book: roses and entries, the question before a rose is spent, Naresh's notes two to
## a spread, in every split of the screen, on keys and on a pad (List 10).

const NOTES := [
	"Van's too hot to go on. There's a water works past the bend, we can fill up there.",
	"LOCKED. Key's up the water tower, on the walkway round the top. Mind the third rung, it moves when you do.",
	"One push every time the handle comes back up. Keep the needle in the GREEN. Water to the BLUE tank. Whoever's at the valves has to shout, you can't hear a thing over that pump. We got it wrong twice and had to let the whole lot out again. Third time we counted out loud together and it went like a song.",
	"The dog here is all noise. Give him a minute.",
	"If the arms of the windmill are stuck, it's the lever at the bottom, not the top. I climbed all the way up to find that out. Nice view though, you can see the road we came on.",
	"Left you the good torch. Batteries are in the tin by the door. Don't sit in the dark for my sake.",
]


func run(pt: PlayTest) -> void:
	await pt.fresh_hands()
	await pt.reset_camper(60)
	var boot := pt.boot
	var st: Story = boot.story
	var p := pt.p1()
	var q := pt.p2()
	pt.camper().set_parking_brake(true)
	pt._ts_set(1.0)
	boot._on_joy_changed(0, true)
	await pt.seat_p1_driver()
	q.enter_seat(pt.camper(), pt.camper().seat_nodes["passenger"], "passenger")
	for i in SaveGame.SLOTS:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SaveGame.path(i)))
	st.notes.clear()
	st.fragments = 1
	st.roses_spent = 0
	await pt.wait(1.0)
	var jp := _panel(pt, 0)
	var jq := _panel(pt, 1)
	boot._set_layout(Boot.Layout.SIDE_BY_SIDE)

	# nothing yet: no rose, no entries, no notes
	await pt.tap(KEY_J)
	await pt.pad_tap(JOY_BUTTON_RIGHT_SHOULDER)
	await pt.wait(0.3)
	pt.check(p.journal_open and jp.visible, "J opens the book")
	pt.check(q.journal_open and jq.visible, "RB opens the other player's book")
	await pt.tap(KEY_ENTER)
	await pt.wait(0.2)
	pt.check(not p.journal_confirm and jp._text.text.contains("no Memory Rose"), "without a rose it says so and asks nothing")
	await pt.shot("l10_journal_empty")
	await pt.tap(KEY_D)
	await pt.pad_tap(JOY_BUTTON_DPAD_LEFT)
	await pt.wait(0.2)
	pt.check(p.journal_page == 1 and q.journal_page == 1 and jp._shown().is_empty(), "both turn to the notes: none yet")
	await pt.shot("l10_journal_notes0")
	await pt.tap(KEY_J)
	await pt.pad_tap(JOY_BUTTON_RIGHT_SHOULDER)

	# one rose, two entries of three
	_slot(0, "Pump House Road", "Get coolant for the van from the water works", "2026-12-21 14:02:10")
	_slot(2, "The old ferry landing at Bessi's harbour", "Find out who left the lamp burning at the end of the pier", "2026-12-24 09:41:00")
	st.fragments = 5
	await pt.wait(0.2)
	await pt.tap(KEY_J)
	await pt.pad_tap(JOY_BUTTON_RIGHT_SHOULDER)
	await pt.wait(0.3)
	pt.check(jp._text.text.contains("Pump House Road") and jp._text.text.contains("2 Empty"), "the entries: a place, and an empty one")
	await pt.pad_tap(JOY_BUTTON_A)
	await pt.tap(KEY_S)
	await pt.wait(0.2)
	pt.check(p.journal_sel == 1 and not p.journal_confirm, "S chooses the next entry")
	pt.check(q.journal_confirm and jq._text.text.contains("uses 1 of your 1"), "the pad's A asks first and says the cost")
	await pt.shot("l10_journal_split")
	boot._set_layout(Boot.Layout.STACKED)
	await pt.wait(0.3)
	_fits(pt, jp, "stacked")
	await pt.shot("l10_journal_stacked")

	# full, and the notes
	_slot(1, "Windmill hill", "Free the arms of the windmill", "2026-12-23 22:15:00")
	for i in NOTES.size():
		st.add_note("l10_%d" % i, NOTES[i])
	await pt.tap(KEY_J)
	await pt.tap(KEY_J)
	await pt.tap(KEY_ENTER)
	await pt.pad_tap(JOY_BUTTON_DPAD_LEFT)
	boot._set_layout(Boot.Layout.SOLO)
	await pt.wait(0.3)
	_fits(pt, jp, "solo")
	await pt.shot("l10_journal_solo_confirm")
	await pt.tap(KEY_D)
	await pt.wait(0.2)
	pt.check(jp._text.text.contains(NOTES[5]) and not jp._text.text.contains(NOTES[3]), "the notes open at the newest two")
	await pt.tap(KEY_S)
	pt.check(jp.leaf == 2, "S stops at the last page (%d)" % jp.leaf)
	await pt.tap(KEY_W)
	await pt.wait(0.2)
	pt.check(jp._text.text.contains(NOTES[2]) and jp._text.text.contains(NOTES[3]), "W leafs back two notes")
	await pt.shot("l10_journal_solo_notes")
	await pt.pad_tap(JOY_BUTTON_DPAD_UP)
	await pt.wait(0.2)
	pt.check(jq.leaf == 1 and p.journal_sel == 1, "the pad leafs its own book")
	boot._set_layout(Boot.Layout.SIDE_BY_SIDE)
	await pt.wait(0.3)
	_fits(pt, jp, "side by side")
	await pt.shot("l10_journal_split_notes")
	boot._set_layout(Boot.Layout.STACKED)
	await pt.wait(0.3)
	await pt.shot("l10_journal_stacked_notes")
	# every note that hangs in the world fits its page whole
	var worst := 0.0
	var which := ""
	var hung := pt.get_tree().get_nodes_in_group("naresh_note")
	for n: NareshNote in hung:
		var h := jp._para_h(n.text, 19)
		if h > worst:
			worst = h
			which = n.note_id
	var room := jp._h - JournalPanel.FOOT - 46.0 - JournalPanel.EDGE - 80.0
	pt.check(hung.size() > 5 and worst <= room, "all %d notes fit a page: the longest, %s, is %.0f of %.0f" % [hung.size(), which, worst, room])
	await pt.tap(KEY_J)
	pt.check(not p.journal_open and q.journal_open, "J closes only this player's book")


func _fits(pt: PlayTest, j: JournalPanel, how: String) -> void:
	pt.check(JournalPanel.W * j._k <= j.size.x and j._h * j._k <= j.size.y and 19.0 * j._k >= 15.9,
		"%s: the book fits %s, smallest text %.1f px" % [how, j.size, 19.0 * j._k])


func _panel(pt: PlayTest, i: int) -> JournalPanel:
	return pt.boot.huds[i].find_children("*", "JournalPanel", true, false)[0]


func _slot(i: int, place: String, objective: String, at: String) -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(SaveGame.DIR))
	var f := FileAccess.open(SaveGame.path(i), FileAccess.WRITE)
	f.store_string(JSON.stringify({"meta": {"place": place, "objective": objective, "saved_at": at}}))
	f.close()
