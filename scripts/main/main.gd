extends Node3D

const PORT := 9999
const MAX_CLIENTS := 10
var host_is_player := false

#NEW auto join option
@export var solo_mode: bool = false
@export var auto_join_host: bool = true
@export var auto_join_retry_seconds: float = 2.0
@export var auto_join_attempt_timeout: float = 10.0
var time_sync_in_progress: bool = false
var auto_join_loop_running: bool = false

# false = show PC CanvasLayer menu
# true = show VR menu
@export var use_vr_menu := false

# For VR Join button.
# Set this to the PC host's LAN IP address.
@export var vr_join_ip: String = "192.168.1.168"

# Number of min headset players expected before host can start.
@export var minimum_players_to_start := 1

@onready var game: Node3D = $Game
@onready var pc_menu = $PCMenu
@onready var menu_xr: Node3D = $MenuXR
@onready var vr_menu = $MenuXR/VRMenu

var enet_peer := ENetMultiplayerPeer.new()
var network_started := false
var game_started := false
var connected_players: Array[int] = []

var active_menu: Node = null
var client_connected := false
var join_attempt_id := 0

const PERFORMANCE_START_DELAY_MS := 5000
const SOLO_PERFORMANCE_START_DELAY_MS := 750

var server_time_offset_ms := 0.0
var time_sync_best_rtt_ms := INF
var time_synced_players: Array[int] = []
var performance_start_scheduled := false
var performance_run_id: int = 0
var xr_resume_recovering := false
var xr_interface: XRInterface = null
var xr_is_focussed: bool = false

# Shared server timestamp for the current performance.
# Used to catch a headset back up after focus/resume.
var active_performance_start_time_ms: int = -1

# Shared server timestamp for the synchronized third act.
# Used to catch a headset back up after focus/resume.
var active_third_act_start_time_ms: int = -1

# After this point the show becomes interactive,
# so we should not automatically jump through it.
const MAIN_TIMELINE_RECOVERY_LIMIT_SECONDS := 548.0

# ------------------------------------------------------------
# THIRD-ACT / CACTUS SYNC
# ------------------------------------------------------------

@export var third_act_start_delay_ms: int = 2000
@export var third_act_ready_timeout_seconds: float = 35.0

var cactus_ready_players: Array[int] = []
var cactus_barrier_id: int = 0
var third_act_start_scheduled := false

func _ready():
	DisplayServer.screen_set_keep_on(true)
	
	print("MAIN READY")
	print("use_vr_menu before force: ", use_vr_menu)
	print("android build: ", OS.has_feature("android"))

	add_to_group("main_game")

	# Force VR mode on headset/Android builds.
	if OS.has_feature("android"):
		use_vr_menu = true

	print("use_vr_menu after force: ", use_vr_menu)

	# Prepare visible scene state first.
	# Prepare visible scene state first.
	game.hide()

	# SOLO MODE never needs a menu.
	if solo_mode:
		pc_menu.hide()
		menu_xr.hide()

	elif use_vr_menu:
		pc_menu.hide()
		menu_xr.show()

	else:
		pc_menu.show()
		menu_xr.hide()

	await get_tree().process_frame

	# Then initialize XR.
	if use_vr_menu:
		_enable_xr()

	await get_tree().process_frame

	# SOLO MODE:
	# Skip all host/client/IP/menu networking.
	if solo_mode:
		await _start_solo_experience()
		return

	# Multiplayer mode.
	_setup_menus()

func _notification(what):
	if not use_vr_menu:
		return

	if (
		what == NOTIFICATION_APPLICATION_PAUSED
		or what == NOTIFICATION_APPLICATION_FOCUS_OUT
	):
		xr_is_focussed = false

	if (
		what == NOTIFICATION_APPLICATION_RESUMED
		or what == NOTIFICATION_APPLICATION_FOCUS_IN
	):
		print(
			"APPLICATION: resumed / focus returned."
		)

		call_deferred(
			"_recover_xr_view_after_resume"
		)

func _enable_xr() -> void:
	print("Trying to enable OpenXR...")

	xr_interface = XRServer.find_interface("OpenXR")

	if xr_interface == null:
		print("OpenXR interface not found")
		return

	get_tree().root.use_xr = true
	get_viewport().use_xr = true

	if not xr_interface.is_initialized():
		print("Initializing OpenXR...")

		if not xr_interface.initialize():
			print("OpenXR failed to initialize")
			return

	# Connect OpenXR focus signals ONCE.
	if not xr_interface.session_visible.is_connected(
		_on_openxr_visible_state
	):
		xr_interface.session_visible.connect(
			_on_openxr_visible_state
		)

	if not xr_interface.session_focussed.is_connected(
		_on_openxr_focused_state
	):
		xr_interface.session_focussed.connect(
			_on_openxr_focused_state
		)

	print("OpenXR initialized: ", xr_interface.is_initialized())
	
func _on_openxr_visible_state() -> void:
	print("OPENXR: headset is visible but NOT focused.")

	xr_is_focussed = false


func _on_openxr_focused_state() -> void:
	print("OPENXR: headset gained focus.")

	xr_is_focussed = true

	# If the show is already running, ALWAYS correct
	# this headset when OpenXR reports focus again.
	if game_started:
		print(
			"OPENXR: performance already running. ",
			"Correcting local show position."
		)

		call_deferred(
			"_recover_xr_view_after_resume"
		)

func _start_solo_experience() -> void:
	print("SOLO MODE: starting local headset experience.")

	# Make absolutely sure we are using Godot's local/offline
	# multiplayer peer rather than ENet networking.
	multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()

	network_started = false
	client_connected = true
	host_is_player = true

	# In offline mode the local/server peer is ID 1.
	var solo_player_ids: Array = [1]

	# Reuse the normal start_game() path so player spawning,
	# menus and performance setup remain exactly the same.
	var performance_start_time_ms := int(
		Time.get_ticks_msec()
		+ SOLO_PERFORMANCE_START_DELAY_MS
	)

	print(
		"SOLO MODE: performance starts in ",
		SOLO_PERFORMANCE_START_DELAY_MS,
		" ms."
	)

	await start_game(
		solo_player_ids,
		performance_start_time_ms
	)

func report_local_cactus_ready() -> void:
	if not game_started:
		return

	# SOLO MODE:
	# No other headsets to wait for.
	if solo_mode:
		print(
			"SOLO MODE: cactus complete. Starting third act immediately."
		)
		_begin_local_third_act()
		return

	var local_peer_id := multiplayer.get_unique_id()

	# The PC host runs the Game scene too, but it is not
	# a headset participant when host_is_player is false.
	if multiplayer.is_server() and not host_is_player:
		print(
			"CACTUS SYNC: ignoring local host readiness. ",
			"PC is coordinator-only."
		)
		return

	print(
		"CACTUS SYNC: local headset ready. Peer = ",
		local_peer_id
	)

	if multiplayer.is_server():
		_register_cactus_ready(local_peer_id)
	else:
		report_cactus_ready.rpc_id(1)
		
func _recover_xr_view_after_resume() -> void:
	if xr_resume_recovering:
		return

	xr_resume_recovering = true

	print("Recovering XR view after headset/app resume...")

	for i in range(4):
		_enable_xr()

		await get_tree().process_frame
		await get_tree().process_frame
		await get_tree().create_timer(0.25).timeout

		if game_started:
			_restore_active_game_xr_player()
		else:
			_return_to_vr_menu()

	# After XR has recovered, correct the local performance
	# against the shared server clock.
	if game_started:
		await _resync_performance_after_resume()

	xr_resume_recovering = false

func _resync_performance_after_resume() -> void:
	if not game_started:
		return

	print(
		"RESUME SYNC: recalculating performance position..."
	)

	# Refresh server clock.
	if not solo_mode and not multiplayer.is_server():
		var sync_ok: bool = await sync_time_with_server()

		if not sync_ok:
			print(
				"RESUME SYNC: server time sync failed. ",
				"Keeping current state."
			)
			return

	# --------------------------------------------------
	# THIRD ACT
	# --------------------------------------------------

	if active_third_act_start_time_ms >= 0:
		var third_act_offset: float = (
			get_server_time_ms()
			- float(
				active_third_act_start_time_ms
			)
		) / 1000.0

		# Third act has actually begun.
		if third_act_offset >= 0.0:
			print(
				"RESUME SYNC: third act offset = ",
				third_act_offset
			)

			@warning_ignore("confusable_local_declaration")
			var timeline := game.get_node_or_null(
				"PerformanceTimelineController"
			)

			if timeline \
			and timeline.has_method(
				"resume_third_act_at_offset"
			):
				timeline.call(
					"resume_third_act_at_offset",
					third_act_offset
				)

			return

	# --------------------------------------------------
	# MAIN LINEAR PERFORMANCE
	# --------------------------------------------------

	if active_performance_start_time_ms < 0:
		return

	var current_show_offset: float = (
		get_server_time_ms()
		- float(
			active_performance_start_time_ms
		)
	) / 1000.0

	current_show_offset = maxf(
		0.0,
		current_show_offset
	)

	print(
		"RESUME SYNC: correct show offset = ",
		current_show_offset,
		" seconds."
	)

	# We are inside the interactive orb/cactus section.
	# Do NOT jump through it automatically.
	if (
		current_show_offset
		>= MAIN_TIMELINE_RECOVERY_LIMIT_SECONDS
	):
		print(
			"RESUME SYNC: interactive cactus section. ",
			"Not skipping participant interaction."
		)
		return

	var timeline := game.get_node_or_null(
		"PerformanceTimelineController"
	)

	if timeline \
	and timeline.has_method("stop_timeline"):
		timeline.stop_timeline()

	await get_tree().process_frame

	if game.has_method(
		"start_performance_at_offset"
	):
		print(
			"RESUME SYNC: restarting main show at ",
			current_show_offset,
			" seconds."
		)

		game.start_performance_at_offset(
			current_show_offset
		)

func _restore_active_game_xr_player() -> void:
	if not is_instance_valid(game):
		return

	game.show()

	var players: Node = game.get_node_or_null("Players")

	if players == null:
		print("Could not restore XR view: Game/Players not found.")
		return

	var local_player: Node = players.get_node_or_null(str(multiplayer.get_unique_id()))

	if local_player == null:
		for child in players.get_children():
			if child is XROrigin3D and child.is_multiplayer_authority():
				local_player = child
				break

	if local_player == null:
		print("Could not restore XR view: local player not found.")
		return

	local_player.show()
	local_player.process_mode = Node.PROCESS_MODE_INHERIT

	if local_player.has_method("restore_xr_view"):
		local_player.restore_xr_view()
	elif local_player is XROrigin3D:
		local_player.current = true

		var camera = local_player.get_node_or_null("XRCamera3D")
		if camera and camera is XRCamera3D:
			camera.current = true

	print("XR game camera restored after resume.")

func _setup_menus():
	if use_vr_menu:
		pc_menu.hide()
		menu_xr.show()

		await get_tree().process_frame

		var vr_ui = vr_menu.get_scene_instance()

		if vr_ui == null:
			print("Could not find VR menu scene instance inside Viewport2Din3D")
			return

		active_menu = vr_ui

		vr_ui.set_vr_mode(true)
		vr_ui.set_default_ip(vr_join_ip)
		vr_ui.set_status("Ready to join host.\nIP: " + vr_join_ip)

		vr_ui.host_pressed.connect(_on_vr_host_pressed)
		vr_ui.join_pressed.connect(_on_vr_join_pressed)
		vr_ui.exit_pressed.connect(_on_exit_pressed)

		if vr_ui.has_signal("start_pressed"):
			vr_ui.start_pressed.connect(_on_start_game_pressed)

		print("VR menu connected")
		
		if auto_join_host:
			_start_auto_join()
	else:
		pc_menu.show()
		menu_xr.hide()
		
		active_menu = pc_menu

		pc_menu.host_pressed.connect(_on_pc_host_pressed)
		pc_menu.join_pressed.connect(_on_pc_join_pressed)
		pc_menu.exit_pressed.connect(_on_exit_pressed)

		if pc_menu.has_signal("start_pressed"):
			pc_menu.start_pressed.connect(_on_start_game_pressed)

		if pc_menu.has_method("set_start_enabled"):
			pc_menu.set_start_enabled(false)
			
		if pc_menu.has_signal("stop_pressed"):
			pc_menu.stop_pressed.connect(_on_stop_game_pressed)

		print("PC menu connected")


func _hide_menus():
	# Keep PC menu visible on laptop as host control panel
	if is_instance_valid(pc_menu):
		if use_vr_menu:
			pc_menu.hide()
		else:
			pc_menu.show()

	if is_instance_valid(menu_xr):
		print("Hiding MenuXR")
		
		var menu_player = menu_xr.get_node_or_null("MenuXRPlayer")
		if menu_player and menu_player is XROrigin3D:
			menu_player.current = false
		
		_disable_tree_processing(menu_xr)
		menu_xr.hide()
		#menu_xr.queue_free()


func _disable_tree_processing(node: Node):
	node.process_mode = Node.PROCESS_MODE_DISABLED

	for child in node.get_children():
		_disable_tree_processing(child)

func _enable_tree_processing(node: Node):
	node.process_mode = Node.PROCESS_MODE_INHERIT

	for child in node.get_children():
		_enable_tree_processing(child)
		

# -------------------------
# Cactus / Bird Song Sync
# -------------------------
@rpc("any_peer", "call_remote", "reliable")
func report_cactus_ready() -> void:
	if not multiplayer.is_server():
		return

	var peer_id := multiplayer.get_remote_sender_id()

	_register_cactus_ready(peer_id)
	

func _register_cactus_ready(peer_id: int) -> void:
	if not multiplayer.is_server():
		return

	var expected_players := _get_current_player_ids()

	# Only actual headset participants belong in this barrier.
	if not expected_players.has(peer_id):
		print(
			"CACTUS SYNC: ignoring readiness from non-participant peer ",
			peer_id
		)
		return

	if cactus_ready_players.has(peer_id):
		return

	cactus_ready_players.append(peer_id)

	print(
		"CACTUS SYNC: peer ready = ",
		peer_id,
		" | ready players = ",
		cactus_ready_players
	)

	print(
		"CACTUS SYNC: ",
		cactus_ready_players.size(),
		"/",
		expected_players.size(),
		" players ready."
	)

	if cactus_ready_players.size() == 1:
		cactus_barrier_id += 1
		_wait_for_cactus_barrier_timeout(cactus_barrier_id)

	_check_cactus_barrier()
	

func _check_cactus_barrier() -> void:
	if not multiplayer.is_server():
		return

	if third_act_start_scheduled:
		return

	var expected_players := _get_current_player_ids()

	if expected_players.is_empty():
		return

	for peer_id in expected_players:
		if not cactus_ready_players.has(peer_id):
			return

	print("CACTUS SYNC: all headsets are ready.")

	_schedule_synced_third_act()
	

func _wait_for_cactus_barrier_timeout(barrier_id: int) -> void:
	await get_tree().create_timer(
		third_act_ready_timeout_seconds
	).timeout

	if barrier_id != cactus_barrier_id:
		return

	if third_act_start_scheduled:
		return

	if not game_started:
		return

	print(
		"CACTUS SYNC: readiness timeout reached. ",
		"Starting third act with currently connected players."
	)

	_schedule_synced_third_act()


func _schedule_synced_third_act() -> void:
	if not multiplayer.is_server():
		return

	if third_act_start_scheduled:
		return

	third_act_start_scheduled = true
	cactus_barrier_id += 1

	var start_time_ms := int(
		Time.get_ticks_msec() + third_act_start_delay_ms
	)

	print(
		"CACTUS SYNC: scheduling third act at server time ",
		start_time_ms
	)

	start_synced_third_act.rpc(start_time_ms)

@rpc("authority", "call_local", "reliable")
func start_synced_third_act(start_time_ms: int) -> void:
	print(
		"CACTUS SYNC: third-act command received. Start = ",
		start_time_ms
	)
	# Remember this forever for this performance.
	active_third_act_start_time_ms = start_time_ms

	_wait_for_synced_third_act(start_time_ms)

func _wait_for_synced_third_act(start_time_ms: int) -> void:
	while game_started:
		var remaining_ms := (
			float(start_time_ms) - get_server_time_ms()
		)

		if remaining_ms <= 0.0:
			break

		await get_tree().create_timer(
			min(remaining_ms / 1000.0, 0.1)
		).timeout

	if not game_started:
		return

	var third_act_offset: float = (
		get_server_time_ms()
		- float(start_time_ms)
	) / 1000.0

	third_act_offset = maxf(
		0.0,
		third_act_offset
	)

	_begin_local_third_act(
		third_act_offset
	)

func _begin_local_third_act(
	offset_seconds: float = 0.0
) -> void:
	print(
		"CACTUS SYNC: starting migrant bird on peer ",
		multiplayer.get_unique_id(),
		" at server time ",
		get_server_time_ms(),
		" offset = ",
		offset_seconds
	)

	var experience := game.get_node_or_null(
		"ExperienceController"
	)

	if experience \
	and experience.has_method(
		"on_synced_third_act_start"
	):
		experience.call(
			"on_synced_third_act_start",
			offset_seconds
		)
# -------------------------
# PC MENU
# -------------------------

func _on_pc_host_pressed():
	# PC hosts the lobby, but does not spawn an XR player for itself.
	host_game(false)


func _on_pc_join_pressed(ip_address: String):
	join_game(ip_address)

func _on_stop_game_pressed():
	if not multiplayer.is_server():
		return

	stop_game.rpc()

# -------------------------
# VR MENU
# -------------------------

func _on_vr_host_pressed():
	# VR headset hosts and also counts as a player.
	host_game(true)


func _on_vr_join_pressed(ip_address: String):
	join_game(ip_address)


# -------------------------
# NETWORKING / LOBBY
# -------------------------

func host_game(include_host_as_player: bool):
	if network_started:
		return

	host_is_player = include_host_as_player

	enet_peer = ENetMultiplayerPeer.new()
	var error := enet_peer.create_server(PORT, MAX_CLIENTS)
	
	if error != OK:
		print("Could not start server: ", error)
		return

	multiplayer.multiplayer_peer = enet_peer
	network_started = true

	multiplayer.peer_connected.connect(_on_peer_connected)
	multiplayer.peer_disconnected.connect(remove_player)

	if include_host_as_player:
		_add_player_to_lobby(multiplayer.get_unique_id())
	else:
		pc_menu.show()

	if pc_menu.has_method("set_status"):
		pc_menu.set_status("Hosting on port " + str(PORT) + ". Waiting for headsets...")

	if pc_menu.has_method("set_hosting_mode"):
		pc_menu.set_hosting_mode()

	_update_lobby_display()
	_update_start_button()

	print("Hosting LAN game on port ", PORT)

	if include_host_as_player:
		print("Host is also a VR player.")
	else:
		print("PC is host only. Waiting for headsets to join.")


func _on_peer_connected(peer_id: int):
	print("HOST: peer connected: ", peer_id)
	print(
		"HOST: currently connected players before adding: ",
		connected_players
	)

	if enet_peer:
		enet_peer.refuse_new_connections = false

		print(
			"HOST: refuse_new_connections = ",
			enet_peer.refuse_new_connections
		)

	# Any newly connected/reconnected headset must sync again.
	time_synced_players.erase(peer_id)

	_add_player_to_lobby(peer_id)

	# Give the client connection a moment to fully settle.
	await get_tree().create_timer(0.25).timeout

	if multiplayer.get_peers().has(peer_id):
		print(
			"HOST: requesting fresh time sync from peer ",
			peer_id
		)

		force_time_resync.rpc_id(peer_id)

func _add_player_to_lobby(peer_id: int):
	if not connected_players.has(peer_id):
		connected_players.append(peer_id)

	print("Player joined lobby: ", peer_id)
	print("Connected players now: ", connected_players)

	if pc_menu and pc_menu.has_method("set_status"):
		pc_menu.set_status(
			"Player joined lobby.\n" +
			str(connected_players.size()) + " player(s) connected."
		)

	_update_lobby_display()
	_update_start_button()


func _update_lobby_display():
	if pc_menu and pc_menu.has_method("set_player_list"):
		pc_menu.set_player_list(connected_players)

func _get_current_player_ids() -> Array[int]:
	var ids: Array[int] = connected_players.duplicate()

	# If the PC is host-only, peer 1 is not a headset/player.
	if not host_is_player:
		ids.erase(1)

	return ids

func _update_start_button() -> void:
	if pc_menu == null or not pc_menu.has_method("set_start_enabled"):
		return

	var player_ids := _get_current_player_ids()
	var enough_players := (
		player_ids.size() >= minimum_players_to_start
	)

	var synced_count := 0

	for peer_id in player_ids:
		# PC host does not need client time sync.
		if peer_id == 1:
			synced_count += 1
			continue

		if time_synced_players.has(peer_id):
			synced_count += 1

	var all_synced := (
		synced_count == player_ids.size()
	)

	pc_menu.set_start_enabled(
		enough_players and all_synced
	)

	if not enough_players:
		if pc_menu.has_method("set_status"):
			pc_menu.set_status(
				"Waiting for players...\n" +
				str(player_ids.size()) +
				"/" +
				str(minimum_players_to_start)
			)

	elif not all_synced:
		if pc_menu.has_method("set_status"):
			pc_menu.set_status(
				"Players connected.\n" +
				"Waiting for time sync: " +
				str(synced_count) +
				"/" +
				str(player_ids.size())
			)

	else:
		if pc_menu.has_method("set_status"):
			pc_menu.set_status(
				"Players connected.\n" +
				"Time synced: " +
				str(synced_count) +
				"/" +
				str(player_ids.size()) +
				"\nReady to start."
			)

func _set_menu_status(text: String) -> void:
	if active_menu and active_menu.has_method("set_status"):
		active_menu.set_status(text)


func _set_join_enabled(enabled: bool) -> void:
	if active_menu and active_menu.has_method("set_join_enabled"):
		active_menu.set_join_enabled(enabled)


func _connect_client_signals() -> void:
	if not multiplayer.connected_to_server.is_connected(_on_connected_to_server):
		multiplayer.connected_to_server.connect(_on_connected_to_server)

	if not multiplayer.connection_failed.is_connected(_on_connection_failed):
		multiplayer.connection_failed.connect(_on_connection_failed)

	if not multiplayer.server_disconnected.is_connected(_on_server_disconnected):
		multiplayer.server_disconnected.connect(_on_server_disconnected)

func _start_auto_join() -> void:
	if not use_vr_menu:
		return

	if not auto_join_host:
		return

	if auto_join_loop_running:
		return

	auto_join_loop_running = true

	_set_join_enabled(false)

	while auto_join_host and use_vr_menu and not client_connected:

		if not network_started:
			_set_menu_status(
				"Looking for performance host...\n" +
				vr_join_ip
			)

			join_game(vr_join_ip)

		await get_tree().create_timer(
			auto_join_retry_seconds
		).timeout

	auto_join_loop_running = false


func join_game(ip_address: String):
	if network_started:
		print("Already trying to connect or already connected.")
		return

	ip_address = ip_address.strip_edges()
	join_attempt_id += 1
	var this_attempt_id := join_attempt_id

	if ip_address == "":
		print("No IP address entered.")
		_set_menu_status("No host IP address found.")
		_set_join_enabled(true)
		return

	_set_menu_status("Connecting to host...\n" + ip_address)
	_set_join_enabled(false)

	_connect_client_signals()

	enet_peer = ENetMultiplayerPeer.new()

	var error := enet_peer.create_client(ip_address, PORT)
	if error != OK:
		print("Could not create client: ", error)
		_set_menu_status("Could not create client.\nError: " + str(error))
		_set_join_enabled(true)
		return

	multiplayer.multiplayer_peer = enet_peer
	network_started = true

	print("Trying to join host at: ", ip_address)

	_check_join_timeout(this_attempt_id)

func _check_join_timeout(attempt_id: int) -> void:
	await get_tree().create_timer(
		auto_join_attempt_timeout
	).timeout

	# This timer belongs to an old connection attempt.
	if attempt_id != join_attempt_id:
		return

	if not network_started:
		return

	if multiplayer.multiplayer_peer == null:
		return

	if multiplayer.multiplayer_peer.get_connection_status() == \
			MultiplayerPeer.CONNECTION_CONNECTED:
		return

	print("Auto-join attempt timed out. Retrying...")

	_set_menu_status(
		"Host not found yet.\nRetrying automatically..."
	)

	_shutdown_network()

func _on_connected_to_server():
	client_connected = true

	print("Connected to server. Waiting for host to start the game.")

	_set_menu_status("Connected.\nSyncing time with server...")
	_set_join_enabled(false)

	await _sync_and_report_ready()
	
func _sync_and_report_ready() -> void:
	if multiplayer.is_server():
		return

	if time_sync_in_progress:
		print("TIME SYNC: already in progress.")
		return

	time_sync_in_progress = true

	var success := await sync_time_with_server()

	if not success:
		print("TIME SYNC: failed. Will wait for another sync request.")
		time_sync_in_progress = false
		return

	print("TIME SYNC: finished locally. Reporting ready to host.")

	for i in range(3):
		client_time_sync_ready.rpc_id(1)
		await get_tree().create_timer(0.25).timeout

	time_sync_in_progress = false

	_set_menu_status("Connected.\nWaiting for host to start...")
	
func _on_connection_failed() -> void:
	print("Connection failed. Auto-join will retry.")

	_shutdown_network()

	if auto_join_host and use_vr_menu:
		_set_menu_status(
			"Host not found yet.\nRetrying automatically..."
		)
		_set_join_enabled(false)
	else:
		_set_menu_status(
			"Connection failed.\nCheck Wi-Fi and host IP."
		)
		_set_join_enabled(true)
	
func _on_server_disconnected():
	network_started = false
	client_connected = false
	game_started = false
	performance_start_scheduled = false
	performance_run_id += 1
	
	print("Server disconnected.")
	if game and game.has_method("stop_game"):
		game.stop_game()

	_shutdown_network()

	if use_vr_menu:
		_return_to_vr_menu()
		if auto_join_host:
			_start_auto_join()
	else:
		game.hide()
		pc_menu.show()
		
	_set_menu_status("Disconnected from host.")
	_set_join_enabled(true)

func get_server_time_ms() -> float:
	if solo_mode:
		return Time.get_ticks_msec()

	if multiplayer.is_server():
		return Time.get_ticks_msec()

	return Time.get_ticks_msec() + server_time_offset_ms


func sync_time_with_server() -> bool:
	if multiplayer.is_server():
		return true

	time_sync_best_rtt_ms = INF
	server_time_offset_ms = 0.0

	for i in range(5):
		var client_send_ms := Time.get_ticks_msec()

		request_time_sync.rpc_id(
			1,
			client_send_ms
		)

		await get_tree().create_timer(0.15).timeout

	# Allow the final RPC response a little time to arrive.
	await get_tree().create_timer(0.25).timeout

	if time_sync_best_rtt_ms == INF:
		push_warning(
			"TIME SYNC: no valid response received from host."
		)
		return false

	print(
		"Best time sync RTT: ",
		time_sync_best_rtt_ms
	)

	print(
		"Estimated server offset ms: ",
		server_time_offset_ms
	)

	return true


@rpc("any_peer", "call_remote", "reliable")
func request_time_sync(client_send_ms: int) -> void:
	if not multiplayer.is_server():
		return

	var server_ms := Time.get_ticks_msec()
	var sender_id := multiplayer.get_remote_sender_id()

	receive_time_sync.rpc_id(sender_id, client_send_ms, server_ms)


@rpc("authority", "call_remote", "reliable")
func receive_time_sync(client_send_ms: int, server_ms: int) -> void:
	var client_receive_ms := Time.get_ticks_msec()
	var rtt_ms := client_receive_ms - client_send_ms

	var estimated_offset := float(server_ms) + (float(rtt_ms) / 2.0) - float(client_receive_ms)

	if rtt_ms < time_sync_best_rtt_ms:
		time_sync_best_rtt_ms = rtt_ms
		server_time_offset_ms = estimated_offset

	print("Time sync sample. RTT: ", rtt_ms, " offset: ", estimated_offset)


@rpc("any_peer", "call_remote", "reliable")
func client_time_sync_ready() -> void:
	if not multiplayer.is_server():
		return

	var peer_id := multiplayer.get_remote_sender_id()

	if not time_synced_players.has(peer_id):
		time_synced_players.append(peer_id)

	print("Client time synced: ", peer_id)
	print("Time synced players: ", time_synced_players)

	_update_start_button()
	
# -------------------------
# START GAME
# -------------------------

func _on_start_game_pressed():
	if not multiplayer.is_server():
		return

	var spawn_ids := _get_current_player_ids()

	if spawn_ids.size() < minimum_players_to_start:
		print("Not enough players yet: ", spawn_ids.size(), "/", minimum_players_to_start)
		return

	for peer_id in spawn_ids:
		if peer_id == 1:
			continue

		if not time_synced_players.has(peer_id):
			print("Cannot start yet. Player is not time-synced: ", peer_id)
			return

	var performance_start_time_ms := int(Time.get_ticks_msec() + PERFORMANCE_START_DELAY_MS)

	print("Starting game with players: ", spawn_ids)
	print("Shared performance start time: ", performance_start_time_ms)

	start_game.rpc(spawn_ids, performance_start_time_ms)


@rpc("authority", "call_local", "reliable")
func start_game(peer_ids: Array, performance_start_time_ms: int):
	print("START GAME RPC RECEIVED on peer: ", multiplayer.get_unique_id())
	print("Peer IDs received: ", peer_ids)
	print("Performance start time received: ", performance_start_time_ms)

	client_connected = true
	game_started = true
	
	active_performance_start_time_ms = performance_start_time_ms
	active_third_act_start_time_ms = -1
	
	performance_start_scheduled = false
	performance_run_id += 1
	cactus_ready_players.clear()
	third_act_start_scheduled = false
	cactus_barrier_id += 1
	var this_run_id: int = performance_run_id

	# Remove temporary menu rig first.
	_hide_menus()

	# Wait one frame so MenuXRPlayer is actually gone.
	await get_tree().process_frame

	game.show()

	if game.has_method("start_game"):
		game.start_game(peer_ids)
	else:
		print("Game node has no start_game() method.")

	# IMPORTANT: this must be outside the if/else.
	_start_performance_at_server_time(performance_start_time_ms, this_run_id)

func _start_performance_at_server_time(performance_start_time_ms: int, run_id: int) -> void:
	if performance_start_scheduled:
		return

	performance_start_scheduled = true

	print("Scheduling performance on peer: ", multiplayer.get_unique_id())

	while true:
		if run_id != performance_run_id or not game_started:
			performance_start_scheduled = false
			return

		var delay_ms: float = float(performance_start_time_ms) - get_server_time_ms()

		if delay_ms <= 0.0:
			break

		var wait_time: float = delay_ms / 1000.0

		if wait_time > 0.25:
			wait_time = 0.25

		await get_tree().create_timer(wait_time).timeout

	if run_id != performance_run_id or not game_started:
		performance_start_scheduled = false
		return

	var elapsed_seconds: float = (get_server_time_ms() - float(performance_start_time_ms)) / 1000.0

	if elapsed_seconds < 0.0:
		elapsed_seconds = 0.0

	print("Starting full performance on peer ", multiplayer.get_unique_id(), " with offset seconds: ", elapsed_seconds)

	if game and game.has_method("start_performance_at_offset"):
		game.start_performance_at_offset(elapsed_seconds)
	else:
		print("Game node has no start_performance_at_offset() method.")

@rpc("any_peer", "call_remote", "reliable")
func request_leave_lobby() -> void:
	if not multiplayer.is_server():
		return

	var peer_id := multiplayer.get_remote_sender_id()

	if peer_id == 0:
		return

	print("Player requested to leave lobby: ", peer_id)

	remove_player(peer_id)

	if multiplayer.multiplayer_peer:
		multiplayer.multiplayer_peer.disconnect_peer(peer_id)
	
func _on_exit_pressed() -> void:
	print("Exit pressed")

	if network_started:
		if multiplayer.is_server():
			_shutdown_network()
			_quit_app()
			return

		if multiplayer.multiplayer_peer:
			print("Client telling host it is leaving...")
			request_leave_lobby.rpc_id(1)

		await get_tree().create_timer(0.5).timeout

		_shutdown_network()

	_quit_app()

func _shutdown_network() -> void:
	# Invalidate any timeout belonging to an older attempt.
	join_attempt_id += 1
	
	if multiplayer.multiplayer_peer:
		multiplayer.multiplayer_peer.close()

	multiplayer.multiplayer_peer = null
	network_started = false


func _quit_app() -> void:
	get_tree().root.propagate_notification(NOTIFICATION_WM_CLOSE_REQUEST)
	get_tree().quit()
	
	
# -------------------------
# DISCONNECT
# -------------------------

func remove_player(peer_id: int):
	time_synced_players.erase(peer_id)
	
	if connected_players.has(peer_id):
		connected_players.erase(peer_id)
		print("Removed player/lobby peer: ", peer_id)
	else:
		print("Peer was already removed or not in lobby: ", peer_id)

	if game_started and game.has_method("remove_player"):
		game.remove_player(peer_id)
	
	# If a headset disconnects while the others are waiting
	# at the PH-014 barrier, re-check the remaining participants.
	if multiplayer.is_server() and game_started:
		_check_cactus_barrier()

	if pc_menu and pc_menu.has_method("set_status"):
		pc_menu.set_status("Player left lobby. Waiting for headsets...")

	_update_lobby_display()
	_update_start_button()

@rpc("authority", "call_local", "reliable")
func stop_game():
	print("STOP GAME received on peer: ", multiplayer.get_unique_id())

	# Cancel any delayed performance start that may still be waiting on a timer.
	performance_run_id += 1
	game_started = false
	performance_start_scheduled = false
	active_performance_start_time_ms = -1
	active_third_act_start_time_ms = -1
	client_connected = false
	
	# Reset/cancel any PH-014 cactus synchronisation state.
	cactus_ready_players.clear()
	third_act_start_scheduled = false
	cactus_barrier_id += 1

	if game and game.has_method("stop_game"):
		game.stop_game()

	connected_players.clear()
	time_synced_players.clear()
	
	# Export headset log BEFORE shutting down / returning to menu.
	if OS.has_feature("android"):
		export_headset_log()

	_shutdown_network()

	if use_vr_menu:
		_return_to_vr_menu()
		if auto_join_host:
			_start_auto_join()
	else:
		game.hide()
		pc_menu.show()

		if pc_menu.has_method("set_idle_mode"):
			pc_menu.set_idle_mode()

		_update_lobby_display()
		_update_start_button()

		if pc_menu.has_method("set_status"):
			pc_menu.set_status("Experience stopped. Press Host to start again.")

@rpc("authority", "call_remote", "reliable")
func force_time_resync() -> void:
	if multiplayer.is_server():
		return

	print("TIME SYNC: host requested fresh synchronization.")

	await _sync_and_report_ready()

func _return_to_vr_menu() -> void:
	if is_instance_valid(menu_xr):
		_enable_tree_processing(menu_xr)
		menu_xr.show()

		var menu_player = menu_xr.get_node_or_null("MenuXRPlayer")
		if menu_player and menu_player is XROrigin3D:
			menu_player.current = true

	if auto_join_host and use_vr_menu:
		_set_menu_status("Looking for performance host...")
		_set_join_enabled(false)
	else:
		_set_menu_status("Experience stopped.\nPress Join to reconnect.")
		_set_join_enabled(true)

func export_headset_log() -> void:
	var source_path := "user://logs/godot.log"

	if not FileAccess.file_exists(source_path):
		print("LOG EXPORT: godot.log does not exist.")
		return

	var downloads_dir := OS.get_system_dir(
		OS.SYSTEM_DIR_DOWNLOADS
	)

	if downloads_dir.is_empty():
		print("LOG EXPORT: Downloads directory unavailable.")
		return

	var timestamp := Time.get_datetime_string_from_system()
	timestamp = timestamp.replace(":", "-")

	var destination_path := downloads_dir.path_join(
		"ghadni_hajja_log_" + timestamp + ".txt"
	)

	var contents := FileAccess.get_file_as_string(
		source_path
	)

	var file := FileAccess.open(
		destination_path,
		FileAccess.WRITE
	)

	if file == null:
		print(
			"LOG EXPORT FAILED: ",
			FileAccess.get_open_error()
		)
		return

	file.store_string(contents)
	file.close()

	print(
		"LOG EXPORTED TO: ",
		destination_path
	)
