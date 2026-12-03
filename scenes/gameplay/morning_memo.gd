extends Control

signal window_opened

const BRIEFS := {
	1: "San Ignacio General Hospital sends its assistance referrals on Mondays. Your window is handling medical requests today. Some patients are still waiting on help with their bills, so check each packet carefully.\n\nI'll walk you through your first intake. The shift clock starts when you call your next applicant.",
	2: "The college has released its tuition assessments, so Educational Assistance opens this morning. You'll still see medical applicants. Check the request on each form before you reach for the rulebook.",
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
