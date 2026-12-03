extends SceneTree

const Cases = preload("res://systems/application_case.gd")
const Evidence = preload("res://systems/application_evidence.gd")
const Services = preload("res://systems/story_services.gd")
const Records = preload("res://systems/municipal_record_generator.gd")
const Calendar = preload("res://systems/story_calendar.gd")

class FakeCitizenGenerator:
	extends RefCounted
	func generate() -> Dictionary:
		return {"body": "decoy", "hair": "other", "clothes": "other"}

var failures := 0

func _initialize() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 771420
	var generator := FakeCitizenGenerator.new()
	var appearance := {"body": "applicant", "hair": "original", "clothes": "original"}
	var seen_documents := {}
	var seen_variants := {}
	for day in range(1, 6):
		var date := Calendar.date_for_day(day)
		var counts := [0, 0, 0]
		var tears := 0
		var stains := 0
		for i in range(2000):
			var applicant := Services.generate(day, false, "female", rng, date)
			Records.attach(applicant, appearance, generator, rng)
			var service := Services.for_name(applicant["service"])
			var actual: Array[String] = service.violated_rules(applicant, date)
			var expected: Array[String] = applicant["assigned_discrepancies"]
			_check(actual.size() == expected.size() and actual.size() <= 2, "Wrong violation count")
			for rule in expected:
				_check(actual.has(rule), "Missing violation: " + rule)
			counts[expected.size()] += 1
			var damage_by_document: Dictionary = applicant["document_damage"]
			_check(damage_by_document.size() <= 1, "Multiple damaged papers")
			_check(actual.has("paper_condition") == (not damage_by_document.is_empty()), "Damage and validation disagree")
			for document_id: String in damage_by_document:
				var damage := Cases.damage_for(applicant, document_id)
				_check(applicant["required_documents"].has(document_id), "Damage on a missing paper")
				_check(int(damage["placement"]) in [0, 1, 2, 3], "Bad placement")
				seen_documents[document_id] = true
				var variant: int = damage.get("variant", -1)
				var variant_count := Evidence.TEAR_VARIANTS if damage["kind"] == "tear" else Evidence.STAIN_VARIANTS
				_check(variant >= 0 and variant < variant_count, "Invalid damage variant")
				seen_variants["%s:%d" % [damage["kind"], variant]] = true
				if damage["kind"] == "tear":
					tears += 1
					_check(document_id not in ["government_id", "student_id"], "Torn plastic ID")
				else:
					stains += 1
					_check(damage["kind"] == "stain", "Unknown damage kind")
				var reason: Array[String] = ["paper_condition"]
				var no_reasons: Array[String] = []
				_check(Cases.decision_error(actual, false, reason).is_empty(), "Valid damage rejection penalized")
				_check(Evidence.feedback(applicant, date, service, actual, true, no_reasons).contains(document_id.capitalize()), "Feedback omits damaged document")
		var weights: Vector2i = Evidence.DIFFICULTY[day - 1]
		var invalid: int = counts[1] + counts[2]
		_check(absf(float(counts[0]) / 2000.0 - float(weights.x) / 100.0) < 0.04, "Valid rate drift")
		_check(absf(float(counts[1]) / 2000.0 - float(weights.y) / 100.0) < 0.04, "Single violation rate drift")
		_check(absf(float(tears + stains) / float(maxi(invalid, 1)) - Evidence.DAMAGE_CHANCE) < 0.08, "Physical damage rate drift")
		print("Day %d: valid/single/double %s; tears=%d stains=%d" % [day, counts, tears, stains])
	for id in ["application_form", "government_id", "medical_certificate", "hospital_bill", "school_certification", "business_permit", "student_id"]:
		_check(seen_documents.has(id), "Damage never seen on " + id)
	_check(seen_variants.size() == Evidence.TEAR_VARIANTS + Evidence.STAIN_VARIANTS, "Not all damage art variants generated")
	var legacy := {"medical_certificate_defects": ["tear"]}
	_check(Cases.damage_for(legacy, "medical_certificate").get("kind") == "tear", "Legacy medical damage lost")
	_check(Cases.damage_for({"medical_certificate_defects": ["missing_signature"]}, "medical_certificate").is_empty(), "Signature treated as damage")
	print("Damage balance: 10000 randomized cases; failures=", failures)
	quit(1 if failures else 0)

func _check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error(message)
