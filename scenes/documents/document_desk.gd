extends Control

const DESK_SIZE := Vector2(1920, 1080)
const DRAG_THRESHOLD := 8.0
const BASE_ART := {
	"application_form": preload("res://assets/documents/base/application_form.png"),
	"government_id": preload("res://assets/documents/base/id_card.png"),
	"medical_certificate": preload("res://assets/documents/base/medical.png"),
	"hospital_bill": preload("res://assets/documents/base/hospital_bill.png"),
}
const START_POSITIONS := {
	"application_form": Vector2(205, 381),
	"government_id": Vector2(395, 498),
	"medical_certificate": Vector2(1168, 397),
	"hospital_bill": Vector2(1375, 455),
}

@onready var close_up = $DocumentCloseUp
@onready var reference_tools = $DeskReferenceTools

var applicant: Dictionary
var appearance: Dictionary
var papers: Array[TextureRect] = []
var selected_paper: TextureRect
var pressed_paper: TextureRect
var press_position: Vector2
var drag_offset: Vector2
var was_selected := false
var dragged := false


func show_packet(new_applicant: Dictionary, new_appearance: Dictionary) -> void:
	clear_packet()
	applicant = new_applicant
	appearance = new_appearance
	reference_tools.rulebook_button.disabled = false
	reference_tools.set_applicant(applicant, appearance)

	for document_id: String in applicant["required_documents"]:
		var paper := TextureRect.new()
		paper.texture = BASE_ART[document_id]
		paper.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		paper.mouse_force_pass_scroll_events = true
		paper.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		paper.size = paper.texture.get_size() * (250.0 / paper.texture.get_size().y)
		paper.position = START_POSITIONS[document_id]
		add_child(paper)
		papers.append(paper)
		_add_outline(paper)
		paper.gui_input.connect(_on_paper_input.bind(paper, document_id))


func clear_packet() -> void:
	close_up.close()
	reference_tools.clear_applicant()
	pressed_paper = null
	selected_paper = null
	for paper in papers:
		remove_child(paper)
		paper.queue_free()
	papers.clear()
	applicant = {}
	appearance = {}


func blocks_camera() -> bool:
	return pressed_paper != null or close_up.is_open() or reference_tools.is_rulebook_open()


func return_packet() -> void:
	reference_tools.clear_applicant()
	reference_tools.rulebook_button.disabled = true
	var handoff := create_tween().set_parallel(true)
	for paper in papers:
		paper.mouse_filter = Control.MOUSE_FILTER_IGNORE
		handoff.tween_property(paper, "position", Vector2(960 - paper.size.x * 0.5, -360), 0.65) \
			.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
		handoff.tween_property(paper, "modulate:a", 0.0, 0.2).set_delay(0.45)
	await handoff.finished
	clear_packet()
	reference_tools.rulebook_button.disabled = false


func _on_paper_input(event: InputEvent, paper: TextureRect, document_id: String) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			pressed_paper = paper
			drag_offset = event.position
			press_position = paper.position + drag_offset
			was_selected = paper == selected_paper
			dragged = false
			_select(paper)
		elif pressed_paper == paper:
			pressed_paper = null
			if was_selected and not dragged and Rect2(Vector2.ZERO, paper.size).has_point(event.position):
				close_up.open_document(document_id, paper.texture, applicant, appearance)
		paper.accept_event()
	elif event is InputEventMouseMotion and pressed_paper == paper:
		var pointer: Vector2 = paper.position + event.position
		dragged = dragged or pointer.distance_to(press_position) >= DRAG_THRESHOLD
		if dragged:
			paper.position = (pointer - drag_offset).clamp(Vector2(0, 140), DESK_SIZE - paper.size)
		paper.accept_event()


func _select(paper: TextureRect) -> void:
	if selected_paper != null:
		selected_paper.get_node("Outline").hide()
	selected_paper = paper
	paper.get_node("Outline").show()
	move_child(paper, -1)


func _add_outline(paper: TextureRect) -> void:
	var outline := Panel.new()
	outline.name = "Outline"
	outline.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var style := StyleBoxFlat.new()
	style.border_color = Color("#fff0a1")
	style.set_border_width_all(4)
	style.draw_center = false
	outline.add_theme_stylebox_override("panel", style)
	paper.add_child(outline)
	outline.position = Vector2(-4, -4)
	outline.size = paper.size + Vector2(8, 8)
	outline.hide()
