extends Node3D

@onready var player_body: Node3D = $PlayerBody


func set_remote_body_transform(body_position: Vector3, body_rotation: Vector3) -> void:
	player_body.global_position = body_position
	player_body.global_rotation = body_rotation
