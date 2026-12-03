
extends Node2D

# CAMERA SETTINGS

const CITIZEN_VIEW = Vector2(960, 580)
const DESK_VIEW = Vector2(960, 1620)
const CAMERA_DURATION = 0.45
const MAIN_MENU := "res://scenes/menus/main_menu.tscn"
const OPENING_HOUR := 8
const CLOSING_HOUR := 17
const CLOSING_TICK_SECONDS := 8.0
const INTERCOM_CAPTION_SECONDS := 1.25

# CITIZEN SETTINGS

const CITIZEN_INTERVAL = 0.2
const ApplicationCase = preload("res://systems/application_case.gd")
const ApplicationEvidence = preload("res://systems/application_evidence.gd")
const MunicipalRecordGenerator = preload("res://systems/municipal_record_generator.gd")
const MedicalAssistanceCase = preload("res://systems/medical_assistance_case.gd")
const StoryServices = preload("res://systems/story_services.gd")
const StoryCalendar = preload("res://systems/story_calendar.gd")
const StoryPerformance = preload("res://systems/story_performance.gd")
const Outcomes = preload("res://systems/story_outcomes.gd")
const Recurring = preload("res://systems/recurring_characters.gd")
const Returning = preload("res://systems/returning_citizens.gd")
const ArcadeRun = preload("res://systems/arcade_run.gd")
const ENDING_SCENE := "res://scenes/gameplay/ending.tscn"
const TUTORIAL_APPEARANCE := {
	"gender": "female",
	"body": preload("res://assets/characters/bodies/female_warm.PNG"),
	"clothes": preload("res://assets/characters/clothing/female_1.PNG"),
	"hair": preload("res://assets/characters/hair/female_hair_1.PNG"),
	"expression": preload("res://assets/characters/expressions/worried.PNG"),
	"accessory": null,
}
const REJECTION_PRACTICE_APPEARANCE := {
	"gender": "male",
	"body": preload("res://assets/characters/bodies/male_warm.PNG"),
	"clothes": preload("res://assets/characters/clothing/male_1.PNG"),
	"hair": preload("res://assets/characters/hair/male_hair_2.PNG"),
	"expression": preload("res://assets/characters/expressions/neutral.PNG"),
	"accessory": null,
}

@export var shift_seconds := 180.0

@onready var camera: Camera2D = $Camera2D
@onready var citizen = $Citizen
@onready var speaker_button = $SpeakerButton
@onready var speaker_announcement: Label = $SpeakerAnnouncement
@onready var speaker_caption_timer: Timer = $SpeakerCaptionTimer
@onready var document_desk = $DocumentDesk
@onready var citation_popup: AcceptDialog = $CitationPopup
@onready var shift_timer: Timer = $ShiftTimer
@onready var shift_clock: Label = %ShiftClock
@onready var shift_date_label: Label = %ShiftDate
@onready var closing_notice: Label = %ClosingNotice
@onready var day_summary = %DaySummary
@onready var day_one_guide = %DayOneGuide
@onready var morning_memo = %MorningMemo
@onready var decision_dialogue = $ShiftUI/DecisionDialogue
@onready var pause_menu = $PauseMenu

enum View { CITIZEN, DESK }

var current_view: View = View.CITIZEN
var camera_tween: Tween

var citizen_generator = CitizenGenerator.new()
var current_citizen: Dictionary = {}
var current_case: Dictionary = {}
var case_rng := RandomNumberGenerator.new()

var is_transitioning: bool = false
var is_submitting := false
var shift_closing := false
var closing_tick_played := false
var service_briefing := false
var shift_date: int
var applications_processed := 0
var applicants_called := 0
var starting_citations := 0
var featured_decision := ""
var day_stats: Dictionary = StoryPerformance.fresh()
var exception_pending := false
var exception_timer_was_paused := false
var arcade := ArcadeRun.new()
var arcade_hud: Label
var arcade_notice := "Call the next applicant to begin."
var arcade_end_reason := "Time is up."
var return_visit: Dictionary = {}


func _ready() -> void:
	SoundManager.enter_office()
	camera.position = CITIZEN_VIEW

	citizen.hide()
	speaker_button.show()
	document_desk.reference_tools.show()
	speaker_button.pressed.connect(_on_speaker_pressed)
	speaker_caption_timer.timeout.connect(speaker_announcement.hide)
	document_desk.close_up.approval_confirmed.connect(_approve_application)
	document_desk.close_up.rejection_requested.connect(document_desk.reference_tools.open_for_rejection)
	document_desk.reference_tools.rejection_cancelled.connect(document_desk.close_up.cancel_rejection)
	document_desk.reference_tools.rejection_confirmed.connect(_reject_application)
	shift_timer.timeout.connect(_on_closing_time)
	day_summary.next_day_button.pressed.connect(_start_next_day)
	day_summary.retry_save_button.pressed.connect(_save_completed_day)
	day_summary.return_to_menu.pressed.connect(_return_to_menu)
	pause_menu.quit_requested.connect(_return_to_menu)
	day_one_guide.skip_requested.connect(_skip_tutorial)
	morning_memo.window_opened.connect(_on_window_opened)
	document_desk.reference_tools.rulebook_overlay.visibility_changed.connect(_on_rulebook_visibility_changed)
	decision_dialogue.reaction_started.connect(citizen.set_expression)
	set_process(false)

	if GameManager.is_arcade_mode():
		shift_date = StoryCalendar.date_for_day(5)
		shift_date_label.text = "ARCADE"
		shift_date_label.show()
		shift_clock.show()
		_create_arcade_hud()
		_show_clock(ArcadeRun.START_SECONDS)
		speaker_button.disabled = false
		speaker_button.set_hinting(true)
	else:
		speaker_button.disabled = true
		starting_citations = SaveManager.citations
		shift_date = StoryCalendar.date_for_day(SaveManager.current_day)
		shift_date_label.text = StoryCalendar.format_date(shift_date, true)
		shift_date_label.show()
		shift_clock.show()
		_show_clock(shift_seconds)
		var introduced := StoryServices.introduced_on_day(SaveManager.current_day)
		if SaveManager.current_day > 1 and introduced != null:
			switch_view(View.DESK)
			service_briefing = true
			document_desk.reference_tools.reading_start_page = introduced.SERVICE
			day_one_guide.begin_service_briefing(document_desk, introduced.SERVICE)
		else:
			morning_memo.present(SaveManager.current_day, shift_date_label.text)


func _on_rulebook_visibility_changed() -> void:
	if not service_briefing:
		return
	var reference_tools = document_desk.reference_tools
	if reference_tools.is_rulebook_open():
		day_one_guide.show_service_rules()
	else:
		service_briefing = false
		reference_tools.reading_start_page = reference_tools.GENERAL_SECTION
		day_one_guide.end_service_briefing()
		switch_view(View.CITIZEN)
		_on_window_opened()


func _on_window_opened() -> void:
	speaker_button.disabled = false
	speaker_button.set_hinting(true)
	if SaveManager.current_day == 1:
		day_one_guide.begin(speaker_button, document_desk, StoryCalendar.format_date(shift_date))


func _on_speaker_pressed() -> void:
	if speaker_button.disabled or shift_closing or is_transitioning or not current_citizen.is_empty():
		return
	if not day_one_guide.can_call():
		return

	speaker_button.disabled = true
	speaker_button.set_hinting(false)
	day_one_guide.on_call_started()
	if shift_timer.is_stopped() and not day_one_guide.active:
		day_one_guide.hide()
		shift_timer.start(ArcadeRun.START_SECONDS if GameManager.is_arcade_mode() else shift_seconds)
		set_process(true)
	speaker_announcement.show()
	SoundManager.call_next()
	speaker_caption_timer.start(INTERCOM_CAPTION_SECONDS)
	await spawn_citizen()
	if GameManager.is_arcade_mode():
		if shift_closing:
			_complete_arcade()
		elif current_citizen.is_empty():
			speaker_button.disabled = false
			speaker_button.set_hinting(true)
		return
	if current_case.get("is_tutorial", false) and not day_one_guide.active:
		await _finish_tutorial_skip()
		return
	speaker_button.disabled = shift_closing or not current_citizen.is_empty()
	speaker_button.set_hinting(not speaker_button.disabled)
	if shift_closing and current_citizen.is_empty():
		_complete_shift()


func dismiss_story_applicant() -> void:
	if is_transitioning or current_case.is_empty():
		return

	is_transitioning = true
	document_desk.clear_packet()
	await citizen.depart()
	_finish_story_applicant()


func _skip_tutorial() -> void:
	if not day_one_guide.active or is_submitting:
		return
	day_one_guide.finish()
	if not is_transitioning:
		await _finish_tutorial_skip()


func _finish_tutorial_skip() -> void:
	if not current_case.is_empty():
		await dismiss_story_applicant()
	switch_view(View.CITIZEN)
	day_one_guide.show_shift_start_message()
	speaker_button.set_hinting(not speaker_button.disabled)


func _approve_application() -> void:
	if is_transitioning or is_submitting or current_case.is_empty() or not day_one_guide.can_submit():
		return
	if GameManager.is_arcade_mode():
		await _submit_arcade(true, [])
		return
	var service := StoryServices.for_name(current_case["service"])
	var violations: Array[String] = service.violated_rules(current_case, shift_date)
	if not StoryPerformance.can_make_exception(current_case, violations):
		await _submit_application(true, [])
		return
	# Guard the encounter and block the form/inspection controls during the thought.
	exception_pending = true
	is_transitioning = true
	exception_timer_was_paused = shift_timer.paused
	shift_timer.paused = true
	var close_up = document_desk.close_up
	var previous_close: bool = close_up.allow_player_close
	close_up.allow_player_close = false
	close_up.close_button.disabled = true
	close_up.set_decisions_available(false)
	close_up.comparison.set_available(false)
	var choice: String = await decision_dialogue.choose_exception()
	exception_pending = false
	is_transitioning = false
	shift_timer.paused = exception_timer_was_paused
	close_up.allow_player_close = previous_close
	close_up.close_button.disabled = false
	close_up.set_decisions_available(true)
	if choice == "reject":
		# The normal rulebook still requires the player to identify a valid reason.
		close_up._request_rejection()
	elif choice == "exception" or choice == "ordinary":
		await _submit_application(true, [], choice == "exception")


func _reject_application(reasons: Array[String]) -> void:
	if GameManager.is_arcade_mode():
		await _submit_arcade(false, reasons)
	else:
		await _submit_application(false, reasons)


func _submit_application(approved: bool, reasons: Array[String], deliberate_exception: bool = false) -> void:
	if not GameManager.is_story_mode() or is_transitioning or current_case.is_empty() or not day_one_guide.can_submit():
		return

	var service := StoryServices.for_name(current_case["service"])
	var violations: Array[String] = service.violated_rules(current_case, shift_date)
	var error := ApplicationCase.decision_error(violations, approved, reasons)
	var correct := error.is_empty()
	deliberate_exception = deliberate_exception and approved and StoryPerformance.can_make_exception(current_case, violations)
	if OS.is_debug_build():
		print("[Evidence] %s %s | approved=%s | actual=%s | selected=%s" % [current_case["application_number"], current_case["service"], approved, violations, reasons])
	if not error.is_empty():
		error += "\n\n" + ApplicationEvidence.feedback(current_case, shift_date, service, violations, approved, reasons)
	var practice: bool = current_case.get("is_tutorial", false)
	if practice and not error.is_empty():
		day_one_guide.show_practice_feedback()
		return

	is_transitioning = true
	is_submitting = true
	if practice:
		day_one_guide.on_practice_submitted()
	else:
		applications_processed += 1
		if deliberate_exception:
			current_case["exception_reason"] = Recurring.REASON
		StoryPerformance.record(day_stats, current_case, SaveManager.current_day, approved, correct, deliberate_exception, violations.is_empty())
	if current_case.get("featured_story", false):
		featured_decision = "approved" if approved else "rejected"
	if not error.is_empty():
		# Retain the hidden procedural record, including deliberate exceptions.
		SaveManager.citations += 1
	Returning.capture(day_stats, current_case, current_citizen, SaveManager.current_day, approved, correct, deliberate_exception)

	document_desk.close_up.stamp_decision(approved)
	await get_tree().create_timer(0.85, false).timeout
	document_desk.close_up.close()
	switch_view(View.CITIZEN)
	await document_desk.return_packet()

	shift_timer.paused = true
	await decision_dialogue.play(approved, reasons, violations, applications_processed)
	shift_timer.paused = false
	await citizen.depart()

	# Story has no immediate citation dialog or citation sound. Daily report counts errors.
	is_submitting = false
	_finish_story_applicant(practice)


func _finish_story_applicant(completed_practice := false) -> void:
	current_case = {}
	current_citizen = {}
	return_visit = {}
	is_transitioning = false
	if completed_practice and not day_one_guide.rejection_practice:
		speaker_button.disabled = false
		speaker_button.set_hinting(true)
		day_one_guide.begin_rejection_practice()
		return
	day_one_guide.finish()
	if shift_closing:
		_complete_shift()
	else:
		speaker_button.disabled = false
		speaker_button.set_hinting(true)
		if completed_practice:
			day_one_guide.show_shift_start_message()


func _process(_delta: float) -> void:
	_show_clock(shift_timer.time_left)
	if not closing_tick_played and not is_submitting and shift_timer.time_left <= CLOSING_TICK_SECONDS:
		closing_tick_played = true
		SoundManager.play_office(&"clock")


func _show_clock(seconds_left: float) -> void:
	if GameManager.is_arcade_mode():
		var seconds := maxi(0, ceili(seconds_left))
		shift_clock.text = "%02d:%02d" % [floori(seconds / 60.0), seconds % 60]
		if is_instance_valid(arcade_hud):
			arcade_hud.text = "%s  |  SCORE %d  |  LEVEL %d  |  CITATIONS %d/%d\n%s" % [shift_clock.text, arcade.score(), arcade.tier(), arcade.citations, ArcadeRun.STRIKE_LIMIT, arcade_notice]
		return
	var shift_progress := 1.0 - clampf(seconds_left / shift_seconds, 0.0, 1.0)
	var hour := floori(lerpf(OPENING_HOUR, CLOSING_HOUR, shift_progress))
	var display_hour := (hour + 11) % 12 + 1
	var period := "AM" if hour < 12 else "PM"
	var clock_text := "%d%s" % [display_hour, period]
	if shift_clock.text != clock_text:
		shift_clock.text = clock_text


func _on_closing_time() -> void:
	shift_closing = true
	if GameManager.is_arcade_mode():
		set_process(false)
		speaker_button.disabled = true
		speaker_button.set_hinting(false)
		_show_clock(0.0)
		# An accepted submission may finish its animations; unsubmitted cases expire.
		if citation_popup.visible:
			citation_popup.hide()
		if not is_transitioning and not is_submitting:
			_complete_arcade()
		return
	set_process(false)
	_show_clock(0.0)
	speaker_button.disabled = true
	speaker_button.set_hinting(false)
	if is_transitioning or not current_citizen.is_empty():
		closing_notice.show()
	else:
		_complete_shift()


func _complete_shift() -> void:
	if day_summary.visible:
		return
	closing_notice.hide()
	pause_menu.pause_button.hide()
	document_desk.clear_packet()
	var projected_trust := StoryPerformance.trust_after_day(SaveManager.public_trust, day_stats)
	day_summary.publish(
		SaveManager.current_day, applications_processed,
		int(day_stats["mistakes"]), featured_decision, 0,
		Outcomes.notes(day_stats["outcomes"]), StoryPerformance.sentiment(projected_trust)
	)
	SoundManager.enter_summary()
	_save_completed_day()


func _save_completed_day() -> void:
	var friday := SaveManager.current_day == SaveManager.TOTAL_DAYS
	var saved := SaveManager.complete_day(day_stats)
	day_summary.save_status.text = "Progress saved." if saved else "Could not save progress. Try again."
	day_summary.retry_save_button.visible = not saved
	day_summary.next_day_button.visible = saved and (SaveManager.current_day <= SaveManager.TOTAL_DAYS or SaveManager.has_pending_ending())
	day_summary.next_day_button.text = "Continue" if friday else "Start next day"
	day_summary.return_to_menu.visible = not friday
	if day_summary.next_day_button.visible:
		day_summary.next_day_button.grab_focus()
	elif day_summary.retry_save_button.visible:
		day_summary.retry_save_button.grab_focus()
	else:
		day_summary.return_to_menu.grab_focus()


func _start_next_day() -> void:
	if GameManager.is_arcade_mode():
		SoundManager.play_ui(&"confirm")
		get_tree().reload_current_scene()
		return
	if SaveManager.has_pending_ending():
		SoundManager.play_ui(&"confirm")
		get_tree().change_scene_to_file(ENDING_SCENE)
	elif SaveManager.current_day <= SaveManager.TOTAL_DAYS:
		SoundManager.play_ui(&"confirm")
		get_tree().reload_current_scene()


func _return_to_menu() -> void:
	if day_summary.visible:
		SoundManager.play_ui(&"back")
	get_tree().change_scene_to_file(MAIN_MENU)


# KEYBOARD INPUT

func _input(event: InputEvent) -> void:

	if event is InputEventKey and event.pressed \
		and not event.echo:

		if event.keycode == KEY_F8 and OS.is_debug_build() and day_one_guide.active:
			get_viewport().set_input_as_handled()
			_skip_tutorial()
		elif event.keycode == KEY_R and GameManager.is_story_mode() and OS.is_debug_build():
			# Debug shortcut to preview a fresh Story applicant; Arcade has no skip.
			dismiss_story_applicant()


# MOUSE INPUT

func _unhandled_input(event: InputEvent) -> void:
	if is_submitting or day_summary.visible or (GameManager.is_arcade_mode() and shift_closing):
		return

	if event is InputEventMouseButton and event.pressed:

		if event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			switch_view(View.DESK)

		elif event.button_index == MOUSE_BUTTON_WHEEL_UP:
			switch_view(View.CITIZEN)


# CAMERA SYSTEM

func switch_view(new_view: View) -> void:

	if morning_memo.visible or service_briefing or current_view == new_view or document_desk.blocks_camera():
		return
	if not day_one_guide.can_change_view(new_view == View.DESK):
		return

	current_view = new_view
	day_one_guide.view_changed(current_view == View.DESK)

	if camera_tween and camera_tween.is_running():
		camera_tween.kill()

	var target_position: Vector2

	if current_view == View.CITIZEN:
		target_position = CITIZEN_VIEW
	else:
		target_position = DESK_VIEW

	camera_tween = create_tween()
	camera_tween.set_trans(Tween.TRANS_CUBIC)
	camera_tween.set_ease(Tween.EASE_IN_OUT)

	camera_tween.tween_property(
		camera,
		"position",
		target_position,
		CAMERA_DURATION
	)


# CITIZEN SYSTEM

func spawn_citizen() -> void:

	if is_transitioning:
		return

	is_transitioning = true

	var generated_citizen: Dictionary
	return_visit = {}
	if GameManager.is_story_mode() and not day_one_guide.active:
		return_visit = Returning.next_visit(SaveManager.weekly_stats, day_stats, SaveManager.current_day, applicants_called)
	if not return_visit.is_empty():
		generated_citizen = Returning.appearance(return_visit)
		if generated_citizen.is_empty():
			# Do not replace a saved identity with an unrelated portrait.
			Returning.mark_seen(day_stats, return_visit)
			return_visit = {}
			generated_citizen = citizen_generator.generate()
	elif day_one_guide.active:
		generated_citizen = REJECTION_PRACTICE_APPEARANCE if day_one_guide.rejection_practice else TUTORIAL_APPEARANCE
	elif GameManager.is_story_mode() and SaveManager.current_day == 2 and applicants_called == 0:
		generated_citizen = Recurring.MIGUEL_APPEARANCE.duplicate()
	else:
		generated_citizen = citizen_generator.generate()

	if generated_citizen.is_empty():
		push_error("Failed to generate citizen. Check asset paths.")
		is_transitioning = false
		return

	current_citizen = generated_citizen
	if GameManager.is_arcade_mode():
		current_case = arcade.generate(current_citizen["gender"], case_rng, shift_date)
		MunicipalRecordGenerator.attach(current_case, current_citizen, citizen_generator, case_rng)
		applicants_called += 1
	elif GameManager.is_story_mode():
		if not return_visit.is_empty():
			current_case = Returning.corrected_case(return_visit, shift_date, case_rng) if Returning.needs_application(return_visit) else {}
		elif day_one_guide.active:
			current_case = MedicalAssistanceCase.tutorial_case(shift_date, day_one_guide.rejection_practice)
		else:
			current_case = StoryServices.generate(
				SaveManager.current_day, applicants_called == 0, current_citizen["gender"], case_rng, shift_date
			)
		if not current_case.is_empty():
			MunicipalRecordGenerator.attach(current_case, current_citizen, citizen_generator, case_rng)
			if not return_visit.is_empty():
				Returning.restore_record(current_case, return_visit)
			if current_case.get("story_id", "") == "miguel_reyes" or not return_visit.is_empty():
				current_case["municipal_anomaly"] = "normal"
				current_case["municipal_delay"] = 1.0
		applicants_called += 1

	apply_citizen_appearance()

	await citizen.arrive()

	if GameManager.is_arcade_mode():
		if not shift_closing:
			document_desk.show_packet(current_case, current_citizen)
			arcade_notice = "Inspect the packet. Correct decisions add 5 seconds."
		else:
			_complete_arcade()
	elif GameManager.is_story_mode():
		if not return_visit.is_empty():
			Returning.mark_seen(day_stats, return_visit)
			var previous_pause := shift_timer.paused
			shift_timer.paused = true
			await decision_dialogue.play_lines([[return_visit["case"]["applicant_name"], Returning.dialogue(return_visit)]])
			shift_timer.paused = previous_pause
			if current_case.is_empty():
				await citizen.depart()
				_finish_story_applicant()
				return
		if current_case.get("story_id", "") == "miguel_reyes":
			var was_paused := shift_timer.paused
			shift_timer.paused = true
			await decision_dialogue.play_lines([["Miguel", Recurring.HARDSHIP]])
			shift_timer.paused = was_paused
		document_desk.show_packet(current_case, current_citizen)
		day_one_guide.on_applicant_arrived()

	is_transitioning = false


func _create_arcade_hud() -> void:
	arcade_hud = Label.new()
	arcade_hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	arcade_hud.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	arcade_hud.add_theme_font_size_override("font_size", 27)
	arcade_hud.add_theme_color_override("font_outline_color", Color("#20170e"))
	arcade_hud.add_theme_constant_override("outline_size", 9)
	$ShiftUI.add_child(arcade_hud)
	arcade_hud.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	arcade_hud.offset_left = -550.0
	arcade_hud.offset_right = 550.0
	arcade_hud.offset_top = 12.0
	arcade_hud.offset_bottom = 84.0


func _submit_arcade(approved: bool, reasons: Array[String]) -> void:
	if shift_closing or is_transitioning or is_submitting or current_case.is_empty() or shift_timer.time_left <= 0.0:
		return
	is_transitioning = true
	is_submitting = true
	var service := StoryServices.for_name(current_case["service"])
	var violations: Array[String] = service.violated_rules(current_case, shift_date)
	var error := ApplicationCase.decision_error(violations, approved, reasons)
	var correct := error.is_empty()
	arcade.record(correct)
	if correct:
		shift_timer.start(shift_timer.time_left + ArcadeRun.TIME_REWARD)
		closing_tick_played = false
		arcade_notice = "Correct decision! +5 seconds"
	else:
		arcade_notice = "Citation issued: %s" % error
		SoundManager.play_office(&"citation")
		if arcade.finished():
			arcade_end_reason = "Three citations received."
			shift_closing = true
			shift_timer.stop()
			set_process(false)
	_show_clock(shift_timer.time_left)
	document_desk.close_up.stamp_decision(approved)
	await get_tree().create_timer(0.45, false).timeout
	document_desk.close_up.close()
	switch_view(View.CITIZEN)
	await document_desk.return_packet()
	await citizen.depart()
	if not correct and (not shift_closing or arcade.finished()):
		citation_popup.dialog_text = "%s\n\n%s\n\nCitations: %d/%d" % [error, ApplicationEvidence.feedback(current_case, shift_date, service, violations, approved, reasons), arcade.citations, ArcadeRun.STRIKE_LIMIT]
		citation_popup.popup_centered()
		# The clock keeps running during feedback; expiry closes the dialog.
		await citation_popup.visibility_changed
	current_case = {}
	current_citizen = {}
	is_submitting = false
	is_transitioning = false
	if shift_closing:
		_complete_arcade()
	else:
		speaker_button.disabled = false
		speaker_button.set_hinting(true)


func _complete_arcade() -> void:
	if day_summary.visible:
		return
	shift_closing = true
	shift_timer.stop()
	set_process(false)
	speaker_button.disabled = true
	speaker_button.set_hinting(false)
	speaker_caption_timer.stop()
	speaker_announcement.hide()
	pause_menu.pause_button.hide()
	if is_instance_valid(arcade_hud):
		arcade_hud.hide()
	document_desk.clear_packet()
	citizen.hide()
	current_case = {}
	current_citizen = {}
	day_summary.publish_arcade(arcade_end_reason, arcade.processed, arcade.correct, arcade.citations, arcade.score(), arcade.tier())
	SoundManager.enter_summary()


func next_citizen() -> void:
	if is_transitioning:
		return

	if current_citizen.is_empty():
		await spawn_citizen()
		return

	var generated_citizen = citizen_generator.generate()

	if generated_citizen.is_empty():
		push_error("Failed to generate next citizen.")
		return

	is_transitioning = true

	# Current citizen leaves
	await citizen.depart()

	# Brief interval between citizens
	await get_tree().create_timer(CITIZEN_INTERVAL, false).timeout

	# Replace appearance while hidden
	current_citizen = generated_citizen

	apply_citizen_appearance()

	# New citizen arrives
	await citizen.arrive()

	is_transitioning = false


func apply_citizen_appearance() -> void:

	citizen.set_appearance(
		current_citizen["body"],
		current_citizen["clothes"],
		current_citizen["hair"],
		current_citizen["expression"],
		current_citizen["accessory"]
	)
