class_name FurnaceButton
extends Station

# A push button in a pressed housing on the side of a machine. Local -Z faces out.
const Finish := preload("res://scripts/salvage/washer_casing.gd").Finish
const LIT := Color("ffbf45")
const DARK := Color("4a3c2b")

var lit := false
var _face := StandardMaterial3D.new()
var _halo: OmniLight3D

func setup(caption: String) -> void:
	title = caption
	name = "FurnaceButton"
	var bounds := BoxShape3D.new()
	bounds.size = Vector3(0.19, 0.27, 0.09)
	var collider := CollisionShape3D.new()
	collider.shape = bounds
	collider.position = Vector3(0, 0, -0.045)
	add_child(collider)
	Finish.plate(self, Vector3(0.18, 0.26, 0.05), Vector3(0, 0, -0.025), Finish.IRON, 0.02)
	var axis := Vector3(90, 0, 0)
	Geo.drum(self, 0.068, 0.024, Vector3(0, 0.035, -0.06), Finish.STEEL, axis, 32)
	var cap := Geo.drum(self, 0.050, 0.038, Vector3(0, 0.035, -0.078), DARK.to_html(false), axis, 32)
	cap.material_override = _face
	_face.emission = LIT
	_face.roughness = 0.35
	Geo.label(self, "CAST", Vector3(0, -0.075, -0.052), 0.042, "f5f0df", 180)
	_halo = OmniLight3D.new()
	_halo.position = Vector3(0, 0.035, -0.16)
	_halo.light_color = LIT
	_halo.light_energy = 0.5
	_halo.omni_range = 0.55
	add_child(_halo)
	set_lit(false)

func set_lit(value: bool) -> void:
	lit = value
	_face.albedo_color = LIT if lit else DARK
	_face.emission_enabled = lit
	_face.emission_energy_multiplier = 1.4
	_halo.visible = lit
