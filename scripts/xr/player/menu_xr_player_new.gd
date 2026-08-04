extends XROrigin3D

func _on_right_hand_button_pressed(name: String) -> void:
	if name == "trigger_click":
		print("Trigger Button Pressed via Signal!")
		
		# Locate your pointer
		var pointer = get_node_or_null("right hand/FunctionPointer")
		
		# Locate your active bare hand tracker tracking node
		var hand_tracker = get_node_or_null("right hand tracking")
		
		if pointer and hand_tracker:
			# FIX: Force the pointer script to execute its internal click logic
			if pointer.has_method("_button_pressed"):
				pointer._button_pressed()
			elif pointer.has_method("_on_button_pressed"):
				pointer._on_button_pressed("trigger_click", get_node_or_null("right hand"))
				
	elif name == "ax_Button":
		print("A Button")
	elif name == "by_button":
		print("B Button")


func _on_right_hand_button_released(name: String) -> void:
	if name == "trigger_click":
		print("Trigger Button Released!")
		
		var pointer = get_node_or_null("right hand/FunctionPointer")
		if pointer:
			if pointer.has_method("_button_released"):
				pointer._button_released()
			elif pointer.has_method("_on_button_released"):
				pointer._on_button_released("trigger_click", get_node_or_null("right hand"))
