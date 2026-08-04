extends XRNode3D # Or whatever node type it inherits from

# Adjusts by 6 centimeters to the left non-destructively
@export var lateral_offset: float = -0.06 

func _process(_delta: float) -> void:
	# DO NOT DO: transform.origin.x = lateral_offset
	
	# Instead, ADD the offset to the tracking data so it can still move!
	transform.origin.x += lateral_offset
