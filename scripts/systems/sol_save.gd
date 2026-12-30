class_name SolSave
extends RefCounted

# What the player has with Sol: the credits, the debt, the tools, and what is kept in the truck until it
# is sold. Its own file, never the map layout. Each change is one write, so nothing is paid twice.
# Every section has a default when it is missing, and a section this game doesn't know is written back
# as it was read, so a later round can add one without a new version.
const SafeFile := preload("res://scripts/systems/safe_file.gd")
const PATH := "user://sol_save.json"
## The previews in tools/ write here instead.
const PREVIEW_PATH := "user://sol_preview.json"
const VERSION := 4
const BILL: SolBill = preload("res://data/sol_bill.tres")
const PRICES: SolPrices = preload("res://data/prices.tres")
## The kind that stands for ingots wherever goods are counted.
const IRON := "iron"
const _SECTIONS := ["version", "money", "owned", "iron", "components", "jobs", "last"]

var path: String
var found := false # A readable save is on disk.
var read_error := ""
var _protected := false

var credits := 0
var paid := 0 # Paid off the bill so far. It only goes up.
var iron_sold := 0 # Every ingot ever sold to Sol.
var earned := 0 # What every sale was worth in all, before Sol's share.
var upgrades: Array[String] = [] # IDs of the upgrades bought from Sol.
var size := 0 # The truck bought, by its place in the workshop sizes.
var iron := 0 # Ingots kept in the truck, not sold yet.
# {"kind": library key, "place": its place on the parts rack}, and "from": the appliance that built it to
# its own size, where one did.
var components: Array[Dictionary] = []
var jobs := {} # Job title to how often it was finished.
var last := {"melted": 0, "minimum": 0} # The last finished job.
var last_sale := {} # {"goods": {kind: count}, "total", "share"} of the sale just made, or nothing.
# The name, the start of the game and whatever a later round adds, as read.
var _others := {}

func _init(file := "") -> void:
	path = file

func owed() -> int:
	return maxi(0, BILL.total() - paid)

# Sol's part of the next amount earned. It is worked out on everything earned so far, so ten sold one by
# one cost the same as ten at once, and it is never more than is still owed.
func share_of(amount: int) -> int:
	return mini(BILL.cut(earned + amount) - BILL.cut(earned), owed())

# The most that can be paid extra.
func payable() -> int:
	return mini(credits, owed())

# Is there anything Sol would pay for?
func has_stock() -> bool:
	return not stock().is_empty()

static func price_of(kind: String) -> int:
	return PRICES.iron if kind == IRON else PRICES.components.get(kind, 0)

func count_of(kind: String) -> int:
	if kind == IRON:
		return iron
	return components.filter(func(entry: Dictionary) -> bool: return entry.kind == kind).size()

# Everything there is to sell, kind to count: ingots first, then in the price list's order.
func stock() -> Dictionary:
	var goods := {}
	for kind: String in [IRON] + PRICES.components.keys():
		var count := count_of(kind)
		if count:
			goods[kind] = count
	return goods

# What these goods would fetch, as far as they are in stock.
func quote(wanted: Dictionary) -> Dictionary:
	var goods := {}
	var total := 0
	for kind: String in wanted:
		var count := mini(wanted[kind], count_of(kind))
		if count > 0 and price_of(kind) > 0:
			goods[kind] = count
			total += count * price_of(kind)
	return {"goods": goods, "total": total, "share": share_of(total)}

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

# The job that starts a game, handed in: what stays in the truck, how it went and that the start is done, in
# one write. It is not counted among the finished ones. Why it could not be saved, or nothing.
func finish_start(brought: int, kept: Array[Dictionary], melted: int, minimum: int) -> String:
	var others := _others.duplicate(true)
	others.start = start_state().merged({"fridge": "done"}, true)
	return _change({"iron": brought, "components": kept.duplicate(true),
		"last": {"melted": melted, "minimum": minimum}, "_others": others})

# The job taken at the kiosk, or brought back to the depot and not handed in yet. Empty with neither.
func job() -> Dictionary:
	return _others.get("job", {})

# The title of the job to drive to, or nothing.
func taken_job() -> String:
	return "" if job().get("waiting", false) else job().get("title", "")

# The title of the job waiting to be handed in, or nothing.
func waiting_job() -> String:
	return job().get("title", "") if job().get("waiting", false) else ""

# One job at a time: with one taken or waiting, another is not.
func take(title: String) -> String:
	return "" if job() else _set_section("job", {"title": title, "waiting": false})

# Back from a job: what stays in the truck and how it went, in one write. It waits to be handed in.
func bring_back(title: String, brought: int, kept: Array[Dictionary], melted: int, minimum: int) -> String:
	var others := _others.duplicate(true)
	others.job = {"title": title, "waiting": true, "melted": melted, "minimum": minimum}
	return _change({"iron": brought, "components": kept.duplicate(true), "_others": others})

# Counts the waiting job as finished. It pays nothing by itself.
func hand_in() -> String:
	var title := waiting_job()
	if not title:
		return ""
	var done := jobs.duplicate()
	done[title] = int(done.get(title, 0)) + 1
	var others := _others.duplicate(true)
	others.erase("job")
	return _change({"jobs": done, "last": {"melted": int(job().get("melted", 0)),
		"minimum": int(job().get("minimum", 0))}, "_others": others})

# Sells that many of one kind, as far as there are, less Sol's share.
func sell(kind: String, count: int) -> String:
	return _sell({kind: count})

func sell_all() -> String:
	return _sell(stock())

func _sell(wanted: Dictionary) -> String:
	last_sale = {}
	var sale := quote(wanted)
	if sale.goods.is_empty():
		return ""
	var left := components.duplicate()
	for kind: String in sale.goods:
		var count: int = sale.goods[kind] if kind != IRON else 0
		for i in range(left.size() - 1, -1, -1):
			if count and left[i].kind == kind:
				left.remove_at(i)
				count -= 1
	var ingots: int = sale.goods.get(IRON, 0)
	var error := _change({"iron": iron - ingots, "iron_sold": iron_sold + ingots, "components": left,
		"earned": earned + sale.total, "paid": paid + sale.share, "credits": credits + sale.total - sale.share})
	if not error:
		last_sale = sale
	return error

# Pays extra off the bill, as far as the credits and the debt reach.
func pay(amount: int) -> String:
	var sum := mini(amount, payable())
	if sum <= 0:
		return ""
	return _change({"credits": credits - sum, "paid": paid + sum})

# The credits still short of a tool's price.
func missing(id: String) -> int:
	return maxi(0, GameState.UPGRADES[id].price - credits)

# Buys one of Sol's tools, paid in full. One already owned, or too dear, does nothing.
func buy(id: String) -> String:
	if id in upgrades or id not in GameState.sold_tools() or missing(id):
		return ""
	var owned := upgrades.duplicate()
	owned.append(id)
	return _change({"credits": credits - GameState.UPGRADES[id].price, "upgrades": owned})

# The signed name, or nothing yet.
func player_name() -> String:
	return _others.get("name", "")

func set_player_name(value: String) -> String:
	return _set_section("name", value)

# How far the start of the game is: "signed", "fridge" ("open", "done" or "skipped") and "lines_ended".
# A save with a finished job has it all behind it.
func start_state() -> Dictionary:
	var over := not jobs.is_empty()
	var state := {"signed": over, "fridge": "done" if over else "open", "lines_ended": over}
	state.merge(_others.get("start", {}), true)
	return state

# Is anything of the start written down? A signed save without it is from before there was one.
func has_start() -> bool:
	return _others.has("start")

func set_start_state(values: Dictionary) -> String:
	var state := start_state()
	state.merge(values, true)
	return _set_section("start", state)

func _set_section(key: String, value: Variant) -> String:
	var others := _others.duplicate(true)
	others[key] = value
	return _change({"_others": others})

# Takes the new values only if they reach the disk.
func _change(values: Dictionary) -> String:
	if _protected:
		return read_error
	var before := {}
	for key: String in values:
		before[key] = get(key)
		set(key, values[key])
	var data := {"version": VERSION,
		"money": {"credits": credits, "paid": paid, "iron_sold": iron_sold, "earned": earned},
		"owned": {"upgrades": upgrades, "size": size}, "iron": iron, "components": components, "jobs": jobs,
		"last": last}
	data.merge(_others)
	if not SafeFile.write(path, JSON.stringify(data)):
		for key: String in before:
			set(key, before[key])
		return "Could not save. Check local storage."
	found = true
	return ""

func _decode(data: Variant) -> bool:
	if not data is Dictionary or typeof(data.get("version")) != TYPE_FLOAT or data.version != VERSION:
		return false
	for key: String in ["money", "owned", "jobs", "last", "start", "job"]:
		if not data.get(key, {}) is Dictionary:
			return false
	var money: Dictionary = data.get("money", {})
	var owned: Dictionary = data.get("owned", {})
	var result: Dictionary = data.get("last", {})
	var numbers := [data.get("iron", 0.0), owned.get("size", 0.0)]
	for key: String in ["credits", "paid", "iron_sold", "earned"]:
		numbers.append(money.get(key, 0.0))
	for key: String in ["melted", "minimum"]:
		numbers.append(result.get(key, 0.0))
	numbers.append_array(data.get("jobs", {}).values())
	var taken: Dictionary = data.get("job", {})
	if not taken.get("title", "") is String or not taken.get("waiting", false) is bool:
		return false
	for key: String in ["melted", "minimum"]:
		numbers.append(taken.get(key, 0.0))
	if not numbers.all(_count) or not data.get("name", "") is String:
		return false
	var tools: Variant = owned.get("upgrades", [])
	if not tools is Array:
		return false
	var ids: Array[String] = []
	for id: Variant in tools:
		if not id is String or id in ids:
			return false
		# A tool from an older game is left out, not held against the save.
		if GameState.UPGRADES.has(id):
			ids.append(id)
	var entries: Variant = data.get("components", [])
	if not entries is Array:
		return false
	var kept: Array[Dictionary] = []
	for entry: Variant in entries:
		if not entry is Dictionary or not entry.get("kind") is String or not entry.get("place") is Array:
			return false
		var part := {"kind": entry.kind, "place": entry.place}
		if entry.get("from") is String:
			part.from = entry.from
		kept.append(part)
	upgrades = ids
	components = kept
	size = int(owned.get("size", 0))
	iron = int(data.get("iron", 0))
	credits = int(money.get("credits", 0))
	paid = int(money.get("paid", 0))
	iron_sold = int(money.get("iron_sold", 0))
	earned = int(money.get("earned", 0))
	last = {"melted": int(result.get("melted", 0)), "minimum": int(result.get("minimum", 0))}
	jobs = {}
	for title: String in data.get("jobs", {}):
		jobs[title] = int(data.jobs[title])
	_others = {}
	for key: String in data:
		if key not in _SECTIONS:
			_others[key] = data[key]
	return true

# JSON decodes numbers as floats.
static func _count(value: Variant) -> bool:
	return typeof(value) == TYPE_FLOAT and value >= 0 and value == floorf(value)
