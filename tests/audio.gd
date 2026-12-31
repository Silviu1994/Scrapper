extends "res://tests/play_fixture.gd"

var tap := AudioEffectCapture.new()

func peak(skip_seconds := 0.0) -> float:
	tap.clear_buffer()
	# Measure mixer time directly. Dummy audio and the scene clock run independently.
	var skip := roundi(skip_seconds * AudioServer.get_mix_rate())
	var count := roundi(0.23 * AudioServer.get_mix_rate())
	var deadline := Time.get_ticks_msec() + 2000
	while tap.get_frames_available() < skip + count:
		if Time.get_ticks_msec() >= deadline:
			check(false, "Audio mixer capture timed out")
			return -1.0
		await process_frame
	var samples := tap.get_buffer(skip + count)
	var level := 0.0
	for i in range(skip, samples.size()):
		var frame := samples[i]
		level = maxf(level, maxf(absf(frame.x), absf(frame.y)))
	return level

func run() -> void:
	if AudioServer.get_driver_name() != "Dummy":
		printerr("Run with --headless --audio-driver Dummy")
		quit(1)
		return
	var layout := appliances()
	check(layout.place({"key": "frame", "cell": Vector2i(18, 12), "turn": 0, "size": Vector2i.ONE}), "Stage a steel frame")
	layout.items[0].fittings["front:2:0"] = "panel"
	check(layout.save(slot).is_empty(), "Stage the appliances")
	await restore()
	tap.buffer_length = 1.0
	AudioServer.add_bus_effect(0, tap)
	var sound: GameAudio = game.sounds
	sound.playback_enabled = true
	await create_timer(0.16).timeout
	for id in ["open", "deposit", "detach", "pickup", "upgrade"]:
		sound.cue(id)
		var level := await peak()
		check(level > 0.001 and level < 1.0, "%s mixed at peak %.3f" % [id, level])
		sound.silence()
		await create_timer(0.07).timeout
	select_key(KEY_2)
	var wall := "plot_000_wall_front_2"
	var low := 0
	for i in parts[wall].bolts.size():
		if parts[wall].bolts[i].position.y < parts[wall].bolts[low].position.y:
			low = i
	check(sight(wall, low), "Aim at a wall bolt with the wrench")
	tool.trigger = true
	tool.scan(0.1)
	check(await peak() > 0.001 and sound.cutter.playing and sound.cutter.stream == GameAudio.clips.wrench, "The hand wrench creaks while working")
	tool.stop()
	check(await peak(0.1) == 0.0 and not sound.cutter.playing, "Wrench stops on release")
	select_key(KEY_1)
	check(sight(device_id("washer") + "/rear", 0), "Aim at a washer screw")
	tool.trigger = true
	tool.scan(0.1)
	check(await peak() > 0.001 and sound.cutter.stream == GameAudio.clips.screw, "Screwdriver uses its own turning sound")
	tool.stop()
	check(await peak(0.1) == 0.0 and not sound.cutter.playing, "Screwdriver stops on release")
	# The electric tools have motors of their own.
	state.purchased.append_array(["electric_screwdriver", "electric_wrench"])
	tool.apply_upgrades(state)
	tool.trigger = true
	tool.scan(0.1)
	check(await peak() > 0.001 and sound.cutter.stream == GameAudio.clips.drill, "The electric screwdriver whines")
	tool.stop()
	check(await peak(0.1) == 0.0 and not sound.cutter.playing, "and stops on release")
	select_key(KEY_2)
	check(sight(wall, low), "Aim at the wall bolt again")
	tool.trigger = true
	tool.scan(0.1)
	check(await peak() > 0.001 and sound.cutter.stream == GameAudio.clips.impact, "The electric wrench hammers")
	tool.stop()
	check(await peak(0.1) == 0.0 and not sound.cutter.playing, "and stops too")
	select_key(KEY_5)
	# Stage a steel joint without the panels that cover it.
	var frame := {}
	BuildingBlueprint.new().mount(frame, "audio", Vector3(0, 0, -75), 0)
	var sill_id := "audio_steel_rail"
	var sill_spec: Dictionary = frame["audio_rail_x_0_0_1"].duplicate(true)
	sill_spec.object_id = "audio_fixture"
	sill_spec.requires = []
	game.town.sync_frame("audio_fixture", {sill_id: sill_spec})
	var sill: ScrapComponent = parts[sill_id]
	await physics_frame
	player.global_position = sill.bolts[1].global_position + sill.data.footprint.pose.basis.z * 1.35
	look(sill.bolts[1].global_position)
	tool.trigger = true
	tool.scan(0.1)
	check(await peak() > 0.001 and tool.beam.visible and sound.cutter.stream == GameAudio.clips.cut
		and sound.cutter.pitch_scale > 1.4, "Plasma cuts steel with a higher pitched arc")
	tool.stop()
	check(await peak(0.1) == 0.0 and not sound.cutter.playing, "Plasma stops on release")
	select_key(KEY_2)
	check(strip(wall) and use_machine("Recycler"), "Deliver a wall sheet for the processing sounds")
	await create_timer(0.48).timeout
	check(await peak() > 0.001 and sound.grinders.playing and not sound.furnace.playing, "Recycler rollers mix during processing")
	line.advance(3)
	await create_timer(0.48).timeout
	check(await peak(0.1) == 0.0 and not sound.grinders.playing
		and not sound.furnace.playing, "Shredding ends quietly: nothing melts by itself")
	line.scrap = ScrapLine.SCRAP_PER_INGOT
	check(line.press_furnace(), "Press the furnace button")
	await create_timer(0.48).timeout
	check(await peak() > 0.001 and sound.furnace.playing, "The furnace is heard while the ingot melts")
	line.advance(60)
	check(await peak(0.16) == 0 and not sound.furnace.playing, "Processing loops stop when idle")
	sound.cue("upgrade")
	game.set_paused(true)
	game.hud.settings.choices.sound[false].pressed.emit()
	game.set_paused(false)
	sound.cue("open")
	check(not state.sound_enabled and not sound.cutter.playing
		and not sound.grinders.playing and not sound.furnace.playing
		and sound.voices.all(func(voice): return not voice.playing),
		"Mute immediately stops every player and blocks new cues")
	var muted_peak := await peak(0.1)
	check(muted_peak == 0.0, "Muted mixer peak %.9f" % muted_peak)
	sound.silence()
	AudioServer.remove_bus_effect(0, 0)
	await create_timer(0.1).timeout
	finish()
