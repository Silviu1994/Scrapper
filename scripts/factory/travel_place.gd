class_name TravelPlace
extends Resource

# One place on the truck's travel page: a job, or a map with nothing to take apart. The list is in
# data/contracts.tres. A place with a condition of its own extends this and overrides `blocker`.
## The job done there, or null.
@export var contract: ContractTerms
## Where a place without a job is. A job has its own map.
@export var map: MapPlan

func title() -> String:
	return contract.title if contract else map.title

func destination() -> MapPlan:
	return contract.map if contract else map

# Why this place is closed for a reason of its own, or nothing.
func blocker(_save: SolSave) -> String:
	return ""
