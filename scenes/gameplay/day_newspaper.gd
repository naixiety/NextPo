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


func publish(day: int, processed: int, citations: int, featured_decision: String, total_citations: int, notes: PackedStringArray = PackedStringArray(), sentiment: String = "") -> void:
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
			day_results.text += "\nCitations this week: %d" % total_citations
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
