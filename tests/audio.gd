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
	await restore()
	tap.buffer_length = 1.0
	AudioServer.add_bus_effect(0, tap)
	var sound: GameAudio = game.sounds
	sound.playback_enabled = true
	await create_timer(0.16).timeout
	for id in ["open", "deposit", "detach", "pickup", "upgrade", "tray", "unplug"]:
		sound.cue(id)
		var level := await peak()
		check(level > 0.001 and level < 1.0, "%s mixed at peak %.3f" % [id, level])
		sound.silence()
		await create_timer(0.07).timeout
	check(target_joint("Heap01"), "Aim at a scrap stack with the wrench")
	tool.trigger = true
	tool.scan(0.1)
	check(await peak() > 0.001 and sound.cutter.playing and sound.cutter.stream == GameAudio.clips.ratchet, "Wrench ratchets while working")
	tool.stop()
	check(await peak(0.1) == 0.0 and not sound.cutter.playing, "Wrench stops on release")
	select_key(KEY_4)
	check(sight("washer_01/rear", 0), "Aim at a washer screw")
	tool.trigger = true
	tool.scan(0.1)
	check(await peak() > 0.001 and sound.cutter.stream == GameAudio.clips.screw, "Screwdriver uses its own turning sound")
	tool.stop()
	check(await peak(0.1) == 0.0 and not sound.cutter.playing, "Screwdriver stops on release")
	state.purchased.append("powered")
	tool.apply_upgrades(state)
	select_key(KEY_5)
	# Stage a steel joint without bringing back the retired garage layout.
	var sill_id := "audio_steel_rail"
	var sill_spec: Dictionary = line.catalog["garage_01_rail_x_0_0_2"].duplicate(true)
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
	state.purchased.erase("powered")
	tool.apply_upgrades(state)
	select_key(KEY_1)
	check(target_joint("Heap02"), "Find metal scrap for the processing sounds")
	turn_bolt(10)
	check(line.held == "block/Heap02" and use_machine("Shredder"), "Deliver metal scrap")
	await create_timer(0.48).timeout
	check(await peak() > 0.001 and sound.grinders.playing and not sound.furnace.playing, "Shredder rollers mix during processing")
	line.advance(3)
	check(state.refined.circuits == 0 and state.pending() == 0, "Scrap bypasses legacy processing")
	player.global_position = machine_approach(game.get_node("Crawler/Smelter") as Station)
	state.raw.electronics = 2
	await create_timer(0.42).timeout
	check(await peak() > 0.001 and sound.processor.playing and not sound.grinders.playing,
		"Legacy queued electronics finish in the background")
	refinery.advance(5.0)
	check(use_machine("Shredder") and use_machine("Smelter"), "Transfer shredded metal")
	await create_timer(0.48).timeout
	check(await peak() > 0.001 and not sound.grinders.playing and not sound.processor.playing
		and sound.furnace.playing, "Smelter replaces the shredder and refinery sounds")
	line.advance(10)
	check(await peak(0.16) == 0 and not sound.furnace.playing, "Processing loops stop when idle")
	sound.cue("upgrade")
	game.set_paused(true)
	game.hud.sound_button.pressed.emit()
	game.set_paused(false)
	sound.cue("open")
	check(not state.sound_enabled and not sound.cutter.playing and not sound.processor.playing
		and not sound.grinders.playing and not sound.furnace.playing
		and sound.voices.all(func(voice): return not voice.playing),
		"Mute immediately stops every player and blocks new cues")
	var muted_peak := await peak(0.1)
	check(muted_peak == 0.0, "Muted mixer peak %.9f" % muted_peak)
	sound.silence()
	AudioServer.remove_bus_effect(0, 0)
	await create_timer(0.1).timeout
	finish()
