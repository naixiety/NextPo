extends Control

signal close_requested
signal retry_requested
signal profile_opened(profile: Dictionary)
signal results_shown

const DocumentPortrait = preload("res://scenes/documents/document_portrait.gd")

var panel: PanelContainer
var status: Label
var body: VBoxContainer
var profiles: Array[Dictionary] = []
var first_result_button: Button
var comparison
var comparison_enabled := true


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	mouse_force_pass_scroll_events = false
	var backdrop := ColorRect.new()
	backdrop.color = Color(0.03, 0.07, 0.08, 0.76)
	backdrop.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(backdrop)
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	# Center normal play; the tutorial can reserve space for its guide.
	panel = PanelContainer.new()
	add_child(panel)
	set_inspection_mode(true)
	var style := StyleBoxFlat.new()
	style.bg_color = Color("#14282d")
	style.border_color = Color("#6d9298")
	style.set_border_width_all(3)
	panel.add_theme_stylebox_override("panel", style)

	var margin := MarginContainer.new()
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 28)
	panel.add_child(margin)
	var content := VBoxContainer.new()
	content.add_theme_constant_override("separation", 16)
	margin.add_child(content)

	var header := HBoxContainer.new()
	content.add_child(header)
	var heading := _label("MASA | Municipal Records", 38)
	heading.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(heading)
	var close := _button("Close")
	close.pressed.connect(func(): close_requested.emit())
	header.add_child(close)
	content.add_child(HSeparator.new())
	status = _label("", 24)
	content.add_child(status)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	content.add_child(scroll)
	body = VBoxContainer.new()
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 12)
	scroll.add_child(body)
	content.add_child(_label("San Ignacio Municipal Database | Authorized personnel only", 20))
	visibility_changed.connect(_on_visibility_changed)
	hide()


func set_inspection_mode(enabled: bool) -> void:
	comparison_enabled = enabled
	# Center the panel horizontally and vertically for regular applicants.
	panel.anchor_left = 0.17 if enabled else 0.34
	panel.anchor_top = 0.10 if enabled else 0.12
	panel.anchor_right = 0.83 if enabled else 0.96
	panel.anchor_bottom = 0.90 if enabled else 0.92
	panel.offset_left = 0.0
	panel.offset_top = 0.0
	panel.offset_right = 0.0
	panel.offset_bottom = 0.0


func _on_visibility_changed() -> void:
	if not visible and is_instance_valid(comparison):
		comparison.close_record()


func show_loading() -> void:
	_clear_body()
	status.text = "Retrieving municipal records..."
	var progress := ProgressBar.new()
	progress.indeterminate = true
	progress.custom_minimum_size.y = 24
	body.add_child(progress)


func show_error(message: String) -> void:
	_clear_body()
	status.text = message
	body.add_child(_label("Connection interrupted. Retry the lookup.", 26))
	var retry := _button("Retry lookup")
	retry.pressed.connect(func(): retry_requested.emit())
	body.add_child(retry)


func show_results(records: Array[Dictionary]) -> void:
	profiles = records
	_clear_body()
	status.text = "%d matching record(s) found" % profiles.size()
	if profiles.is_empty():
		body.add_child(_label("No municipal records found.", 28))
	else:
		body.add_child(_label("Select a name to inspect its full record.", 24))
		for i in range(profiles.size()):
			var profile: Dictionary = profiles[i]
			var button := _button("%02d   %s" % [i + 1, profile["name"]])
			button.alignment = HORIZONTAL_ALIGNMENT_LEFT
			button.pressed.connect(_open_profile.bind(i))
			body.add_child(button)
			if i == 0:
				first_result_button = button
	results_shown.emit()


func reset() -> void:
	hide()
	profiles = []
	_clear_body()
	status.text = ""


func _open_profile(index: int) -> void:
	if index < 0 or index >= profiles.size():
		return
	var profile: Dictionary = profiles[index]
	_clear_body()
	status.text = "Citizen profile %d of %d" % [index + 1, profiles.size()]
	var back := _button("< Back to records")
	back.pressed.connect(func(): show_results(profiles))
	body.add_child(back)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 26)
	body.add_child(row)
	var photo := Control.new()
	photo.custom_minimum_size = Vector2(220, 220)
	photo.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	row.add_child(photo)
	DocumentPortrait.add_layers(photo, profile["appearance"], Rect2(0, 0, 220, 220))
	var fields := VBoxContainer.new()
	fields.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	fields.add_theme_constant_override("separation", 6)
	row.add_child(fields)
	for field in [
		["Citizen ID", "citizen_id"],
		["Full name", "name"], ["Date of birth", "birth_date"], ["Age", "age"],
		["Registered address", "address"], ["Civil status", "civil_status"],
		["Violations", "violations"], ["Outstanding warrants", "warrants"],
		["Tax status", "tax_status"], ["Voter status", "voter_status"],
	]:
		fields.add_child(_label("%s: %s" % [field[0], str(profile[field[1]])], 26))
	body.add_child(_label("Check identity and eligibility against the applicant's documents and the rulebook.", 22))
	if is_instance_valid(comparison):
		comparison.configure_record(profile, comparison_enabled, self)
	profile_opened.emit(profile)


func _clear_body() -> void:
	if is_instance_valid(comparison):
		comparison.close_record()
	first_result_button = null
	for child in body.get_children():
		body.remove_child(child)
		child.queue_free()


func _label(value: String, font_size: int) -> Label:
	var label := Label.new()
	label.text = value
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", Color("#e1eeed"))
	return label


func _button(value: String) -> Button:
	var button := Button.new()
	button.text = value
	button.custom_minimum_size.y = 54
	button.add_theme_font_size_override("font_size", 26)
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	return button
