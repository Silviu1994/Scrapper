extends RefCounted

# The kitchen's wall clock and paper calendar. Local +Z is the front.
const Cabin := preload("res://scripts/factory/cabin.gd")
const Furniture := preload("res://scripts/salvage/home_furniture_art.gd")
const PAPER := "eee6cf"
const INK := "3b342c"
const RED := "b3362b"
# Days are crossed off up to the evacuation. The birthday is four days later.
const EVACUATED := 14
const BIRTHDAY := EVACUATED + 4
const DAYS := 31
const CELL := Vector2(0.046, 0.05)
const FIRST_ROW := 0.055

static func build(root: Node3D, spec: Dictionary) -> void:
	if spec.title == "Calendar":
		_calendar(root, spec.size)
	else:
		_clock(root, spec.size)

# A wooden rim, a cream face and hands that stopped at ten past ten.
static func _clock(root: Node3D, size: Vector3) -> void:
	var radius := size.x * 0.5
	var front := size.z * 0.5
	var flat := Vector3(90, 0, 0)
	Geo.drum(root, radius, size.z - 0.012, Vector3(0, 0, -0.006), "6e4529", flat, 24)
	Geo.drum(root, radius - 0.028, 0.004, Vector3(0, 0, front - 0.01), PAPER, flat, 24)
	for hour in 12:
		var long := 0.03 if hour % 3 == 0 else 0.016
		var out := Vector3.UP.rotated(Vector3.BACK, -hour * TAU / 12)
		Geo.box(root, Vector3(0.008, long, 0.002), out * (radius - 0.04 - long * 0.5) + Vector3(0, 0, front - 0.007),
				INK, false, Vector3(0, 0, -hour * 30))
	for hand: Array in [[-60.0, 0.075, 0.014, -0.004], [60.0, 0.11, 0.009, -0.001]]:
		var out := Vector3.UP.rotated(Vector3.BACK, deg_to_rad(-hand[0]))
		Geo.box(root, Vector3(hand[2], hand[1], 0.002), out * hand[1] * 0.45 + Vector3(0, 0, front + hand[3]),
				INK, false, Vector3(0, 0, -hand[0]))
	Geo.drum(root, 0.012, 0.01, Vector3(0, 0, front - 0.002), RED, flat, 10)

# One month on a nail.
static func _calendar(root: Node3D, size: Vector3) -> void:
	var half := size * 0.5
	var page := Geo.group(root, Vector3.ZERO, "Page")
	var face := -half.z + 0.008
	Geo.box(page, Vector3(size.x, size.y - 0.02, 0.006), Vector3(0, -0.01, -half.z + 0.003), PAPER)
	Geo.box(page, Vector3(size.x, 0.014, 0.012), Vector3(0, half.y - 0.027, -half.z + 0.006), Geo.STEEL)
	Geo.drum(page, 0.008, 0.014, Vector3(0, half.y - 0.008, -half.z + 0.007), Geo.DARK, Vector3(90, 0, 0), 8)
	# A picture of the sun over a ridge above the month.
	Geo.box(page, Vector3(size.x - 0.03, 0.13, 0.002), Vector3(0, half.y - 0.11, face - 0.001), "557e95")
	Geo.drum(page, 0.028, 0.002, Vector3(0.07, half.y - 0.09, face), "e79956", Vector3(90, 0, 0), 16)
	Geo.box(page, Vector3(size.x - 0.03, 0.045, 0.002), Vector3(0, half.y - 0.152, face + 0.001), "9a513c")
	for day in range(1, DAYS + 1):
		var at := day_position(day, size)
		_print(page, str(day), at + Vector3(0, 0, 0.001), 0.026, INK)
		if day <= EVACUATED:
			for turn: int in [-45, 45]:
				Geo.box(page, Vector3(0.042, 0.0035, 0.001), at, "7a6f62", false, Vector3(0, 0, turn))
	var circle := Geo.group(page, day_position(BIRTHDAY, size) + Vector3(0, 0, 0.002), "Birthday")
	for i in 16:
		var angle := i * TAU / 16
		Geo.box(circle, Vector3(0.015, 0.006, 0.001), Vector3(cos(angle) * 0.028, sin(angle) * 0.027, 0), RED,
				false, Vector3(0, 0, rad_to_deg(angle) + 90))
	_print(page, "birthday!", Vector3(0, -half.y + 0.035, face + 0.001), 0.04, RED)
	Geo.batch_static(page)

static func day_position(day: int, size: Vector3) -> Vector3:
	@warning_ignore("integer_division")
	var cell := Vector2((day - 1) % 7, (day - 1) / 7)
	return Vector3((cell.x - 3) * CELL.x, FIRST_ROW - cell.y * CELL.y, -size.z * 0.5 + 0.008)

# Lit like the paper, and not drawn from across the house.
static func _print(parent: Node3D, caption: String, at: Vector3, height: float, color: String) -> void:
	var text := Geo.label(parent, caption, at, height, color)
	text.shaded = true
	text.double_sided = false
	text.visibility_range_end = 7.0
