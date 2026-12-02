
extends Node

const SAVE_PATH := "user://savegame.json"
const PENDING_SAVE_PATH := "user://savegame.json.tmp"
const TOTAL_DAYS := 5

var current_day: int = 1
var citations: int = 0
var public_trust: int = 50


func has_save() -> bool:
	return FileAccess.file_exists(SAVE_PATH)


func new_game() -> void:
	current_day = 1
	citations = 0
	public_trust = 50
	save_game()


func save_game() -> bool:
	var data := {
		"current_day": current_day,
		"citations": citations,
		"public_trust": public_trust
	}

	var file := FileAccess.open(PENDING_SAVE_PATH, FileAccess.WRITE)

	if file == null:
		push_error("Unable to save game.")
		return false

	file.store_string(JSON.stringify(data))
	file.flush()
	var write_error := file.get_error()
	file.close()
	if write_error != OK:
		push_error("Unable to write game save.")
		return false

	var rename_error := DirAccess.rename_absolute(
		ProjectSettings.globalize_path(PENDING_SAVE_PATH),
		ProjectSettings.globalize_path(SAVE_PATH)
	)
	if rename_error != OK:
		push_error("Unable to replace game save.")
		return false
	return true


func load_game() -> bool:
	if not has_save():
		return false

	var file := FileAccess.open(SAVE_PATH, FileAccess.READ)

	if file == null:
		return false

	var data = JSON.parse_string(file.get_as_text())
	file.close()

	if not data is Dictionary:
		return false

	current_day = int(data.get("current_day", 1))
	citations = int(data.get("citations", 0))
	public_trust = int(data.get("public_trust", 50))

	return true


func complete_day() -> bool:
	current_day += 1
	if save_game():
		return true
	current_day -= 1
	return false
