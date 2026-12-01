extends Node3D


@export var video_stream: VideoStream
@export var fade_duration: float = 3.0

@onready var video_player: VideoStreamPlayer = $VideoViewport/VideoPlayer
@onready var screen: MeshInstance3D = $Screen


var _material: StandardMaterial3D = null
var _fade_tween: Tween = null


func _ready() -> void:
	_setup_material()

	if video_stream:
		video_player.stream = video_stream

	# IMPORTANT:
	# Don't show the black empty screen when the 360 scene appears.
	_set_alpha(0.0)
	visible = false


func _setup_material() -> void:
	var existing_material: Material = screen.get_surface_override_material(0)

	if existing_material == null and screen.mesh != null:
		existing_material = screen.mesh.surface_get_material(0)

	if existing_material is StandardMaterial3D:
		_material = existing_material.duplicate() as StandardMaterial3D
	else:
		_material = StandardMaterial3D.new()

	screen.set_surface_override_material(0, _material)

	_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED


func play_video() -> void:
	if video_stream == null:
		print(name + ": No video stream assigned.")
		return

	if _fade_tween:
		_fade_tween.kill()

	video_player.stream = video_stream

	# Start while the physical panel is still hidden.
	video_player.play()

	_set_alpha(0.0)

	# Give the SubViewport time to receive the first video frame.
	await get_tree().process_frame
	await get_tree().process_frame

	# Now reveal it, still at alpha 0.
	visible = true

	# Fade the actual video image in.
	_fade_tween = create_tween()

	_fade_tween.tween_method(
		_set_alpha,
		0.0,
		1.0,
		fade_duration
	)


func stop_video() -> void:
	if _fade_tween:
		_fade_tween.kill()
		_fade_tween = null

	video_player.stop()

	_set_alpha(0.0)
	visible = false


func _set_alpha(alpha: float) -> void:
	if _material == null:
		return

	var color := _material.albedo_color
	color.a = alpha
	_material.albedo_color = color
