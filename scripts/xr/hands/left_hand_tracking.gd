extends Node3D

# Controls left/right (Negative pulls left, Positive pushes right)
@export var left_hand_offset_X: float = 0.0

# Controls forward/backward (Positive pulls BACK toward your body, Negative pushes FORWARD)
@export var left_hand_offset_Z: float = 0.0

func _process(_delta: float) -> void:
	# Keep the local X and Z axes continuously updated from your inspector
	transform.origin.x = left_hand_offset_X
	transform.origin.z = left_hand_offset_Z
