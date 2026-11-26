
extends Control

# Scene paths
const MODE_SELECT = "res://scenes/menus/mode_select.tscn"
const HELP = "res://scenes/menus/help.tscn"
const CREDITS = "res://scenes/menus/credits.tscn"

# Buttons
@onready var play_button: Button = $CenterContainer/MenuContent/MenuButtons/PlayButton
@onready var help_button: Button = $CenterContainer/MenuContent/MenuButtons/HelpButton
@onready var credits_button: Button = $CenterContainer/MenuContent/MenuButtons/CreditsButton
@onready var exit_button: Button = $CenterContainer/MenuContent/MenuButtons/ExitButton


func _ready() -> void:
	play_button.pressed.connect(_on_play_pressed)
	help_button.pressed.connect(_on_help_pressed)
	credits_button.pressed.connect(_on_credits_pressed)
	exit_button.pressed.connect(_on_exit_pressed)


func _on_play_pressed() -> void:
	get_tree().change_scene_to_file(MODE_SELECT)


func _on_help_pressed() -> void:
	get_tree().change_scene_to_file(HELP)


func _on_credits_pressed() -> void:
	get_tree().change_scene_to_file(CREDITS)


func _on_exit_pressed() -> void:
	get_tree().quit()
