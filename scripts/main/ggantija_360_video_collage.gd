extends Node3D

@onready var ending_music: AudioStreamPlayer = $EndingMusic
# ------------------------------------------------------------
# REFERENCES
# ------------------------------------------------------------

@export var game_path: NodePath = ^".."

@export var credits_path: NodePath = ^"EndingRig/Credits"
@export var ending_rig_path: NodePath = ^"EndingRig"

var _ending_rig: Node3D = null

# ------------------------------------------------------------
# 360 ENVIRONMENT
# ------------------------------------------------------------

@export var ending_environment: Environment

@export var autoplay_videos: bool = true


# ------------------------------------------------------------
# CREDITS POSITION
# ------------------------------------------------------------

# Distance in metres from the viewer.
@export var credits_distance: float = 5.0

# Positive = higher, negative = lower.
@export var credits_vertical_offset: float = 0.0


# ------------------------------------------------------------
# INTERNAL REFERENCES
# ------------------------------------------------------------

var _world_environment: WorldEnvironment = null
var _game: Node = null

var _credits: Node3D = null

var _tower_crane: Node3D = null
var _tower_crane2: Node3D = null

var _previous_environment: Environment = null

var _tower_crane_was_visible: bool = true
var _tower_crane2_was_visible: bool = true

var _room: Node3D = null
var _temple_spirit: Node3D = null
var _crafting_props: Node3D = null
var _bird: Node3D = null
var _omni_light: Light3D = null

var _room_was_visible := true
var _temple_spirit_was_visible := true
var _crafting_props_was_visible := true
var _bird_was_visible := true
var _omni_light_was_visible := true


func _ready() -> void:
	_cache_references()

	# Ending is hidden during the main performance.
	hide()

	process_mode = Node.PROCESS_MODE_DISABLED


func _cache_references() -> void:
	# Local nodes inside this collage scene.
	_credits = get_node_or_null(credits_path) as Node3D
	_ending_rig = get_node_or_null(ending_rig_path) as Node3D

	# First try the direct parent.
	_game = get_parent()

	# If this scene is being run/opened independently,
	# look for the real Game node instead.
	if _game == null or not _game.is_in_group("game"):
		_game = get_tree().get_first_node_in_group("game")

	if _game:
		_world_environment = _game.get_node_or_null(
			"WorldEnvironment"
		) as WorldEnvironment

		_tower_crane = _game.get_node_or_null(
			"TowerCrane"
		) as Node3D

		_tower_crane2 = _game.get_node_or_null(
			"TowerCrane2"
		) as Node3D

		_room = _game.get_node_or_null(
			"Room"
		) as Node3D

		_temple_spirit = _game.get_node_or_null(
			"TempleSpirit_PaulaMocap"
		) as Node3D

		_crafting_props = _game.get_node_or_null(
			"TempleSpirit_CraftingProps"
		) as Node3D

		_bird = _game.get_node_or_null(
			"Bird_Model"
		) as Node3D

		_omni_light = _game.get_node_or_null(
			"OmniLight3D"
		) as Light3D

	else:
		_world_environment = null
		_tower_crane = null
		_tower_crane2 = null
		_room = null
		_temple_spirit = null
		_crafting_props = null
		_bird = null
		_omni_light = null

func _hide_performance_world() -> void:
	if _room:
		_room_was_visible = _room.visible
		_room.hide()

	if _temple_spirit:
		_temple_spirit_was_visible = _temple_spirit.visible
		_temple_spirit.hide()

	if _crafting_props:
		_crafting_props_was_visible = _crafting_props.visible
		_crafting_props.hide()

	if _bird:
		_bird_was_visible = _bird.visible
		_bird.hide()

	if _omni_light:
		_omni_light_was_visible = _omni_light.visible
		_omni_light.hide()

func _restore_performance_world() -> void:
	if _room:
		_room.visible = _room_was_visible

	if _temple_spirit:
		_temple_spirit.visible = _temple_spirit_was_visible

	if _crafting_props:
		_crafting_props.visible = _crafting_props_was_visible

	if _bird:
		_bird.visible = _bird_was_visible

	if _omni_light:
		_omni_light.visible = _omni_light_was_visible
		
# ------------------------------------------------------------
# START ENDING
# ------------------------------------------------------------
func start_collage() -> void:
	print("Ggantija360: starting ending collage")

	_cache_references()

	_hide_performance_world()
	_hide_cranes()

	# Put the credits directly in front of the headset.
	_position_ending_rig_in_front_of_viewer()

	# Store current environment before replacing it.
	if _world_environment:
		if _world_environment.environment != ending_environment:
			_previous_environment = _world_environment.environment

		if ending_environment:
			_world_environment.environment = ending_environment
		else:
			push_warning("Ggantija360: ending_environment has not been assigned.")
	else:
		push_warning("Ggantija360: Game WorldEnvironment was not found.")

	# Switch XR from passthrough to opaque VR.
	if _game and _game.has_method("disable_passthrough_for_virtual_scene"):
		_game.call("disable_passthrough_for_virtual_scene")
	else:
		get_viewport().transparent_bg = false

	process_mode = Node.PROCESS_MODE_INHERIT
	show()
	
	if ending_music:
		ending_music.play()

# ------------------------------------------------------------
# STOP ENDING
# ------------------------------------------------------------

func stop_collage() -> void:
	print("Ggantija360: stopping ending collage")
	_set_video_panels(self, false)
	if ending_music:
		ending_music.stop()
	
	hide()
	process_mode = Node.PROCESS_MODE_DISABLED

	_restore_cranes()
	_restore_performance_world()
	
	# Restore previous environment.
	if _world_environment and _previous_environment:
		_world_environment.environment = _previous_environment
		_previous_environment = null

	# Return to passthrough.
	if _game and _game.has_method("enable_passthrough"):
		_game.call("enable_passthrough")
	else:
		get_viewport().transparent_bg = true


# ------------------------------------------------------------
# CREDITS
# ------------------------------------------------------------

func _position_ending_rig_in_front_of_viewer() -> void:
	print("POSITION DEBUG: function called")
	print("POSITION DEBUG: credits_distance = ", credits_distance)

	if _ending_rig == null:
		print("POSITION ERROR: EndingRig is NULL")
		return

	print("POSITION DEBUG: EndingRig found = ", _ending_rig.get_path())

	var xr_camera := _get_xr_camera()

	if xr_camera == null:
		print("POSITION ERROR: XRCamera3D is NULL")
		return

	print("POSITION DEBUG: Camera found = ", xr_camera.get_path())
	print("POSITION DEBUG: Camera position BEFORE = ", xr_camera.global_position)
	print("POSITION DEBUG: EndingRig BEFORE = ", _ending_rig.global_position)

	# OLD - follows where viewer is looking
	# OLD - follows where viewer is looking
	# var forward := -xr_camera.global_transform.basis.z

	# NEW - fixed front based on Game orientation
	var game_3d := _game as Node3D

	if game_3d == null:
		push_warning("Ggantija360: Game is not a Node3D.")
		return

	var forward: Vector3 = -game_3d.global_transform.basis.z
	forward.y = 0.0

	if forward.length_squared() < 0.001:
		forward = Vector3.FORWARD
	else:
		forward = forward.normalized()

	print("POSITION DEBUG: Forward = ", forward)

	_ending_rig.global_position = (
		xr_camera.global_position
		+ forward * credits_distance
		+ Vector3.UP * credits_vertical_offset
	)

	_ending_rig.look_at(
		xr_camera.global_position,
		Vector3.UP,
		true
	)

	print("POSITION DEBUG: EndingRig AFTER = ", _ending_rig.global_position)

	print(
		"POSITION DEBUG: Rig distance = ",
		xr_camera.global_position.distance_to(_ending_rig.global_position)
	)

	if _credits:
		print("POSITION DEBUG: Credits local = ", _credits.position)
		print("POSITION DEBUG: Credits global = ", _credits.global_position)
		print(
			"POSITION DEBUG: Credits actual distance = ",
			xr_camera.global_position.distance_to(_credits.global_position)
		)
	else:
		print("POSITION ERROR: Credits reference is NULL")


func _get_xr_camera() -> XRCamera3D:
	if _game == null:
		print("Ggantija360: Game reference is null.")
		return null

	if _game.has_method("get_local_xr_camera"):
		var camera := _game.call("get_local_xr_camera") as XRCamera3D

		if camera:
			print("Ggantija360: XR camera found: ", camera.get_path())
			return camera

	print("Ggantija360: local XR camera could not be found.")
	return null


# ------------------------------------------------------------
# CRANES
# ------------------------------------------------------------

func _hide_cranes() -> void:
	if _tower_crane:
		_tower_crane_was_visible = _tower_crane.visible
		_tower_crane.hide()

	if _tower_crane2:
		_tower_crane2_was_visible = _tower_crane2.visible
		_tower_crane2.hide()


func _restore_cranes() -> void:
	if _tower_crane:
		_tower_crane.visible = _tower_crane_was_visible

	if _tower_crane2:
		_tower_crane2.visible = _tower_crane2_was_visible


# ------------------------------------------------------------
# VIDEOS
# ------------------------------------------------------------

func start_videos() -> void:
	_set_video_panels(self, true)

func _set_video_panels(root: Node, should_play: bool) -> void:
	for child in root.get_children():

		if should_play and child.has_method("play_video"):
			child.call("play_video")

		elif not should_play and child.has_method("stop_video"):
			child.call("stop_video")

		_set_video_panels(child, should_play)
