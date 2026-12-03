extends SceneTree

const P = preload("res://systems/story_performance.gd")
const E = preload("res://systems/ending_manager.gd")
const O = preload("res://systems/story_outcomes.gd")
const Services = preload("res://systems/story_services.gd")
const Calendar = preload("res://systems/story_calendar.gd")
const Records = preload("res://systems/municipal_record_generator.gd")

class FakeGenerator:
	extends RefCounted
	func generate() -> Dictionary:
		return {"body": "decoy", "hair": "decoy", "clothes": "decoy"}

var failures := 0

func _initialize() -> void:
	var stats := P.fresh()
	_check(E.choose(stats) == E.BALANCED, "Empty week fallback")
	_check(P.trust_after_day(50, stats) == 50, "Empty day unchanged")
	_check(P.trust_after_day(50, {"processed": 2, "impact": 4}) == P.trust_after_day(50, {"processed": 20, "impact": 40}), "Trust independent of throughput")
	stats["correct"] = 20
	stats["mistakes"] = 1
	_check(E.choose(stats) == E.BALANCED, "One mistake not dismissal")
	stats["dilemma"] = "rejected"
	_check(E.choose(stats) == E.BOOK, "By the book")
	stats["dilemma"] = "exception"
	stats["exceptions"] = 1
	_check(E.choose(stats) == E.COMPASSION, "Deliberate exception")
	stats["dilemma"] = "wrong"
	_check(E.choose(stats) == E.BALANCED, "Accidental approval")
	stats["dilemma"] = "exception"
	stats["correct"] = 15
	stats["mistakes"] = 5
	_check(E.choose(stats) == E.DISMISSED, "25 percent dismissal")
	stats["correct"] = 16
	_check(E.choose(stats) == E.COMPASSION, "Five mistakes alone not dismissal")
	stats["correct"] = 2
	stats["mistakes"] = 3
	_check(E.choose(stats) == E.DISMISSED, "Three errors below 50 percent accuracy")
	var rng := RandomNumberGenerator.new()
	rng.seed = 1713
	var date := Calendar.date_for_day(2)
	var applicant := Services.generate(2, true, "male", rng, date)
	Records.attach(applicant, {"body": "same", "hair": "same", "clothes": "same"}, FakeGenerator.new(), rng)
	var service := Services.for_name(applicant["service"])
	var violations: Array[String] = service.violated_rules(applicant, date)
	_check(P.can_make_exception(applicant, violations), "Miguel has only missing signature")
	var day := P.fresh()
	P.record(day, applicant, 2, true, false, true, false)
	_check(day["exceptions"] == 1 and day["mistakes"] == 0, "Exception not avoidable mistake")
	_check(O.notes(day["outcomes"]).size() == 1, "Actual outcome appears once")
	var empty := P.fresh()
	var week := P.merge_week(empty, day)
	_check(empty["processed"] == 0 and week["processed"] == 1, "Checkpoint not mutated")
	_check(E.has_miguel(week, "exception"), "Returning citizen actually served")
	applicant["is_tutorial"] = true
	P.record(day, applicant, 2, false, true, false, false)
	_check(day["processed"] == 1, "Tutorial excluded")
	print("Story finale tests: ", failures, " failures")
	quit(1 if failures else 0)

func _check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error(message)
