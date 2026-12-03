extends Control

signal rejection_confirmed(reasons: Array[String])
signal rejection_cancelled
signal rulebook_opened
signal record_ready(profile: Dictionary)
signal lookup_started

const MunicipalRecords = preload("res://scenes/documents/municipal_records.gd")
const MunicipalRules = preload("res://systems/municipal_rules.gd")
const StoryServices = preload("res://systems/story_services.gd")
const GENERAL_SECTION := "All applications"
const DOCUMENT_NAMES := {
	"government_id": "Government ID",
	"student_id": "Student ID",
	"business_permit": "Previous Business Permit",
}
const BOOKMARK_TITLES := {
	GENERAL_SECTION: "General Rules",
	"Medical Assistance": "Medical",
	"Educational Assistance": "Education",
}
const REASON_CAPTIONS := {
	"municipal_record": "Missing municipal registration",
	"identity_match": "Identity does not match",
	"form_identity": "Application Form identity mismatch",
	"paper_condition": "Damaged or stained document",
	"id_expiry": "Expired government ID",
	"required_packet": "Missing required documents",
	"certificate_signature": "Unsigned medical certificate",
	"medical_identity": "Patient identity mismatch",
	"medical_amount": "Invalid medical assistance amount",
	"educational_packet": "Missing required documents",
	"student_name": "School Certification name mismatch",
	"student_id_identity": "Student ID name mismatch",
	"student_id_details": "Student ID number or program mismatch",
	"school_signature": "Missing registrar signature",
	"education_amount": "Invalid tuition assistance amount",
	"business_packet": "Missing required documents",
	"permit_owner": "Permit owner mismatch",
	"permit_business": "Business name or type mismatch",
	"permit_signature": "Missing mayor’s signature",
	"permit_expiry": "Expired business permit",
	"clearance_packet": "Missing required documents",
	"clearance_purpose": "Missing clearance purpose",
}

@onready var rulebook_overlay: Control = $ReferenceOverlay/RulebookOverlay
@onready var rulebook_button: Button = $Rulebook
@onready var close_rulebook_button: Button = $ReferenceOverlay/RulebookOverlay/Center/Book/Margin/Contents/Close
@onready var bookmarks: HFlowContainer = $ReferenceOverlay/RulebookOverlay/Center/Book/Margin/Contents/Bookmarks
@onready var rule_scroll: ScrollContainer = $ReferenceOverlay/RulebookOverlay/Center/Book/Margin/Contents/RuleScroll
@onready var rules: VBoxContainer = rule_scroll.get_node("Rules")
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
var rule_sections: Dictionary[String, VBoxContainer] = {}
var bookmark_buttons: Dictionary[String, Button] = {}
var page_titles: Array[String] = []
var page_index := 0
var allow_rulebook_open := true
var allow_lookup := true
var required_reading_page := ""
var reading_start_page := GENERAL_SECTION
var records_ui = MunicipalRecords.new()
var crash_timer := Timer.new()
var lookup_state := "idle"
var lookup_error := ""
var attempted := false
var current_anomaly := "normal"
var crash_pending := false


func _ready() -> void:
	rulebook_button.pressed.connect(_open_rulebook)
	close_rulebook_button.pressed.connect(_close_rulebook.bind(true))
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
		if is_instance_valid(records_ui.comparison) and records_ui.comparison.is_comparing():
			records_ui.comparison.close_comparison()
		else:
			close_records()
		get_viewport().set_input_as_handled()
	elif is_rulebook_open() and event.is_action_pressed("ui_cancel"):
		if not close_rulebook_button.disabled:
			_close_rulebook(true)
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
	for check in reason_checks.values():
		check.set_pressed_no_signal(false)
		check.visible = select_reasons
	page_titles.clear()
	var service: String = applicant.get("service", "")
	for section_title in rule_sections:
		var available := not select_reasons or section_title == GENERAL_SECTION or section_title == service
		bookmark_buttons[section_title].visible = available
		if available:
			page_titles.append(section_title)
	page_index = page_titles.size() - 1 if select_reasons else maxi(0, page_titles.find(reading_start_page))
	_show_page()
	rejection_button.visible = select_reasons
	_update_confirmation(false)
	selection_prompt.visible = select_reasons
	close_rulebook_button.text = "Back to application" if select_reasons else "Close"
	rulebook_overlay.show()
	close_rulebook_button.grab_focus()


func _turn_page(direction: int) -> void:
	var new_index := page_index + direction
	if new_index < 0 or new_index >= page_titles.size():
		return
	page_index = new_index
	SoundManager.play_office(&"page_flip")
	_show_page()


func _open_bookmark(title: String) -> void:
	var index := page_titles.find(title)
	if index == -1:
		return
	if index != page_index:
		SoundManager.play_office(&"page_flip")
	page_index = index
	_show_page()


func _show_page() -> void:
	var active_title := page_titles[page_index]
	if active_title == required_reading_page:
		required_reading_page = ""
	for title in rule_sections:
		var is_active := title == active_title
		rule_sections[title].visible = is_active
		bookmark_buttons[title].set_pressed_no_signal(is_active)
	rule_scroll.set_deferred("scroll_vertical", 0)
	page_number.text = "Page %d of %d" % [page_index + 1, page_titles.size()]
	previous_page.disabled = page_index == 0
	next_page.disabled = page_index == page_titles.size() - 1
	close_rulebook_button.disabled = not required_reading_page.is_empty()


func _close_rulebook(closed_by_player := false) -> void:
	if closed_by_player:
		SoundManager.play_ui(&"back")
	rulebook_overlay.hide()
	if selecting_reasons:
		selecting_reasons = false
		rejection_cancelled.emit()


func _build_rules() -> void:
	_add_rule_section(GENERAL_SECTION, MunicipalRules.RULES)
	for service in StoryServices.SERVICES:
		_add_rule_section(service.SERVICE, service.RULES, service.REQUIRED_DOCUMENTS)


func _add_rule_section(title: String, descriptions: Dictionary, required_documents := []) -> void:
	var bookmark := Button.new()
	bookmark.text = BOOKMARK_TITLES.get(title, title)
	bookmark.tooltip_text = title if title != GENERAL_SECTION else "General Rules"
	bookmark.toggle_mode = true
	bookmark.custom_minimum_size.y = 40
	bookmark.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	bookmark.add_theme_font_size_override("font_size", 25)
	bookmarks.add_child(bookmark)
	bookmark_buttons[title] = bookmark
	bookmark.pressed.connect(_open_bookmark.bind(title))

	var section := VBoxContainer.new()
	section.add_theme_constant_override("separation", 17)
	rules.add_child(section)
	rule_sections[title] = section

	section.add_child(_book_heading(title, 38))
	if required_documents.is_empty():
		section.add_child(_book_heading("Application checks", 31))

	for rule_id: String in descriptions:
		var entry := VBoxContainer.new()
		entry.add_theme_constant_override("separation", 4)
		section.add_child(entry)
		var description: String = descriptions[rule_id]
		var is_packet := description.begins_with("Required:") and not required_documents.is_empty()
		if is_packet:
			entry.add_child(_book_heading("Required documents", 31))
			for document_id: String in required_documents:
				_add_book_bullet(entry, DOCUMENT_NAMES.get(document_id, document_id.capitalize()))
		else:
			_add_book_bullet(entry, description)

		var check := CheckBox.new()
		check.text = REASON_CAPTIONS.get(rule_id, rule_id.replace("_", " ").capitalize())
		check.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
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
		entry.add_child(check)
		check.hide()
		check.toggled.connect(_update_confirmation)
		check.pressed.connect(SoundManager.play_ui.bind(&"toggle"))
		reason_checks[rule_id] = check
		reason_pages[rule_id] = title
		if is_packet:
			section.add_child(_book_heading("Application checks", 31))

	if title == GENERAL_SECTION:
		section.add_child(HSeparator.new())
		section.add_child(_book_heading("Using Municipal Records", 33))
		_add_book_bullet(section, "Find the profile with the same Citizen ID as the Government ID. Then compare name, photo and birth date. The address is supporting context.")
		_add_book_bullet(section, "If the PC fails, retry the lookup before deciding whether a registration is missing.")
		section.add_child(_book_label("Warrants, tax status, voter status and recorded violations are informational unless a service rule explicitly uses them.", 29))


func _book_heading(text: String, font_size: int) -> Label:
	var heading := _book_label(text, font_size)
	heading.theme_type_variation = &"BookHeading"
	heading.add_theme_color_override("font_color", Color("#682f23"))
	return heading


func _add_book_bullet(section: VBoxContainer, text: String) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	row.add_child(_book_label("•", 29))
	var body := _book_label(text, 29)
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(body)
	section.add_child(row)


func _book_label(text: String, font_size: int) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", font_size)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_color_override("font_color", Color("#382819"))
	return label


func _update_confirmation(_checked: bool) -> void:
	var count := _selected_reasons().size()
	rejection_button.disabled = count == 0
	selection_prompt.text = "Select at least one violated rule. Selected: %d" % count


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
	SoundManager.play_office(&"pc_click")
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
		if records_ui.visible:
			SoundManager.play_office(&"pc_error")
		records_ui.show_error(lookup_error)
		return
	lookup_state = "ready"
	_render_results()


func _render_results() -> void:
	var records: Array[Dictionary] = applicant["municipal_profiles"]
	monitor_status.text = "%d record(s). Click to inspect." % records.size()
	records_ui.show_results(records)


func _on_profile_opened(profile: Dictionary) -> void:
	SoundManager.play_ui(&"select")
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
	SoundManager.play_office(&"pc_error")
	records_ui.reset()
