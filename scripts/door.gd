extends Node2D

@onready var hit_box_enter: HitBox = $HitBox_Enter
@onready var hit_box_access: HitBox = $HitBox_Access

@export var allowed_classes: Array[NPC.NPCClass] = []

@export_file("*.tscn") var target_scene_path: String
@export var spawn_area := "doorA"

var is_open: bool = false
var has_checked: bool = false

func _ready() -> void:
	# Assume HitBox is an Area2D or similar that can emit body_entered/area_entered
	# User said "HitBox", assuming it behaves like Area2D for now.
	# Connecting to body_entered assuming Player is a CharacterBody2D.
	if hit_box_access:
		# Let's try body_entered first as Player is CharacterBody2D
		hit_box_access.area_entered.connect(_on_access_body_entered)
		hit_box_access.area_entered.connect(_on_access_body_exited)
		
	if hit_box_enter:
		hit_box_enter.area_entered.connect(_on_enter_body_entered)

func _on_access_body_entered(body: Area2D) -> void:
	if has_checked: return
	
	if body.get_parent() is Player:
		has_checked = true
		_check_access(body.get_parent())

func _on_access_body_exited(body: Area2D) -> void:
	if body.get_parent() is Player:
		has_checked = false
		is_open = false
		# print("Door access reset.")

func _check_access(player: Player) -> void:
	var player_mask = player.mask.current_npc_class
	
	# Check if player mask is in allowed_classes
	# We compare IDs or references? User said "allowed_classes" (Array[MaskData]).
	# A direct reference check 'mask in allowed_classes' works if resources are shared.
	# If not, we might need ID check. Let's try direct reference first, fallback to ID if needed.
	
	var access_granted = false
	
	if player_mask:
		if player_mask in allowed_classes:
			access_granted = true
		else:
			# Fallback: Check ID matching
			for m in allowed_classes:
				if m == player_mask:
					access_granted = true
					break
	
	if access_granted:
		is_open = true
		print("Door OPENED! Access Granted.")
	else:
		is_open = false
		print("Door LOCKED! Access Denied.")

func _on_enter_body_entered(body: Node2D) -> void:
	_check_access(body.get_parent())
	if is_open:
		if body.get_parent() is Player:
			if target_scene_path.is_empty():
				print("Error: No target scene path set for Door")
				return
				
			var scene = load(target_scene_path) as PackedScene
			if scene:
				GameManager.change_level(scene, spawn_area)
			else:
				print("Error: Failed to load scene: ", target_scene_path)
