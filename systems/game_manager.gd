
extends Node

enum GameMode {
	STORY,
	ARCADE
}

var current_mode: GameMode = GameMode.STORY


func start_story() -> void:
	current_mode = GameMode.STORY


func start_arcade() -> void:
	current_mode = GameMode.ARCADE


func is_story_mode() -> bool:
	return current_mode == GameMode.STORY


func is_arcade_mode() -> bool:
	return current_mode == GameMode.ARCADE
