extends RefCounted

const StoryCalendar = preload("res://systems/story_calendar.gd")
const BARANGAYS := ["Malaya", "San Roque", "San Isidro", "Santa Cruz", "Bagong Bayan"]
const MIDDLE_INITIALS := ["A.", "B.", "C.", "M.", "R.", "S."]


static func attach(applicant: Dictionary, appearance: Dictionary, generator, rng: RandomNumberGenerator) -> void:
	var records: Array[Dictionary] = []
	applicant["id_appearance"] = appearance.duplicate()
	var used_ids := [applicant["id_number"]]
	var registered_name: String = applicant["municipal_record_name"]
	var tutorial: bool = applicant.get("is_tutorial", false)
	var count := 1 if tutorial else rng.randi_range(1, 4)
	if registered_name.is_empty() and rng.randf() < 0.25:
		count = 0

	if not registered_name.is_empty():
		var birthday: String = applicant.get("record_birth_date", applicant["birth_date"])
		var profile := _profile(registered_name, birthday, applicant["address"], appearance, applicant["application_date"], rng)
		profile["citizen_id"] = applicant["id_number"]
		if tutorial:
			profile["civil_status"] = "Single"
			profile["violations"] = "None"
			profile["warrants"] = "None"
			profile["tax_status"] = "No delinquency recorded"
			profile["voter_status"] = "Registered"
		records.append(profile)

	while records.size() < count:
		var decoy_appearance: Dictionary = generator.generate()
		if decoy_appearance.is_empty():
			break
		# A decoy must differ in date of birth even if its name or portrait matches.
		var birthday := _random_birthday(rng)
		while birthday == applicant["birth_date"]:
			birthday = _random_birthday(rng)
		var decoy_name := _similar_name(applicant["applicant_name"], rng)
		var address := "Brgy. %s, San Ignacio" % BARANGAYS[rng.randi_range(0, BARANGAYS.size() - 1)]
		var profile := _profile(decoy_name, birthday, address, decoy_appearance, applicant["application_date"], rng)
		# Decoys use the same format, without collisions or an obvious answer cue.
		var citizen_id := "SI-%06d" % rng.randi_range(1, 999999)
		while used_ids.has(citizen_id):
			citizen_id = "SI-%06d" % rng.randi_range(1, 999999)
		used_ids.append(citizen_id)
		profile["citizen_id"] = citizen_id
		records.append(profile)

	# Seeded shuffle: never reveal which result is the applicant.
	for i in range(records.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var temporary := records[i]
		records[i] = records[j]
		records[j] = temporary
	applicant["municipal_profiles"] = records

	var anomaly := "normal"
	if not tutorial:
		var roll := rng.randf()
		if roll < 0.02:
			anomaly = "failure"
		elif roll < 0.04:
			anomaly = "crash"
		elif roll < 0.12:
			anomaly = "slow"
	applicant["municipal_anomaly"] = anomaly
	applicant["municipal_delay"] = rng.randf_range(1.1, 3.0) if anomaly == "slow" else 1.0


static func _profile(full_name: String, birthday: String, address: String, appearance: Dictionary, date: int, rng: RandomNumberGenerator) -> Dictionary:
	var age := _age_on_date(birthday, date)
	var civil_status := "Single"
	if age >= 18 and rng.randf() < 0.45:
		civil_status = "Married"
	if age >= 45 and civil_status == "Married" and rng.randf() < 0.10:
		civil_status = "Widowed"
	return {
		"name": full_name,
		"birth_date": birthday,
		"age": age,
		"address": address,
		"civil_status": civil_status,
		"violations": "Municipal ordinance violation" if rng.randf() < 0.12 else "None",
		"warrants": "Outstanding warrant recorded" if rng.randf() < 0.03 else "None",
		"tax_status": "Delinquency recorded" if rng.randf() < 0.08 else "No delinquency recorded",
		"voter_status": "Registered" if age >= 18 and rng.randf() < 0.80 else "Not registered",
		"appearance": appearance.duplicate(),
	}


static func _similar_name(full_name: String, rng: RandomNumberGenerator) -> String:
	var parts := full_name.split(" ", false)
	var first := parts[0]
	var surname_start := 2 if parts.size() > 2 and parts[1].ends_with(".") else 1
	var last := " ".join(parts.slice(surname_start))
	var initial: String = MIDDLE_INITIALS[rng.randi_range(0, MIDDLE_INITIALS.size() - 1)]
	match rng.randi_range(0, 3):
		0:
			return full_name
		1:
			return "%s %s %s" % [first, initial, last]
		2:
			return "%s %s" % [first, last]
		_:
			return "%s %s %s" % [first, "Maria" if first in ["Amihan", "Elena", "Ligaya", "Mara", "Ana", "Maria", "Luz", "Teresa", "Rosa", "Celia"] else "Jose", last]


static func _random_birthday(rng: RandomNumberGenerator) -> String:
	return "%02d %s %04d" % [rng.randi_range(1, 28), StoryCalendar.MONTHS[rng.randi_range(0, 11)], rng.randi_range(1950, 2007)]


static func _age_on_date(birthday: String, date: int) -> int:
	# Existing documents use the format DD Mon YYYY, and the game uses its own date.
	var birth := birthday.split(" ", false)
	var today := Time.get_datetime_dict_from_unix_time(date)
	var birth_month := StoryCalendar.MONTHS.find(birth[1]) + 1
	var age: int = today.year - int(birth[2])
	if today.month < birth_month or (today.month == birth_month and today.day < int(birth[0])):
		age -= 1
	return maxi(0, age)
