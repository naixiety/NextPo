extends RefCounted

const REQUIRED_DOCUMENTS := [
	"application_form", "government_id", "medical_certificate", "hospital_bill"
]

const RULES := {
	"required_packet": "Required: Application Form, Government ID, Medical Certificate, and Hospital Bill.",
	"certificate_signature": "The Medical Certificate must be signed.",
}

const GIVEN_NAMES := {
	"male": ["Adrian", "Gabriel", "Isagani", "Rafael"],
	"female": ["Amihan", "Elena", "Ligaya", "Mara"],
}
const FAMILY_NAMES := ["Aquino", "Cruz", "Reyes", "Santos"]

# Prototype cases keep the first playtest's rejection reasons easy to identify.
const DEFECT_PATTERNS := [[], ["missing_signature"], ["tear"], ["stain"], ["missing_signature", "tear"]]

static func generate(gender: String, rng: RandomNumberGenerator) -> Dictionary:
	var given_names: Array = GIVEN_NAMES[gender]
	var given_name_index := rng.randi_range(0, given_names.size() - 1)
	var given_name: String = given_names[given_name_index]
	var family_name: String = FAMILY_NAMES[rng.randi_range(0, FAMILY_NAMES.size() - 1)]
	var applicant_name := "%s %s" % [given_name, family_name]
	var record_name := applicant_name
	match rng.randi_range(0, 5):
		0:
			record_name = ""
		1:
			var registered_name: String = given_names[(given_name_index + 1) % given_names.size()]
			record_name = "%s %s" % [registered_name, family_name]
	var defects: Array = DEFECT_PATTERNS[rng.randi_range(0, DEFECT_PATTERNS.size() - 1)]
	var bill_total := rng.randi_range(25, 90) * 500
	var amount_paid := rng.randi_range(0, 10) * 500

	return {
		"service": "Medical Assistance",
		"applicant_name": applicant_name,
		"municipal_record_name": record_name,
		"required_documents": REQUIRED_DOCUMENTS.duplicate(),
		"medical_certificate_defects": defects.duplicate(),
		"application_number": "MA-%06d" % rng.randi_range(1, 999999),
		"birth_date": "%02d Jun %d" % [rng.randi_range(1, 28), rng.randi_range(1960, 2002)],
		"address": "%d Mabini St., San Ignacio" % rng.randi_range(1, 125),
		"id_number": "SI-%06d" % rng.randi_range(1, 999999),
		"bill_total": bill_total,
		"amount_paid": amount_paid,
	}


static func tutorial_case() -> Dictionary:
	return {
		"is_tutorial": true,
		"service": "Medical Assistance",
		"applicant_name": "Elena Reyes",
		"municipal_record_name": "Elena Reyes",
		"required_documents": REQUIRED_DOCUMENTS.duplicate(),
		"medical_certificate_defects": [],
		"application_number": "MA-000001",
		"birth_date": "12 Jun 1986",
		"address": "24 Mabini St., San Ignacio",
		"id_number": "SI-000124",
		"bill_total": 18000,
		"amount_paid": 4000,
	}


static func violated_rules(applicant: Dictionary) -> Array[String]:
	var violations: Array[String] = []
	var documents: Array = applicant["required_documents"]
	var defects: Array = applicant["medical_certificate_defects"]
	var record_name: String = applicant["municipal_record_name"]

	for required_document in REQUIRED_DOCUMENTS:
		if not documents.has(required_document):
			violations.append("required_packet")
			break
	if defects.has("tear") or defects.has("stain"):
		violations.append("paper_condition")
	if defects.has("missing_signature"):
		violations.append("certificate_signature")
	if record_name.is_empty():
		violations.append("municipal_record")
	elif record_name != applicant["applicant_name"]:
		violations.append("identity_match")
	return violations


static func decision_error(applicant: Dictionary, approved: bool, reasons: Array[String]) -> String:
	var violations := violated_rules(applicant)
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
