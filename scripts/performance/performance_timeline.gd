extends Node

@export var room_fade_path: NodePath = ^"../Room"
@export var game_path: NodePath = ^".."
@export var fade_rect_path: NodePath = ^"../CanvasLayer/ColorRect"
@export var temple_spirit_path: NodePath = ^"../TempleSpirit_PaulaMocap"
@export var crafting_props_path: NodePath = ^"../TempleSpirit_CraftingProps"
@export var bird_controller_path: NodePath = ^"../Bird_Model"

@export var performance_audio_path: NodePath = ^"../PerformanceAudio"

@export var use_debug_start_offset: bool = false
@export var debug_start_offset_seconds: float = 0.0

@onready var room_fade: Node3D = get_node_or_null(room_fade_path)
@onready var temple_spirit: Node3D = get_node_or_null(temple_spirit_path)
@onready var crafting_props: Node3D = get_node_or_null(crafting_props_path)
@onready var bird_controller: Node3D = get_node_or_null(bird_controller_path)
@onready var performance_audio: AudioStreamPlayer = get_node_or_null(performance_audio_path)
@onready var game_node: Node = get_node_or_null(game_path)
@onready var fade_rect: ColorRect = get_node_or_null(fade_rect_path)

var _run_id: int = 0


func start_timeline(offset_seconds: float = 0.0) -> void:
	_run_id += 1
	var run_id := _run_id

	var show_offset: float = offset_seconds

	if use_debug_start_offset:
		show_offset = debug_start_offset_seconds

	print("PerformanceTimeline: starting show at offset ", show_offset)
	_start_room_fade(show_offset)
	
	# 00:00–01:04 Audience briefing.
	_schedule_or_start_cue(0.0, 64.0, "_cue_announcement", show_offset, run_id)

	# 01:04–06:48 Temple Spirit main block.
	# This calls Paula's existing start_spirit_performance().
	# Paula handles crafting -> transition -> Spirit song internally.
	_schedule_or_start_cue(64.0, 344.0, "_cue_temple_spirit_main_block", show_offset, run_id)

	# Audio cues inside the Temple Spirit main block.
	_schedule_or_start_cue(64.0, 340.0, "_cue_crafting_and_spirit_song_audio", show_offset, run_id)

	# 06:48 Solar wheel animation and poem start together.
	_schedule_or_start_cue(408.0, 55.0, "_cue_solar_wheel", show_offset, run_id)
	_schedule_or_start_cue(408.0, 55.0, "_cue_solar_wheel_poem", show_offset, run_id)

	# 07:45 Bird overhead sound + Spirit looking up.
	# Starts 2 seconds after the solar wheel poem ends.
	_schedule_or_start_cue(465.0, 31.0, "_cue_bird_overhead", show_offset, run_id)

	# 08:18 Opuntia handoff.
	_schedule_or_start_cue(498.0, 29.0, "_cue_opuntia_handoff", show_offset, run_id)

	# 08:47 Orb hover / player reach moment.
	_schedule_or_start_cue(527.0, 12.0, "_cue_orb_hover", show_offset, run_id)

	# 08:59 Orb to cactus placeholder.
	_schedule_or_start_cue(539.0, 6.0, "_cue_orb_to_cactus", show_offset, run_id)

	# From here, the show waits for the orb interaction.
	# The cactus/character sequence starts when the orb is grabbed.
	# When that sequence finishes, it calls continue_after_cactus_dance().

func continue_after_cactus_dance() -> void:
	_run_id += 1
	var run_id := _run_id

	print("PerformanceTimeline: continuing after interactive cactus dance.")

	# Re-cache in case references were not ready or changed.
	if temple_spirit == null:
		temple_spirit = get_node_or_null(temple_spirit_path)

	if bird_controller == null:
		bird_controller = get_node_or_null(bird_controller_path)

	if performance_audio == null:
		performance_audio = get_node_or_null(performance_audio_path)

	# Migrant bird song starts immediately after cactus dance finishes.
	_cue_migrant_bird_song(0.0, run_id)

	# TEMP: using the existing bird overhead cue to start bird animation.
	# Later this can become a separate migrant bird animation cue.
	_cue_bird_overhead(0.0, run_id)

	# Spirit catches bird about 197 seconds into the migrant bird section.
	_schedule_cue(40.0, "_temple_spirit_catching_bird", 0.0, run_id)

	# Bird falling starts about 199 seconds into the migrant bird section.
	_schedule_cue(42.5, "_cue_falling_bird", 0.0, run_id)
	
	_schedule_cue(74.5, "_cue_bird_overhead", 0.0, run_id)
	
	# Final fade out after the last bird section.
	_schedule_cue(126.0, "_cue_final_fade_out", 0.0, run_id)
	
func _start_room_fade(show_offset: float) -> void:
	if room_fade and room_fade.has_method("start_fade"):
		room_fade.start_fade(show_offset)
	else:
		push_warning("PerformanceTimeline: Room fade node missing start_fade().")

func start_fade_out() -> void:
	if fade_rect == null:
		fade_rect = get_node_or_null(fade_rect_path)

	if game_node == null:
		game_node = get_node_or_null(game_path)

	if fade_rect == null:
		push_warning("PerformanceTimeline: Fade ColorRect not found.")
		return

	fade_rect.visible = true
	fade_rect.modulate.a = 0.0

	var tween := create_tween()
	tween.tween_property(fade_rect, "modulate:a", 1.0, 1.5)
	tween.tween_callback(_on_final_fade_finished)
	

func _on_final_fade_finished() -> void:
	print("PerformanceTimeline: final fade complete. Stopping game.")

	if game_node == null:
		game_node = get_node_or_null(game_path)

	if game_node and game_node.has_method("stop_game"):
		game_node.stop_game()
	elif game_node and game_node.has_method("stop_experience"):
		game_node.stop_experience()
	else:
		push_warning("PerformanceTimeline: Game node missing stop_game() or stop_experience().")

func stop_timeline() -> void:
	_run_id += 1

	print("PerformanceTimeline: stopping show.")

	if room_fade and room_fade.has_method("reset_fade"):
		room_fade.reset_fade()
	
	if performance_audio and performance_audio.has_method("stop_all_audio"):
		performance_audio.stop_all_audio()

	if temple_spirit and temple_spirit.has_method("stop_avatar_clip"):
		temple_spirit.stop_avatar_clip()

	if temple_spirit and temple_spirit.has_method("stop_crafting_cue"):
		temple_spirit.stop_crafting_cue()
	
	if bird_controller and bird_controller.has_method("stop_bird"):
		bird_controller.stop_bird()


func _schedule_or_start_cue(
	cue_start_seconds: float,
	cue_duration_seconds: float,
	method_name: String,
	show_offset_seconds: float,
	run_id: int
) -> void:
	if show_offset_seconds >= cue_start_seconds and show_offset_seconds < cue_start_seconds + cue_duration_seconds:
		var local_offset: float = show_offset_seconds - cue_start_seconds
		call(method_name, local_offset, run_id)
		return

	if show_offset_seconds < cue_start_seconds:
		var delay_seconds: float = cue_start_seconds - show_offset_seconds
		_schedule_cue(delay_seconds, method_name, 0.0, run_id)


func _schedule_cue(delay_seconds: float, method_name: String, local_offset: float, run_id: int) -> void:
	await get_tree().create_timer(delay_seconds).timeout

	if run_id != _run_id:
		return

	call(method_name, local_offset, run_id)


# ------------------------------------------------------------
# CUES
# ------------------------------------------------------------

func _cue_announcement(local_offset: float, _unused_run_id: int) -> void:
	print("Cue: Announcement at local offset ", local_offset)
	_play_audio("announcement", local_offset)


func _cue_temple_spirit_main_block(local_offset: float, _unused_run_id: int) -> void:
	print("Cue: Temple Spirit main block at local offset ", local_offset)
	
	if temple_spirit:
		temple_spirit.visible = true
		
	if crafting_props:
		crafting_props.visible = true

	if temple_spirit and temple_spirit.has_method("start_spirit_performance"):
		temple_spirit.start_spirit_performance(local_offset)
	else:
		push_warning("PerformanceTimeline: TempleSpirit missing start_spirit_performance().")


func _cue_crafting_and_spirit_song_audio(local_offset: float, _unused_run_id: int) -> void:
	print("Cue: Combined crafting and spirit song audio at local offset ", local_offset)
	_play_audio("crafting_and_spirit_song", local_offset)


func _cue_solar_wheel(local_offset: float, _unused_run_id: int) -> void:
	print("Cue: Solar wheel at local offset ", local_offset)

	if temple_spirit and temple_spirit.has_method("start_solar_wheel_cue"):
		temple_spirit.start_solar_wheel_cue(local_offset)
	else:
		push_warning("PerformanceTimeline: TempleSpirit missing start_solar_wheel_cue().")


func _cue_solar_wheel_poem(local_offset: float, _unused_run_id: int) -> void:
	print("Cue: Solar wheel poem at local offset ", local_offset)
	_play_audio("solar_wheel_poem", local_offset)


func _cue_bird_overhead(local_offset: float, _unused_run_id: int) -> void:
	print("Cue: Bird overhead at local offset ", local_offset)

	if temple_spirit and temple_spirit.has_method("start_looking_up_to_bird_cue"):
		temple_spirit.start_looking_up_to_bird_cue(local_offset)
	else:
		push_warning("PerformanceTimeline: TempleSpirit missing start_looking_up_to_bird_cue().")

	if bird_controller and bird_controller.has_method("start_bird_fly_circle"):
		bird_controller.start_bird_fly_circle(local_offset)
	else:
		push_warning("PerformanceTimeline: Bird controller missing start_bird_fly_circle().")
		
	_play_audio("bird_overhead", local_offset)

	# Future bird animation note:
	# Start bird_fly_circle here alongside 18052026_lookinguptobirdtake001_0_1841.


func _cue_opuntia_handoff(local_offset: float, _unused_run_id: int) -> void:
	print("Cue: Opuntia handoff at local offset ", local_offset)

	if temple_spirit and temple_spirit.has_method("start_opuntia_handoff_cue"):
		temple_spirit.start_opuntia_handoff_cue(local_offset)
	else:
		push_warning("PerformanceTimeline: TempleSpirit missing start_opuntia_handoff_cue().")


func _cue_orb_hover(local_offset: float, _unused_run_id: int) -> void:
	print("Cue: Orb hover / player reach at local offset ", local_offset)
	# Do not release the orb here.
	# The hand-open animation event should call release_orb_to_player().


func _cue_orb_to_cactus(local_offset: float, _unused_run_id: int) -> void:
	print("Cue: Orb to cactus placeholder at local offset ", local_offset)
	# Later: call orb dissolve / cactus appear here.


func _cue_cactus_dance(local_offset: float, _unused_run_id: int) -> void:
	print("Cue: Cactus dance at local offset ", local_offset)
	_play_audio("cactus_ambience", local_offset)
	# Later: call cactus animation start here.

func _cue_final_fade_out(local_offset: float, _unused_run_id: int) -> void:
	print("Cue: Final fade out at local offset ", local_offset)
	start_fade_out()
	
func _cue_migrant_bird_song(local_offset: float, _unused_run_id: int) -> void:
	print("Cue: Migrant bird song at local offset ", local_offset)
	_play_audio("migrant_bird", local_offset)
	

	# Future bird timing note:
	# 1. bird_fly_circle should play first.
	# 2. bird_joined_fall_takeoff plays after the fly cycle.
	# 3. 15032026_take003_TempleSpirit_9324_11831.001
	#    should start about 150 frames earlier than bird_joined_fall_takeoff.
func _temple_spirit_catching_bird(local_offset: float, _unused_run_id: int) -> void:
	print("Cue: Spirit catching bird ", local_offset)

	if temple_spirit and temple_spirit.has_method("catching_bird"):
		temple_spirit.catching_bird(local_offset)
	else:
		push_warning("PerformanceTimeline: TempleSpirit missing catching_bird().")
	
func _cue_falling_bird(local_offset: float, _unused_run_id: int) -> void:
	print("Cue: Bird falling ", local_offset)

	if bird_controller and bird_controller.has_method("falling_bird"):
		bird_controller.falling_bird(local_offset)
	else:
		push_warning("PerformanceTimeline: Bird controller missing falling_bird().")
	
# ------------------------------------------------------------
# AUDIO HELPER
# ------------------------------------------------------------

func _play_audio(cue_name: String, local_offset: float = 0.0) -> void:
	if performance_audio and performance_audio.has_method("play_audio_cue"):
		performance_audio.play_audio_cue(cue_name, local_offset)
	else:
		push_warning("PerformanceTimeline: PerformanceAudio missing play_audio_cue().")
