extends Control

signal window_opened

const BRIEFS := {
	1: "San Ignacio General Hospital sends its assistance referrals on Mondays. Your window is handling medical requests today. Some patients are still waiting on help with their bills, so check each packet carefully.\n\nWe’ll practice one approval and one rejection before the shift clock starts.",
	2: "The college has released its tuition assessments, so Educational Assistance opens this morning. You'll still see medical applicants. Check the request on each form before you reach for the rulebook.",
	3: "The licensing desk forwarded its routine permit renewals. The owner of Malaya Bakery is among the first applicants today. Look for a signed, current permit, and check that it belongs to the shop listed on the application.",
	4: "Local employers are collecting paperwork before the weekend. We’ll start taking Municipal Clearance applications today. Check the applicant’s identity and make sure the form says what the clearance is for.",
	5: "This is the last shift of your first week. All four services are open today. Read the request type on each form before you decide which rules apply.",
}

@onready var date_line: Label = %MemoDate
@onready var body: Label = %MemoBody
@onready var open_button: Button = %OpenWindow


func _ready() -> void:
	open_button.pressed.connect(_open_window)


func present(day: int, date_text: String) -> void:
	if not BRIEFS.has(day):
		return
	date_line.text = date_text
	body.text = BRIEFS[day]
	show()
	open_button.grab_focus()


func _open_window() -> void:
	hide()
	window_opened.emit()
