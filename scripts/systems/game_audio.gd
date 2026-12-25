class_name GameAudio
extends Node

# Small mono PCM clips, synthesized once and reused throughout the block.
const RATE := 22050
static var clips: Dictionary[String, AudioStreamWAV] = {}
var voices: Array[AudioStreamPlayer] = []
var next_voice := 0
var cutter: AudioStreamPlayer
var processor: AudioStreamPlayer3D
var grinders: AudioStreamPlayer3D
var furnace: AudioStreamPlayer3D
var tool: SalvageTool
var state: GameState
var playback_enabled := true

func setup(inventory: GameState, hand_tool: SalvageTool, machine: Node3D) -> void:
	state = inventory
	tool = hand_tool
	if clips.is_empty():
		for name in ["cut", "refine", "detach", "pickup", "deposit", "upgrade", "open", "ratchet", "screw", "shred", "melt", "tray", "unplug"]:
			clips[name] = _synthesize(name)
	for i in 5:
		var voice := AudioStreamPlayer.new()
		voice.volume_db = -12.0
		add_child(voice)
		voices.append(voice)
	cutter = AudioStreamPlayer.new()
	cutter.stream = clips.cut
	cutter.volume_db = -16.0
	add_child(cutter)
	processor = _spatial(machine, "refine", -21)

func attach_line(shredder: Node3D, smelter: Node3D) -> void:
	grinders = _spatial(shredder, "shred", -15)
	furnace = _spatial(smelter, "melt", -16)

func _spatial(parent: Node3D, id: String, level: float) -> AudioStreamPlayer3D:
	var source := AudioStreamPlayer3D.new()
	source.stream = clips[id]
	source.volume_db = level
	source.unit_size = 2.5
	source.max_distance = 13
	parent.add_child(source)
	return source

func cue(id: String, quiet := false) -> void:
	if not playback_enabled or not state.sound_enabled:
		return
	var voice := voices[next_voice]
	next_voice = (next_voice + 1) % voices.size()
	voice.stream = clips[id]
	voice.volume_db = -23.0 if quiet else -12.0
	voice.play()

func silence() -> void:
	for voice in voices:
		voice.stop()
	cutter.stop()
	processor.stop()
	grinders.stop()
	furnace.stop()

func _loop(source: AudioStreamPlayer3D, active: bool, upgraded: bool) -> void:
	source.pitch_scale = 1.28 if upgraded else 1.0
	if active and not source.playing:
		source.play()
	elif not active and source.playing:
		source.stop()

func _physics_process(_delta: float) -> void:
	if not playback_enabled or not state.sound_enabled:
		return
	_loop(grinders, state.line.shredding != "", "shredder" in state.purchased)
	_loop(furnace, state.line.pending > 0, "smelter" in state.purchased)
	var clip := clips.ratchet if tool.wrenching else clips.cut
	if tool.wrenching and tool.active_tool == "screwdriver":
		clip = clips.screw
	if cutter.stream != clip:
		cutter.stream = clip
	if tool.wrenching or tool.beam.visible:
		if tool.wrenching:
			cutter.pitch_scale = 1.3 if tool.active_tool == "ratchet" else 1.0
		else:
			cutter.pitch_scale = 1.52 if tool.active_tool == "plasma" else 1.18
		if not cutter.playing:
			cutter.play()
	elif cutter.playing:
		cutter.stop()
	var processing := state.pending() > 0
	if processing != processor.playing:
		if processing:
			processor.pitch_scale = 1.25 if "refinery" in state.purchased else 1.0
			processor.play()
		else:
			processor.stop()

func _synthesize(id: String) -> AudioStreamWAV:
	var loop := id in ["cut", "refine", "ratchet", "screw", "shred", "melt"]
	var seconds: float = {"upgrade": 0.46, "deposit": 0.31, "open": 0.09,
		"pickup": 0.17, "detach": 0.29, "tray": 0.18, "unplug": 0.15}.get(id, 1.0)
	var count := roundi(seconds * RATE)
	var raw := PackedByteArray()
	raw.resize(count * 2)
	var rng := RandomNumberGenerator.new()
	rng.seed = 420
	var filtered := 0.0
	for i in count:
		var t := float(i) / RATE
		var p := TAU * t
		var noise := rng.randf_range(-1, 1)
		filtered = lerpf(filtered, noise, 0.08)
		var sample := 0.0
		match id:
			"tray":
				sample = (0.36 * sin(p * 2230) + 0.28 * sin(p * 3371)) * exp(-27 * t)
				sample += 0.60 * noise * exp(-156 * absf(t - 0.017))
			"unplug":
				sample = (0.62 * noise + 0.26 * sin(p * 907)) * exp(-131 * t)
				sample += 0.69 * filtered * exp(-91 * absf(t - 0.061))
			"screw":
				var phase := fmod(t, 0.5)
				sample = (0.25 * noise + 0.38 * sin(p * 1550)) * exp(-85 * phase)
				sample += (0.40 * filtered + 0.09 * sin(p * 523)) * pow(sin(TAU * phase), 2)
			"ratchet":
				var phase := fmod(t, 0.5)
				var click := fmod(phase, 0.045)
				if phase < 0.27:
					sample = (0.46 * noise + 0.4 * sin(TAU * click * 1170)) * exp(-155 * click)
				elif phase >= 0.35:
					sample = (0.6 * sin(p * 473) + 0.35 * noise) * exp(-59 * (phase - 0.35))
			"shred":
				sample = 0.24 * sin(p * 79) + (0.5 * noise + 0.38 * sin(p * 231)) * pow(cos(p * 7), 8)
			"melt":
				sample = (0.78 * filtered + 0.18 * sin(p * 58)) * (0.73 + 0.22 * sin(p * 3))
			"cut":
				sample = 0.32 * sin(p * 214 + 2.7 * sin(p * 57)) + 0.14 * sin(p * 644)
				sample += 0.36 * (noise - filtered) * (0.65 + 0.35 * sin(p * 39))
			"refine":
				sample = 0.36 * sin(p * 68) + 0.26 * sin(p * 137) + 0.65 * filtered * pow(cos(p * 2), 8)
			"detach":
				sample = (0.52 * noise + 0.6 * sin(p * 115)) * exp(-28 * t)
				sample += (0.34 * sin(p * 580) + 0.24 * sin(p * 877)) * exp(-13 * t)
			_:
				var base := 196.0 if id == "deposit" else 440.0
				var notes := 3 if id == "upgrade" else 2
				for n in notes:
					var age := t - seconds * 0.17 * n
					if age >= 0:
						var ratio: float = [1.0, 1.25, 1.5][n]
						sample += 0.48 * sin(TAU * age * base * ratio) * exp(-age * 6.0 / seconds)
		var fade := clampf(minf(t, seconds - t) * 250.0, 0, 1)
		raw.encode_s16(i * 2, roundi(clampf(sample * fade, -1.0, 1.0) * 30000))
	var clip := AudioStreamWAV.new()
	clip.format = AudioStreamWAV.FORMAT_16_BITS
	clip.mix_rate = RATE
	clip.data = raw
	if loop:
		clip.loop_mode = AudioStreamWAV.LOOP_FORWARD
		clip.loop_end = count
	return clip
