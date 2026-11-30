extends SceneTree

func _init() -> void:
	call_deferred("_run")

func _run() -> void:
	var menu: Control = preload("res://scripts/ui/run_pause.gd").new()
	root.add_child(menu)
	assert(not menu.visible and not paused)
	menu.call("open_pause")
	assert(menu.visible and paused)
	menu.call("resume")
	assert(not menu.visible and not paused)
	paused = true
	menu.call("open_pause")
	assert(not menu.visible and paused)
	menu.call("resume")
	assert(paused)
	paused = false
	print("TEST RUN PAUSE PASSED")
	quit(0)
