extends RefCounted
## Global art setting. -1 follows the game's existing low flag.
## Read by vegetation ticks, never by the route or position generator.
static var requested: int = -1

static func set_level(level: int) -> void:
	requested = clampi(level, -1, 3)

static func get_level(low: bool) -> int:
	return requested if requested >= 0 else (0 if low else 2)
