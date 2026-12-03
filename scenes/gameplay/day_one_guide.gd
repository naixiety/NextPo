extends PanelContainer

signal skip_requested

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
const SECONDS_PER_LETTER := 0.018
const SERVICE_BRIEFINGS := {
	"Educational Assistance": "The college released its tuition assessments. We’re taking Educational Assistance requests alongside medical ones. Open the rulebook to check the Student ID and what the registrar must sign.",
	"Business Permit": "The licensing desk sent us routine permit renewals. Open the Business Permit rules to see what makes the old permit valid and what has to match.",
	"Municipal Clearance": "Local employers need paperwork before the weekend, so Municipal Clearance opens today. Open the rulebook to see which papers to check and what the form must state.",
}

enum Step {
	WINDOW, SPEAKER, CLOCK, PC, PASS_THROUGH, TOUR_SCROLL_DOWN, BOOK, DESK,
	TOUR_SCROLL_UP, CALL, ARRIVAL, SCROLL_TO_PAPERS, OPEN_BOOK, READ_BOOK,
	SELECT_FORM, DRAG_FORM, OPEN_PAPER, READ_PAPER, CLOSE_PAPER,
	SCROLL_TO_PC, LOOKUP, WAIT_RECORD, SELECT_RECORD, COMPARE, RECORD_TIP,
	SCROLL_TO_FORM, OPEN_DECISION, DECIDE, REASONS, HANDOFF,
}

@onready var hint: Label = $Content/Hint
@onready var continue_button: Button = $Content/Continue
@onready var skip_button: Button = $Content/Header/SkipTutorial
@onready var comparison: HBoxContainer = $Content/Comparison
@onready var spotlight: Control = $"../TutorialSpotlight"

var active := false
var step: int = Step.WINDOW
var paper_index := 0
var rejection_practice := false
var speaker: Control
var desk: Control
var close_up: CanvasLayer
var reference_tools: Control
var focus_target: Control
var focus_region := Rect2()
var date_text := ""
var typing_tween: Tween


func _ready() -> void:
	set_process(false)
	continue_button.pressed.connect(_continue_tour)
	skip_button.pressed.connect(func(): skip_requested.emit())
	spotlight.draw.connect(_draw_spotlight)


func begin(speaker_button: Control, document_desk: Control, story_date: String) -> void:
	speaker = speaker_button
	desk = document_desk
	close_up = desk.close_up
	reference_tools = desk.reference_tools
	date_text = story_date
	desk.paper_selected.connect(_on_paper_selected)
	desk.paper_dragged.connect(_on_paper_dragged)
	close_up.document_opened.connect(_on_document_opened)
	close_up.overlay.visibility_changed.connect(_on_document_visibility)
	reference_tools.rulebook_overlay.visibility_changed.connect(_on_rulebook_visibility)
	reference_tools.lookup_started.connect(_on_lookup_started)
	reference_tools.record_ready.connect(_on_record_ready)
	reference_tools.records_ui.results_shown.connect(_on_records_results)
	reference_tools.records_ui.visibility_changed.connect(_on_records_visibility)
	active = true
	skip_button.show()
	show()
	spotlight.show()
	set_process(true)
	_go_to(Step.WINDOW)


func finish() -> void:
	if not active:
		return
	active = false
	skip_button.hide()
	_reveal_prompt()
	desk.inspection_enabled = true
	desk.drag_enabled = true
	desk.restrict_paper_input = false
	close_up.allow_player_close = true
	reference_tools.allow_rulebook_open = true
	reference_tools.allow_lookup = true
	reference_tools.required_reading_page = ""
	reference_tools.close_rulebook_button.disabled = false
	close_up.set_decisions_available(true)
	set_process(false)
	spotlight.hide()
	hide()


func show_shift_start_message() -> void:
	_prompt("Your shift is about to begin. Click the round speaker when you’re ready.")
	show()


func begin_service_briefing(document_desk: Control, service: String) -> void:
	desk = document_desk
	reference_tools = desk.reference_tools
	show()
	spotlight.show()
	set_process(true)
	_prompt(SERVICE_BRIEFINGS[service], reference_tools.rulebook_button)
	reference_tools.rulebook_button.grab_focus()


func show_service_rules() -> void:
	_prompt("Read the new rules. Close the book when you’re ready.", _rulebook_panel())


func end_service_briefing() -> void:
	_reveal_prompt()
	set_process(false)
	spotlight.hide()
	hide()


func can_submit() -> bool:
	return not active or step in [Step.DECIDE, Step.REASONS]


func begin_rejection_practice() -> void:
	rejection_practice = true
	paper_index = 2
	_go_to(Step.CALL)


func on_practice_submitted() -> void:
	_go_to(Step.HANDOFF)


func show_practice_feedback() -> void:
	close_up.cancel_rejection()
	if rejection_practice:
		_show_decision_prompt("The physician’s signature is missing. Drag right and select the Medical Certificate signature rule.")
	else:
		_show_decision_prompt("The required papers and municipal record check out. Drag left to approve this application.")


func can_call() -> bool:
	return not active or step == Step.CALL


func can_change_view(to_desk: bool) -> bool:
	if not active:
		return true
	if to_desk:
		return step in [Step.TOUR_SCROLL_DOWN, Step.SCROLL_TO_PAPERS, Step.SCROLL_TO_FORM]
	return step in [Step.TOUR_SCROLL_UP, Step.SCROLL_TO_PC, Step.HANDOFF]


func view_changed(is_desk: bool) -> void:
	if not active:
		return
	if is_desk and step == Step.SCROLL_TO_PAPERS and rejection_practice:
		_go_to(Step.OPEN_PAPER)
	elif is_desk and step in [Step.TOUR_SCROLL_DOWN, Step.SCROLL_TO_PAPERS, Step.SCROLL_TO_FORM]:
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


func _on_paper_dragged(document_id: String) -> void:
	if active and step == Step.DRAG_FORM and document_id == DOCUMENTS[0]:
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
	if rejection_practice:
		_go_to(Step.OPEN_DECISION)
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


func _on_records_results() -> void:
	if not active:
		return
	if step in [Step.WAIT_RECORD, Step.COMPARE]:
		_go_to(Step.SELECT_RECORD)
	elif step == Step.SELECT_RECORD:
		focus_target = _records_focus_target()


func _on_record_ready(profile: Dictionary) -> void:
	if not active or step != Step.SELECT_RECORD:
		return
	_show_comparison_card(comparison.get_node("Id/Photo"), desk.appearance)
	_show_comparison_card(comparison.get_node("Record/Photo"), profile["appearance"])
	comparison.get_node("Id/Caption").text = "Government ID\n%s" % desk.applicant["birth_date"]
	comparison.get_node("Record/Caption").text = "Municipal record\n%s" % profile["birth_date"]
	_go_to(Step.COMPARE)


func _show_comparison_card(photo: Control, appearance: Dictionary) -> void:
	for layer in photo.get_children():
		photo.remove_child(layer)
		layer.queue_free()
	DocumentPortrait.add_layers(photo, appearance, Rect2(0, 0, 132, 132))


func _on_records_visibility() -> void:
	if not active:
		return
	if step == Step.COMPARE and not reference_tools.is_records_open():
		_go_to(Step.SELECT_RECORD)
	elif step in [Step.WAIT_RECORD, Step.SELECT_RECORD, Step.RECORD_TIP]:
		focus_target = _records_focus_target()


func _continue_tour() -> void:
	if active and continue_button.visible:
		if typing_tween and typing_tween.is_running():
			_reveal_prompt()
			return
		if step == Step.RECORD_TIP:
			_go_to(Step.SCROLL_TO_FORM)
			reference_tools.close_records()
			return
		_go_to(step + 1)


func _go_to(next_step: int) -> void:
	step = next_step
	skip_button.visible = step != Step.HANDOFF
	desk.inspection_enabled = step not in [Step.SELECT_FORM, Step.DRAG_FORM]
	desk.drag_enabled = step in [Step.DRAG_FORM, Step.OPEN_PAPER, Step.OPEN_DECISION]
	desk.restrict_paper_input = true
	desk.guided_document_id = ""
	if step in [Step.SELECT_FORM, Step.DRAG_FORM, Step.OPEN_DECISION]:
		desk.guided_document_id = DOCUMENTS[0]
	elif step == Step.OPEN_PAPER:
		desk.guided_document_id = DOCUMENTS[paper_index]
	close_up.allow_player_close = step == Step.CLOSE_PAPER
	reference_tools.allow_rulebook_open = step == Step.OPEN_BOOK
	reference_tools.allow_lookup = step in [Step.LOOKUP, Step.WAIT_RECORD, Step.SELECT_RECORD, Step.COMPARE, Step.RECORD_TIP]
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
			var services: PackedStringArray = reference_tools.service_names()
			var overview := "The rulebook covers %d services: %s. Each service has its own page." % [
				services.size(), ", ".join(services)
			]
			_prompt(overview, reference_tools.rulebook_button, Rect2(), true)
		Step.DESK:
			_prompt("The center of the desk is your workspace. Spread out papers here to read them.", null, Rect2(360, 1435, 1020, 470), true)
		Step.TOUR_SCROLL_UP:
			_prompt("Scroll up to the window. Let’s call your first applicant.")
		Step.CALL:
			var instruction := "Click the round speaker to call your first citizen."
			if rejection_practice:
				instruction = "That application was approved. Call the next citizen and check whether their papers meet the rules."
			_prompt(instruction, speaker)
		Step.ARRIVAL:
			_prompt("The citizen is bringing their paperwork to the window.", null, Rect2(690, 300, 490, 645))
		Step.SCROLL_TO_PAPERS:
			_prompt("Scroll down to review the citizen’s papers.")
		Step.OPEN_BOOK:
			reference_tools.required_reading_page = "Medical Assistance"
			_prompt("Click the red rulebook to check what Medical Assistance requires.", reference_tools.rulebook_button, Rect2())
		Step.READ_BOOK:
			_prompt("Open Medical Assistance with the Medical bookmark or Next, then click Close.", _rulebook_panel(), Rect2())
		Step.SELECT_FORM:
			var form: Control = desk.get_paper(DOCUMENTS[0])
			_prompt("Click the Application Form once to select it.", form, Rect2())
		Step.DRAG_FORM:
			var form: Control = desk.get_paper(DOCUMENTS[0])
			_prompt("Press and drag the Application Form anywhere on the desk, then release it.", form, Rect2())
		Step.OPEN_PAPER:
			var paper: Control = desk.get_paper(DOCUMENTS[paper_index])
			var instruction := "Select the %s, then click it again to read it. Move any papers in the way." % DOCUMENT_NAMES[paper_index]
			_prompt(instruction, paper, Rect2())
		Step.READ_PAPER:
			var instructions := [
				"Check Request Type. This application is for Medical Assistance, so use that page of the rulebook.",
				"Read the ID name and compare the expiry date with today, %s. An ID is valid through its printed date." % date_text,
				"Check the attending physician’s signature here. An unsigned certificate is invalid.",
				"Find the remaining balance. It shows what the applicant still owes the hospital.",
			]
			if rejection_practice:
				instructions[2] = "The signature line is blank. The rulebook requires a physician’s signature, so this application must be rejected."
			_prompt(instructions[paper_index], close_up.paper, FIELD_BOUNDS[paper_index], true)
		Step.CLOSE_PAPER:
			_prompt("Click Close to put this document back on the desk.", close_up.close_button, Rect2())
		Step.SCROLL_TO_PC:
			_prompt("Scroll up to the window to verify your first citizen’s municipal record.")
		Step.LOOKUP:
			_prompt("Click the monitor to look up the citizen’s record.", reference_tools.monitor, Rect2())
		Step.WAIT_RECORD:
			_prompt("Wait for the results. If you close the PC, you can reopen it from the monitor.", _records_focus_target())
		Step.SELECT_RECORD:
			_prompt("Open the first citizen’s profile from the results list to see their full record.", _records_focus_target())
		Step.COMPARE:
			_prompt("Compare the photo and birth date below. Check that the profile’s name matches the ID you read.", _records_focus_target(), Rect2(), true)
		Step.RECORD_TIP:
			_prompt("Later lookups can show similar names. Check the full profile. If the PC fails, retry before deciding someone has no record.", _records_focus_target(), Rect2(), true)
		Step.SCROLL_TO_FORM:
			_prompt("Scroll down to the desk to make your decision.")
		Step.OPEN_DECISION:
			var form: Control = desk.get_paper(DOCUMENTS[0])
			_prompt("Open the Application Form again. Move any papers in the way.", form, Rect2())
		Step.DECIDE:
			if rejection_practice:
				_show_decision_prompt("The Medical Certificate is unsigned. Drag right to reject, then choose the signature rule.")
			else:
				_show_decision_prompt("The required documents are valid and the municipal record matches. Drag left to approve.")
		Step.REASONS:
			var instruction := "This applicant meets the requirements. Go back to the form and approve it."
			if rejection_practice:
				instruction = "Select the rule that says the Medical Certificate must be signed, then click Confirm rejection."
			_prompt(instruction, _rulebook_panel())
		Step.HANDOFF:
			_prompt("The stamped paperwork goes back to the citizen.")


func _show_decision_prompt(text: String) -> void:
	var visual_area := Rect2(0, 150, close_up.overlay.size.x, close_up.overlay.size.y - 230)
	_prompt(text, close_up.overlay, visual_area)


func _rulebook_panel() -> Control:
	return reference_tools.rulebook_overlay.get_node("Center/Book")


func _records_focus_target() -> Control:
	if not reference_tools.is_records_open():
		return reference_tools.monitor
	var first_result: Button = reference_tools.records_ui.first_result_button
	if step == Step.SELECT_RECORD and is_instance_valid(first_result):
		return first_result
	return reference_tools.records_ui.panel


func _prompt(text: String, target: Control = null, region := Rect2(), show_continue := false) -> void:
	_reveal_prompt()
	hint.text = text
	hint.visible_characters = 0
	typing_tween = create_tween()
	typing_tween.tween_property(hint, "visible_ratio", 1.0, minf(text.length() * SECONDS_PER_LETTER, 2.4))
	focus_target = target
	focus_region = region
	continue_button.visible = show_continue
	if show_continue:
		continue_button.grab_focus()
	spotlight.queue_redraw()


func _reveal_prompt() -> void:
	if typing_tween and typing_tween.is_running():
		typing_tween.kill()
	hint.visible_characters = -1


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
