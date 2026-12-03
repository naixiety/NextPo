extends RefCounted

const SECONDS_PER_DAY := 86400
const MONTHS := ["Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec"]
const WEEKDAYS := ["SUN", "MON", "TUE", "WED", "THU", "FRI", "SAT"]


static func date_for_day(day: int) -> int:
	var first_day := Time.get_unix_time_from_datetime_string("2026-05-04")
	return add_days(first_day, day - 1)


static func add_days(date: int, days: int) -> int:
	return date + days * SECONDS_PER_DAY


static func format_date(date: int, include_weekday := false) -> String:
	var parts := Time.get_datetime_dict_from_unix_time(date)
	var text := "%02d %s %04d" % [parts.day, MONTHS[parts.month - 1], parts.year]
	if include_weekday:
		return "%s, %s" % [WEEKDAYS[parts.weekday], text.to_upper()]
	return text
