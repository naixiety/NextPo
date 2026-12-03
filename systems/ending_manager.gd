extends RefCounted

const BALANCED := "serbisyong_tapat"
const BOOK := "sa_likod_ng_papel"
const COMPASSION := "mabuting_hangarin"
const DISMISSED := "huling_serbisyo"

static func choose(stats: Dictionary) -> String:
	var mistakes: int = stats["mistakes"]
	var correct: int = stats["correct"]
	var evaluated := correct + mistakes
	if (mistakes >= 5 and mistakes * 4 >= evaluated) or (mistakes >= 3 and mistakes * 2 > evaluated):
		return DISMISSED
	if stats["dilemma"] == "exception" and stats["exceptions"] > 0:
		return COMPASSION
	if stats["dilemma"] == "rejected" and evaluated > 0 and correct * 5 >= evaluated * 4:
		return BOOK
	return BALANCED

static func title(id: String) -> String:
	match id:
		BOOK: return "Sa Likod ng Papel"
		COMPASSION: return "Mabuting Hangarin"
		DISMISSED: return "Huling Serbisyo"
		_: return "Serbisyong Tapat"

static func subtitle(id: String) -> String:
	match id:
		BOOK: return "Every rule was followed, yet some stories remained unfinished."
		COMPASSION: return "Where the rules ended, your compassion began."
		DISMISSED: return "The window will open again, but not for you."
		_: return "Between duty and compassion, you found your place."

static func has_miguel(stats: Dictionary, kind: String) -> bool:
	for item in stats.get("outcomes", []):
		if item.get("story_id", "") == "miguel_reyes" and item.get("kind", "") == kind:
			return true
	return false

static func lines(id: String, stats: Dictionary, trust: int) -> Array:
	match id:
		BOOK:
			var first := ["Miguel", "Nakuha ko na po yung signature. Pwede na po bang paki-check ulit?"] if has_miguel(stats, "correct_rejection") and not stats.get("returned", []).has("miguel_reyes") else ["Supervisor", "You held to the requirements when it was difficult."]
			return [first, ["Narrator", "You did not bend the rules. But for some, another visit meant another day of waiting."], ["Supervisor", "Papers arrive on desks, but people carry them here."]]
		COMPASSION:
			var first := ["Miguel", "Umabot po ako sa enrollment. Akala ko hindi na ako makakapag-aral."] if has_miguel(stats, "exception") and not stats.get("returned", []).has("miguel_reyes") else ["Supervisor", "You recorded an exception for someone facing a deadline."]
			return [first, ["Narrator", "You saw more than an incomplete document. You saw what someone stood to lose."], ["Supervisor", "Compassion has a place here. So does accountability."]]
		DISMISSED:
			return [["Supervisor", "We reviewed the week's decisions. We're assigning someone else to this window."], ["Supervisor", "Please leave your badge on the desk before you go."], ["Narrator", "The papers will still arrive. The names will still be called. But yours will no longer be behind the desk."]]
		_:
			var reflection := "Among the papers and waiting chairs, the town is still learning to trust this window."
			if trust >= 70:
				reflection = "Among the papers, signatures and waiting chairs, your window became a place people could trust."
			elif trust < 40:
				reflection = "Every new day is another chance to earn the town's trust."
			return [["Supervisor", "Your first week is over. There is still work to be done."], ["Narrator", reflection], ["Supervisor", "Your schedule is posted. Same window next week."]]
