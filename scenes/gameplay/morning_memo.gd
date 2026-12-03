extends Control

signal window_opened

const BRIEFS := {
	1: "San Ignacio General Hospital sends its assistance referrals on Mondays. Your window is handling medical requests today. Some patients are still waiting on help with their bills, so check each packet carefully.\n\nI’ll guide you through your first two applications before the shift clock starts.",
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
	SoundManager.play_ui(&"confirm")
	hide()
	window_opened.emit()
