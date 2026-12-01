extends Node

@export var room_fade_path: NodePath = ^"../Room"
@export var game_path: NodePath = ^".."
@export var temple_spirit_path: NodePath = ^"../TempleSpirit_PaulaMocap"
@export var crafting_props_path: NodePath = ^"../TempleSpirit_CraftingProps"
@export var bird_controller_path: NodePath = ^"../Bird_Model"
@export var performance_audio_path: NodePath = ^"../PerformanceAudio"


# ------------------------------------------------------------
# DEBUG
# ------------------------------------------------------------

@export var use_debug_start_offset: bool = false
@export var debug_start_offset_seconds: float = 100.0

# Skip the entire performance and test only the ending.
@export var debug_jump_to_ending: bool = false

# How long after starting before the 360 panorama appears.
@export var debug_360_delay: float = 3.0

@export var debug_jump_to_third_act: bool = false
# How long after starting before the credits appear.
@export var debug_credits_delay: float = 6.0

# ------------------------------------------------------------
# END DEBUG
# ------------------------------------------------------------

@onready var room_fade: Node3D = get_node_or_null(room_fade_path)
@onready var temple_spirit: Node3D = get_node_or_null(temple_spirit_path)
@onready var crafting_props: Node3D = get_node_or_null(crafting_props_path)
@onready var bird_controller: Node3D = get_node_or_null(bird_controller_path)
@onready var performance_audio: AudioStreamPlayer = get_node_or_null(performance_audio_path)
@onready var game_node: Node = get_node_or_null(game_path)


@export var credits_path: NodePath = ^"../Ggantija_360Video_Collage/EndingRig/Credits"
@onready var credits: Node3D = get_node_or_null(credits_path)

@export var panorama_360_path: NodePath = ^"../Ggantija_360Video_Collage"
@onready var panorama_360: Node3D = get_node_or_null(panorama_360_path)

@export var passthrough_mask_path: NodePath = ^"../XROrigin3D/XRCamera3D/PassthroughMask"
@onready var passthrough_mask: Node3D = get_node_or_null(passthrough_mask_path)

@export var tower_cranes_path: NodePath = ^"../TowerCranes"
@onready var tower_cranes: Node3D = get_node_or_null(tower_cranes_path)

@export var xr_fade_quad_path: NodePath = ^"../XROrigin3D/XRCamera3D/XRFadeQuad"
var xr_fade_quad: MeshInstance3D = null
var xr_fade_material: StandardMaterial3D = null

var _run_id: int = 0
var _timeline_anchor_ms: int = 0
var _timeline_anchor_offset: float = 0.0

func start_timeline(offset_seconds: float = 0.0) -> void:
	_set_cranes_visibility(false)
	
	_run_id += 1
	var run_id := _run_id

	if debug_jump_to_third_act:
		print(
			"PerformanceTimeline: DEBUG - jumping to third act."
		)

		continue_after_cactus_dance(0.0)
		return
	
	# DEBUG: skip the whole show and go straight to the ending.
	if debug_jump_to_ending:
		print("PerformanceTimeline: DEBUG - jumping directly to ending.")
		_start_debug_ending(run_id)
		return

	var show_offset: float = offset_seconds

	if use_debug_start_offset:
		show_offset = debug_start_offset_seconds
	
	_timeline_anchor_ms = Time.get_ticks_msec()
	_timeline_anchor_offset = show_offset

	print("PerformanceTimeline: starting show at offset ", show_offset)
	_start_room_fade(show_offset)
	
	# 00:00–01:04 Audience briefing.
	_schedule_or_start_cue(0.0, 64.0, "_cue_announcement", show_offset, run_id)

	# 01:06 Temple Spirit / crafting starts.
	# 2-second breathing space after the announcement.
	# Paula handles crafting -> transition -> Spirit song internally.
	_schedule_or_start_cue(69.0, 339.0, "_cue_temple_spirit_main_block", show_offset, run_id)

	# Audio cues inside the Temple Spirit main block.
	_schedule_or_start_cue(69.0, 335.0, "_cue_crafting_and_spirit_song_audio", show_offset, run_id)

	# 06:51 Solar wheel animation and poem.
	_schedule_or_start_cue(411.0, 55.0, "_cue_solar_wheel", show_offset, run_id)
	_schedule_or_start_cue(411.0, 55.0, "_cue_solar_wheel_poem", show_offset, run_id)

	# 07:48 Bird overhead sound + Spirit looking up.
	_schedule_or_start_cue(468.0, 31.0, "_cue_bird_overhead", show_offset, run_id)

	# 08:18 Fade in tower cranes as temple fades out.
	_schedule_or_start_cue(498.0, 10.0, "_cue_tower_cranes_fade_in", show_offset, run_id)
	
	# 08:21 Opuntia handoff.
	_schedule_or_start_cue(501.0, 29.0, "_cue_opuntia_handoff", show_offset, run_id)

	# 08:50 Orb hover / player reach moment.
	_schedule_or_start_cue(530.0, 12.0, "_cue_orb_hover", show_offset, run_id)

	# 09:02 Orb to cactus.
	_schedule_or_start_cue(542.0, 6.0, "_cue_orb_to_cactus", show_offset, run_id)

	# From here, the show waits for the orb interaction.
	# The cactus/character sequence starts when the orb is grabbed.
	# When that sequence finishes, it calls continue_after_cactus_dance().

func continue_after_cactus_dance(third_act_offset: float = 0.0) -> void:
	_run_id += 1
	var run_id := _run_id

	# Give the third act its own local clock anchor.
	_timeline_anchor_ms = Time.get_ticks_msec()
	_timeline_anchor_offset = third_act_offset

	print(
		"PerformanceTimeline: third act offset = ",
		third_act_offset
	)

	# Re-cache in case references were not ready or changed.
	if temple_spirit == null:
		temple_spirit = get_node_or_null(temple_spirit_path)

	if bird_controller == null:
		bird_controller = get_node_or_null(bird_controller_path)

	if performance_audio == null:
		performance_audio = get_node_or_null(performance_audio_path)

	# Start the third-act passthrough transition immediately.
	_cue_final_fade_out(0.0, run_id)

	# Migrant bird song starts immediately after cactus dance finishes.
	_cue_migrant_bird_song(0.0, run_id)
	_cue_bird_overhead(0.0, run_id)

	_schedule_timeline_cue(40.0, "_temple_spirit_catching_bird", run_id)
	_schedule_timeline_cue(42.5, "_cue_falling_bird", run_id)
	_schedule_timeline_cue(74.5, "_cue_bird_overhead", run_id)
	# _schedule_timeline_cue(120.0, "_cue_fade_to_360", run_id)
	if credits == null:
		credits = get_node_or_null(credits_path)

	# Show final 360 environment.
	_schedule_timeline_cue(120.0, "_cue_360_scene", run_id)

# Credits appear inside / over the 360 environment.
	_schedule_timeline_cue(125.0, "_cue_credits_fade_in", run_id)

func resume_third_act_at_offset(
	offset_seconds: float
) -> void:
	_run_id += 1
	var run_id := _run_id

	# Create a fresh third-act clock from the recovered offset.
	_timeline_anchor_ms = Time.get_ticks_msec()
	_timeline_anchor_offset = offset_seconds

	print(
		"PerformanceTimeline: resuming third act at ",
		offset_seconds,
		" seconds."
	)

	# Re-cache references if needed.
	if temple_spirit == null:
		temple_spirit = get_node_or_null(
			temple_spirit_path
		)

	if bird_controller == null:
		bird_controller = get_node_or_null(
			bird_controller_path
		)

	if performance_audio == null:
		performance_audio = get_node_or_null(
			performance_audio_path
		)

	# DO NOT replay:
	# _cue_final_fade_out()
	# _cue_bird_overhead(0.0)
	#
	# Those are one-time events from the beginning
	# of the third act.

	# Migrant bird music can safely seek to the
	# correct position.
	_cue_migrant_bird_song(
		offset_seconds,
		run_id
	)
	
	# During the opening 40 seconds of the third act,
	# catch Paula and the bird visuals up to the music
	# without replaying the bird-overhead sound.
	if offset_seconds < 40.0:
		print(
			"THIRD ACT RESUME: catching up opening ",
			"bird visuals at ",
			offset_seconds
		)

		_cue_bird_overhead_visuals(
			offset_seconds
		)

	# Preserve your EXACT existing cue times.
	_resume_or_schedule_third_act_cue(40.0,"_temple_spirit_catching_bird",offset_seconds,run_id)
	_resume_or_schedule_third_act_cue(42.5,"_cue_falling_bird",offset_seconds,run_id)
	_resume_or_schedule_third_act_cue(74.5,"_cue_bird_overhead",offset_seconds,run_id)
	
	# Fade old performance world to black.
	#_resume_or_schedule_third_act_cue(120.0, "_cue_fade_to_360",offset_seconds,run_id)
	_resume_or_schedule_third_act_cue(120.0,"_cue_360_scene",offset_seconds,run_id)
	_resume_or_schedule_third_act_cue(125.0,"_cue_credits_fade_in",offset_seconds,run_id)
	
func _resume_or_schedule_third_act_cue(
	cue_time: float,
	method_name: String,
	current_offset: float,
	run_id: int
) -> void:

	# This cue already began while the headset
	# was away.
	if current_offset >= cue_time:
		var local_offset: float = (
			current_offset - cue_time
		)

		print(
			"THIRD ACT RESUME: ",
			method_name,
			" local offset = ",
			local_offset
		)

		call(
			method_name,
			local_offset,
			run_id
		)

		return

	# Cue has not happened yet.
	# Use the clock-aware scheduler so it still
	# fires at its ORIGINAL third-act time.
	_schedule_timeline_cue(
		cue_time,
		method_name,
		run_id
	)
	
func _start_debug_ending(run_id: int) -> void:
	print("PerformanceTimeline: DEBUG ending test started.")

	if panorama_360 == null:
		panorama_360 = get_node_or_null(panorama_360_path)

	if credits == null:
		credits = get_node_or_null(credits_path)

	if credits and credits.has_method("reset_credits"):
		credits.reset_credits()

	# Begin fade to black immediately.
	_cue_fade_to_360(0.0, run_id)

	# Match the real timeline:
	# 0.0 -> fade starts
	# 1.5 -> fully black / stage cleared
	# 5.0 -> 360 appears and fades in
	# 7.0 -> credits
	_schedule_cue(
		5.0,
		"_cue_360_scene",
		0.0,
		run_id
	)

	_schedule_cue(
		7.0,
		"_cue_credits_fade_in",
		0.0,
		run_id
	)

func _start_room_fade(show_offset: float) -> void:
	if room_fade and room_fade.has_method("start_fade"):
		room_fade.start_fade(show_offset)
	else:
		push_warning("PerformanceTimeline: Room fade node missing start_fade().")

func stop_timeline() -> void:
	_run_id += 1

	print("PerformanceTimeline: stopping show.")
	
	_set_cranes_visibility(false)
	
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
	
	if credits and credits.has_method("reset_credits"):
		credits.reset_credits()
	
	if panorama_360 == null:
		panorama_360 = get_node_or_null(panorama_360_path)

	if panorama_360 and panorama_360.has_method("stop_collage"):
		panorama_360.call("stop_collage")


func _schedule_or_start_cue(
	cue_start_seconds: float,
	cue_duration_seconds: float,
	method_name: String,
	show_offset_seconds: float,
	run_id: int
) -> void:

	# If we've resumed in the middle of this cue,
	# start it immediately at the correct internal offset.
	if (
		show_offset_seconds >= cue_start_seconds
		and show_offset_seconds
		< cue_start_seconds + cue_duration_seconds
	):
		var local_offset: float = (
			show_offset_seconds
			- cue_start_seconds
		)

		call(
			method_name,
			local_offset,
			run_id
		)

		return

	# If this cue is still in the future,
	# use the synchronized show clock.
	if show_offset_seconds < cue_start_seconds:
		_schedule_timeline_cue(
			cue_start_seconds,
			method_name,
			run_id
		)

func _schedule_timeline_cue(
	cue_start_seconds: float,
	method_name: String,
	run_id: int
) -> void:

	while true:
		if run_id != _run_id:
			return

		var elapsed_since_anchor := (
			Time.get_ticks_msec()
			- _timeline_anchor_ms
		) / 1000.0

		var current_show_time := (
			_timeline_anchor_offset
			+ elapsed_since_anchor
		)

		var remaining := (
			cue_start_seconds
			- current_show_time
		)

		if remaining <= 0.0:
			var local_offset: float = maxf(
				0.0,
				current_show_time - cue_start_seconds
			)

			print(
				"TIMELINE CLOCK: ",
				method_name,
				" show time = ",
				current_show_time,
				" local offset = ",
				local_offset
			)

			call(
				method_name,
				local_offset,
				run_id
			)

			return

		await get_tree().create_timer(
			min(remaining, 0.25)
		).timeout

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

func _cue_bird_overhead_visuals(local_offset: float) -> void:
	if temple_spirit and temple_spirit.has_method("start_looking_up_to_bird_cue"):
		temple_spirit.start_looking_up_to_bird_cue(local_offset)
	else:
		push_warning("PerformanceTimeline: TempleSpirit missing start_looking_up_to_bird_cue().")

	if bird_controller and bird_controller.has_method("start_bird_fly_circle"):
		bird_controller.start_bird_fly_circle(local_offset)
	else:
		push_warning("PerformanceTimeline: Bird controller missing start_bird_fly_circle().")
		

func _cue_bird_overhead(local_offset: float, _unused_run_id: int) -> void:
	print("Cue: Bird overhead at local offset ",local_offset)

	_cue_bird_overhead_visuals(local_offset)

	_play_audio("bird_overhead",local_offset)

func _cue_opuntia_handoff(local_offset: float, _unused_run_id: int) -> void:
	print("Cue: Opuntia handoff at local offset ", local_offset)

	if temple_spirit and temple_spirit.has_method("start_opuntia_handoff_cue"):
		temple_spirit.start_opuntia_handoff_cue(local_offset)
	else:
		push_warning("PerformanceTimeline: TempleSpirit missing start_opuntia_handoff_cue().")
	
	await get_tree().create_timer(9.0).timeout
	_play_audio("orb_handoff", local_offset)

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
	

# START FINAL FADE OUT FUNCTIONS
const FINAL_360_FADE_DURATION: float = 1.5

func _cue_fade_to_360(local_offset: float, run_id: int) -> void:
	print(
		"Cue: Fading XR to black before 360 at local offset ",
		local_offset
	)

	print("XR FADE TEST VERSION: 144545")
	print("XR FADE SCRIPT: ", get_script().resource_path)
	print("XR FADE NODE: ", get_path())

	print("XR FADE A: about to find quad")

	var quad := _get_xr_fade_quad()

	print("XR FADE B: quad = ", quad)

	var material := _get_xr_fade_material()

	print("XR FADE C: material = ", material)

	if quad == null:
		push_error("XR FADE FAILED: quad is NULL")
		return

	if material == null:
		push_error("XR FADE FAILED: material is NULL")
		return

	print("XR FADE D: forcing quad visible and BLACK")

	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	material.no_depth_test = true
	material.render_priority = 127

	quad.visible = true
	material.albedo_color = Color(0.0, 0.0, 0.0, 1.0)

	print(
		"XR FADE FORCED BLACK: ",
		quad.get_path(),
		" visible = ",
		quad.visible,
		" color = ",
		material.albedo_color
	)

	# Diagnostic only — leave it black.
	return

func _on_fade_to_360_finished(run_id: int) -> void:
	print(
		"XR FADE: tween finished. callback run_id = ",
		run_id,
		" current _run_id = ",
		_run_id
	)

	if run_id != _run_id:
		push_warning(
			"XR FADE: callback ignored because run_id changed."
		)
		return

	print("PerformanceTimeline: stage hidden behind black.")

	_cue_clear_stage_before_360(
		0.0,
		run_id
	)

func _fade_in_from_black(
	local_offset: float,
	run_id: int
) -> void:
	var quad := _get_xr_fade_quad()
	var material := _get_xr_fade_material()

	if quad == null or material == null:
		push_warning(
			"PerformanceTimeline: XR fade setup not available."
		)
		return

	# Force the same XR overlay settings used by fade-to-black.
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	material.no_depth_test = true
	material.render_priority = 127

	quad.visible = true

	var progress := clampf(
		local_offset / FINAL_360_FADE_DURATION,
		0.0,
		1.0
	)

	var start_alpha := 1.0 - progress

	var start_color := Color(
		0.0,
		0.0,
		0.0,
		start_alpha
	)

	material.albedo_color = start_color

	print(
		"XR FADE IN: starting alpha = ",
		start_alpha
	)

	# Fade-in already completed before resuming.
	if progress >= 1.0:
		material.albedo_color = Color(
			0.0,
			0.0,
			0.0,
			0.0
		)

		quad.visible = false
		return

	var remaining := FINAL_360_FADE_DURATION - local_offset

	var transparent_black := Color(
		0.0,
		0.0,
		0.0,
		0.0
	)

	var tween := create_tween()

	tween.tween_property(
		material,
		"albedo_color",
		transparent_black,
		remaining
	)

	tween.tween_callback(
		func():
			if run_id != _run_id:
				return

			print("XR FADE IN: complete.")

			material.albedo_color = transparent_black
			quad.visible = false
	)

func _cue_clear_stage_before_360(
	_local_offset: float,
	_unused_run_id: int
) -> void:
	print("Cue: Clearing avatar, bird, and cranes before final 360")

	# Stop and hide the Temple Spirit avatar.
	if temple_spirit == null:
		temple_spirit = get_node_or_null(temple_spirit_path)

	if temple_spirit:
		if temple_spirit.has_method("stop_avatar_clip"):
			temple_spirit.stop_avatar_clip()

		temple_spirit.visible = false

	# Stop and hide the bird.
	if bird_controller == null:
		bird_controller = get_node_or_null(bird_controller_path)

	if bird_controller:
		if bird_controller.has_method("stop_bird"):
			bird_controller.stop_bird()

		bird_controller.visible = false

	# Hide the tower cranes.
	_set_cranes_visibility(false)
	
# END FINAL FADE OUT FUNCTIONS

func _cue_final_fade_out(_local_offset: float, run_id: int) -> void:
	print("Cue: Final fade out to passthrough")

	# Trigger glitch effect alongside the transition
	_trigger_glitch_effect(2.0, run_id)
	
	# Keep Tower Cranes visible
	_set_cranes_visibility(true)
	if tower_cranes and tower_cranes.has_method("fade_in"):
		tower_cranes.fade_in()

	# Fade PassthroughMask shader opacity down to 0.0 (reveals passthrough feed)
	if passthrough_mask == null:
		passthrough_mask = get_node_or_null(passthrough_mask_path)

	if passthrough_mask is MeshInstance3D:
		passthrough_mask.visible = true
		
		var mat: Material = passthrough_mask.get_active_material(0)
		if mat == null:
			mat = passthrough_mask.material_override

		if mat is ShaderMaterial:
			var tween := create_tween()
			var fade_duration: float = room_fade.fade_out_duration if room_fade else 12.0
			tween.tween_property(mat, "shader_parameter/opacity", 0.0, fade_duration)

	# Hide performance characters/props
	if temple_spirit:
		temple_spirit.visible = false
	if crafting_props:
		crafting_props.visible = false

	# Start room fade out
	if room_fade and room_fade.has_method("start_fade_out"):
		room_fade.start_fade_out(0.0)
	else:
		push_warning("PerformanceTimeline: Room node missing start_fade_out().")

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
	

func _cue_360_scene(local_offset: float, run_id: int) -> void:
	print("Cue: Showing Ggantija 360 ending")

	_cue_clear_stage_before_360(0.0, run_id)

	if panorama_360 == null:
		panorama_360 = get_node_or_null(panorama_360_path)

	if panorama_360 == null:
		push_warning("PerformanceTimeline: Ggantija 360 collage scene not found.")
		return

	if panorama_360.has_method("start_collage"):
		panorama_360.call("start_collage")
	else:
		push_warning(
			"PerformanceTimeline: Ggantija 360 collage is missing start_collage()."
		)

	# Reveal the 360 from black.
	_fade_in_from_black(local_offset, run_id)

# ------------------------------------------------------------
# AUDIO HELPER
# ------------------------------------------------------------

func _play_audio(cue_name: String, local_offset: float = 0.0) -> void:
	if performance_audio and performance_audio.has_method("play_audio_cue"):
		performance_audio.play_audio_cue(cue_name, local_offset)
	else:
		push_warning("PerformanceTimeline: PerformanceAudio missing play_audio_cue().")
		

func _cue_credits_fade_in(local_offset: float, _unused_run_id: int) -> void:
	print("Cue: Credits fading in at local offset ", local_offset)

	if panorama_360 and panorama_360.has_method("start_videos"):
		panorama_360.call("start_videos")
	else:
		push_warning("PerformanceTimeline: Panorama missing start_videos().")

	if credits and credits.has_method("start_fade_in"):
		credits.start_fade_in(local_offset)
	else:
		push_warning("PerformanceTimeline: Credits missing start_fade_in().")
		

func _set_cranes_visibility(is_visible: bool) -> void:
	if tower_cranes == null:
		tower_cranes = get_node_or_null(tower_cranes_path)
		
	if tower_cranes:
		tower_cranes.visible = is_visible
		if not is_visible:
			tower_cranes.scale = Vector3.ZERO

func _cue_tower_cranes_fade_in(_local_offset: float, _unused_run_id: int) -> void:
	print("Cue: Tower cranes fading in")
	if tower_cranes == null:
		tower_cranes = get_node_or_null(tower_cranes_path)

	if tower_cranes and tower_cranes.has_method("fade_in"):
		tower_cranes.fade_in()
	else:
		push_warning("PerformanceTimeline: Tower cranes node missing fade_in().")

func _trigger_glitch_effect(
	duration: float,
	_unused_run_id: int
) -> void:
	var overlays := get_tree().get_nodes_in_group(
		"glitch_overlay"
	)

	if overlays.is_empty():
		push_warning(
			"PerformanceTimeline: no runtime glitch overlay found."
		)
		return

	print(
		"PerformanceTimeline: triggering PH-049 glitch."
	)

	for overlay in overlays:
		if overlay.has_method("trigger_glitch"):
			overlay.call(
				"trigger_glitch",
				duration
			)

func _get_xr_fade_quad() -> MeshInstance3D:
	if is_instance_valid(xr_fade_quad):
		return xr_fade_quad

	if xr_fade_quad_path.is_empty():
		push_warning(
			"PerformanceTimeline: XR Fade Quad Path is not assigned."
		)
		return null

	xr_fade_quad = get_node_or_null(
		xr_fade_quad_path
	) as MeshInstance3D

	if xr_fade_quad == null:
		push_warning(
			"PerformanceTimeline: XRFadeQuad not found at path: ",
			xr_fade_quad_path
		)
		return null

	print(
		"XR FADE: found quad = ",
		xr_fade_quad.get_path()
	)

	return xr_fade_quad

func _get_xr_fade_material() -> StandardMaterial3D:
	var quad := _get_xr_fade_quad()

	if quad == null:
		return null

	if is_instance_valid(xr_fade_material):
		return xr_fade_material

	var material := quad.get_active_material(0)

	if material is StandardMaterial3D:
		xr_fade_material = material.duplicate() as StandardMaterial3D
		quad.set_surface_override_material(0, xr_fade_material)
	else:
		push_warning(
			"PerformanceTimeline: XRFadeQuad needs a StandardMaterial3D."
		)

	return xr_fade_material
