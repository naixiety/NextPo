extends Control

const MAIN_MENU := "res://scenes/menus/main_menu.tscn"
const LOGO_DURATION := 4.0
const TYPEWRITER_SPEED := 0.028
const MENU_FADE_START := 31.35
const MENU_FADE_DURATION := 0.65
const SKIP_FADE_DURATION := 0.30

## Start times in seconds from the first frame of the intro video, in ascending order.
@export var caption_times := PackedFloat32Array([4.7, 11.4, 15.4, 22.3, 27.0])
@export var captions := PackedStringArray([
	"In the municipality of San Ignacio, life moves forward one day at a time.",
	"As the community grows, so does the need for accessible and reliable public services.",
	"At MASA, citizens come for assistance and new opportunities.",
	"You’ve been appointed as the newest Public Service Officer.",
	"Your first day begins. Every application is a responsibility. Every decision matters.",
])
@export var riser_time := 28.85

@onready var studio_logo: TextureRect = $StudioLogo
@onready var intro_video: VideoStreamPlayer = $IntroVideo
@onready var narration_panel: PanelContainer = $NarrationPanel
@onready var narration_text: Label = $NarrationPanel/NarrationText
@onready var skip_button: Button = $SkipButton
@onready var fade_overlay: ColorRect = $FadeOverlay
@onready var street: AudioStreamPlayer = $Street
@onready var birds: AudioStreamPlayer = $Birds
@onready var chatter: AudioStreamPlayer = $Chatter
@onready var riser: AudioStreamPlayer = $Riser

var current_caption := -1
var typing_tween: Tween
var leaving := false
var riser_started := false


func _ready() -> void:
	set_process(false)
	skip_button.pressed.connect(_leave_intro)
	intro_video.finished.connect(_leave_intro)
	intro_video.play()
	if intro_video.is_playing():
		set_process(true)
	else:
		_leave_intro()


func _process(_delta: float) -> void:
	var time := intro_video.stream_position
	studio_logo.visible = time < LOGO_DURATION
	_update_caption(time)
	_mix_ambience(street, time, 3.6, 11.6, 0.0, -4.0)
	_mix_ambience(birds, time, 10.3, 15.9, 0.75, -2.0)
	_mix_ambience(chatter, time, 14.9, 22.4, 0.0, 3.0)
	if not riser_started and time >= riser_time:
		riser_started = true
		if riser.stream:
			riser.play()
	fade_overlay.color.a = smoothstep(MENU_FADE_START, MENU_FADE_START + MENU_FADE_DURATION, time)


func _update_caption(time: float) -> void:
	var next_caption := -1
	for index in range(mini(caption_times.size(), captions.size())):
		if time >= caption_times[index]:
			next_caption = index
	if next_caption == current_caption:
		return

	current_caption = next_caption
	if typing_tween:
		typing_tween.kill()
	narration_panel.visible = current_caption >= 0
	if current_caption >= 0:
		narration_text.text = captions[current_caption]
		narration_text.visible_ratio = 0.0
		typing_tween = create_tween()
		var typing_time := minf(narration_text.get_total_character_count() * TYPEWRITER_SPEED, 1.9)
		typing_tween.tween_property(narration_text, "visible_ratio", 1.0, typing_time)


func _mix_ambience(player: AudioStreamPlayer, time: float, start: float, end: float, offset: float, gain: float) -> void:
	if time < start or time >= end:
		if player.playing:
			player.stop()
		return
	var blend := smoothstep(start, start + 0.7, time) * (1.0 - smoothstep(end - 1.0, end, time))
	player.volume_db = gain + linear_to_db(maxf(blend, 0.001))
	if not player.playing:
		player.play(offset + time - start)


func _leave_intro() -> void:
	if leaving:
		return
	leaving = true
	set_process(false)
	skip_button.disabled = true
	if fade_overlay.color.a < 1.0:
		var fade := create_tween().set_parallel(true)
		fade.tween_property(fade_overlay, "color:a", 1.0, SKIP_FADE_DURATION)
		for player: AudioStreamPlayer in [street, birds, chatter, riser]:
			if player.playing:
				fade.tween_property(player, "volume_db", -60.0, SKIP_FADE_DURATION)
		await fade.finished
	intro_video.stop()
	var menu = (load(MAIN_MENU) as PackedScene).instantiate()
	menu.fade_in_on_open = true
	get_tree().change_scene_to_node.call_deferred(menu)
