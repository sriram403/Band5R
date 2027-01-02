extends RefCounted

func run(pt: PlayTest) -> void:
	pt.check(pt.boot.gym == "toy_toll", "the small map is up")
