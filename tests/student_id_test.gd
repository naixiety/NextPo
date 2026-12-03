extends SceneTree

const Cases = preload("res://systems/application_case.gd")
const Education = preload("res://systems/educational_assistance_case.gd")
const Evidence = preload("res://systems/application_evidence.gd")
const Records = preload("res://systems/municipal_record_generator.gd")
const Calendar = preload("res://systems/story_calendar.gd")

class FakeGenerator:
	extends RefCounted
	func generate() -> Dictionary:
		return {"body": "decoy", "hair": "other", "clothes": "other"}

var failures := 0

func _initialize() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 28310
	var date := Calendar.date_for_day(2)
	var art := {"body": "same", "hair": "same", "clothes": "same"}
	var generator := FakeGenerator.new()
	var applicant := Education.generate("female", rng, date)
	Records.attach(applicant, art, generator, rng)
	_check(applicant["required_documents"].has("student_id"), "Student ID missing")
	_check(Education.violated_rules(applicant, date).is_empty(), "Clean card rejected")
	applicant["document_fields"] = {}
	Evidence._apply(applicant, "student_id_identity", date, rng)
	Evidence._apply(applicant, "student_id_details", date, rng)
	var actual := Education.violated_rules(applicant, date)
	_check(actual.size() == 2 and actual.has("student_id_identity") and actual.has("student_id_details"), "Two card discrepancies must remain independent")
	applicant["document_fields"] = {}
	applicant["required_documents"].erase("student_id")
	_check(Education.violated_rules(applicant, date) == ["educational_packet"], "Missing card must count once")
	var miguel := Education.dilemma_case(rng, date)
	Records.attach(miguel, art, generator, rng)
	_check(miguel["required_documents"].has("student_id"), "Miguel needs a card")
	_check(Education.violated_rules(miguel, date) == ["school_signature"], "Miguel's dilemma changed")
	print("Student ID tests: ", failures, " failures")
	quit(1 if failures else 0)

func _check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error(message)
