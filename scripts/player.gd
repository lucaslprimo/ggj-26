class_name Player
extends CharacterBody2D

@onready var stealing_range: Area2D = $StealingRange
@onready var mask: MaskHandler = $mask_pivot/Mask
@onready var botao_interacao: Sprite2D = $BotaoInteracao

var can_interact: bool = false

var stealth_enabled: bool = true

var stealth_timer: Timer
var stealth_cooldown_timer: Timer
var stealth_cooldown: float = 10
var stealth_duration: float = 10

var mask_expired: bool = false

var scale_interaction: Vector2

func _ready() -> void:
	scale_interaction = botao_interacao.scale
	stealth_timer = Timer.new()
	stealth_cooldown_timer = Timer.new()
	add_child(stealth_timer)
	add_child(stealth_cooldown_timer)
	stealth_timer.wait_time = stealth_duration
	stealth_cooldown_timer.wait_time = stealth_cooldown
	
	stealth_cooldown_timer.one_shot = true
	stealth_timer.one_shot = true
	
	stealth_timer.timeout.connect(_stealth_ended)
	stealth_cooldown_timer.timeout.connect(_allow_stealth)
	
	stealing_range.area_entered.connect(_on_npc_entered)
	stealing_range.area_exited.connect(_on_npc_exited)
	
	
func _on_npc_entered(_body: Area2D):
	var npc = _body.get_parent() as NPC
	if npc:
		if npc.mask.mask_data.id == 0:
			return
		
		if not npc.is_isolated:
			return
	
	can_interact = true
	
	if not botao_interacao.visible:
		botao_interacao.scale = Vector2.ZERO
	botao_interacao.visible = true
	
	var tween = create_tween()
	tween.tween_property(botao_interacao, "scale", scale_interaction, 0.5).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	
func _on_npc_exited(_body: Area2D):
	_hide_interaction_button()
	
func _hide_interaction_button():
	can_interact = false
	
	var tween = create_tween()
	tween.tween_property(botao_interacao, "scale", Vector2.ZERO, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	tween.tween_callback(func(): botao_interacao.visible = false)
	
	botao_interacao.scale = scale_interaction

func _stealth_ended():
	stealth_cooldown_timer.start()
	
func _allow_stealth():
	stealth_enabled = true
	
func start_stelth():
	stealth_enabled = false
	stealth_timer.start()


func _input(event: InputEvent) -> void:
	if event.is_action_pressed("Interact"):
		if not can_interact:
			return
		# Get all areas overlapping with the stealing range
		var overlapping_areas = stealing_range.get_overlapping_areas()
		
		for area in overlapping_areas:
			# Check if the AREA itself is in the 'npcs' group as requested
			if area.is_in_group("npcs"):
				# Get the NPC node (assuming the Hurtbox area is a child of the NPC)
				# We try 'owner' first (scene owner), or 'get_parent()'
				var npc = area.owner as NPC
				if not npc:
					npc = area.get_parent() as NPC
					
				if npc and npc.mask and npc.mask.mask_data:
					# Check 1: NPC must be isolated
					if not npc.is_isolated:
						print("Cannot steal: NPC is not isolated!")
						continue
					
					# Check 2: NPC mask ID must not be 0 (Unmasked)
					if npc.mask.mask_data.id == 0:
						print("Cannot steal: Mask ID is 0 (Unmasked)!")
						continue
						
					# Perform the steal
					_steal_from_npc(npc)
					_hide_interaction_button()
					break # Only steal one at a time

func _steal_from_npc(npc: NPC):
	# 1. Get NPC's mask data/state
	var npc_mask_data = npc.mask.mask_data
	var npc_mask_class = npc.mask.current_npc_class
	var npc_mask_tint = npc.mask.current_tint
	
	mask_expired = false
	
	# 2. Assign to Player
	if mask:
		mask.steal_mask(npc_mask_data, npc_mask_class, npc_mask_tint)
		
		# Trigger Global Replacement
		# Assuming GameManager is an Autoload named "GameManager"
		# Duration is hardcoded for now or can be exported on Player/GameManager
		if GameManager:
			GameManager.trigger_mask_replacement_cycle.call_deferred(npc_mask_data.id, npc_mask_class)
	
	# 3. Remove/Hide from NPC
	npc.mask.get_stolen()
	# Optional: Debug print
	print("Stole mask from: ", npc.name)
