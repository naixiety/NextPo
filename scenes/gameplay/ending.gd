extends Node2D

const Endings = preload("res://systems/ending_manager.gd")
const Characters = preload("res://systems/recurring_characters.gd")
const HAPPY = preload("res://assets/characters/expressions/happy.PNG")
const MAIN_MENU := "res://scenes/menus/main_menu.tscn"

@onready var citizen = $Citizen
@onready var title: Label = $EndingUI/Title
@onready var subtitle: Label = $EndingUI/Subtitle
@onready var dialogue = $EndingUI/DecisionDialogue
@onready var fade: ColorRect = $EndingUI/Fade

func _ready() -> void:
	if not SaveManager.has_pending_ending():
		get_tree().change_scene_to_file.call_deferred(MAIN_MENU)
		return
	SoundManager.enter_summary()
	var id: String = SaveManager.pending_ending
	var stats: Dictionary = SaveManager.weekly_stats
	title.text = Endings.title(id)
	subtitle.text = Endings.subtitle(id)
	if not stats.get("returned", []).has("miguel_reyes") and ((id == Endings.BOOK and Endings.has_miguel(stats, "correct_rejection")) or (id == Endings.COMPASSION and Endings.has_miguel(stats, "exception"))):
		var art: Dictionary = Characters.MIGUEL_APPEARANCE
		citizen.set_appearance(art["body"], art["clothes"], art["hair"], HAPPY, art["accessory"])
		citizen.show()
	await dialogue.play_lines(Endings.lines(id, stats, SaveManager.public_trust))
	while not SaveManager.mark_ending_viewed():
		await dialogue.play_lines([["System", "Could not save ending completion. Click Continue to retry."]])
	fade.show()
	var tween := create_tween()
	tween.tween_property(fade, "color:a", 1.0, 0.65)
	await tween.finished
	get_tree().change_scene_to_file(MAIN_MENU)
