extends RefCounted

const Services = preload("res://systems/story_services.gd")
const Evidence = preload("res://systems/application_evidence.gd")
const START_SECONDS := 180.0
const TIME_REWARD := 5.0
const STRIKE_LIMIT := 3
const LEVEL_INTERVAL := 5
# Zero / one violations. Remainder = two; never add extra defects.
const WEIGHTS := [Vector2i(75, 25), Vector2i(65, 30), Vector2i(60, 30), Vector2i(55, 30), Vector2i(50, 30), Vector2i(40, 35), Vector2i(30, 40), Vector2i(25, 35)]

var processed := 0
var correct := 0
var citations := 0

func tier() -> int:
	return mini(WEIGHTS.size(), 1 + floori(processed / float(LEVEL_INTERVAL)))

func record(valid: bool) -> void:
	processed += 1
	if valid:
		correct += 1
	else:
		citations += 1

func score() -> int:
	return correct * 100

func finished() -> bool:
	return citations >= STRIKE_LIMIT

func generate(gender: String, rng: RandomNumberGenerator, shift_date: int) -> Dictionary:
	var service: GDScript = Services.SERVICES[rng.randi_range(0, Services.SERVICES.size() - 1)]
	var applicant: Dictionary = service.generate(gender, rng, shift_date)
	Evidence.assign(applicant, 5, shift_date, rng, WEIGHTS[tier() - 1])
	return applicant
