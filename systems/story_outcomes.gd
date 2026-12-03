extends RefCounted

static func describe(item: Dictionary) -> String:
	var name: String = item["name"]
	var service: String = item["service"]
	match item["kind"]:
		"exception":
			return "%s received tuition assistance before the enrollment deadline despite a missing signature." % name
		"correct_rejection":
			if item.get("story_id", "") == "miguel_reyes":
				return "%s seeks an enrollment extension while waiting for the registrar." % name
			return "%s was advised what to correct before returning for %s." % [name, service.to_lower()]
		"incorrect_approval":
			return "An approved %s file requires review because a requirement was not met." % service.to_lower()
		"incorrect_rejection":
			if not item["eligible"]:
				return "%s left with an unsupported explanation and still needs to correct the actual problem." % name
			match service:
				"Medical Assistance": return "%s must find another way to cover the hospital bill." % name
				"Educational Assistance": return "%s risks missing enrollment after eligible assistance was denied." % name
				"Business Permit": return "%s faces delayed operations and lost sales after an eligible renewal was denied." % name
				"Municipal Clearance": return "%s risks missing a deadline after an eligible clearance was denied." % name
		"correct_approval":
			match service:
				"Medical Assistance": return "%s received medical assistance and can continue treatment." % name
				"Educational Assistance": return "%s received tuition assistance and can complete enrollment." % name
				"Business Permit": return "%s renewed the permit for %s and can prepare for the next market day." % [name, item["business"]]
				"Municipal Clearance": return "%s received a clearance and can submit the remaining paperwork." % name
	return "%s's %s application was processed." % [name, service.to_lower()]

static func notes(outcomes: Array) -> PackedStringArray:
	var selected: Array[int] = []
	for i in range(outcomes.size()):
		if outcomes[i].get("featured", false) or not str(outcomes[i].get("story_id", "")).is_empty():
			if selected.size() < 3:
				selected.append(i)
	for kinds in [["incorrect_approval", "incorrect_rejection"], ["correct_approval", "exception"]]:
		for i in range(outcomes.size()):
			if selected.size() < 3 and not selected.has(i) and outcomes[i]["kind"] in kinds:
				selected.append(i)
				break
	for i in range(outcomes.size()):
		if selected.size() < 3 and not selected.has(i):
			selected.append(i)
	var result := PackedStringArray()
	for i in selected:
		result.append(describe(outcomes[i]))
	return result
