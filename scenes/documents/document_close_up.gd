extends CanvasLayer

signal approval_confirmed
signal rejection_requested
signal document_opened(document_id: String)

const UNSIGNED_CERTIFICATE = preload("res://assets/documents/base/medical_nosign.png")
const UNSIGNED_PERMIT = preload("res://assets/documents/base/buspermit_nosign.png")
const TEARS := [
	preload("res://assets/documents/defects/paper_tear_1.png"),
	preload("res://assets/documents/defects/paper_tear_2.png"),
	preload("res://assets/documents/defects/paper_tear_3.png"),
]
const STAINS := [
	preload("res://assets/documents/defects/stain_1.png"),
	preload("res://assets/documents/defects/stain_2.png"),
	preload("res://assets/documents/defects/stain_3.png"),
	preload("res://assets/documents/defects/stain_4.png"),
]
const DocumentPortrait = preload("res://scenes/documents/document_portrait.gd")
const DocumentComparison = preload("res://scenes/documents/document_comparison.gd")
const ApplicationCase = preload("res://systems/application_case.gd")
const StoryCalendar = preload("res://systems/story_calendar.gd")
const APPROVED_STAMP = preload("res://assets/documents/stamps/green_approved.png")
const REJECTED_STAMP = preload("res://assets/documents/stamps/red_rejected.png")
const DOCUMENT_FONT = preload("res://fonts/AchielloRough-Regular.otf")
const SIGNATURE_FONT = preload("res://fonts/AchielloRough-Italic.otf")
const INK := Color("#252736")
const MAX_ID_WIDTH := 640.0
const DECISION_DISTANCE_FRACTION := 0.18

@onready var overlay: Control = $Overlay
@onready var paper: TextureRect = $Overlay/Paper
@onready var close_button: Button = $Overlay/CloseButton
@onready var decision_controls: Control = $Overlay/DecisionControls
@onready var approve_hint: Label = $Overlay/DecisionControls/Approve
@onready var reject_hint: Label = $Overlay/DecisionControls/Reject
@onready var green_edge: TextureRect = $Overlay/DecisionControls/GreenEdge
@onready var red_edge: TextureRect = $Overlay/DecisionControls/RedEdge

var decision_pending := false
var decisions_available := true
var current_document_id := ""
var allow_player_close := true
var stamped := false
var is_id := false
var dragging := false
var backdrop_pressed := false
var press_x := 0.0
var form_start := Vector2.ZERO
var resting_position := Vector2.ZERO
var snap_back: Tween
var comparison_allowed := true
var comparison = DocumentComparison.new()


func _ready() -> void:
	close_button.pressed.connect(_close_from_input)
	overlay.resized.connect(_fit_paper)
	paper.gui_input.connect(_on_paper_input)
	overlay.gui_input.connect(_on_backdrop_input)
	# The same toolbar must be visible over both desk and PC layers.
	var evidence_layer := CanvasLayer.new()
	evidence_layer.layer = 3
	add_child(evidence_layer)
	evidence_layer.add_child(comparison)


func open_document(document_id: String, base_art: Texture2D, applicant: Dictionary, appearance: Dictionary) -> void:
	close()
	current_document_id = document_id
	paper.texture = base_art
	var name_text: String = ApplicationCase.document_field(applicant, document_id, "applicant_name")
	var birth_date: String = ApplicationCase.document_field(applicant, document_id, "birth_date")

	match document_id:
		"application_form":
			_write(applicant["application_number"], 482, 580)
			_write(StoryCalendar.format_date(applicant["application_date"]), 482, 662)
			_write(name_text, 482, 832)
			_write(birth_date, 482, 915)
			_write(applicant["address"], 482, 997)
			_write("—", 482, 1079)
			_write(applicant["service"], 482, 1250)
			if applicant.has("request_purpose"):
				_write(applicant["request_purpose"], 482, 1332)
			if applicant.has("amount_requested"):
				_write(_pesos(applicant["amount_requested"]), 482, 1414)
			if applicant.has("business_name"):
				_write(applicant["business_name"], 482, 1587)
				_write(applicant["business_type"], 482, 1668)
			if not applicant.get("clearance_purpose", "").is_empty():
				_write(applicant["clearance_purpose"], 482, 1748)
		"government_id":
			DocumentPortrait.add_layers(paper, appearance, Rect2(89, 429, 355, 355))
			_write(name_text, 838, 451)
			_write(birth_date, 924, 532)
			_write(applicant["address"], 796, 615)
			_write(applicant["id_number"], 838, 770)
			_write("15 Jan 2024", 865, 851)
			_write(StoryCalendar.format_date(applicant["id_expiry"]), 982, 933)
		"student_id":
			# The supplied 591 x 1004 artwork has a white portrait area and cream labels.
			DocumentPortrait.add_layers(paper, appearance, Rect2(88, 149, 415, 415))
			_write_student_field(name_text, 145, 663, 410)
			_write_student_field(ApplicationCase.document_field(applicant, document_id, "student_number"), 222, 720, 333)
			_write_student_field(ApplicationCase.document_field(applicant, document_id, "program"), 183, 778, 372)
		"medical_certificate":
			var defects: Array = applicant["medical_certificate_defects"]
			if defects.has("missing_signature"):
				paper.texture = UNSIGNED_CERTIFICATE
			_write(name_text, 800, 773)
			_write(birth_date, 800, 894)
			_write("Fracture", 800, 1015)
			_write(StoryCalendar.format_date(applicant["hospital_date"]), 800, 1136)
		"hospital_bill":
			_write(name_text, 468, 588)
			_write(birth_date, 468, 660)
			_write(StoryCalendar.format_date(applicant["hospital_date"]), 468, 732)
			_write(_pesos(applicant["bill_total"]), 468, 1033)
			_write(_pesos(applicant["amount_paid"]), 468, 1105)
			_write(_pesos(applicant["bill_total"] - applicant["amount_paid"]), 610, 1236)
		"school_certification":
			_write(applicant["student_name"], 430, 792)
			_write(applicant["student_number"], 430, 850)
			_write(applicant["program"], 430, 911)
			_write("Enrolled", 430, 972)
			_write(StoryCalendar.format_date(applicant["assessment_date"]), 450, 1205)
			_write(_pesos(applicant["tuition"]), 450, 1263)
			_write(_pesos(applicant["amount_paid"]), 450, 1323)
			_write(_pesos(applicant["tuition"] - applicant["amount_paid"]), 590, 1442)
			_write_registrar_signature(applicant["school_certification_signed"])
		"business_permit":
			if not applicant["permit_signed"]:
				paper.texture = UNSIGNED_PERMIT
			_write(applicant["permit_number"], 529, 624)
			_write(StoryCalendar.format_date(applicant["permit_issued"]), 529, 705)
			_write(applicant["permit_business_name"], 529, 925)
			_write(applicant["permit_owner"], 529, 1004)
			_write(applicant["address"], 529, 1087)
			_write(applicant["permit_business_type"], 529, 1170)
			_write(StoryCalendar.format_date(applicant["permit_expiry"]), 592, 1643)

	# Add damage before fitting and capturing the comparison snapshot.
	_draw_document_damage(ApplicationCase.damage_for(applicant, document_id))
	_set_decision_controls()
	is_id = document_id in ["government_id", "student_id"]
	overlay.show()
	_update_drag_feedback()
	_fit_paper()
	comparison.configure(document_id, paper, comparison_allowed)
	close_button.grab_focus()
	document_opened.emit(document_id)


func clear_comparison() -> void:
	comparison.reset()


func close() -> void:
	comparison.close_document()
	_stop_snap_back()
	current_document_id = ""
	overlay.hide()
	decision_pending = false
	stamped = false
	dragging = false
	backdrop_pressed = false
	close_button.disabled = false
	for child in paper.get_children():
		paper.remove_child(child)
		child.queue_free()
	paper.texture = null


func is_open() -> bool:
	return overlay.visible


func _close_from_input() -> void:
	if allow_player_close and not comparison.is_comparing():
		close()


func set_decisions_available(available: bool) -> void:
	decisions_available = available
	_set_decision_controls()


func _set_decision_controls() -> void:
	decision_controls.visible = (
		current_document_id == "application_form" and decisions_available and not decision_pending and not stamped
	)
	paper.mouse_default_cursor_shape = Control.CURSOR_DRAG if decision_controls.visible else Control.CURSOR_ARROW
	comparison.set_available(comparison_allowed and not decision_pending and not stamped)


func _input(event: InputEvent) -> void:
	if comparison.is_comparing() and event.is_action_pressed("ui_cancel"):
		comparison.close_comparison()
		get_viewport().set_input_as_handled()
		return
	if not is_open() or not allow_player_close or decision_pending or stamped:
		return
	if event.is_action_pressed("ui_cancel"):
		close()
		get_viewport().set_input_as_handled()


func _on_backdrop_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			backdrop_pressed = true
		else:
			var paper_bounds := Rect2(paper.position, paper.size * paper.scale)
			if backdrop_pressed and allow_player_close and not decision_pending and not stamped and not paper_bounds.has_point(event.position):
				close()
			backdrop_pressed = false
		overlay.accept_event()


func _on_paper_input(event: InputEvent) -> void:
	if comparison.is_comparing():
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		paper.accept_event()
		var pointer_x: float = (paper.get_global_transform_with_canvas() * event.position).x
		if event.pressed and decision_controls.visible and not decision_pending and not stamped:
			_stop_snap_back()
			press_x = pointer_x
			form_start = paper.position
			dragging = true
			backdrop_pressed = false
		elif not event.pressed and dragging:
			_release_form(pointer_x)
	elif event is InputEventMouseMotion and dragging:
		paper.accept_event()
		_move_form((paper.get_global_transform_with_canvas() * event.position).x)


func _move_form(pointer_x: float) -> void:
	paper.position.x = form_start.x + pointer_x - press_x
	_update_drag_feedback()


func _release_form(pointer_x: float) -> void:
	_move_form(pointer_x)
	dragging = false
	var displacement := pointer_x - press_x
	var decision_distance := overlay.size.x * DECISION_DISTANCE_FRACTION
	if absf(displacement) < decision_distance:
		_update_drag_feedback()
		snap_back = create_tween()
		snap_back.tween_property(paper, "position", resting_position, 0.18).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		return

	paper.position = resting_position
	if displacement < 0.0:
		approval_confirmed.emit()
	else:
		_request_rejection()


func _update_drag_feedback() -> void:
	var displacement := paper.position.x - form_start.x
	var decision_distance := overlay.size.x * DECISION_DISTANCE_FRACTION
	var approval_ready := dragging and displacement <= -decision_distance
	var rejection_ready := dragging and displacement >= decision_distance
	approve_hint.modulate.a = 1.0 if approval_ready else 0.78
	reject_hint.modulate.a = 1.0 if rejection_ready else 0.78
	green_edge.modulate.a = 1.0 if approval_ready else 0.55
	red_edge.modulate.a = 1.0 if rejection_ready else 0.55


func _stop_snap_back() -> void:
	if snap_back and snap_back.is_running():
		snap_back.kill()


func _request_rejection() -> void:
	if not decision_controls.is_visible_in_tree() or decision_pending:
		return
	decision_pending = true
	close_button.disabled = true
	decision_controls.hide()
	comparison.set_available(false)
	rejection_requested.emit()


func cancel_rejection() -> void:
	if not decision_pending:
		return
	decision_pending = false
	close_button.disabled = false
	_set_decision_controls()
	_update_drag_feedback()
	close_button.grab_focus()


func stamp_decision(approved: bool) -> void:
	stamped = true
	decision_pending = false
	close_button.disabled = true
	decision_controls.hide()
	comparison.set_available(false)
	var stamp: Texture2D = APPROVED_STAMP if approved else REJECTED_STAMP
	var stamp_size := stamp.get_size() * (530.0 / stamp.get_size().x)
	_add_art(paper, stamp, Rect2(Vector2((paper.size.x - stamp_size.x) * 0.5, 1805), stamp_size))
	SoundManager.play_office(&"stamp")


func _fit_paper() -> void:
	if paper.texture == null:
		return
	var art_size := paper.texture.get_size()
	var factor := minf((overlay.size.x - 96.0) / art_size.x, (overlay.size.y - 112.0) / art_size.y)
	if is_id:
		factor = minf(factor, MAX_ID_WIDTH / art_size.x)
	_stop_snap_back()
	dragging = false
	paper.size = art_size
	paper.scale = Vector2.ONE * factor
	resting_position = (overlay.size - art_size * factor) * 0.5 + Vector2(0, 24)
	paper.position = resting_position
	_update_drag_feedback()


func _write(value: String, x: float, center_y: float, font: Font = DOCUMENT_FONT) -> void:
	var field := Label.new()
	field.mouse_filter = Control.MOUSE_FILTER_IGNORE
	field.add_theme_color_override("font_color", INK)
	var font_size := 50
	match current_document_id:
		"government_id":
			font_size = 56
		"school_certification":
			font_size = 48
	field.add_theme_font_size_override("font_size", font_size)
	field.add_theme_font_override("font", font)
	paper.add_child(field)
	field.text = value
	field.position = Vector2(x, center_y - field.get_minimum_size().y * 0.5)


func _write_student_field(value: String, x: float, center_y: float, max_width: float) -> void:
	var field := Label.new()
	field.mouse_filter = Control.MOUSE_FILTER_IGNORE
	field.add_theme_color_override("font_color", Color("#fff1d6"))
	field.add_theme_font_override("font", DOCUMENT_FONT)
	var font_size := 30
	field.add_theme_font_size_override("font_size", font_size)
	field.text = value
	while font_size > 16 and field.get_minimum_size().x > max_width:
		font_size -= 1
		field.add_theme_font_size_override("font_size", font_size)
	paper.add_child(field)
	field.position = Vector2(x, center_y - field.get_minimum_size().y * 0.5)


func _write_registrar_signature(signed: bool) -> void:
	_write("Registrar signature", 88, 1921)
	var line := ColorRect.new()
	line.color = INK
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	paper.add_child(line)
	line.position = Vector2(555, 1947)
	line.size = Vector2(550, 2)
	if signed:
		_write("I. Navarro", 570, 1920, SIGNATURE_FONT)


func _draw_document_damage(damage: Dictionary) -> void:
	if damage.is_empty() or paper.texture == null:
		return
	var art_size := paper.texture.get_size()
	var placement := clampi(int(damage.get("placement", 0)), 0, 3)
	var art := TextureRect.new()
	art.name = "DocumentDamage"
	art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	if damage.get("kind") == "tear":
		art.texture = TEARS[clampi(int(damage.get("variant", 0)), 0, TEARS.size() - 1)]
		# Mirror the selected full-page tear overlay's edge/corner placement.
		art.flip_h = placement % 2 == 1
		art.flip_v = placement >= 2
		paper.add_child(art)
		art.position = Vector2.ZERO
		art.size = art_size
	else:
		art.texture = STAINS[clampi(int(damage.get("variant", 0)), 0, STAINS.size() - 1)]
		# Keep stains within the paper and modest enough to read the underlying text.
		var stain_size := art_size * Vector2(0.29, 0.31)
		var origin := Vector2(0.05 if placement % 2 == 0 else 0.66, 0.06 if placement < 2 else 0.63)
		paper.add_child(art)
		art.position = art_size * origin
		art.size = stain_size
		art.modulate.a = 0.78


func _add_art(parent: Control, texture: Texture2D, bounds: Rect2) -> void:
	var art := TextureRect.new()
	art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	art.texture = texture
	parent.add_child(art)
	art.position = bounds.position
	art.size = bounds.size


func _pesos(amount: int) -> String:
	return "PHP %d" % amount
