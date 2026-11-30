extends RefCounted


static func add_layers(parent: Control, appearance: Dictionary, bounds: Rect2) -> void:
	for layer in ["body", "clothes", "expression", "hair"]:
		var crop := AtlasTexture.new()
		crop.atlas = appearance[layer]
		crop.region = Rect2(440, 100, 1100, 1100)
		crop.filter_clip = true

		var art := TextureRect.new()
		art.mouse_filter = Control.MOUSE_FILTER_IGNORE
		art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		art.texture = crop
		parent.add_child(art)
		art.position = bounds.position
		art.size = bounds.size
