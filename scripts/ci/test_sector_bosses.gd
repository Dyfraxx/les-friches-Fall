extends SceneTree

func _init() -> void:
	call_deferred("_run")

func _run() -> void:
	var state: Node = root.get_node("RunState")
	var scene: PackedScene = load("res://scenes/actors/boss_vampire_lord.tscn")
	var names: Array[String] = ["Le Collecteur", "Le Broyeur", "Le Contremaître", "Le Dérailleur", "L'Avaleur", "Le Préfet", "Le Régulateur", "La Racine"]
	for sector: int in range(8):
		state.set("selected_sector", sector)
		var boss: BossVampireLord = scene.instantiate() as BossVampireLord
		root.add_child(boss)
		boss.set_physics_process(false)
		assert(boss.boss_name == names[sector])
		assert(boss.hp == boss.max_hp)
		var pattern: Array[Vector2] = boss.attack_pattern(Vector2(350, 50))
		var counts: Array[int] = [1, 1, 3, 3, 3, 2, 4, 3]
		assert(pattern.size() == counts[sector])
		boss.free()
	state.set("selected_sector", 0)
	print("TEST SECTOR BOSSES PASSED")
	quit(0)
