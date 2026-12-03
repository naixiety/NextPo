extends RefCounted

const ApplicationEvidence = preload("res://systems/application_evidence.gd")
const SERVICES := [
	preload("res://systems/medical_assistance_case.gd"),
	preload("res://systems/educational_assistance_case.gd"),
	preload("res://systems/business_permit_case.gd"),
	preload("res://systems/municipal_clearance_case.gd"),
]


static func introduced_on_day(day: int) -> GDScript:
	if day < 1 or day > SERVICES.size():
		return null
	return SERVICES[day - 1]


static func for_call(day: int, first_call: bool, rng: RandomNumberGenerator) -> GDScript:
	if first_call:
		var introduced := introduced_on_day(day)
		if introduced != null:
			return introduced
	var open_services := clampi(day, 1, SERVICES.size())
	return SERVICES[rng.randi_range(0, open_services - 1)]


static func for_name(service_name: String) -> GDScript:
	for service in SERVICES:
		if service.SERVICE == service_name:
			return service
	return SERVICES[0]


static func generate(day: int, first_call: bool, gender: String, rng: RandomNumberGenerator, shift_date: int) -> Dictionary:
	var service := for_call(day, first_call, rng)
	if first_call and day == 2:
		return service.dilemma_case(rng, shift_date)
	if first_call and day in [3, 4]:
		return service.generate(gender, rng, shift_date, true)
	var applicant: Dictionary = service.generate(gender, rng, shift_date)
	ApplicationEvidence.assign(applicant, day, shift_date, rng)
	return applicant
