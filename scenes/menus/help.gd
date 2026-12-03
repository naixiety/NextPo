
extends Control

const MAIN_MENU = "res://scenes/menus/main_menu.tscn"

@onready var page_title: Label = $CenterContainer/Paper/MarginContainer/PageLayout/PageTitle
@onready var page_content: Label = $CenterContainer/Paper/MarginContainer/PageLayout/PageContent

@onready var previous_button: Button = $CenterContainer/Paper/MarginContainer/PageLayout/Navigation/PreviousButton
@onready var next_button: Button = $CenterContainer/Paper/MarginContainer/PageLayout/Navigation/NextButton
@onready var page_number: Label = $CenterContainer/Paper/MarginContainer/PageLayout/Navigation/PageNumber

@onready var back_button: Button = $BackButton

var current_page: int = 0

var pages = [
	{
		"title": "WELCOME TO MASA",
		"content": "You are a newly appointed Public Service Officer in San Ignacio.\n\nYour responsibility is to review citizens' applications, verify their documents, and decide whether to approve or reject their requests."
	},
	{
		"title": "PROCESSING APPLICATIONS",
		"content": "1. Review the applicant's documents.\n\n2. Compare the information with the rulebook.\n\n3. Approve valid applications or reject those that do not meet the requirements.\n\n4. Select a valid reason when rejecting an application."
	},
	{
		"title": "CONTROLS",
		"content": "CLICK\nSelect a desk paper. Click it again to inspect it. Click outside to close.\n\nMOUSE SCROLL\nSwitch between the window and desk.\n\nDRAG THE APPLICATION FORM\nRelease left to approve or right to select a rejection reason."
	},
	{
		"title": "STORY MODE",
		"content": "Your errors are reported at the end of each day. Choices affect public trust and some citizens return later.\n\nUse Pause in the upper right to resume or quit.\n\nStory saves after each completed day. Exiting mid-day restarts that day."
	},
	{
		"title": "ARCADE MODE",
		"content": "Call your first applicant to start the three-minute timer. Every correct decision adds five seconds and 100 points. Difficulty increases every five completed applications.\n\nThree citations or time expiry end the run. Arcade does not change Story progress."
	}
]


func _ready() -> void:
	previous_button.pressed.connect(_on_previous_pressed)
	next_button.pressed.connect(_on_next_pressed)
	back_button.pressed.connect(_on_back_pressed)

	update_page()


func update_page() -> void:
	page_title.text = pages[current_page]["title"]
	page_content.text = pages[current_page]["content"]

	page_number.text = "PAGE %d / %d" % [current_page + 1, pages.size()]

	previous_button.disabled = current_page == 0
	next_button.disabled = current_page == pages.size() - 1


func _on_previous_pressed() -> void:
	SoundManager.play_ui(&"select")
	current_page -= 1
	update_page()


func _on_next_pressed() -> void:
	SoundManager.play_ui(&"select")
	current_page += 1
	update_page()


func _on_back_pressed() -> void:
	SoundManager.play_ui(&"back")
	get_tree().change_scene_to_file(MAIN_MENU)
