
extends Node2D

# CAMERA SETTINGS

const CITIZEN_VIEW = Vector2(960, 540)
const DESK_VIEW = Vector2(960, 1620)
const CAMERA_DURATION = 0.45

# CITIZEN SETTINGS

const CITIZEN_INTERVAL = 0.2

@onready var camera: Camera2D = $Camera2D
@onready var citizen = $Citizen

enum View { CITIZEN, DESK }

var current_view: View = View.CITIZEN
var camera_tween: Tween

var citizen_generator = CitizenGenerator.new()
var current_citizen: Dictionary = {}

var is_transitioning: bool = false


func _ready() -> void:
	camera.position = CITIZEN_VIEW

	if GameManager.is_story_mode():
		print("STORY MODE")
		print("Current Day: ", SaveManager.current_day)

	elif GameManager.is_arcade_mode():
		print("ARCADE MODE")

	citizen.hide()

	await spawn_citizen()


# KEYBOARD INPUT

func _input(event: InputEvent) -> void:

	if event is InputEventKey and event.pressed \
		and not event.echo:

		if event.keycode == KEY_R:
			print("R DETECTED")
			next_citizen()


# MOUSE INPUT

func _unhandled_input(event: InputEvent) -> void:

	if event is InputEventMouseButton and event.pressed:

		if event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			switch_view(View.DESK)

		elif event.button_index == MOUSE_BUTTON_WHEEL_UP:
			switch_view(View.CITIZEN)


# CAMERA SYSTEM

func switch_view(new_view: View) -> void:

	if current_view == new_view:
		return

	current_view = new_view

	if camera_tween and camera_tween.is_running():
		camera_tween.kill()

	var target_position: Vector2

	if current_view == View.CITIZEN:
		target_position = CITIZEN_VIEW
	else:
		target_position = DESK_VIEW

	camera_tween = create_tween()
	camera_tween.set_trans(Tween.TRANS_CUBIC)
	camera_tween.set_ease(Tween.EASE_IN_OUT)

	camera_tween.tween_property(
		camera,
		"position",
		target_position,
		CAMERA_DURATION
	)


# CITIZEN SYSTEM

func spawn_citizen() -> void:

	if is_transitioning:
		return

	is_transitioning = true

	var generated_citizen = citizen_generator.generate()

	if generated_citizen.is_empty():
		push_error("Failed to generate citizen. Check asset paths.")
		is_transitioning = false
		return

	current_citizen = generated_citizen

	apply_citizen_appearance()

	await citizen.arrive()

	is_transitioning = false

	print("Citizen arrived: ", current_citizen["gender"])


func next_citizen() -> void:
	print("NEXT CITIZEN CALLED")

	if is_transitioning:
		print("Citizen transition in progress.")
		return

	if current_citizen.is_empty():
		await spawn_citizen()
		return

	var generated_citizen = citizen_generator.generate()

	if generated_citizen.is_empty():
		push_error("Failed to generate next citizen.")
		return

	is_transitioning = true

	# Current citizen leaves
	await citizen.depart()

	# Brief interval between citizens
	await get_tree().create_timer(
		CITIZEN_INTERVAL
	).timeout

	# Replace appearance while hidden
	current_citizen = generated_citizen

	apply_citizen_appearance()

	# New citizen arrives
	await citizen.arrive()

	is_transitioning = false

	print("Citizen arrived: ", current_citizen["gender"])


func apply_citizen_appearance() -> void:

	citizen.set_appearance(
		current_citizen["body"],
		current_citizen["clothes"],
		current_citizen["hair"],
		current_citizen["expression"],
		current_citizen["accessory"]
	)

	# Temporary debugging information
	print("=== GENERATED CITIZEN ===")
	print("Gender: ", current_citizen["gender"])
	print("Body: ", current_citizen["body"].resource_path)
	print("Hair: ", current_citizen["hair"].resource_path)
	print("Clothes: ", current_citizen["clothes"].resource_path)
	print("Expression: ", current_citizen["expression"].resource_path)
