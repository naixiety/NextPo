extends PanelContainer

@onready var hint: Label = $Hint

var active := false
var at_desk := false
var applicant_called := false
var rulebook_read := false
var record_checked := false
var inspected_documents: Array[String] = []


func begin() -> void:
	active = true
	show()
	_refresh()


func finish() -> void:
	active = false
	hide()


func view_changed(is_desk: bool) -> void:
	at_desk = is_desk
	_refresh()


func on_applicant_arrived() -> void:
	applicant_called = true
	_refresh()


func on_rulebook_opened() -> void:
	rulebook_read = true
	_refresh()


func on_document_opened(document_id: String) -> void:
	if not inspected_documents.has(document_id):
		inspected_documents.append(document_id)
	_refresh()


func on_record_ready() -> void:
	record_checked = true
	_refresh()


func _refresh() -> void:
	if not active:
		return
	if not applicant_called:
		hint.text = "Press NEXT PO! at the window to call your first applicant."
	elif not at_desk:
		hint.text = "Scroll down to the desk to check the applicant’s paperwork."
	elif not rulebook_read:
		hint.text = "Open the MASA Rulebook at the upper left to check the requirements."
	elif inspected_documents.size() < 4:
		hint.text = "Click a paper to select it. Click it again to read it. Check all four documents."
	elif not record_checked:
		hint.text = "Close the papers and look up the applicant on the tablet. Compare the record with their ID."
	else:
		hint.text = "Open the Application Form. Hold the green side to approve, or select a rule before holding to reject."
