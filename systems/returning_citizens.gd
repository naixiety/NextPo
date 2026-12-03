extends RefCounted

const Services = preload("res://systems/story_services.gd")
# Preserve the new-service briefing/featured first call on Wednesday and Thursday.
const SCHEDULE := {3: ["elena_reyes"], 4: ["bakery_owner"], 5: ["miguel_reyes", "employment_applicant"]}
const EXPRESSION = preload("res://assets/characters/expressions/neutral.PNG")

static func capture(stats: Dictionary, applicant: Dictionary, art: Dictionary, day: int, approved: bool, correct: bool, exception: bool) -> void:
	if applicant.has("return_id"):
		return
	var id := ""
	if day == 1 and applicant.get("is_tutorial", false) and applicant.get("featured_story", false) and approved and correct:
		id = "elena_reyes"
	elif day == 2 and applicant.get("story_id", "") == "miguel_reyes":
		id = "miguel_reyes"
	elif day == 3 and applicant.get("featured_story", false) and applicant["service"] == "Business Permit":
		id = "bakery_owner"
	elif day == 4 and applicant.get("featured_story", false) and applicant["service"] == "Municipal Clearance":
		id = "employment_applicant"
	if id.is_empty():
		return
	var paths := {"gender": art["gender"]}
	for layer in ["body", "hair", "clothes"]:
		var texture = art.get(layer)
		if not texture is Texture2D or texture.resource_path.is_empty():
			return
		paths[layer] = texture.resource_path
	# The featured cases contain only primitive data except for these attached portraits.
	var snapshot := applicant.duplicate(true)
	for key in ["municipal_profiles", "id_appearance", "municipal_anomaly", "municipal_delay"]:
		snapshot.erase(key)
	var registered: Dictionary = {}
	for profile in applicant.get("municipal_profiles", []):
		if profile.get("citizen_id") == applicant.get("id_number"):
			registered = profile.duplicate(true)
			registered.erase("appearance")
			break
	stats["returning"][id] = {"id": id, "case": snapshot, "art": paths, "registered": registered, "approved": approved, "correct": correct, "exception": exception}

static func next_visit(week: Dictionary, day_stats: Dictionary, day: int, calls: int) -> Dictionary:
	if day in [3, 4] and calls == 0:
		return {}
	var saved: Dictionary = week.get("returning", {})
	for id in SCHEDULE.get(day, []):
		if saved.has(id) and not week.get("returned", []).has(id) and not day_stats.get("returned", []).has(id):
			return saved[id].duplicate(true)
	return {}

static func mark_seen(stats: Dictionary, visit: Dictionary) -> void:
	if not stats["returned"].has(visit["id"]):
		stats["returned"].append(visit["id"])

static func appearance(visit: Dictionary) -> Dictionary:
	var paths: Dictionary = visit.get("art", {})
	var result := {"gender": paths.get("gender", "male"), "expression": EXPRESSION, "accessory": null}
	for layer in ["body", "hair", "clothes"]:
		var path := str(paths.get(layer, ""))
		if path.is_empty() or not ResourceLoader.exists(path):
			return {}
		var texture := load(path) as Texture2D
		if texture == null:
			return {}
		result[layer] = texture
	return result

static func needs_application(visit: Dictionary) -> bool:
	return not visit["approved"] or (not visit["correct"] and not visit["exception"])

static func dialogue(visit: Dictionary) -> String:
	var id: String = visit["id"]
	if needs_application(visit):
		if id == "miguel_reyes":
			return "Nakuha ko na po ang pirma ng registrar at nabigyan ako ng extension. Paki-check po ulit ang papeles ko."
		# Featured business/clearance cases have IDs expiring on the original date.
		return "Bumalik po ako para sa aplikasyon ko. Nakapag-renew na rin po ako ng ID. Paki-check po ulit."
	match id:
		"elena_reyes": return "Maraming salamat po. Nakapagpagamot na ako dahil sa tulong ninyo."
		"miguel_reyes": return "Umabot po ako sa enrollment. Maraming salamat po sa tulong ninyo."
		"bakery_owner": return "Nakapagbukas na po ulit ang bakery. Salamat po, malaking tulong iyon sa amin."
		_: return "Nakapagpasa na po ako ng requirements sa trabaho. Salamat po sa tulong ninyo."

static func corrected_case(visit: Dictionary, date: int, rng: RandomNumberGenerator) -> Dictionary:
	var old: Dictionary = visit["case"]
	var applicant := old.duplicate(true)
	var service := Services.for_name(applicant["service"])
	applicant["required_documents"] = service.REQUIRED_DOCUMENTS.duplicate()
	applicant["application_date"] = date
	applicant["application_number"] = "%s-%06d" % [str(old["application_number"]).split("-")[0], rng.randi_range(1, 999999)]
	applicant["municipal_record_name"] = applicant["applicant_name"]
	# JSON restores numeric values as floats; normalize integer fields for renderers.
	for key in ["id_expiry", "assessment_date", "hospital_date", "tuition", "amount_paid", "amount_requested", "bill_total", "permit_issued", "permit_expiry"]:
		if applicant.has(key):
			applicant[key] = int(applicant[key])
	if applicant["id_expiry"] < date:
		applicant["id_expiry"] = Time.get_unix_time_from_datetime_string("2029-01-15")
	applicant["document_fields"] = {}
	applicant["document_damage"] = {}
	applicant.erase("record_birth_date")
	applicant.erase("is_tutorial")
	applicant.erase("exception_reason")
	applicant["featured_story"] = false
	applicant["story_id"] = str(visit["id"]) + "_return"
	applicant["return_id"] = visit["id"]
	if applicant["service"] == "Educational Assistance":
		applicant["school_certification_signed"] = true
		applicant["student_name"] = applicant["applicant_name"]
	return applicant

static func restore_record(applicant: Dictionary, visit: Dictionary) -> void:
	var saved: Dictionary = visit.get("registered", {})
	for profile in applicant.get("municipal_profiles", []):
		if profile.get("citizen_id") != applicant.get("id_number"):
			continue
		for key in ["civil_status", "violations", "warrants", "tax_status", "voter_status"]:
			if saved.has(key):
				profile[key] = saved[key]
		return
