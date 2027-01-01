extends RefCounted
## Local graphics only. The terrain seed, clocks and contact tests never read
## this file. A zero override follows the selected preset across changes.
const TITLES = ["流畅", "均衡", "高清", "极致"]
const SCALES = [73, 88, 100, 100]
const LIMITS = [30, 30, 60, 60]
const SAMPLES = [1, 1, 2, 4]
const CHOICES = {
	"scene_scale": [0, 60, 75, 90, 100],
	"frame_cap": [0, 30, 45, 60, 90],
	"samples": [0, 1, 2, 4]
}
const MSAA = {1:Viewport.MSAA_DISABLED, 2:Viewport.MSAA_2X, 4:Viewport.MSAA_4X}
static var _applied: int = 2

static func applied_low() -> bool:
	return _applied<2

# Preserve legacy saves, and tests that change only prefs.low at runtime.
static func _compatible(grade: Variant, low: bool) -> int:
	if grade is int and grade>=0 and grade<TITLES.size() and low==(grade<2):
		return grade
	return 0 if low else 2

static func level(book) -> int:
	return _compatible(book.prefs.get("quality"), book.prefs.low)

static func level_from_low(low: bool) -> int:
	return _compatible(_applied, low)

static func restore(prefs: Dictionary) -> void:
	prefs.quality = _compatible(prefs.get("quality"), prefs.low)
	for key in CHOICES:
		if not prefs.get(key) is int or not CHOICES[key].has(prefs[key]):
			prefs[key] = 0

static func select(prefs: Dictionary, key: String, value: int) -> bool:
	if key=="quality" and value>=0 and value<TITLES.size():
		prefs.quality = value
		prefs.low = value<2
	elif key=="follow":
		for opt in CHOICES: prefs[opt] = 0
	elif CHOICES.has(key) and CHOICES[key].has(value):
		prefs[key] = value
	else:
		return false
	return true

static func apply(book, viewport: Viewport) -> void:
	_applied = level(book)
	var prefs: Dictionary = book.prefs
	var cap: int = prefs.get("frame_cap", 0)
	var scale: int = prefs.get("scene_scale", 0)
	var samples: int = prefs.get("samples", 0)
	Engine.max_fps = cap if cap else LIMITS[_applied]
	viewport.msaa_3d = MSAA[samples if samples else SAMPLES[_applied]]
	viewport.scaling_3d_scale = (scale if scale else SCALES[_applied])/100.0
