class_name WorkshopRadio
extends Gear

# The radio: E, the wheel and R work it where it stands, G picks it up, and it plays on in the hands.
# Each station plays its songs in turn and round again, and goes on while nobody listens.
# Its home is the shelf in the cab. Where the workshop has no kit it stays there.
const SETTINGS := preload("res://data/radio.tres")
const Art := preload("res://scripts/factory/radio_art.gd")
const Spot := preload("res://scripts/factory/radio_spot.gd")
const ID := "radio"
const QUIET_DB := -100.0
# Where the sound comes from: its grille, or by the player's side while carried.
const GRILLE := Vector3(-0.201, 0, 0.21)
const AT_SIDE := Vector3(0.25, -0.3, -0.5)

# The set is left as it was from map to map, like the sound choice. Not saved to disk.
static var _on_choice := false
static var _level_choice := 3
static var _station_choice := 0
# The programme's clock, and how far into its songs each station was when the session's clock began.
# The latter is picked at random. Tests set both.
static var airtime := 0.0
static var starts := {}
var settings: Resource = SETTINGS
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
	get: return settings.stations[station_index].title
var song_index := 0
var portable := false
var sounds: GameAudio
# A child of the town, so that moving the set never stops the programme.
var speaker := AudioStreamPlayer3D.new()
var _face: Art
var _held_face: Art
var _filter := AudioEffectLowPassFilter.new()
var _bus := ""
var _ray := PhysicsRayQueryParameters3D.new()
var _obstruction := 0.0
var _check := 0.0

func _init() -> void:
	title = ID
	name = "WorkshopRadio"
	worked = true
	home_word = "shelf"

func setup(world: ScrapTown, on: GearStand) -> void:
	speaker.name = "Speaker"
	# Keep the stream running past earshot. Only the mix fades out.
	speaker.attenuation_model = AudioStreamPlayer3D.ATTENUATION_DISABLED
	speaker.attenuation_filter_cutoff_hz = 20500.0
	speaker.volume_db = QUIET_DB
	world.add_child(speaker)
	speaker.finished.connect(_next_song)
	super(world, on)
	_ray.collision_mask = 3
	_ray.exclude = [get_rid(), on.get_rid(), player.get_rid()]
	_tune()

func at_home() -> bool:
	return not carried and get_parent() == hooks

func go_home() -> void:
	town._lift_from_shelf(ID)
	_stand(true, home)

# On its shelf, or standing wherever it was set down.
func _stand(shelved: bool, pose: Transform3D) -> void:
	_face = Art.new()
	_face.build(_place(pose, shelved))
	_show(_face)
	var box := BoxShape3D.new()
	box.size = Spot.BOUNDS.size
	var hit := CollisionShape3D.new()
	hit.shape = box
	hit.position = Spot.BOUNDS.get_center()
	add_child(hit)
	speaker.global_position = _mouth()
	_placed()

func take_blocker() -> String:
	return ScrapTown.TOO_BIG if player.ladder else ""

func take() -> bool:
	if not portable or not super():
		return false
	# It comes to face the player again.
	turn = 0
	town._lift_from_shelf(ID)
	_show(_held_face)
	speaker.global_position = _mouth()
	return true

func _draw_held(parent: Node3D) -> void:
	parent.position = Vector3(0.47, -0.36, -0.8)
	parent.rotation_degrees = Vector3(6, -24, 0)
	parent.scale = Vector3.ONE * 0.34
	_held_face = Art.new()
	_held_face.build(parent)

func _find_spot() -> Dictionary:
	return Spot.find(self)

func _draw_preview(parent: Node3D) -> void:
	Art.new().build(parent)

func _spot_shape() -> String:
	return ID

func _set_down() -> void:
	if spot.get("home", false):
		go_home()
		return
	_stand(false, spot.pose)
	if spot.on:
		town._rest_on_shelf(ID, spot.on)

func toggle() -> void:
	powered = not powered
	_show(_face)
	sounds.cue("open")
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
				station_index = (station_index + 1) % settings.stations.size()
				_tune()
				sounds.cue("open", true)
			KEY_EQUAL, KEY_KP_ADD: change = 1
			KEY_MINUS, KEY_KP_SUBTRACT: change = -1
			_: return false
	else:
		return false
	level = clampi(level + change, 1, settings.ranges.size())
	_show(_face)
	return true

# The needle and the tuning knob go evenly from the first station to the last.
func _show(face: Art) -> void:
	var last: int = settings.stations.size() - 1
	face.display(powered, level, station_name, float(station_index) / last if last > 0 else 0.5)

func _tune() -> void:
	speaker.stop()
	sync_sound()

# Where the station's programme is now: which song, and how many seconds into it.
func on_air() -> Dictionary:
	var songs: Array = settings.stations[station_index].songs
	var total := _song_start(songs.size())
	if not starts.has(station_index):
		starts[station_index] = randf() * total
	var at := fposmod(airtime + starts[station_index], total)
	var song := 0
	while song < songs.size() - 1 and at >= songs[song].get_length():
		at -= songs[song].get_length()
		song += 1
	return {"song": song, "at": at}

# Seconds from the top of the station's programme to the start of this song.
func _song_start(song: int) -> float:
	var seconds := 0.0
	for i in song:
		seconds += settings.stations[station_index].songs[i].get_length()
	return seconds

func _play(song: int, at: float) -> void:
	song_index = song
	speaker.stream = settings.stations[station_index].songs[song]
	speaker.play(at)
	# At once, so that a song is never heard at the last one's volume.
	_mix(0.0)

# The clock is put where the sound is, so the two never drift apart.
func _next_song() -> void:
	var songs: Array = settings.stations[station_index].songs
	var song := (song_index + 1) % songs.size()
	starts[station_index] = fposmod(_song_start(song) - airtime, _song_start(songs.size()))
	_play(song, 0.0)

# A song with no ending of its own is eased in and faded out.
func _fade() -> float:
	var song := speaker.stream as AudioStreamOggVorbis
	if song not in settings.loops:
		return 1.0
	var at := speaker.get_playback_position()
	return (clampf(at / settings.loop_fade_in, 0.0, 1.0)
			* clampf((song.get_length() - at) / settings.loop_fade_out, 0.0, 1.0))

func sync_sound() -> void:
	if not powered or not sounds.playback_enabled or not sounds.state.sound_enabled:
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
		var now := on_air()
		_play(now.song, now.at)

# Not on leaving the tree: it does that every time it is moved.
func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE and not _bus.is_empty():
		var index := AudioServer.get_bus_index(_bus)
		if index > 0:
			AudioServer.remove_bus(index)

func _mouth() -> Vector3:
	return player.eyes.global_transform * AT_SIDE if carried else global_transform * GRILLE

func _physics_process(delta: float) -> void:
	_check -= delta
	if _check <= 0 and not carried and not at_home():
		_check = 0.2
		if not Spot.supported(self, global_transform):
			go_home()
			cue.emit("detach")
			notice.emit("The radio is back on its shelf")
	speaker.global_position = _mouth()
	airtime += delta
	if powered:
		_mix(delta)

func _mix(delta: float) -> void:
	var ears := player.eyes.global_position
	var distance := speaker.global_position.distance_to(ears)
	var radius: float = settings.ranges[level - 1]
	if distance >= radius:
		speaker.volume_db = QUIET_DB
		return

	if carried:
		# Nothing is between it and the one who holds it.
		_obstruction = 0.0
	else:
		_ray.from = speaker.global_position
		_ray.to = ears
		var blocked := not get_world_3d().direct_space_state.intersect_ray(_ray).is_empty()
		_obstruction = move_toward(_obstruction, 1.0 if blocked else 0.0, delta * 5.0)
	var ratio: float = distance / settings.clear_distance
	var gain := pow(1.0 + ratio * ratio, -0.72) * (1.0 - smoothstep(radius * 0.55, radius, distance))
	var db: float = (settings.gains_db[level - 1] + linear_to_db(gain * _fade())
			- _obstruction * settings.blocked_loss_db)
	speaker.volume_db = maxf(QUIET_DB, db)
	var far := smoothstep(settings.clear_distance, radius * 0.75, distance)
	var cutoff := lerpf(settings.near_cutoff_hz, settings.far_cutoff_hz, far)
	_filter.cutoff_hz = lerpf(cutoff, settings.blocked_cutoff_hz, _obstruction)
