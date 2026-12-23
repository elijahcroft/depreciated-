extends SceneTree
## How long each part of sfx.gd's startup takes.

func _initialize() -> void:
	for run in 3:
		var sfx: Node = load("res://scripts/sfx.gd").new()
		var t := [Time.get_ticks_usec()]
		sfx._build_loops()
		t.append(Time.get_ticks_usec())
		sfx._build_shots()
		t.append(Time.get_ticks_usec())
		var later := []
		while not sfx._unbuilt.is_empty():
			var from := Time.get_ticks_usec()
			sfx._unbuilt.pop_front().call()
			later.append((Time.get_ticks_usec() - from) / 1000)
		var bytes := 0
		for key: String in sfx.streams:
			bytes += sfx.streams[key].data.size()
		print("loops %d ms  shots %d ms  then per frame %s ms  data %d KB" % [(t[1] - t[0]) / 1000, (t[2] - t[1]) / 1000, later, bytes / 1024])
		sfx.free()
	quit()
