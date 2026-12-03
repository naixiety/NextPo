extends RefCounted

const RULES := {
	"municipal_record": "A San Ignacio record must exist with the Government ID number. Retry PC errors and check all profiles before rejecting.",
	"identity_match": "On the record with the matching ID number, name, photo and birth date must match the Government ID.",
	"form_identity": "The Application Form name and date of birth must match the Government ID.",
	"paper_condition": "Any visible tear or stain on a submitted document makes it invalid. Government ID cards may be stained but not torn.",
	"id_expiry": "The Government ID is valid through its printed expiry date.",
}
