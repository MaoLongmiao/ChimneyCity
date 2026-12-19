extends SceneTree
func _initialize():
	var host=preload("res://logic.gd").new()
	if not host.launch():
		quit(1)
		return
	var cases={
		"proof 0":[0,0,0,0,0],
		"redirect 0":[0,0,0,0,0,7,7],
		"boom 0":[0,0,0,0,0,2,3],
		"spell 0":[0,0,0,0,0,6],
		"alarm 0":[0,0,0,0,0,2],
		"vent 0":[0,0,0,0,0,3],
		"cut 0":[0,0,0,0,0,3],
		"leave 0":[0,0,0,0,0,1,7],
		"protect 0":[1,0,2,0,0,4],
		"shortcut 0":[-3,-1,0,0,0,7],
		"fake 0":[0,0,0,0,1,0],
		"pay 1":[0,0,0,0,1,0],
		"pay 0":[0,0,0,1,1,0]
	}
	for key in cases:
		if host.numbers("plot "+key)!=cases[key]:
			push_error("Campaign result mismatch: "+key)
			host.stop()
			quit(1)
			return
	host.stop()
	print("PASS: C# campaign choices and clock effects")
	quit()
