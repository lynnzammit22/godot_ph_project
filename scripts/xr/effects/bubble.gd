extends Node3D

@export var delay := 80.0
@export var fade_time := 24.0

var t := 0.0

@onready var mesh = $MeshInstance3D
@onready var mat: ShaderMaterial = mesh.get_active_material(0)

func _process(_delta):
	t += _delta

	if t < delay:
		mat.set_shader_parameter("fade", 0.0)
		return

	var p = (t - delay) / fade_time
	p = clamp(p, 0.0, 1.0)

	mat.set_shader_parameter("fade", p)
