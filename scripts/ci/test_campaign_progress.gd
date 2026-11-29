extends SceneTree

const SaveScript = preload("res://scripts/autoload/save_manager.gd")

func _init() -> void:
	call_deferred("_run")

func _run() -> void:
	var save := SaveScript.new()
	save.save_path = "user://campaign_ci_test.cfg"
	save.reset_to_defaults()
	assert(save.record_sector_clear(0))
	assert(not save.record_sector_clear(0))
	assert(not save.record_sector_clear(8))
	for sector: int in range(1, 8):
		assert(save.record_sector_clear(sector))
	save.reset_to_defaults()
	assert(save.load_data())
	assert(save.cleared_sectors.size() == 8)
	DirAccess.remove_absolute(save.save_path)
	save.free()
	print("CAMPAIGN PROGRESS PASSED")
	quit(0)
