extends SceneTree

const ApplicationCase = preload("res://systems/application_case.gd")
const Evidence = preload("res://systems/application_evidence.gd")
const StoryServices = preload("res://systems/story_services.gd")
const Records = preload("res://systems/municipal_record_generator.gd")
const Calendar = preload("res://systems/story_calendar.gd")
const Rules = preload("res://systems/municipal_rules.gd")

class FakeCitizenGenerator:
	extends RefCounted
	func generate() -> Dictionary:
		return {"body": "decoy", "hair": "other", "clothes": "other"}

var failures := 0

func _initialize() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 54021
	var generator := FakeCitizenGenerator.new()
	var appearance := {"body": "applicant", "hair": "original", "clothes": "original"}
	var totals := [0, 0, 0]
	for day in range(1, 6):
		var date := Calendar.date_for_day(day)
		var counts := [0, 0, 0]
		for i in range(1000):
			var applicant := StoryServices.generate(day, false, "female", rng, date)
			Records.attach(applicant, appearance, generator, rng)
			var service := StoryServices.for_name(applicant["service"])
			var actual: Array[String] = service.violated_rules(applicant, date)
			var expected: Array[String] = applicant["assigned_discrepancies"]
			_check(actual.size() == expected.size(), "Wrong violation count: %s != %s" % [actual, expected])
			for rule in expected:
				_check(actual.has(rule), "Missing violation: %s" % rule)
				_check(Rules.RULES.has(rule) or service.RULES.has(rule), "No rulebook entry: %s" % rule)
			var empty: Array[String] = []
			_check(ApplicationCase.decision_error(actual, true, empty).is_empty() == actual.is_empty(), "Incorrect approval result")
			if not actual.is_empty():
				var valid_reason: Array[String] = [actual[0]]
				_check(ApplicationCase.decision_error(actual, false, valid_reason).is_empty(), "Correct rejection penalized")
				var wrong_reason: Array[String] = [actual[0], "not_a_rule"]
				_check(not ApplicationCase.decision_error(actual, false, wrong_reason).is_empty(), "Unsupported reason accepted")
				_check(not Evidence.feedback(applicant, date, service, actual, true, empty).is_empty(), "Missing feedback")
			var ids: Array[String] = []
			for profile: Dictionary in applicant["municipal_profiles"]:
				var id: String = profile["citizen_id"]
				_check(id.begins_with("SI-") and id.length() == 9 and not ids.has(id), "Bad or duplicate record ID")
				ids.append(id)
			counts[expected.size()] += 1
			totals[expected.size()] += 1
		print("Day %d (valid, one, two): %s" % [day, counts])
	for practice in [false, true]:
		var medical = StoryServices.SERVICES[0]
		var date := Calendar.date_for_day(1)
		var applicant: Dictionary = medical.tutorial_case(date, practice)
		Records.attach(applicant, appearance, generator, rng)
		var actual: Array[String] = medical.violated_rules(applicant, date)
		_check(actual.size() == (1 if practice else 0), "Tutorial outcome changed")
		if practice:
			_check(actual.has("certificate_signature"), "Tutorial signature discrepancy changed")
	for day in [3, 4]:
		var date := Calendar.date_for_day(day)
		var applicant := StoryServices.generate(day, true, "female", rng, date)
		Records.attach(applicant, appearance, generator, rng)
		_check(StoryServices.for_name(applicant["service"]).violated_rules(applicant, date).is_empty(), "Featured case is not valid")
	print("Random cases: 5000, distribution: %s, failures: %d" % [totals, failures])
	quit(1 if failures else 0)

func _check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error(message)
