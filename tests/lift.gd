extends "res://tests/play_fixture.gd"

# The vehicle lift, in the yard of "tools/Vehicle lift.cmd": it keeps every part where it belongs, stops for
# anything in its way and lets a player walk upright under the car.
const YARD := preload("res://tools/vehicle_lift_preview.tscn")
const Yard := preload("res://tools/vehicle_lift_preview.gd")
const Art := preload("res://scripts/vehicles/lift_art.gd")
const CAR := Yard.CAR
const ORDER := ["hood", "charger", "drive", "front_bumper", "fan", "wing_l", "wing_r", "windshield",
	"door_l", "door_r", "dash", "computer", "seat_l", "seat_r", "bench", "carpet", "battery_front",
	"battery_middle", "battery_rear", "rear_window", "tailgate", "rear_bumper", "roof", "side_l", "side_r",
	"wheel_fl", "wheel_rl", "wheel_fr", "wheel_rr", "frame"]

var lift: VehicleLift
var car: Vector3

func run() -> void:
	await _stage()
	await _cycles()
	await _button()
	await _in_the_way()
	await _walking()
	await _stage()
	await _hanging_and_apart()
	await _stage()
	await _thrown()
	await _without_a_contract()
	finish()

func _stage() -> void:
	if game:
		game.get_parent().queue_free()
		await process_frame
	var yard := YARD.instantiate() as Yard
	yard.interactive = false
	root.add_child(yard)
	game = yard.game
	player = game.player
	tool = player.tool
	state = game.state
	line = state.line
	parts = game.town.parts
	lift = yard.lift
	car = Yard.CAR_AT
	player.set_physics_process(false)
	tool.set_physics_process(false)
	player.global_position = car + Vector3(6, 0.01, 6)
	await _frames(3)

func _frames(count: int) -> void:
	for i in count:
		await physics_frame

# Until it rests or waits.
func _run_lift() -> void:
	for i in 500:
		await physics_frame
		if not lift.moving() or lift.waiting:
			return

func _car_parts() -> Array:
	return ORDER.map(func(key: String) -> ScrapComponent: return parts[CAR + "/" + key])

# Where everything is, who has it and how far it is undone.
func _record() -> Array:
	return [_car_parts().map(func(part: ScrapComponent) -> Array: return [part.global_transform, part.get_parent()]),
		line.bolts.duplicate(true), line.ready.duplicate(), line.dropped.duplicate(true), line.held]

func _unscrew(key: String) -> bool:
	var part: ScrapComponent = parts[CAR + "/" + key]
	for i in part.bolts.size():
		if not game.town.turn(part, i, 10):
			return false
	return true

func _cycles() -> void:
	check(is_equal_approx(lift.rise, 1.85), "The car goes up 1.85 m: %.2f" % lift.rise)
	check(game.town.turn(parts[CAR + "/hood"], 0, 0.2), "A hood bolt half undone")
	check(_unscrew("door_l") and line.ready.has(CAR + "/door_l"), "The left door is unscrewed and hangs")
	var before := _record()
	var frame: ScrapComponent = parts[CAR + "/frame"]
	var low: Vector3 = frame.global_position
	var missed := 0
	for i in 10:
		for end: float in [1.0, 0.0]:
			if lift.press():
				missed += 1
			await _run_lift()
			if lift.progress != end or not frame.global_position.is_equal_approx(low + Vector3.UP * lift.rise * end):
				missed += 1
	check(missed == 0, "Up and down ten times: %d misses" % missed)
	check(_record() == before, "Every part is back in its exact place, with the same owner and progress")

# The carriage rides all round its post. Nothing that stays where it is may reach into its way,
# and the button on its column is in sight and works at every height.
func _button() -> void:
	var button: FoldButton = lift.buttons[0]
	var standing := Node3D.new()
	Art.posts(standing)
	lift.add_child(standing)
	var pieces := standing.find_children("*", "GeometryInstance3D", true, false)
	pieces.append_array(button.find_children("*", "GeometryInstance3D", true, false))
	var crossed := []
	for side: int in [-1, 1]:
		# From just over the foot plates and their bolts to the carriage's highest place.
		var way := AABB(Vector3(side * Art.POST_X - Art.SLEEVE.x * 0.5, 0.05, -Art.SLEEVE.z * 0.5),
				Vector3(Art.SLEEVE.x, 0.46 + lift.rise - 0.05, Art.SLEEVE.z))
		for piece: GeometryInstance3D in pieces:
			var box := lift.global_transform.affine_inverse() * piece.global_transform * piece.get_aabb()
			# What is inside the carriage all round is the post itself and what is on it.
			var within := (box.position.x >= way.position.x and box.end.x <= way.end.x
					and box.position.z >= way.position.z and box.end.z <= way.end.z)
			if box.intersects(way) and not within:
				crossed.append(box)
	check(pieces.size() > 20 and crossed.is_empty(), "Nothing stands in the carriage's way: %s" % [crossed])
	standing.free()
	player.global_position = car + Vector3(3.3, 0.01, 0)
	var unseen := []
	for amount: float in [0.0, 0.25, 0.5, 0.75, 1.0]:
		lift.progress = amount
		lift.goal = amount
		lift._pose()
		await _frames(2)
		look(button.global_position + Vector3(0.05, 0, 0))
		if tool.target != button:
			unseen.append(amount)
	check(unseen.is_empty(), "The button is aimed at at every height: %s" % [unseen])
	lift.snap(false)
	player.global_position = car + Vector3(6, 0.01, 6)
	await _frames(3)

# No machine of the line: the button answers, and shows its card, with no contract running.
func _without_a_contract() -> void:
	line.contract = null
	lift.snap(false)
	player.global_position = car + Vector3(3.3, 0.01, 0)
	await _frames(3)
	look(lift.buttons[0].global_position + Vector3(0.05, 0, 0))
	check(tool.target == lift.buttons[0], "With no contract the button is still aimed at")
	press_e()
	await _frames(30)
	check(lift.moving() and lift.goal == 1.0, "And it still raises the lift")
	lift.snap(false)

# Thrown under the car in the last moment of a descent: it has no body until it lands.
func _thrown() -> void:
	var id: String = CAR + "/computer"
	var work := []
	work.resize(line.catalog[id].bolts)
	work.fill(1.0)
	line.bolts[id] = work
	line.ready.append(id)
	lift.snap(true)
	await _frames(5)
	check(game.town.pick_up(parts[id]) and line.detached(id), "The driving computer in the hands")
	player.global_position = car + Vector3(2.5, 0.01, 1.3)
	look(car + Vector3(0, 0, 1.3))
	await _frames(3)
	lift.press()
	for i in 500:
		if lift.progress <= 0.2:
			break
		await physics_frame
	var at := lift.progress
	look(car + Vector3(0, 0, 1.3))
	var thrown: bool = tool.throwing.launch()
	var spot: Vector3 = tool.throwing.flights.back().spot.point - car if thrown else Vector3.INF
	check(thrown and absf(spot.x) < 0.95 and absf(spot.z) < 2.1, "Thrown under the car: %s" % spot)
	await _frames(3)
	var said := "The %s is in the way" % parts[id].data.title.to_lower()
	check(not tool.throwing.flights.is_empty() and lift.waiting == said and lift.progress == at,
			"The lift waits while it is still in the air: '%s' at %.2f" % [lift.waiting, lift.progress])
	await _frames(200)
	check(tool.throwing.flights.is_empty() and lift.waiting == said and lift.progress == at
			and absf((parts[id].global_position - car).x) < 0.95 and parts[id].global_position.y < 0.15,
			"It lies under the car and the lift still waits: %s" % (parts[id].global_position - car))
	check(game.town.pick_up(parts[id]) and game.town.drop_at(car + Vector3(14, 0.4, 6)), "It is taken away")
	await _frames(3)
	await _run_lift()
	check(lift.progress == 0.0, "And the lift goes on down")

# The cart hangs on the truck with nothing to bump into, so it is stood on its wheels.
func _move(thing: Node3D, to: Vector3) -> void:
	if thing is Cart:
		thing.stand_at(Transform3D(Basis.IDENTITY, to))
	else:
		thing.global_position = to

func _back(thing: Node3D, was: Transform3D) -> void:
	if thing is Cart:
		thing.go_home()
	else:
		thing.global_transform = was

# The player, the workshop's things and a loose part each stop it, before it starts and halfway.
func _in_the_way() -> void:
	var town: ScrapTown = game.town
	var under := car + Vector3(0, 0.01, 0.4)
	var beside := car + Vector3(1.25, 0.01, 1.9)
	var roof := car + Vector3(0, 1.52, -0.6)
	check(_unscrew("wheel_rr") and town.pick_up(parts[CAR + "/wheel_rr"])
			and town.drop_at(car + Vector3(14, 0.4, 6)), "A wheel is taken off and set down clear of the lift")
	await _frames(60)
	var wheel: ScrapComponent = parts[CAR + "/wheel_rr"]
	var home := player.global_position
	var cases := [["Step out from under the car", player, under, under],
		["Step back from the lift", player, beside, beside],
		["Step off the car first", player, roof, roof + Vector3.UP * lift.rise * 0.5],
		["The ladder is in the way", town.ladder, under, under],
		["The worktable is in the way", town.worktable, under, under],
		["The cart is in the way", town.cart, beside, beside],
		["The wheel is in the way", wheel, beside, beside]]
	for case: Array in cases:
		var thing := case[1] as Node3D
		var was := thing.global_transform
		if thing == wheel:
			wheel.freeze = true
		# Before it starts.
		_move(thing, case[2])
		await _frames(3)
		var before := _record()
		var said := lift.press()
		await _frames(30)
		check(said == case[0] and not lift.moving() and lift.progress == 0.0 and _record() == before,
				"Does not start, '%s': '%s'" % [case[0], said])
		_back(thing, was)
		await _frames(3)
		# Halfway.
		check(lift.press() == "", "Starts with the way free again")
		await _frames(180)
		var at := lift.progress
		_move(thing, case[3])
		await _frames(3)
		at = lift.progress
		before = _record()
		var stayed := thing.global_position
		check(not town.turn(parts[CAR + "/door_r"], 0, 10) and game.hud.message == case[0],
				"A car part says why the lift waits: '%s'" % game.hud.message)
		game.town.notice.emit(case[0])
		await _frames(30)
		check(lift.waiting == case[0] and lift.progress == at and at > 0.3 and at < 0.7
				and _record() == before and thing.global_position == stayed and game.hud.message == case[0],
				"Stops halfway, '%s': '%s' at %.2f" % [case[0], lift.waiting, lift.progress])
		_back(thing, was)
		await _frames(3)
		await _run_lift()
		check(lift.progress == 1.0, "Goes on once the way is free")
		lift.snap(false)
		await _frames(3)
	player.global_position = home
	# A player with an ingot in their hands is a player.
	line.held_iron = 1
	player.global_position = under
	await _frames(3)
	check(lift.press() == "Step out from under the car", "A player holding an ingot stops it")
	line.held_iron = 0
	player.global_position = home
	await _frames(3)

func _walking() -> void:
	# Over the lowered arms.
	player.global_position = car + Vector3(1.27, 0.01, 2.6)
	check(await walk_to(Vector2(car.x + 1.27, car.z - 2.6)) and player.global_position.y < 0.05,
			"The lowered arms are walked over: %s" % (player.global_position - car))
	# The button on the left post, from outside.
	var button: FoldButton = lift.buttons[0]
	player.global_position = car + Vector3(3.3, 0.01, 0)
	await _frames(3)
	look(button.global_position + Vector3(0.05, 0, 0))
	check(tool.target == button, "The button is aimed at from beside the left post")
	press_e()
	await _frames(120)
	check(lift.moving() and lift.goal == 1.0, "E raises the car")
	var wing: ScrapComponent = parts[CAR + "/wing_l"]
	check(not game.town.turn(parts[CAR + "/door_r"], 0, 10) and game.hud.message == "Wait for the lift",
			"Nothing is undone on a moving car")
	check(not game.town.pick_up(parts[CAR + "/door_l"]) and line.held.is_empty()
			and not game.town.access_blocker(wing.id).is_empty(), "Nothing is taken off a moving car")
	var turned := lift.progress
	press_e()
	await _frames(30)
	check(lift.goal == 0.0 and lift.progress < turned, "Pressed again while moving, it turns around")
	press_e()
	await _run_lift()
	check(lift.progress == 1.0, "Up")
	for side: Array in [[Vector3(0, 0, 4), Vector3(0, 0, -4)], [Vector3(3, 0, 0.7), Vector3(-3, 0, 0.7)]]:
		player.global_position = car + side[0] + Vector3.UP * 0.01
		var to: Vector3 = car + side[1]
		check(await walk_to(Vector2(to.x, to.z)) and player.global_position.y < 0.05 and not player.is_crouching,
				"Walks upright under the raised car, from %s: %s" % [side[0], player.global_position - car])
	player.global_position = car + Vector3(6, 0.01, 6)

func _hanging_and_apart() -> void:
	var door: ScrapComponent = parts[CAR + "/door_l"]
	var low := door.global_position
	check(_unscrew("door_l"), "Unscrew the left door")
	lift.press()
	await _run_lift()
	check(door.global_position.is_equal_approx(low + Vector3.UP * lift.rise), "The hanging door rides up")
	check(game.town.pick_up(door) and game.town.drop_at(car + Vector3(14, 0.5, 6)), "And can be taken afterwards")
	var missed: Array[String] = []
	var spot := 0
	for i in ORDER.size():
		var key: String = ORDER[i]
		if key == "door_l":
			continue
		# Some with the car up, some with it down.
		lift.snap(i % 2 == 0)
		await _frames(2)
		var id: String = CAR + "/" + key
		if not (_unscrew(key) and game.town.pick_up(parts[id])
				and game.town.drop_at(car + Vector3(9 + spot % 8 * 1.6, 0.8, -3 + spot / 8 * 2.5))):
			missed.append(key)
			break
		spot += 1
		await _frames(2)
	check(missed.is_empty(), "The whole car comes apart, up and down: %s" % [missed])
	lift.snap(false)
	await _frames(90)
	var empty: Array = _record()
	lift.press()
	await _run_lift()
	var up := lift.progress
	lift.press()
	await _run_lift()
	check(up == 1.0 and lift.progress == 0.0 and _record() == empty,
			"With the car gone the arms still go up and down: '%s'" % lift.waiting)
