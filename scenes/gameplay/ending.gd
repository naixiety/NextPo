extends Node2D

const Endings = preload("res://systems/ending_manager.gd")
const Characters = preload("res://systems/recurring_characters.gd")
const Cinematic = preload("res://scenes/gameplay/ending_cinematic.gd")
const HAPPY = preload("res://assets/characters/expressions/happy.PNG")
const MAIN_MENU := "res://scenes/menus/main_menu.tscn"

@onready var citizen = $Citizen
@onready var title: Label = $EndingUI/Title
@onready var subtitle: Label = $EndingUI/Subtitle
@onready var dialogue = $EndingUI/DecisionDialogue
@onready var fade: ColorRect = $EndingUI/Fade

func _ready() -> void:
	var preview_id := _debug_preview_id()
	var preview := not preview_id.is_empty()
	if not preview and not SaveManager.has_pending_ending():
		get_tree().change_scene_to_file.call_deferred(MAIN_MENU)
		return
	var id: String = preview_id if preview else SaveManager.pending_ending
	var stats: Dictionary = {"outcomes": [], "returned": []} if preview else SaveManager.weekly_stats
	var trust: int = 50 if preview else SaveManager.public_trust
	# Keep the original office conversation. Reveal the title only after it ends.
	if id == Endings.DISMISSED:
		SoundManager.enter_office()
	else:
		SoundManager.enter_summary()
	title.hide()
	subtitle.hide()
	if not stats.get("returned", []).has("miguel_reyes") and ((id == Endings.BOOK and Endings.has_miguel(stats, "correct_rejection")) or (id == Endings.COMPASSION and Endings.has_miguel(stats, "exception"))):
		var art: Dictionary = Characters.MIGUEL_APPEARANCE
		citizen.set_appearance(art["body"], art["clothes"], art["hair"], HAPPY, art["accessory"])
		citizen.show()
	await dialogue.play_lines(Endings.lines(id, stats, trust))

	# Fade out the office and its audio before introducing the illustration.
	SoundManager.enter_ending_cinematic()
	fade.show()
	var transition := create_tween()
	transition.tween_property(fade, "color:a", 1.0, 0.7)
	await transition.finished

	var cinematic = Cinematic.new()
	cinematic.name = "EndingCinematic"
	$EndingUI.add_child(cinematic)
	$EndingUI.move_child(cinematic, fade.get_index())
	cinematic.configure(id, Endings.title(id), Endings.subtitle(id), preview)
	var reveal := create_tween()
	reveal.tween_property(fade, "color:a", 0.0, 1.1)
	await reveal.finished
	fade.hide()
	await cinematic.reveal_text()
	await cinematic.finish_button.pressed
	cinematic.finish_button.disabled = true
	SoundManager.play_ui(&"confirm")

	# Save only when the player has viewed and dismissed the cinematic.
	# Debug previews never read or mutate story progress.
	while not preview and not SaveManager.mark_ending_viewed():
		cinematic.show_save_error()
		await cinematic.finish_button.pressed
		cinematic.finish_button.disabled = true
	fade.show()
	var exit_tween := create_tween().set_parallel(true)
	exit_tween.tween_property(fade, "color:a", 1.0, 0.85)
	exit_tween.tween_property(cinematic.audio, "volume_db", -55.0, 0.85)
	await exit_tween.finished
	get_tree().change_scene_to_file(MAIN_MENU)


func _debug_preview_id() -> String:
	if not OS.is_debug_build():
		return ""
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--ending-preview="):
			var id: String = arg.trim_prefix("--ending-preview=")
			if id in [Endings.BALANCED, Endings.BOOK, Endings.COMPASSION, Endings.DISMISSED]:
				return id
	return ""
