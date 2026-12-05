extends RefCounted
## Keeps the bots independent of the player's real save (user://progress.cfg).
## take() snapshots the file bytes and starts from a clean progress state in memory;
## give_back() writes the exact bytes back (or removes a file that did not exist) and reloads them.
## Usage: const SaveGuard := preload("res://ztest/save_guard.gd")
##        var _guard := SaveGuard.take()   ...   SaveGuard.give_back(_guard)

static func take() -> Dictionary:
	var path: String = GameState.PROGRESS_PATH
	var snap := {"existed": FileAccess.file_exists(path), "bytes": PackedByteArray()}
	if snap["existed"]:
		snap["bytes"] = FileAccess.get_file_as_bytes(path)
	GameState.story = {}
	GameState.bosses_defeated = {}
	GameState.loadout = {}
	GameState.last_won = ""
	return snap


static func give_back(snap: Dictionary) -> void:
	if snap.is_empty():
		return
	var path: String = GameState.PROGRESS_PATH
	if bool(snap["existed"]):
		var f := FileAccess.open(path, FileAccess.WRITE)
		if f:
			f.store_buffer(snap["bytes"])
			f.close()
	elif FileAccess.file_exists(path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	GameState.load_progress()
