extends SceneTree
# Run with a real renderer. Keep the normal physics clock, cap and adaptive scale.
#   godot --path . --script tests/benchmark_cup.gd -- --test --seconds=900
func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var duration := 900
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--seconds="): duration = maxi(1, int(arg.trim_prefix("--seconds=")))
	var game = load("res://main.tscn").instantiate()
	root.add_child(game)
	game.demo = true
	game.stop_audio()
	game.tv = true
	game.mobile = false
	game.player_count = 4
	game.tv_native_resolution = false
	game.tv_balanced_resolution = true
	game.low_detail = false
	game.game_speed = 4
	game.surprise_mode = true
	game.cooperative = false
	game.level = 0
	game.difficulty = 1
	root.size = Vector2i(1920,1080)
	game.start_race()
	await process_frame
	var start := Time.get_ticks_usec()
	var stamp := start
	var prev := start
	var frames := 0
	var races := 0
	var samples: Array[int] = []
	var total_us := 0
	var missed := 0
	var changes := 0
	var last_size := root.content_scale_size
	print("PANEL ",DisplayServer.screen_get_refresh_rate()," cap=",Engine.max_fps," initial=",last_size)
	while prev - start < duration * 1000000:
		if game.state == "finish":
			game.advance_adventure()
			races += 1
		if game.state == "countdown":
			game.state = "racing"
			game.clear_modal()
		if game.state != "racing":
			push_error("Unexpected state " + str(game.state))
			quit(1)
			return
		for i in 4:
			var p: Dictionary = game.model.players[i]
			p.ink = 2.0
			p.ink_seed = 72 + i
			p.shield = 2.0
			p.magnet = 2.0
			if frames % 60 == 0:
				game.stages[i].item_effect(i)
				game.stages[i].burst(p.p)
		await process_frame
		var now := Time.get_ticks_usec()
		var us := now - prev
		prev = now
		if last_size != root.content_scale_size:
			changes += 1
			last_size = root.content_scale_size
		# Include the first draw and round transitions in the overall rate.
		frames += 1
		total_us += us
		if us > 16667: missed += 1
		samples.append(us)
		if now - stamp >= 60000000 or now - start >= duration * 1000000:
			samples.sort()
			print(JSON.stringify({"seconds":roundi((now-start)/1e6), "races":races, "fps":samples.size()*1e6/(now-stamp),
				"p95_ms":samples[ceili(samples.size()*0.95)-1]/1000.0, "static_mb":OS.get_static_memory_usage()/1048576.0,
				"nodes":get_node_count(),"pixels":root.content_scale_size}))
			stamp = now
			samples.clear()
	print("CUP_BENCH frames=",frames," races=",races," fps=",frames*1e6/total_us," over_budget_pct=",100.0*missed/frames," resizes=",changes)
	game.queue_free()
	await process_frame
	await process_frame
	quit()
