extends CanvasLayer

signal approval_confirmed
signal rejection_requested
signal document_opened(document_id: String)

const UNSIGNED_CERTIFICATE = preload("res://assets/documents/base/medical_nosign.png")
const TEAR = preload("res://assets/documents/defects/paper_tear_1.png")
const STAIN = preload("res://assets/documents/defects/stain_1.png")
const DocumentPortrait = preload("res://scenes/documents/document_portrait.gd")
const APPROVED_STAMP = preload("res://assets/documents/stamps/green_approved.png")
const REJECTED_STAMP = preload("res://assets/documents/stamps/red_rejected.png")
const INK := Color("#252736")

@onready var overlay: Control = $Overlay
@onready var paper: TextureRect = $Overlay/Paper
@onready var close_button: Button = $Overlay/CloseButton
@onready var decision_controls: Control = $Overlay/DecisionControls
@onready var approve_button = $Overlay/DecisionControls/Approve
@onready var reject_button: Button = $Overlay/DecisionControls/Reject

var decision_pending := false
var stamped := false


func _ready() -> void:
	close_button.pressed.connect(close)
	overlay.resized.connect(_fit_paper)
	approve_button.confirmed.connect(_confirm_approval)
	reject_button.pressed.connect(_request_rejection)


func open_document(document_id: String, base_art: Texture2D, applicant: Dictionary, appearance: Dictionary) -> void:
	close()
	var defects: Array = applicant["medical_certificate_defects"]
	paper.texture = base_art
	var name_text: String = applicant["applicant_name"]
	var birth_date: String = applicant["birth_date"]
	var balance: int = applicant["bill_total"] - applicant["amount_paid"]

	match document_id:
		"application_form":
			_write(applicant["application_number"], 482, 580)
			_write("04 May 2026", 482, 662)
			_write(name_text, 482, 832)
			_write(birth_date, 482, 915)
			_write(applicant["address"], 482, 997)
			_write("—", 482, 1079)
			_write(applicant["service"], 482, 1250)
			_write("Hospital expenses", 482, 1332)
			_write(_pesos(balance), 482, 1414)
		"government_id":
			DocumentPortrait.add_layers(paper, appearance, Rect2(89, 429, 355, 355))
			_write(name_text, 838, 451)
			_write(birth_date, 924, 532)
			_write(applicant["address"], 796, 615)
			_write(applicant["id_number"], 838, 770)
			_write("15 Jan 2024", 865, 851)
			_write("15 Jan 2029", 982, 933)
		"medical_certificate":
			if defects.has("missing_signature"):
				paper.texture = UNSIGNED_CERTIFICATE
			_write(name_text, 800, 773)
			_write(birth_date, 800, 894)
			_write("Fracture", 800, 1015)
			_write("02 May 2026", 800, 1136)
			if defects.has("stain"):
				_add_art(paper, STAIN, Rect2(715, 1040, 615, 850))
			if defects.has("tear"):
				_add_art(paper, TEAR, Rect2(0, 0, 1414, 2000))
		"hospital_bill":
			_write(name_text, 468, 588)
			_write(birth_date, 468, 660)
			_write("02 May 2026", 468, 732)
			_write(_pesos(applicant["bill_total"]), 468, 1033)
			_write(_pesos(applicant["amount_paid"]), 468, 1105)
			_write(_pesos(balance), 610, 1236)

	overlay.show()
	decision_controls.visible = document_id == "application_form"
	_fit_paper()
	close_button.grab_focus()
	document_opened.emit(document_id)


func close() -> void:
	overlay.hide()
	decision_pending = false
	stamped = false
	close_button.disabled = false
	for child in paper.get_children():
		paper.remove_child(child)
		child.queue_free()
	paper.texture = null


func is_open() -> bool:
	return overlay.visible


func _input(event: InputEvent) -> void:
	if is_open() and not decision_pending and not stamped and event.is_action_pressed("ui_cancel"):
		close()
		get_viewport().set_input_as_handled()


func _confirm_approval() -> void:
	if decision_controls.is_visible_in_tree() and not decision_pending:
		approval_confirmed.emit()


func _request_rejection() -> void:
	if not decision_controls.is_visible_in_tree() or decision_pending:
		return
	decision_pending = true
	close_button.disabled = true
	decision_controls.hide()
	rejection_requested.emit()


func cancel_rejection() -> void:
	if not decision_pending:
		return
	decision_pending = false
	close_button.disabled = false
	decision_controls.show()
	reject_button.grab_focus()


func stamp_decision(approved: bool) -> void:
	stamped = true
	decision_pending = false
	close_button.disabled = true
	decision_controls.hide()
	var stamp: Texture2D = APPROVED_STAMP if approved else REJECTED_STAMP
	var stamp_size := stamp.get_size() * (530.0 / stamp.get_size().x)
	_add_art(paper, stamp, Rect2(Vector2((paper.size.x - stamp_size.x) * 0.5, 1805), stamp_size))


func _fit_paper() -> void:
	if paper.texture == null:
		return
	var art_size := paper.texture.get_size()
	var factor := minf((overlay.size.x - 96.0) / art_size.x, (overlay.size.y - 112.0) / art_size.y)
	paper.size = art_size
	paper.scale = Vector2.ONE * factor
	paper.position = (overlay.size - art_size * factor) * 0.5 + Vector2(0, 24)


func _write(value: String, x: float, center_y: float) -> void:
	var field := Label.new()
	field.mouse_filter = Control.MOUSE_FILTER_IGNORE
	field.add_theme_color_override("font_color", INK)
	field.add_theme_font_size_override("font_size", 44)
	paper.add_child(field)
	field.text = value
	field.position = Vector2(x, center_y - field.get_minimum_size().y * 0.5)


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
