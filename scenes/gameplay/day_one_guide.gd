extends PanelContainer

const DocumentPortrait = preload("res://scenes/documents/document_portrait.gd")
const DOCUMENTS := ["application_form", "government_id", "medical_certificate", "hospital_bill"]
const DOCUMENT_NAMES := ["Application Form", "Government ID", "Medical Certificate", "Hospital Bill"]
const FIELD_BOUNDS := [
	Rect2(80, 1206, 1246, 92),
	Rect2(527, 895, 946, 80),
	Rect2(770, 1550, 585, 310),
	Rect2(48, 1199, 970, 82),
]
const SHADE := Color(0.06, 0.05, 0.05, 0.45)
const OUTLINE := Color(1.0, 0.89, 0.61, 0.85)

enum Step {
	WINDOW, SPEAKER, CLOCK, PC, PASS_THROUGH, TOUR_SCROLL_DOWN, BOOK, DESK,
	TOUR_SCROLL_UP, CALL, ARRIVAL, SCROLL_TO_PAPERS, OPEN_BOOK, READ_BOOK,
	SELECT_FORM, DRAG_FORM, OPEN_PAPER, READ_PAPER, CLOSE_PAPER,
	SCROLL_TO_PC, LOOKUP, WAIT_RECORD, COMPARE, SCROLL_TO_FORM, OPEN_DECISION, DECIDE, REASONS,
}

@onready var hint: Label = $Content/Hint
@onready var continue_button: Button = $Content/Continue
@onready var comparison: HBoxContainer = $Content/Comparison
@onready var spotlight: Control = $"../TutorialSpotlight"

var active := false
var step: int = Step.WINDOW
var paper_index := 0
var speaker: Control
var desk: Control
var close_up: CanvasLayer
var reference_tools: Control
var focus_target: Control
var focus_region := Rect2()
var date_text := ""


func _ready() -> void:
	set_process(false)
	continue_button.pressed.connect(_continue_tour)
	spotlight.draw.connect(_draw_spotlight)


func begin(speaker_button: Control, document_desk: Control, story_date: String) -> void:
	speaker = speaker_button
	desk = document_desk
	close_up = desk.close_up
	reference_tools = desk.reference_tools
	date_text = story_date
	desk.drag_limit = Vector2(85, 72)
	desk.paper_selected.connect(_on_paper_selected)
	desk.paper_dragged.connect(_on_paper_dragged)
	close_up.document_opened.connect(_on_document_opened)
	close_up.overlay.visibility_changed.connect(_on_document_visibility)
	reference_tools.rulebook_overlay.visibility_changed.connect(_on_rulebook_visibility)
	reference_tools.lookup_started.connect(_on_lookup_started)
	reference_tools.record_ready.connect(_on_record_ready)
	active = true
	show()
	spotlight.show()
	set_process(true)
	_go_to(Step.WINDOW)


func finish() -> void:
	if not active:
		return
	active = false
	desk.inspection_enabled = true
	desk.drag_enabled = true
	desk.drag_limit = Vector2.ZERO
	desk.restrict_paper_input = false
	close_up.allow_player_close = true
	reference_tools.allow_rulebook_open = true
	reference_tools.allow_lookup = true
	close_up.set_decisions_available(true)
	set_process(false)
	spotlight.hide()
	hide()


func can_submit() -> bool:
	return not active or step in [Step.DECIDE, Step.REASONS]


func can_call() -> bool:
	return not active or step == Step.CALL


func can_change_view(to_desk: bool) -> bool:
	if not active:
		return true
	if to_desk:
		return step in [Step.TOUR_SCROLL_DOWN, Step.SCROLL_TO_PAPERS, Step.SCROLL_TO_FORM]
	return step in [Step.TOUR_SCROLL_UP, Step.SCROLL_TO_PC]


func view_changed(is_desk: bool) -> void:
	if not active:
		return
	if is_desk and step in [Step.TOUR_SCROLL_DOWN, Step.SCROLL_TO_PAPERS, Step.SCROLL_TO_FORM]:
		_go_to(step + 1)
	elif not is_desk and step in [Step.TOUR_SCROLL_UP, Step.SCROLL_TO_PC]:
		_go_to(step + 1)


func on_applicant_arrived() -> void:
	if active and step == Step.ARRIVAL:
		_go_to(Step.SCROLL_TO_PAPERS)


func on_call_started() -> void:
	if active and step == Step.CALL:
		_go_to(Step.ARRIVAL)


func _on_paper_selected(document_id: String) -> void:
	if active and step == Step.SELECT_FORM and document_id == DOCUMENTS[0]:
		_go_to(Step.DRAG_FORM)


func _on_paper_dragged() -> void:
	if active and step == Step.DRAG_FORM:
		_go_to(Step.OPEN_PAPER)


func _on_document_opened(document_id: String) -> void:
	if not active:
		return
	if step == Step.OPEN_PAPER and document_id == DOCUMENTS[paper_index]:
		_go_to(Step.READ_PAPER)
	elif step == Step.OPEN_DECISION and document_id == DOCUMENTS[0]:
		_go_to(Step.DECIDE)


func _on_document_visibility() -> void:
	if not active or close_up.is_open() or step != Step.CLOSE_PAPER:
		return
	paper_index += 1
	_go_to(Step.SCROLL_TO_PC if paper_index == DOCUMENTS.size() else Step.OPEN_PAPER)


func _on_rulebook_visibility() -> void:
	if not active:
		return
	if reference_tools.is_rulebook_open():
		if step == Step.OPEN_BOOK:
			_go_to(Step.READ_BOOK)
		elif step == Step.DECIDE and reference_tools.selecting_reasons:
			_go_to(Step.REASONS)
	elif step == Step.READ_BOOK:
		_go_to(Step.SELECT_FORM)
	elif step == Step.REASONS:
		_go_to(Step.DECIDE)


func _on_lookup_started() -> void:
	if active and step == Step.LOOKUP:
		_go_to(Step.WAIT_RECORD)


func _on_record_ready() -> void:
	if not active or step != Step.WAIT_RECORD:
		return
	comparison.get_node("Id/Caption").text = "Government ID\n%s" % desk.applicant["applicant_name"]
	comparison.get_node("Record/Caption").text = "Municipal record\n%s" % desk.applicant["municipal_record_name"]
	for path in ["Id/Photo", "Record/Photo"]:
		DocumentPortrait.add_layers(comparison.get_node(path), desk.appearance, Rect2(0, 0, 132, 132))
	_go_to(Step.COMPARE)


func _continue_tour() -> void:
	if active and continue_button.visible:
		if step == Step.COMPARE:
			reference_tools.close_records()
		_go_to(step + 1)


func _go_to(next_step: int) -> void:
	step = next_step
	desk.inspection_enabled = step not in [Step.SELECT_FORM, Step.DRAG_FORM]
	desk.drag_enabled = step == Step.DRAG_FORM
	desk.restrict_paper_input = true
	desk.guided_document_id = ""
	if step in [Step.SELECT_FORM, Step.DRAG_FORM, Step.OPEN_DECISION]:
		desk.guided_document_id = DOCUMENTS[0]
	elif step == Step.OPEN_PAPER:
		desk.guided_document_id = DOCUMENTS[paper_index]
	close_up.allow_player_close = step == Step.CLOSE_PAPER
	reference_tools.allow_rulebook_open = step == Step.OPEN_BOOK
	reference_tools.allow_lookup = step in [Step.LOOKUP, Step.WAIT_RECORD, Step.COMPARE]
	close_up.set_decisions_available(can_submit())
	comparison.visible = step == Step.COMPARE
	match step:
		Step.WINDOW:
			_prompt("Welcome to MASA. Citizens come to this window to request municipal assistance.", null, Rect2(690, 300, 490, 645), true)
		Step.SPEAKER:
			_prompt("This is your speaker. Click it when you’re ready to call the next citizen.", speaker, Rect2(), true)
		Step.CLOCK:
			_prompt("The wall clock shows the date and office hours. Use the date to check document expiry.", null, Rect2(823, 126, 274, 88), true)
		Step.PC:
			_prompt("Use the PC to check whether an applicant is registered in San Ignacio.", reference_tools.monitor, Rect2(), true)
		Step.PASS_THROUGH:
			_prompt("Citizens hand over their papers through this slot. You return the stamped application here.", null, Rect2(779, 963, 360, 116), true)
		Step.TOUR_SCROLL_DOWN:
			_prompt("Scroll down to see your desk.")
		Step.BOOK:
			_prompt("The red rulebook lists the general municipal rules and the requirements for each service.", reference_tools.rulebook_button, Rect2(), true)
		Step.DESK:
			_prompt("The center of the desk is your workspace. Spread out papers here to read them.", null, Rect2(360, 1435, 1020, 470), true)
		Step.TOUR_SCROLL_UP:
			_prompt("Scroll up to the window. Let’s call your first applicant.")
		Step.CALL:
			_prompt("Click the round speaker to call Elena Reyes.", speaker, Rect2())
		Step.ARRIVAL:
			_prompt("Elena is coming to the window with her paperwork.", null, Rect2(690, 300, 490, 645))
		Step.SCROLL_TO_PAPERS:
			_prompt("Scroll down to see the papers Elena handed you.")
		Step.OPEN_BOOK:
			_prompt("Click the red rulebook to check what Medical Assistance requires.", reference_tools.rulebook_button, Rect2())
		Step.READ_BOOK:
			_prompt("Find the Medical Assistance section, then click Close.", _rulebook_panel(), Rect2())
		Step.SELECT_FORM:
			var form: Control = desk.get_paper(DOCUMENTS[0])
			_prompt("Click the Application Form once to select it.", form, Rect2())
		Step.DRAG_FORM:
			var form: Control = desk.get_paper(DOCUMENTS[0])
			_prompt("Press and drag the selected form a short distance, then release it.", form, Rect2())
		Step.OPEN_PAPER:
			var paper: Control = desk.get_paper(DOCUMENTS[paper_index])
			var instruction := "Select the %s, then click it again to read it." % DOCUMENT_NAMES[paper_index]
			if desk.selected_paper == paper:
				instruction = "Click the selected %s to read it." % DOCUMENT_NAMES[paper_index]
			_prompt(instruction, paper, Rect2())
		Step.READ_PAPER:
			var instructions := [
				"Check Request Type. Elena is applying for Medical Assistance, so use that part of the rulebook.",
				"Compare this expiry date with today’s date, %s. An ID is valid through its printed date." % date_text,
				"Check the attending physician’s signature here. An unsigned certificate is invalid.",
				"Find the remaining balance. This statement shows what Elena still owes the hospital.",
			]
			_prompt(instructions[paper_index], close_up.paper, FIELD_BOUNDS[paper_index], true)
		Step.CLOSE_PAPER:
			_prompt("Click Close to put this document back on the desk.", close_up.close_button, Rect2())
		Step.SCROLL_TO_PC:
			_prompt("Scroll up to the window to verify Elena’s municipal record.")
		Step.LOOKUP:
			_prompt("Click the monitor to look up Elena’s municipal record.", reference_tools.monitor, Rect2())
		Step.WAIT_RECORD:
			_prompt("After the lookup, click Elena’s name. Reopen the monitor if you close it.", reference_tools.records_ui.panel)
		Step.COMPARE:
			_prompt("Compare Elena’s name, photo, birth date and barangay with her documents. Click Continue when done.", reference_tools.records_ui.panel, Rect2(), true)
		Step.SCROLL_TO_FORM:
			_prompt("Scroll down to the desk to make your decision.")
		Step.OPEN_DECISION:
			var form: Control = desk.get_paper(DOCUMENTS[0])
			_prompt("Open the Application Form again.", form, Rect2())
		Step.DECIDE:
			var visual_area := Rect2(0, 150, close_up.overlay.size.x, close_up.overlay.size.y - 230)
			_prompt("Drag and release the form left to approve or right to open the rejection rulebook.", close_up.overlay, visual_area)
		Step.REASONS:
			_prompt("Select a violated rule and click Confirm rejection, or go back to the form.", _rulebook_panel(), Rect2())


func _rulebook_panel() -> Control:
	return reference_tools.rulebook_overlay.get_node("Center/Book")


func _prompt(text: String, target: Control = null, region := Rect2(), show_continue := false) -> void:
	hint.text = text
	focus_target = target
	focus_region = region
	continue_button.visible = show_continue
	if show_continue:
		continue_button.grab_focus()
	spotlight.queue_redraw()


func _control_bounds(target: Control, region := Rect2()) -> Rect2:
	var transform := target.get_global_transform_with_canvas()
	if not region.has_area():
		region = Rect2(Vector2.ZERO, target.size)
	return Rect2(transform * region.position, transform.basis_xform(region.size))


func _process(_delta: float) -> void:
	spotlight.queue_redraw()


func _draw_spotlight() -> void:
	var screen := Rect2(Vector2.ZERO, spotlight.size)
	var hole := Rect2()
	if is_instance_valid(focus_target):
		hole = _control_bounds(focus_target, focus_region).grow(7.0)
	elif focus_region.has_area():
		var world_transform := desk.get_canvas_transform()
		hole = Rect2(world_transform * focus_region.position, world_transform.basis_xform(focus_region.size)).grow(7.0)
	hole = hole.intersection(screen)
	if not hole.has_area():
		spotlight.draw_rect(screen, SHADE)
		return
	spotlight.draw_rect(Rect2(0, 0, screen.size.x, hole.position.y), SHADE)
	spotlight.draw_rect(Rect2(0, hole.end.y, screen.size.x, screen.size.y - hole.end.y), SHADE)
	spotlight.draw_rect(Rect2(0, hole.position.y, hole.position.x, hole.size.y), SHADE)
	spotlight.draw_rect(Rect2(hole.end.x, hole.position.y, screen.size.x - hole.end.x, hole.size.y), SHADE)
	spotlight.draw_rect(hole, OUTLINE, false, 3.0)
