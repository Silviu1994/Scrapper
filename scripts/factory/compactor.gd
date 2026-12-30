class_name Compactor
extends Station

# One press takes everything that is not metal. A ram squeezes each load against the far end and a
# block drops into the bin, which never fills. Local +X leads from the ram to the bin, +Z faces the
# ramp, and the origin is the middle of the trough, half its height over the ground.
const Sol := preload("res://scripts/salvage/washer_casing.gd")
const Finish := Sol.Finish
const SIZE := Vector3(2.16, 1.08, 1.2) # The trough. A load thrown in over its rim is taken.
const HOUSING := Vector3(0.48, 0.96, 1.08)
const HOUSING_X := -1.32
const BIN := Vector3(0.72, 0.7, 1.08)
const BIN_X := 1.44
const FLOOR := 0.16 # Inside the trough, shallow enough to see a flat load from standing.
const END := 1.0 # The face the ram presses against.
const PARKED := -0.94 # The ram's face at rest,
const PRESSED := 0.62 # and at the end of its stroke.
const LOAD := Vector3(1.86, 0.68, 0.88) # The most a load shows of itself in the trough.
const PUSH := 0.7 # Seconds: in, held, and back.
const HOLD := 0.2
const BACK := 0.5
const DROP := 0.3
const BLOCK := Vector3(0.3, 0.21, 0.42)
const SHOWN := 12 # Blocks the bin shows. It holds any number.
const COLORS := {"wood": "a9713f", "fabric": "8c5f78", "ceramic": "e6e2d8", "glass": "8fc4bd", "rubber": "2b2a29"}

signal crushed

var blocks := 0 # Made since the truck stopped here.
var _ram: Node3D
var _rods: Array[Node3D] = []
var _bin: Node3D
var _trough: Node3D # Its origin is on the end face, so that scaling it presses the loads.
var _waiting: Node3D # Put in while the ram moved: they go with the next stroke.
var _inside: Array[String] = [] # Materials under the ram, and those waiting.
var _next: Array[String] = []
var _clock := -1.0
var _falling: Node3D
var _fall_to := Vector3.ZERO
var _fallen := 0.0

func setup() -> void:
	title = "Compactor"
	name = title
	Geo.hitbox(self, SIZE)
	_block_shape(HOUSING, HOUSING_X)
	_block_shape(BIN, BIN_X)
	var frame := Geo.group(self, Vector3.ZERO, "Frame")
	_build_trough(frame)
	_build_housing(frame)
	_build_bin(frame)
	Geo.batch_static(frame)
	_build_ram()
	_bin = Geo.group(self, Vector3(BIN_X, -0.5, 0), "Blocks")
	_trough = Geo.group(self, Vector3(END, FLOOR, 0), "Loads")
	_waiting = Geo.group(self, Vector3(END, FLOOR, 0), "Waiting")
	_pose(PARKED)
	set_process(false)

func pressing() -> bool:
	return _clock >= 0.0

# Takes the look of a load that has just been paid off. The part itself stays with its owner.
func take(part: ScrapComponent) -> void:
	var material: String = part.data.get("material", "wood")
	var group := _waiting if pressing() else _trough
	(_next if pressing() else _inside).append(material)
	group.add_child(_copy(part.bundle))
	if not pressing():
		_clock = 0.0
		crushed.emit()
	set_process(true)

# The meshes of the load, laid flat with its longest side along the trough and made to fit.
func _copy(bundle: Node3D) -> Node3D:
	var copy := Node3D.new()
	var bounds := AABB()
	var first := true
	for found in bundle.find_children("*", "GeometryInstance3D", true, false):
		var art := found as GeometryInstance3D
		if not (art is MeshInstance3D or art is MultiMeshInstance3D):
			continue
		var node: Node = art
		var seen := true
		while node != bundle and seen:
			seen = not node is Node3D or (node as Node3D).visible
			node = node.get_parent()
		if not seen:
			continue
		# Shares the meshes and their paint. Scripts and bodies are left behind.
		var twin := art.duplicate(0) as GeometryInstance3D
		for child in twin.get_children():
			child.free()
		twin.transform = bundle.global_transform.affine_inverse() * art.global_transform
		copy.add_child(twin)
		var box := twin.transform * art.get_aabb()
		bounds = box if first else bounds.merge(box)
		first = false
	var sizes: Array = [[bounds.size.x, Vector3.RIGHT], [bounds.size.y, Vector3.UP], [bounds.size.z, Vector3.BACK]]
	sizes.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])
	# Longest to X, shortest to Y, the other to Z, without mirroring.
	var long: Vector3 = sizes[0][1]
	var thin: Vector3 = sizes[2][1]
	var turn := Basis(long, thin, long.cross(thin)).transposed()
	var fit := minf(1.0, minf(LOAD.x / maxf(sizes[0][0], 0.01),
			minf(LOAD.z / maxf(sizes[1][0], 0.01), LOAD.y / maxf(sizes[2][0], 0.01))))
	var middle := Vector3((PARKED - END) * 0.5, sizes[2][0] * fit * 0.5, 0)
	var laid := Transform3D(turn.scaled(Vector3.ONE * fit))
	laid.origin = middle - laid.basis * bounds.get_center()
	for twin: Node3D in copy.get_children():
		twin.transform = laid * twin.transform
	return copy

func _process(delta: float) -> void:
	if _falling:
		_fallen = minf(_fallen + delta / DROP, 1.0)
		_falling.position = _fall_to + Vector3.UP * (0.55 * (1.0 - _fallen * _fallen))
		if _fallen == 1.0:
			_falling = null
	if pressing():
		var before := _clock
		_clock += delta
		var face := lerpf(PARKED, PRESSED, smoothstep(0.0, PUSH, _clock))
		if _clock > PUSH + HOLD:
			face = lerpf(PRESSED, PARKED, smoothstep(PUSH + HOLD, PUSH + HOLD + BACK, _clock))
		_pose(face)
		if before < PUSH + HOLD:
			_trough.scale.x = minf(1.0, (END - face) / (END - PARKED))
			if _clock >= PUSH + HOLD:
				_drop_block()
		if _clock >= PUSH + HOLD + BACK:
			_next_stroke()
	if not pressing() and not _falling:
		set_process(false)

func _next_stroke() -> void:
	_clock = -1.0
	_pose(PARKED)
	if _next.is_empty():
		return
	for load_art in _waiting.get_children():
		load_art.reparent(_trough, false)
	_inside.assign(_next)
	_next.clear()
	_clock = 0.0
	crushed.emit()

# The loads become one block, striped with what went in.
func _drop_block() -> void:
	for load_art in _trough.get_children():
		load_art.free()
	_trough.scale.x = 1.0
	var kinds: Array[String] = []
	for material in _inside:
		if material not in kinds:
			kinds.append(material)
	_inside.clear()
	var block := Geo.group(_bin, Vector3.ZERO, "Block%d" % blocks)
	var layer := BLOCK.y / kinds.size()
	for i in kinds.size():
		var color: String = COLORS.get(kinds[i], COLORS.wood)
		Geo.rounded_box(block, Vector3(BLOCK.x, layer - 0.006, BLOCK.z), Vector3(0, layer * (i + 0.5), 0), color, 0.018)
	for z: float in [-0.12, 0.12]:
		Geo.box(block, Vector3(BLOCK.x + 0.012, BLOCK.y + 0.012, 0.025), Vector3(0, BLOCK.y * 0.5, z), Geo.DARK)
	# Two across the bin, two along it, three high. Past that the top layer is made again.
	var slot := blocks if blocks < SHOWN else SHOWN - 4 + blocks % 4
	if blocks >= SHOWN:
		_bin.get_child(slot).free()
		_bin.move_child(block, slot)
	_fall_to = Vector3((slot % 2 - 0.5) * (BLOCK.x + 0.02), (slot >> 2) * BLOCK.y, ((slot >> 1) % 2 - 0.5) * (BLOCK.z + 0.03))
	block.position = _fall_to + Vector3.UP * 0.55
	block.rotation.y = 0.05 * sin(blocks * 2.3)
	_falling = block
	_fallen = 0.0
	blocks += 1

func _pose(face: float) -> void:
	_ram.position.x = face
	var from := HOUSING_X + HOUSING.x * 0.5
	for rod in _rods:
		rod.position.x = (from + face - 0.1) * 0.5
		rod.scale.y = maxf(face - 0.1 - from, 0.01)

func _block_shape(size: Vector3, x: float) -> void:
	var shape := BoxShape3D.new()
	shape.size = size
	var collider := CollisionShape3D.new()
	collider.shape = shape
	collider.position = Vector3(x, (size.y - SIZE.y) * 0.5, 0)
	add_child(collider)

func _build_trough(frame: Node3D) -> void:
	var rim := SIZE.y * 0.5
	var wall := rim - FLOOR
	Geo.box(frame, Vector3(SIZE.x, 0.09, SIZE.z - 0.16), Vector3(0, -rim + 0.14, 0), Geo.DARK)
	Geo.box(frame, Vector3(SIZE.x - 0.1, FLOOR + rim - 0.18, SIZE.z - 0.24), Vector3(0, (FLOOR - rim + 0.18) * 0.5 - 0.02, 0), "353130")
	Geo.box(frame, Vector3(SIZE.x - 0.1, 0.04, SIZE.z - 0.1), Vector3(0, FLOOR - 0.02, 0), Geo.STEEL)
	for x: float in [-0.9, 0.9]:
		for z: float in [-0.46, 0.46]:
			Geo.box(frame, Vector3(0.18, 0.13, 0.18), Vector3(x, -rim + 0.065, z), Geo.DARK)
	for side: int in [-1, 1]:
		var z := side * (SIZE.z * 0.5 - 0.05)
		Finish.plate(frame, Vector3(SIZE.x - 0.08, wall - 0.04, 0.08), Vector3(0, FLOOR + wall * 0.5 - 0.02, z), Finish.CREAM, 0.022)
		Geo.box(frame, Vector3(SIZE.x - 0.12, wall - 0.08, 0.02), Vector3(0, FLOOR + wall * 0.5 - 0.02, z - side * 0.05), "4a4744")
		Geo.box(frame, Vector3(SIZE.x, 0.07, 0.13), Vector3(0, rim - 0.035, z), Geo.DARK)
		Geo.box(frame, Vector3(SIZE.x - 0.3, 0.035, 0.012), Vector3(0, rim - 0.16, side * (SIZE.z * 0.5 - 0.006)), Sol.ORANGE)
		for x: float in [-SIZE.x * 0.5 + 0.06, 0.0, SIZE.x * 0.5 - 0.06]:
			Geo.rounded_box(frame, Vector3(0.11, wall + 0.14, 0.11), Vector3(x, rim - (wall + 0.14) * 0.5 + 0.005, side * (SIZE.z * 0.5 - 0.055)), Sol.ORANGE if x else Geo.DARK, 0.026)
		Geo.label(frame, "SUNFINCH  PRESS", Vector3(-0.52, FLOOR + wall * 0.42, side * (SIZE.z * 0.5 + 0.002)), 0.085, Sol.INK, 0 if side > 0 else 180)
		var badge := Geo.group(frame, Vector3(0.52, FLOOR + wall * 0.42, side * (SIZE.z * 0.5)), "Maker%d" % (side + 1))
		badge.rotation.y = 0.0 if side > 0 else PI
		Sol.badge(badge, Vector3.ZERO, 0.2)
	# The end the loads are pressed against.
	Geo.box(frame, Vector3(0.09, wall, SIZE.z - 0.1), Vector3(END + 0.045, FLOOR + wall * 0.5 - 0.02, 0), Geo.DARK)

func _build_housing(frame: Node3D) -> void:
	var at := Vector3(HOUSING_X, (HOUSING.y - SIZE.y) * 0.5, 0)
	Finish.plate(frame, HOUSING - Vector3(0, 0.12, 0), at + Vector3(0, 0.06, 0), Finish.CREAM, 0.05)
	Geo.box(frame, Vector3(HOUSING.x, 0.14, HOUSING.z), Vector3(HOUSING_X, -SIZE.y * 0.5 + 0.07, 0), Geo.DARK)
	var top := -SIZE.y * 0.5 + HOUSING.y
	Geo.box(frame, Vector3(HOUSING.x - 0.08, 0.06, HOUSING.z - 0.14), Vector3(HOUSING_X, top, 0), Geo.DARK)
	Geo.drum(frame, 0.1, 0.62, Vector3(HOUSING_X, top + 0.12, 0), Sol.ORANGE, Vector3(90, 0, 0), 20)
	for z: float in [-0.33, 0.33]:
		Geo.drum(frame, 0.115, 0.05, Vector3(HOUSING_X, top + 0.12, z), Geo.DARK, Vector3(90, 0, 0), 20)
	for i in 5:
		Geo.box(frame, Vector3(0.012, 0.035, 0.6), Vector3(HOUSING_X - HOUSING.x * 0.5 - 0.004, at.y - 0.14 + i * 0.09, 0), Geo.DARK)
	for side: int in [-1, 1]:
		Geo.label(frame, "COMPACTOR", Vector3(HOUSING_X, at.y + 0.12, side * (HOUSING.z * 0.5 + 0.008)), 0.062, Sol.INK, 0 if side > 0 else 180)

func _build_bin(frame: Node3D) -> void:
	var low := -SIZE.y * 0.5
	Geo.box(frame, Vector3(BIN.x, 0.06, BIN.z), Vector3(BIN_X, low + 0.03, 0), Geo.DARK)
	for x: int in [-1, 1]:
		for z: int in [-1, 1]:
			Geo.box(frame, Vector3(0.06, BIN.y, 0.06), Vector3(BIN_X + x * (BIN.x * 0.5 - 0.03), low + BIN.y * 0.5, z * (BIN.z * 0.5 - 0.03)), Sol.ORANGE)
	# Open bars, so that the blocks are seen.
	for y: float in [0.3, BIN.y - 0.025]:
		for z: int in [-1, 1]:
			Geo.box(frame, Vector3(BIN.x, 0.045, 0.035), Vector3(BIN_X, low + y, z * (BIN.z * 0.5 - 0.03)), Geo.STEEL)
		Geo.box(frame, Vector3(0.035, 0.045, BIN.z), Vector3(BIN_X + BIN.x * 0.5 - 0.03, low + y, 0), Geo.STEEL)

# The plate that pushes, and the two rods that come out of the housing behind it.
func _build_ram() -> void:
	var height := SIZE.y * 0.5 - FLOOR - 0.04
	_ram = Geo.group(self, Vector3.ZERO, "Ram")
	Geo.box(_ram, Vector3(0.1, height, SIZE.z - 0.22), Vector3(-0.05, FLOOR + height * 0.5, 0), Geo.STEEL)
	Geo.box(_ram, Vector3(0.13, 0.07, SIZE.z - 0.2), Vector3(-0.065, FLOOR + height - 0.035, 0), Sol.ORANGE)
	for z: float in [-0.24, 0.24]:
		Geo.box(_ram, Vector3(0.012, height - 0.12, 0.09), Vector3(0.004, FLOOR + height * 0.5 - 0.03, z), Geo.DARK)
		_rods.append(Geo.drum(self, 0.055, 1.0, Vector3(0, FLOOR + height * 0.5, z), Geo.EDGE, Vector3(0, 0, 90), 16))
