class_name ContractTerms
extends Resource

# One contract is a place: what the travel page says about it, its map and what it asks for.
# It always asks for every component there.
@export var title := ""
@export var map: MapPlan
## How much of the place's iron has to be melted.
@export_range(0.0, 1.0) var iron_share := 0.5
## Things that stand on the place only while this job runs, as rows of [catalog key, position, quarter
## turns]. See PlaceThings.
@export var standing: Array = []
## The workshop's machines work here, also where the map has no kit.
@export var machines := false
## Where the player arrives for this job, and which way they face in degrees. Zero leaves the map's own.
@export var arrival := Vector3.ZERO
@export var arrival_yaw := 0.0
## The job that starts a game: it can be skipped, and finishing it doesn't count as a finished job.
@export var first := false
