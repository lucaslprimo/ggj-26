class_name MaskHandler
extends Node2D

@export var unmasked_data: MaskData
@export var available_masks: Array[MaskData]
@export var mask_data: MaskData

var current_npc_class: NPC.NPCClass = NPC.NPCClass.NONE
var current_tint: Color = Color.WHITE
var last_mask: MaskData = null

@onready var mask_texture: Sprite2D = $MaskSprite

var original_scale: Vector2 = Vector2.ONE
var is_animating: bool = false

func _ready() -> void:
	if mask_texture:
		original_scale = mask_texture.scale
		
	if mask_data:
		update_visuals()

func setup_mask(npc_class: NPC.NPCClass, tint: Color) -> void:
	# Initial setup usually doesn't need animation, just set it
	mask_data = GameManager.class_masks[npc_class]
	current_npc_class = npc_class
	current_tint = tint
	update_visuals()

func steal_mask(new_mask: MaskData, npc_class: NPC.NPCClass, new_tint: Color) -> void:
	# If we already have a visible mask, animate out then in (swap)
	# If current mask is unmasked/invisible, just animate in
	var old_mask_was_visible = mask_texture.visible and mask_data != unmasked_data
	
	# Start by updating data state immediately (logic wise)
	# But visually wait if we need to animate out
	
	if old_mask_was_visible:
		_animate_swap(new_mask, npc_class, new_tint)
	else:
		mask_data = new_mask
		current_npc_class = npc_class
		current_tint = new_tint
		mask_texture.visible = true
		update_visuals()
		_animate_in()

func get_stolen() -> void:
	# Animate out, then set to unmasked
	last_mask = mask_data
	_animate_out(func():
		mask_data = unmasked_data
		update_visuals()
	)

func update_visuals() -> void:
	if mask_data and mask_texture:
		mask_texture.texture = mask_data.texture
		mask_texture.modulate = current_tint
		mask_texture.offset += Vector2(mask_data.offset_x, mask_data.offset_y)
		
func put_new_mask(param = -1):
	var new_mask_data: MaskData = null
	
	# Check if param is a MaskData object
	if param is MaskData:
		new_mask_data = param
	else:
		# Existing logic for excluded ID
		var excluded_id = int(param) if param != null else -1
		
		# If excluded_id is -1 and we have a last_mask, use that
		if excluded_id == -1 and last_mask:
			excluded_id = last_mask.id
			
		new_mask_data = get_random_mask()
		
		# Safety check if get_random_mask returns null
		if available_masks.is_empty():
			return
			
		var attempts = 0
		while new_mask_data.id == excluded_id and attempts < 10:
			new_mask_data = get_random_mask()
			attempts += 1
			
	if new_mask_data:
		# Animate In (Pop up)
		mask_data = new_mask_data
		mask_texture.visible = true
		update_visuals()
		_animate_in()

func get_random_mask() -> MaskData:
	if available_masks.is_empty():
		return null
	return available_masks.pick_random()

# --- Animation Helpers ---

func _animate_in() -> void:
	mask_texture.scale = Vector2.ZERO
	var tween = create_tween()
	tween.tween_property(mask_texture, "scale", original_scale, 0.5).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)

func _animate_out(callback: Callable = Callable()) -> void:
	var tween = create_tween()
	tween.tween_property(mask_texture, "scale", Vector2.ZERO, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	if callback.is_valid():
		tween.tween_callback(callback)
	# Also ensure we reset scale to original after callback logic (if it makes it visible again) 
	# actually we shouldn't reset here, _animate_in will handle reset.

func _animate_swap(new_mask: MaskData, npc_class: NPC.NPCClass, new_tint: Color) -> void:
	# Out -> Update -> In
	var tween = create_tween()
	tween.tween_property(mask_texture, "scale", Vector2.ZERO, 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	tween.tween_callback(func():
		mask_data = new_mask
		current_npc_class = npc_class
		current_tint = new_tint
		update_visuals()
	)
	tween.tween_property(mask_texture, "scale", original_scale, 0.5).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
