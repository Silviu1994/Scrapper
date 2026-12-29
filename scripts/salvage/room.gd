class_name Room
extends Resource

## A finished room of the library. It goes into a house as it is: nothing is turned or mirrored.
## X runs right and Z towards the front of the house.
@export var title := ""
@export var size := Vector2i(6, 6) ## Metres of floor.
@export var floor_finish := "boards" ## One of RoomFloor.FINISHES.
## [device key, metres from the middle of the room, quarter turns, set of Kitchenware on it if any].
## Turn 0 puts the piece's back to the rear wall, 1 to the left, 2 to the front and 3 to the right.
@export var furnishings: Array = []
## Wall side ("front", "rear", "left", "right") to metres from the rear or left end of that side.
## A window or cupboard only goes in where that side is an outer wall of the house.
@export var windows: Dictionary = {}
@export var cupboards: Dictionary = {}
## Windows with a radiator under them, listed like windows. Leave out those with furniture against them.
@export var radiators: Dictionary = {}
## Indoor air conditioners on solid outer wall metres, listed like windows.
@export var air_conditioners: Dictionary = {}
## A pair of curtains at every window that goes in.
@export var curtains := false
## ["rug" or "lamp", metres from the middle of the room, quarter turns] or
## ["picture", "coats", "mirror", "towel_rail", "clock" or "calendar", wall side, metres from the rear or left end of that side].
@export var decor: Array = []
@export var front_door := -1 ## Metre of the front side, or -1 for none.
@export var rear_door := -1 ## Metre of the rear side, or -1 for none.
## The door to the rest of the house: its side, and metres to where it starts.
@export var door_side := ""
@export var door_at := 0.0
