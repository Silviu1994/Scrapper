class_name PlayerName
extends RefCounted

# The name the player signed with. The one place that reads and writes it: it is kept in the save that
# the game hands over. A scene with no save file, as the test yard, keeps it in memory only.
const MAX_LENGTH := 20

static var _save: SolSave
static var _name := ""

static func use(save: SolSave) -> void:
	_save = save if save and save.path else null

static func _read() -> String:
	return _save.player_name() if _save else _name

# Why it could not be kept, or nothing.
static func _write(value: String) -> String:
	if _save:
		return _save.set_player_name(value)
	_name = value
	return ""

static func signed() -> bool:
	return not _read().is_empty()

# Who Sol's papers are made out to. Unsigned, the bill's own word.
static func current() -> String:
	return _read() if signed() else SolSave.BILL.customer

# Takes what was typed. With nothing left of it the name is the bill's own word. Returns why it
# could not be kept, or nothing.
static func sign_as(typed: String) -> String:
	# The spaces at the start go first, so that they take no room from the name.
	var cleaned := _allowed(typed).lstrip(" ").left(MAX_LENGTH).rstrip(" ")
	return _write(cleaned if cleaned else SolSave.BILL.customer)

# What stands on the line while typing. A space at the start stays, so that a first name can be
# rewritten, and takes no room of its own.
static func clean(typed: String) -> String:
	var kept := _allowed(typed)
	return kept.left(MAX_LENGTH + kept.length() - kept.lstrip(" ").length())

# Only letters, also with accents, single spaces, hyphens and apostrophes.
static func _allowed(typed: String) -> String:
	var allowed := RegEx.create_from_string("[\\p{L}\\p{M} '’\\-]")
	var kept := ""
	for found: RegExMatch in allowed.search_all(typed):
		var letter := found.get_string()
		if letter != " " or not kept.ends_with(" "):
			kept += letter
	return kept

# Only for a name kept in memory.
static func forget() -> void:
	_save = null
	_name = ""
