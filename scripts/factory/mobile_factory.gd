extends Node3D

const Sol := preload("res://scripts/salvage/washer_casing.gd")
const Finish := Sol.Finish

var storage: Array[Node3D] = []
var condenser: Node3D

func _ready() -> void:
	# Local origin is the top edge of the rear ramp.
	Geo.box(self, Vector3(6, 0.64, 12), Vector3(0, -0.32, 6), Geo.STEEL, true)
	Geo.box(self, Vector3(6.25, 0.28, 12.35), Vector3(0, 3.35, 6), Geo.DARK, true)
	for i in 12:
		for side in [-1, 1]:
			for end in [0.1, 0.9]:
				Geo.drum(self, 0.031, 0.01, Vector3(1.37 * side, 0.006, i + end), Geo.DARK, Vector3.ZERO, 6)
		Geo.box(self, Vector3(3.43, 0.012, 0.97), Vector3(0, 0, i + 0.5), "69665f")
	for side in [-1, 1]:
		var x: float = side * 2.87
		Geo.box(self, Vector3(0.26, 3.2, 12), Vector3(x, 1.6, 6), Finish.IRON, true)
		Geo.box(self, Vector3(0.07, 0.018, 11.94), Vector3(1.55 * side, 0.01, 6), Sol.ORANGE)
		Geo.box(self, Vector3(1.2, 0.97, 11.6), Vector3(x, -0.55, 6), Geo.DARK, true)
		for i in 28:
			Geo.box(self, Vector3(1.3, 1.08, 0.26), Vector3(x, -0.55, 0.5 + i * 0.4), Geo.RUBBER)
		for i in 10:
			Geo.drum(self, 0.41, 0.12, Vector3(x + side * 0.66, -0.54, 0.82 + i * 1.14), Geo.EDGE, Vector3(0, 0, 90))
			Geo.drum(self, 0.24, 0.17, Vector3(x + side * 0.68, -0.54, 0.82 + i * 1.14), Geo.DARK, Vector3(0, 0, 90))
		Geo.box(self, Vector3(0.16, 0.26, 11.96), Vector3(x + side * 0.18, 2.71, 6), Sol.ORANGE)
		for i in 6:
			Geo.box(self, Vector3(0.24, 3.17, 0.2), Vector3(x + side * 0.18, 1.58, 0.26 + i * 2.3), Geo.EDGE)
		_lining(side)
		for i in 5:
			var z := 0.15 + i * 2.85
			Geo.box(self, Vector3(0.46, 3.2, 0.36), Vector3(x * 0.92, 1.6, z), Finish.IRON, true)
			Geo.box(self, Vector3(0.78, 0.27, 0.36), Vector3(x * 0.77, 2.79, z), Geo.EDGE, false, Vector3(0, 0, side * -43))
			Geo.box(self, Vector3(0.54, 0.7, 0.42), Vector3(x * 0.92, 0.35, z), Sol.ORANGE, true)
			_wall_light(side, z)
		Geo.box(self, Vector3(0.98, 3.2, 0.27), Vector3(2.49 * side, 1.6, 0.05), Finish.CREAM, true)
		Geo.box(self, Vector3(0.16, 3.2, 0.39), Vector3(2.04 * side, 1.6, 0.05), Geo.DARK, true)
		Geo.lamp(self, Vector3(1.82*side, 1.9, 0.37), "ffd49c", 0.42, 2.45)
		for y in [0.71,2.83]:
			Geo.box(self, Vector3(0.19,0.12,0.44), Vector3(2.04*side,y,0.05),Geo.STEEL)
		for j in 2:
			Geo.drum(self,0.062,11.8,Vector3(side*(1.68+0.18*j),2.94,6), "80573a" if j else Geo.DARK, Vector3(90,0,0))
		Geo.box(self, Vector3(0.08, 1.87, 0.41), Vector3(2.02 * side, 1.77, 0.05), "ffdb8d", false, Vector3.ZERO, true)
		for i in 6:
			Geo.box(self, Vector3(0.49, 0.072, 0.3), Vector3(2.54 * side, 0.41 + i * 0.13, 0.05), Geo.DARK)
		Geo.box(self, Vector3(0.48, 0.16, 0.31), Vector3(2.54 * side, 2.74, 0.05), "ffb458", false, Vector3.ZERO, true)
	for i in 5:
		Geo.box(self, Vector3(5, 0.22, 0.36), Vector3(0, 3.1, 0.15 + i * 2.85), Geo.EDGE)
		var rail := Vector3(0, 2.98, 0.15 + i * 2.85)
		Geo.box(self, Vector3(2.70, 0.07, 0.26), rail, Geo.DARK)
		for side in [-1, 1]:
			Geo.box(self, Vector3(1.22, 0.025, 0.13), rail + Vector3(0.64 * side, -0.035, 0),
					"fff2ce", false, Vector3.ZERO, true)
	for z in [2.4,6.0,9.85]:
		Geo.lamp(self, Vector3(0, 2.58, z), "fff1d9", 0.94, 4.2)
	_equipment()
	_ramp()
	_roof_and_trim()
	preload("res://scripts/factory/cabin.gd").build(self)
	Geo.batch_static(self)

func _wall_light(side: int, z: float) -> void:
	# Recess the diffuser between two steel end caps on each structural rib.
	var center := Vector3(2.41 * side, 1.82, z)
	Geo.box(self, Vector3(0.105, 1.13, 0.355), center, Geo.DARK)
	for direction in [-1, 1]:
		Geo.box(self, Vector3(0.13, 0.115, 0.37), center + Vector3(0, 0.51 * direction, 0), Geo.STEEL)
		Geo.box(self, Vector3(0.02, 0.84, 0.072), center + Vector3(-0.053 * side, 0, direction * 0.064),
				"ffe4b6", false, Vector3.ZERO, true)
		Geo.box(self, Vector3(0.13, 0.028, 0.36), center + Vector3(0, 0.297 * direction, 0), Geo.EDGE)

func _roof_and_trim() -> void:
	for side in [-1, 1]:
		var rail_x: float = side * 2.64
		Geo.box(self, Vector3(0.13, 0.13, 7.68), Vector3(rail_x, 3.78, 7.83), Sol.ORANGE)
		for i in 6:
			Geo.box(self, Vector3(0.15, 0.31, 0.15), Vector3(rail_x, 3.63, 4.1 + i * 1.49), Geo.STEEL)
		for i in 3:
			var z := 5.0 + i * 2.45
			var x: float = side * 1.18
			Geo.box(self, Vector3(2.16, 0.15, 2.26), Vector3(x, 3.55, z), Geo.EDGE)
			for j in 5:
				Geo.box(self, Vector3(1.99, 0.05, 0.395), Vector3(x, 3.637, z - 0.84 + j * 0.42), "253e49")
			for j in [-1, 0, 1]:
				Geo.box(self, Vector3(0.023, 0.015, 2.09), Vector3(x + j * 0.5, 3.67, z), "839796")
		Geo.box(self, Vector3(0.31, 0.21, 0.16), Vector3(side * 2.52, 3.53, 0.15), "ff863d", false, Vector3.ZERO, true)
	Geo.box(self, Vector3(3.52,0.29,1.92), Vector3(0,3.61,2.1), Geo.STEEL)
	for i in 12:
		Geo.box(self, Vector3(0.16,0.18,0.09), Vector3((i-5.5)*0.27,3.62,1.12), Geo.RUBBER)
	for side in [-1,1]:
		var x: float = side * 2.56
		Finish.plate(self, Vector3(0.84, 1.26, 0.12), Vector3(x, 1.87, -0.12), Finish.CREAM, 0.05)
		var badge := Geo.group(self, Vector3(x, 1.89, -0.19), "RampBadge")
		badge.rotation.y = PI
		Sol.badge(badge, Vector3.ZERO, 0.61)
		for y in [1.35, 2.39]:
			for sign_x in [-1, 1]:
				Geo.drum(self, 0.036, 0.025, Vector3(x + sign_x * 0.31, y, -0.18), Geo.DARK, Sol.AXIS, 6)
		Geo.box(self,Vector3(0.77,0.34,0.33),Vector3(x,2.74,0.045),Geo.DARK)
		Geo.box(self,Vector3(0.52,0.19,0.35),Vector3(x,2.74,0.045),"ffca80",false,Vector3.ZERO,true)
		for i in 3:
			Geo.box(self,Vector3(0.034,0.25,0.36),Vector3(x+(i-1)*0.16,2.74,0.045),Geo.STEEL)
		var stack := Vector3(side*2.39,3.9,3.1)
		Geo.drum(self,0.23,1.36,stack,Geo.STEEL)
		Geo.drum(self,0.26,0.14,stack+Vector3.UP*0.63,Geo.DARK)
		Geo.drum(self,0.24,0.31,stack+Vector3.UP*0.23,Sol.ORANGE)
		_outer_panels(side)
	Geo.label(self, "MOBILE   WORKSHOP     /     01", Vector3(0, 3.34, -0.19), 0.162, Geo.PAINT, 180)

func _lining(side: int) -> void:
	# Leave the ribs and their lamps exposed between the wall panels.
	for bay in 4:
		var z := 1.575 + 2.85 * bay
		Finish.plate(self, Vector3(0.08, 2.55, 2.46), Vector3(side * 2.713, 1.67, z), Finish.CREAM, 0.033)
		Geo.box(self, Vector3(0.02, 0.14, 2.46), Vector3(side * 2.67, 2.57, z), Sol.ORANGE)
		Geo.box(self, Vector3(0.02, 0.034, 2.46), Vector3(side * 2.67, 2.43, z), Sol.INK)
		# Intake grille above the toe rail, below the optional radio shelf.
		Geo.box(self, Vector3(0.035, 0.29, 1.68), Vector3(side * 2.66, 0.71, z), Finish.IRON)
		for slot in 3:
			Geo.box(self, Vector3(0.054, 0.034, 1.56), Vector3(side * 2.64, 0.63 + slot * 0.08, z), Finish.STEEL)
		for end in [-1, 1]:
			for y in [0.53, 2.27]:
				Geo.drum(self, 0.032, 0.02, Vector3(side * 2.67, y, z + end * 1.1), Geo.DARK, Vector3(0, 0, 90), 6)

func _outer_panels(side: int) -> void:
	# Five service covers between the six exterior stanchions.
	for bay in 5:
		var z := 1.41 + 2.3 * bay
		Finish.plate(self, Vector3(0.16, 2.18, 2.07), Vector3(side * 3.046, 1.43, z), Finish.CREAM, 0.068)
		for end in [-1, 1]:
			for y in [0.52, 2.34]:
				Geo.drum(self, 0.054, 0.038, Vector3(side * 3.13, y, z + end * 0.87), Sol.INK, Vector3(0, 0, 90), 6)
		if bay == 2:
			var sign := Geo.group(self, Vector3(side * 3.14, 1.45, z), "FleetMark")
			sign.rotation.y = side * PI / 2
			Sol.badge(sign, Vector3.ZERO, 1.59)
		elif bay == 0 or bay == 4:
			Geo.box(self, Vector3(0.06, 1.02, 1.64), Vector3(side * 3.13, 1.43, z), Geo.DARK)
			for i in 5:
				Geo.box(self, Vector3(0.13, 0.086, 1.52), Vector3(side * 3.17, 1.07 + i * 0.18, z), Finish.STEEL, false, Vector3(0, 0, -side * 24))
		else:
			for i in 3:
				Geo.box(self, Vector3(0.064, 1.12, 0.17), Vector3(side * 3.13, 1.43, z + (i - 1) * 0.42), "b39778")
			Geo.box(self, Vector3(0.06, 0.13, 0.52), Vector3(side * 3.14, 2.19, z), Sol.INK)

func _equipment() -> void:
	for i in 2:
		# The right wall rib crosses this bay at z=3.0. Shallow cabinets
		# sit in front of it with the support rails to either side.
		var crate := Geo.group(self, Vector3(-2.07, 0.48 + i * 0.97, 3.275), "Storage")
		crate.rotation.y = PI
		storage.append(crate)
		Geo.box(crate, Vector3(0.78, 0.91, 1.53), Vector3(-0.13, 0, 0), Finish.CREAM, true)
		for side in [-1, 1]:
			Geo.box(crate, Vector3(0.82, 0.96, 0.12), Vector3(-0.13, 0, side * 0.61), Sol.ORANGE)
			Geo.box(crate, Vector3(0.4, 0.85, 0.11), Vector3(0.47, 0, side * 0.61), Geo.DARK)
		Geo.label(crate, "PACK   /   0%d" % (i + 1), Vector3(-0.53, 0, 0), 0.15, Sol.INK, -90)
	condenser = Geo.group(self, Vector3(-2.11, 1.04, 7.18), "RefineryExtension")
	Geo.box(condenser, Vector3(1, 2.08, 1.72), Vector3.ZERO, Geo.DARK, true)
	for i in 3:
		var z := (i - 1) * 0.5
		Geo.drum(condenser, 0.19, 1.72, Vector3(0.41, 0, z), Geo.EDGE)
		for y in [-0.62, 0.62]:
			Geo.drum(condenser, 0.21, 0.13, Vector3(0.41, y, z), Sol.ORANGE)
		Geo.box(condenser, Vector3(0.02, 0.93, 0.06), Vector3(0.606, 0, z), Geo.LIGHT, false, Vector3.ZERO, true)

func apply_upgrades(state: GameState) -> void:
	for i in storage.size():
		_toggle_module(storage[i], ("pack%d" % (i + 1)) in state.purchased)
	_toggle_module(condenser, "refinery" in state.purchased)

func _toggle_module(module: Node3D, enabled: bool) -> void:
	module.visible = enabled
	for body in module.get_children():
		if body is StaticBody3D:
			body.collision_layer = 1 if enabled else 0

func _ramp() -> void:
	var ramp := Geo.group(self, Vector3.ZERO, "Ramp")
	ramp.rotation.x = -atan(1.08 / 4.0)
	var length := Vector2(4, 1.08).length()
	Geo.box(ramp, Vector3(3.95, 0.18, length), Vector3(0, -0.09, -length / 2), Geo.EDGE, true)
	Geo.box(ramp, Vector3(3.45, 0.04, 3.78), Vector3(0, -0.19, -length / 2), Finish.IRON)
	for i in 8:
		Geo.box(ramp, Vector3(0.08, 0.075, 3.55), Vector3((i - 3.5) * 0.42, -0.22, -length / 2), Geo.STEEL)
	for side in [-1, 1]:
		Geo.box(ramp, Vector3(0.21, 0.09, 3.91), Vector3(side * 1.82, -0.22, -length / 2), Sol.ORANGE)
	Geo.box(ramp, Vector3(3.46, 0.09, 0.88), Vector3(0, -0.29, -2.19), Geo.DARK)
	var fleet_name := Geo.label(ramp, "S U N F I N C H", Vector3(0, -0.34, -2.19), 0.34, Geo.PAINT, 180)
	fleet_name.rotation.x = PI / 2
	for i in 13:
		Geo.box(ramp, Vector3(3.23, 0.014, 0.09), Vector3(0, 0.004, -0.16 - i * 0.31), Geo.STEEL)
	for side in [-1, 1]:
		Geo.box(ramp, Vector3(0.24, 0.12, length), Vector3(side * 1.85, 0.05, -length / 2), Sol.ORANGE, true)
		for i in 9:
			Geo.box(ramp, Vector3(0.25, 0.012, 0.14), Vector3(side * 1.85, 0.11, -0.2 - i * 0.46), Geo.DARK, false, Vector3(0, 20, 0))
	Geo.batch_static(ramp)
