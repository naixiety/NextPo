
extends Control

const MAIN_MENU = "res://scenes/menus/main_menu.tscn"

const DEFAULT_DURATION = 6.0
const LOGO_DURATION = 3.2
const FADE_DURATION = 0.5
const TYPEWRITER_SPEED = 0.035

@onready var studio_logo: TextureRect = $StudioLogo
@onready var scene_image: TextureRect = $SceneImage
@onready var narration_panel: PanelContainer = $NarrationPanel
@onready var narration_text: Label = $NarrationPanel/NarrationText
@onready var skip_button: Button = $SkipButton

var is_skipping: bool = false

const SLIDES = [
	{
		"image": preload("res://assets/backgrounds/intro/placeholder.png"),
		"text": "In the municipality of San Ignacio, life moves forward one day at a time."
	},
	{
		"image": preload("res://assets/backgrounds/intro/placeholder.png"),
		"text": "As the community grows, so does the need for accessible and reliable public services."
	},
	{
		"image": preload("res://assets/backgrounds/intro/placeholder.png"),
		"text": "At MASA, countless citizens arrive each day, seeking assistance and opportunities."
	},
	{
		"image": preload("res://assets/backgrounds/intro/placeholder.png"),
		"text": "You have been appointed as the newest Public Service Officer."
	},
	{
		"image": preload("res://assets/backgrounds/intro/placeholder.png"),
		"text": "Your first day begins. Every application is a responsibility. Every decision matters."
	}
]


func _ready() -> void:
	skip_button.pressed.connect(_on_skip_pressed)

	studio_logo.hide()
	scene_image.hide()
	narration_panel.hide()
	skip_button.hide()

	await play_studio_logo()

	if is_skipping:
		return

	skip_button.show()

	await play_intro()


# INDIEGO SPLASH SCREEN

func play_studio_logo() -> void:
	studio_logo.show()
	studio_logo.modulate.a = 0.0

	# Fade in
	var fade_in = create_tween()
	fade_in.tween_property(
		studio_logo, "modulate:a", 1.0, FADE_DURATION
	)
	await fade_in.finished

	# Hold logo
	await get_tree().create_timer(
		LOGO_DURATION - FADE_DURATION * 2
	).timeout

	# Fade out
	var fade_out = create_tween()
	fade_out.tween_property(
		studio_logo, "modulate:a", 0.0, FADE_DURATION
	)
	await fade_out.finished

	studio_logo.hide()


# OPENING CINEMATIC

func play_intro() -> void:
	scene_image.show()
	narration_panel.show()

	for slide in SLIDES:
		if is_skipping:
			return

		await play_slide(slide)

	go_to_main_menu()


# INDIVIDUAL SLIDE

func play_slide(slide: Dictionary) -> void:
	scene_image.texture = slide["image"]
	narration_text.text = slide["text"]
	narration_text.visible_characters = 0

	scene_image.modulate.a = 0.0
	narration_panel.modulate.a = 0.0

	var duration: float = slide.get("duration", DEFAULT_DURATION)

	# Fade in
	var fade_in = create_tween().set_parallel(true)

	fade_in.tween_property(
		scene_image, "modulate:a", 1.0, FADE_DURATION
	)

	fade_in.tween_property(
		narration_panel, "modulate:a", 1.0, FADE_DURATION
	)

	# Typewriter narration
	var character_count = narration_text.get_total_character_count()

	var typing_duration = minf(
		character_count * TYPEWRITER_SPEED,
		duration - FADE_DURATION * 2
	)

	var typing_tween = create_tween()

	typing_tween.tween_property(
		narration_text,
		"visible_characters",
		character_count,
		typing_duration
	)

	# Wait before fading out
	await get_tree().create_timer(
		duration - FADE_DURATION
	).timeout

	if is_skipping:
		return

	# Fade out
	var fade_out = create_tween().set_parallel(true)

	fade_out.tween_property(
		scene_image, "modulate:a", 0.0, FADE_DURATION
	)

	fade_out.tween_property(
		narration_panel, "modulate:a", 0.0, FADE_DURATION
	)

	await fade_out.finished


# SKIP BUTTON

func _on_skip_pressed() -> void:
	go_to_main_menu()


# SCENE TRANSITION

func go_to_main_menu() -> void:
	if is_skipping:
		return

	is_skipping = true

	get_tree().change_scene_to_file(MAIN_MENU)
