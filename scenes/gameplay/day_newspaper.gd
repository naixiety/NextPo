extends Control

@onready var day_title: Label = %DayTitle
@onready var headline: Label = %Headline
@onready var article: Label = %Article
@onready var day_results: Label = %DayResults
@onready var community_notes: Label = %CommunityNotes
@onready var save_status: Label = %SaveStatus
@onready var next_day_button: Button = %NextDay
@onready var retry_save_button: Button = %RetrySave
@onready var return_to_menu: Button = %ReturnToMenu


func publish(day: int, processed: int, errors: int, featured_decision: String, _total_citations: int, notes: PackedStringArray = PackedStringArray(), sentiment: String = "") -> void:
	day_title.text = "Day %d complete" % day
	day_results.text = "Applications processed: %d\nErrors this shift: %d" % [processed, errors]

	headline.text = "MASA service window closes for the day"
	article.text = ""
	match day:
		1 when featured_decision == "approved":
			headline.text = "Elena Reyes begins recovery"
			article.text = "After MASA approved her medical assistance, Elena Reyes was able to settle her hospital balance and begin recovery at home."
		2:
			headline.text = "Tuition assistance intake opens"
			article.text = "San Ignacio State College released its tuition assessments this morning. MASA began accepting applications from students seeking help with their school balances."
		3:
			headline.text = "Business renewal window opens"
			article.text = "MASA began accepting routine business permit renewals today."
		4:
			headline.text = "Municipal clearance joins the queue"
			article.text = "Residents can now apply for municipal clearances alongside the earlier services."
		5:
			day_title.text = "First week complete"
			headline.text = "MASA closes out the working week"
			article.text = "The service window completed five shifts, from Monday’s hospital referrals to Friday’s full queue."
	article.visible = not article.text.is_empty()
	var community := PackedStringArray()
	if not notes.is_empty():
		community.append("AROUND THE MUNICIPALITY")
		for note in notes:
			community.append("• " + note)
	if not sentiment.is_empty():
		community.append(sentiment)
	community_notes.text = "\n".join(community)
	community_notes.visible = not community.is_empty()
	show()


func publish_arcade(reason: String, processed: int, correct: int, citations: int, score: int, level: int) -> void:
	day_title.text = "ARCADE MODE"
	headline.text = "Game over"
	article.text = reason
	article.show()
	community_notes.hide()
	var accuracy := 100.0 * correct / maxi(processed, 1)
	day_results.text = "Score: %d\nApplications processed: %d\nCorrect: %d\nCitations: %d\nAccuracy: %.0f%%\nLevel reached: %d" % [score, processed, correct, citations, accuracy, level]
	save_status.text = "Story progress is unchanged."
	retry_save_button.hide()
	return_to_menu.show()
	next_day_button.text = "Play again"
	next_day_button.show()
	show()
	next_day_button.grab_focus()
