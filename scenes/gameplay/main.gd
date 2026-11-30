
extends Node2D

# CAMERA SETTINGS

const CITIZEN_VIEW = Vector2(960, 540)
const DESK_VIEW = Vector2(960, 1620)
const CAMERA_DURATION = 0.45

# CITIZEN SETTINGS

const CITIZEN_INTERVAL = 0.2
const MedicalAssistanceCase = preload("res://systems/medical_assistance_case.gd")
const HAPPY_EXPRESSION = preload("res://assets/characters/expressions/happy.PNG")
const SAD_EXPRESSION = preload("res://assets/characters/expressions/sad.PNG")

@onready var camera: Camera2D = $Camera2D
@onready var citizen = $Citizen
@onready var speaker_button: Button = $SpeakerButton
@onready var speaker_announcement: Label = $SpeakerAnnouncement
@onready var document_desk = $DocumentDesk
@onready var citation_popup: AcceptDialog = $CitationPopup

enum View { CITIZEN, DESK }

var current_view: View = View.CITIZEN
var camera_tween: Tween

var citizen_generator = CitizenGenerator.new()
var current_citizen: Dictionary = {}
var current_case: Dictionary = {}
var case_rng := RandomNumberGenerator.new()

var is_transitioning: bool = false
var is_submitting := false


func _ready() -> void:
	camera.position = CITIZEN_VIEW

	citizen.hide()
	speaker_button.visible = GameManager.is_story_mode()
	document_desk.reference_tools.visible = GameManager.is_story_mode()
	speaker_button.pressed.connect(_on_speaker_pressed)
	document_desk.close_up.approval_confirmed.connect(_approve_application)
	document_desk.close_up.rejection_requested.connect(document_desk.reference_tools.open_for_rejection)
	document_desk.reference_tools.rejection_cancelled.connect(document_desk.close_up.cancel_rejection)
	document_desk.reference_tools.rejection_confirmed.connect(_reject_application)

	if GameManager.is_arcade_mode():
		await spawn_citizen()


func _on_speaker_pressed() -> void:
	if is_transitioning or not current_citizen.is_empty():
		return

	speaker_button.disabled = true
	speaker_announcement.show()
	await spawn_citizen()
	speaker_announcement.hide()
	speaker_button.disabled = not current_citizen.is_empty()


func dismiss_story_applicant() -> void:
	if is_transitioning or current_case.is_empty():
		return

	is_transitioning = true
	document_desk.clear_packet()
	await citizen.depart()
	_finish_story_applicant()


func _approve_application() -> void:
	await _submit_application(true, [])


func _reject_application(reasons: Array[String]) -> void:
	await _submit_application(false, reasons)


func _submit_application(approved: bool, reasons: Array[String]) -> void:
	if not GameManager.is_story_mode() or is_transitioning or current_case.is_empty():
		return

	is_transitioning = true
	is_submitting = true
	var error := MedicalAssistanceCase.decision_error(current_case, approved, reasons)
	if not error.is_empty():
		SaveManager.citations += 1

	document_desk.close_up.stamp_decision(approved)
	await get_tree().create_timer(0.85).timeout
	document_desk.close_up.close()
	switch_view(View.CITIZEN)
	await document_desk.return_packet()

	citizen.set_expression(HAPPY_EXPRESSION if approved else SAD_EXPRESSION)
	await get_tree().create_timer(0.65).timeout
	await citizen.depart()

	if not error.is_empty():
		citation_popup.dialog_text = "%s\n\nCitations: %d" % [error, SaveManager.citations]
		citation_popup.popup_centered()
		await citation_popup.visibility_changed

	is_submitting = false
	_finish_story_applicant()


func _finish_story_applicant() -> void:
	current_case = {}
	current_citizen = {}
	is_transitioning = false
	speaker_button.disabled = false


# KEYBOARD INPUT

func _input(event: InputEvent) -> void:

	if event is InputEventKey and event.pressed \
		and not event.echo:

		if event.keycode == KEY_R:
			if GameManager.is_arcade_mode():
				next_citizen()
			elif OS.is_debug_build():
				# Debug shortcut to preview a fresh applicant.
				dismiss_story_applicant()


# MOUSE INPUT

func _unhandled_input(event: InputEvent) -> void:
	if is_submitting:
		return

	if event is InputEventMouseButton and event.pressed:

		if event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			switch_view(View.DESK)

		elif event.button_index == MOUSE_BUTTON_WHEEL_UP:
			switch_view(View.CITIZEN)


# CAMERA SYSTEM

func switch_view(new_view: View) -> void:

	if current_view == new_view or document_desk.blocks_camera():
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
	if GameManager.is_story_mode():
		current_case = MedicalAssistanceCase.generate(current_citizen["gender"], case_rng)

	apply_citizen_appearance()

	await citizen.arrive()

	if GameManager.is_story_mode():
		document_desk.show_packet(current_case, current_citizen)

	is_transitioning = false


func next_citizen() -> void:
	if is_transitioning:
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


func apply_citizen_appearance() -> void:

	citizen.set_appearance(
		current_citizen["body"],
		current_citizen["clothes"],
		current_citizen["hair"],
		current_citizen["expression"],
		current_citizen["accessory"]
	)
