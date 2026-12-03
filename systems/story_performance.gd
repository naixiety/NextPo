extends RefCounted

static func fresh() -> Dictionary:
	return {"correct": 0, "mistakes": 0, "exceptions": 0, "processed": 0, "impact": 0, "dilemma": "unseen", "outcomes": [], "returning": {}, "returned": []}

static func restore(value) -> Dictionary:
	var stats := fresh()
	if value is Dictionary:
		for key in ["correct", "mistakes", "exceptions", "processed", "impact"]:
			stats[key] = int(value.get(key, 0))
		stats["dilemma"] = str(value.get("dilemma", "unseen"))
		if value.get("outcomes", []) is Array:
			stats["outcomes"] = value.get("outcomes", []).duplicate(true)
		if value.get("returning", {}) is Dictionary:
			stats["returning"] = value.get("returning", {}).duplicate(true)
		if value.get("returned", []) is Array:
			stats["returned"] = value.get("returned", []).duplicate()
	return stats

static func can_make_exception(applicant: Dictionary, violations: Array[String]) -> bool:
	return applicant.get("story_id", "") == "miguel_reyes" and violations.size() == 1 and violations.has("school_signature")

static func record(stats: Dictionary, applicant: Dictionary, day: int, approved: bool, correct: bool, exception: bool, eligible: bool) -> void:
	if applicant.get("is_tutorial", false):
		return
	stats["processed"] += 1
	var kind := "correct_approval" if approved else "correct_rejection"
	if exception:
		stats["exceptions"] += 1
		kind = "exception"
		stats["impact"] += 2
	elif correct:
		stats["correct"] += 1
		stats["impact"] += 2 if approved else 1
	else:
		stats["mistakes"] += 1
		kind = "incorrect_approval" if approved else "incorrect_rejection"
		stats["impact"] += -3 if approved else -4
	if applicant.get("story_id", "") == "miguel_reyes":
		stats["dilemma"] = "exception" if exception else ("rejected" if correct and not approved else "wrong")
	stats["outcomes"].append({"day": day, "name": applicant["applicant_name"], "service": applicant["service"], "story_id": applicant.get("story_id", ""), "featured": applicant.get("featured_story", false), "kind": kind, "eligible": eligible, "business": applicant.get("business_name", "their business"), "exception_reason": applicant.get("exception_reason", ""), "application_number": applicant["application_number"]})

static func merge_week(week: Dictionary, day: Dictionary) -> Dictionary:
	var result := restore(week)
	for key in ["correct", "mistakes", "exceptions", "processed", "impact"]:
		result[key] += int(day.get(key, 0))
	if day.get("dilemma", "unseen") != "unseen":
		result["dilemma"] = day["dilemma"]
	result["outcomes"].append_array(day.get("outcomes", []).duplicate(true))
	result["returning"].merge(day.get("returning", {}).duplicate(true), true)
	for id in day.get("returned", []):
		if not result["returned"].has(id):
			result["returned"].append(id)
	return result

static func trust_after_day(trust: int, day: Dictionary) -> int:
	var processed: int = day.get("processed", 0)
	if processed == 0:
		return trust
	return clampi(trust + roundi(float(day["impact"]) / float(processed) * 4.0), 0, 100)

static func sentiment(trust: int) -> String:
	if trust >= 70:
		return "Residents express confidence in MASA."
	if trust >= 40:
		return "Residents express mixed confidence in MASA."
	if trust >= 20:
		return "Residents raise concerns about MASA."
	return "Public confidence in MASA is deeply strained."
