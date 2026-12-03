
extends Node2D

# ANIMATION SETTINGS

@export var walk_duration: float = 0.5
@export var walk_distance: float = 1500.0
@export var bob_height: float = 12.0
@export var bob_count: int = 3

@onready var body: Sprite2D = $Body
@onready var clothes: Sprite2D = $Clothes
@onready var expression: Sprite2D = $Expression
@onready var hair: Sprite2D = $Hair
@onready var accessory: Sprite2D = $Accessory

var standing_position: Vector2
var is_animating: bool = false


func _ready() -> void:
	standing_position = position


# APPEARANCE

func set_appearance(
	body_texture: Texture2D,
	clothes_texture: Texture2D,
	hair_texture: Texture2D,
	expression_texture: Texture2D,
	accessory_texture: Texture2D = null
) -> void:

	body.texture = body_texture
	clothes.texture = clothes_texture
	hair.texture = hair_texture
	expression.texture = expression_texture
	accessory.texture = accessory_texture


func set_expression(new_expression: Texture2D) -> void:
	expression.texture = new_expression


# ARRIVAL ANIMATION

func arrive() -> void:
	if is_animating:
		return

	var start_position = standing_position + Vector2(
		walk_distance, 0
	)

	position = start_position
	show()

	await walk_to(start_position, standing_position)


# DEPARTURE ANIMATION

func depart() -> void:
	if is_animating:
		return

	var end_position = standing_position - Vector2(
		walk_distance, 0
	)

	await walk_to(standing_position, end_position)

	hide()


# WALKING ANIMATION

func walk_to(
	start_position: Vector2,
	end_position: Vector2
) -> void:

	is_animating = true
	SoundManager.start_footsteps()

	var tween = create_tween()

	tween.tween_method(
		func(progress: float):
			var movement = start_position.lerp(
				end_position, progress
			)

			var bob = abs(
				sin(progress * PI * bob_count)
			) * bob_height

			position = movement - Vector2(0, bob),

		0.0,
		1.0,
		walk_duration
	).set_trans(Tween.TRANS_LINEAR)

	await tween.finished
	SoundManager.stop_footsteps()

	position = end_position
	is_animating = false
