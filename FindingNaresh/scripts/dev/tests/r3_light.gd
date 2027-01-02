extends RefCounted

func run(pt: PlayTest) -> void:
	pt.check(pt.boot.gym == "toy_light", "the small map is up")
