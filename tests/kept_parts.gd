extends "res://tests/play_fixture.gd"

# What is on the racks stays the player's: through jobs, the Sol yard and a restart, made straight from
# the component libraries, never counted for the next job and only as much as the racks hold. Also the
# save that keeps it. Only the test's own files are used.
const Kept := preload("res://scripts/factory/kept_stock.gd")
const CONTRACTS := preload("res://data/contracts.tres")
const YARD := preload("res://data/maps/sol_yard.tres")
const STREET := preload("res://data/maps/street.tres")

var sol := folder + "/sol.json"

func _initialize() -> void:
	# Each move builds its own scene. Give it the same isolated files.
	node_added.connect(func(node: Node):
		if node.scene_file_path == PLOT.resource_path:
			node.interactive = false
			node.plot_path = slot
			node.save_path = sol)
	super()

func run() -> void:
	var layout := PlotLayout.new()
	layout.build_street()
	check(layout.save(slot).is_empty(), "Save an isolated street")
	_save_file()
	await _every_kind()
	await _corner()
	await _quitting()
	await _two_jobs()
	await _hands_full_rack()
	await _room_for_iron()
	await _room_for_components()
	for extra: String in ["", ".old"]:
		if FileAccess.file_exists(sol + extra):
			DirAccess.remove_absolute(sol + extra)
	finish()

func _write(text: String) -> void:
	var file := FileAccess.open(sol, FileAccess.WRITE)
	file.store_string(text)
	file.close()

# A save with this many ingots and components of each kind, their places left to the game.
func _stocked(iron: int, kinds: Dictionary, jobs := 1) -> void:
	var entries := []
	for kind: String in kinds:
		for i in kinds[kind]:
			entries.append({"kind": kind, "place": []})
	var data := {"version": 4, "iron": iron, "components": entries}
	if jobs:
		data.jobs = {"One house": jobs}
	_write(JSON.stringify(data))

# A fresh start of the game. With a finished job in the save it opens in the Sol yard.
func _reopen() -> void:
	paused = false
	await restore()
	current_scene = game

func _adopt(old: int) -> bool:
	for i in 6:
		await physics_frame
	if current_scene.get_instance_id() == old:
		return false
	game = current_scene
	player = game.player
	tool = player.tool
	state = game.state
	line = state.line
	parts = game.town.parts
	player.set_physics_process(false)
	tool.set_physics_process(false)
	await physics_frame
	await physics_frame
	return true

# On to the street, whether or not the board would let the job be taken.
func _job() -> void:
	var old := game.get_instance_id()
	game._leave(STREET, CONTRACTS.opening)
	check(await _adopt(old), "A job starts")

func _finish() -> bool:
	game.use_station(game.get_node("Crawler/ContractButton"))
	var old := game.get_instance_id()
	game.contract_screen.confirm.pressed.emit()
	return await _adopt(old)

# Kind and place of everything on the parts rack, in one order.
func _on_rack() -> Array:
	var found := line.racked_parts.keys().map(func(id: String) -> String:
		var place: Array = line.racked_parts[id]
		return "%s %d %d %d" % [Kept.kind_of(line.catalog[id]), place[0], place[1], place[2]])
	found.sort()
	return found

# Every part on the rack is one body under the rack, and nowhere else.
func _one_owner() -> bool:
	var rack: WorkshopRack = game.town.component_rack
	var bodies := rack.get_children().filter(func(child: Node) -> bool:
		return child is ScrapComponent and not child.is_queued_for_deletion())
	return bodies.size() == line.racked_parts.size() and line.racked_parts.keys().all(func(id: String) -> bool:
		return (parts[id].get_parent() == rack and parts[id].visible and line.held != id and id not in line.carted
			and id not in line.ready and line.detached(id)))

func _save_file() -> void:
	var save := SolSave.new(sol)
	_write('{"version":4}')
	save.read()
	check(save.found and save.credits == 0 and save.iron == 0 and save.components.is_empty() and save.size == 0
		and save.player_name() == "" and save.start_state() == {"signed": false, "fridge": "open", "lines_ended": false},
		"A save with every section missing is read, and the start is at its beginning")
	_write('{"version":4,"jobs":{"One house":1},"drone":{"frame":2},"money":{"credits":5}}')
	save = SolSave.new(sol)
	save.read()
	check(save.credits == 5 and save.start_state() == {"signed": true, "fridge": "done", "lines_ended": true},
		"With a finished job in the save the start is over")
	check(save.set_player_name("Ana").is_empty() and save.set_start_state({"fridge": "skipped"}).is_empty(),
		"The name and the start can be written")
	save = SolSave.new(sol)
	save.read()
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(sol))
	check(data.drone == {"frame": 2.0} and save.player_name() == "Ana" and save.start_state().fridge == "skipped"
		and save.start_state().signed and save.credits == 5, "A section this game does not know is still there after writing")
	for text: String in ['{"version":4,"components":[{"kind":"motor"}]}', '{"version":4,"money":[]}',
			'{"version":4,"iron":-1}', '{"version":4,"name":7}']:
		_write(text)
		save = SolSave.new(sol)
		save.read()
		check(not save.found and "unreadable" in save.read_error and not save.pay(1).contains("Could not")
			and FileAccess.get_file_as_string(sol) == text, "A broken section leaves the file alone: " + text)
	var old := '{"version":3,"credits":200,"paid":0,"iron_sold":0,"upgrades":[],"contract":{}}'
	_write(old)
	save = SolSave.new(sol)
	save.read()
	check(not save.found and not FileAccess.file_exists(sol) and FileAccess.get_file_as_string(sol + ".old") == old
		and save.credits == 0, "A version 3 save is set aside")
	DirAccess.remove_absolute(sol + ".old")

func _kinds() -> Array:
	var kinds := []
	for library: Resource in [Kept.Appliances, Kept.Vehicles]:
		for kind: String in library.components:
			if WorkshopRack.Slots.accepts(library.component(kind)):
				kinds.append(kind)
	return kinds

# Every kind that comes off whole can be kept, seen, taken and put back, on a job and in the yard.
func _every_kind() -> void:
	var kinds := _kinds()
	check(kinds.size() == 15 and kinds.all(func(kind: String) -> bool: return SolSave.price_of(kind) > 0),
		"All %d kinds of component have a price" % kinds.size())
	var street := PlotLayout.new()
	street.build_street()
	var found := street.catalog().values().filter(func(spec: Dictionary) -> bool:
		return WorkshopRack.Slots.accepts(spec) and SolSave.price_of(Kept.kind_of(spec)) == 0)
	check(found.is_empty(), "and so does every component standing on the street")
	var each := {}
	for kind: String in kinds:
		each[kind] = 1
	_stocked(3, each)
	await _reopen()
	check(game.map == YARD and line.racked_parts.size() == 15 and line.racked_iron == 3 and _one_owner(),
		"One of each lies on the rack in the yard, with 3 ingots")
	var id: String = line.racked_parts.keys()[0]
	player.global_position = parts[id].global_position + Vector3(-1.2, -parts[id].global_position.y + 0.02 + game.town.crawler.global_position.y, 0)
	await physics_frame
	look(parts[id].global_position)
	press_e()
	check(tool.stowed() and tool.target != parts[id] and line.held.is_empty() and line.racked_parts.has(id),
		"In the yard nothing on the rack is aimed at or taken")
	var before := _on_rack()
	await _job()
	check(_on_rack() == before and _one_owner(), "They lie where they did on the job")
	var rack: WorkshopRack = game.town.component_rack
	var bad := []
	for key: String in line.racked_parts.keys():
		var place: Array = line.racked_parts[key]
		var part: ScrapComponent = parts[key]
		var centre := WorkshopRack.Slots.center(place, WorkshopRack.Slots.size_of(line.catalog[key]))
		var drawn := part.find_children("*", "MeshInstance3D", true, false).size()
		if not (drawn and game.town.pick_up(part) and line.held == key and part.bundle.get_parent() == game.town.hand
				and not line.accept_component(key) and line.waste_destination(key) == ""
				and rack.store(game.town, {"collider": rack, "position": rack.to_global(centre)})
				and line.racked_parts[key][0] == place[0]):
			bad.append(line.catalog[key].title)
	check(bad.is_empty() and _one_owner(), "Each is drawn, taken in the hands and put back, never shredded or burned: %s" % [bad])

func _corner() -> void:
	_stocked(0, {"motherboard": 10})
	await _reopen()
	await _job()
	var lacking := line.still_missing()
	check(line.racked_parts.size() == 10 and line.job.components == 37 and lacking.components == 37
		and lacking.kinds["Motherboard"] == 12, "With ten kept motherboards the corner starts at 0 of 37")

# Closing the game in the middle of a job brings back what it began with.
func _quitting() -> void:
	_stocked(4, {"motherboard": 2, "battery_pack": 1})
	await _reopen()
	await _job()
	var before := _on_rack()
	var bytes := FileAccess.get_file_as_bytes(sol)
	var id: String = line.racked_parts.keys()[0]
	check(game.town.pick_up(parts[id]) and game.town.drop_at(Vector3(-15, 0.3, -62)) and line.take_iron(true),
		"On a job a kept part and an ingot are moved")
	await _reopen()
	check(game.map == YARD and _on_rack() == before and line.racked_iron == 4 and state.refined.metal == 4
		and FileAccess.get_file_as_bytes(sol) == bytes, "Closed in the middle of it, the truck is as the job began")

# The same parts through two jobs and a restart.
func _two_jobs() -> void:
	DirAccess.remove_absolute(sol)
	await _reopen()
	var wanted := {}
	for id: String in line.catalog:
		if line.is_valuable(id) and not wanted.has(line.catalog[id].title):
			wanted[line.catalog[id].title] = id
	check(rack_components(wanted.values().slice(0, 4)), "Take four components of the street")
	line.racked_iron = 2
	state.refined.metal = 3
	line.slots[0].ingot = true
	var loose: String = wanted.values()[5]
	rack_components([loose])
	check(game.town.pick_up(parts[loose]) and game.town.drop_at(Vector3(-15, 0.3, -62)), "A sixth lies on the ground")
	var held: String = wanted.values()[4]
	rack_components([held])
	check(game.town.pick_up(parts[held]) and line.held == held, "A fifth is in the hands")
	iron_job(0)
	game.use_station(game.get_node("Crawler/ContractButton"))
	check("on the rack or in your hands come with you" in game.contract_screen.body.text,
		"FINISH says what comes along: " + game.contract_screen.body.text)
	game._close_screen()
	check(await _finish(), "FINISH")
	var first := _on_rack()
	check(game.save.components.size() == 5 and first.size() == 5 and game.save.iron == 3 and line.racked_iron == 3
		and _one_owner(), "Five components and three ingots are kept, the one on the ground is not")
	await _reopen()
	check(_on_rack() == first and line.racked_iron == 3, "After a restart they lie in the same places")
	await _job()
	check(_on_rack() == first and line.racked_iron == 3 and state.refined.metal == 3 and line.melted == 0 and _one_owner(),
		"and at the next job")
	iron_job(0)
	check(await _finish() and _on_rack() == first and game.save.iron == 3 and game.save.components.size() == 5,
		"A second job later they are the same five, in the same places")
	check(game.save.jobs == {"One house": 2}, "Both jobs are counted")

# A part in the hands that the full rack has no room for is named before it is left behind.
func _hands_full_rack() -> void:
	DirAccess.remove_absolute(sol)
	await _reopen()
	var spare: String = line.catalog.keys().filter(func(id: String) -> bool: return line.is_valuable(id))[0]
	check(rack_components([spare]) and game.town.pick_up(parts[spare]), "A component in the hands")
	var spec: Dictionary = line.catalog[spare]
	var size := WorkshopRack.Slots.size_of(spec)
	var filled := 0
	while filled < 2000:
		var place := Kept._free_place(line.racked_parts, line.catalog, size)
		if not place:
			break
		line.catalog["fill/%d" % filled] = spec
		line.racked_parts["fill/%d" % filled] = place
		filled += 1
	check(Kept.left_in_hand(line) == spec.title and Kept.components(line).size() == filled,
		"With the rack full the part in the hands is not kept, and is named")
	iron_job(0)
	game.use_station(game.get_node("Crawler/ContractButton"))
	check("The rack is full: the %s in your hands stays behind." % spec.title.to_lower() in game.contract_screen.body.text,
		"and FINISH says so: " + game.contract_screen.body.text)
	game._close_screen()

func _board() -> ContractBoard:
	return game.board

func _room_for_iron() -> void:
	_stocked(10, {})
	await _reopen()
	check(not _board().open and _board().prompt() == "Room for 44 more ingots, this job needs 45. Sell first.",
		"Ten ingots leave no room: " + _board().prompt())
	var old := game.get_instance_id()
	game.use_station(_board())
	check(not await _adopt(old), "and the job is not taken")
	_stocked(9, {})
	await _reopen()
	check(_board().open, "With nine there is just room")
	old = game.get_instance_id()
	game.use_station(_board())
	check(await _adopt(old) and line.contract != null and line.racked_iron == 9, "The job is taken")
	for i in 45:
		if line.ready_iron:
			line.take_iron(false)
			line.put_iron(true)
		line.scrap = ScrapLine.SCRAP_PER_INGOT
		line.press_furnace()
		line.advance(60.0)
	check(rack_components() and line.job_met() and await _finish() and game.save.iron == 54 and line.racked_iron == 54,
		"and finished, with a full iron rack")

func _room_for_components() -> void:
	DirAccess.remove_absolute(sol)
	await _reopen()
	var job := line.job
	var catalog := line.catalog.duplicate()
	var save := SolSave.new("")
	while save.components.size() < 200:
		save.components.append({"kind": "compressor", "place": []})
		if Kept.refusal(save, job, catalog):
			break
	var fits := save.components.size() - 1
	check(fits > 0 and fits < 199, "%d kept compressors leave room for the street, one more does not" % fits)
	_stocked(0, {"compressor": fits + 1})
	await _reopen()
	check(not _board().open and _board().prompt() == "No room on the rack for this job's 37 components. Sell first.",
		"The board refuses it: " + _board().prompt())
	_stocked(0, {"compressor": fits})
	await _reopen()
	check(_board().open, "With one compressor less it is offered")
	var old := game.get_instance_id()
	game.use_station(_board())
	check(await _adopt(old) and rack_components() and line.still_missing().components == 0,
		"and all 37 fit beside the kept ones")
	for i in line.job.minimum_iron:
		if line.ready_iron:
			line.take_iron(false)
			line.put_iron(true)
		line.scrap = ScrapLine.SCRAP_PER_INGOT
		line.press_furnace()
		line.advance(60.0)
	check(await _finish() and game.save.components.size() == fits + 37 and line.racked_parts.size() == fits + 37,
		"The job is finished and everything stays")
