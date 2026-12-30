extends Node3D

# One slot of the smelter: the round door with its glow, the bar under it, the CAST button on
# the ramp side and the tray the ingot drops into. Its origin is the bottom middle of the slot
# on the back of the smelter, local +Z faces out.
const Sol := preload("res://scripts/salvage/washer_casing.gd")
const Finish := Sol.Finish
const AXIS := Vector3(90, 0, 0)
const WIDTH := 0.94
const HEIGHT := 0.86
const FACE := 0.49 # The front of the casing.
const DOOR := Vector3(-0.13, 0.61, FACE + 0.01)
const BUTTON := Vector3(0.28, 0.58, FACE + 0.01)
const TRAY := Vector3(0, 0.10, FACE + 0.19)
const BAR := Vector3(-0.13, 0.29, FACE + 0.017)
const BAR_LENGTH := 0.46

var line: ScrapLine
var index := 0
var button: FurnaceButton
var tray: SmelterTray
var tray_ingot: Node3D
var gauge: MeshInstance3D
var glow := StandardMaterial3D.new()
var firelight: OmniLight3D
var heat := 0.0

# Without "usable" it is cold, with no button and nothing to aim at.
func setup(source: ScrapLine, of_slot: int, usable: bool) -> void:
	line = source
	index = of_slot
	name = "Slot%d" % index
	_door()
	_tray()
	if not usable:
		# What is kept in the tray is only seen.
		var show_kept := func(): tray_ingot.visible = line.slots[index].ingot
		line.state.inventory_changed.connect(show_kept)
		show_kept.call()
		gauge.hide()
		firelight.hide()
		set_process(false)
		return
	tray = SmelterTray.new()
	tray.slot = index
	tray.title = "Smelter"
	add_child(tray)
	var bounds := BoxShape3D.new()
	bounds.size = Vector3(0.76, 0.24, 0.38)
	var collider := CollisionShape3D.new()
	collider.shape = bounds
	collider.position = TRAY + Vector3(0, 0.05, 0)
	tray.add_child(collider)
	button = FurnaceButton.new()
	add_child(button)
	button.position = BUTTON
	button.rotation.y = PI
	button.setup("Smelter button", index)
	refresh()
	_process(0.0)

func _door() -> void:
	var door := Geo.group(self, DOOR, "Crucible")
	Geo.drum(door, 0.265, 0.07, Vector3.ZERO, Finish.STEEL, AXIS, 48)
	Geo.drum(door, 0.233, 0.085, Vector3.ZERO, Geo.RUBBER, AXIS, 48)
	glow.albedo_color = Color("49271d")
	glow.emission_enabled = true
	glow.emission = Color("ff671e")
	glow.emission_energy_multiplier = 0.0
	Geo.drum(door, 0.182, 0.02, Vector3(0, 0, 0.045), "9e462b", AXIS, 48).material_override = glow
	for i in 8:
		var pos := Vector3(0, 0.214, 0.047).rotated(Vector3.BACK, i * TAU / 8)
		Geo.drum(door, 0.017, 0.028, pos, Geo.EDGE, AXIS, 6)
	for i in 4:
		Geo.box(door, Vector3(0.37, 0.023, 0.028), Vector3(0, (i - 1.5) * 0.078, 0.066), Geo.DARK)
	Geo.batch_static(door)
	# The groove the bar fills.
	Geo.box(self, Vector3(BAR_LENGTH + 0.03, 0.052, 0.012), Vector3(BAR.x, BAR.y, FACE + 0.004), Geo.RUBBER)
	gauge = Geo.box(self, Vector3(BAR_LENGTH, 0.028, 0.012), BAR, "ffb74f", false, Vector3.ZERO, true)
	gauge.name = "Gauge"
	firelight = OmniLight3D.new()
	firelight.position = DOOR + Vector3(0, 0, 0.22)
	firelight.light_color = Color("ff772d")
	firelight.omni_range = 0.9
	add_child(firelight)

# It stands out from the casing, so aiming at the ingot up close collects it.
func _tray() -> void:
	var output := Geo.group(self, TRAY, "IronTray")
	Geo.box(output, Vector3(0.74, 0.04, 0.38), Vector3(0, -0.02, 0), Geo.DARK)
	Geo.box(output, Vector3(0.74, 0.034, 0.022), Vector3(0, 0.005, 0.18), Geo.ORANGE)
	for side: int in [-1, 1]:
		Geo.box(output, Vector3(0.024, 0.034, 0.38), Vector3(side * 0.358, 0.005, 0), Geo.STEEL)
		Geo.box(output, Vector3(0.035, 0.16, 0.04), Vector3(side * 0.33, -0.09, -0.13), Geo.STEEL, false, Vector3(-48, 0, 0))
	tray_ingot = Geo.group(output, Vector3(0, 0, -0.01), "Ingot")
	# It lies across, its stamped end towards the ramp.
	tray_ingot.rotation.y = PI / 2
	preload("res://scripts/factory/workshop_rack_art.gd").ingot(tray_ingot)

func refresh() -> void:
	tray_ingot.visible = line.slots[index].ingot
	button.set_lit(line.furnace_blocker(index).is_empty())
	set_process(true)

func _process(delta: float) -> void:
	var slot := line.slots[index]
	gauge.visible = slot.melting and slot.fraction > 0
	gauge.scale.x = maxf(0.001, slot.fraction)
	gauge.position.x = BAR.x - (1.0 - slot.fraction) * BAR_LENGTH * 0.5
	heat = move_toward(heat, 1.0 if slot.melting else 0.0, delta * 2.3)
	glow.emission_energy_multiplier = heat * (1.1 + 1.1 * slot.fraction)
	firelight.light_energy = heat * (0.45 + 0.3 * slot.fraction)
	firelight.visible = heat > 0
	set_process(slot.melting or heat > 0)
