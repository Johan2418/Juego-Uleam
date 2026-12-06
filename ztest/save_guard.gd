extends RefCounted
## Keeps the bots independent of the player's real save (user://progress.cfg).
## take() snapshots the file bytes and starts from a clean progress state in memory;
## give_back() writes the exact bytes back (or removes a file that did not exist) and reloads them.
## Crash-safe: take() first writes the original bytes to user://progress.cfg.guard; give_back() deletes it.
## If a bot dies before give_back(), the next take() finds the .guard, restores the save from it and goes on.
## Guard format: one header byte ("1" = the save existed, "0" = there was no save) + the original bytes.
## Usage: const SaveGuard := preload("res://ztest/save_guard.gd")
##        var _guard := SaveGuard.take()   ...   SaveGuard.give_back(_guard)

static func guard_path() -> String:
	return String(GameState.PROGRESS_PATH) + ".guard"


static func take() -> Dictionary:
	var path: String = GameState.PROGRESS_PATH
	_recover(path)
	var snap := {"existed": FileAccess.file_exists(path), "bytes": PackedByteArray()}
	if snap["existed"]:
		snap["bytes"] = FileAccess.get_file_as_bytes(path)
	# the guard goes to disk BEFORE anything touches the save
	var g := FileAccess.open(guard_path(), FileAccess.WRITE)
	if g:
		g.store_8(49 if snap["existed"] else 48)
		g.store_buffer(snap["bytes"])
		g.close()
	else:
		push_error("save_guard: could not write %s" % guard_path())
	GameState.story = {}
	GameState.bosses_defeated = {}
	GameState.loadout = {}
	GameState.last_won = ""
	return snap


static func give_back(snap: Dictionary) -> void:
	if snap.is_empty():
		return
	var path: String = GameState.PROGRESS_PATH
	_write_back(path, bool(snap["existed"]), snap["bytes"])
	_remove(guard_path())
	GameState.load_progress()


## A previous run died before give_back(): put the save back from the .guard file.
static func _recover(path: String) -> void:
	if not FileAccess.file_exists(guard_path()):
		return
	var data := FileAccess.get_file_as_bytes(guard_path())
	if data.is_empty():
		_remove(guard_path())
		return
	_write_back(path, data[0] == 49, data.slice(1))
	_remove(guard_path())
	GameState.load_progress()
	print("save_guard: restored after an interrupted run")


static func _write_back(path: String, existed: bool, bytes: PackedByteArray) -> void:
	if existed:
		var f := FileAccess.open(path, FileAccess.WRITE)
		if f:
			f.store_buffer(bytes)
			f.close()
	else:
		_remove(path)


static func _remove(path: String) -> void:
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
