extends Node

const MENU_MUSIC = preload("res://audio/music/main_menu.mp3")
const SUMMARY_MUSIC = preload("res://audio/music/day_summary.mp3")
const OFFICE_ROOM = preload("res://audio/ambience/office.mp3")
const FAN = preload("res://audio/ambience/electric_fan.mp3")
const AMBIENCE_SPOTS := [
	preload("res://audio/ambience/random_ambience_birds.mp3"),
	preload("res://audio/ambience/random_ambience_chatter.mp3"),
]
const FOOTSTEPS = preload("res://audio/sfx/citizens/footsteps.mp3")
const INTERCOM_TAKES := [
	{"stream": preload("res://audio/sfx/voice/next_po_1.ogg"), "start": 0.20, "gain": -10.0},
	{"stream": preload("res://audio/sfx/voice/next_po_2.ogg"), "start": 0.31, "gain": -10.0},
]
const UI_CUES := {
	&"back": {"stream": preload("res://audio/sfx/ui/back.ogg"), "gain": -9.0},
	&"click": {"stream": preload("res://audio/sfx/ui/click.ogg"), "gain": -8.0},
	&"confirm": {"stream": preload("res://audio/sfx/ui/confirm.ogg"), "gain": -15.0},
	&"hover": {"stream": preload("res://audio/sfx/ui/hover.ogg"), "gain": -20.0},
	&"select": {"stream": preload("res://audio/sfx/ui/select.ogg"), "gain": -12.0},
	&"toggle": {"stream": preload("res://audio/sfx/ui/toggle.ogg"), "gain": -12.0},
}
const OFFICE_CUES := {
	&"citation": {"stream": preload("res://audio/sfx/gameplay/citation.ogg"), "gain": -11.0},
	&"clock": {"stream": preload("res://audio/sfx/gameplay/clock_tick.mp3"), "gain": -20.0},
	&"page_flip": {"stream": preload("res://audio/sfx/documents/page_flip.mp3"), "gain": -7.0},
	&"paper_drop": {"stream": preload("res://audio/sfx/documents/paper_drop.mp3"), "start": 0.19, "gain": -7.0},
	&"paper_shuffle": {"stream": preload("res://audio/sfx/documents/paper_shuffle.mp3"), "start": 0.21, "gain": -6.0},
	&"pc_click": {"stream": preload("res://audio/sfx/gameplay/mouse_click.mp3"), "gain": -7.0},
	&"pc_error": {"stream": preload("res://audio/sfx/ui/error.ogg"), "gain": -12.0},
	&"stamp": {"stream": preload("res://audio/sfx/documents/stamp.mp3"), "start": 0.51, "gain": -7.0},
}

var music_player: AudioStreamPlayer
var ui_player: AudioStreamPlayer
var room_player: AudioStreamPlayer
var fan_player: AudioStreamPlayer
var spot_player: AudioStreamPlayer
var footstep_player: AudioStreamPlayer
var ambience_timer: Timer
var office_audio: Node
var office_effects: Node
var requested_music: AudioStream
var music_fade: Tween
var office_fade: Tween
var intercom_take := 0
var rng := RandomNumberGenerator.new()


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	music_player = _add_player(self, &"Music")
	ui_player = _add_player(self, &"UI")
	office_audio = Node.new()
	office_audio.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(office_audio)
	office_effects = Node.new()
	office_audio.add_child(office_effects)
	room_player = _add_player(office_audio, &"Ambience")
	fan_player = _add_player(office_audio, &"Ambience")
	spot_player = _add_player(office_audio, &"Ambience")
	footstep_player = _add_player(office_audio, &"SFX")
	ambience_timer = Timer.new()
	ambience_timer.one_shot = true
	office_audio.add_child(ambience_timer)
	ambience_timer.timeout.connect(_play_ambience_spot)


func enter_menu() -> void:
	_leave_office()
	_set_music(MENU_MUSIC, -13.0, true)


func enter_office() -> void:
	_leave_office(false)
	_set_music(null)
	_play_bed(room_player, OFFICE_ROOM, -3.0)
	_play_bed(fan_player, FAN, -7.0, 0.18)
	_schedule_ambience_spot()


func enter_summary() -> void:
	_leave_office()
	_set_music(SUMMARY_MUSIC, -7.0)


func enter_ending_cinematic() -> void:
	# The cinematic owns its local, mood-specific audio player.
	_leave_office()
	_set_music(null)


func play_ui(cue: StringName) -> void:
	if cue == &"hover" and ui_player.playing:
		return
	_play(ui_player, UI_CUES[cue])


func play_office(cue: StringName) -> void:
	_play_office_clip(OFFICE_CUES[cue])


func call_next() -> void:
	_play_office_clip(INTERCOM_TAKES[intercom_take])
	intercom_take = (intercom_take + 1) % INTERCOM_TAKES.size()


func start_footsteps() -> void:
	footstep_player.stream = FOOTSTEPS
	footstep_player.volume_db = -20.0
	footstep_player.play(0.36)


func stop_footsteps() -> void:
	footstep_player.stop()


func _add_player(parent: Node, bus: StringName) -> AudioStreamPlayer:
	var player := AudioStreamPlayer.new()
	player.bus = bus
	parent.add_child(player)
	return player


func _play(player: AudioStreamPlayer, cue: Dictionary) -> void:
	player.stream = cue["stream"]
	player.volume_db = cue["gain"]
	player.play(cue.get("start", 0.0))


func _play_office_clip(cue: Dictionary) -> void:
	var player := _add_player(office_effects, &"SFX")
	player.finished.connect(player.queue_free)
	_play(player, cue)


func _play_bed(player: AudioStreamPlayer, source: AudioStreamMP3, gain: float, start := 0.0) -> void:
	var loop := source.duplicate() as AudioStreamMP3
	loop.loop = true
	loop.loop_offset = start
	player.stream = loop
	player.volume_db = gain
	player.play(start)


func _schedule_ambience_spot() -> void:
	ambience_timer.start(rng.randf_range(40.0, 70.0))


func _play_ambience_spot() -> void:
	spot_player.stream = AMBIENCE_SPOTS[rng.randi_range(0, AMBIENCE_SPOTS.size() - 1)]
	spot_player.volume_db = -10.0
	spot_player.play()
	_schedule_ambience_spot()


func _leave_office(fade := true) -> void:
	ambience_timer.stop()
	stop_footsteps()
	for player: AudioStreamPlayer in office_effects.get_children():
		player.stop()
		player.queue_free()
	if office_fade:
		office_fade.kill()
	office_fade = null
	for player: AudioStreamPlayer in [room_player, fan_player, spot_player]:
		if not player.playing:
			continue
		if not fade:
			player.stop()
			continue
		if not office_fade:
			office_fade = create_tween().set_parallel(true)
		office_fade.tween_property(player, "volume_db", -60.0, 0.35)
		office_fade.tween_callback(player.stop).set_delay(0.35)


func _set_music(source: AudioStreamMP3, gain := 0.0, repeat := false) -> void:
	if requested_music == source:
		return
	requested_music = source
	if music_fade:
		music_fade.kill()
	if not music_player.playing and source == null:
		return
	music_fade = create_tween()
	if music_player.playing:
		music_fade.tween_property(music_player, "volume_db", -55.0, 0.3)
		music_fade.tween_callback(music_player.stop)
	if source == null:
		return
	var track := source.duplicate() as AudioStreamMP3
	track.loop = repeat
	music_fade.tween_callback(func():
		music_player.stream = track
		music_player.volume_db = -45.0
		music_player.play()
	)
	music_fade.tween_property(music_player, "volume_db", gain, 0.4)
