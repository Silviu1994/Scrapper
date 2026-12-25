extends RefCounted

const Sol := preload("res://scripts/salvage/washer_casing.gd")
const Finish := Sol.Finish
const Modules := preload("res://scripts/salvage/device_module_art.gd")
const IVORY := "e8dfc7"
const INK := "34332f"
const COOL := "99babb"
const ALLOY := "c7cabe"

static func _box(center: Vector3, size: Vector3) -> AABB:
	return AABB(center - size * 0.5, size)

# Frame members and microwave cavity use identical visual and collision sections.
static func frame_sections(symbol: String) -> Array[AABB]:
	var fridge := symbol == "refrigerator"
	var height := 1.91 if fridge else 0.42
	var base := 0.03 if fridge else 0.025
	var sections: Array[AABB] = []
	for side: int in [-1, 1]:
		for z: float in ([-0.45,0.39] if fridge else [-0.20,0.16]):
			sections.append(_box(Vector3(side * 0.452, base + height / 2, z), Vector3(0.03,height,0.03)))
		sections.append(_box(Vector3(side * 0.452, base + height - 0.014,-0.025),
			Vector3(0.03,0.028,0.84 if fridge else 0.36)))
	if fridge:
		for y: float in [0.07,1.22,1.435,1.92]:
			sections.append(_box(Vector3(0,y,0.378),Vector3(0.90,0.022,0.024)))
	else:
		for x: float in [-0.43,0.13]:
			sections.append(_box(Vector3(x,0.235,-0.006),Vector3(0.016,0.33,0.36)))
		for y: float in [0.077,0.393]:
			sections.append(_box(Vector3(-0.15,y,-0.006),Vector3(0.555,0.016,0.36)))
		sections.append(_box(Vector3(-0.15,0.235,-0.19),Vector3(0.55,0.31,0.015)))
	return sections

static func _frame(root: Node3D, spec: Dictionary) -> void:
	var fridge: bool = spec.map_symbol == "refrigerator"
	Sol.plinth(root, spec.size)
	Modules.lid_tabs(root, spec)
	for section in frame_sections(spec.map_symbol):
		Geo.box(root,section.size,section.get_center(),ALLOY)
	if not fridge:
		Geo.drum(root,0.145,0.012,Vector3(-0.15,0.093,0),Geo.STEEL,Vector3.ZERO,32)
		Geo.drum(root,0.15,0.009,Vector3(-0.15,0.104,0),IVORY,Vector3.ZERO,32)
		for i in 12:
			Geo.box(root,Vector3(0.009,0.09,0.004),Vector3(-0.255+i*0.019,0.245,-0.181),INK)
	# Support rails stay with the chassis. Bolt seats follow the actual service axes.
	for mount: Dictionary in spec.brackets:
		var pose: Transform3D = mount.pose
		var up := pose.basis.z.y > 0.9
		if mount.module == "motherboard" and up:
			# A tray spans the chassis above the food compartment and supports
			# both board fasteners without obscuring their top-facing heads.
			Geo.box(root, Vector3(0.90, 0.018, 0.25),
				Vector3(0, pose.origin.y - 0.009, pose.origin.z), Geo.STEEL)
			for point: Vector2 in mount.points:
				var seat := pose * Vector3(point.x, point.y, 0)
				Geo.drum(root, 0.021, 0.016, seat - pose.basis.z * 0.006, Geo.STEEL, Vector3.ZERO, 12)
				Geo.drum(root, 0.009, 0.003, seat + pose.basis.z * 0.003, INK, Vector3.ZERO, 12)
			continue
		for point: Vector2 in mount.points:
			var seat := pose * Vector3(point.x,point.y,0)
			var axis := Vector3.ZERO if up else Vector3(90,0,0)
			Geo.drum(root,0.021,0.016,seat-pose.basis.z*0.006,Geo.STEEL,axis,12)
			Geo.drum(root,0.009,0.003,seat+pose.basis.z*0.003,INK,axis,12)
			var mid := seat - pose.basis.z * 0.015
			if up:
				Geo.box(root,Vector3(0.32,0.018,0.035),Vector3(0.294,mid.y,mid.z),Geo.STEEL)
				break
			var anchor := signf(mid.x)*0.45 if fridge else 0.45
			Geo.box(root,Vector3(absf(anchor-mid.x)+0.02,0.028,0.02),Vector3((mid.x+anchor)/2,mid.y,mid.z),Geo.STEEL)
			var z := (0.39 if mid.z > 0.25 else -0.45) if fridge else 0.16
			Geo.box(root,Vector3(0.03,0.028,absf(z-mid.z)),Vector3(anchor,mid.y,(z+mid.z)/2),Geo.STEEL)

# ModularObject supplies four boxes around the real opening. Their coating
# uses local dimensions, so keep them out of the unit-box MultiMesh.
static func opening_trim(root: Node3D, spec: Dictionary) -> void:
	for child in root.get_children():
		if child is MeshInstance3D and child.mesh is BoxMesh:
			child.name = "Fascia%d" % child.get_index()
			Finish.metal(child, Finish.CREAM)
	var face: float = spec.size.z * 0.5
	var panel := Vector3(0.322, 0, face)
	Finish.plate(root, Vector3(0.224, 0.384, 0.012), panel, Finish.IRON, 0.006)
	Finish.plate(root, Vector3(0.212, 0.368, 0.014), panel + Vector3.BACK * 0.006, Finish.CREAM, 0.007)
	var controls := panel + Vector3.BACK * 0.013
	Sol.badge(root, controls + Vector3(0, 0.116, 0.002), 0.119)
	Sol.buttons(root, controls + Vector3(0, 0.022, 0), 0.86)
	Sol.dial(root, controls + Vector3(0, -0.10, 0), 0.89)
	Sol.hardware(root, spec)

static func _handle(root: Node3D, center: Vector3, span: float, width: float) -> void:
	for side in [-1, 1]:
		Finish.plate(root, Vector3(width, width, 0.046),
			center + Vector3(0, side * (span - width) / 2, 0.019), Finish.STEEL, 0.009)
	Finish.plate(root, Vector3(width, span, 0.04), center + Vector3.BACK * 0.042, Finish.STEEL, 0.012)

static func _microwave_door(root: Node3D, spec: Dictionary) -> void:
	var size: Vector3 = spec.size
	var face := size.z * 0.5
	# Both the dark steel rails and the silver inner lip surround the
	# window. Leave the turntable visible through the tinted screen.
	for section in ModularObject.opening_sections(size, Vector2(0.46, 0.235), 0, -0.01):
		Finish.plate(root, section.size, section.get_center(), Finish.IRON, 0.007)
	for section in ModularObject.opening_sections(Vector3(0.51, 0.285, 0.014), Vector2(0.46, 0.235), 0):
		Finish.plate(root, section.size, section.get_center() + Vector3(-0.01, 0, face), Finish.STEEL, 0.005)
	var glass := Geo.box(root, Vector3(0.464, 0.239, 0.006), Vector3(-0.01, 0, 0.009), INK)
	glass.name = "SmokedGlass"
	var tint := StandardMaterial3D.new()
	tint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	tint.albedo_color = Color("163238ab")
	tint.roughness = 0.14
	tint.metallic = 0.24
	glass.material_override = tint
	glass.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for i in 15:
		Geo.box(root, Vector3(0.46, 0.002, 0.002), Vector3(-0.01, (i - 7) * 0.015, 0.014), "203033")
	_handle(root, Vector3(0.285, 0, face), 0.263, 0.043)

static func _fridge_door(root: Node3D, spec: Dictionary) -> void:
	var size: Vector3 = spec.size
	var face := size.z * 0.5
	Finish.plate(root, size, Vector3.ZERO, Finish.CREAM, 0.011)
	for pt: Vector2 in spec.points:
		Finish.plate(root, Vector3(0.106, 0.096, 0.024), Vector3(0.44, pt.y, face - 0.01), Finish.IRON, 0.01)
		Geo.drum(root, 0.015, 0.095, Vector3(0.489, pt.y, face), Finish.STEEL)
	if spec.key == "freezer":
		_handle(root, Vector3(-0.39, -0.085, face), 0.25, 0.058)
		Sol.badge(root, Vector3(-0.35, 0.145, face + 0.002), 0.164)
	else:
		_handle(root, Vector3(-0.39, 0.305, face), 0.44, 0.058)
		Finish.plate(root, Vector3(0.73, 0.134, 0.013), Vector3(0, -0.502, face), Finish.STEEL, 0.006)
		for i in 4:
			Geo.box(root, Vector3(0.686, 0.013, 0.006), Vector3(0, -0.54 + 0.025 * i, face + 0.005), INK)

static func _console(root: Node3D, size: Vector3) -> void:
	# The strip is recessed between the two doors. Extend the buttons
	# past the door seals and leave both screw heads clear at the ends.
	var face := size.z * 0.5
	Finish.plate(root, size, Vector3.ZERO, Finish.IRON, 0.011)
	Finish.plate(root, Vector3(0.795, 0.096, 0.028), Vector3(0, 0, face), Finish.CREAM, 0.009)
	Geo.rounded_box(root, Vector3(0.348, 0.071, 0.018), Vector3(-0.133, 0, face + 0.009), INK, 0.008)
	Geo.label(root, "-18°   /   04°", Vector3(-0.133, 0, face + 0.021), 0.045, "a6e2ce")
	Sol.buttons(root, Vector3(0.214, 0, face + 0.014), 0.82)

static func _top(root: Node3D, size: Vector3, fridge: bool) -> void:
	Finish.plate(root, size, Vector3.ZERO, Finish.STEEL, 0.012)
	for x in [-1, 1]:
		for y in [-1, 1]:
			var corner := Vector3(x * 0.454, y * (size.y * 0.5 - 0.046), 0)
			Finish.plate(root, Vector3(0.092, 0.092, 0.033), corner, Finish.IRON, 0.01)
	if not fridge:
		for i in 15:
			Geo.box(root, Vector3(0.014, 0.144, 0.004), Vector3((i - 7) * 0.035, 0.091, 0.015), INK)

static func _liner(root: Node3D, spec: Dictionary) -> void:
	var s: Vector3 = spec.size
	var h := s.y*0.5
	var d := s.z*0.5
	Geo.box(root,Vector3(s.x,s.y,0.024),Vector3(0,0,-d+0.012),COOL)
	for side: int in [-1,1]:
		Geo.box(root,Vector3(0.026,s.y,s.z),Vector3(side*0.412,0,0),IVORY)
		Geo.box(root,Vector3(s.x,0.026,s.z),Vector3(0,side*(h-0.013),0),IVORY)
	for pt: Vector2 in spec.points:
		Geo.box(root,Vector3(0.064,0.068,0.02),Vector3(pt.x,pt.y,d-0.01),ALLOY)
	var count := 1 if spec.key == "freezer_liner" else 3
	for i in count:
		var y := (i+1)*s.y/(count+1)-h
		Geo.box(root,Vector3(0.8,0.018,s.z-0.06),Vector3(0,y,0),COOL)
		Geo.box(root,Vector3(0.8,0.032,0.027),Vector3(0,y,d-0.04),IVORY)
		for j in 10:
			Geo.box(root,Vector3(0.009,0.009,s.z-0.08),Vector3((j-4.5)*0.078,y+0.012,0),ALLOY)

static func build(root: Node3D, spec: Dictionary) -> void:
	var s: Vector3 = spec.size
	var face := s.z * 0.5
	var fridge: bool = spec.map_symbol == "refrigerator"
	match spec.key:
		"shell":
			_frame(root, spec)
			return
		"freezer_liner", "fridge_liner":
			_liner(root, spec)
			return
		"console":
			_console(root, s)
		"door", "freezer":
			if fridge:
				_fridge_door(root, spec)
			else:
				_microwave_door(root, spec)
		"top":
			_top(root, s, fridge)
		_:
			var rear: bool = spec.key == "rear"
			Finish.plate(root, s, Vector3.ZERO, Finish.STEEL if rear else Finish.CREAM, 0.012)
			if fridge and not rear:
				for end in [-1, 1]:
					var guard := Vector3(end * (s.x * 0.5 - 0.044), s.y * 0.5 - 0.08, -0.003)
					Finish.plate(root, Vector3(0.09, 0.16, 0.037), guard, Finish.IRON, 0.011)
			var rows := 17 if fridge and rear else 5
			for i in rows:
				var y := s.y * 0.32 - i * (s.y * 0.64 / (rows - 1))
				if not rear:
					y = -s.y * 0.38 + i * 0.034
				var p := Vector3(0, y, face)
				Geo.box(root, Vector3(s.x * 0.66, 0.014, 0.004), p, INK)
				Geo.box(root, Vector3(s.x * 0.68, 0.01, 0.008), p + Vector3.UP * 0.01, ALLOY if rear else Finish.CREAM)
			if rear:
				Geo.label(root, "SERVICE", Vector3(0, -s.y * 0.42, face + 0.003), 0.034, IVORY)
	Sol.hardware(root, spec)
