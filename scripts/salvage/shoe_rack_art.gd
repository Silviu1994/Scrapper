extends RefCounted

# A steel shoe rack by the door, and the pairs left on it. Toes point at local -Z, the wall.
const Sol := preload("res://scripts/salvage/sol_component.gd")
const Home := preload("res://scripts/salvage/home_furniture_art.gd")
const TUBE := 0.025
const ROD := 0.016
# Tops of the two shelves, from the floor.
const SHELVES := [0.1, 0.36]
const LACE := "e8e0cc"
# Upper, sole and trim of each pair.
const LOOKS := {
	"boots": ["7a5434", "2f2a25", "a8825a"],
	"trainers": ["557e95", "e4e2da", "2f4a5a"],
	"child_shoes": ["b8473c", "efe0b0", "e79956"],
}

static func build(root: Node3D, spec: Dictionary) -> void:
	if spec.key == "shoe_frame":
		_rack(root, spec.size)
	else:
		_pair(root, spec.key, spec.size)

# Four posts, a side rail under each shelf and three rods a shelf is made of.
static func collision(spec: Dictionary) -> Array[AABB]:
	var size: Vector3 = spec.size
	var x := (size.x - TUBE) * 0.5
	var z := (size.z - TUBE) * 0.5
	var sections: Array[AABB] = []
	for side: int in [-1, 1]:
		for end: int in [-1, 1]:
			sections.append(_box(Vector3(side * x, 0, end * z), Vector3(TUBE, size.y, TUBE)))
	for height: float in SHELVES:
		var y := -size.y * 0.5 + height - ROD * 0.5
		for side: int in [-1, 1]:
			sections.append(_box(Vector3(side * x, y - ROD, 0), Vector3(TUBE * 0.8, TUBE, size.z - TUBE * 2)))
		for at: float in [-z, 0.0, z]:
			sections.append(_box(Vector3(0, y, at), Vector3(size.x - TUBE, ROD, ROD)))
	return sections

# Each shoe on its own, so the gap between two can be seen and aimed through.
static func part_sections(spec: Dictionary) -> Array[AABB]:
	var size: Vector3 = spec.size
	var shoe := Vector3(size.x * 0.44, size.y, size.z)
	var sections: Array[AABB] = []
	for side: int in [-1, 1]:
		sections.append(_box(Vector3(side * (size.x - shoe.x) * 0.5, 0, 0), shoe))
	return sections

static func _rack(root: Node3D, size: Vector3) -> void:
	var sections := collision({"size": size})
	for i in sections.size():
		var tint := Sol.IRON if i < 4 else (Sol.CREAM if (i - 4) % 5 < 2 else Sol.STEEL)
		Sol.plate(root, sections[i].size, sections[i].get_center(), tint, 0.004)
		if i < 4:
			var center := sections[i].get_center()
			Geo.box(root, Vector3(TUBE + 0.008, 0.02, TUBE + 0.008), Vector3(center.x, -size.y * 0.5 + 0.01, center.z), Geo.RUBBER)
			Geo.box(root, Vector3(TUBE + 0.006, 0.016, TUBE + 0.006), Vector3(center.x, size.y * 0.5 - 0.008, center.z), Sol.ORANGE)

# A left and a right shoe, not quite side by side: somebody stepped out of them.
static func _pair(root: Node3D, key: String, size: Vector3) -> void:
	var look: Array = LOOKS[key]
	for section in part_sections({"size": size}):
		var side := signf(section.get_center().x)
		var shoe := Geo.group(root, section.get_center(), "Shoe")
		if side > 0:
			shoe.position.z += size.z * 0.02
		shoe.rotation.y = side * (0.02 if key == "trainers" else 0.05)
		_shoe(shoe, key, section.size * Vector3(0.92, 1, 0.94), look)

static func _shoe(root: Node3D, key: String, size: Vector3, look: Array) -> void:
	var floor_y := -size.y * 0.5
	var sole := size.y * (0.2 if key == "boots" else 0.24)
	var width := size.x
	Home._cloth(root, Vector3(width, sole, size.z), Vector3(0, floor_y + sole * 0.5, 0), look[1], sole * 0.45)
	# The low toe cap, towards the wall.
	var toe := size.y * (0.3 if key == "boots" else 0.55)
	Home._cloth(root, Vector3(width * 0.94, toe, size.z * 0.62), Vector3(0, floor_y + sole + toe * 0.5 - 0.004, -size.z * 0.18),
		look[0], toe * 0.48)
	# Heel and ankle: two sides and a back round a dark opening.
	var rise := size.y - sole
	var y := floor_y + sole + rise * 0.5 - 0.004
	var heel := size.z * 0.46
	for side: int in [-1, 1]:
		Home._cloth(root, Vector3(width * 0.2, rise, heel), Vector3(side * width * 0.36, y, size.z * 0.24), look[0], width * 0.09)
	Home._cloth(root, Vector3(width * 0.9, rise, size.z * 0.12), Vector3(0, y, size.z * 0.42), look[0], size.z * 0.05)
	Geo.box(root, Vector3(width * 0.6, 0.004, heel), Vector3(0, floor_y + sole + 0.004, size.z * 0.22), Sol.INK)
	# The tongue, and laces or a strap over it.
	Home._cloth(root, Vector3(width * 0.55, rise * 0.75, size.z * 0.12), Vector3(0, floor_y + sole + rise * 0.38, size.z * 0.02),
		look[2], 0.008)
	var over := floor_y + sole + rise * 0.76
	if key == "child_shoes":
		Home._cloth(root, Vector3(width * 0.96, 0.012, size.z * 0.12), Vector3(0, over, size.z * 0.07), look[2], 0.005)
		Geo.drum(root, 0.007, 0.006, Vector3(width * 0.3, over + 0.007, size.z * 0.07), LACE)
	else:
		for i in 3:
			Geo.box(root, Vector3(width * 0.62, 0.005, 0.007), Vector3(0, over, size.z * (-0.02 + i * 0.05)), LACE)

static func _box(at: Vector3, size: Vector3) -> AABB:
	return AABB(at - size * 0.5, size)
