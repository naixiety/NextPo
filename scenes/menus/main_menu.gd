extends Control

# Scene paths
const MODE_SELECT = "res://scenes/menus/mode_select.tscn"
const HELP = "res://scenes/menus/help.tscn"
const CREDITS = "res://scenes/menus/credits.tscn"

var fade_in_on_open := false

# Buttons
@onready var play_button: Button = $CenterContainer/MenuContent/MenuButtons/PlayButton
@onready var help_button: Button = $CenterContainer/MenuContent/MenuButtons/HelpButton
@onready var credits_button: Button = $CenterContainer/MenuContent/MenuButtons/CreditsButton
@onready var exit_button: Button = $CenterContainer/MenuContent/MenuButtons/ExitButton
@onready var opening_fade: ColorRect = $OpeningFade


func _ready() -> void:
	SoundManager.enter_menu()
	play_button.pressed.connect(_on_play_pressed)
	help_button.pressed.connect(_on_help_pressed)
	credits_button.pressed.connect(_on_credits_pressed)
	exit_button.pressed.connect(_on_exit_pressed)
	for button: Button in [play_button, help_button, credits_button, exit_button]:
		button.mouse_entered.connect(SoundManager.play_ui.bind(&"hover"))
	if fade_in_on_open:
		opening_fade.show()
		var fade := create_tween()
		fade.tween_property(opening_fade, "color:a", 0.0, 0.55)
		fade.tween_callback(opening_fade.hide)


func _on_play_pressed() -> void:
	SoundManager.play_ui(&"confirm")
	get_tree().change_scene_to_file(MODE_SELECT)


func _on_help_pressed() -> void:
	SoundManager.play_ui(&"click")
	get_tree().change_scene_to_file(HELP)


func _on_credits_pressed() -> void:
	SoundManager.play_ui(&"click")
	get_tree().change_scene_to_file(CREDITS)


func _on_exit_pressed() -> void:
	get_tree().quit()
