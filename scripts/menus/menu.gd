extends CanvasLayer

signal host_pressed
signal start_pressed
signal join_pressed(ip_address: String)
signal exit_pressed
signal stop_pressed

@export var is_vr_menu := false
@onready var main_menu: Control = $MainMenu
@onready var address_entry: LineEdit = $MainMenu/MarginContainer/VBoxContainer/AddressEntry
@onready var join_button: Button = $MainMenu/MarginContainer/VBoxContainer/JoinButton
@onready var host_button: Button = $MainMenu/MarginContainer/VBoxContainer/HostButton
@onready var status_label : Label = $MainMenu/MarginContainer/VBoxContainer/StatusLabel
@onready var players_label : Label = $MainMenu/MarginContainer/VBoxContainer/PlayersLabel
@onready var start_button : Button = $MainMenu/MarginContainer/VBoxContainer/StartButton
@onready var exit_button : Button = $MainMenu/MarginContainer/VBoxContainer/ExitButton
@onready var stop_button : Button = $MainMenu/MarginContainer/VBoxContainer/StopButton

func _ready():
	set_vr_mode(is_vr_menu)
		
	if is_vr_menu:
		address_entry.placeholder_text = "Host IP address"
		
	host_button.pressed.connect(_on_host_button_pressed)
	join_button.pressed.connect(_on_join_button_pressed)

	if start_button:
		start_button.pressed.connect(_on_start_button_pressed)

	if exit_button:
		exit_button.pressed.connect(_on_exit_button_pressed)

	if stop_button:
		stop_button.pressed.connect(_on_stop_button_pressed)


func set_vr_mode(enabled: bool):
	is_vr_menu = enabled

	if is_vr_menu:
		# VR headset menu
		host_button.hide()
		start_button.hide()
		join_button.show()
		stop_button.hide()
		
		address_entry.hide()
		address_entry.editable = false
		address_entry.focus_mode = Control.FOCUS_NONE
		address_entry.release_focus()
	
		status_label.show()
		exit_button.show()
		players_label.hide()

		# address_entry.placeholder_text = "Host IP address"
		status_label.text = "Press 'Join' to enter the lobby"
	else:
		# PC host/lobby menu
		host_button.show()
		start_button.show()
		join_button.hide()
		exit_button.hide()
		stop_button.show()

		# Keep this visible if you want to display/type IP info.
		# Hide it if PC will only host.
		address_entry.show()

		status_label.show()
		players_label.show()

		address_entry.placeholder_text = "Host IP / optional"
		status_label.text = "Press Host to start lobby"
		players_label.text = "Connected players:\nNone yet"

		start_button.disabled = true


func set_default_ip(ip_address: String):
	if address_entry:
		address_entry.text = ip_address


func set_status(text: String):
	if status_label:
		status_label.text = text


func set_player_list(peer_ids: Array):
	if players_label == null:
		return

	if peer_ids.is_empty():
		players_label.text = "Connected players:\nNone yet"
		return

	var text := "Connected players:\n"

	for peer_id in peer_ids:
		text += "- Player " + str(peer_id) + "\n"

	players_label.text = text


func set_hosting_mode():
	host_button.disabled = true
	join_button.disabled = true

	if address_entry:
		address_entry.editable = false

	if status_label:
		status_label.text = "Hosting. Waiting for headsets..."


func set_idle_mode():
	if host_button:
		host_button.disabled = false

	if join_button:
		join_button.disabled = false

	if address_entry:
		address_entry.editable = true

	if start_button:
		start_button.disabled = true


func _on_host_button_pressed():
	host_pressed.emit()


func _on_join_button_pressed():
	var ip_address: String = address_entry.text.strip_edges()

	if ip_address == "":
		set_status("No host IP address found.")
		print("Please enter the host IP address")
		return

	set_status("Joining lobby...")
	set_join_enabled(false)

	join_pressed.emit(ip_address)

func _on_exit_button_pressed() -> void:
	exit_pressed.emit()
	
func _on_stop_button_pressed():
	stop_pressed.emit()

func quit_game() -> void:
	get_tree().root.propagate_notification(NOTIFICATION_WM_CLOSE_REQUEST)
	get_tree().quit()

func _on_start_button_pressed():
	start_pressed.emit()
	
func set_start_enabled(enabled: bool):
	if start_button:
		start_button.disabled = not enabled
		
		
func set_join_enabled(enabled: bool) -> void:
	if join_button:
		join_button.disabled = not enabled
