class_name NPC
extends CharacterBody2D

enum NPCClass {NONE, GUARD, EMPLOYEE, VIP, GUEST, COOK}

@onready var char_sprite: Sprite2D = $charSprite
@onready var mask: MaskHandler = $Mask
@onready var detection_hurtbox: Hurtbox = $DetectionHurtbox
@onready var bust_hit_box: HitBox = $BustHitBox
@onready var isolation_range: CollisionShape2D = $IsolationRange/IsolationRange

@export var is_isolated: bool = true
@export var npc_class: NPCClass
@export var mask_tint: Color = Color.WHITE

var debug: bool = false

func _ready() -> void:
	if mask:
		mask.setup_mask(npc_class, mask_tint)
		
	if npc_class == NPCClass.GUARD:
		bust_hit_box.area_entered.connect(_on_player_entered)
		
func _on_player_entered(body: Area2D):
	var player = body.get_parent() as Player
	if player.mask_expired:
		print("Game Over!")
	else:
		print("Nothing strange here!")

func _process(_delta: float) -> void:
	_check_isolation()

func _check_isolation() -> void:
	var npcs = get_tree().get_nodes_in_group("npcs")
	var isolated = true
	
	for npc in npcs:
		if npc.get_parent() == self:
			continue
			
		# Cast to Node2D or CharacterBody2D to get global_position
		var other_npc = npc as Node2D
		if other_npc:
			var distance = global_position.distance_to(other_npc.global_position)
			if distance < get_detection_radius():
				isolated = false
				break
	
	is_isolated = isolated
	
func get_detection_radius() -> float:
	var shape = isolation_range.shape
	return shape.radius
