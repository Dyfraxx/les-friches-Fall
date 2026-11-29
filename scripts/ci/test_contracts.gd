extends SceneTree

func _init() -> void:
	call_deferred("_run")

func _run() -> void:
	var state: Node = root.get_node("RunState")
	state.call("reset")
	for i in range(24):
		state.call("register_elimination")
	assert(state.get("gold") == 0)
	state.call("register_elimination")
	assert(state.get("gold") == 5)
	for i in range(95):
		state.call("register_elimination")
	assert(state.get("gold") == 35)
	assert(state.get("contracts_completed") == 3)
	state.call("register_elimination")
	assert(state.get("gold") == 35)
	state.call("reset")
	assert(state.get("contracts_completed") == 0 and state.get("kills") == 0 and state.get("gold") == 0)
	print("TEST CONTRACTS PASSED")
	quit(0)
