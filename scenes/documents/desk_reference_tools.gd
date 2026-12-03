extends Control

signal rejection_confirmed(reasons: Array[String])
signal rejection_cancelled
signal rulebook_opened
signal record_ready(profile: Dictionary)
signal lookup_started

const MunicipalRecords = preload("res://scenes/documents/municipal_records.gd")
const MunicipalRules = preload("res://systems/municipal_rules.gd")
const MedicalAssistanceCase = preload("res://systems/medical_assistance_case.gd")
const EducationalAssistanceCase = preload("res://systems/educational_assistance_case.gd")
const GENERAL_SECTION := "All applications"

@onready var rulebook_overlay: Control = $ReferenceOverlay/RulebookOverlay
@onready var rulebook_button: Button = $Rulebook
@onready var close_rulebook_button: Button = $ReferenceOverlay/RulebookOverlay/Center/Book/Margin/Contents/Close
@onready var rules: VBoxContainer = $ReferenceOverlay/RulebookOverlay/Center/Book/Margin/Contents/Rules
@onready var selection_prompt: Label = $ReferenceOverlay/RulebookOverlay/Center/Book/Margin/Contents/SelectionPrompt
@onready var rejection_button: Button = $ReferenceOverlay/RulebookOverlay/Center/Book/Margin/Contents/ConfirmRejection
@onready var previous_page: Button = $ReferenceOverlay/RulebookOverlay/Center/Book/Margin/Contents/Navigation/Previous
@onready var next_page: Button = $ReferenceOverlay/RulebookOverlay/Center/Book/Margin/Contents/Navigation/Next
@onready var page_number: Label = $ReferenceOverlay/RulebookOverlay/Center/Book/Margin/Contents/Navigation/PageNumber
@onready var monitor: Button = $Monitor
@onready var monitor_status: Label = $Monitor/Status
@onready var record_photo: Control = $Monitor/Photo
@onready var lookup_timer: Timer = $LookupTimer

var applicant: Dictionary = {}
var appearance: Dictionary = {}
var selecting_reasons := false
var reason_checks: Dictionary[String, CheckBox] = {}
var reason_pages: Dictionary[String, String] = {}
var rule_labels: Array[Label] = []
var rule_sections: Dictionary[String, VBoxContainer] = {}
var page_titles: Array[String] = []
var page_index := 0
var allow_rulebook_open := true
var allow_lookup := true
var required_reading_page := ""
var records_ui = MunicipalRecords.new()
var crash_timer := Timer.new()
var lookup_state := "idle"
var lookup_error := ""
var attempted := false
var current_anomaly := "normal"
var crash_pending := false


func _ready() -> void:
	rulebook_button.pressed.connect(_open_rulebook)
	close_rulebook_button.pressed.connect(_close_rulebook)
	monitor.pressed.connect(_start_lookup)
	lookup_timer.timeout.connect(_show_record)
	rejection_button.pressed.connect(_confirm_rejection)
	previous_page.pressed.connect(_turn_page.bind(-1))
	next_page.pressed.connect(_turn_page.bind(1))
	$ReferenceOverlay.add_child(records_ui)
	records_ui.close_requested.connect(close_records)
	records_ui.retry_requested.connect(_begin_lookup)
	records_ui.profile_opened.connect(_on_profile_opened)
	crash_timer.one_shot = true
	add_child(crash_timer)
	crash_timer.timeout.connect(_crash_during_inspection)
	_build_rules()
	clear_applicant()


func set_applicant(new_applicant: Dictionary, new_appearance: Dictionary) -> void:
	clear_applicant()
	applicant = new_applicant
	appearance = new_appearance
	monitor_status.text = "Click to look up applicant"
	monitor.disabled = false
	monitor.show()


func clear_applicant() -> void:
	_close_rulebook()
	lookup_timer.stop()
	crash_timer.stop()
	records_ui.reset()
	lookup_state = "idle"
	lookup_error = ""
	attempted = false
	current_anomaly = "normal"
	crash_pending = false
	applicant = {}
	appearance = {}
	monitor_status.text = ""
	monitor.disabled = true
	monitor.hide()
	record_photo.hide()


func is_rulebook_open() -> bool:
	return rulebook_overlay.visible


func is_records_open() -> bool:
	return records_ui.visible


func close_records() -> void:
	crash_timer.stop()
	records_ui.hide()


func service_names() -> PackedStringArray:
	var names := PackedStringArray()
	for title: String in rule_sections.keys():
		if title != GENERAL_SECTION:
			names.append(title)
	return names


func _input(event: InputEvent) -> void:
	if is_records_open() and event.is_action_pressed("ui_cancel"):
		close_records()
		get_viewport().set_input_as_handled()
	elif is_rulebook_open() and event.is_action_pressed("ui_cancel"):
		if not close_rulebook_button.disabled:
			_close_rulebook()
		get_viewport().set_input_as_handled()


func _open_rulebook() -> void:
	if not allow_rulebook_open:
		return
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
	page_titles.clear()
	for section_title in rule_sections:
		if not select_reasons or section_title == GENERAL_SECTION or section_title == applicant.get("service", ""):
			page_titles.append(section_title)
	page_index = page_titles.size() - 1 if select_reasons else 0
	_show_page()
	rejection_button.visible = select_reasons
	rejection_button.disabled = true
	selection_prompt.visible = select_reasons
	close_rulebook_button.text = "Back to application" if select_reasons else "Close"
	rulebook_overlay.show()
	close_rulebook_button.grab_focus()


func _turn_page(direction: int) -> void:
	var new_index := page_index + direction
	if new_index < 0 or new_index >= page_titles.size():
		return
	page_index = new_index
	_show_page()


func _show_page() -> void:
	if page_titles[page_index] == required_reading_page:
		required_reading_page = ""
	for title in rule_sections:
		rule_sections[title].visible = title == page_titles[page_index]
	page_number.text = "Page %d of %d" % [page_index + 1, page_titles.size()]
	previous_page.disabled = page_index == 0
	next_page.disabled = page_index == page_titles.size() - 1
	close_rulebook_button.disabled = not required_reading_page.is_empty()


func _close_rulebook() -> void:
	rulebook_overlay.hide()
	if selecting_reasons:
		selecting_reasons = false
		rejection_cancelled.emit()


func _build_rules() -> void:
	_add_rule_section(GENERAL_SECTION, MunicipalRules.RULES)
	_add_rule_section(MedicalAssistanceCase.SERVICE, MedicalAssistanceCase.RULES)
	_add_rule_section(EducationalAssistanceCase.SERVICE, EducationalAssistanceCase.RULES)


func _add_rule_section(title: String, descriptions: Dictionary) -> void:
	var section := VBoxContainer.new()
	section.add_theme_constant_override("separation", 17)
	rules.add_child(section)
	rule_sections[title] = section

	var heading := Label.new()
	heading.text = title
	heading.add_theme_font_size_override("font_size", 38)
	heading.add_theme_color_override("font_color", Color("#382819"))
	section.add_child(heading)

	for rule_id: String in descriptions:
		var description: String = descriptions[rule_id]
		var label := Label.new()
		label.text = description
		label.add_theme_font_size_override("font_size", 29)
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		label.add_theme_color_override("font_color", Color("#382819"))
		section.add_child(label)
		rule_labels.append(label)

		var check := CheckBox.new()
		check.text = description
		check.add_theme_font_size_override("font_size", 29)
		check.add_theme_color_override("font_color", Color("#382819"))
		check.add_theme_color_override("font_hover_color", Color("#5f3519"))
		check.add_theme_color_override("font_pressed_color", Color("#382819"))
		check.add_theme_color_override("font_hover_pressed_color", Color("#5f3519"))
		check.add_theme_color_override("font_focus_color", Color("#382819"))
		check.add_theme_color_override("icon_normal_color", Color("#5f3519"))
		check.add_theme_color_override("icon_pressed_color", Color("#5f3519"))
		check.add_theme_color_override("icon_hover_color", Color("#5f3519"))
		check.add_theme_color_override("icon_hover_pressed_color", Color("#5f3519"))
		section.add_child(check)
		check.hide()
		check.toggled.connect(_update_confirmation)
		reason_checks[rule_id] = check
		reason_pages[rule_id] = title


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
		if page_titles.has(reason_pages[rule_id]) and reason_checks[rule_id].button_pressed:
			selected.append(rule_id)
	return selected


func _start_lookup() -> void:
	if not allow_lookup or monitor.disabled or applicant.is_empty() or is_rulebook_open():
		return
	records_ui.show()
	match lookup_state:
		"idle":
			_begin_lookup()
		"loading":
			records_ui.show_loading()
		"ready":
			_render_results()
		"error":
			records_ui.show_error(lookup_error)


func _begin_lookup() -> void:
	if applicant.is_empty() or lookup_state not in ["idle", "error"]:
		return
	# Technical failures are recoverable. Retrying never rerolls the records.
	current_anomaly = "normal" if attempted else str(applicant.get("municipal_anomaly", "normal"))
	attempted = true
	crash_pending = current_anomaly == "crash"
	var delay: float = applicant.get("municipal_delay", 1.0) if current_anomaly == "slow" else 1.0
	lookup_state = "loading"
	monitor_status.text = "Looking up records..."
	records_ui.show_loading()
	lookup_timer.start(delay)
	lookup_started.emit()


func _show_record() -> void:
	if applicant.is_empty() or lookup_state != "loading":
		return
	if current_anomaly == "failure":
		lookup_state = "error"
		lookup_error = "Lookup failed"
		monitor_status.text = "Lookup failed. Click to retry."
		records_ui.show_error(lookup_error)
		return
	lookup_state = "ready"
	_render_results()


func _render_results() -> void:
	var records: Array[Dictionary] = applicant["municipal_profiles"]
	monitor_status.text = "%d record(s). Click to inspect." % records.size()
	records_ui.show_results(records)


func _on_profile_opened(profile: Dictionary) -> void:
	if crash_pending and crash_timer.is_stopped():
		crash_timer.start(0.9)
	# Tutorial advances when a profile is inspected, not merely when lookup ends.
	record_ready.emit(profile)


func _crash_during_inspection() -> void:
	if applicant.is_empty() or not crash_pending:
		return
	crash_pending = false
	lookup_state = "error"
	lookup_error = "Municipal Records closed unexpectedly"
	monitor_status.text = "System crashed. Click to reopen."
	records_ui.reset()
