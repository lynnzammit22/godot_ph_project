extends Node3D

# --- EXPERIENCE STATE ---
var is_experience_running := false


# --- SCENE REFERENCES ---
@export var lyric_label_path: NodePath
@export var temple_spirit_path: NodePath = ^"../TempleSpirit_PaulaMocap"
@export var character_audio_path: NodePath = ^"../TempleSpirit_PaulaMocap/CharacterGlowSound"
@export var spawn_parent_path: NodePath = ^".."
@export var performance_timeline_path: NodePath = ^"../PerformanceTimelineController"

@export var control_temple_spirit_from_experience: bool = false
@export var control_character_audio_from_experience: bool = false
@export var allow_legacy_animation_tree_switch: bool = false


# --- TRANSFORMATION / CACTUS CHARACTER SYSTEM ---
@export var new_character_scene: PackedScene
@export var character_scale_multiplier: float = 0.1

# Length of the cactus/character scene.
# 351.043 seconds = 3 mins 15 seconds
@export var cactus_character_duration_seconds: float = 231.0
@export var cactus_character_fade_out_seconds: float = 1.0

# How long the participant has to grab the orb before
# the cactus automatically continues.
@export var cactus_orb_timeout_seconds: float = 25.0

# Used only if no tracked/visible hand is available.
@export var cactus_fallback_distance: float = 0.7
@export var cactus_fallback_vertical_offset: float = -0.25


# --- INTERNALS ---
var t := 0.0
var current_lyric_index := 0
var state_7_requested := false

var temple_spirit: Node = null
var character_audio: Node = null
var lyric_label: Label3D = null
var spawn_parent: Node = null
var performance_timeline: Node = null

var current_growing_character: Node3D = null
var hand_to_follow: Node3D = null
var palm_offset_height: Vector3 = Vector3(0, 0.05, 0)

var cactus_character_run_id: int = 0
var cactus_sequence_started: bool = false
var cactus_fallback_run_id: int = 0

var cactus_fallback_hands: Array[Node3D] = []
var cactus_fallback_orb: Node = null
# --- LYRIC SYSTEM ---
var lyrics = [
	{ "time": 0.0, "text": "Mystery shapes me," },
	{ "time": 4.0, "text": "From the first dark breath of stone." },
	{ "time": 8.0, "text": "Once you called me Giant’s Tower," },
	{ "time": 12.0, "text": "Now you pass without looking." },
	{ "time": 17.0, "text": "" },
	{ "time": 20.0, "text": "Now I am fenced from your touching —" },
	{ "time": 25.0, "text": "Can you still feel me move?" },
	{ "time": 29.0, "text": "Do these old stones still speak," },
	{ "time": 33.0, "text": "Or do you only see ruins?" },
	{ "time": 38.0, "text": "" },
	{ "time": 42.0, "text": "Why have you stopped telling stories of me?" },
	{ "time": 47.0, "text": "Once you dreamed I was built by a giantess." },
	{ "time": 52.0, "text": "Once my stones were alive in your telling," },
	{ "time": 57.0, "text": "Now you name me 'heritage.'" },
	{ "time": 63.0, "text": "You measured me, mapped me, claimed me —" },
	{ "time": 68.0, "text": "And forgot I am still alive." },
	{ "time": 73.0, "text": "Għadni Ħajja. (Still alive)" },
	{ "time": 77.0, "text": "Għadni Ħajja. (Still alive)" }
]


func _ready() -> void:
	print("ExperienceController is initializing.")

	add_to_group("experience_manager")
	add_to_group("main_game")

	_cache_references()
	_clear_lyrics()


func _cache_references() -> void:
	lyric_label = get_node_or_null(lyric_label_path) as Label3D
	temple_spirit = get_node_or_null(temple_spirit_path)
	character_audio = get_node_or_null(character_audio_path)
	spawn_parent = get_node_or_null(spawn_parent_path)
	performance_timeline = get_node_or_null(performance_timeline_path)

	
	if lyric_label == null:
		push_warning("Lyric Label Path is not assigned or Label3D was not found.")

	if temple_spirit == null:
		push_warning("Temple Spirit node was not found. Check temple_spirit_path.")

	if character_audio == null:
		push_warning("CharacterGlowSound was not found. Check character_audio_path.")

	if spawn_parent == null:
		push_warning("Spawn parent was not found. New characters will spawn under current scene/root.")

	if performance_timeline == null:
		push_warning("PerformanceTimelineController was not found. Check performance_timeline_path.")


func start_experience(offset_seconds: float) -> void:
	print("ExperienceController: starting experience at offset ", offset_seconds)

	_cache_references()

	t = max(offset_seconds, 0.0)
	current_lyric_index = 0
	state_7_requested = false

	cactus_sequence_started = false

	# Invalidates any old fallback timer.
	cactus_fallback_run_id += 1

	cactus_fallback_hands.clear()

	is_experience_running = true

	_clear_lyrics()
	_update_lyrics()

	if control_character_audio_from_experience:
		_start_character_audio(t)

	if control_temple_spirit_from_experience:
		_start_temple_spirit(t)


func stop_experience() -> void:
	print("ExperienceController: stopping experience.")

	is_experience_running = false
	t = 0.0
	current_lyric_index = 0
	state_7_requested = false
	
	cactus_sequence_started = false
	cactus_fallback_run_id += 1

	cactus_fallback_hands.clear()

	cactus_character_run_id += 1

	_stop_character_audio()
	_remove_current_growing_character()
	_clear_lyrics()


func _process(delta: float) -> void:
	_update_growing_character_position()

	if not is_experience_running:
		return

	t += delta

	_update_lyrics()

	if allow_legacy_animation_tree_switch:
		_request_spirit_state_7_if_needed()


func _clear_lyrics() -> void:
	if lyric_label:
		lyric_label.text = ""


func _update_lyrics() -> void:
	if lyric_label == null:
		return

	while current_lyric_index < lyrics.size():
		var entry = lyrics[current_lyric_index]
		var lyric_time := float(entry["time"])

		if t < lyric_time:
			break

		lyric_label.text = str(entry["text"])
		current_lyric_index += 1


func _start_character_audio(offset_seconds: float) -> void:
	if character_audio == null:
		return

	if character_audio is AudioStreamPlayer:
		character_audio.stop()
		character_audio.volume_db = 0.0
		character_audio.play(offset_seconds)
	elif character_audio is AudioStreamPlayer3D:
		character_audio.stop()
		character_audio.volume_db = 0.0
		character_audio.play(offset_seconds)
	elif character_audio.has_method("play"):
		character_audio.call("play")


func _stop_character_audio() -> void:
	if character_audio == null:
		return

	if character_audio is AudioStreamPlayer:
		character_audio.stop()
	elif character_audio is AudioStreamPlayer3D:
		character_audio.stop()
	elif character_audio.has_method("stop"):
		character_audio.call("stop")


func _start_temple_spirit(offset_seconds: float) -> void:
	if temple_spirit and temple_spirit.has_method("start_spirit_performance"):
		print("ExperienceController: starting TempleSpirit performance.")
		temple_spirit.start_spirit_performance(offset_seconds)
	else:
		push_warning("TempleSpirit_PaulaMocap node missing or has no start_spirit_performance() method.")


func _request_spirit_state_7_if_needed() -> void:
	if state_7_requested:
		return

	if t < 42.0:
		return

	var animation_tree := _get_spirit_animation_tree()

	if animation_tree == null:
		return

	var current_state := str(animation_tree.get("parameters/Transition/transition_request"))

	if current_state == "state_7":
		state_7_requested = true
		return

	if current_state == "state_0" or current_state == "":
		print("ExperienceController: switching TempleSpirit AnimationTree to state_7.")
		animation_tree.set("parameters/Transition/transition_request", "state_7")
		state_7_requested = true


func _get_spirit_animation_tree() -> AnimationTree:
	if temple_spirit == null:
		return null

	var tree = temple_spirit.get("animation_tree") as AnimationTree

	if tree:
		return tree

	return temple_spirit.find_child("AnimationTree", true, false) as AnimationTree


func _update_growing_character_position() -> void:
	if not is_instance_valid(current_growing_character):
		return

	if not is_instance_valid(hand_to_follow):
		return

	current_growing_character.global_position = hand_to_follow.global_position + palm_offset_height

	for child in current_growing_character.get_children():
		if child is Node3D:
			child.position = Vector3.ZERO

func start_cactus_fallback_timer(
	hands: Array[Node3D] = [],
	orb: Node = null
) -> void:
	if cactus_sequence_started:
		return

	cactus_fallback_hands.clear()
	cactus_fallback_orb = orb

	for hand in hands:
		if is_instance_valid(hand):
			cactus_fallback_hands.append(hand)

	cactus_fallback_run_id += 1
	var this_fallback_id := cactus_fallback_run_id

	print(
		"ExperienceController: cactus fallback timer started. Timeout = ",
		cactus_orb_timeout_seconds,
		" seconds. Hand candidates = ",
		cactus_fallback_hands.size()
	)

	_wait_for_cactus_fallback(
		cactus_orb_timeout_seconds,
		this_fallback_id
	)

func cancel_cactus_fallback_timer() -> void:
	if cactus_sequence_started:
		return

	cactus_fallback_run_id += 1

	print(
		"ExperienceController: cactus fallback timer cancelled - orb was grabbed."
	)

func _wait_for_cactus_fallback(
	delay_seconds: float,
	this_fallback_id: int
) -> void:
	await get_tree().create_timer(delay_seconds).timeout

	# Another timer or normal cactus spawn superseded this one.
	if this_fallback_id != cactus_fallback_run_id:
		return

	if not is_experience_running:
		return

	# Participant already grabbed the orb normally.
	if cactus_sequence_started:
		return

	print(
		"CACTUS FALLBACK: orb was not grabbed within ",
		delay_seconds,
		" seconds."
	)

	_auto_start_cactus_fallback()
	
func _auto_start_cactus_fallback() -> void:
	if cactus_sequence_started:
		return
	
	# Automatically remove the missed orb.
	if is_instance_valid(cactus_fallback_orb):
		if cactus_fallback_orb.has_method("shrink_for_fallback"):
			cactus_fallback_orb.call("shrink_for_fallback")

	var available_hand := _get_available_fallback_hand()

	# Best fallback:
	# If we still have a visible tracked hand, use it exactly like
	# the normal interaction does.
	if available_hand:
		print(
			"CACTUS FALLBACK: tracked hand available - spawning on hand."
		)

		spawn_new_character(
			available_hand.global_position,
			available_hand
		)

		return

	# No usable hand, so place the cactus in front of the viewer.
	var xr_camera := _get_local_xr_camera()

	if xr_camera == null:
		push_warning(
			"CACTUS FALLBACK: no hand or XR camera found."
		)

		spawn_new_character(global_position, null)
		return

	var forward := -xr_camera.global_transform.basis.z
	forward.y = 0.0

	if forward.length_squared() < 0.001:
		forward = Vector3.FORWARD
	else:
		forward = forward.normalized()

	var fallback_position := (
		xr_camera.global_position
		+ forward * cactus_fallback_distance
		+ Vector3.UP * cactus_fallback_vertical_offset
	)

	print(
		"CACTUS FALLBACK: no tracked hand available - ",
		"spawning in front of viewer."
	)

	spawn_new_character(
		fallback_position,
		null
	)


func _get_available_fallback_hand() -> Node3D:
	var xr_camera := _get_local_xr_camera()

	for hand in cactus_fallback_hands:
		if not _is_fallback_hand_available(hand):
			continue

		var lname := hand.name.to_lower()

		# This is the actual tracked right-hand root in your XR rig.
		if lname == "right hand tracking":
			if xr_camera:
				var distance := xr_camera.global_position.distance_to(
					hand.global_position
				)

				print(
					"CACTUS FALLBACK: found right tracked hand: ",
					hand.get_path(),
					" | distance from camera = ",
					distance
				)

				# Sanity check so we don't use a bogus distant node.
				if distance <= 2.0:
					return hand

			else:
				return hand

	return null


func _is_fallback_hand_available(hand: Node3D) -> bool:
	if not is_instance_valid(hand):
		return false

	if not hand.is_inside_tree():
		return false

	# Your tracked hand objects should disappear when tracking is lost.
	if not hand.is_visible_in_tree():
		return false

	return true


func _get_local_xr_camera() -> XRCamera3D:
	# ExperienceController is currently a child of Game.
	var game_node := get_parent()

	# Reuse the runtime-camera lookup we already fixed in game.gd.
	if game_node and game_node.has_method("get_local_xr_camera"):
		var camera := game_node.call(
			"get_local_xr_camera"
		) as XRCamera3D

		if camera:
			return camera

	# Extra fallback.
	var current_camera := get_viewport().get_camera_3d()

	if current_camera is XRCamera3D:
		return current_camera as XRCamera3D

	return null

# --- THE ISOLATED ROOT SPAWNER ---
func spawn_new_character(_spawn_position: Vector3, verified_hand: Node3D) -> void:
	if cactus_sequence_started:
		print(
			"ExperienceController: cactus spawn ignored - sequence already started."
		)
		return

	if new_character_scene == null:
		push_warning("New Character Scene is not assigned on ExperienceController.")
		return

	print("ExperienceController: spawning new cactus character.")

	cactus_character_run_id += 1

	if is_instance_valid(current_growing_character):
		current_growing_character.queue_free()
		current_growing_character = null

	var new_char := new_character_scene.instantiate() as Node3D

	if new_char == null:
		push_warning("New Character Scene did not instantiate as Node3D.")
		return

	current_growing_character = new_char
	hand_to_follow = verified_hand

	var parent := spawn_parent

	if parent == null:
		parent = get_tree().current_scene

	if parent == null:
		parent = get_tree().root

	parent.add_child(current_growing_character)

	# The cactus now exists successfully.
	# Prevent the normal interaction or fallback from spawning another one.
	cactus_sequence_started = true

	# Cancel any pending fallback timer.
	cactus_fallback_run_id += 1

	if is_instance_valid(hand_to_follow):
		current_growing_character.global_position = hand_to_follow.global_position + palm_offset_height
	else:
		current_growing_character.global_position = _spawn_position
		
	
	print(
		"CACTUS DEBUG: cactus position = ",
		current_growing_character.global_position
	)

	if is_instance_valid(hand_to_follow):
		print(
			"CACTUS DEBUG: following hand = ",
			hand_to_follow.get_path()
		)
		print(
			"CACTUS DEBUG: hand position = ",
			hand_to_follow.global_position
		)

	current_growing_character.scale = Vector3.ZERO

	_zero_internal_rig_offsets(current_growing_character)
	_activate_internal_animation_tree(current_growing_character)

	var target_scale := Vector3.ONE * character_scale_multiplier

	var grow_tween := create_tween()
	grow_tween.tween_property(
		current_growing_character,
		"scale",
		target_scale,
		3.0
	).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)

	_start_cactus_character_sequence()

	print("ExperienceController: cactus spawn complete. Target scale: ", target_scale)


func _start_cactus_character_sequence() -> void:
	var this_run_id := cactus_character_run_id

	print("ExperienceController: cactus character sequence started.")

	# If the spawned cactus/character scene has its own script,
	# let it start its own audio and animation here.
	if current_growing_character and current_growing_character.has_method("start_sequence"):
		current_growing_character.start_sequence(0.0)
	else:
		print("ExperienceController: spawned cactus has no start_sequence(). Using timer only.")

	_finish_cactus_character_after_delay(cactus_character_duration_seconds, this_run_id)


func _finish_cactus_character_after_delay(
	delay_seconds: float,
	this_run_id: int
) -> void:
	await get_tree().create_timer(delay_seconds).timeout

	if this_run_id != cactus_character_run_id:
		return

	print(
		"ExperienceController: cactus sequence complete. ",
		"Waiting for other headsets."
	)

	if current_growing_character \
	and current_growing_character.has_method("start_waiting_loop"):
		current_growing_character.call("start_waiting_loop")
		
	var main_node := get_tree().current_scene

	if main_node \
	and main_node.has_method("report_local_cactus_ready"):
		main_node.call("report_local_cactus_ready")
	else:
		push_warning(
			"ExperienceController: could not report cactus readiness."
		)


func on_synced_third_act_start(offset_seconds: float = 0.0) -> void:
	print("ExperienceController: synced third act starting.")

	# Stop cactus sequence logic
	# if current_growing_character and current_growing_character.has_method("stop_sequence"):
	# 	current_growing_character.call("stop_sequence")

	# CLEAN UP CACTUS
	_fade_out_and_remove_current_growing_character()

	#  FADE IN / SHOW TOWER CRANES
	_activate_tower_cranes()

	# RESUME PERFORMANCE TIMELINE
	if is_instance_valid(performance_timeline) and performance_timeline.has_method("continue_after_cactus_dance"):
		print("ExperienceController: continuing performance timeline for third act.")
		performance_timeline.call(
			"continue_after_cactus_dance",
			offset_seconds
		)
	else:
		var timeline := get_node_or_null(performance_timeline_path)
		if is_instance_valid(timeline) and timeline.has_method("continue_after_cactus_dance"):
			timeline.call(
				"continue_after_cactus_dance",
				offset_seconds
			)

func _find_room_node() -> Node:
	var scene_root := get_tree().current_scene
	if scene_root:
		var room := scene_root.find_child("Room", true, false)
		if room:
			return room

	return get_node_or_null("../Room")


func _activate_tower_cranes() -> void:
	# Finds TowerCrane and TowerCrane2 wherever they are in the scene
	var root := get_tree().current_scene

	var cranes := [
		root.find_child("TowerCrane", true, false),
		root.find_child("TowerCrane2", true, false)
	]

	for crane in cranes:
		if is_instance_valid(crane):
			print("ExperienceController: activating crane -> ", crane.name)
			
			# If the crane node has a fade or show method, call it
			if crane.has_method("fade_in"):
				crane.call("fade_in")
			elif crane.has_method("start_fade_in"):
				crane.call("start_fade_in")
			else:
				# Direct visibility toggle
				crane.visible = true
			
func _fade_out_and_remove_current_growing_character() -> void:
	if not is_instance_valid(current_growing_character):
		return

	var character_to_remove := current_growing_character
	hand_to_follow = null

	if cactus_character_fade_out_seconds > 0.0:
		var fade_tween := create_tween()
		fade_tween.tween_property(
			character_to_remove,
			"scale",
			Vector3.ZERO,
			cactus_character_fade_out_seconds
		).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)

		await fade_tween.finished

	# The cactus is now scale 0, so stopping its animation
	# cannot expose the T-pose visually.
	if is_instance_valid(character_to_remove):
		if character_to_remove.has_method("stop_sequence"):
			character_to_remove.call("stop_sequence")

		character_to_remove.visible = false
		character_to_remove.queue_free()

	if current_growing_character == character_to_remove:
		current_growing_character = null


func _remove_current_growing_character() -> void:
	hand_to_follow = null

	if is_instance_valid(current_growing_character):
		current_growing_character.queue_free()

	current_growing_character = null


func _zero_internal_rig_offsets(root: Node) -> void:
	for child in root.get_children():
		if child is Node3D:
			child.position = Vector3.ZERO
			child.rotation = Vector3.ZERO

		_zero_internal_rig_offsets(child)


func _activate_internal_animation_tree(root: Node) -> void:
	var internal_tree := root.get_node_or_null("AnimationTree") as AnimationTree

	if internal_tree == null:
		internal_tree = root.find_child("AnimationTree", true, false) as AnimationTree

	if internal_tree:
		internal_tree.active = true
