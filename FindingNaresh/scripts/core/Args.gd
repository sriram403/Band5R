class_name Args
extends RefCounted

## What this game was started with (the part after `--`). Asked here and never of the OS: a test game that runs one test
## after another (dev/TestQueue.gd) gives each test its own.

static var given := PackedStringArray()      ## the test's own; empty = the game's real ones


static func user() -> PackedStringArray:
	return given if not given.is_empty() else OS.get_cmdline_user_args()
