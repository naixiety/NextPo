extends RefCounted

const ApplicationCase = preload("res://systems/application_case.gd")
const MunicipalRules = preload("res://systems/municipal_rules.gd")
const StoryCalendar = preload("res://systems/story_calendar.gd")

# Each row gives the percentage of valid and one-discrepancy cases. The rest have two.
const DIFFICULTY := [Vector2i(75, 25), Vector2i(65, 30), Vector2i(60, 30), Vector2i(55, 30), Vector2i(50, 30)]
# One damage violation in 45% of invalid randomized cases (never an extra defect).
const DAMAGE_CHANCE := 0.45
const TEAR_VARIANTS := 3
const STAIN_VARIANTS := 4
const PACKET_RULES := {
	"Medical Assistance": "required_packet",
	"Educational Assistance": "educational_packet",
	"Business Permit": "business_packet",
}


static func assign(applicant: Dictionary, day: int, shift_date: int, rng: RandomNumberGenerator, arcade_weights := Vector2i(-1, -1)) -> void:
	var weights: Vector2i = arcade_weights if arcade_weights.x >= 0 else DIFFICULTY[clampi(day, 1, 5) - 1]
	var roll := rng.randi_range(1, 100)
	var count := 0 if roll <= weights.x else (1 if roll <= weights.x + weights.y else 2)
	applicant["document_fields"] = {}
	applicant["document_damage"] = {}
	# Useful for automated tests and debug logging; never used to decide validity.
	var assigned: Array[String] = []
	applicant["assigned_discrepancies"] = assigned
	var candidates: Array[String] = ["id_expiry", "municipal_record", "identity_match", "form_identity"]
	match applicant["service"]:
		"Medical Assistance":
			candidates.append_array(["certificate_signature", "medical_identity", "medical_amount"])
		"Educational Assistance":
			candidates.append_array(["student_name", "student_id_identity", "student_id_details", "school_signature", "education_amount"])
		"Business Permit":
			candidates.append_array(["permit_owner", "permit_business", "permit_signature", "permit_expiry"])
		"Municipal Clearance":
			candidates.append("clearance_purpose")
	# Missing supporting papers are a single-defect case so no other evidence disappears.
	if count == 1 and PACKET_RULES.has(applicant["service"]):
		candidates.append(PACKET_RULES[applicant["service"]])
	var remaining := count
	if remaining > 0 and rng.randf() < DAMAGE_CHANCE:
		_assign_damage(applicant, rng)
		assigned.append("paper_condition")
		remaining -= 1
	for i in range(remaining):
		var index := rng.randi_range(0, candidates.size() - 1)
		var rule: String = candidates.pop_at(index)
		assigned.append(rule)
		_apply(applicant, rule, shift_date, rng)
		# A missing record cannot also have a mismatched registered identity.
		if rule == "municipal_record":
			candidates.erase("identity_match")
		elif rule == "identity_match":
			candidates.erase("municipal_record")


static func _assign_damage(applicant: Dictionary, rng: RandomNumberGenerator) -> void:
	var kind := "tear" if rng.randi_range(0, 1) == 0 else "stain"
	var targets: Array[String] = []
	for document_id: String in applicant["required_documents"]:
		if kind == "stain" or document_id not in ["government_id", "student_id"]:
			targets.append(document_id)
	# Every implemented service has an application form, so the list is nonempty.
	var target_id: String = targets[rng.randi_range(0, targets.size() - 1)]
	var variant_count := TEAR_VARIANTS if kind == "tear" else STAIN_VARIANTS
	applicant["document_damage"][target_id] = {
		"kind": kind, "placement": rng.randi_range(0, 3),
		"variant": rng.randi_range(0, variant_count - 1),
	}


static func _different_date(birthday: String) -> String:
	return ("02" if birthday.begins_with("01") else "01") + birthday.substr(2)


static func _different_name(full_name: String) -> String:
	# Change a real visible initial or given name, not whitespace or invisible characters.
	var parts := full_name.split(" ", false)
	if parts.size() > 2 and parts[1].ends_with("."):
		parts[1] = "B." if parts[1] == "A." else "A."
	else:
		parts[0] = "Alex" if parts[0] != "Alex" else "Ariel"
	return " ".join(parts)


static func _change_identity(applicant: Dictionary, document_id: String, rng: RandomNumberGenerator) -> void:
	var fields: Dictionary = applicant["document_fields"]
	if rng.randi_range(0, 1) == 0:
		fields[document_id] = {"applicant_name": _different_name(applicant["applicant_name"])}
	else:
		fields[document_id] = {"birth_date": _different_date(applicant["birth_date"])}


static func _apply(applicant: Dictionary, rule: String, shift_date: int, rng: RandomNumberGenerator) -> void:
	match rule:
		"id_expiry":
			applicant["id_expiry"] = StoryCalendar.add_days(shift_date, -1)
		"municipal_record":
			applicant["municipal_record_name"] = ""
		"identity_match":
			if rng.randi_range(0, 1) == 0:
				applicant["municipal_record_name"] = _different_name(applicant["applicant_name"])
			else:
				applicant["record_birth_date"] = _different_date(applicant["birth_date"])
		"form_identity":
			_change_identity(applicant, "application_form", rng)
		"medical_identity":
			_change_identity(applicant, "medical_certificate" if rng.randi_range(0, 1) == 0 else "hospital_bill", rng)
		"medical_amount", "education_amount":
			applicant["amount_requested"] += rng.randi_range(2, 8) * 500
		"certificate_signature":
			applicant["medical_certificate_defects"].append("missing_signature")
		"student_name":
			applicant["student_name"] = _different_name(applicant["applicant_name"])
		"student_id_identity", "student_id_details":
			# Merge independent overrides so two discrepancies cannot erase each other.
			var fields: Dictionary = applicant["document_fields"]
			var card: Dictionary = fields.get("student_id", {})
			if rule == "student_id_identity":
				card["applicant_name"] = _different_name(applicant["applicant_name"])
			elif rng.randi_range(0, 1) == 0:
				var number: String = applicant["student_number"]
				card["student_number"] = number.substr(0, number.length() - 1) + ("1" if number.ends_with("0") else "0")
			else:
				card["program"] = "BS Education" if applicant["program"] != "BS Education" else "BS Information Technology"
			fields["student_id"] = card
		"school_signature":
			applicant["school_certification_signed"] = false
		"permit_owner":
			applicant["permit_owner"] = _different_name(applicant["applicant_name"])
		"permit_business":
			applicant["permit_business_name"] = "San Ignacio General Store"
		"permit_signature":
			applicant["permit_signed"] = false
		"permit_expiry":
			applicant["permit_expiry"] = StoryCalendar.add_days(shift_date, -1)
		"clearance_purpose":
			applicant["clearance_purpose"] = ""
		"required_packet", "educational_packet", "business_packet":
			var documents: Array = applicant["required_documents"]
			var supporting: Array = []
			for document_id in documents:
				if document_id not in ["application_form", "government_id"]:
					supporting.append(document_id)
			documents.erase(supporting[rng.randi_range(0, supporting.size() - 1)])


static func feedback(applicant: Dictionary, date: int, service: GDScript, violations: Array[String], approved: bool, reasons: Array[String]) -> String:
	var rules: Dictionary = MunicipalRules.RULES.duplicate()
	rules.merge(service.RULES)
	var lines := PackedStringArray()
	if violations.is_empty():
		lines.append("All applicable requirements were met.")
	else:
		lines.append("Actual violations:")
		for rule in violations:
			lines.append("• %s" % _describe(applicant, date, service, rule))
	if not approved:
		for reason in reasons:
			if not violations.has(reason):
				lines.append("Unsupported reason: %s" % rules.get(reason, reason))
	return "\n".join(lines)


static func _identity_text(applicant: Dictionary, document_id: String) -> String:
	return "%s, born %s" % [ApplicationCase.document_field(applicant, document_id, "applicant_name"), ApplicationCase.document_field(applicant, document_id, "birth_date")]


static func _describe(applicant: Dictionary, date: int, service: GDScript, rule: String) -> String:
	match rule:
		"id_expiry":
			return "Government ID expired %s; today is %s." % [StoryCalendar.format_date(applicant["id_expiry"]), StoryCalendar.format_date(date)]
		"municipal_record":
			return "No municipal profile has Government ID number %s (after a successful lookup)." % applicant["id_number"]
		"identity_match":
			var profile := ApplicationCase.registered_profile(applicant)
			return "ID %s: Government ID has %s; municipal record has %s, born %s. Check the portraits too." % [applicant["id_number"], _identity_text(applicant, "government_id"), profile.get("name", "—"), profile.get("birth_date", "—")]
		"form_identity":
			return "Application Form: %s. Government ID: %s." % [_identity_text(applicant, "application_form"), _identity_text(applicant, "government_id")]
		"medical_identity":
			var entries := PackedStringArray()
			for document_id in ["medical_certificate", "hospital_bill"]:
				if applicant["required_documents"].has(document_id) and not ApplicationCase.identity_matches_id(applicant, document_id):
					entries.append("%s: %s" % [document_id.capitalize(), _identity_text(applicant, document_id)])
			return "%s. Government ID: %s." % ["; ".join(entries), _identity_text(applicant, "government_id")]
		"medical_amount", "education_amount":
			var total: int = applicant["bill_total"] if rule == "medical_amount" else applicant["tuition"]
			return "Application Form requests PHP %d; unpaid balance is PHP %d." % [applicant["amount_requested"], total - applicant["amount_paid"]]
		"paper_condition":
			var damaged := PackedStringArray()
			for document_id: String in applicant["required_documents"]:
				var damage := ApplicationCase.damage_for(applicant, document_id)
				if not damage.is_empty():
					damaged.append("%s has a %s" % [document_id.capitalize(), damage["kind"]])
			return "; ".join(damaged) + "."
		"certificate_signature":
			return "Medical Certificate: physician's signature is missing."
		"student_name":
			return "School Certification: %s. Government ID: %s." % [applicant["student_name"], ApplicationCase.document_field(applicant, "government_id", "applicant_name")]
		"student_id_identity":
			return "Student ID: %s. Government ID: %s." % [ApplicationCase.document_field(applicant, "student_id", "applicant_name"), ApplicationCase.document_field(applicant, "government_id", "applicant_name")]
		"student_id_details":
			return "Student ID: %s / %s. School Certification: %s / %s." % [ApplicationCase.document_field(applicant, "student_id", "student_number"), ApplicationCase.document_field(applicant, "student_id", "program"), applicant["student_number"], applicant["program"]]
		"school_signature":
			return "School Certification: registrar's signature is missing."
		"permit_owner":
			return "Business Permit owner: %s. Government ID: %s." % [applicant["permit_owner"], applicant["applicant_name"]]
		"permit_business":
			return "Permit: %s (%s). Application Form: %s (%s)." % [applicant["permit_business_name"], applicant["permit_business_type"], applicant["business_name"], applicant["business_type"]]
		"permit_signature":
			return "Previous Business Permit: mayor's signature is missing."
		"permit_expiry":
			return "Previous Business Permit expired %s; today is %s." % [StoryCalendar.format_date(applicant["permit_expiry"]), StoryCalendar.format_date(date)]
		"clearance_purpose":
			return "Application Form: the clearance purpose field is blank."
		"required_packet", "educational_packet", "business_packet", "clearance_packet":
			var missing := PackedStringArray()
			for document_id: String in service.REQUIRED_DOCUMENTS:
				if not applicant["required_documents"].has(document_id):
					missing.append(document_id.capitalize())
			return "Missing supporting papers: %s." % ", ".join(missing)
	return rule
