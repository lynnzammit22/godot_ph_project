extends XROrigin3D

@onready var xr_camera: XRCamera3D = $XRCamera3D
@onready var left_hand: XRController3D = $LeftHandController
@onready var right_hand: XRController3D = $RightHandController
@onready var player_body: Node3D = $PlayerBody
@onready var avatar_mesh: MeshInstance3D = $PlayerBody/MeshInstance3D
@onready var body_collision: CollisionShape3D = $PlayerBody/CollisionShape3D
@onready var name_label: Label3D = $PlayerBody/NameLabel
@export var seated_height_offset := 0.0


func _enter_tree():
	var peer_id := str(name).to_int()

	if peer_id > 0:
		set_multiplayer_authority(peer_id, true)
		print("Player ", name, " authority set to peer ", peer_id)

func set_display_name(display_name: String):
	if name_label == null:
		return

	name_label.text = display_name

func _ready():
	print("PLAYER READY")
	print("Node name: ", name)
	print("My peer ID: ", multiplayer.get_unique_id())
	print("Authority: ", get_multiplayer_authority())
	print("Is multiplayer authority: ", is_multiplayer_authority())
	
	if is_multiplayer_authority():
		_setup_local_player()
	else:
		_setup_remote_player()


func _setup_local_player():
	current = true
	xr_camera.current = true
	
	_set_player_collision_enabled(true)
	
	if name_label:
		name_label.hide()
	
	# Local player needs collision.
	if body_collision:
		body_collision.disabled = false

	if left_hand:
		left_hand.show()

	if right_hand:
		right_hand.show()

	# Hide own body so the VR player does not see the cylinder around them.
	if avatar_mesh:
		avatar_mesh.hide()

	player_body.set_process(false)
	player_body.set_physics_process(false)

	await get_tree().process_frame
	await get_tree().process_frame

	player_body.set_process(true)
	player_body.set_physics_process(true)

	set_process(true)

	print("LOCAL XR PLAYER READY on peer: ", multiplayer.get_unique_id())
	print("XRPlayer global position: ", global_position)


func _setup_remote_player():
	current = false
	xr_camera.current = false
	
	_set_player_collision_enabled(false)
	
	if name_label:
		name_label.show()
	
	# Remote players should be visual only, not physical obstacles.
	if body_collision:
		body_collision.disabled = true

	if avatar_mesh:
		avatar_mesh.show()

	if left_hand:
		left_hand.hide()
		_disable_children_processing(left_hand)

	if right_hand:
		right_hand.hide()
		_disable_children_processing(right_hand)

	player_body.set_process(false)
	player_body.set_physics_process(false)

	set_process(false)

	print("REMOTE XR PLAYER READY for peer: ", name)


func _disable_children_processing(node: Node):
	node.process_mode = Node.PROCESS_MODE_DISABLED

	for child in node.get_children():
		_disable_children_processing(child)

func _set_player_collision_enabled(enabled: bool):
	if player_body == null:
		return

	var collision_shapes := player_body.find_children("*", "CollisionShape3D", true, false)

	for shape in collision_shapes:
		shape.disabled = not enabled

	if player_body is CollisionObject3D:
		if enabled:
			player_body.collision_layer = 2
			player_body.collision_mask = 1
		else:
			player_body.collision_layer = 0
			player_body.collision_mask = 0

func _process(_delta):
	if not is_multiplayer_authority():
		return

	_update_body_from_headset()

	var game = get_tree().get_first_node_in_group("game")

	if game and game.has_method("send_local_body_update"):
		game.send_local_body_update(
			player_body.global_position,
			player_body.global_rotation
		)


func _update_body_from_headset():
	var camera_pos := xr_camera.position

	player_body.position.x = camera_pos.x
	player_body.position.z = camera_pos.z

	# Keep body feet/root at player origin height
	player_body.position.y = 0.0

	player_body.global_rotation.y = xr_camera.global_rotation.y

func restore_xr_view() -> void:
	current = true
	show()
	process_mode = Node.PROCESS_MODE_INHERIT

	if xr_camera:
		xr_camera.current = false
		await get_tree().process_frame
		xr_camera.current = true
		xr_camera.process_mode = Node.PROCESS_MODE_INHERIT

	if player_body:
		player_body.set_process(true)
		player_body.set_physics_process(true)

	_set_player_collision_enabled(true)

	if left_hand:
		left_hand.show()

	if right_hand:
		right_hand.show()

	if avatar_mesh:
		avatar_mesh.hide()

	if name_label:
		name_label.hide()

	set_process(true)
	set_physics_process(true)

	print("Local XR view restored.")

func set_remote_body_transform(body_position: Vector3, body_rotation: Vector3):
	if is_multiplayer_authority():
		return

	player_body.global_position = body_position
	player_body.global_rotation = body_rotation
