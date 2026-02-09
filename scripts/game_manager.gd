extends Node

var mask_replace_time = 5
var class_masks: Dictionary[NPC.NPCClass, MaskData] = {}
var available_masks: Array[MaskData]
var player: Player

var current_scene_node: Node2D

func _ready() -> void:
	player = get_tree().get_first_node_in_group("players")
	
	current_scene_node = get_node("/root/World/CurrentScene")
	
	var new_scene = preload("res://scenes/maps/Mansao.tscn").instantiate()

	current_scene_node.add_child(new_scene)
	var camera = get_tree().get_first_node_in_group("camera") as CameraHandler
	camera.player = player
	
	var mask_files = [
		"res://resources/coelho.tres",
		"res://resources/coruja.tres",
		"res://resources/gato.tres",
		"res://resources/lobo.tres",
		"res://resources/macaco.tres",
		"res://resources/passaro.tres",
		"res://resources/pato.tres",
		"res://resources/tigre.tres",
		"res://resources/veado.tres"
	]
	
	available_masks = []
	for path in mask_files:
		var m = load(path) as MaskData
		if m:
			available_masks.append(m)
			
	# 2. Assign a random mask for each NPC Class
	# Using the enum values directly
	var classes = [
		NPC.NPCClass.GUARD,
		NPC.NPCClass.EMPLOYEE,
		NPC.NPCClass.VIP,
		NPC.NPCClass.GUEST,
		NPC.NPCClass.COOK
	]
	
	for cls in classes:
		if not available_masks.is_empty():
			class_masks[cls] = available_masks.pick_random()

func trigger_mask_replacement_cycle(compromised_id: int, target_class: NPC.NPCClass) -> void:
	print("Starting mask replacement cycle: ID ", compromised_id, " Class ", target_class, " Duration ", mask_replace_time)
	
	var npcs = get_tree().get_nodes_in_group("npcs")
	var targets: Array[NPC] = []
	
	# Filter suitable targets
	for node in npcs:
		# Check if it's an NPC (safe cast)
		var npc = node.get_parent() as NPC
		if not npc:
			continue
			
		# Check Class match
		if npc.npc_class != target_class:
			continue
			
		# Check if holding the compromised mask ID
		# Accessing mask_handler -> mask_data.id
		
		if npc.mask and npc.mask.mask_data and (npc.mask.mask_data.id == compromised_id or npc.mask.mask_data.id == 0):
			targets.append(npc)
			
	if targets.is_empty():
		return
		
	# Calculate delay between replacements
	var count = targets.size()
	var delay = mask_replace_time / float(count) if count > 0 else 0.0
	
	class_masks[targets[0].npc_class] = get_random_mask(compromised_id)
	
	# Start replacement process (using self-managed loop via tween or timer, or simple await)
	_process_replacements(targets, compromised_id, delay)

func _process_replacements(targets: Array[NPC], excluded_id: int, delay: float) -> void:
	# Shuffle for randomness
	targets.shuffle()
	
	for npc in targets:
		# Wait delay
		if delay > 0:
			await get_tree().create_timer(delay).timeout
			
			# Double check if NPC is still valid and has the compromised mask
			# (Situation might have changed during delay)
			if is_instance_valid(npc) and npc.mask and (npc.mask.mask_data.id == excluded_id or npc.mask.mask_data.id == 0):
				npc.mask.put_new_mask(class_masks[npc.npc_class])
				print("Replaced mask on NPC: ", npc.name)
				
	player.mask_expired = true

func get_random_mask(excluded_id: int) -> MaskData:
	if available_masks.is_empty():
		return null
		
	var pool = []
	for m in available_masks:
		if m.id != excluded_id:
			pool.append(m)
			
	if pool.is_empty():
		return available_masks[0] # Fallback
		
	return pool.pick_random()


func change_level(scene: PackedScene, spawn_name: String):
	var new_level = scene.instantiate()
	var spawn = new_level.get_node(spawn_name)
	
	current_scene_node.get_child(0).queue_free()
	current_scene_node.add_child(new_level)
	
	player.global_position = spawn.global_position
