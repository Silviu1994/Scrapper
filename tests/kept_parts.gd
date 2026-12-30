extends "res://tests/play_fixture.gd"

# What is on the racks stays the player's: through jobs, the Sol yard and a restart, made straight from
# the component libraries, never counted for the next job and only as much as the racks hold. Also the
# save that keeps it. Only the test's own files are used.
const Kept := preload("res://scripts/factory/kept_stock.gd")
const JobRule := preload("res://scripts/factory/job_rule.gd")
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
	await _own_left()
	await _room_for_iron()
	await _room_for_components()
	await _no_place()
	await _own_size()
	await _capped_streets()
	await _capped_job()
	_nothing_to_sell()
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
	await to_yard()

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

# On to the street, whether or not the seat would let the job be taken.
func _job() -> void:
	var old := game.get_instance_id()
	game._leave(STREET, CONTRACTS.opening)
	check(await _adopt(old), "A job starts")

func _finish() -> bool:
	game.use_station(game.get_node("Crawler/ContractButton"))
	game.contract_screen.confirm.pressed.emit()
	await physics_frame
	var old := game.get_instance_id()
	return line.contract == null and await drive("Sol yard") and await _adopt(old)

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
			# The mining truck shares the appliance pump, which is one kind.
			if not kind in kinds and WorkshopRack.Slots.accepts(library.component(kind)):
				kinds.append(kind)
	return kinds

# What is wrong with a component: Sol must pay for it, a library must name it and the rack must take it.
func _lacks(spec: Dictionary) -> String:
	var kind := Kept.kind_of(spec)
	var loose := Kept.spec_for(kind, "kept_0/" + kind)
	var missing := []
	if SolSave.price_of(kind) <= 0:
		missing.append("a price")
	if Kept.title_of(kind) in ["", kind]:
		missing.append("a name")
	if loose.is_empty() or Kept._free_place({}, {}, WorkshopRack.Slots.size_of(loose)).is_empty():
		missing.append("a place on the rack")
	return "" if missing.is_empty() else "%s '%s' has not %s" % [spec.title, kind, ", ".join(missing)]

# Everything any library or recipe can give, with no count of kinds to keep up to date.
func _every_component() -> void:
	var specs := []
	for library: Resource in [Kept.Appliances, Kept.Vehicles]:
		for kind: String in library.components:
			var part: Dictionary = library.component(kind)
			if WorkshopRack.Slots.accepts(part):
				specs.append(part.merged({"module": kind}))
	var street := PlotLayout.new()
	street.build_street()
	var catalogs := [street.catalog(), appliances().catalog()]
	for file in ResourceLoader.list_directory("res://data/objects"):
		if file.ends_with(".tres"):
			var recipe := load("res://data/objects/" + file) as ModularObject
			if recipe:
				var mounted := {}
				recipe.mount(mounted, "recipe", Vector3.ZERO, 0.0)
				catalogs.append(mounted)
	for catalog: Dictionary in catalogs:
		specs.append_array(catalog.values().filter(func(spec: Dictionary) -> bool:
			return WorkshopRack.Slots.accepts(spec)))
	var wrong := {}
	for spec: Dictionary in specs:
		var said := _lacks(spec)
		if said:
			wrong[said] = true
	check(specs.size() > 100 and wrong.is_empty(),
		"Every component there is has a price, a name and a rack place: %s" % [wrong.keys()])

# Every kind that comes off whole can be kept, seen, taken and put back, on a job and in the yard.
func _every_kind() -> void:
	var kinds := _kinds()
	_every_component()
	# The largest first, as a player packs them: only the bottom shelf is deep enough for some.
	var bulk := func(kind: String) -> float:
		var size := WorkshopRack.Slots.size_of(Kept.spec_for(kind, "kept_0/" + kind))
		return size.x * size.y * size.z
	kinds.sort_custom(func(a: String, b: String) -> bool: return bulk.call(a) > bulk.call(b))
	var each := {}
	for kind: String in kinds:
		each[kind] = 1
	_stocked(3, each)
	await _reopen()
	check(game.map == YARD and line.racked_parts.size() == kinds.size() and line.racked_iron == 3 and _one_owner(),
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
	check(Kept.left_in_hand(line) == spec.title and Kept.components(line, game.save).size() == filled,
		"With the rack full the part in the hands is not kept, and is named")
	iron_job(0)
	game.use_station(game.get_node("Crawler/ContractButton"))
	check("The rack is full: the %s in your hands stays behind." % spec.title.to_lower() in game.contract_screen.body.text,
		"and FINISH says so: " + game.contract_screen.body.text)
	game._close_screen()

# What the player brought from an earlier job and left off the rack is named at FINISH: it stays behind.
func _own_left() -> void:
	_stocked(0, {"compressor": 3})
	await _reopen()
	await _job()
	iron_job(0)
	var own: Array = line.racked_parts.keys()
	var title: String = line.catalog[own[0]].title.to_lower()
	var said := func() -> String:
		game.use_station(game.get_node("Crawler/ContractButton"))
		var text: String = game.contract_screen.body.text
		game._close_screen()
		return text
	check(not "your own" in said.call().to_lower(), "With all on the rack FINISH names none of them")
	check(game.town.pick_up(parts[own[0]]) and game.town.drop_at(Vector3(20, 0.3, -52)), "One is left on the ground")
	check("Your own %s is not on the rack and stays behind." % title in said.call(), "One is named: " + said.call())
	check(game.town.pick_up(parts[own[1]]) and line.load_cart(), "Another is on the cart")
	check("2 of your own components are not on the rack and stay behind." in said.call()
		and Kept.components(line, game.save).size() == 1, "Two are counted, and only the third is kept: " + said.call())

# Kept, but with no place: too many for the rack, and a kind no library has. It stays the player's through a
# job and a sale.
func _no_place() -> void:
	_stocked(0, {"compressor": 40})
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(sol))
	data.components.append({"kind": "traction_motor", "place": [0, 0, 0, "unit"]})
	data.components.append({"kind": "traction_motor", "place": []})
	_write(JSON.stringify(data))
	await _reopen()
	var aboard := line.racked_parts.size()
	check(aboard > 0 and aboard < 40 and game.save.components.size() == 42, "Not all of 42 kept things find a place")
	await _job()
	iron_job(0)
	check(await _finish() and game.save.count_of("compressor") == 40 and game.save.count_of("traction_motor") == 2,
		"FINISH keeps what had no place")
	game.use_station(game.booth)
	game.booth_screen.sell_page.rows["compressor"].one.pressed.emit()
	check(game.save.count_of("compressor") == 39 and game.save.count_of("traction_motor") == 2
		and game.booth_screen.sell_page.status.text.begins_with("Sold 1 x compressor"), "A sale still goes through")
	game.booth_screen.sell_page.everything.pressed.emit()
	game.booth_screen.sell_page.confirm.pressed.emit()
	check(game.save.count_of("compressor") == 0 and game.save.count_of("traction_motor") == 2
		and line.racked_parts.is_empty() and not game.save.has_stock() and game.booth.prompt() == "[ E ]   Open",
		"Everything sold leaves what Sol has no price for")
	game._close_screen()

# A motor an appliance builds to its own size stays that size, through the save, a job and a restart. A part
# without a place takes no other part's saved spot.
func _own_size() -> void:
	var size := Vector3(0.8, 0.5, 0.75)
	_stocked(0, {"motor": 1})
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(sol))
	var spot: Array = Kept._free_place({}, {}, WorkshopRack.Slots.size_of(Kept.spec_for("motor", "kept_0/motor", "water_pump")))
	data.components.append({"kind": "motor", "from": "water_pump", "place": spot})
	_write(JSON.stringify(data))
	await _reopen()
	var large: String = "kept_1/motor"
	check(line.racked_parts.size() == 2 and line.racked_parts[large].slice(0, 3) == spot.slice(0, 3)
		and line.catalog[large].size.is_equal_approx(size) and line.catalog["kept_0/motor"].size.x < 0.4,
		"The water pump's motor is kept at its own size, in its own spot")
	await _job()
	iron_job(0)
	check(await _finish(), "A job with it aboard is finished")
	await _reopen()
	var big := line.racked_parts.keys().filter(func(id: String) -> bool: return line.catalog[id].size.is_equal_approx(size))
	check(big.size() == 1 and line.catalog[big[0]].art == load("res://data/objects/water_pump.tres").art
		and SolSave.price_of(Kept.kind_of(line.catalog[big[0]])) == SolSave.price_of("motor"),
		"and is still large after FINISH and a restart, at a motor's price")
	var changed := []
	for spec: Dictionary in appliances().catalog().values():
		if spec.has("made_for"):
			var loose := Kept.spec_for(spec.module, "kept_0/" + spec.module, spec.made_for)
			if not loose.size.is_equal_approx(spec.size) or loose.art != spec.art or loose.made_for != spec.made_for:
				changed.append(spec.made_for)
	check(changed.is_empty(), "Every appliance's own size is kept as it was mounted: %s" % [changed])

# The normal street with more things standing on it, each on a free spot.
func _street_with(things: Array) -> PlotLayout:
	var street := PlotLayout.new()
	street.build_street()
	var left := things.duplicate()
	for z in range(-800, 1, 50):
		for x in range(-250, 251, 50):
			var device := {"key": left[0] if left else "", "x": x, "z": z, "turn": 2}
			if left and street.floor_problem(device).is_empty():
				street.floor_devices["device_%d" % (500 + left.size())] = device
				left.pop_front()
	check(left.is_empty(), "%d things placed on the street" % things.size())
	return street

# What is asked can all be racked, beside nothing but what is already there.
func _packs(job: Dictionary, catalog: Dictionary, kept: Array[Dictionary]) -> bool:
	var counted := JobRule.only(job, catalog, job.parts)
	return (Kept._pack(kept, catalog, job.parts).size() == job.components and job.parts.size() == job.components
		and counted.kinds == job.kinds)

# A street holding more than the rack takes asks only for what fits, and is never locked.
func _capped_streets() -> void:
	var normal := _street_with([]).catalog()
	var save := SolSave.new("")
	var job := Kept.asked_job(save, normal, 0.5)
	_places_as_the_rack(normal)
	check(job.components == 37 and job.found == 37 and job.kinds == JobRule.tally(normal, 0.5).kinds
		and Kept.refusal(save, job, normal).is_empty(), "The normal street asks for all 37 and is open")
	var batteries := Devices.KEYS.filter(func(key: String) -> bool: return key.begins_with("home_battery"))
	var streets := {"one water pump": _street_with(["water_pump"]).catalog(),
		"two": _street_with(["water_pump", "water_pump"]).catalog(),
		"three": _street_with(["water_pump", "water_pump", "water_pump"]).catalog(),
		"and the largest battery": _street_with(["water_pump", batteries.back()]).catalog()}
	var huge := normal.duplicate()
	for i in 6:
		for id: String in normal:
			huge["%d/%s" % [i, id]] = normal[id]
	streets["seven streets' worth"] = huge
	var none: Array[Dictionary] = []
	for name: String in streets:
		var catalog: Dictionary = streets[name]
		var from := Time.get_ticks_msec()
		job = Kept.asked_job(save, catalog, 0.5)
		var took := Time.get_ticks_msec() - from
		print("COUNT %s: %d of %d, %d ms, small ones first leaves out %d, left there %s" % [name, job.components,
			job.found, took, _small_first(catalog, job.parts), catalog.keys().filter(func(id: String) -> bool:
				return WorkshopRack.Slots.accepts(catalog[id]) and id not in job.parts).map(
				func(id: String) -> String: return catalog[id].title).slice(0, 8)])
		check(job.components > 0 and job.components <= job.found and job.found > 37 and _packs(job, catalog, none)
			and Kept.refusal(save, job, catalog).is_empty(), "%s: open, asks for %d of %d and they pack" % [
				name, job.components, job.found])
	job = Kept.asked_job(save, huge, 0.5)
	check(job.components < job.found, "which is fewer than stand there")
	var one: Dictionary = streets["one water pump"]
	job = Kept.asked_job(save, one, 0.5)
	var left := one.keys().filter(func(id: String) -> bool:
		return WorkshopRack.Slots.accepts(one[id]) and id not in job.parts)
	check(job.components >= 37 and left.map(func(id: String) -> String: return one[id].title) == ["Centrifugal pump body"],
		"One pump more: the pump body is left out, and %d are asked" % job.components)
	# Kept parts that can be sold are in the way until they are sold.
	save = SolSave.new(folder + "/selling.json")
	for i in 6:
		save.components.append({"kind": "compressor", "place": []})
	var catalog: Dictionary = streets["one water pump"]
	job = Kept.asked_job(save, catalog, 0.5)
	check(Kept.refusal(save, job, catalog) == "No room on the rack for this job's %d components. Sell first." % job.components,
		"With six compressors aboard: " + Kept.refusal(save, job, catalog))
	var error := save.sell_all()
	var after := Kept.refusal(save, Kept.asked_job(save, catalog, 0.5), catalog)
	check(error.is_empty() and save.components.is_empty() and after.is_empty(),
		"and after selling it is open: %s / %d left / %s" % [error, save.components.size(), after])
	DirAccess.remove_absolute(folder + "/selling.json")
	# Kept parts with no price stay aboard, so their room is not asked for.
	var prices: Dictionary = SolSave.PRICES.components
	var price: int = prices["compressor"]
	prices.erase("compressor")
	var empty: int = Kept.asked_job(SolSave.new(""), huge, 0.5).components
	var holding := SolSave.new("")
	for i in 6:
		holding.components.append({"kind": "compressor", "place": []})
	job = Kept.asked_job(holding, huge, 0.5)
	check(job.components < empty and _packs(job, huge, holding.components)
		and Kept.refusal(holding, job, huge).is_empty(),
		"Six kept parts with no price: open, and %d asked where an empty rack takes %d" % [job.components, empty])
	prices["compressor"] = price

# Counting finds each part the very place the rack itself would.
func _places_as_the_rack(catalog: Dictionary) -> void:
	var taken := {}
	var differ := []
	for id: String in Kept._packing_order(catalog):
		var size := WorkshopRack.Slots.size_of(catalog[id])
		var rack := []
		for row in WorkshopRack.Slots.HEIGHTS.size():
			if rack.is_empty() and WorkshopRack.Slots.fits(size, row):
				rack = WorkshopRack.Slots.nearest(taken, catalog, row, -WorkshopRack.Slots.WIDTH * 0.5, size, 0)
		var counted := Kept._free_place(taken, catalog, size)
		if counted != rack:
			differ.append([id, counted, rack])
		if rack:
			taken[id] = rack
	check(taken.size() == 37 and differ.is_empty(), "A part is counted into the place the rack gives it: %s" % [differ])

# How many of these have no place left for a player who racks the small ones first, from the bottom shelf up.
func _small_first(catalog: Dictionary, ids: Array) -> int:
	var order := ids.duplicate()
	order.sort_custom(func(a: String, b: String) -> bool: return Kept._bulk(catalog[a]) < Kept._bulk(catalog[b]))
	var taken := {}
	for id: String in order:
		var place := Kept._free_place(taken, catalog, WorkshopRack.Slots.size_of(catalog[id]))
		if place:
			taken[id] = place
	return ids.size() - taken.size()

# A capped job from the seat to FINISH, with kept parts Sol has no price for aboard: rack just what is
# asked and leave the rest standing.
func _capped_job() -> void:
	var prices: Dictionary = SolSave.PRICES.components
	var price: int = prices["compressor"]
	prices.erase("compressor")
	check(_street_with(["water_pump"]).save(slot).is_empty(), "A street with a water pump")
	_stocked(0, {"compressor": 2})
	await _reopen()
	var shown: Dictionary = game._job_at(CONTRACTS.opening)
	var words := travel_says()
	check(travel_open("One house") and shown.components < shown.found
		and "Bring %d of %d components and %d iron" % [shown.components, shown.found, shown.minimum_iron] in words
		and "Bring these (there: %d components, %d iron)" % [shown.found, shown.iron] in words,
		"With 2 unsellable parts aboard the travel page asks for %d of %d" % [shown.components, shown.found])
	var old := game.get_instance_id()
	check(await drive("One house") and await _adopt(old) and line.job.kinds == shown.kinds and line.job.components == shown.components
		and line.job.found == shown.found, "The job there asks for the same")
	var chosen: Array = line.job.parts
	# One at a time, in the order they were counted in.
	var racked := chosen.slice(0, -1).all(func(id: String) -> bool: return rack_components([id]))
	check(racked and line.still_missing().components == 1, "All but one racked leaves one to bring")
	check(rack_components([chosen.back()]) and line.still_missing().components == 0
		and line.job.kinds == shown.kinds, "All that is asked racks, and the numbers have not moved")
	var extras := line.catalog.keys().filter(func(id: String) -> bool:
		return line.is_valuable(id) and id not in line.racked_parts).size()
	for i in line.job.minimum_iron:
		if line.ready_iron:
			line.take_iron(false)
			line.put_iron(true)
		line.scrap = ScrapLine.SCRAP_PER_INGOT
		line.press_furnace()
		line.advance(60.0)
	check(extras == shown.found - shown.components and line.job_met() and await _finish()
		and game.save.components.size() == shown.components + 2,
		"and FINISH works with %d left on the street" % extras)
	prices["compressor"] = price
	var back := PlotLayout.new()
	back.build_street()
	check(back.save(slot).is_empty(), "The normal street again")

func _nothing_to_sell() -> void:
	var save := SolSave.new("")
	var huge := {"components": 0, "parts": [], "minimum_iron": 2 * ScrapLine.SETTINGS.iron_capacity}
	check(Kept.refusal(save, huge, {}).is_empty(), "With no ingot kept no job asks to sell iron")
	save.components = [{"kind": "traction_motor", "place": []}]
	var catalog := _street_with([]).catalog()
	check(Kept.refusal(save, Kept.asked_job(save, catalog, 0.5), catalog).is_empty(),
		"nor to sell what Sol has no price for")

# Whether the travel page keeps the street's job dark, and says why.
func _refuses(why: String) -> bool:
	return not travel_open("One house") and why in travel_says()

# Takes the street's job from the seat.
func _take_job() -> bool:
	var old := game.get_instance_id()
	return await drive("One house") and await _adopt(old)

func _room_for_iron() -> void:
	_stocked(54, {})
	await _reopen()
	check(_refuses("No room for more ingots, this job needs 45. Sell first."),
		"A full rack of ingots says so: %s" % [travel_says()])
	_stocked(10, {})
	await _reopen()
	check(_refuses("Room for 44 more ingots, this job needs 45. Sell first."),
		"Ten ingots leave no room: %s" % [travel_says()])
	check(not await drive("One house"), "and the job is not taken")
	_stocked(9, {})
	await _reopen()
	check(travel_open("One house"), "With nine there is just room")
	check(await _take_job() and line.contract != null and line.racked_iron == 9, "The job is taken")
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
	check(_refuses("No room on the rack for this job's 37 components. Sell first."),
		"The travel page refuses it: %s" % [travel_says()])
	check(game.hud.way == "Sell first at the Sol booth",
		"and with no iron, the yard still points at the booth: " + game.hud.way)
	_stocked(0, {"compressor": fits})
	await _reopen()
	check(travel_open("One house") and game.hud.way == "Contract finished   /   Go to the wheel",
		"With one compressor less it is offered, and the yard points to the wheel: " + game.hud.way)
	check(await _take_job() and rack_components() and line.still_missing().components == 0,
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
