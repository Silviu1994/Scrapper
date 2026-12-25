extends Node3D

# Scenery starts beyond the perimeter. All beams are static, with one batch
# per finish. A second layout places a tank farm on the skyline.
const FRAME := "493f36"
const IRON := "312e29"
const RUST := "815235"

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
	Geo.batch_static(self)
	for child in get_children():
		if child is GeometryInstance3D:
			child.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func _beam(a: Vector3, b: Vector3, width: float, color := FRAME) -> void:
	var beam := Geo.box(self, Vector3(width,width,a.distance_to(b)), (a+b)*0.5, color)
	beam.look_at_from_position(beam.position,b,Vector3.UP if a.x != b.x or a.z != b.z else Vector3.RIGHT)

func _tower(base: Vector3, h: float) -> void:
	for side in [-1,1]:
		for z in [-2,2]:
			var foot := base + Vector3(side*2.35,0,z)
			_beam(foot,foot + Vector3.UP*h,0.42,IRON)
			for i in 3:
				_beam(foot+Vector3.UP*h*i/3.0,foot+Vector3(-side*4.7,h*(i+1)/3.0,0),0.18)
	for y in [h*0.33,h*0.67,h-0.8,h+2.7]:
		Geo.box(self,Vector3(6.6,0.36,5.7),base+Vector3.UP*y,IRON)
		for j in 2:
			Geo.box(self,Vector3(6.6,0.09,0.09),base+Vector3(0,y+0.58+j*0.51,2.77),RUST)
		for j in 6:
			Geo.box(self,Vector3(0.08,1.1,0.08),base+Vector3(-3.23+1.29*j,y+0.55,2.77),FRAME)
	Geo.box(self,Vector3(5,2.9,4.6),base+Vector3(0,h+0.8,0),RUST)
	for j in 5:
		Geo.box(self,Vector3(0.73,0.99,4.64),base+Vector3(-1.83+0.89*j,h+1.33,0),IRON)
	for i in 3:
		Geo.box(self,Vector3(0.13,3+i,0.13),base+Vector3(i*0.7-1,h+3.1,0),FRAME)
	Geo.box(self,Vector3(0.24,0.26,0.24),base+Vector3(0.4,h+5.65,0),"ff5a20",false,Vector3.ZERO,true)

func _conveyor(a: Vector3, b: Vector3) -> void:
	for z: int in [-1,1]:
		for h in [0.0,1.95,2.58]:
			var offset := Vector3(0,h,z)
			_beam(a+offset,b+offset,0.11 if h > 2.0 else 0.26,IRON)
		for i in 18:
			var p := a.lerp(b,i/18.0)+Vector3.BACK*z
			var q := a.lerp(b,(i+1)/18.0)+Vector3.BACK*z
			_beam(p,p+Vector3.UP*2.6,0.12)
			_beam(p+Vector3.UP*2*(i%2),q+Vector3.UP*2*((i+1)%2),0.15)
	_beam(a+Vector3.UP*0.41,b+Vector3.UP*0.41,0.95,RUST)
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
		Geo.drum(self,1.64,h,p+Vector3.UP*h/2,FRAME,Vector3.ZERO,14,0.64)
		for i in 3:
			Geo.drum(self,1.27,0.9,p+Vector3.UP*(h-1-2*i),RUST if i%2 else "b9ac94")

func _tanks(base: Vector3) -> void:
	for i in 4:
		var p := base+Vector3.RIGHT*i*6.7
		Geo.drum(self,3,11,p+Vector3.UP*5.5,"74675a",Vector3.ZERO,24)
		Geo.drum(self,3.15,1.3,p+Vector3.UP*11.6,IRON,Vector3.ZERO,24,0.5)
		for j in 4:
			Geo.drum(self,3.05,0.16,p+Vector3.UP*(2+2.6*j),FRAME,Vector3.ZERO,24)
		Geo.box(self,Vector3(0.3,13,0.3),p+Vector3(1,6.5,-2.9),IRON)
	Geo.box(self,Vector3(22,0.75,1.16),base+Vector3(11,13,-2.9),FRAME)
