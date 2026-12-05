extends RefCounted

const Progression := preload("res://CourseProgression.gd")
const CAREER := "user://career.cfg"

## Boot the normal launch gate from a generated campaign fixture, never a real save.
static func unlock_for_replay(tree: SceneTree, key: String) -> bool:
	var i := Progression.index_of(key)
	if i < 1 or FileAccess.file_exists(CAREER):
		push_error("Use an empty XDG_DATA_HOME for course prototype replays.")
		return false
	var career := ConfigFile.new()
	career.set_value(Progression.COURSES[i - 1].key, "best_ms", 10000)
	if career.save(CAREER) != OK:
		push_error("Could not store prototype replay fixture.")
		return false
	tree.set_meta("launch_selected_level", key)
	return true
