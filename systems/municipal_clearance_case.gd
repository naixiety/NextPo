extends RefCounted

const ApplicationCase = preload("res://systems/application_case.gd")
const SERVICE := "Municipal Clearance"
const REQUIRED_DOCUMENTS := ["application_form", "government_id"]
const RULES := {
	"clearance_packet": "Required: Application Form and Government ID.",
	"clearance_purpose": "The Application Form must state a purpose for the clearance.",
}
const PURPOSES := ["Employment", "Local scholarship", "Housing application"]


static func generate(gender: String, rng: RandomNumberGenerator, shift_date: int, featured := false) -> Dictionary:
	var applicant := ApplicationCase.generate_applicant(gender, rng, shift_date, Vector2i(1960, 2007))
	var purpose: String = PURPOSES[rng.randi_range(0, PURPOSES.size() - 1)]
	if featured:
		applicant["municipal_record_name"] = applicant["applicant_name"]
		applicant["id_expiry"] = shift_date
		purpose = "Employment"
	elif rng.randi_range(0, 4) == 0:
		purpose = ""
	applicant.merge({
		"service": SERVICE,
		"required_documents": REQUIRED_DOCUMENTS.duplicate(),
		"application_number": "MC-%06d" % rng.randi_range(1, 999999),
		"clearance_purpose": purpose,
		"featured_story": featured,
	})
	return applicant


static func violated_rules(applicant: Dictionary, shift_date: int) -> Array[String]:
	var violations := ApplicationCase.shared_violations(applicant, shift_date, REQUIRED_DOCUMENTS, "clearance_packet")
	if applicant["required_documents"].has("application_form") and applicant["clearance_purpose"].strip_edges().is_empty():
		violations.append("clearance_purpose")
	return violations
