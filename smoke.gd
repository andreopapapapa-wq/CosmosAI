extends SceneTree

func _initialize():
	call_deferred("run_flight")

func run_flight():
	var game = load("res://main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	if not game.has_method("launch"):
		quit(1)
		return
	game.launch()
	game.stage()
	game.thr = 1.0
	var start: float = game.py
	for i in 100:
		game._process(.02)
	assert(game.py > start and game.vel.y > 0.0)
	game.stage()
	assert(game.act == 2 and not game.debris.is_empty())
	game._process(.02)
	var count: int = game.debris.size()
	game.explode("TEST")
	game._process(.02)
	assert(game.wreck and game.debris.size() > count)
	print("FLIGHT_OK")
	quit()
