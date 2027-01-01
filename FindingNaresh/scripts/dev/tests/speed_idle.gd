extends RefCounted
## Ten quiet seconds at the start, by the PC's clock: how long one tick takes (with the profiler on: which function takes it).


func run(pt: PlayTest) -> void:
	await pt.wait(1.0)
	var t := Time.get_ticks_usec()
	for k in (4000 if OS.get_cmdline_args().has("--profiling") else 600):
		await pt.get_tree().physics_frame
	pt.log_line("SPEED idle: %.2f ms a tick" % ((Time.get_ticks_usec() - t) / 600000.0))
	pt.check(true, "measured")
