class_name Smelter
extends Station

# The furnace indoors, on the wall behind the scrapper that feeds it: the scrap counter, the
# door and its button, and the tray the one ingot drops into. Local +Z faces out of the wall.
const Sol := preload("res://scripts/salvage/washer_casing.gd")
const Finish := Sol.Finish
const AXIS := Vector3(90, 0, 0)
const RUST := "9e462b"
const DOOR := Vector3(-0.22, 1.24, 0.5)
const TRAY := Vector3(-0.1, 0.68, 0.7)
const GAUGE := Vector3(-0.22, 0.85, 0.515)

var line: ScrapLine
var button: FurnaceButton
var tray_ingot: Node3D
var glow := StandardMaterial3D.new()
var firelight: OmniLight3D
var gauge: MeshInstance3D
var heat := 0.0

# Without "usable" it stands cold, with no button and nothing to aim at.
func setup(source: ScrapLine, usable: bool) -> void:
	line = source
	title = "Smelter"
	name = title
	_cabinet()
	_door()
	_tray()
	if not usable:
		# Still solid to walk into, on a body of its own that answers to nothing.
		Geo.solid(self, Vector3(1.7, 1.9, 0.52), Vector3(0, 0.95, 0.26))
		collision_layer = 0
		set_process(false)
		readout.text = "SCRAP  0 / %d" % ScrapLine.SCRAP_PER_INGOT
		tray_ingot.hide()
		gauge.hide()
		firelight.hide()
		return
	_hitbox(Vector3(1.7, 1.9, 0.5), Vector3(0, 0.95, 0.25))
	_hitbox(Vector3(0.78, 0.26, 0.4), TRAY + Vector3(0, 0.06, 0))
	_add_button()
	line.state.inventory_changed.connect(_refresh)
	_refresh()
	_process(0.0)

func _hitbox(size: Vector3, center: Vector3) -> void:
	var bounds := BoxShape3D.new()
	bounds.size = size
	var collider := CollisionShape3D.new()
	collider.shape = bounds
	collider.position = center
	add_child(collider)

func _add_button() -> void:
	button = FurnaceButton.new()
	add_child(button)
	# Beside the door, on the ramp side.
	button.position = Vector3(0.5, 1.22, 0.5)
	button.rotation.y = PI
	button.setup("Smelter button")

func _cabinet() -> void:
	var frame := Geo.group(self, Vector3.ZERO, "Cabinet")
	# A heat shield up the wall, where the scrap comes through.
	Geo.box(frame, Vector3(1.74, 2.55, 0.03), Vector3(0, 1.285, 0.015), Geo.STEEL)
	Geo.box(frame, Vector3(1.66, 0.1, 0.46), Vector3(0, 0.05, 0.25), Geo.DARK)
	Finish.plate(frame, Vector3(1.7, 0.54, 0.5), Vector3(0, 0.36, 0.25), Finish.IRON, 0.03)
	Finish.plate(frame, Vector3(1.7, 1.28, 0.48), Vector3(0, 1.26, 0.25), Finish.CREAM, 0.045)
	Geo.box(frame, Vector3(1.71, 0.075, 0.49), Vector3(0, 0.66, 0.25), Sol.ORANGE)
	for side: int in [-1, 1]:
		for y: float in [0.17, 0.53, 0.79, 1.82]:
			Geo.drum(frame, 0.022, 0.012, Vector3(side * 0.77, y, 0.502 if y < 0.6 else 0.492), Sol.INK, AXIS, 6)
		for i in 5:
			Geo.box(frame, Vector3(0.36, 0.028, 0.012), Vector3(side * 0.53, 0.22 + i * 0.07, 0.503), Geo.RUBBER)
	Geo.label(frame, "SMELTER", Vector3(-0.22, 1.74, 0.496), 0.13, Sol.INK)
	var badge := Geo.group(frame, Vector3(0.5, 1.68, 0.496), "Maker")
	Sol.badge(badge, Vector3.ZERO, 0.28)
	# The counter.
	Geo.box(frame, Vector3(0.56, 0.17, 0.02), Vector3(0.45, 0.86, 0.495), Geo.RUBBER)
	Finish.plate(frame, Vector3(0.52, 0.13, 0.02), Vector3(0.45, 0.86, 0.502), Finish.CREAM, 0.008)
	readout = Geo.label(frame, "", Vector3(0.45, 0.86, 0.516), 0.062, Sol.INK)
	# The chute from the scrapper, out of the wall and down into the top.
	Finish.plate(frame, Vector3(0.62, 0.34, 0.34), Vector3(-0.2, 2.12, 0.18), Finish.IRON, 0.05)
	Geo.box(frame, Vector3(0.64, 0.05, 0.36), Vector3(-0.2, 2.0, 0.18), Sol.ORANGE)
	Finish.plate(frame, Vector3(0.46, 0.14, 0.28), Vector3(-0.2, 1.92, 0.19), Finish.STEEL, 0.02)
	Geo.batch_static(frame)

func _door() -> void:
	var door := Geo.group(self, DOOR, "Crucible")
	Geo.drum(door, 0.34, 0.07, Vector3.ZERO, Finish.STEEL, AXIS, 48)
	Geo.drum(door, 0.302, 0.085, Vector3.ZERO, Geo.RUBBER, AXIS, 48)
	glow.albedo_color = Color("49271d")
	glow.emission_enabled = true
	glow.emission = Color("ff671e")
	var window := Geo.drum(door, 0.238, 0.02, Vector3(0, 0, 0.045), RUST, AXIS, 48)
	window.material_override = glow
	for i in 8:
		var pos := Vector3(0, 0.275, 0.05).rotated(Vector3.BACK, i * TAU / 8)
		Geo.drum(door, 0.022, 0.03, pos, Geo.EDGE, AXIS, 6)
	for i in 4:
		Geo.box(door, Vector3(0.485, 0.029, 0.03), Vector3(0, (i - 1.5) * 0.101, 0.068), Geo.DARK)
	Geo.batch_static(door)
	gauge = Geo.box(self, Vector3(0.64, 0.035, 0.02), GAUGE, "ffb74f", false, Vector3.ZERO, true)
	firelight = OmniLight3D.new()
	firelight.position = DOOR + Vector3(0, 0, 0.35)
	firelight.light_color = Color("ff772d")
	firelight.omni_range = 1.8
	add_child(firelight)

# The tray stands out from the cabinet, so aiming at the ingot up close collects it.
func _tray() -> void:
	var output := Geo.group(self, TRAY, "IronTray")
	Geo.box(output, Vector3(0.76, 0.046, 0.4), Vector3(0, -0.023, 0), Geo.DARK)
	Geo.box(output, Vector3(0.76, 0.036, 0.022), Vector3(0, 0.006, 0.19), Geo.ORANGE)
	for side: int in [-1, 1]:
		Geo.box(output, Vector3(0.024, 0.036, 0.4), Vector3(side * 0.368, 0.006, 0), Geo.STEEL)
		Geo.box(output, Vector3(0.04, 0.2, 0.05), Vector3(side * 0.3, -0.13, -0.17), Geo.STEEL, false, Vector3(-38, 0, 0))
	tray_ingot = Geo.group(output, Vector3(0, 0, -0.01), "Ingot")
	# It lies across, its stamped end towards the ramp.
	tray_ingot.rotation.y = PI / 2
	preload("res://scripts/factory/workshop_rack_art.gd").ingot(tray_ingot)

func _refresh() -> void:
	readout.text = "SCRAP  %d / %d" % [line.scrap, ScrapLine.SCRAP_PER_INGOT]
	tray_ingot.visible = line.ready_iron > 0
	button.set_lit(line.furnace_blocker().is_empty())
	set_process(true)

func _process(delta: float) -> void:
	# The bar under the door fills as the ingot melts.
	gauge.visible = line.melt_fraction > 0
	gauge.scale.x = maxf(0.001, line.melt_fraction)
	gauge.position.x = GAUGE.x - (1.0 - line.melt_fraction) * 0.32
	heat = move_toward(heat, 1.0 if line.melting else 0.0, delta * 2.3)
	glow.emission_energy_multiplier = heat * (1.1 + 1.1 * line.melt_fraction)
	firelight.light_energy = heat * (0.65 + 0.4 * line.melt_fraction)
	firelight.visible = heat > 0
	set_process(line.melting or heat > 0)
