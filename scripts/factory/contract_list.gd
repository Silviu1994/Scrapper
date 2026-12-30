class_name ContractList
extends Resource

## The contract a game opens in.
@export var opening: ContractTerms
## The job a new game starts with, before the first of the places. It is on no travel page.
@export var start: ContractTerms
## The places of the truck's travel page, jobs among them, in the order listed.
@export var places: Array[TravelPlace] = []
