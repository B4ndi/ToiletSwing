extends RefCounted

const Progression := preload("res://CourseProgression.gd")
const CAREER := "user://career.cfg"

## Boot the normal launch gate from a generated campaign fixture, never a real save.
static func unlock_for_replay(tree: SceneTree, key: String) -> bool:
	var previous := Progression.previous_on_path(key)
	if previous.is_empty() or FileAccess.file_exists(CAREER):
		push_error("Use an empty XDG_DATA_HOME for course prototype replays.")
		return false
	var career := ConfigFile.new()
	career.set_value(previous, "best_ms", 10000)
	if career.save(CAREER) != OK:
		push_error("Could not store prototype replay fixture.")
		return false
	tree.set_meta("launch_selected_level", key)
	return true
