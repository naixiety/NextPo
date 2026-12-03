extends Control

@onready var day_title: Label = %DayTitle
@onready var headline: Label = %Headline
@onready var article: Label = %Article
@onready var day_results: Label = %DayResults
@onready var save_status: Label = %SaveStatus
@onready var next_day_button: Button = %NextDay
@onready var retry_save_button: Button = %RetrySave
@onready var return_to_menu: Button = %ReturnToMenu


func publish(day: int, processed: int, citations: int, featured_decision: String, total_citations: int) -> void:
	day_title.text = "Day %d complete" % day
	day_results.text = "Applications processed: %d\nCitations this shift: %d" % [processed, citations]

	headline.text = "MASA service window closes for the day"
	article.text = ""
	match day:
		1 when featured_decision == "approved":
			headline.text = "Elena Reyes begins recovery"
			article.text = "After MASA approved her medical assistance, Elena Reyes was able to settle her hospital balance and begin recovery at home."
		2:
			headline.text = "Tuition assistance intake opens"
			article.text = "San Ignacio State College released its tuition assessments this morning. MASA began accepting applications from students seeking help with their school balances."
		3 when featured_decision == "approved":
			headline.text = "Malaya Bakery keeps its ovens on"
			article.text = "With its permit renewed, Malaya Bakery plans to open as usual for the weekend market."
		3 when featured_decision == "rejected":
			headline.text = "Malaya Bakery delays its market plans"
			article.text = "The bakery held off on preparing its weekend orders after its renewal was denied. The owner plans to return to MASA."
		4 when featured_decision == "approved":
			headline.text = "Job applicant completes hiring paperwork"
			article.text = "With a municipal clearance in hand, a San Ignacio resident was able to submit their remaining paperwork before the employer’s deadline."
		4 when featured_decision == "rejected":
			headline.text = "Job applicant awaits municipal clearance"
			article.text = "A San Ignacio resident requested more time to submit hiring paperwork after MASA denied their clearance application."
		5:
			day_title.text = "First week complete"
			headline.text = "MASA closes out the working week"
			article.text = "The service window completed five shifts, from Monday’s hospital referrals to Friday’s full queue."
			day_results.text += "\nCitations this week: %d" % total_citations
	article.visible = not article.text.is_empty()
	show()
