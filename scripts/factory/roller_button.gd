class_name RollerButton
extends PushButton

# Folds the scrapper's bed down and up. Lit while it is down.
var scrapper: Scrapper

func setup(owner_of: Scrapper) -> void:
	scrapper = owner_of
	name = "RollerButton"
	build("Roller button", "ROLLERS", Color("71e0ff"), Color("23363e"))
