extends RefCounted

const ApplicationCase = preload("res://systems/application_case.gd")
const StoryCalendar = preload("res://systems/story_calendar.gd")

const SERVICE := "Educational Assistance"
const REQUIRED_DOCUMENTS := ["application_form", "government_id", "school_certification", "student_id"]
const RULES := {
	"educational_packet": "Required: Application Form, Government ID, School Certification, and Student ID.",
	"student_name": "The student name on the School Certification must match the Government ID.",
	"student_id_identity": "The name on the Student ID must match the Government ID.",
	"student_id_details": "The student number and program on the Student ID must match the School Certification.",
	"school_signature": "The School Certification must be signed by the registrar.",
	"education_amount": "The requested amount must be positive and must not exceed the unpaid tuition balance on the School Certification.",
}
const PROGRAMS := ["BS Information Technology", "BS Education", "BS Business Administration"]


static func generate(gender: String, rng: RandomNumberGenerator, shift_date: int) -> Dictionary:
	var applicant := ApplicationCase.generate_applicant(gender, rng, shift_date, Vector2i(2003, 2007))
	var student_name: String = applicant["applicant_name"]
	var signed := true
	var tuition := rng.randi_range(10, 30) * 500
	var amount_paid := rng.randi_range(1, 8) * 500

	applicant.merge({
		"service": SERVICE,
		"required_documents": REQUIRED_DOCUMENTS.duplicate(),
		"application_number": "EA-%06d" % rng.randi_range(1, 999999),
		"request_purpose": "Tuition assistance",
		"amount_requested": tuition - amount_paid,
		"student_name": student_name,
		"student_number": "SISC-%06d" % rng.randi_range(1, 999999),
		"program": PROGRAMS[rng.randi_range(0, PROGRAMS.size() - 1)],
		"assessment_date": StoryCalendar.add_days(shift_date, -2),
		"tuition": tuition,
		"amount_paid": amount_paid,
		"school_certification_signed": signed,
	})
	return applicant


static func dilemma_case(rng: RandomNumberGenerator, shift_date: int) -> Dictionary:
	var applicant := generate("male", rng, shift_date)
	applicant.merge({
		"story_id": "miguel_reyes", "featured_story": true,
		"applicant_name": "Miguel Reyes", "municipal_record_name": "Miguel Reyes",
		"birth_date": "15 Mar 2006", "address": "Brgy. San Roque, San Ignacio",
		"id_number": "SI-000126", "id_expiry": Time.get_unix_time_from_datetime_string("2029-01-15"),
		"application_number": "EA-000001", "student_name": "Miguel Reyes",
		"student_number": "SISC-000126", "program": "BS Information Technology",
		"tuition": 12000, "amount_paid": 4000, "amount_requested": 8000,
		"school_certification_signed": false,
	}, true)
	return applicant


static func violated_rules(applicant: Dictionary, shift_date: int) -> Array[String]:
	var violations := ApplicationCase.shared_violations(applicant, shift_date, REQUIRED_DOCUMENTS, "educational_packet")
	var documents: Array = applicant["required_documents"]
	if documents.has("student_id"):
		if documents.has("government_id") and ApplicationCase.document_field(applicant, "student_id", "applicant_name") != ApplicationCase.document_field(applicant, "government_id", "applicant_name"):
			violations.append("student_id_identity")
		if documents.has("school_certification"):
			if ApplicationCase.document_field(applicant, "student_id", "student_number") != applicant["student_number"] or ApplicationCase.document_field(applicant, "student_id", "program") != applicant["program"]:
				violations.append("student_id_details")
	if documents.has("school_certification"):
		if applicant["student_name"] != ApplicationCase.document_field(applicant, "government_id", "applicant_name"):
			violations.append("student_name")
		if not applicant["school_certification_signed"]:
			violations.append("school_signature")
		if applicant["required_documents"].has("application_form"):
			var balance: int = applicant["tuition"] - applicant["amount_paid"]
			if applicant["amount_requested"] <= 0 or applicant["amount_requested"] > balance:
				violations.append("education_amount")
	return violations
