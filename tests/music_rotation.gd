extends SceneTree

var failures = 0

func check(ok: bool, label: String):
	if not ok:
		failures += 1
		printerr("FAIL: ",label)

func _initialize():
	call_deferred("run")

func run():
	var sound = load("res://scripts/sound.gd").new()
	root.add_child(sound)
	await process_frame
	sound.set_process(false)
	var seen = {}
	var previous = -1
	for i in range(30):
		var next = sound.next_gameplay_track()
		check(next>=1 and next<=3 and next!=previous,"shuffle without repeats")
		seen[next] = true
		previous = next
	check(seen.size()==3,"all gameplay tracks included")
	for i in range(4): check(sound.tracks[i].stream.get_length()>10,"track length %d" % i)
	sound.target = 1
	sound.shuffle_gameplay = true
	sound._process(0.1)
	var first = sound.current_track
	check(first>0,"gameplay starts")
	sound.tracks[first].stop()
	sound._process(0.1)
	check(sound.current_track!=first,"automatic advance")
	sound.target = 0
	sound._process(1.5)
	check(sound.current_track==0,"menu music restored")
	sound.stop_all()
	await create_timer(0.2).timeout
	sound.queue_free()
	await process_frame
	print("Music failures: ",failures)
	quit(1 if failures else 0)
