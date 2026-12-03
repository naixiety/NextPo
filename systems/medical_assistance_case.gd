extends RefCounted

const StoryCalendar = preload("res://systems/story_calendar.gd")
const ApplicationCase = preload("res://systems/application_case.gd")

const SERVICE := "Medical Assistance"

const REQUIRED_DOCUMENTS := [
	"application_form", "government_id", "medical_certificate", "hospital_bill"
]

const RULES := {
	"required_packet": "Required: Application Form, Government ID, Medical Certificate, and Hospital Bill.",
	"certificate_signature": "The Medical Certificate must be signed.",
	"medical_identity": "Patient name and date of birth on the Medical Certificate and Hospital Bill must match the Government ID.",
	"medical_amount": "The requested amount must be positive and must not exceed the unpaid Hospital Bill balance.",
}


static func generate(gender: String, rng: RandomNumberGenerator, shift_date: int) -> Dictionary:
	var applicant := ApplicationCase.generate_applicant(gender, rng, shift_date, Vector2i(1960, 2002))
	var defects: Array = []
	var bill_total := rng.randi_range(25, 90) * 500
	var amount_paid := rng.randi_range(0, 10) * 500

	applicant.merge({
		"service": SERVICE,
		"required_documents": REQUIRED_DOCUMENTS.duplicate(),
		"medical_certificate_defects": defects.duplicate(),
		"application_number": "MA-%06d" % rng.randi_range(1, 999999),
		"hospital_date": StoryCalendar.add_days(shift_date, -2),
		"bill_total": bill_total,
		"amount_paid": amount_paid,
		"request_purpose": "Hospital expenses",
		"amount_requested": bill_total - amount_paid,
	})
	return applicant


static func tutorial_case(shift_date: int, rejection_practice := false) -> Dictionary:
	var applicant := {
		"is_tutorial": true,
		"featured_story": not rejection_practice,
		"service": SERVICE,
		"applicant_name": "Elena Reyes",
		"municipal_record_name": "Elena Reyes",
		"required_documents": REQUIRED_DOCUMENTS.duplicate(),
		"medical_certificate_defects": [],
		"application_number": "MA-000001",
		"application_date": shift_date,
		"hospital_date": StoryCalendar.add_days(shift_date, -2),
		"birth_date": "12 Jun 1986",
		"address": "Brgy. San Roque, San Ignacio",
		"id_number": "SI-000124",
		"id_expiry": Time.get_unix_time_from_datetime_string("2029-01-15"),
		"bill_total": 18000,
		"amount_paid": 4000,
		"request_purpose": "Hospital expenses",
		"amount_requested": 14000,
	}
	if rejection_practice:
		applicant.merge({
			"applicant_name": "Gabriel Santos",
			"municipal_record_name": "Gabriel Santos",
			"medical_certificate_defects": ["missing_signature"],
			"application_number": "MA-000002",
			"birth_date": "07 Sep 1989",
			"id_number": "SI-000125",
		}, true)
	return applicant


static func violated_rules(applicant: Dictionary, shift_date: int) -> Array[String]:
	var violations := ApplicationCase.shared_violations(applicant, shift_date, REQUIRED_DOCUMENTS, "required_packet")
	var documents: Array = applicant["required_documents"]
	if documents.has("medical_certificate"):
		var defects: Array = applicant["medical_certificate_defects"]
		if defects.has("tear") or defects.has("stain"):
			violations.append("paper_condition")
		if defects.has("missing_signature"):
			violations.append("certificate_signature")
	if documents.has("government_id"):
		for document_id in ["medical_certificate", "hospital_bill"]:
			if documents.has(document_id) and not ApplicationCase.identity_matches_id(applicant, document_id):
				violations.append("medical_identity")
				break
	if documents.has("application_form") and documents.has("hospital_bill"):
		var balance: int = applicant["bill_total"] - applicant["amount_paid"]
		if applicant["amount_requested"] <= 0 or applicant["amount_requested"] > balance:
			violations.append("medical_amount")
	return violations
