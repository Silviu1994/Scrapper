class_name GameAudio
extends Node

# Small mono PCM clips, synthesized once and reused throughout the block.
const RATE := 22050
static var clips: Dictionary[String, AudioStreamWAV] = {}
# A thrown part coming down: the thud of a part coming free, lower for what is softer.
const THUDS := {"thud_metal": 1.0, "thud_hard": 1.4, "thud_wood": 0.55, "thud_soft": 0.3}
var voices: Array[AudioStreamPlayer] = []
var next_voice := 0
var cutter: AudioStreamPlayer
var grinders: AudioStreamPlayer3D
var furnace: AudioStreamPlayer3D
var press: AudioStreamPlayer3D
var tool: SalvageTool
var state: GameState
var playback_enabled := true

func setup(inventory: GameState, hand_tool: SalvageTool) -> void:
	state = inventory
	tool = hand_tool
	if clips.is_empty():
		for name in ["cut", "detach", "pickup", "deposit", "upgrade", "open", "wrench", "screw", "drill", "impact", "shred", "melt", "crush"]:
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

func attach_line(scrapper: Node3D, smelter: Node3D) -> void:
	grinders = _spatial(scrapper, "shred", -15)
	furnace = _spatial(smelter, "melt", -16)

func attach_compactor(compactor: Compactor) -> void:
	press = _spatial(compactor, "crush", -9)
	compactor.crushed.connect(_crush)

func _crush() -> void:
	if playback_enabled and state.sound_enabled:
		press.play()

func _spatial(parent: Node3D, id: String, level: float) -> AudioStreamPlayer3D:
	var source := AudioStreamPlayer3D.new()
	source.stream = clips[id]
	source.volume_db = level
	source.unit_size = 2.5
	source.max_distance = 13
	parent.add_child(source)
	return source

# "through_pause" is for the press that pauses the game, which would else hold its sound back.
func cue(id: String, quiet := false, through_pause := false) -> void:
	if not playback_enabled or not state.sound_enabled:
		return
	var voice := voices[next_voice]
	next_voice = (next_voice + 1) % voices.size()
	voice.process_mode = Node.PROCESS_MODE_ALWAYS if through_pause else Node.PROCESS_MODE_INHERIT
	voice.stream = clips["detach" if id in THUDS else id]
	voice.pitch_scale = THUDS.get(id, 1.0)
	voice.volume_db = -23.0 if quiet or id == "thud_soft" else -12.0
	voice.play()

func silence() -> void:
	for voice in voices:
		voice.stop()
	cutter.stop()
	if press:
		press.stop()
	if grinders:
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
	if grinders:
		_loop(grinders, state.line.shredding != "", "shredder" in state.purchased)
		_loop(furnace, state.line.melting, "smelter" in state.purchased)
	var clip := clips.cut
	if tool.wrenching and Connections.electric(tool.active_tool, state.purchased):
		clip = clips.impact if tool.active_tool == "wrench" else clips.drill
	elif tool.wrenching:
		clip = clips.wrench if tool.active_tool == "wrench" else clips.screw
	if cutter.stream != clip:
		cutter.stream = clip
	if tool.wrenching or tool.beam.visible:
		if tool.wrenching:
			cutter.pitch_scale = 1.0
		else:
			cutter.pitch_scale = 1.52 if tool.active_tool == "plasma" else 1.18
		if not cutter.playing:
			cutter.play()
	elif cutter.playing:
		cutter.stop()

func _synthesize(id: String) -> AudioStreamWAV:
	var loop := id in ["cut", "wrench", "screw", "drill", "impact", "shred", "melt"]
	var seconds: float = {"crush": 1.2, "upgrade": 0.46, "deposit": 0.31, "open": 0.09,
		"pickup": 0.17, "detach": 0.29}.get(id, 1.0)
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
			"screw":
				var phase := fmod(t, 0.5)
				sample = (0.25 * noise + 0.38 * sin(p * 1550)) * exp(-85 * phase)
				sample += (0.40 * filtered + 0.09 * sin(p * 523)) * pow(sin(TAU * phase), 2)
			"wrench":
				# The thread creaking round, then the jaws clinking back onto the flats.
				var phase := fmod(t, 0.5)
				if phase < 0.3:
					sample = (0.5 * filtered + 0.12 * sin(p * 187 + 3.0 * sin(p * 31))) * sin(TAU * phase / 0.6)
				elif phase >= 0.35:
					sample = (0.6 * sin(p * 473) + 0.35 * noise) * exp(-59 * (phase - 0.35))
			"drill":
				# A small motor whining under load.
				sample = 0.26 * sin(p * 392 + 1.4 * sin(p * 44)) + 0.14 * sin(p * 1176) + 0.3 * (noise - filtered) * 0.4
			"impact":
				# A heavier motor, with the hammer striking seventeen times a second.
				var blow := fmod(t * 17.0, 1.0) / 17.0
				sample = 0.18 * sin(p * 208 + sin(p * 36)) + (0.55 * noise + 0.4 * sin(p * 690)) * exp(-190 * blow)
			"shred":
				sample = 0.24 * sin(p * 79) + (0.5 * noise + 0.38 * sin(p * 231)) * pow(cos(p * 7), 8)
			"crush":
				# The ram groaning in, things cracking under it, and the block landing.
				sample = 0.2 * sin(p * 62 + sin(p * 9)) * clampf(1.2 - t, 0, 1)
				sample += (0.55 * noise + 0.3 * sin(p * 160)) * pow(maxf(sin(p * 11 + 2.0 * sin(p * 3.1)), 0), 6) * float(t < 0.75)
				if t > 0.95:
					sample += (0.7 * filtered + 0.5 * sin(p * 74)) * exp(-18 * (t - 0.95))
			"melt":
				sample = (0.78 * filtered + 0.18 * sin(p * 58)) * (0.73 + 0.22 * sin(p * 3))
			"cut":
				sample = 0.32 * sin(p * 214 + 2.7 * sin(p * 57)) + 0.14 * sin(p * 644)
				sample += 0.36 * (noise - filtered) * (0.65 + 0.35 * sin(p * 39))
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
