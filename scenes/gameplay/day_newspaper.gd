extends Control

@onready var day_title: Label = %DayTitle
@onready var headline: Label = %Headline
@onready var article: Label = %Article
@onready var day_results: Label = %DayResults
@onready var save_status: Label = %SaveStatus
@onready var next_day_button: Button = %NextDay
@onready var retry_save_button: Button = %RetrySave
@onready var return_to_menu: Button = %ReturnToMenu


func publish(day: int, processed: int, citations: int, elena_decision: String) -> void:
	day_title.text = "Day %d complete" % day
	day_results.text = "Applications processed: %d\nCitations this shift: %d" % [processed, citations]

	match elena_decision:
		"approved":
			headline.text = "Elena Reyes begins recovery"
			article.text = "After MASA approved her medical assistance, Elena Reyes was able to settle her hospital balance and begin recovery at home."
		"rejected":
			headline.text = "Hospital bill puts follow-up care on hold"
			article.text = "Elena Reyes postponed a follow-up visit after her request for medical assistance was denied. Her family is still trying to cover the outstanding hospital bill."
		_:
			headline.text = "MASA service window closes for the day"
			article.text = ""
	article.visible = not article.text.is_empty()
	show()
