extends Resource

const RadioStation := preload("res://scripts/factory/radio_station.gd")

# Any number of stations, in the order R goes through them.
@export var stations: Array[RadioStation] = []
# Songs made to go round without an ending. In a programme each plays once and is faded out.
@export var loops: Array[AudioStreamOggVorbis] = []
@export var loop_fade_in := 0.5
@export var loop_fade_out := 6.0
@export var ranges: PackedFloat32Array
@export var gains_db: PackedFloat32Array
@export var clear_distance := 5.0
@export var blocked_loss_db := 9.0
@export var blocked_cutoff_hz := 1150.0
@export var far_cutoff_hz := 2000.0
@export var near_cutoff_hz := 12000.0
