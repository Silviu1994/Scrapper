class_name SolSave
extends RefCounted

# What the player has with Sol: the credits, and the iron of the last finished contract until it is
# sold. Its own file, never the map layout. Each change is one write, so nothing is paid twice.
const SafeFile := preload("res://scripts/systems/safe_file.gd")
const PATH := "user://sol_save.json"
## The previews in tools/ write here instead.
const PREVIEW_PATH := "user://sol_preview.json"
const VERSION := 1

var path: String
var found := false # A readable save is on disk.
var read_error := ""
var _protected := false

var credits := 0
# The last finished contract: ingots brought back, ingots melted, the minimum and one ingot's price.
var iron := 0
var melted := 0
var minimum := 0
var price := 0
var sold := false

func _init(file := "") -> void:
	path = file

# Ingots waiting to be sold. While there are any, the contract is not finished.
func unsold() -> int:
	return 0 if sold else iron

func total() -> int:
	return iron * price

func read() -> void:
	if path.is_empty() or not FileAccess.file_exists(path):
		return
	# A parser of its own reports nothing by itself. An unreadable file is reported below.
	var parser := JSON.new()
	var data: Variant = parser.data if parser.parse(FileAccess.get_file_as_string(path)) == OK else null
	if data is Dictionary and data.get("version") is float and data.version < VERSION and SafeFile.set_aside(path):
		read_error = "Old Sol save set aside. Starting anew."
		return
	found = _decode(data)
	if not found:
		# Never replace a file that cannot be read.
		_protected = true
		read_error = "Sol save unreadable. The original file is protected."

# Why the contract could not be handed in, or nothing.
func finish(brought: int, melted_iron: int, minimum_iron: int, iron_price: int) -> String:
	return _change({"iron": brought, "melted": melted_iron, "minimum": minimum_iron, "price": iron_price, "sold": false})

# Sells every waiting ingot. With none waiting it does nothing.
func sell() -> String:
	if not unsold():
		return ""
	return _change({"sold": true, "credits": credits + total()})

# Takes the new values only if they reach the disk.
func _change(values: Dictionary) -> String:
	if _protected:
		return read_error
	var before := {}
	for key: String in values:
		before[key] = get(key)
		set(key, values[key])
	var json := JSON.stringify({"version": VERSION, "credits": credits,
		"contract": {"iron": iron, "melted": melted, "minimum": minimum, "price": price, "sold": sold}})
	if not SafeFile.write(path, json):
		for key: String in before:
			set(key, before[key])
		return "Could not save. Check local storage."
	found = true
	return ""

func _decode(data: Variant) -> bool:
	if not data is Dictionary or typeof(data.get("version")) != TYPE_FLOAT or data.version != VERSION:
		return false
	var last: Variant = data.get("contract")
	if not last is Dictionary or typeof(last.get("sold")) != TYPE_BOOL or not _count(data.get("credits")):
		return false
	for key: String in ["iron", "melted", "minimum", "price"]:
		if not _count(last.get(key)):
			return false
	credits = int(data.credits)
	iron = int(last.iron)
	melted = int(last.melted)
	minimum = int(last.minimum)
	price = int(last.price)
	sold = last.sold
	return true

# JSON decodes numbers as floats.
static func _count(value: Variant) -> bool:
	return typeof(value) == TYPE_FLOAT and value >= 0 and value == floorf(value)
