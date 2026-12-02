extends Control

signal rejection_confirmed(reasons: Array[String])
signal rejection_cancelled
signal rulebook_opened
signal record_ready

const DocumentPortrait = preload("res://scenes/documents/document_portrait.gd")
const MunicipalRules = preload("res://systems/municipal_rules.gd")
const MedicalAssistanceCase = preload("res://systems/medical_assistance_case.gd")
const LOOKUP_DELAY := 3.0

@onready var rulebook_overlay: Control = $ReferenceOverlay/RulebookOverlay
@onready var rulebook_button: Button = $Rulebook
@onready var close_rulebook_button: Button = $ReferenceOverlay/RulebookOverlay/Center/Book/Margin/Contents/Close
@onready var rules: VBoxContainer = $ReferenceOverlay/RulebookOverlay/Center/Book/Margin/Contents/Rules
@onready var selection_prompt: Label = $ReferenceOverlay/RulebookOverlay/Center/Book/Margin/Contents/SelectionPrompt
@onready var rejection_button = $ReferenceOverlay/RulebookOverlay/Center/Book/Margin/Contents/ConfirmRejection
@onready var tablet: Button = $Tablet
@onready var tablet_status: Label = $Tablet/Status
@onready var record_photo: Control = $Tablet/Photo
@onready var lookup_timer: Timer = $LookupTimer

var applicant: Dictionary = {}
var appearance: Dictionary = {}
var selecting_reasons := false
var reason_checks: Dictionary[String, CheckBox] = {}
var rule_labels: Array[Label] = []


func _ready() -> void:
	rulebook_button.pressed.connect(_open_rulebook)
	close_rulebook_button.pressed.connect(_close_rulebook)
	tablet.pressed.connect(_start_lookup)
	lookup_timer.timeout.connect(_show_record)
	rejection_button.confirmed.connect(_confirm_rejection)
	_build_rules()
	clear_applicant()


func set_applicant(new_applicant: Dictionary, new_appearance: Dictionary) -> void:
	clear_applicant()
	applicant = new_applicant
	appearance = new_appearance
	tablet_status.text = "Tap to look up applicant"
	tablet.disabled = false


func clear_applicant() -> void:
	_close_rulebook()
	lookup_timer.stop()
	applicant = {}
	appearance = {}
	tablet_status.text = "Waiting for an applicant"
	tablet.disabled = true
	record_photo.hide()
	for layer in record_photo.get_children():
		record_photo.remove_child(layer)
		layer.queue_free()


func is_rulebook_open() -> bool:
	return rulebook_overlay.visible


func _input(event: InputEvent) -> void:
	if is_rulebook_open() and event.is_action_pressed("ui_cancel"):
		_close_rulebook()
		get_viewport().set_input_as_handled()


func _open_rulebook() -> void:
	_show_rulebook(false)
	rulebook_opened.emit()


func open_for_rejection() -> void:
	_show_rulebook(true)


func _show_rulebook(select_reasons: bool) -> void:
	selecting_reasons = select_reasons
	for label in rule_labels:
		label.visible = not select_reasons
	for check in reason_checks.values():
		check.set_pressed_no_signal(false)
		check.visible = select_reasons
	rejection_button.visible = select_reasons
	rejection_button.disabled = true
	selection_prompt.visible = select_reasons
	close_rulebook_button.text = "Back to application" if select_reasons else "Close"
	rulebook_overlay.show()
	close_rulebook_button.grab_focus()


func _close_rulebook() -> void:
	rulebook_overlay.hide()
	if selecting_reasons:
		selecting_reasons = false
		rejection_cancelled.emit()


func _build_rules() -> void:
	_add_rule_section("All applications", MunicipalRules.RULES)
	_add_rule_section("Medical Assistance", MedicalAssistanceCase.RULES)


func _add_rule_section(title: String, descriptions: Dictionary) -> void:
	var heading := Label.new()
	heading.text = title
	heading.add_theme_font_size_override("font_size", 28)
	heading.add_theme_color_override("font_color", Color("#382819"))
	rules.add_child(heading)

	for rule_id: String in descriptions:
		var description: String = descriptions[rule_id]
		var label := Label.new()
		label.text = description
		label.add_theme_font_size_override("font_size", 23)
		label.add_theme_color_override("font_color", Color("#382819"))
		rules.add_child(label)
		rule_labels.append(label)

		var check := CheckBox.new()
		check.text = description
		check.add_theme_font_size_override("font_size", 23)
		check.add_theme_color_override("font_color", Color("#382819"))
		check.add_theme_color_override("font_hover_color", Color("#5f3519"))
		check.add_theme_color_override("font_pressed_color", Color("#382819"))
		check.add_theme_color_override("font_hover_pressed_color", Color("#5f3519"))
		check.add_theme_color_override("font_focus_color", Color("#382819"))
		check.add_theme_color_override("icon_normal_color", Color("#5f3519"))
		check.add_theme_color_override("icon_pressed_color", Color("#5f3519"))
		check.add_theme_color_override("icon_hover_color", Color("#5f3519"))
		check.add_theme_color_override("icon_hover_pressed_color", Color("#5f3519"))
		rules.add_child(check)
		check.hide()
		check.toggled.connect(_update_confirmation)
		reason_checks[rule_id] = check


func _update_confirmation(_checked: bool) -> void:
	rejection_button.disabled = _selected_reasons().is_empty()


func _confirm_rejection() -> void:
	var reasons := _selected_reasons()
	if not selecting_reasons or reasons.is_empty():
		return
	selecting_reasons = false
	rulebook_overlay.hide()
	rejection_confirmed.emit(reasons)


func _selected_reasons() -> Array[String]:
	var selected: Array[String] = []
	for rule_id in reason_checks:
		if reason_checks[rule_id].button_pressed:
			selected.append(rule_id)
	return selected


func _start_lookup() -> void:
	if tablet.disabled or applicant.is_empty():
		return
	tablet.disabled = true
	tablet_status.text = "Looking up municipal record…"
	lookup_timer.start(LOOKUP_DELAY)


func _show_record() -> void:
	var record_name: String = applicant["municipal_record_name"]
	if record_name.is_empty():
		tablet_status.text = "No municipal record found"
		record_ready.emit()
		return

	tablet_status.text = record_name
	DocumentPortrait.add_layers(record_photo, appearance, Rect2(Vector2.ZERO, record_photo.size))
	record_photo.show()
	record_ready.emit()
