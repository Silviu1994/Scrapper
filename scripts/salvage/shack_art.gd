extends RefCounted

const FAN := preload("res://scripts/salvage/fan_art.gd")
const INK := "203639"
const AMBER := "c46a2d"
const GLASS := "193645"
const AXIS := Vector3(90, 0, 0)

static func build(root: Node3D, spec: Dictionary) -> void:
	match spec.key:
		"front_l", "front_r":
			_wall(root, spec.size, spec.opening, spec.get("opening_y", 0.235), spec.get("paint", "49777b"))
		"window":
			_window(root, spec.size)
		"vent":
			_guard(root, spec.size)
		"fan":
			_extractor(root, spec.size)

# A folded rectangular channel. Nothing bridges the opening once the
# separate glazing or extractor has been removed.
static func _rim(root: Node3D, clear: Vector2, width: float, depth: float, center: Vector3, paint: String) -> void:
	for side: int in [-1, 1]:
		Geo.box(root, Vector3(clear.x + 2 * width, width, depth),
				center + Vector3.UP * side * (clear.y + width) * 0.5, paint)
		Geo.box(root, Vector3(width, clear.y, depth),
				center + Vector3.RIGHT * side * (clear.x + width) * 0.5, paint)

static func _wall(root: Node3D, size: Vector3, opening: Vector2, y: float, paint: String) -> void:
	var half := size.y * 0.5
	var face := size.z * 0.5
	var side_width := (size.x - opening.x) * 0.5
	var count := floori(size.x / 0.27)
	for side: int in [-1, 1]:
		var height := half - opening.y * 0.5 - y * side
		var section_y := side * (half - height * 0.5)
		Geo.box(root, Vector3(size.x, height, size.z), Vector3(0, section_y, 0), paint)
		Geo.box(root, Vector3(side_width, opening.y, size.z),
				Vector3(side * (size.x - side_width) * 0.5, y, 0), paint)
		# The ribs terminate at the folded return around the cutout.
		for i in count:
			var x := ((i + 0.5) / count - 0.5) * size.x
			if absf(x) > opening.x * 0.5 + 0.12:
				if side > 0:
					Geo.box(root, Vector3(0.054, size.y, 0.055), Vector3(x, 0, face), paint)
			else:
				Geo.box(root, Vector3(0.054, height - 0.1, 0.055),
						Vector3(x, section_y + 0.05 * side, face), paint)
		Geo.box(root, Vector3(size.x, 0.21, 0.24), Vector3(0, side * (half - 0.105), 0), Geo.STEEL)
	Geo.box(root, Vector3(size.x, 0.16, 0.24), Vector3(0, 0.47 - half, 0), Geo.PAINT)
	Geo.box(root, Vector3(size.x, 0.06, 0.24), Vector3(0, 0.32 - half, 0), Geo.ORANGE)
	_rim(root, opening, 0.116, size.z + 0.042, Vector3(0, y, 0), INK)

static func _window(root: Node3D, size: Vector3) -> void:
	var clear := Vector2(size.x, size.y) - Vector2.ONE * 0.32
	_rim(root, clear, 0.16, size.z, Vector3.ZERO, Geo.PAINT)
	_rim(root, clear - Vector2.ONE * 0.056, 0.028, 0.105, Vector3.ZERO, INK)
	Geo.box(root, Vector3(clear.x, clear.y, 0.026), Vector3.ZERO, GLASS)
	for i in 3:
		Geo.box(root, Vector3(0.042, clear.y, 0.104), Vector3((i - 1) * clear.x / 4, 0, 0), Geo.EDGE)
	Geo.box(root, Vector3(clear.x, 0.045, 0.118), Vector3(0, 0.085, 0), Geo.EDGE)
	# A taped pane and a folded drip ledge distinguish the salvaged frame.
	for side: int in [-1, 1]:
		Geo.box(root, Vector3(0.038, 0.468, 0.004), Vector3(-0.638, -0.176, 0.018 + side * 0.002),
				"cfb472", false, Vector3(0, 0, side * 34))
	Geo.box(root, Vector3(size.x - 0.34, 0.044, 0.116), Vector3(0, -0.56, 0.091), Geo.EDGE)

static func _guard(root: Node3D, size: Vector3) -> void:
	var clear := Vector2(size.x, size.y) - Vector2.ONE * 0.32
	_rim(root, clear, 0.16, size.z, Vector3.ZERO, AMBER)
	_rim(root, clear - Vector2.ONE * 0.05, 0.025, size.z, Vector3.ZERO, INK)
	for i in 7:
		var y := (i - 3) * 0.123
		Geo.box(root, Vector3(clear.x - 0.04, 0.11, 0.018), Vector3(0, y, 0.004),
				Geo.EDGE, false, Vector3(-36, 0, 0))
		Geo.box(root, Vector3(clear.x - 0.04, 0.017, 0.023), Vector3(0, y - 0.039, 0.036), Geo.STEEL)
	var face := size.z * 0.5
	Geo.box(root, Vector3(0.71, 0.115, 0.012), Vector3(0, 0.539, face), INK)
	Geo.label(root, "EXHAUST   /   01", Vector3(0, 0.539, face + 0.008), 0.077, Geo.PAINT)

static func _extractor(root: Node3D, size: Vector3) -> void:
	Geo.box(root, Vector3(size.x, size.y, 0.08), Vector3(0, 0, -0.05), INK)
	Geo.drum(root, 0.478, 0.05, Vector3.ZERO, Geo.EDGE, AXIS, 32)
	Geo.drum(root, 0.448, 0.058, Vector3.ZERO, Geo.RUBBER, AXIS, 32)
	# Fit the same swept wheel used by the yard fan into a shallower duct.
	var rotor := Geo.group(root, Vector3(0, 0, 0.058), "Rotor")
	rotor.scale = Vector3.ONE * 0.77
	FAN.build(rotor, {"key": "blades", "size": Vector3(1.12, 1.12, 0.073)})
	for side: int in [-1, 1]:
		Geo.box(root, Vector3(0.152, 0.226, size.z), Vector3(side * 0.49, 0, 0), Geo.EDGE)
		for i in 3:
			Geo.box(root, Vector3(0.098, 0.024, 0.008), Vector3(side * 0.49, 0.362 - i * 0.05, -0.007), Geo.STEEL)
