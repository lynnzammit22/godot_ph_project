extends Node3D

# Total rotation range.
# 180 means the crane moves 90° left and 90° right
# from its starting orientation.
@export var swing_angle: float = 180.0

# Seconds for one complete back-and-forth cycle.
@export var cycle_duration: float = 60.0

# Give each crane a different starting point in the cycle.
@export var random_start: bool = true

# Used if random_start is disabled.
# 0 to 360 represents a position in the animation cycle.
@export_range(0.0, 360.0, 1.0)
var manual_phase: float = 0.0


var center_rotation_y: float
var time: float = 0.0
var phase: float = 0.0


func _ready():
	# Remember how this crane was rotated in the editor.
	# This becomes the CENTER of its movement.
	center_rotation_y = rotation.y

	if random_start:
		# Every crane instance starts at a different point.
		phase = randf_range(0.0, TAU)
	else:
		phase = deg_to_rad(manual_phase)


func _process(delta):
	time += delta

	var half_angle := deg_to_rad(swing_angle * 0.5)
	var speed := TAU / cycle_duration

	rotation.y = center_rotation_y + sin(time * speed + phase) * half_angle
