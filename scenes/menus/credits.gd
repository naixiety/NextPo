
extends Control

const MAIN_MENU = "res://scenes/menus/main_menu.tscn"

@onready var page_title: Label = $CenterContainer/Paper/MarginContainer/PageLayout/PageTitle
@onready var page_content: RichTextLabel = $CenterContainer/Paper/MarginContainer/PageLayout/PageContent

@onready var previous_button: Button = $CenterContainer/Paper/MarginContainer/PageLayout/Navigation/PreviousButton
@onready var next_button: Button = $CenterContainer/Paper/MarginContainer/PageLayout/Navigation/NextButton
@onready var page_number: Label = $CenterContainer/Paper/MarginContainer/PageLayout/Navigation/PageNumber

@onready var back_button: Button = $BackButton

var current_page: int = 0

var pages = [
	{
		"title": "DEVELOPMENT TEAM",
		"content": """[center]
[font_size=12]PROJECT LEAD & GAME DESIGN[/font_size]
[font_size=20][b]Christian Dane Naz[/b][/font_size]
[font_size=12]GAME DEVELOPMENT[/font_size]
[font_size=20][b]Julius Sibulo[/b][/font_size]
[font_size=12]ART & VISUAL DESIGN[/font_size]
[font_size=20][b]AJ Villafuerte[/b][/font_size]

[font_size=10][i]Developed by IndieGo[/i][/font_size]
[/center]"""
	},
	{
		"title": "ADDITIONAL CREDITS",
		"content": """[center]
[font_size=12]SPECIAL THANKS[/font_size]
[font_size=20][b]Our instructors, playtesters, and supporters[/b][/font_size]

[font_size=12]TOOLS & TECHNOLOGIES[/font_size]
[font_size=20][b]Godot Engine[/b][/font_size]

[font_size=12]ADDITIONAL ASSETS & RESOURCES[/font_size]
[font_size=20]Arwen Fajardo[/font_size]

[font_size=14][i]Thank you for playing![/i][/font_size]
[/center]"""
	}
]


func _ready() -> void:
	page_content.bbcode_enabled = true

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
