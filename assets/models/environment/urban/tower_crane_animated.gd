extends Node3D

@export var fade_duration: float = 2.0
var original_scale: Vector3

func _ready() -> void:
	original_scale = scale
	visible = false


func fade_in() -> void:
	visible = true
	scale = Vector3.ZERO

	var tween := create_tween()
	tween.tween_property(self, "scale", original_scale, fade_duration) \
		.set_trans(Tween.TRANS_QUAD) \
		.set_ease(Tween.EASE_OUT)
