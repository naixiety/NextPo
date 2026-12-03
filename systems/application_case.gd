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
	# An ID expiring today is still valid. Actual defects are assigned by ApplicationEvidence.
	var id_expiry := Time.get_unix_time_from_datetime_string("2029-01-15")
	if rng.randi_range(0, 5) == 0:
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


# Document overrides are stored once per encounter and used by both rendering and validation.
static func document_field(applicant: Dictionary, document_id: String, field: String):
	var overrides: Dictionary = applicant.get("document_fields", {})
	var fields: Dictionary = overrides.get(document_id, {})
	return fields.get(field, applicant.get(field))


static func identity_matches_id(applicant: Dictionary, document_id: String) -> bool:
	for field in ["applicant_name", "birth_date"]:
		if document_field(applicant, document_id, field) != document_field(applicant, "government_id", field):
			return false
	return true


# One shared source of truth for visible damage, validation and citation feedback.
static func damage_for(applicant: Dictionary, document_id: String) -> Dictionary:
	var damage_by_document: Dictionary = applicant.get("document_damage", {})
	var damage: Dictionary = damage_by_document.get(document_id, {})
	if not damage.is_empty():
		return damage
	# Keep older authored medical cases compatible; signatures are not paper damage.
	if document_id == "medical_certificate":
		var defects: Array = applicant.get("medical_certificate_defects", [])
		if defects.has("tear"):
			return {"kind": "tear", "placement": 0}
		if defects.has("stain"):
			return {"kind": "stain", "placement": 3}
	return {}


static func registered_profile(applicant: Dictionary) -> Dictionary:
	for profile: Dictionary in applicant.get("municipal_profiles", []):
		if profile.get("citizen_id") == applicant.get("id_number"):
			return profile
	return {}


static func shared_violations(
	applicant: Dictionary, shift_date: int, required_documents: Array, packet_rule: String
) -> Array[String]:
	var violations: Array[String] = []
	var documents: Array = applicant["required_documents"]
	for required_document in required_documents:
		if not documents.has(required_document):
			violations.append(packet_rule)
			break

	for document_id: String in documents:
		if not damage_for(applicant, document_id).is_empty():
			violations.append("paper_condition")
			break

	if documents.has("government_id"):
		if applicant["id_expiry"] < shift_date:
			violations.append("id_expiry")
		var profile := registered_profile(applicant)
		if profile.is_empty():
			violations.append("municipal_record")
		else:
			var mismatch: bool = profile["name"] != document_field(applicant, "government_id", "applicant_name") or profile["birth_date"] != document_field(applicant, "government_id", "birth_date")
			var id_appearance: Dictionary = applicant.get("id_appearance", {})
			var record_appearance: Dictionary = profile.get("appearance", {})
			for layer in ["body", "hair", "clothes"]:
				if id_appearance.get(layer) != record_appearance.get(layer):
					mismatch = true
			if mismatch:
				violations.append("identity_match")
		if documents.has("application_form") and not identity_matches_id(applicant, "application_form"):
			violations.append("form_identity")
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
