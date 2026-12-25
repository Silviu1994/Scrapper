class_name SaveManager
extends Node

signal save_failed
signal before_snapshot
const VERSION := 8
const BLOCK_PATH := "user://first_block_demo.json"
const FIELDS := ["version", "block", "block_exited", "line", "refined", "purchased", "sound_enabled"]
const AUTOSAVE_SECONDS := 15.0
const MAX_BYTES := 1024 * 1024
const INVALID := -1
const Slots := preload("res://scripts/factory/workshop_slots.gd")

var sites: SiteManager
var state: GameState
var path := ""
var elapsed := 0.0
var status := ""
var _last_written := ""
var _valid_primary := false

func setup(filename: String, manager: SiteManager) -> void:
	sites = manager
	state = sites.state
	path = filename
	set_process(not path.is_empty())

func _process(delta: float) -> void:
	elapsed += delta
	if elapsed >= AUTOSAVE_SECONDS:
		elapsed = 0.0
		save()

func _snapshot() -> Dictionary:
	before_snapshot.emit()
	return {
		"version": VERSION, "block": sites.block.snapshot(), "block_exited": state.block_exited,
		"line": state.line.snapshot(), "refined": state.refined, "purchased": state.purchased,
		"sound_enabled": state.sound_enabled,
	}

func load_progress() -> bool:
	if path.is_empty():
		return false
	var found := false
	for candidate: String in [path, path + ".tmp", path + ".bak"]:
		if not FileAccess.file_exists(candidate):
			continue
		found = true
		var text := _read(candidate)
		var json := JSON.new()
		if json.parse(text) != OK or not json.data is Dictionary:
			continue
		var data: Dictionary = json.data
		if _number(data.get("version")) and data.version > VERSION and candidate == path:
			status = "Newer save   /   Saving disabled"
			path = ""
			return false
		var loads := {}
		if not validate(data, loads):
			continue
		sites.block.restore(data.block)
		state.block_exited = data.block_exited
		state.line.restore(data.line, loads)
		state.purchased.assign(data.purchased)
		state.sound_enabled = data.sound_enabled
		for key in state.refined:
			state.refined[key] = int(data.refined[key])
		_valid_primary = candidate == path
		if _valid_primary:
			_last_written = text
		else:
			status = "Progress recovered from backup"
		return true
	if found:
		# Set an unusable or older file aside. Never overwrite it.
		status = "Save not compatible   /   Starting fresh"
		if FileAccess.file_exists(path):
			var quarantine := path + ".invalid-" + str(Time.get_unix_time_from_system())
			if DirAccess.rename_absolute(path, quarantine) != OK:
				status = "Save not compatible   /   Saving disabled"
				path = ""
	return false

func _read(filename: String) -> String:
	var file := FileAccess.open(filename, FileAccess.READ)
	if not file or file.get_length() > MAX_BYTES:
		return ""
	return file.get_as_text()

func save() -> bool:
	if path.is_empty():
		return false
	var data := _snapshot()
	var text := JSON.stringify(data, "", true, true)
	if text == _last_written and FileAccess.file_exists(path) and _read(path) == text:
		status = ""
		return true
	if not validate(data) or not _write(text):
		status = "Save failed   /   Check local storage"
		save_failed.emit()
		return false
	_last_written = text
	_valid_primary = true
	status = ""
	return true

func _write(text: String) -> bool:
	var temp := path + ".tmp"
	var file := FileAccess.open(temp, FileAccess.WRITE)
	if not file:
		return false
	file.store_string(text)
	file.flush()
	var error := file.get_error()
	file.close()
	if error != OK or _read(temp) != text:
		return false
	# Keep the last known good file. Never rotate a broken primary over a backup.
	if _valid_primary and FileAccess.file_exists(path) and _read(path) == _last_written:
		if DirAccess.copy_absolute(path, path + ".bak.tmp") != OK:
			return false
		if DirAccess.rename_absolute(path + ".bak.tmp", path + ".bak") != OK:
			return false
	return DirAccess.rename_absolute(temp, path) == OK

func _number(value: Variant) -> bool:
	return (value is int or value is float) and is_finite(value)

func _amount(n: Variant) -> bool:
	return _number(n) and n >= 0 and n <= 1000000 and floorf(n) == n

func _ids(value: Variant, allowed: Array) -> bool:
	if not value is Array or value.size() > allowed.size():
		return false
	var seen := {}
	for id in value:
		if not id is String or not id in allowed or seen.has(id):
			return false
		seen[id] = true
	return true

func validate(data: Dictionary, loads: Dictionary = {}) -> bool:
	# Validate everything before changing the live game. JSON decodes numbers as floats.
	if data.size() != FIELDS.size() or not data.has_all(FIELDS):
		return false
	if not _number(data.version) or data.version != VERSION:
		return false
	if not data.sound_enabled is bool or not data.block_exited is bool:
		return false
	if not _ids(data.purchased, GameState.UPGRADES.keys()):
		return false
	if not data.refined is Dictionary or data.refined.size() != state.refined.size():
		return false
	for key in state.refined:
		if not _amount(data.refined.get(key)):
			return false
	var record: Variant = data.line
	if not record is Dictionary or not record.has_all(state.line.snapshot().keys()):
		return false
	if not record.crafted is Dictionary or record.crafted.size() != data.purchased.size() or not _ids(record.crafted.keys(), data.purchased):
		return false
	var spent := 0
	for id: String in data.purchased:
		var item := GameState.UPGRADES[id]
		if item.prerequisite != "" and item.prerequisite not in data.purchased:
			return false
		spent += item.metal
	var removed := {}
	if not _block_progress(data, removed):
		return false
	var earned := _line_yield(data, removed, loads)
	if earned == INVALID:
		return false
	# Fully processed block loads have no physical owner left.
	for id: String in removed:
		if loads.has(id):
			continue
		var spec := state.line.wreck_spec(id, removed[id])
		if Slots.accepts(spec):
			return false
		earned += ScrapLine.scrap_for(spec)
	# Reconcile in scrap. Pending jobs, purchases and finished metal
	# (including carried and shelved bars) are whole ingots.
	var ingots := int(record.pending + spent + data.refined.metal)
	return earned == int(record.output + record.shreds + record.scrap_remainder) + ingots * ScrapLine.SCRAP_PER_INGOT

# Structural supports live in the block snapshot, while their removable
# components are persisted with per-fastener work in the factory line.
func _vehicle_progress(block: Dictionary, detached: Dictionary) -> bool:
	for key: String in block.removed + block.partial.keys():
		for id: String in sites.block_manifest[key].components:
			if not detached.has(id):
				return false
	return true

func _valid_position(xyz: Variant) -> bool:
	return (xyz is Array and xyz.size() == 3 and xyz.all(_number)
		and ScrapLine.valid_drop(Vector3(xyz[0], xyz[1], xyz[2])))

func _valid_storage(record: Dictionary, metal: int, removed: Dictionary) -> bool:
	if not _amount(record.held_iron) or record.held_iron > ScrapLine.SETTINGS.iron_batch:
		return false
	if (not _amount(record.racked_iron) or record.racked_iron > ScrapLine.SETTINGS.iron_capacity
			or record.racked_iron + record.held_iron > metal):
		return false
	if record.held_iron > 0 and (record.held != "" or record.held_device != ""):
		return false
	if not record.racked_parts is Dictionary:
		return false
	# Wreck recipes are reconstructed on load, after validation. Resolve them
	# from the saved block here without changing the live catalog.
	var shelved := {}
	for id in record.racked_parts:
		if removed.has(id):
			shelved[id] = state.line.wreck_spec(id, removed[id])
		elif state.line.catalog.has(id):
			shelved[id] = state.line.catalog[id]
	return Slots.valid(record.racked_parts, record.dropped, shelved)

# Claim an ingredient only after all live owners have been accounted for.
# Erasing it from the local yield pools prevents both reuse and scrap payout.
func _claim_crafted(crafted: Dictionary, detached: Dictionary, removed: Dictionary, loads: Dictionary) -> bool:
	for upgrade: String in crafted:
		var ids: Variant = crafted[upgrade]
		var recipe := GameState.UPGRADES[upgrade].ingredients
		if not ids is Array or ids.size() != recipe.size():
			return false
		for i in ids.size():
			var id: Variant = ids[i]
			if not id is String:
				return false
			var spec: Dictionary
			if detached.erase(id):
				spec = state.line.catalog[id]
			elif removed.has(id) and not loads.has(id):
				spec = state.line.wreck_spec(id, removed[id])
				removed.erase(id)
			else:
				return false
			if not Slots.matches_ingredient(spec, recipe[i]):
				return false
	return true

func _valid_devices(record: Dictionary, detached: Dictionary) -> bool:
	var held: Variant = record.held_device
	var positions: Variant = record.device_positions
	var turns: Variant = record.device_turns
	if not held is String or not positions is Dictionary or not turns is Dictionary:
		return false
	if held != "" and record.held != "":
		return false
	# A moved assembly can later be dismantled completely. Its old position
	# remains valid, but lifting it requires at least one attached component.
	var devices := {}
	for id: String in state.line.catalog:
		var spec: Dictionary = state.line.catalog[id]
		if ScrapLine.device_part(spec):
			var object_id: String = spec.object_id
			devices[object_id] = not detached.has(id) or devices.get(object_id, false)
	if held != "" and not devices.get(held, false):
		return false
	for object_id in positions:
		if not devices.has(object_id) or not _valid_position(positions[object_id]):
			return false
	for object_id in turns:
		if not devices.has(object_id) or not _amount(turns[object_id]) or turns[object_id] > 3:
			return false
	return true

# Return the scrap already paid out, or INVALID. Vehicles and appliances store
# per-fastener progress. Other block loads derive theirs from the block snapshot.
func _line_yield(data: Dictionary, removed: Dictionary, loads: Dictionary) -> int:
	var record: Dictionary = data.line
	var catalog := state.line.catalog
	if not record.bolts is Dictionary or not record.dropped is Dictionary:
		return INVALID
	var detached := {}
	for id in record.bolts:
		var work: Variant = record.bolts[id]
		if not catalog.has(id) or not work is Array or work.size() != catalog[id].get("bolts", -1):
			return INVALID
		for i in work.size():
			if not _number(work[i]) or work[i] < 0 or work[i] > 1:
				return INVALID
			if work[i] > 0 and not Connections.can_work(catalog[id].connections[i], data.purchased):
				return INVALID
		if work.is_empty() or work.min() == 1.0:
			detached[id] = true
	if not _ids(record.ready, detached.keys()):
		return INVALID
	for id in record.ready:
		if not ScrapLine.portable(catalog[id]) and not catalog[id].has("footprint"):
			return INVALID
	for id in record.bolts:
		for required in catalog[id].requires:
			if not detached.has(required) or required in record.ready:
				return INVALID
	for id in record.dropped:
		if not _valid_position(record.dropped[id]):
			return INVALID
	var active: Array = record.dropped.keys() + record.ready
	for key in ["held", "shredding"]:
		if not record[key] is String:
			return INVALID
		if record[key] != "":
			active.append(record[key])
	if not _valid_devices(record, detached) or not _vehicle_progress(data.block, detached):
		return INVALID
	if not _valid_storage(record, int(data.refined.metal), removed):
		return INVALID
	# Every live load has exactly one owner.
	for id in active:
		var spec: Dictionary
		if detached.erase(id):
			spec = catalog[id]
		elif removed.has(id) and not loads.has(id):
			loads[id] = removed[id]
			spec = state.line.wreck_spec(id, removed[id])
		else:
			return INVALID
		if record.shredding == id and Slots.accepts(spec):
			return INVALID
	if not _claim_crafted(record.crafted, detached, removed, loads):
		return INVALID
	for key in ["output", "shreds", "pending", "scrap_remainder"]:
		if not _amount(record[key]):
			return INVALID
	if record.scrap_remainder >= ScrapLine.SCRAP_PER_INGOT:
		return INVALID
	for key in ["shred_fraction", "melt_fraction"]:
		if not _number(record[key]) or record[key] < 0 or record[key] >= 1:
			return INVALID
	if (record.shredding == "" and record.shred_fraction != 0) or (record.pending == 0 and record.melt_fraction != 0):
		return INVALID
	# Whatever remains has gone through the Shredder. Valuables never do.
	var earned := 0
	for id: String in detached:
		if Slots.accepts(catalog[id]):
			return INVALID
		earned += ScrapLine.scrap_for(catalog[id])
	return earned

func _block_progress(data: Dictionary, removed: Dictionary) -> bool:
	var progress: Variant = data.block
	var manifest := sites.block_manifest
	if not progress is Dictionary or not _ids(progress.get("removed"), manifest.keys()):
		return false
	if not progress.get("partial") is Dictionary:
		return false
	if data.block_exited and "Gate" not in progress.removed:
		return false
	for key in progress.removed + progress.partial.keys():
		if not manifest.has(key) or (not data.block_exited and key.begins_with("Fence")):
			return false
		var part: PartDefinition = manifest[key].data
		if not Connections.can_work(part.connection, data.purchased) or (part.tier > 1 and "powered" not in data.purchased):
			return false
		for required in manifest[key].requires:
			if required not in progress.removed:
				return false
		if progress.partial.has(key):
			var hp: Variant = progress.partial[key]
			if key in progress.removed or not _number(hp) or hp <= 0 or hp >= part.durability:
				return false
		else:
			removed["block/" + key] = part
	return true
