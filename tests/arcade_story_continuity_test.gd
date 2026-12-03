extends SceneTree

const Arcade = preload("res://systems/arcade_run.gd")
const Returning = preload("res://systems/returning_citizens.gd")
const Performance = preload("res://systems/story_performance.gd")
const Services = preload("res://systems/story_services.gd")
const Records = preload("res://systems/municipal_record_generator.gd")
const Calendar = preload("res://systems/story_calendar.gd")
const Characters = preload("res://systems/recurring_characters.gd")

class FakeGenerator:
	extends RefCounted
	func generate() -> Dictionary:
		return Characters.MIGUEL_APPEARANCE.duplicate()

var failures := 0

func check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error(message)

func _initialize() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 9172
	var fake := FakeGenerator.new()
	var art: Dictionary = Characters.MIGUEL_APPEARANCE.duplicate()
	var run := Arcade.new()
	check(Arcade.START_SECONDS == 180.0 and Arcade.TIME_REWARD == 5.0, "Arcade time configuration")
	for i in range(5):
		run.record(true)
	check(run.tier() == 2 and run.score() == 500 and run.citations == 0, "Level and score progression")
	for i in range(3):
		run.record(false)
	check(run.finished() and run.citations == 3 and run.score() == 500, "Three strikes")
	var seen := {}
	for level in range(1, 9):
		run.processed = (level - 1) * 5
		check(run.tier() == level, "Difficulty tier")
		var counts := [0, 0, 0]
		for i in range(400):
			var date := Calendar.date_for_day(5)
			var applicant := run.generate("male", rng, date)
			seen[applicant["service"]] = true
			Records.attach(applicant, art, fake, rng)
			var violations: Array[String] = Services.for_name(applicant["service"]).violated_rules(applicant, date)
			check(violations.size() <= 2 and violations.size() == applicant["assigned_discrepancies"].size(), "Arcade discrepancy budget")
			for rule in applicant["assigned_discrepancies"]:
				check(violations.has(rule), "Arcade assigned evidence mismatch")
			if violations.size() <= 2:
				counts[violations.size()] += 1
		check(absf(counts[0] / 400.0 - Arcade.WEIGHTS[level - 1].x / 100.0) < 0.10, "Arcade valid-case distribution")
	check(seen.size() == 4, "All four services in Arcade")
	var day := Performance.fresh()
	var date := Calendar.date_for_day(2)
	var miguel := Services.generate(2, true, "male", rng, date)
	Records.attach(miguel, art, fake, rng)
	Returning.capture(day, miguel, art, 2, false, true, false)
	Performance.record(day, miguel, 2, false, true, false, false)
	var week := Performance.merge_week(Performance.fresh(), day)
	# The same JSON format used by SaveManager must preserve resource paths and identity.
	week = Performance.restore(JSON.parse_string(JSON.stringify(week)))
	var friday := Performance.fresh()
	check(Returning.next_visit(week, friday, 4, 1).is_empty(), "Miguel does not return early")
	var visit := Returning.next_visit(week, friday, 5, 0)
	check(not visit.is_empty(), "Miguel Friday return")
	if not visit.is_empty():
		check(Returning.needs_application(visit), "Rejected student reapplies")
		check(not Returning.appearance(visit).is_empty(), "Saved sprite paths reload")
		var corrected := Returning.corrected_case(visit, Calendar.date_for_day(5), rng)
		Records.attach(corrected, art, fake, rng)
		Returning.restore_record(corrected, visit)
		check(corrected["id_number"] == miguel["id_number"] and corrected["birth_date"] == miguel["birth_date"], "Returning identity preserved")
		check(Services.for_name(corrected["service"]).violated_rules(corrected, Calendar.date_for_day(5)).is_empty(), "Corrected packet valid")
		Performance.record(friday, corrected, 5, true, true, false, true)
		Returning.mark_seen(friday, visit)
		check(Returning.next_visit(week, friday, 5, 1).is_empty(), "No duplicate visit")
		check(Performance.merge_week(week, friday)["dilemma"] == "rejected", "Original dilemma preserved")
		check(week["returned"].is_empty(), "Saved checkpoint not mutated")
	var old := Performance.restore({"outcomes": []})
	check(Returning.next_visit(old, Performance.fresh(), 5, 0).is_empty(), "Legacy saves safe")
	print("Arcade and continuity tests: ", failures, " failures")
	quit(1 if failures else 0)
