
extends Node

const SAVE_PATH := "user://savegame.json"
const PENDING_SAVE_PATH := "user://savegame.json.tmp"
const TOTAL_DAYS := 5
const StoryPerformance = preload("res://systems/story_performance.gd")
const Endings = preload("res://systems/ending_manager.gd")

var current_day: int = 1
var citations: int = 0
var public_trust: int = 50
var weekly_stats: Dictionary = StoryPerformance.fresh()
var pending_ending := ""
var ending_viewed := false


func has_save() -> bool:
	return FileAccess.file_exists(SAVE_PATH)


func new_game() -> void:
	current_day = 1
	citations = 0
	public_trust = 50
	weekly_stats = StoryPerformance.fresh()
	pending_ending = ""
	ending_viewed = false
	save_game()


func save_game() -> bool:
	var data := {
		"current_day": current_day,
		"citations": citations,
		"public_trust": public_trust,
		"weekly_stats": weekly_stats,
		"pending_ending": pending_ending,
		"ending_viewed": ending_viewed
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
	public_trust = clampi(int(data.get("public_trust", 50)), 0, 100)
	weekly_stats = StoryPerformance.restore(data.get("weekly_stats", {}))
	pending_ending = str(data.get("pending_ending", ""))
	ending_viewed = bool(data.get("ending_viewed", false))

	return true


func complete_day(day_stats: Dictionary = {}) -> bool:
	if current_day > TOTAL_DAYS:
		return false
	var previous_week := weekly_stats
	var previous_trust := public_trust
	var previous_ending := pending_ending
	var previous_viewed := ending_viewed
	weekly_stats = StoryPerformance.merge_week(weekly_stats, day_stats)
	public_trust = StoryPerformance.trust_after_day(public_trust, day_stats)
	if current_day == TOTAL_DAYS:
		pending_ending = Endings.choose(weekly_stats)
		ending_viewed = false
	current_day += 1
	if save_game():
		return true
	current_day -= 1
	weekly_stats = previous_week
	public_trust = previous_trust
	pending_ending = previous_ending
	ending_viewed = previous_viewed
	return false


func has_pending_ending() -> bool:
	return current_day > TOTAL_DAYS and not pending_ending.is_empty() and not ending_viewed


func mark_ending_viewed() -> bool:
	if not has_pending_ending():
		return false
	ending_viewed = true
	if save_game():
		return true
	ending_viewed = false
	return false
