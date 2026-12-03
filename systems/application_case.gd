extends RefCounted

const StoryCalendar = preload("res://systems/story_calendar.gd")

const GIVEN_NAMES := {
	"male": ["Adrian", "Gabriel", "Isagani", "Rafael", "Jose", "Miguel", "Juan", "Manuel", "Antonio", "Roberto"],
	"female": ["Amihan", "Elena", "Ligaya", "Mara", "Ana", "Maria", "Luz", "Teresa", "Rosa", "Celia"],
}
const FAMILY_NAMES := ["Aquino", "Cruz", "Reyes", "Santos", "Garcia", "Dela Cruz", "Ramos", "Mendoza", "Bautista", "Flores"]
const MIDDLE_INITIALS := ["A.", "B.", "C.", "M.", "R.", "S."]
const BARANGAYS := ["Malaya", "San Roque", "San Isidro", "Santa Cruz", "Bagong Bayan"]


static func generate_applicant(
	gender: String, rng: RandomNumberGenerator, shift_date: int, birth_years: Vector2i
) -> Dictionary:
	var given_names: Array = GIVEN_NAMES[gender]
	var given_name_index := rng.randi_range(0, given_names.size() - 1)
	var family_name: String = FAMILY_NAMES[rng.randi_range(0, FAMILY_NAMES.size() - 1)]
	var initial: String = MIDDLE_INITIALS[rng.randi_range(0, MIDDLE_INITIALS.size() - 1)]
	var applicant_name := "%s %s %s" % [given_names[given_name_index], initial, family_name]
	var record_name := applicant_name
	var record_roll := rng.randf()
	if record_roll < 0.04:
		record_name = ""
	elif record_roll < 0.10:
		var registered_name: String = given_names[(given_name_index + 1) % given_names.size()]
		record_name = "%s %s %s" % [registered_name, initial, family_name]

	var id_expiry := Time.get_unix_time_from_datetime_string("2029-01-15")
	match rng.randi_range(0, 5):
		0:
			id_expiry = StoryCalendar.add_days(shift_date, -1)
		1:
			id_expiry = shift_date

	return {
		"applicant_name": applicant_name,
		"municipal_record_name": record_name,
		"application_date": shift_date,
		"birth_date": "%02d %s %d" % [rng.randi_range(1, 28), StoryCalendar.MONTHS[rng.randi_range(0, 11)], rng.randi_range(birth_years.x, birth_years.y)],
		"address": "Brgy. %s, San Ignacio" % BARANGAYS[rng.randi_range(0, BARANGAYS.size() - 1)],
		"id_number": "SI-%06d" % rng.randi_range(1, 999999),
		"id_expiry": id_expiry,
	}


static func shared_violations(
	applicant: Dictionary, shift_date: int, required_documents: Array, packet_rule: String
) -> Array[String]:
	var violations: Array[String] = []
	var documents: Array = applicant["required_documents"]
	for required_document in required_documents:
		if not documents.has(required_document):
			violations.append(packet_rule)
			break

	if documents.has("government_id") and applicant["id_expiry"] < shift_date:
		violations.append("id_expiry")
	var record_name: String = applicant["municipal_record_name"]
	if record_name.is_empty():
		violations.append("municipal_record")
	elif record_name != applicant["applicant_name"]:
		violations.append("identity_match")
	return violations


static func decision_error(violations: Array[String], approved: bool, reasons: Array[String]) -> String:
	if approved:
		if violations.is_empty():
			return ""
		return "An application with a rule violation was approved."
	if violations.is_empty():
		return "An application that met the requirements was rejected."
	if reasons.is_empty():
		return "A rejection requires a rule violation."
	for reason in reasons:
		if not violations.has(reason):
			return "A selected rule did not apply to this application."
	return ""
