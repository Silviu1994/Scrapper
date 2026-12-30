extends RefCounted

# Worn corrugated steel of the old mine: Sol cream gone brown with rust and dust, one orange band
# high up, dark steel edges. Deeper ribs and no trim, so that it never reads as a family's house.
const CREAM := ["b59c70", "a89270", "bca67e"]
const ORANGE := "c25b1f"
const DARK := "343d42"
const INSIDE := "6a6d68"
const DUST := "8f714f"
const OLD := "7d5136"
const RIB_PITCH := 0.22

static func build(root: Node3D, spec: Dictionary) -> void:
	match spec.kind:
		"wall":
			if spec.has("opening"):
				_window(root, spec)
			else:
				_sheet(root, spec)
		"door":
			_door(root, spec)
		"roof":
			_roof(root, spec)

static func _paint(spec: Dictionary) -> String:
	return Geo.rust(CREAM[int(spec.get("sheet", spec.get("index", 0))) % CREAM.size()])

# Ribs run between `low` and `high`, short of the bolts at both ends.
static func _ribs(root: Node3D, spec: Dictionary, low: float, high: float, hole := 0.0) -> void:
	var size: Vector3 = spec.size
	var face := size.z * 0.5
	var count := maxi(1, floori((size.x - 0.1) / RIB_PITCH))
	for i in count:
		var x := ((i + 0.5) / count - 0.5) * (size.x - 0.1)
		if hole > 0 and absf(x) < hole:
			continue
		# Dust from the pit lies heavy along the foot of a sheet that stands on the ground.
		var dusty := 0.5 if size.y > 2.0 and low < -1.0 else 0.0
		var split := low + dusty
		if dusty:
			Geo.box(root, Vector3(0.09, dusty, 0.035), Vector3(x, low + dusty * 0.5, face + 0.0175), Geo.rust(DUST))
		Geo.box(root, Vector3(0.09, high - split, 0.035), Vector3(x, (high + split) * 0.5, face + 0.0175), _paint(spec))
		Geo.box(root, Vector3(0.07, high - low, 0.02), Vector3(x, (high + low) * 0.5, -face - 0.01), Geo.rust(INSIDE, true))

# A dark channel at the head and the foot, a lap down each side and the corner of the box.
static func _edges(root: Node3D, spec: Dictionary) -> void:
	var size: Vector3 = spec.size
	for side: int in [-1, 1]:
		Geo.box(root, Vector3(size.x, 0.08, size.z + 0.016), Vector3(0, side * (size.y - 0.08) * 0.5, 0), Geo.rust(DARK, true))
		Geo.box(root, Vector3(0.045, size.y - 0.16, size.z + 0.05), Vector3(side * (size.x - 0.045) * 0.5, 0, 0), Geo.rust(DARK, true))
	var end: float = spec.get("ends", Vector2.ZERO).x
	if not is_zero_approx(end):
		# Past the last sheet the corner of the box is open, as deep as the frame stands proud.
		var past := BuildingModules.POST * 0.5 + size.z
		Geo.box(root, Vector3(past + 0.05, size.y + 0.002, size.z + 0.05),
				Vector3(end * (size.x + past - 0.05) * 0.5, 0, 0), Geo.rust(DARK, true))

static func _sheet(root: Node3D, spec: Dictionary) -> void:
	var size: Vector3 = spec.size
	var face := size.z * 0.5
	Geo.box(root, size, Vector3.ZERO, _paint(spec))
	Geo.box(root, Vector3(size.x, size.y, 0.004), Vector3(0, 0, -face - 0.002), Geo.rust(INSIDE, true))
	var reach := size.y * 0.5 - 0.18
	_ribs(root, spec, -reach, reach)
	if size.y > 2.0:
		# Dust from the pit, banked against the foot of every sheet.
		Geo.box(root, Vector3(size.x - 0.09, 0.42, 0.004), Vector3(0, -reach + 0.21, face + 0.003), Geo.rust(DUST))
	if size.y < 2.0:
		# The orange band runs right round the top of the hall.
		Geo.box(root, Vector3(size.x, 0.34, 0.012), Vector3(0, 0.05, face + 0.04), Geo.rust(ORANGE))
		Geo.box(root, Vector3(size.x, 0.05, 0.012), Vector3(0, -0.19, face + 0.04), Geo.rust(DARK, true))
	else:
		# Old repairs, so that no two neighbours look alike.
		match int(spec.get("sheet", 0)):
			1:
				var at := Vector3(0.3, -0.35, face + 0.044)
				Geo.box(root, Vector3(0.82, 0.6, 0.016), at, Geo.rust(OLD))
				for corner: Vector2 in [Vector2(-0.36, -0.25), Vector2(0.36, -0.25), Vector2(-0.36, 0.25), Vector2(0.36, 0.25)]:
					Geo.drum(root, 0.022, 0.012, at + Vector3(corner.x, corner.y, 0.012), DARK, Vector3(90, 0, 0), 8)
			2:
				# Two half sheets, lapped and riveted across.
				Geo.box(root, Vector3(size.x - 0.06, 0.1, 0.014), Vector3(0, 0.3, face + 0.042), Geo.rust(OLD, true))
				for i in 7:
					Geo.drum(root, 0.018, 0.012, Vector3((i - 3) * 0.29, 0.3, face + 0.052), DARK, Vector3(90, 0, 0), 8)
	_edges(root, spec)

# The same sheet with a small window, barred as at a mine.
static func _window(root: Node3D, spec: Dictionary) -> void:
	var size: Vector3 = spec.size
	var face := size.z * 0.5
	var opening: Vector2 = spec.opening
	var y: float = spec.opening_y
	for section in ModularObject.opening_sections(size, opening, y):
		Geo.box(root, section.size, section.get_center(), _paint(spec))
	var reach := size.y * 0.5 - 0.18
	# The ribs beside the hole run the whole height, the others stop above and below it.
	_ribs(root, spec, -reach, y - opening.y * 0.5 - 0.1)
	_ribs(root, spec, y + opening.y * 0.5 + 0.1, reach)
	for side: int in [-1, 1]:
		Geo.box(root, Vector3(opening.x + 0.18, 0.09, size.z + 0.09),
				Vector3(0, y + side * (opening.y + 0.09) * 0.5, 0), Geo.rust(DARK, true))
		Geo.box(root, Vector3(0.09, opening.y, size.z + 0.09),
				Vector3(side * (opening.x + 0.09) * 0.5, y, 0), Geo.rust(DARK, true))
		Geo.box(root, Vector3(0.025, opening.y, 0.025), Vector3(side * 0.12, y, 0), Geo.rust(OLD, true))
	_edges(root, spec)

# A heavy workshop door: dark steel round a ribbed leaf, hazard stripes at the foot.
static func _door(root: Node3D, spec: Dictionary) -> void:
	var size: Vector3 = spec.size
	var face := size.z * 0.5
	var hand := -1.0 if spec.get("right_hinge", false) else 1.0
	var half := size.x * 0.5
	var jamb := hand * (0.05 - half)
	var gap := 0.06
	var body := Vector3(0, gap * 0.5, 0)
	Geo.box(root, size - Vector3(0, gap, 0), body, Geo.rust(DARK, true))
	var leaf := Vector3(size.x - 0.2, size.y - gap - 0.2, size.z + 0.016)
	Geo.box(root, leaf, body, Geo.rust(CREAM[1]))
	var ribs := floori(leaf.x / RIB_PITCH)
	for i in ribs:
		var x := ((i + 0.5) / ribs - 0.5) * leaf.x
		Geo.box(root, Vector3(0.09, leaf.y - 0.02, size.z + 0.052), body + Vector3(x, 0, 0), Geo.rust(CREAM[0]))
	for height: float in [-0.55, 0.45]:
		Geo.box(root, Vector3(size.x - 0.14, 0.11, size.z + 0.064), Vector3(0, height, 0), Geo.rust(DARK, true))
	var foot := -size.y * 0.5 + 0.38
	Geo.box(root, Vector3(leaf.x, 0.46, size.z + 0.072), Vector3(0, foot, 0), Geo.rust(ORANGE))
	for i in 5:
		Geo.box(root, Vector3(0.11, 0.44, size.z + 0.08), Vector3((i - 2) * 0.32, foot, 0), Geo.rust(DARK, true),
				false, Vector3(0, 0, -35 * hand))
	Geo.box(root, Vector3(0.095, size.y - gap, size.z + 0.084), body + Vector3(jamb, 0, 0), Geo.STEEL)
	for hinge: Vector2 in spec.points:
		Geo.box(root, Vector3(0.46, 0.24, 0.025), Vector3(hinge.x - hand * 0.05, hinge.y, face + 0.03), Geo.rust(DARK, true))
		# The knuckle sits on the edge of the leaf, against the door post.
		Geo.drum(root, 0.045, 0.32, Vector3(-hand * half, hinge.y, face + 0.05), DARK)
	for side: int in [-1, 1]:
		var handle := Vector3(hand * (half - 0.2), -0.25, side * (face + 0.075))
		Geo.box(root, Vector3(0.05, 0.42, 0.04), handle, Geo.STEEL)
		for end: float in [-0.19, 0.19]:
			Geo.box(root, Vector3(0.05, 0.04, 0.07), handle + Vector3(0, end, -side * 0.035), Geo.STEEL)

# Local +Z looks at the sky. A sheet at the edge carries its own length of eave.
static func _roof(root: Node3D, spec: Dictionary) -> void:
	var size: Vector3 = spec.size
	var face := size.z * 0.5
	var lane := int(spec.index) % CREAM.size()
	Geo.box(root, size, Vector3.ZERO, Geo.rust(CREAM[lane]))
	Geo.box(root, Vector3(size.x, size.y, 0.004), Vector3(0, 0, -face - 0.002), Geo.rust(INSIDE, true))
	for i in 4:
		Geo.box(root, Vector3(0.09, size.y - 0.1, 0.04), Vector3((i - 1.5) * 0.4, 0, face + 0.01), Geo.rust(CREAM[(lane + 1) % CREAM.size()]))
	for side: int in [-1, 1]:
		Geo.box(root, Vector3(size.x, 0.08, 0.012), Vector3(0, side * (size.y - 0.08) * 0.5, face), Geo.rust(DARK, true))
		Geo.box(root, Vector3(0.035, size.y, 0.03), Vector3(side * (size.x - 0.035) * 0.5, 0, face), Geo.rust(DARK, true))
		# Stiffeners under it, seen from inside the hall.
		Geo.box(root, Vector3(size.x - 0.1, 0.07, 0.03), Vector3(0, side * 0.5, -face - 0.015), Geo.rust(DARK, true))
	_roof_wear(root, spec, lane)
	var ends: Vector2 = spec.get("ends", Vector2.ZERO)
	var eave := 0.24
	# The orange edge stands this much higher than the roof's underside, clear of the bolts below it.
	var lip := -face + 0.045
	if not is_zero_approx(ends.x):
		var x := ends.x * (size.x + eave) * 0.5
		Geo.box(root, Vector3(eave, size.y, 0.03), Vector3(x, 0, -face + 0.015), Geo.rust(DARK, true))
		# At a corner it runs on to meet the edge along the other wall.
		var past := eave + 0.015
		var low := -size.y * 0.5 - (past if ends.y < 0 else 0.0)
		var high := size.y * 0.5 + (past if ends.y > 0 else 0.0)
		Geo.box(root, Vector3(0.03, high - low, 0.15), Vector3(ends.x * (size.x * 0.5 + eave), (low + high) * 0.5, lip), Geo.rust(ORANGE))
	if not is_zero_approx(ends.y):
		var from := -size.x * 0.5 - (eave if ends.x < 0 else 0.0)
		var to := size.x * 0.5 + (eave if ends.x > 0 else 0.0)
		var middle := (from + to) * 0.5
		Geo.box(root, Vector3(to - from, eave, 0.03), Vector3(middle, ends.y * (size.y + eave) * 0.5, -face + 0.015), Geo.rust(DARK, true))
		Geo.box(root, Vector3(to - from, 0.03, 0.15), Vector3(middle, ends.y * (size.y * 0.5 + eave), lip), Geo.rust(ORANGE))

# Dust, patches and laps on top, so that no two sheets down a column look alike.
static func _roof_wear(root: Node3D, spec: Dictionary, lane: int) -> void:
	var size: Vector3 = spec.size
	var top := size.z * 0.5 + 0.034 # Over the ribs.
	var row := String(spec.key).get_slice("_", 2).to_int()
	var hand := -1.0 if int(spec.index) % 2 else 1.0
	var rivets: Array[Vector2] = []
	match (int(spec.index) + row * 3) % 4:
		0:
			# Dust drifted against the ribs.
			for patch in 2:
				var at := Vector2(-0.4 + 0.8 * patch, 0.8 - 1.3 * ((lane + patch) % 3) * 0.6)
				Geo.box(root, Vector3(0.28, 0.55 + 0.2 * lane, 0.004), Vector3(at.x, at.y, top - 0.032), Geo.rust(DUST))
		1:
			var at := Vector2(0.35 * hand, -0.5 + 0.3 * lane)
			Geo.box(root, Vector3(0.82, 0.6, 0.012), Vector3(at.x, at.y, top), Geo.rust(OLD))
			for x: float in [-0.36, 0.36]:
				for y: float in [-0.25, 0.25]:
					rivets.append(at + Vector2(x, y))
		2:
			# Two half sheets, lapped and riveted across.
			var y := 0.45 * hand
			Geo.box(root, Vector3(size.x - 0.1, 0.1, 0.012), Vector3(0, y, top), Geo.rust(OLD, true))
			for i in 7:
				rivets.append(Vector2((i - 3) * 0.27, y))
		3:
			Geo.box(root, Vector3(1.5, 0.34, 0.004), Vector3(0.1 * hand, -0.9 * hand, top), Geo.rust(DUST))
			Geo.box(root, Vector3(0.4, 0.3, 0.012), Vector3(-0.5 * hand, 0.7 * hand, top), Geo.rust(OLD))
	for rivet: Vector2 in rivets:
		Geo.drum(root, 0.02, 0.012, Vector3(rivet.x, rivet.y, top + 0.01), DARK, Vector3(90, 0, 0), 8)
