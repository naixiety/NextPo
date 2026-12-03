extends RefCounted

const ApplicationCase = preload("res://systems/application_case.gd")
const StoryCalendar = preload("res://systems/story_calendar.gd")
const SERVICE := "Business Permit"
const REQUIRED_DOCUMENTS := ["application_form", "government_id", "business_permit"]
const RULES := {
	"business_packet": "Required: Application Form, Government ID, and the previous Business Permit.",
	"permit_owner": "The permit owner must match the applicant’s Government ID.",
	"permit_business": "The business name and type must match the Application Form.",
	"permit_signature": "The previous permit must have the mayor’s signature.",
	"permit_expiry": "Routine renewal requires a permit valid through today.",
}
const BUSINESSES := {
	"Malaya Bakery": "Bakery",
	"San Roque Repair Shop": "Repair services",
	"Bagong Bayan Grocer": "Retail grocery",
	"Isidro Tailoring": "Tailoring",
}


static func generate(gender: String, rng: RandomNumberGenerator, shift_date: int, featured := false) -> Dictionary:
	var applicant := ApplicationCase.generate_applicant(gender, rng, shift_date, Vector2i(1960, 2004))
	var business_name: String = BUSINESSES.keys()[rng.randi_range(0, BUSINESSES.size() - 1)]
	if featured:
		applicant["municipal_record_name"] = applicant["applicant_name"]
		applicant["id_expiry"] = shift_date
		business_name = "Malaya Bakery"
	applicant.merge({
		"service": SERVICE,
		"required_documents": REQUIRED_DOCUMENTS.duplicate(),
		"application_number": "BP-%06d" % rng.randi_range(1, 999999),
		"request_purpose": "Routine permit renewal",
		"business_name": business_name,
		"business_type": BUSINESSES[business_name],
		"permit_business_name": business_name,
		"permit_business_type": BUSINESSES[business_name],
		"permit_owner": applicant["applicant_name"],
		"permit_number": "SI-BP-%05d" % rng.randi_range(1, 99999),
		"permit_issued": Time.get_unix_time_from_datetime_string("2025-05-15"),
		"permit_expiry": Time.get_unix_time_from_datetime_string("2026-05-31"),
		"permit_signed": true,
		"featured_story": featured,
	})
	if not featured:
		match rng.randi_range(0, 7):
			0:
				applicant["permit_signed"] = false
			1:
				applicant["permit_owner"] = "C. Bautista"
			2:
				applicant["permit_business_name"] = "San Ignacio General Store"
			3:
				applicant["permit_expiry"] = StoryCalendar.add_days(shift_date, -1)
	return applicant


static func violated_rules(applicant: Dictionary, shift_date: int) -> Array[String]:
	var violations := ApplicationCase.shared_violations(applicant, shift_date, REQUIRED_DOCUMENTS, "business_packet")
	if not applicant["required_documents"].has("business_permit"):
		return violations
	if applicant["permit_owner"] != applicant["applicant_name"]:
		violations.append("permit_owner")
	if applicant["permit_business_name"] != applicant["business_name"] or applicant["permit_business_type"] != applicant["business_type"]:
		violations.append("permit_business")
	if not applicant["permit_signed"]:
		violations.append("permit_signature")
	if applicant["permit_expiry"] < shift_date:
		violations.append("permit_expiry")
	return violations
