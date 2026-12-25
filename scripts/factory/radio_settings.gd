extends Resource

@export var stations: PackedStringArray
@export var tracks: Array[AudioStreamOggVorbis]
@export var ranges: PackedFloat32Array
@export var gains_db: PackedFloat32Array
@export var clear_distance := 5.0
@export var blocked_loss_db := 9.0
@export var blocked_cutoff_hz := 1150.0
@export var far_cutoff_hz := 2000.0
@export var near_cutoff_hz := 12000.0
