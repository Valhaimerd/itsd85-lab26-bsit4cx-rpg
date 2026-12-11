extends RefCounted

static func color(msec: int) -> Color:
	if msec <= 0:
		return Color("b3aaa2")
	if msec < 100:
		return Color("7fdf83")
	if msec < 200:
		return Color("f4cf65")
	return Color("ff7874")

static func text(msec: int) -> String:
	return "%d ms" % msec if msec > 0 else "–"
