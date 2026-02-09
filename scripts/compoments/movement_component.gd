class_name MovementComponent extends Node

@export var character_sprite: Sprite2D
@export var max_speed: int = 100
@onready var mask_pivot: Node2D = $"../mask_pivot"
@onready var movement_component: MovementComponent = $"."
@onready var animation_player: AnimationPlayer = $"../AnimationPlayer"
@onready var animated_sprite_2d: AnimatedSprite2D = $"../AnimatedSprite2D"

var direction: Vector2 = Vector2.DOWN
var slow_amount: float = 0.0

var is_flipped = false

func apply_slow(amount: float):
	slow_amount = amount

func reset_slow():
	slow_amount = 0

func _physics_process(_delta: float) -> void:
	var move_vector = Input.get_vector("Left", "Right", "Up", "Down")
	var parent: CharacterBody2D = get_parent()

	if parent:
		if move_vector != Vector2.ZERO:
			direction = move_vector.normalized()
			animation_player.play("walk")
			
			if direction.x != 0:
				is_flipped = direction.x > 0
			
			if character_sprite:
				character_sprite.flip_h = is_flipped
				animated_sprite_2d.flip_h = is_flipped
			
			if is_flipped:
				mask_pivot.scale.x = -1
			else:
				mask_pivot.scale.x = 1
		else:
			animation_player.play("idle")
		
		# Direct movement calculation: (Direction * Speed) * (1.0 - slow_factor)
		parent.velocity = move_vector.normalized() * (max_speed * (1.0 - slow_amount))
		parent.move_and_slide()
