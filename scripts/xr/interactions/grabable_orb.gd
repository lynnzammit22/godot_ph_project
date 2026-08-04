extends RigidBody3D

@export var hover_height: float = 0.3
@export var hover_speed: float = 1.8
var hover_tween: Tween

var transformation_started: bool = false
var tracked_hand: Node3D = null

@export var palm_offset: Vector3 = Vector3(0, 0.05, 0)
@export var snap_distance: float = 0.4

var mesh_node: MeshInstance3D 
var player_hands: Array[Node3D] = []

func _ready() -> void:
	mesh_node = $MeshInstance3D
	freeze = true
	freeze_mode = RigidBody3D.FREEZE_MODE_STATIC
	top_level = true 
	scale = Vector3.ONE
	find_real_tracked_hands()

func activate_orb() -> void:
	transformation_started = false
	tracked_hand = null
	find_real_tracked_hands()
	start_hover_animation()

func start_hover_animation() -> void:
	if not mesh_node: return
	if hover_tween and hover_tween.is_valid():
		hover_tween.kill()
		
	hover_tween = create_tween().set_loops()
	hover_tween.tween_property(mesh_node, "position:y", 0.0 + (hover_height / 2), hover_speed).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	hover_tween.tween_property(mesh_node, "position:y", 0.0, hover_speed).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)
	var _unused = hover_tween.custom_step(0.0)
	

func find_real_tracked_hands() -> void:
	player_hands.clear()

	var all_nodes = get_tree().root.find_children("*", "Node3D", true, false)

	for node in all_nodes:
		if _is_paula_or_mocap_branch(node):
			continue

		var lname = node.name.to_lower()

		if "hand tracking" in lname or "hand" in lname or "controller" in lname or "humanoid" in lname or "skeleton" in lname:
			player_hands.append(node)

	print("ORB SYSTEM: Found possible player hands/controllers: ", player_hands.size())

func _is_paula_or_mocap_branch(node: Node) -> bool:
	var current := node

	while current != null:
		var lname := current.name.to_lower()

		if "templespirit" in lname:
			return true

		if "temple_spirit" in lname:
			return true

		current = current.get_parent()

	return false
	
func _process(_delta: float) -> void:
	if not visible: return 

	if not transformation_started:
		for hand in player_hands:
			if is_instance_valid(hand):
				var distance = global_position.distance_to(hand.global_position)
				if distance <= snap_distance:
					tracked_hand = hand
					start_attachment()
					break
	elif transformation_started and tracked_hand != null:
		global_position = tracked_hand.global_position + palm_offset

func start_attachment() -> void:
	transformation_started = true
	if hover_tween and hover_tween.is_valid():
		hover_tween.kill() 
	if mesh_node:
		mesh_node.position = Vector3.ZERO
	freeze = true 
	start_shrink_sequence()

func start_shrink_sequence() -> void:
	var shrink_tween = create_tween()
	# Only shrink the orb mesh visual, leaving the parent intact for handoff calculations
	shrink_tween.tween_property(mesh_node, "scale", Vector3.ZERO, 3.0).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)
	shrink_tween.finished.connect(_on_shrink_completed)

func _on_shrink_completed() -> void:
	print("ORB SYSTEM: Orb visual shrunk. Finding MyExperience node...")
	
	# 1. First, check global search groups
	var target_node = get_tree().get_first_node_in_group("experience_manager")
	if not target_node:
		target_node = get_tree().get_first_node_in_group("main_game")
		
	# 2. Fallback: Drill down through your specific hierarchy structure (Main -> Game -> MyExperience)
	if not target_node:
		var root_scene = get_tree().current_scene # This is 'Main'
		if root_scene:
			var game_branch = root_scene.get_node_or_null("Game")
			if game_branch:
				target_node = game_branch.get_node_or_null("MyExperience")
	
	# 3. Last resort wide search
	if not target_node:
		target_node = get_tree().root.find_child("MyExperience", true, false)
		
	# Execute hand-off directly to the node holding the cactus slot
	if is_instance_valid(target_node) and target_node.has_method("spawn_new_character"):
		print("ORB SYSTEM: Success! Found target manager node: ", target_node.name)
		target_node.spawn_new_character(global_position, tracked_hand)
	else:
		print("ERROR [ORB SYSTEM]: Could not locate the active 'MyExperience' node in the scene tree!")
	
	visible = false
	set_process(false)
	set_physics_process(false)
	
