
extends RefCounted
class_name CitizenGenerator

const BODY_PATH = "res://assets/characters/bodies/"
const HAIR_PATH = "res://assets/characters/hair/"
const CLOTHES_PATH = "res://assets/characters/clothing/"
const EXPRESSION_PATH = "res://assets/characters/expressions/"

var male_bodies: Array[Texture2D] = []
var female_bodies: Array[Texture2D] = []

var male_hair: Array[Texture2D] = []
var female_hair: Array[Texture2D] = []

var male_clothes: Array[Texture2D] = []
var female_clothes: Array[Texture2D] = []

var expressions: Array[Texture2D] = []


func _init() -> void:
	load_assets()


# LOAD CHARACTER ASSETS

func load_assets() -> void:
	male_bodies = load_textures(BODY_PATH, "male_")
	female_bodies = load_textures(BODY_PATH, "female_")

	male_hair = load_textures(HAIR_PATH, "male_")
	female_hair = load_textures(HAIR_PATH, "female_")

	male_clothes = load_textures(CLOTHES_PATH, "male_")
	female_clothes = load_textures(CLOTHES_PATH, "female_")

	expressions = load_textures(EXPRESSION_PATH)


# LOAD TEXTURES FROM FOLDER

func load_textures(
	folder_path: String,
	prefix: String = ""
) -> Array[Texture2D]:

	var textures: Array[Texture2D] = []

	for file_name in ResourceLoader.list_directory(folder_path):

		var normalized_name = file_name.to_lower()

		if not normalized_name.ends_with(".png"):
			continue

		if not normalized_name.begins_with(prefix):
			continue

		var texture = load(folder_path + file_name)

		if texture is Texture2D:
			textures.append(texture)

	if textures.is_empty():
		push_warning("No textures found: " + folder_path + prefix)

	return textures


# GENERATE RANDOM CITIZEN

func generate() -> Dictionary:

	var is_male: bool = randf() < 0.5

	var bodies = male_bodies if is_male else female_bodies
	var hairstyles = male_hair if is_male else female_hair
	var clothing = male_clothes if is_male else female_clothes

	if bodies.is_empty() or hairstyles.is_empty() \
		or clothing.is_empty() or expressions.is_empty():

		push_error("Citizen assets are incomplete.")
		return {}

	return {
		"gender": "male" if is_male else "female",
		"body": bodies.pick_random(),
		"hair": hairstyles.pick_random(),
		"clothes": clothing.pick_random(),
		"expression": expressions.pick_random(),
		"accessory": null
	}
