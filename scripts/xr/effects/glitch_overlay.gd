extends MeshInstance3D
@onready var glitch_sound: AudioStreamPlayer = $GlitchSound

func _ready() -> void:
	add_to_group("glitch_overlay")
	visible = false

func trigger_glitch(duration: float = 2.0) -> void:
	var mat := _get_shader_material()

	if mat == null:
		push_warning(
			"GlitchOverlay: No ShaderMaterial found on GlitchQuad."
		)
		return

	print(
		"GlitchOverlay: GLITCH START at ",
		Time.get_ticks_msec(),
		" ms"
	)

	visible = true

	if glitch_sound:
		glitch_sound.stop()
		glitch_sound.play()

	mat.set_shader_parameter(
		"glitch_intensity",
		0.0
	)

	var tween := create_tween()

	var hold_time := maxf(
		duration - 0.4,
		0.1
	)

	tween.tween_property(
		mat,
		"shader_parameter/glitch_intensity",
		0.2,
		0.15
	)

	tween.tween_property(
		mat,
		"shader_parameter/glitch_intensity",
		0.3,
		hold_time
	)

	tween.tween_property(
		mat,
		"shader_parameter/glitch_intensity",
		0.0,
		0.25
	)

	await tween.finished

	visible = false

	print(
		"GlitchOverlay: GLITCH END at ",
		Time.get_ticks_msec(),
		" ms"
	)


func _get_shader_material() -> ShaderMaterial:
	if material_override is ShaderMaterial:
		return material_override as ShaderMaterial

	if get_surface_override_material(0) is ShaderMaterial:
		return get_surface_override_material(0) as ShaderMaterial

	var active_mat := get_active_material(0)

	if active_mat is ShaderMaterial:
		return active_mat as ShaderMaterial

	return null
