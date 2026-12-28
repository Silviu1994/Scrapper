class_name Smelter
extends Station

# The furnace indoors, on the wall behind the scrapper: one casing of one, two or four slots,
# two side by side and the next two stacked on them. The scrap for it waits in the ScrapTank
# beside it. Local +Z faces out of the wall, local +X towards the ramp.
const Sol := preload("res://scripts/salvage/washer_casing.gd")
const Finish := Sol.Finish
const Slot := preload("res://scripts/factory/smelter_slot.gd")
const AXIS := Vector3(90, 0, 0)
const WIDTH := 1.94
const COLUMNS := 2
# Where each row of slots starts: one row, or two stacked.
const ROWS := [[0.6], [0.42, 1.31]]

var line: ScrapLine
var slots: Array[Slot] = []
# Where the tank's pipe comes in, on top.
var inlet: Vector3
var _top := 0.0

# Without "usable" it stands cold, with no button and nothing to aim at.
func setup(source: ScrapLine, usable: bool) -> void:
	line = source
	title = "Smelter"
	name = title
	var count := line.workshop.slots
	var rows: Array = ROWS[ceili(count / float(COLUMNS)) - 1]
	_top = rows[-1] + Slot.HEIGHT + 0.3
	# Far enough out that the pipe passes in front of the rib between the tank and here.
	inlet = Vector3(Slot.WIDTH * 0.5, _top + 0.12, 0.4)
	var frame := _cabinet(rows)
	# Places the size has no slot for are blanked off.
	for i in rows.size() * COLUMNS:
		var place := Vector3((0.5 - i % COLUMNS) * Slot.WIDTH, rows[floori(i / float(COLUMNS))], 0)
		if i >= count:
			_blank(frame, place)
			continue
		var slot := Slot.new()
		add_child(slot)
		slot.position = place
		slot.setup(line, i, usable)
		slots.append(slot)
	Geo.batch_static(frame)
	if not usable:
		# Still solid to walk into, on a body of its own that answers to nothing.
		Geo.solid(self, Vector3(WIDTH, _top, 0.52), Vector3(0, _top * 0.5, 0.26))
		collision_layer = 0
		return
	var bounds := BoxShape3D.new()
	bounds.size = Vector3(WIDTH, _top, 0.5)
	var collider := CollisionShape3D.new()
	collider.shape = bounds
	collider.position = Vector3(0, _top * 0.5, 0.25)
	add_child(collider)
	line.state.inventory_changed.connect(_refresh)

func _cabinet(rows: Array) -> Node3D:
	var frame := Geo.group(self, Vector3.ZERO, "Cabinet")
	# A heat shield up the wall.
	Geo.box(frame, Vector3(WIDTH + 0.04, _top + 0.06, 0.03), Vector3(0, (_top + 0.06) * 0.5, 0.015), Geo.STEEL)
	Geo.box(frame, Vector3(WIDTH - 0.08, 0.1, 0.46), Vector3(0, 0.05, 0.25), Geo.DARK)
	Finish.plate(frame, Vector3(WIDTH, 0.34, 0.5), Vector3(0, 0.26, 0.25), Finish.IRON, 0.03)
	Finish.plate(frame, Vector3(WIDTH, _top - 0.42, 0.48), Vector3(0, (_top + 0.42) * 0.5, 0.25), Finish.CREAM, 0.045)
	Geo.box(frame, Vector3(WIDTH + 0.01, 0.05, 0.49), Vector3(0, 0.45, 0.25), Sol.ORANGE)
	Geo.box(frame, Vector3(WIDTH + 0.01, 0.035, 0.49), Vector3(0, _top - 0.28, 0.25), Sol.ORANGE)
	for side: int in [-1, 1]:
		var x: float = side * (WIDTH * 0.5 - 0.07)
		for y: float in [0.17, 0.37, 0.56, _top - 0.07]:
			Geo.drum(frame, 0.022, 0.012, Vector3(x, y, 0.502 if y < 0.42 else 0.492), Sol.INK, AXIS, 6)
		for i in 3:
			Geo.box(frame, Vector3(0.52, 0.028, 0.012), Vector3(side * 0.47, 0.19 + i * 0.07, 0.503), Geo.RUBBER)
	# The seams between the slots.
	var high: float = rows[-1] + Slot.HEIGHT - rows[0]
	Geo.box(frame, Vector3(0.014, high, 0.008), Vector3(0, rows[0] + high * 0.5, 0.492), Sol.INK)
	if rows.size() > 1:
		Geo.box(frame, Vector3(WIDTH - 0.08, 0.014, 0.008), Vector3(0, rows[1] - 0.005, 0.492), Sol.INK)
	Geo.label(frame, "SMELTER", Vector3(-0.47, _top - 0.135, 0.496), 0.13, Sol.INK)
	var badge := Geo.group(frame, Vector3(0.47, _top - 0.135, 0.496), "Maker")
	Sol.badge(badge, Vector3.ZERO, 0.23)
	# The hopper on top that the tank's pipe ends in.
	Finish.plate(frame, Vector3(0.44, 0.14, 0.24), Vector3(inlet.x, _top + 0.05, inlet.z), Finish.IRON, 0.04)
	Geo.box(frame, Vector3(0.46, 0.035, 0.26), Vector3(inlet.x, _top + 0.02, inlet.z), Sol.ORANGE)
	return frame

# A bolted cover where a bigger workshop's smelter has another slot.
func _blank(frame: Node3D, place: Vector3) -> void:
	var middle := place + Vector3(0, 0.49, Slot.FACE)
	Finish.plate(frame, Vector3(0.76, 0.66, 0.02), middle, Finish.IRON, 0.02)
	Geo.drum(frame, 0.2, 0.03, middle + Vector3(0, 0.05, 0.012), Finish.STEEL, AXIS, 40)
	Geo.drum(frame, 0.16, 0.04, middle + Vector3(0, 0.05, 0.012), Finish.IRON, AXIS, 40)
	for side: int in [-1, 1]:
		for up: int in [-1, 1]:
			Geo.drum(frame, 0.022, 0.014, middle + Vector3(side * 0.33, up * 0.28, 0.014), Sol.INK, AXIS, 6)

func _refresh() -> void:
	for slot in slots:
		slot.refresh()
