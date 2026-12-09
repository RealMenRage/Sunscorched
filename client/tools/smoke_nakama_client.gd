extends SceneTree
## Headless smoke for NakamaClient REST transport.
## Run (with local compose up for live path):
##   godot --headless --path client --script res://tools/smoke_nakama_client.gd
## Env:
##   NAKAMA_SMOKE_OFFLINE=1  — force stub transport (no server)
##   NAKAMA_HOST / NAKAMA_PORT — override defaults

const HEALTH_RPC := "rpc_health"


func _initialize() -> void:
	var failed: int = 0
	await process_frame

	var client: Node = Engine.get_main_loop().root.get_node_or_null("NakamaClient")
	if client == null:
		# Autoload may not be ready for --script entry; instance the facade.
		client = load("res://core/net/nakama_client.gd").new()
		root.add_child(client)
		await process_frame

	var offline_env: String = OS.get_environment("NAKAMA_SMOKE_OFFLINE")
	var host: String = OS.get_environment("NAKAMA_HOST")
	var port_env: String = OS.get_environment("NAKAMA_PORT")
	if host.is_empty():
		host = "127.0.0.1"
	var port: int = 7350
	if not port_env.is_empty():
		port = int(port_env)

	client.configure(host, port, "http", "defaultkey")
	client.offline_fallback = false

	if offline_env == "1":
		client.transport = "stub"
		var stub_session: Dictionary = await client.connect_session("smoke-device-offline")
		if not stub_session.get("ok", false) or not stub_session.get("stub", false):
			push_error("smoke_nakama: stub session failed %s" % stub_session)
			failed += 1
		var stub_rpc: Dictionary = await client.rpc_call(HEALTH_RPC, {})
		if not stub_rpc.get("ok", false) or not stub_rpc.get("stub", false):
			push_error("smoke_nakama: stub rpc failed %s" % stub_rpc)
			failed += 1
		if failed > 0:
			quit(1)
			return
		print("smoke_nakama: OK offline stub")
		quit(0)
		return

	client.transport = "http_rest"
	var session: Dictionary = await client.connect_session("smoke-device-live")
	if not session.get("ok", false):
		push_error("smoke_nakama: live session failed %s (is docker compose up?)" % session)
		failed += 1
		quit(1)
		return
	if session.get("stub", false):
		push_error("smoke_nakama: expected live session, got stub")
		failed += 1
		quit(1)
		return

	var health: Dictionary = await client.rpc_call(HEALTH_RPC, {})
	if health.get("ok", false):
		var cell: String = str(health.get("cell_id", ""))
		if cell.is_empty():
			var payload: Variant = health.get("payload")
			if typeof(payload) == TYPE_DICTIONARY:
				cell = str(payload.get("cell_id", ""))
		if cell == "c01":
			print("smoke_nakama: rpc_health cell_id=c01")
		elif cell.is_empty():
			push_warning("smoke_nakama: rpc_health ok but no cell_id")
		else:
			push_error("smoke_nakama: unexpected cell_id %s" % health)
			failed += 1
	elif int(health.get("status", 0)) == 404:
		# Empty modules/ dir: custom RPCs absent until sunscorch.so is built.
		print("smoke_nakama: rpc_health not registered (modules empty) — session path OK")
	else:
		push_error("smoke_nakama: rpc_health failed %s" % health)
		failed += 1

	if str(session.get("user_id", "")).is_empty():
		push_error("smoke_nakama: missing user_id on live session")
		failed += 1

	client.disconnect_session()
	if client.is_connected_session():
		push_error("smoke_nakama: still connected after disconnect")
		failed += 1

	if failed > 0:
		push_error("smoke_nakama: FAILED (%d)" % failed)
		quit(1)
		return
	print("smoke_nakama: OK live user_id=%s" % str(session.get("user_id", "")))
	quit(0)
