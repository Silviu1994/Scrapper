extends RefCounted

# The player's own files are written whole, and an old one is put aside instead of lost.

# Written beside the file first, then renamed over it, so a cut-off write leaves the old file.
static func write(path: String, text: String) -> bool:
	if path.is_empty():
		return false
	var temp := path + ".tmp"
	var file := FileAccess.open(temp, FileAccess.WRITE)
	if not file:
		return false
	file.store_string(text)
	file.close()
	return FileAccess.get_file_as_string(temp) == text and DirAccess.rename_absolute(temp, path) == OK

static func set_aside(path: String) -> bool:
	var backup := path + ".old"
	var number := 2
	while FileAccess.file_exists(backup):
		backup = "%s.old%d" % [path, number]
		number += 1
	return DirAccess.rename_absolute(path, backup) == OK
