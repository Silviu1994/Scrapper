class_name WorkshopRadio
extends Station

const SETTINGS := preload("res://data/radio.tres")
const QUIET_DB := -100.0

# The set is left as it was from map to map, like the sound choice. Not saved to disk.
static var _on_choice := false
static var _level_choice := 3
static var _station_choice := 0
var powered := _on_choice:
	set(value):
		powered = value
		_on_choice = value
var level := _level_choice:
	set(value):
		level = value
		_level_choice = value
var station_index := _station_choice:
	set(value):
		station_index = value
		_station_choice = value
var station_name: String:
	get: return SETTINGS.stations[station_index]
var speaker := AudioStreamPlayer3D.new()
var _art := preload("res://scripts/factory/radio_art.gd").new()
var _sounds: GameAudio
var _ears: Camera3D
var _airtime := 0.0
var _filter := AudioEffectLowPassFilter.new()
var _bus := ""
var _ray := PhysicsRayQueryParameters3D.new()
var _obstruction := 0.0

func setup(sounds: GameAudio, ears: Camera3D) -> void:
	name = "WorkshopRadio"
	title = "Workshop radio"
	position = Vector3(-2.32, 1.45, 4.95)
	rotation.y = PI * 0.5
	_sounds = sounds
	_ears = ears
	_art.build(self)
	_art.display(powered, level, station_name)
	var hit := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(0.82, 0.44, 0.38)
	hit.shape = box
	hit.position.z = 0.03
	add_child(hit)
	_ray.collision_mask = 3
	_ray.exclude = [get_rid()]
	speaker.name = "Speaker"
	speaker.position = Vector3(-0.201, 0, 0.21)
	# Keep the stream running past earshot. Only the mix fades out.
	speaker.attenuation_model = AudioStreamPlayer3D.ATTENUATION_DISABLED
	speaker.attenuation_filter_cutoff_hz = 20500.0
	speaker.volume_db = QUIET_DB
	add_child(speaker)
	_tune()
	set_physics_process(powered)

func toggle() -> void:
	powered = not powered
	set_physics_process(powered)
	_art.display(powered, level, station_name)
	_sounds.cue("open")
	sync_sound()

func handle(event: InputEvent) -> bool:
	var change := 0
	if event is InputEventMouseButton and event.pressed:
		match event.button_index:
			MOUSE_BUTTON_WHEEL_UP: change = 1
			MOUSE_BUTTON_WHEEL_DOWN: change = -1
			_: return false
	elif event is InputEventKey and event.pressed and not event.echo:
		match event.physical_keycode:
			KEY_R:
				station_index = (station_index + 1) % SETTINGS.stations.size()
				_tune()
				_sounds.cue("open", true)
			KEY_EQUAL, KEY_KP_ADD: change = 1
			KEY_MINUS, KEY_KP_SUBTRACT: change = -1
			_: return false
	else:
		return false
	level = clampi(level + change, 1, SETTINGS.ranges.size())
	_art.display(powered, level, station_name)
	return true

func _tune() -> void:
	var track := SETTINGS.tracks[station_index].duplicate() as AudioStreamOggVorbis
	track.loop = true
	speaker.stream = track
	sync_sound()

func sync_sound() -> void:
	if not powered or not _sounds.playback_enabled or not _sounds.state.sound_enabled:
		speaker.stop()
		return
	if not speaker.playing:
		if _bus.is_empty():
			# Muffle only the radio, leaving tools and other machinery alone.
			_bus = "Radio_%d" % get_instance_id()
			var index := AudioServer.bus_count
			AudioServer.add_bus()
			AudioServer.set_bus_name(index, _bus)
			AudioServer.add_bus_effect(index, _filter)
			speaker.bus = _bus
		speaker.play(fmod(_airtime, speaker.stream.get_length()))

func _exit_tree() -> void:
	if not _bus.is_empty():
		var index := AudioServer.get_bus_index(_bus)
		if index > 0:
			AudioServer.remove_bus(index)

func _physics_process(delta: float) -> void:
	_airtime += delta
	var distance := speaker.global_position.distance_to(_ears.global_position)
	var radius: float = SETTINGS.ranges[level - 1]
	if distance >= radius:
		speaker.volume_db = QUIET_DB
		return

	_ray.from = speaker.global_position
	_ray.to = _ears.global_position
	var blocked := not get_world_3d().direct_space_state.intersect_ray(_ray).is_empty()
	_obstruction = move_toward(_obstruction, 1.0 if blocked else 0.0, delta * 5.0)
	var ratio: float = distance / SETTINGS.clear_distance
	var gain := pow(1.0 + ratio * ratio, -0.72) * (1.0 - smoothstep(radius * 0.55, radius, distance))
	var db: float = SETTINGS.gains_db[level - 1] + linear_to_db(gain) - _obstruction * SETTINGS.blocked_loss_db
	speaker.volume_db = maxf(QUIET_DB, db)
	var far := smoothstep(SETTINGS.clear_distance, radius * 0.75, distance)
	var cutoff := lerpf(SETTINGS.near_cutoff_hz, SETTINGS.far_cutoff_hz, far)
	_filter.cutoff_hz = lerpf(cutoff, SETTINGS.blocked_cutoff_hz, _obstruction)
