extends Node3D

# Scenery starts beyond the perimeter. All beams are static, with one batch
# per finish. A second layout places a tank farm on the skyline. A map lays
# the same shapes out by name, in Sol's own paint.
const Sol := preload("res://scripts/salvage/washer_casing.gd")
const Crane := preload("res://scripts/sites/crane.gd")

# Rusted, as the abandoned works on the desert skyline.
var frame := "493f36"
var iron := "312e29"
var rust := "815235"
var tank := "74675a"
var ring := "b9ac94"

func build(tank_farm: bool) -> void:
	if tank_farm:
		_tower(Vector3(-33,0,-46), 15)
		_conveyor(Vector3(-32,14,-46), Vector3(-72,10,-46))
		_tanks(Vector3(29,0,-47))
		_stacks(Vector3(52,0,-16))
	else:
		_tower(Vector3(-35,0,-45), 19)
		_conveyor(Vector3(-36,17,-45), Vector3(-70,9,-45))
		_tower(Vector3(33,0,-44), 15)
		_conveyor(Vector3(32,14,-44), Vector3(69,26,-44))
		_stacks(Vector3(-53,0,9))
	_tanks(Vector3(-27,0,47))
	_tower(Vector3(31,0,48), 16)
	_conveyor(Vector3(31,15,48), Vector3(66,10,48))
	_settle()

# The company's own works, from a map's rows: ["hall", place, degrees, size, lettered],
# ["tower", place, height], ["conveyor", from, to], ["tanks", place], ["stacks", place],
# ["crane", place, height, degrees] and ["lamp", place, height, degrees].
func lay(rows: Array) -> void:
	frame = "8d8a80"
	iron = "55544f"
	rust = Sol.ORANGE
	tank = "c2ad8c"
	ring = "e1d6be"
	for row: Array in rows:
		match row[0]:
			"hall": _hall(row[1], row[2], row[3], row[4])
			"tower": _tower(row[1], row[2])
			"conveyor": _conveyor(row[1], row[2])
			"tanks": _tanks(row[1])
			"stacks": _stacks(row[1])
			"crane": _crane(row[1], row[2], row[3])
			"lamp": _lamp(row[1], row[2], row[3])
	_settle()

func _settle() -> void:
	Geo.batch_static(self)
	for child: GeometryInstance3D in find_children("*", "GeometryInstance3D", true, false):
		child.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

# A clad works hall with its front at local +Z: lit windows, the company's orange band and,
# where lettered, its name.
func _hall(base: Vector3, degrees: float, size: Vector3, lettered: bool) -> void:
	var turn := Basis(Vector3.UP, deg_to_rad(degrees))
	var yaw := Vector3(0, degrees, 0)
	var w := size.x
	var h := size.y
	var front := size.z * 0.5
	var put := func(box: Vector3, at: Vector3, color: String, lit := false) -> void:
		Geo.box(self, box, base + turn * at, color, false, yaw, lit)
	put.call(size, Vector3(0, h * 0.5, 0), tank)
	put.call(Vector3(w + 0.3, 2.0, size.z + 0.3), Vector3(0, 1.0, 0), iron)
	put.call(Vector3(w + 0.15, 0.6, size.z + 0.15), Vector3(0, h - 3.4, 0), rust)
	put.call(Vector3(w + 0.8, 0.5, size.z + 0.8), Vector3(0, h + 0.25, 0), iron)
	var bays := maxi(2, roundi(w / 5.0))
	for i in bays + 1:
		var x := w * (float(i) / bays - 0.5)
		put.call(Vector3(0.45, h, 0.35), Vector3(x, h * 0.5, front + 0.05), frame)
	for i in bays:
		var x := w * ((i + 0.5) / bays - 0.5)
		for y: float in ([2.9, h - 4.9] if h > 9.5 else [2.9]):
			put.call(Vector3(w / bays - 1.5, 1.15, 0.1), Vector3(x, y, front + 0.02), iron)
			put.call(Vector3(w / bays - 1.8, 0.85, 0.1), Vector3(x, y, front + 0.06), "ffd9a0", true)
	for i in 3:
		put.call(Vector3(3.0, 1.3, 2.6), Vector3(w * 0.27 * (i - 1), h + 1.1, -1.0), frame)
		put.call(Vector3(2.4, 0.2, 2.0), Vector3(w * 0.27 * (i - 1), h + 1.85, -1.0), iron)
	if not lettered:
		return
	put.call(Vector3(w * 0.66, 2.5, 0.2), Vector3(0, h - 1.55, front + 0.25), ring)
	# The logo and the name are sized together, to sit side by side on the plate.
	var letters := w * 0.66 / 12.0
	var sign := Geo.group(self, base + turn * Vector3(-4.7 * letters, h - 1.55, front + 0.37), "Badge")
	sign.rotation = turn.get_euler()
	Sol.badge(sign, Vector3.ZERO, 1.5 * letters)
	Geo.label(self, "SOL CORPORATION", base + turn * Vector3(0.9 * letters, h - 1.55, front + 0.37), letters, Sol.INK, degrees)

func _crane(base: Vector3, height: float, degrees: float) -> void:
	var crane := Crane.new()
	crane.name = "Crane"
	add_child(crane)
	crane.position = base
	crane.build(height, degrees, frame, iron, rust)

# A yard light: a mast with three floodlights on a bar, turned to face local +Z.
func _lamp(base: Vector3, height: float, degrees: float) -> void:
	var turn := Basis(Vector3.UP, deg_to_rad(degrees))
	var yaw := Vector3(0, degrees, 0)
	var put := func(box: Vector3, at: Vector3, color: String, lit := false) -> void:
		Geo.box(self, box, base + turn * at, color, false, yaw, lit)
	put.call(Vector3(0.7, 0.4, 0.7), Vector3(0, 0.2, 0), iron)
	put.call(Vector3(0.22, height, 0.22), Vector3(0, height * 0.5, 0), frame)
	put.call(Vector3(0.26, 0.3, 0.26), Vector3(0, 1.2, 0), rust)
	put.call(Vector3(2.2, 0.14, 0.14), Vector3(0, height, 0.1), iron)
	for x: float in [-0.8, 0.0, 0.8]:
		put.call(Vector3(0.56, 0.4, 0.3), Vector3(x, height - 0.05, 0.3), iron)
		put.call(Vector3(0.46, 0.3, 0.06), Vector3(x, height - 0.05, 0.46), "fff2ce", true)

func _beam(a: Vector3, b: Vector3, width: float, color := "") -> void:
	var beam := Geo.box(self, Vector3(width,width,a.distance_to(b)), (a+b)*0.5, color if color else frame)
	beam.look_at_from_position(beam.position,b,Vector3.UP if a.x != b.x or a.z != b.z else Vector3.RIGHT)

func _tower(base: Vector3, h: float) -> void:
	for side in [-1,1]:
		for z in [-2,2]:
			var foot := base + Vector3(side*2.35,0,z)
			_beam(foot,foot + Vector3.UP*h,0.42,iron)
			for i in 3:
				_beam(foot+Vector3.UP*h*i/3.0,foot+Vector3(-side*4.7,h*(i+1)/3.0,0),0.18)
	for y in [h*0.33,h*0.67,h-0.8,h+2.7]:
		Geo.box(self,Vector3(6.6,0.36,5.7),base+Vector3.UP*y,iron)
		for j in 2:
			Geo.box(self,Vector3(6.6,0.09,0.09),base+Vector3(0,y+0.58+j*0.51,2.77),rust)
		for j in 6:
			Geo.box(self,Vector3(0.08,1.1,0.08),base+Vector3(-3.23+1.29*j,y+0.55,2.77),frame)
	Geo.box(self,Vector3(5,2.9,4.6),base+Vector3(0,h+0.8,0),rust)
	for j in 5:
		Geo.box(self,Vector3(0.73,0.99,4.64),base+Vector3(-1.83+0.89*j,h+1.33,0),iron)
	for i in 3:
		Geo.box(self,Vector3(0.13,3+i,0.13),base+Vector3(i*0.7-1,h+3.1,0),frame)
	Geo.box(self,Vector3(0.24,0.26,0.24),base+Vector3(0.4,h+5.65,0),"ff5a20",false,Vector3.ZERO,true)

func _conveyor(a: Vector3, b: Vector3) -> void:
	for z: int in [-1,1]:
		for h in [0.0,1.95,2.58]:
			var offset := Vector3(0,h,z)
			_beam(a+offset,b+offset,0.11 if h > 2.0 else 0.26,iron)
		for i in 18:
			var p := a.lerp(b,i/18.0)+Vector3.BACK*z
			var q := a.lerp(b,(i+1)/18.0)+Vector3.BACK*z
			_beam(p,p+Vector3.UP*2.6,0.12)
			_beam(p+Vector3.UP*2*(i%2),q+Vector3.UP*2*((i+1)%2),0.15)
	_beam(a+Vector3.UP*0.41,b+Vector3.UP*0.41,0.95,rust)
	var pivot := a.lerp(b,0.61)
	for x: int in [-1,1]:
		var foot := pivot+Vector3.RIGHT*x
		_beam(foot,Vector3(foot.x,0,foot.z),0.35)
		for j in 5:
			_beam(foot-Vector3.UP*3*j,foot-Vector3(x*2,3+3*j,0),0.17)

func _stacks(base: Vector3) -> void:
	for j in 3:
		var h := 17.0 + j*3
		var p := base + Vector3(0,0,j*6)
		Geo.drum(self,1.64,h,p+Vector3.UP*h/2,frame,Vector3.ZERO,14,0.64)
		for i in 3:
			Geo.drum(self,1.27,0.9,p+Vector3.UP*(h-1-2*i),rust if i%2 else ring)

func _tanks(base: Vector3) -> void:
	for i in 4:
		var p := base+Vector3.RIGHT*i*6.7
		Geo.drum(self,3,11,p+Vector3.UP*5.5,tank,Vector3.ZERO,24)
		Geo.drum(self,3.15,1.3,p+Vector3.UP*11.6,iron,Vector3.ZERO,24,0.5)
		for j in 4:
			Geo.drum(self,3.05,0.16,p+Vector3.UP*(2+2.6*j),frame,Vector3.ZERO,24)
		Geo.box(self,Vector3(0.3,13,0.3),p+Vector3(1,6.5,-2.9),iron)
	Geo.box(self,Vector3(22,0.75,1.16),base+Vector3(11,13,-2.9),frame)
