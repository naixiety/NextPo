extends Control

signal reaction_started(expression: Texture2D)
signal exception_choice_made(choice: String)

const HAPPY := preload("res://assets/characters/expressions/happy.PNG")
const SAD := preload("res://assets/characters/expressions/sad.PNG")
const WORRIED := preload("res://assets/characters/expressions/worried.PNG")
const ANGRY := preload("res://assets/characters/expressions/angry.PNG")

const MISSING_PAPERS := "Some required documents are missing."
const REJECTION_REASONS := {
	"municipal_record": "I couldn’t find a San Ignacio registration for you.",
	"identity_match": "The identification details don’t match your municipal record.",
	"form_identity": "The application identity details don’t match your Government ID.",
	"paper_condition": "One of your documents is torn or stained.",
	"id_expiry": "Your Government ID has expired.",
	"required_packet": MISSING_PAPERS,
	"certificate_signature": "The Medical Certificate needs the physician’s signature.",
	"medical_identity": "The patient details don’t match your Government ID.",
	"medical_amount": "The requested assistance is outside the unpaid hospital balance.",
	"educational_packet": MISSING_PAPERS,
	"student_name": "The name on your School Certification doesn’t match your Government ID.",
	"student_id_identity": "Your Student ID name doesn’t match your Government ID.",
	"student_id_details": "The student number or program on your Student ID doesn’t match your School Certification.",
	"school_signature": "The School Certification needs the registrar’s signature.",
	"education_amount": "The requested assistance is outside the unpaid tuition balance.",
	"business_packet": MISSING_PAPERS,
	"permit_owner": "The name on the permit doesn’t match your Government ID.",
	"permit_business": "The business name or type on the permit doesn’t match the application.",
	"permit_signature": "The previous permit needs the mayor’s signature.",
	"permit_expiry": "The previous Business Permit has expired.",
	"clearance_packet": MISSING_PAPERS,
	"clearance_purpose": "The application needs to say what the clearance is for.",
}
const OBJECTIONS := {
	"municipal_record": "I’m registered here. Could you check the records again?",
	"identity_match": "Those details are mine. Could you check the record again?",
	"form_identity": "The form and my ID have the same details. Could you check again?",
	"medical_identity": "Those are my patient details. Could you check again?",
	"medical_amount": "I only requested what I still owe the hospital.",
	"education_amount": "My request is within my unpaid tuition balance.",
	"paper_condition": "Where is the damage? Could you show me?",
	"id_expiry": "Could you check the date again? My ID is still valid.",
	"certificate_signature": "The physician signed it. The signature is right here.",
	"student_name": "That’s the same name as on my ID. Could you look again?",
	"student_id_identity": "Both IDs have my name. Could you check again?",
	"student_id_details": "My student number and program match my certification.",
	"school_signature": "The registrar’s signature is on the certification.",
	"permit_owner": "That’s my name on the permit. Could you check again?",
	"permit_business": "The name and type match what I put on the form.",
	"permit_signature": "The mayor’s signature is right here on the permit.",
	"permit_expiry": "The permit is still valid. Could you check the date again?",
	"clearance_purpose": "I wrote the purpose on the application. It’s on this line.",
}
const APPROVAL_REPLIES := [
	"Salamat po.",
	"Thank you. I’ve been waiting to get this sorted.",
	"That’s a relief. Thank you for your help.",
]
const REJECTION_REPLIES := [
	"I understand. I’ll see what I can do before I come back.",
	"Oh, I thought I’d checked everything. Thank you for explaining.",
	"I was hoping to get this done today. Thanks for telling me what’s wrong.",
]
const REJECTION_EXPRESSIONS := [WORRIED, SAD, SAD]

@onready var speaker_name: Label = %SpeakerName
@onready var line: Label = %Line
@onready var continue_button: Button = %Continue


func _ready() -> void:
	continue_button.pressed.connect(SoundManager.play_ui.bind(&"click"))


func play(approved: bool, reasons: Array[String], violations: Array[String], encounter: int) -> void:
	speaker_name.text = "You"
	line.text = "Your application is approved. Here are your documents." if approved else _rejection_line(reasons)
	show()
	continue_button.grab_focus()
	await continue_button.pressed

	speaker_name.text = "Citizen"
	var variant := posmod(encounter, 3)
	var reaction: Texture2D = HAPPY
	if approved:
		line.text = APPROVAL_REPLIES[variant]
	else:
		var objection := _objection(reasons, violations)
		if objection.is_empty():
			line.text = REJECTION_REPLIES[variant]
			reaction = REJECTION_EXPRESSIONS[variant]
		else:
			line.text = objection
			reaction = ANGRY
	reaction_started.emit(reaction)
	await continue_button.pressed
	hide()


func play_lines(lines: Array) -> void:
	show()
	continue_button.grab_focus()
	for entry in lines:
		speaker_name.text = str(entry[0])
		line.text = str(entry[1])
		await continue_button.pressed
	hide()


func choose_exception() -> String:
	# Reuse the dialogue art; the choices are the officer's internal thoughts.
	var panel: PanelContainer = $Panel
	var contents: VBoxContainer = $Panel/Contents
	var previous_top := panel.offset_top
	panel.offset_top = -370.0
	speaker_name.text = "You (thoughts)"
	line.text = "Kulang ang pirma... pero ngayon na ang huling araw ng enrollment. Kung gagawa ako ng exception, kailangan kong itala iyon."
	continue_button.hide()
	var choices := VBoxContainer.new()
	choices.add_theme_constant_override("separation", 5)
	contents.add_child(choices)
	for option in [["Tanggapin ko na lang.", "ordinary"], ["Minsan lang naman 'to. Itatala ko ang exception.", "exception"], ["Hindi puwede. Kulang pa rin.", "reject"], ["Suriin ko muna ulit.", "review"]]:
		var button := Button.new()
		button.text = str(option[0])
		button.custom_minimum_size.y = 42
		button.add_theme_font_size_override("font_size", 25)
		button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		choices.add_child(button)
		button.pressed.connect(func():
			SoundManager.play_ui(&"select")
			for child in choices.get_children():
				(child as Button).disabled = true
			exception_choice_made.emit(str(option[1]))
		)
	show()
	# No preselected approval; keyboard focus starts on the safe review option.
	(choices.get_child(choices.get_child_count() - 1) as Button).grab_focus()
	var choice: String = await exception_choice_made
	hide()
	contents.remove_child(choices)
	choices.queue_free()
	panel.offset_top = previous_top
	continue_button.show()
	return choice


func _rejection_line(reasons: Array[String]) -> String:
	var statements := PackedStringArray()
	for reason in reasons:
		statements.append(REJECTION_REASONS.get(reason, "A selected requirement hasn’t been met."))
	var decision := "I can’t approve this application."
	if statements.size() > 1:
		return decision + "\n• " + "\n• ".join(statements)
	return " ".join(PackedStringArray([decision]) + statements)


func _objection(reasons: Array[String], violations: Array[String]) -> String:
	for reason in reasons:
		if not violations.has(reason):
			if REJECTION_REASONS.get(reason) == MISSING_PAPERS:
				return "I handed in the required papers. Could you tell me which one you’re missing?"
			return OBJECTIONS.get(reason, "I don’t think that reason applies to my papers. Could you check again?")
	return ""
