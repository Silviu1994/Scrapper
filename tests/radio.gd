extends "res://tests/play_fixture.gd"

# The radio: its stations' songs in turn, worked on its shelf in the cab, carried with G, stood on the ground, the worktable, a
# washing machine, a counter and the cab's floor, and always brought home again.
# The family picture beside it is carried and set down the same way.
# With -- --pictures and a window it also saves demo_radio_*.png.
const KeyBar := preload("res://scripts/ui/key_bar.gd")
const TABLE := Vector3(-12, 0, -70)
const Layout := preload("res://scripts/factory/truck_layout.gd")

var radio: WorkshopRadio
var crawler: Node3D

func _initialize() -> void:
	node_added.connect(func(node: Node):
		if node.scene_file_path == PLOT.resource_path:
			node.interactive = false
			node.plot_path = slot
			node.save_path = folder + "/sol.json")
	super()

func run() -> void:
	var layout := PlotLayout.new()
	layout.floor_devices["device_1"] = {"key": "washer", "x": -80, "z": -800, "turn": 0}
	layout.floor_devices["device_2"] = {"key": "counter", "x": -30, "z": -800, "turn": 0}
	check(layout.save(slot).is_empty(), "Save a washing machine and a counter in an isolated layout")
	await restore()
	current_scene = game
	radio = game.radio
	crawler = game.town.crawler
	game.sounds.playback_enabled = true
	await _at_home()
	await _programme()
	await _stations()
	await _carried()
	await _ground()
	await _worktable()
	await _on_object("device_1", "a washing machine", "washer")
	await _on_object("device_2", "a kitchen counter", "counter")
	await _cab_floor()
	await _shelf()
	await _support_gone()
	await _family()
	await _finished()
	finish()

# The bar's entries as "keys text".
func _bar() -> Array:
	return KeyBar.entries(tool).map(func(entry: Dictionary) -> String:
		return " ".join(PackedStringArray(entry.caps)) + " " + String(entry.text))

# The player's feet here, looking at that.
func _from(feet: Vector3, at: Vector3) -> void:
	player.global_position = feet
	await physics_frame
	await physics_frame
	look(at)

func _picture(label: String) -> void:
	if not "--pictures" in OS.get_cmdline_user_args() or DisplayServer.get_name() == "headless":
		return
	tool.scan(0)
	for i in 8:
		await process_frame
	await RenderingServer.frame_post_draw
	var file := "user://demo_radio_%s.png" % label
	root.get_texture().get_image().save_png(file)
	print("Saved ", ProjectSettings.globalize_path(file))

func _cab(x: float, height: float, z: float) -> Vector3:
	return crawler.to_global(Vector3(x, height, crawler.radio_spot().z + z))

func _before_shelf() -> void:
	await _from(_cab(0.7, 0.02, 0.35), crawler.to_global(crawler.radio_spot()))

func _at_home() -> void:
	check(radio.at_home() and radio.global_position.is_equal_approx(crawler.to_global(crawler.radio_spot())),
			"The radio starts on its shelf in the cab")
	await _before_shelf()
	check(tool.target == radio and _bar().has("G Pick up"), "Aimed at, the bar shows G: %s" % [_bar()])
	press_e()
	check(radio.powered and radio.at_home() and not line.hands_full(), "E switches it on and leaves it there")
	var wheel := InputEventMouseButton.new()
	wheel.button_index = MOUSE_BUTTON_WHEEL_UP
	wheel.pressed = true
	root.push_input(wheel, true)
	var tune := InputEventKey.new()
	tune.physical_keycode = KEY_R
	tune.pressed = true
	root.push_input(tune, true)
	check(radio.level == 4 and radio.station_index == 1, "The wheel and R work as before")
	await _picture("card")
	game.hud.hide()
	await _picture("on_shelf")
	game.hud.show()

# Jump the station's programme to this many seconds into a song, and start it from there.
func _jump(song: int, at: float) -> void:
	var total := 0.0
	var before := 0.0
	var songs: Array = radio.settings.stations[radio.station_index].songs
	for i in songs.size():
		if i < song:
			before += songs[i].get_length()
		total += songs[i].get_length()
	WorkshopRadio.starts[radio.station_index] = fposmod(before + at - WorkshopRadio.airtime, total)
	radio._tune()

func _song(index: int) -> AudioStreamOggVorbis:
	return radio.settings.stations[radio.station_index].songs[index]

func _playing(index: int) -> bool:
	return radio.speaker.playing and radio.speaker.stream == _song(index)

# The song is about to end by itself. Wait for the next one, for three seconds at most.
func _follows(from: int, to: int, label: String) -> void:
	_jump(from, _song(from).get_length() - 0.4)
	check(_playing(from), "%s: song %d is ending" % [label, from])
	# Sound runs in real time, however fast a test runs the clock.
	var ended: Array[bool] = []
	var note := func() -> void: ended.append(true)
	radio.speaker.finished.connect(note)
	var deadline := Time.get_ticks_msec() + 3000
	while ended.is_empty() and Time.get_ticks_msec() < deadline:
		await physics_frame
	radio.speaker.finished.disconnect(note)
	check(_playing(to) and radio.on_air().song == to and radio.on_air().at < 0.5,
			"%s: song %d follows it from its start: %s" % [label, to, radio.on_air()])

func _key(code: Key) -> void:
	var key := InputEventKey.new()
	key.physical_keycode = code
	key.pressed = true
	root.push_input(key, true)

func _programme() -> void:
	var names: Array = []
	for station: Resource in radio.settings.stations:
		names.append([station.title, station.songs.map(func(song: AudioStream) -> String:
			return song.resource_path.get_file().get_basename())])
	check(names == [["Frontier FM", ["frontier", "frontier_2_washing_on_the_line", "frontier_3_porch_light_left_on"]],
			["Orbit AM", ["orbit", "orbit_2_greenhouse_window", "orbit_3_empty_platform"]]],
			"Three songs on each station: %s" % [names])
	await _follows(0, 1, "On the shelf")
	await _follows(2, 0, "Round again")
	# A loop has no ending, so it is faded out.
	var heard: Array[float] = []
	for at: float in [30.0, _song(0).get_length() - 2.0]:
		_jump(0, at)
		for i in 3:
			await physics_frame
		heard.append(radio.speaker.volume_db)
	check(heard[1] < heard[0] - 6.0, "A loop fades at its end: %.1f / %.1f dB" % heard)
	_jump(1, 10.0)
	press_e()
	WorkshopRadio.airtime += 30.0
	press_e()
	check(_playing(1) and absf(radio.speaker.get_playback_position() - 40.0) < 1.0,
			"Off and on again, the programme has gone on: %.1f s" % radio.speaker.get_playback_position())
	_key(KEY_R)
	WorkshopRadio.airtime += _song(0).get_length()
	_key(KEY_R)
	var on := radio.on_air()
	check(radio.station_index == 1 and on.song == 2 and _playing(2)
			and absf(radio.speaker.get_playback_position() - on.at) < 1.0,
			"Another station and back, further on again: %s" % [on])
	WorkshopRadio.starts.clear()
	var places: Dictionary = {}
	for i in 40:
		WorkshopRadio.starts.clear()
		places[radio.on_air().song] = true
	check(places.size() == 3, "A session can begin with any song: %s" % [places.keys()])
	radio._tune()

func _stations() -> void:
	var settings: Resource = radio.settings
	var more: Resource = settings.duplicate()
	var third: Resource = settings.stations[0].duplicate()
	third.title = "Sol News"
	third.songs = [settings.stations[1].songs[1]] as Array[AudioStreamOggVorbis]
	var list: Array = settings.stations.duplicate()
	list.append(third)
	more.stations = list
	radio.settings = more
	var seen: Array = []
	for i in 3:
		_key(KEY_R)
		seen.append([radio.station_name, snappedf(radio._face._needle.position.x, 0.001), radio.speaker.stream != null])
	check(seen.map(func(entry: Array) -> String: return entry[0]) == ["Sol News", "Frontier FM", "Orbit AM"],
			"R goes through three stations: %s" % [seen])
	check(seen[1][1] > seen[2][1] and seen[2][1] > seen[0][1], "The needle has a place for each: %s" % [seen])
	_key(KEY_R)
	await _follows(0, 0, "A station of one song")
	radio.settings = settings
	radio.station_index = 1
	radio._tune()
	radio._show(radio._face)

func _carried() -> void:
	select_key(KEY_G)
	await physics_frame
	await physics_frame
	check(radio.carried and line.held_gear == "radio" and line.hands_full(), "G picks it up")
	check(radio.powered and radio.speaker.playing and radio.speaker.volume_db > -30
			and radio.speaker.global_position.distance_to(player.eyes.global_position) < 0.8,
			"It plays on from the hands: %.1f dB" % radio.speaker.volume_db)
	await _follows(0, 1, "In the hands")
	check(radio.carried and radio.speaker.volume_db > -30, "And is heard: %.1f dB" % radio.speaker.volume_db)
	check(not game.town.use_machine("Recycler") and not game.town.use_machine("Compactor"), "No machine takes it")
	await _from(_cab(0.0, 0.02, 0.3), _cab(-1.5, 0.3, 1.5))
	check(_bar() == ["E G Set down", "R Turn"], "The bar while carrying: %s" % [_bar()])
	# The empty shelf.
	await _from(_cab(0.7, 0.02, 0.35), _cab(1.9, 1.18, 0.0))
	await _picture("empty_shelf")
	check(tool.target == radio.hooks and _bar() == ["E Put back", "G Set down", "R Turn"], "At the empty shelf: %s" % [_bar()])
	press_e()
	check(radio.at_home() and not line.hands_full() and radio.powered, "E puts it back, still on")
	await _before_shelf()
	select_key(KEY_G)
	check(radio.carried, "And G takes it again")

func _place_it(label: String) -> bool:
	await physics_frame
	tool.scan(0)
	var problem: String = radio.spot.get("problem", "no spot")
	select_key(KEY_G)
	for i in 4:
		await physics_frame
	var ok := not radio.carried and not radio.at_home() and line.held_gear.is_empty()
	check(ok, "Set it %s: %s" % [label, problem])
	check(radio.powered and radio.speaker.playing, "Still playing %s" % label)
	return ok

func _sole() -> float:
	return radio.global_position.y + radio.bounds.position.y

func _take() -> void:
	look(radio.global_position)
	select_key(KEY_G)
	check(radio.carried, "G takes it from there: %s" % [tool.target])

func _ground() -> void:
	await _from(Vector3(-16, 0.02, -66), Vector3(-16, 0, -67.6))
	var before := radio.turn
	tool.rotate_device()
	check(radio.turn != before, "R turns it while carried")
	for i in 3:
		tool.rotate_device()
	await _picture("in_hands")
	if not await _place_it("on the ground"):
		return
	check(absf(_sole()) < 0.02 and (radio.global_basis.z).dot(Vector3.BACK) > 0.99, "It stands on the ground facing the player")
	look(radio.global_position)
	press_e()
	check(not radio.powered and not radio.carried, "E switches it off where it stands")
	press_e()
	check(radio.powered and radio.level == 4, "And on again")
	_take()

func _worktable() -> void:
	var table: Worktable = game.town.worktable
	table.stand(false, Transform3D(Basis.IDENTITY, TABLE))
	await _from(TABLE + Vector3(0, 0.02, 1.5), TABLE + Vector3(0, 0.6, 0))
	if not await _place_it("on the worktable"):
		return
	check(absf(_sole() - 0.6) < 0.02 and table.fetch_blocker() == "Clear the worktable first" and not table.take(),
			"The worktable is not taken from under it")
	await _from(TABLE + Vector3(1.9, 0.02, 1.5), TABLE + Vector3(0.4, 0.2, 0))
	_take()
	check(table.fetch_blocker().is_empty(), "With the radio off, the worktable is free")
	await _from(TABLE + Vector3(-1.6, 0.02, 1.2), TABLE + Vector3(-1.6, 0, 0))
	if await _place_it("on the ground by the worktable"):
		await _from(TABLE + Vector3(-0.6, 0.02, 2.0), TABLE + Vector3(-1.1, 0.2, 0))
		await _picture("by_worktable")
		_take()
	table.go_home()

# The highest part of an object, seen from the front.
func _top_of(object: String) -> AABB:
	var whole := AABB()
	for part: ScrapComponent in parts.values():
		if part.data.get("object_id") == object:
			var box := part.global_transform * AABB(-part.data.size * 0.5, part.data.size)
			whole = box if whole.size == Vector3.ZERO else whole.merge(box)
	return whole

func _on_object(object: String, label: String, picture: String) -> void:
	var box := _top_of(object)
	var top := Vector3(box.get_center().x, box.end.y, box.get_center().z)
	var front := Vector3(top.x, 0.02, box.end.z + 0.8)
	await _from(front, top)
	if not await _place_it("on " + label):
		return
	check(absf(_sole() - box.end.y) < 0.03, "It stands on top of %s: %.3f / %.3f" % [label, _sole(), box.end.y])
	var under: ScrapComponent = parts.get(game.town.shelf_loads.get("radio", ""))
	check(under != null and line.load_blocker(under.id) == "Take the load off the top first",
			"%s counts it as a load" % label)
	if under:
		var held := 0
		for part: ScrapComponent in parts.values():
			if part.data.get("object_id") == object:
				for i in part.bolts.size():
					held += int(game.town.turn(part, i, 0.2))
		check(held == 0 and not game.town.pick_up_device(under), "Nothing is undone or lifted under it: %d turned" % held)
	await _from(front + Vector3(0.5, 0, 0.5), radio.global_position)
	await _picture(picture)
	await _from(front, radio.global_position)
	_take()
	check(under == null or line.load_blocker(under.id).is_empty(), "With the radio off, %s is free" % label)

func _cab_floor() -> void:
	await _from(_cab(-0.3, 0.02, -0.4), _cab(-0.3, 0.0, 1.0))
	if not await _place_it("on the cab floor"):
		return
	check(absf(crawler.to_local(radio.global_position).y + radio.bounds.position.y) < 0.02
			and radio.get_parent() == game.town, "It stands on the floor of the cab")
	# Muffled from outside the walls, clear again beside it.
	var heard: Array[float] = []
	for spot: Vector3 in [_cab(-5.0, -1.04, 1.0), _cab(0.8, 0.02, -0.3)]:
		player.global_position = spot
		for i in 30:
			await physics_frame
		heard.append(radio._filter.cutoff_hz)
	check(heard[0] < 1500.0 and heard[1] > 6000.0, "Muffled outside, clear in the room: %s" % [heard])

func _shelf() -> void:
	await _from(_cab(0.7, 0.02, 0.35), _cab(1.9, 1.18, 0.0))
	check(tool.target == radio.hooks and not line.hands_full(), "Aim at the empty shelf with empty hands: %s" % [tool.target])
	press_e()
	check(radio.at_home() and radio.powered and radio.level == 4 and radio.station_index == 1, "E fetches it from where it stands")

func _support_gone() -> void:
	var table: Worktable = game.town.worktable
	table.stand(false, Transform3D(Basis.IDENTITY, TABLE))
	await _before_shelf()
	select_key(KEY_G)
	await _from(TABLE + Vector3(0, 0.02, 1.5), TABLE + Vector3(0, 0.6, 0))
	if await _place_it("on the worktable again"):
		table.go_home()
		for i in 30:
			await physics_frame
		check(radio.at_home() and not game.town.shelf_loads.has("radio"), "With its stand gone it goes back to its shelf")

# In front of the picture's shelf, at its end of the radio's.
func _before_picture() -> void:
	var at := crawler.picture_spot() as Vector3
	await _from(crawler.to_global(Vector3(0.95, 0.02, at.z - 0.35)), crawler.to_global(at))

func _set_picture(label: String) -> bool:
	var picture: FamilyPicture = game.town.picture
	await physics_frame
	tool.scan(0)
	var problem: String = picture.spot.get("problem", "no spot")
	select_key(KEY_G)
	for i in 14:
		await physics_frame
	var towards := (player.global_position - picture.global_position).slide(Vector3.UP).normalized()
	var ok := not picture.carried and not picture.at_home() and line.held_gear.is_empty()
	check(ok and picture.global_basis.y.is_equal_approx(Vector3.UP) and picture.global_basis.z.dot(towards) > 0.6,
			"The picture stands %s, upright and facing the player: %s" % [label, problem])
	return ok

func _family() -> void:
	var picture: FamilyPicture = game.town.picture
	var home := crawler.to_global(crawler.picture_spot())
	check(picture.at_home() and picture.global_position.is_equal_approx(home), "The picture starts on its shelf in the cab")
	var credits: int = game.save.credits
	await _before_picture()
	check(tool.target == picture and _bar().has("G Pick up"), "Aimed at, the picture offers G: %s" % [_bar()])
	press_e()
	check(picture.at_home() and not line.hands_full(), "E does nothing with it")
	await _picture("family_shelf")
	select_key(KEY_G)
	check(picture.carried and line.held_gear == "picture", "G takes it into the hands")
	await _from(_cab(0.0, 0.02, -0.4), _cab(0.0, 1.5, 2.0))
	await _picture("family_hands")
	tool.throw_held()
	check(picture.carried and not game.town.use_machine("Recycler") and not game.town.use_machine("Compactor")
			and not game.town.use_machine("Smelter") and game.save.credits == credits,
			"It is not thrown, no machine takes it and it pays nothing")
	await _from(_cab(-0.3, 0.02, -0.4), _cab(-0.3, 0.0, 0.9))
	if await _set_picture("on the cab floor"):
		check(absf(crawler.to_local(picture.global_position).y + picture.bounds.position.y) < 0.02, "Its foot is on the floor")
		look(picture.global_position)
		select_key(KEY_G)
	var table: Worktable = game.town.worktable
	table.stand(false, Transform3D(Basis.IDENTITY, TABLE))
	await _from(TABLE + Vector3(0, 0.02, 1.2), TABLE + Vector3(0, 0.6, 0))
	if await _set_picture("on the worktable"):
		check(absf(picture.global_position.y + picture.bounds.position.y - 0.6) < 0.02
				and table.fetch_blocker() == "Clear the worktable first", "The table holds it and is not taken from under it")
		await _from(TABLE + Vector3(0.1, 0.02, 0.9), picture.global_position)
		await _picture("family_table")
		table.go_home()
		for i in 30:
			await physics_frame
		check(picture.at_home(), "With its stand gone it goes back to its shelf")
		await _before_picture()
		select_key(KEY_G)
	await _from(_cab(0.95, 0.02, 0.46), home)
	check(tool.target == picture.hooks and _bar().has("G Set down"), "At its empty shelf: %s" % [_bar()])
	select_key(KEY_G)
	check(picture.at_home() and not line.hands_full(), "G puts it back")
	await _picture_from_door()

func _picture_from_door() -> void:
	await _from(crawler.to_global(Vector3(0, 0.02, Layout.cab_start(crawler.sections.size()) + 0.3)),
			crawler.to_global(Vector3(1.0, 1.25, crawler.picture_spot().z + 0.4)))
	await _picture("family_door")

func _finished() -> void:
	# Left out on the floor, to be found at home again.
	await _before_picture()
	select_key(KEY_G)
	await _from(Vector3(-18, 0.02, -66), Vector3(-18, 0, -67.2))
	await _set_picture("outside before FINISH")
	await _before_shelf()
	select_key(KEY_G)
	await _from(Vector3(-16, 0.02, -66), Vector3(-16, 0, -67.6))
	await _place_it("outside before FINISH")
	check(rack_components(), "The washer's components go on the rack")
	for i in line.job.minimum_iron:
		if line.ready_iron:
			line.take_iron(false)
			line.put_iron(true)
		line.scrap = ScrapLine.SCRAP_PER_INGOT
		line.press_furnace()
		line.advance(60.0)
	var button := game.get_node("Crawler/ContractButton") as ContractButton
	await _from(crawler.to_global(Vector3(-2.5, -1.06, -1.5)), button.global_position)
	press_e()
	var old := game.get_instance_id()
	_jump(1, 20.0)
	game.contract_screen.confirm.pressed.emit()
	await physics_frame
	check(game.radio.at_home() and game.radio.powered and not game.radio.portable and line.contract == null,
		"FINISH sends the radio back to its shelf, still on")
	await drive("Depot")
	for i in 6:
		await physics_frame
	game = current_scene
	check(game != null and game.get_instance_id() != old, "FINISH leads to the depot")
	player = game.player
	tool = player.tool
	line = game.state.line
	crawler = game.town.crawler
	radio = game.radio
	player.set_physics_process(false)
	tool.set_physics_process(false)
	await physics_frame
	# The player arrives at the wheel.
	game._stand_up()
	check(radio.at_home() and radio.powered and radio.level == 4 and radio.station_index == 1,
			"The radio is back in the cab, set as it was")
	var picture: FamilyPicture = game.town.picture
	check(picture.at_home() and picture.global_position.is_equal_approx(crawler.to_global(crawler.picture_spot()))
			and not picture.portable, "The picture is back on its shelf")
	game.sounds.playback_enabled = true
	radio.sync_sound()
	check(_playing(1) and radio.speaker.get_playback_position() >= 20.0,
			"The programme carries on across the change of map: %.1f s" % radio.speaker.get_playback_position())
	await _before_shelf()
	check(tool.target == radio and not radio.portable, "It is there to switch, not to carry")
	select_key(KEY_G)
	check(not radio.carried and _bar().is_empty(), "G leaves it on its shelf")
	press_e()
	check(not radio.powered, "E still switches it")
