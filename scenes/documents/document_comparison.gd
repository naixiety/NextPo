extends Control

const DocumentPortrait = preload("res://scenes/documents/document_portrait.gd")

# Snapshots reuse the actual rendered document, including defects and field values.
# This is an inspection tool only: it never evaluates discrepancies or submits a case.
class ComparisonPane:
	extends Control

	var document: Control
	var document_size := Vector2.ZERO

	func build(snapshot: Control) -> void:
		size_flags_horizontal = Control.SIZE_EXPAND_FILL
		size_flags_vertical = Control.SIZE_EXPAND_FILL
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		clip_contents = true
		document = snapshot
		document_size = snapshot.size
		add_child(document)
		document.mouse_filter = Control.MOUSE_FILTER_IGNORE
		document.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
		document.size = document_size
		resized.connect(_fit)
		_fit.call_deferred()

	func _fit() -> void:
		if not is_instance_valid(document) or not is_inside_tree():
			return
		if document_size.x <= 0.0 or document_size.y <= 0.0:
			return
		var usable := (size - Vector2(16, 16)).max(Vector2(1, 1))
		var factor := minf(usable.x / document_size.x, usable.y / document_size.y)
		document.size = document_size
		document.scale = Vector2.ONE * factor
		document.position = (size - document_size * factor) * 0.5


var toolbar: HBoxContainer
var pin_button: Button
var compare_button: Button
var clear_button: Button
var pin_status: Label
var modal: Control
var back_button: Button
var panes: HBoxContainer
var pinned: Control
var pinned_id := ""
var pinned_title := ""
var current_paper: TextureRect
var current_record: Dictionary = {}
var current_record_source: Control
var comparison_underlay: Control
var saved_underlay_modulate := Color.WHITE
var current_id := ""
var current_title := ""
var available := false


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	toolbar = HBoxContainer.new()
	toolbar.position = Vector2(24, 24)
	toolbar.add_theme_constant_override("separation", 10)
	toolbar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(toolbar)
	pin_button = _button("Pin document", toolbar)
	pin_button.pressed.connect(_pin_current)
	compare_button = _button("Compare", toolbar)
	compare_button.pressed.connect(_open_comparison)
	clear_button = _button("Clear pin", toolbar)
	clear_button.pressed.connect(_clear_pin)
	pin_status = Label.new()
	pin_status.add_theme_font_size_override("font_size", 22)
	toolbar.add_child(pin_status)

	modal = Control.new()
	add_child(modal)
	modal.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	modal.mouse_filter = Control.MOUSE_FILTER_STOP
	modal.mouse_force_pass_scroll_events = false
	# Transparent input-blocking surface: the original workspace remains visible.
	# No backdrop, title, instructions, document captions, or separators.
	back_button = _button("Back", modal)
	back_button.position = Vector2(24, 24)
	back_button.custom_minimum_size.x = 100
	back_button.pressed.connect(close_comparison)
	var margin := MarginContainer.new()
	modal.add_child(margin)
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	margin.add_theme_constant_override("margin_left", 96)
	margin.add_theme_constant_override("margin_right", 96)
	margin.add_theme_constant_override("margin_top", 88)
	margin.add_theme_constant_override("margin_bottom", 40)
	panes = HBoxContainer.new()
	panes.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panes.add_theme_constant_override("separation", 56)
	panes.size_flags_vertical = Control.SIZE_EXPAND_FILL
	margin.add_child(panes)
	# Keep Back above the paper area, with Pause remaining on its existing layer.
	modal.move_child(back_button, -1)
	modal.hide()
	hide()


func configure(document_id: String, paper: TextureRect, enabled: bool) -> void:
	close_comparison()
	current_record = {}
	current_record_source = null
	current_id = document_id
	current_title = document_id.capitalize()
	current_paper = paper
	set_available(enabled)


func configure_record(profile: Dictionary, enabled: bool, source: Control = null) -> void:
	close_comparison()
	current_paper = null
	current_record = profile.duplicate(true)
	current_record_source = source
	current_id = "record:" + str(profile.get("citizen_id", ""))
	current_title = "Municipal record: " + str(profile.get("name", ""))
	set_available(enabled)


func close_record() -> void:
	if not current_record.is_empty():
		close_document()


func set_available(enabled: bool) -> void:
	available = enabled and (is_instance_valid(current_paper) or not current_record.is_empty()) and not current_id.is_empty()
	if not available:
		close_comparison()
	visible = available
	_refresh_toolbar()


func close_document() -> void:
	close_comparison()
	current_paper = null
	current_record = {}
	current_record_source = null
	current_id = ""
	current_title = ""
	available = false
	hide()


func reset() -> void:
	close_document()
	_clear_pin()


func is_comparing() -> bool:
	return is_instance_valid(modal) and modal.visible


func close_comparison() -> void:
	if not is_instance_valid(modal):
		return
	var was_open := modal.visible
	if is_instance_valid(comparison_underlay):
		comparison_underlay.modulate = saved_underlay_modulate
	comparison_underlay = null
	modal.hide()
	toolbar.show()
	for child in panes.get_children():
		panes.remove_child(child)
		child.queue_free()
	if was_open and available and compare_button.is_visible_in_tree() and not compare_button.disabled:
		compare_button.grab_focus()


func _button(text: String, parent: Control) -> Button:
	var button := Button.new()
	button.text = text
	button.custom_minimum_size.y = 48
	button.add_theme_font_size_override("font_size", 26)
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	parent.add_child(button)
	return button


func _snapshot(source: Control) -> Control:
	var copy := source.duplicate(0) as Control
	copy.mouse_filter = Control.MOUSE_FILTER_IGNORE
	copy.focus_mode = Control.FOCUS_NONE
	copy.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
	copy.scale = Vector2.ONE
	copy.position = Vector2.ZERO
	copy.size = source.size
	return copy


func _snapshot_current() -> Control:
	if not current_record.is_empty():
		return _record_card(current_record)
	if is_instance_valid(current_paper) and current_paper.texture != null:
		return _snapshot(current_paper)
	return null


func _record_card(profile: Dictionary) -> Control:
	# Read-only snapshot of the selected profile, not the hidden correct record.
	var card := ColorRect.new()
	card.color = Color("#14282d")
	card.size = Vector2(860, 860)
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_record_text(card, "MASA | Municipal Records", Rect2(28, 22, 804, 58), 36)
	DocumentPortrait.add_layers(card, profile["appearance"], Rect2(28, 100, 210, 210))
	_record_text(card, str(profile.get("name", "")), Rect2(258, 106, 574, 85), 36)
	_record_text(card, "Citizen ID: " + str(profile.get("citizen_id", "")), Rect2(258, 197, 574, 65), 30)
	_record_text(card, "Date of birth: " + str(profile.get("birth_date", "")), Rect2(258, 256, 574, 62), 30)
	var y := 332.0
	for field in [["Age", "age"], ["Registered address", "address"], ["Civil status", "civil_status"], ["Violations", "violations"], ["Outstanding warrants", "warrants"], ["Tax status", "tax_status"], ["Voter status", "voter_status"]]:
		_record_text(card, "%s: %s" % [field[0], str(profile.get(field[1], ""))], Rect2(28, y, 804, 70), 29)
		y += 70.0
	return card


func _record_text(parent: Control, value: String, bounds: Rect2, font_size: int) -> void:
	var label := Label.new()
	label.text = value
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_color_override("font_color", Color("#e1eeed"))
	label.add_theme_font_size_override("font_size", font_size)
	parent.add_child(label)
	label.position = bounds.position
	label.size = bounds.size


func _pin_current() -> void:
	if not available:
		return
	var snapshot := _snapshot_current()
	if snapshot == null:
		return
	_clear_pin()
	pinned = snapshot
	pinned_id = current_id
	pinned_title = current_title
	_refresh_toolbar()


func _clear_pin() -> void:
	if is_instance_valid(pinned):
		pinned.free()
	pinned = null
	pinned_id = ""
	pinned_title = ""
	_refresh_toolbar()


func _refresh_toolbar() -> void:
	if not is_instance_valid(pin_button):
		return
	var has_pin := is_instance_valid(pinned)
	pin_button.text = "Replace pin" if has_pin else ("Pin record" if not current_record.is_empty() else "Pin document")
	compare_button.disabled = not available or not has_pin or pinned_id == current_id
	clear_button.disabled = not has_pin
	pin_status.text = "Pinned: %s" % pinned_title if has_pin else "No pinned evidence"


func _open_comparison() -> void:
	if not available or not is_instance_valid(pinned) or pinned_id == current_id or is_comparing():
		return
	var snapshot := _snapshot_current()
	if snapshot == null:
		return
	var pinned_copy := _snapshot(pinned)
	close_comparison()
	# Both snapshots are detached from the source before hiding its rendering.
	# Keep the source logically open so camera locks and tutorial/input state stay intact.
	if not current_record.is_empty():
		comparison_underlay = current_record_source
	elif is_instance_valid(current_paper):
		comparison_underlay = current_paper.get_parent() as Control
	if is_instance_valid(comparison_underlay):
		saved_underlay_modulate = comparison_underlay.modulate
		var transparent := saved_underlay_modulate
		transparent.a = 0.0
		comparison_underlay.modulate = transparent
	toolbar.hide()
	modal.show()
	_add_pane(pinned_copy)
	_add_pane(snapshot)
	back_button.grab_focus()


func _add_pane(snapshot: Control) -> void:
	var pane := ComparisonPane.new()
	panes.add_child(pane)
	pane.build(snapshot)


func _exit_tree() -> void:
	if is_instance_valid(pinned):
		pinned.free()
		pinned = null
