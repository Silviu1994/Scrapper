class_name SolSave
extends RefCounted

# What the player has with Sol: the credits, the debt, and the iron of the last finished contract
# until it is sold. Its own file, never the map layout. Each change is one write, so nothing is paid twice.
const SafeFile := preload("res://scripts/systems/safe_file.gd")
const PATH := "user://sol_save.json"
## The previews in tools/ write here instead.
const PREVIEW_PATH := "user://sol_preview.json"
const VERSION := 3
const BILL: SolBill = preload("res://data/sol_bill.tres")

var path: String
var found := false # A readable save is on disk.
var read_error := ""
var _protected := false

var credits := 0
var paid := 0 # Paid off the bill so far. It only goes up.
var iron_sold := 0 # Every ingot ever sold to Sol.
var upgrades: Array[String] = [] # IDs of the upgrades bought at the booth.
# The last finished contract: ingots brought back, ingots melted, the minimum and one ingot's price.
var iron := 0
var melted := 0
var minimum := 0
var price := 0
var sold := false
var taken := 0 # Sol's share of that sale, once it is made.

func _init(file := "") -> void:
	path = file

# Ingots waiting to be sold. While there are any, the contract is not finished.
func unsold() -> int:
	return 0 if sold else iron

func total() -> int:
	return iron * price

func owed() -> int:
	return maxi(0, BILL.total() - paid)

# Sol's part of an amount: its cut, and never more than is still owed.
func share_of(amount: int) -> int:
	return mini(BILL.cut(amount), owed())

# Sol's part of the last contract's sale: as it was taken, or as it would be now.
func share() -> int:
	return taken if sold else share_of(total())

# The most that can be paid extra.
func payable() -> int:
	return mini(credits, owed())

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
	return _change({"iron": brought, "melted": melted_iron, "minimum": minimum_iron, "price": iron_price, "sold": false,
		"taken": 0})

# Sells every waiting ingot, less Sol's share. With none waiting it does nothing.
func sell() -> String:
	if not unsold():
		return ""
	var cut := share_of(total())
	return _change({"sold": true, "taken": cut, "credits": credits + total() - cut, "paid": paid + cut,
		"iron_sold": iron_sold + iron})

# Pays extra off the bill, as far as the credits and the debt reach.
func pay(amount: int) -> String:
	var sum := mini(amount, payable())
	if sum <= 0:
		return ""
	return _change({"credits": credits - sum, "paid": paid + sum})

# The credits still short of a tool's price.
func missing(id: String) -> int:
	return maxi(0, GameState.UPGRADES[id].price - credits)

# Buys one of the booth's tools, paid in full. One already owned, or too dear, does nothing.
func buy(id: String) -> String:
	if id in upgrades or id not in GameState.booth_tools() or missing(id):
		return ""
	var owned := upgrades.duplicate()
	owned.append(id)
	return _change({"credits": credits - GameState.UPGRADES[id].price, "upgrades": owned})

# Takes the new values only if they reach the disk.
func _change(values: Dictionary) -> String:
	if _protected:
		return read_error
	var before := {}
	for key: String in values:
		before[key] = get(key)
		set(key, values[key])
	var json := JSON.stringify({"version": VERSION, "credits": credits, "paid": paid, "iron_sold": iron_sold,
		"upgrades": upgrades, "contract": {"iron": iron, "melted": melted, "minimum": minimum, "price": price, "sold": sold, "taken": taken}})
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
	if not last is Dictionary or typeof(last.get("sold")) != TYPE_BOOL:
		return false
	for key: String in ["credits", "paid", "iron_sold"]:
		if not _count(data.get(key)):
			return false
	for key: String in ["iron", "melted", "minimum", "price", "taken"]:
		if not _count(last.get(key)):
			return false
	var owned: Variant = data.get("upgrades")
	if not owned is Array:
		return false
	var ids: Array[String] = []
	for id: Variant in owned:
		if not id is String or id in ids:
			return false
		# A tool from an older game is left out, not held against the save.
		if GameState.UPGRADES.has(id):
			ids.append(id)
	upgrades = ids
	credits = int(data.credits)
	paid = int(data.paid)
	iron_sold = int(data.iron_sold)
	iron = int(last.iron)
	melted = int(last.melted)
	minimum = int(last.minimum)
	price = int(last.price)
	sold = last.sold
	taken = int(last.taken)
	return true

# JSON decodes numbers as floats.
static func _count(value: Variant) -> bool:
	return typeof(value) == TYPE_FLOAT and value >= 0 and value == floorf(value)
