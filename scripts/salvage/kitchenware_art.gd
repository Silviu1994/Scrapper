extends RefCounted

# A kettle, two pans and a stack of plates. All round parts share a few cylinder shapes,
# so each thing is only a couple of draws. Local +Z is the front.
const Sol := preload("res://scripts/salvage/sol_component.gd")
const Furniture := preload("res://scripts/salvage/home_furniture_art.gd")
const METAL := "b6b9ae"
const SIDES := 20

# Carried and set down the way it stands, not laid on its broad face.
static func stands_upright() -> bool:
	return true

static func build(root: Node3D, spec: Dictionary) -> void:
	var floor_y: float = -spec.size.y * 0.5
	match spec.key:
		"kettle":
			_kettle(root, floor_y)
		"saucepan":
			_saucepan(root, floor_y)
		"pot":
			_pot(root, floor_y)
		"plates":
			_plates(root, floor_y)
	# Too small to be worth a place in the shadow passes.
	for mesh: GeometryInstance3D in root.find_children("*", "GeometryInstance3D", true, false):
		mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

static func _round(root: Node3D, radius: float, height: float, x: float, bottom: float, color: String) -> void:
	Geo.drum(root, radius, height, Vector3(x, bottom + height * 0.5, 0), color, Vector3.ZERO, SIDES)

static func _kettle(root: Node3D, floor_y: float) -> void:
	_round(root, 0.095, 0.022, 0, floor_y, Sol.INK)
	_round(root, 0.09, 0.13, 0, floor_y + 0.022, METAL)
	_round(root, 0.072, 0.02, 0, floor_y + 0.152, METAL)
	_round(root, 0.02, 0.018, 0, floor_y + 0.172, Sol.INK)
	Geo.box(root, Vector3(0.085, 0.026, 0.032), Vector3(0.11, floor_y + 0.13, 0), METAL, false, Vector3(0, 0, 38))
	# A dark handle over the lid.
	for side: int in [-1, 1]:
		Geo.box(root, Vector3(0.018, 0.08, 0.024), Vector3(side * 0.075, floor_y + 0.19, 0), Sol.INK)
	Geo.box(root, Vector3(0.17, 0.022, 0.03), Vector3(0, floor_y + 0.235, 0), Sol.INK)
	Geo.box(root, Vector3(0.05, 0.02, 0.004), Vector3(0, floor_y + 0.07, 0.09), Sol.ORANGE)

static func _saucepan(root: Node3D, floor_y: float) -> void:
	var x := -0.09
	_round(root, 0.1, 0.09, x, floor_y, METAL)
	_round(root, 0.104, 0.008, x, floor_y + 0.09, Geo.EDGE)
	_round(root, 0.092, 0.002, x, floor_y + 0.098, Geo.DARK)
	Geo.box(root, Vector3(0.18, 0.02, 0.028), Vector3(x + 0.19, floor_y + 0.08, 0), Sol.INK)

static func _pot(root: Node3D, floor_y: float) -> void:
	_round(root, 0.135, 0.135, 0, floor_y, METAL)
	_round(root, 0.142, 0.012, 0, floor_y + 0.135, Geo.EDGE)
	_round(root, 0.09, 0.014, 0, floor_y + 0.147, METAL)
	_round(root, 0.025, 0.026, 0, floor_y + 0.161, Sol.INK)
	for side: int in [-1, 1]:
		Geo.box(root, Vector3(0.04, 0.02, 0.09), Vector3(side * 0.15, floor_y + 0.11, 0), Sol.INK)

static func _plates(root: Node3D, floor_y: float) -> void:
	for i in 5:
		var at := floor_y + i * 0.016
		_round(root, 0.105, 0.007, 0, at, "8f918a")
		_round(root, 0.13, 0.007, 0, at + 0.007, Furniture.CERAMIC)
	_round(root, 0.085, 0.002, 0, floor_y + 0.078, "bfc0b8")
