extends RefCounted

const RULES := {
	"municipal_record": "Applicant must have a San Ignacio record. Retry any PC error first.",
	"identity_match": "Name, photo and birth date must match the applicant's record.",
	"paper_condition": "Any tear or stain makes a document invalid.",
	"id_expiry": "The Government ID is valid through its printed expiry date.",
}
