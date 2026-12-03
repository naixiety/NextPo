
extends Control

const MAIN_MENU = "res://scenes/menus/main_menu.tscn"
const GAMEPLAY = "res://scenes/gameplay/main.tscn"
const ENDING_SCENE := "res://scenes/gameplay/ending.tscn"
const SLIDE_DISTANCE = 300.0
const SLIDE_DURATION = 0.22

enum GameMode { STORY, ARCADE }

var current_mode: GameMode = GameMode.STORY
var is_animating: bool = false

@onready var center_container: CenterContainer = $CenterContainer

# Mode content
@onready var mode_title: Label = $CenterContainer/ModeContent/ModeTitle
@onready var mode_description: Label = $CenterContainer/ModeContent/ModeDescription

# Action containers
@onready var story_actions: VBoxContainer = $CenterContainer/ModeContent/StoryActions
@onready var arcade_actions: VBoxContainer = $CenterContainer/ModeContent/ArcadeActions

# Story Mode
@onready var progress_label: Label = $CenterContainer/ModeContent/StoryActions/ProgressLabel
@onready var new_game_button: Button = $CenterContainer/ModeContent/StoryActions/NewGameButton
@onready var continue_button: Button = $CenterContainer/ModeContent/StoryActions/ContinueButton

# Arcade Mode
@onready var arcade_play_button: Button = $CenterContainer/ModeContent/ArcadeActions/ArcadePlayButton

# Navigation
@onready var left_button: Button = $LeftButton
@onready var right_button: Button = $RightButton
@onready var back_button: Button = $BackButton

# Confirmation dialog
@onready var confirmation: ConfirmationDialog = $NewGameConfirmation


func _ready() -> void:
	SoundManager.enter_menu()
	left_button.pressed.connect(_on_left_pressed)
	right_button.pressed.connect(_on_right_pressed)
	back_button.pressed.connect(_on_back_pressed)

	new_game_button.pressed.connect(_on_new_game_pressed)
	continue_button.pressed.connect(_on_continue_pressed)
	arcade_play_button.pressed.connect(_on_arcade_play_pressed)

	confirmation.confirmed.connect(_start_new_game)
	confirmation.canceled.connect(SoundManager.play_ui.bind(&"back"))

	update_mode()


# MODE SELECTION

func update_mode() -> void:
	if current_mode == GameMode.STORY:
		mode_title.text = "STORY MODE"
		mode_description.text = "Experience five days as a Public Service Officer. Serve the citizens of San Ignacio, one application at a time."

		story_actions.show()
		arcade_actions.hide()

		left_button.disabled = true
		right_button.disabled = false

		update_story_progress()

	else:
		mode_title.text = "ARCADE MODE"
		mode_description.text = "Start with three minutes. Correct decisions add five seconds. Difficulty increases as you work; three citations end your run."

		story_actions.hide()
		arcade_actions.show()

		left_button.disabled = false
		right_button.disabled = true


func switch_mode(new_mode: GameMode, direction: int) -> void:
	if is_animating or current_mode == new_mode:
		return
	SoundManager.play_ui(&"select")

	is_animating = true

	left_button.disabled = true
	right_button.disabled = true
	back_button.disabled = true

	new_game_button.disabled = true
	continue_button.disabled = true
	arcade_play_button.disabled = true

	var original_x = center_container.position.x

	# Slide the current content out
	var slide_out = create_tween().set_parallel(true)

	slide_out.set_trans(Tween.TRANS_CUBIC)
	slide_out.set_ease(Tween.EASE_IN)

	slide_out.tween_property(
		center_container,
		"position:x",
		original_x - SLIDE_DISTANCE * direction,
		SLIDE_DURATION
	)

	slide_out.tween_property(
		center_container,
		"modulate:a",
		0.0,
		SLIDE_DURATION
	)

	await slide_out.finished

	# Switch content while invisible
	current_mode = new_mode
	update_mode()

	left_button.disabled = true
	right_button.disabled = true
	continue_button.disabled = true

	center_container.position.x = original_x + SLIDE_DISTANCE * direction

	# Slide the new content in
	var slide_in = create_tween().set_parallel(true)

	slide_in.set_trans(Tween.TRANS_CUBIC)
	slide_in.set_ease(Tween.EASE_OUT)

	slide_in.tween_property(
		center_container,
		"position:x",
		original_x,
		SLIDE_DURATION
	)

	slide_in.tween_property(
		center_container,
		"modulate:a",
		1.0,
		SLIDE_DURATION
	)

	await slide_in.finished

	is_animating = false

	back_button.disabled = false
	new_game_button.disabled = false
	arcade_play_button.disabled = false

	update_mode()



# STORY PROGRESS

func update_story_progress() -> void:
	continue_button.text = "Continue"
	if SaveManager.load_game():
		if SaveManager.has_pending_ending():
			progress_label.text = "WEEK COMPLETE — ENDING READY"
			continue_button.text = "Continue to ending"
			continue_button.disabled = false
		elif SaveManager.current_day > SaveManager.TOTAL_DAYS:
			progress_label.text = "STORY COMPLETED"
			continue_button.disabled = true
		else:
			progress_label.text = "DAY %d OF %d" % [
				SaveManager.current_day,
				SaveManager.TOTAL_DAYS
			]

			continue_button.disabled = false
	else:
		progress_label.text = "NOT STARTED"
		continue_button.disabled = true


# NEW GAME

func _on_new_game_pressed() -> void:
	if SaveManager.has_save():
		SoundManager.play_ui(&"click")
		confirmation.popup_centered()
	else:
		_start_new_game()


func _start_new_game() -> void:
	SoundManager.play_ui(&"confirm")
	SaveManager.new_game()
	GameManager.start_story()

	get_tree().change_scene_to_file(GAMEPLAY)


# CONTINUE

func _on_continue_pressed() -> void:
	if SaveManager.load_game():
		if SaveManager.has_pending_ending():
			SoundManager.play_ui(&"confirm")
			GameManager.start_story()
			get_tree().change_scene_to_file(ENDING_SCENE)
		elif SaveManager.current_day <= SaveManager.TOTAL_DAYS:
			SoundManager.play_ui(&"confirm")
			GameManager.start_story()
			get_tree().change_scene_to_file(GAMEPLAY)


# ARCADE MODE

func _on_arcade_play_pressed() -> void:
	SoundManager.play_ui(&"confirm")
	GameManager.start_arcade()

	get_tree().change_scene_to_file(GAMEPLAY)


# NAVIGATION

func _on_left_pressed() -> void:
	switch_mode(GameMode.STORY, -1)


func _on_right_pressed() -> void:
	switch_mode(GameMode.ARCADE, 1)


func _on_back_pressed() -> void:
	SoundManager.play_ui(&"back")
	get_tree().change_scene_to_file(MAIN_MENU)
