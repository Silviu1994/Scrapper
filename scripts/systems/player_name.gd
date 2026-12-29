class_name PlayerName
extends RefCounted

# The name the player signed with. The one place that keeps it, in memory only: it is gone when the
# game is closed, until the save takes it over here.
const MAX_LENGTH := 20

static var _name := ""

# The two places that touch what is kept. The save takes over here.
static func _read() -> String:
	return _name

static func _write(value: String) -> void:
	_name = value

static func signed() -> bool:
	return not _read().is_empty()

# Who Sol's papers are made out to. Unsigned, the bill's own word.
static func current() -> String:
	return _read() if signed() else SolSave.BILL.customer

# Takes what was typed. With nothing left of it the name is the bill's own word. Returns why it
# could not be kept, or nothing.
static func sign_as(typed: String) -> String:
	var cleaned := clean(typed).strip_edges()
	_write(cleaned if cleaned else SolSave.BILL.customer)
	return ""

# Only letters, also with accents, spaces, hyphens and apostrophes. What is not kept, and the spaces
# at the start, take no room: the cut to what fits comes last.
static func clean(typed: String) -> String:
	var allowed := RegEx.create_from_string("[\\p{L}\\p{M} '’\\-]")
	var kept := ""
	for found: RegExMatch in allowed.search_all(typed):
		kept += found.get_string()
	return kept.lstrip(" ").left(MAX_LENGTH)

static func forget() -> void:
	_write("")
