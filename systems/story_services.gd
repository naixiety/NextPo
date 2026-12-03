extends RefCounted

const SERVICES := [
	preload("res://systems/medical_assistance_case.gd"),
	preload("res://systems/educational_assistance_case.gd"),
	preload("res://systems/business_permit_case.gd"),
	preload("res://systems/municipal_clearance_case.gd"),
]


static func for_call(day: int, first_call: bool, rng: RandomNumberGenerator) -> GDScript:
	var open_services := clampi(day, 1, SERVICES.size())
	if first_call and day <= SERVICES.size():
		return SERVICES[open_services - 1]
	return SERVICES[rng.randi_range(0, open_services - 1)]


static func for_name(service_name: String) -> GDScript:
	for service in SERVICES:
		if service.SERVICE == service_name:
			return service
	return SERVICES[0]


static func generate(day: int, first_call: bool, gender: String, rng: RandomNumberGenerator, shift_date: int) -> Dictionary:
	var service := for_call(day, first_call, rng)
	if first_call and day in [3, 4]:
		return service.generate(gender, rng, shift_date, true)
	return service.generate(gender, rng, shift_date)
