extends CanvasLayer

signal quit_requested

@onready var pause_button: Button = $PauseButton
@onready var overlay: Control = $Overlay
@onready var resume_button: Button = %Resume
@onready var quit_button: Button = %QuitToMenu
@onready var quit_confirmation: ConfirmationDialog = $QuitConfirmation


func _ready() -> void:
	pause_button.pressed.connect(_pause_game)
	resume_button.pressed.connect(_resume_game)
	quit_button.pressed.connect(_ask_to_quit)
	quit_confirmation.confirmed.connect(_quit_to_menu)


func _pause_game() -> void:
	get_tree().paused = true
	pause_button.hide()
	overlay.show()
	resume_button.grab_focus()


func _resume_game() -> void:
	overlay.hide()
	pause_button.show()
	get_tree().paused = false
	pause_button.grab_focus()


func _ask_to_quit() -> void:
	quit_confirmation.dialog_text = "Return to the main menu? Continue will restart this shift." \
		if GameManager.is_story_mode() else "Return to the main menu and end this run?"
	quit_confirmation.popup_centered()


func _quit_to_menu() -> void:
	get_tree().paused = false
	quit_requested.emit()
