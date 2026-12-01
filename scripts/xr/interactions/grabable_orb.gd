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
var original_mesh_scale: Vector3

func _ready() -> void:
	mesh_node = $MeshInstance3D
	
	# Remember the scale set in the scene.
	original_mesh_scale = mesh_node.scale
	
	freeze = true
	freeze_mode = RigidBody3D.FREEZE_MODE_STATIC
	top_level = true 
	
	find_real_tracked_hands()

func activate_orb() -> void:
	print("ORB SYSTEM: activating/resetting orb.")

	# Reset interaction state from any previous performance.
	transformation_started = false
	tracked_hand = null

	# Restore the orb itself.
	visible = true
	set_process(true)
	set_physics_process(true)

	freeze = true

	# Restore the visual after a previous shrink.
	if mesh_node:
		mesh_node.scale = original_mesh_scale
		mesh_node.position = Vector3.ZERO

	# Stop any old hover animation before creating a new one.
	if hover_tween and hover_tween.is_valid():
		hover_tween.kill()

	find_real_tracked_hands()

	_start_cactus_fallback_timer()

	start_hover_animation()

func _start_cactus_fallback_timer() -> void:
	var target_node := _find_experience_manager()

	if not is_instance_valid(target_node):
		push_warning(
			"ORB SYSTEM: Could not find MyExperience to start cactus fallback timer."
		)
		return

	if not target_node.has_method("start_cactus_fallback_timer"):
		push_warning(
			"ORB SYSTEM: MyExperience does not have start_cactus_fallback_timer()."
		)
		return

	print(
		"ORB SYSTEM: Orb activated. Starting cactus fallback timer."
	)

	target_node.call(
		"start_cactus_fallback_timer",
		player_hands,
		self
	)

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

	# The participant successfully reached/grabbed the orb,
	# so the automatic fallback is no longer needed.
	var target_node := _find_experience_manager()

	if is_instance_valid(target_node) \
	and target_node.has_method("cancel_cactus_fallback_timer"):
		target_node.call("cancel_cactus_fallback_timer")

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
	
func shrink_for_fallback() -> void:
	if transformation_started:
		return

	transformation_started = true

	print("ORB SYSTEM: fallback triggered - shrinking orb automatically.")

	if hover_tween and hover_tween.is_valid():
		hover_tween.kill()

	if mesh_node == null:
		visible = false
		set_process(false)
		set_physics_process(false)
		return

	var shrink_tween := create_tween()

	shrink_tween.tween_property(
		mesh_node,
		"scale",
		Vector3.ZERO,
		3.0
	).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)

	shrink_tween.finished.connect(_on_fallback_shrink_completed)

func _on_fallback_shrink_completed() -> void:
	print("ORB SYSTEM: fallback shrink completed.")

	visible = false
	set_process(false)
	set_physics_process(false)
	
func _find_experience_manager() -> Node:
	var target_node := get_tree().get_first_node_in_group(
		"experience_manager"
	)

	if not target_node:
		target_node = get_tree().get_first_node_in_group(
			"main_game"
		)

	if not target_node:
		var root_scene := get_tree().current_scene

		if root_scene:
			var game_branch := root_scene.get_node_or_null("Game")

			if game_branch:
				target_node = game_branch.get_node_or_null(
					"MyExperience"
				)

	if not target_node:
		target_node = get_tree().root.find_child(
			"MyExperience",
			true,
			false
		)

	return target_node

func _on_shrink_completed() -> void:
	print("ORB SYSTEM: Orb visual shrunk. Finding MyExperience node...")

	var target_node := _find_experience_manager()

	if is_instance_valid(target_node) \
	and target_node.has_method("spawn_new_character"):

		print(
			"ORB SYSTEM: Success! Found target manager node: ",
			target_node.name
		)

		target_node.spawn_new_character(
			global_position,
			tracked_hand
		)

	else:
		print(
			"ERROR [ORB SYSTEM]: Could not locate the active MyExperience node!"
		)

	visible = false
	set_process(false)
	set_physics_process(false)
	
