extends Resource

# One station: its name on the dial, and its songs in the order they are played.
@export var title := ""
@export var songs: Array[AudioStreamOggVorbis] = []
