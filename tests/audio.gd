extends SceneTree

var failed=false

func check(ok,label):
	if not ok:
		failed=true
		printerr("FAIL: ",label)
	else:print("PASS: ",label)

func _initialize():
	run.call_deferred()

func run():
	var rec=AudioEffectRecord.new()
	AudioServer.add_bus_effect(0,rec)
	rec.set_recording_active(true)
	var battle=load("res://battle.tscn").instantiate()
	root.add_child(battle)
	battle.set_process_input(false)
	var mix=battle.sound
	await create_timer(2.4).timeout
	check(mix.music[0].playing and not mix.music[1].playing,"menu track")
	battle.action("story")
	await create_timer(0.8).timeout
	check(is_equal_approx(mix.music[0].volume_db,-24.0),"softer story music")
	battle.action("skip")
	battle.start(true)
	var sim=battle.sim
	battle.camera(Vector2(1180,360))
	await create_timer(2.1).timeout
	check(not mix.music[0].playing and mix.music[1].playing,"battle crossfade")
	var normal=mix.music[1].volume_linear
	check(is_equal_approx(mix.music[1].volume_db,-22.0),"battle music gain")
	await create_timer(3.8).timeout
	check(mix.last.has("arrow") and mix.last.has("steel"),"arrows and swords triggered in battle")
	var h=sim.heroes[0]
	sim.cast(0,1,h.pos+Vector2(80,0))
	await create_timer(1.1).timeout
	check(mix.last.has("fire"),"Jeanne flame spell")
	sim.cast(2,1,Vector2.ZERO)
	await create_timer(1.5).timeout
	check(mix.last.has("heal"),"healing")
	h.fury=100
	sim.cast(0,2,h.pos+Vector2(80,0))
	await create_timer(1.25).timeout
	check(mix.music[1].volume_linear<normal*0.35 and mix.last.has("blast"),"ultimate ducks BGM")
	await create_timer(2.4).timeout
	battle.pause_game()
	await create_timer(0.3).timeout
	check(is_equal_approx(mix.music[1].volume_linear,normal*0.4),"pause ducks BGM")
	battle.action("music")
	check(not mix.music[1].playing and mix.enabled,"music-only mute")
	battle.action("sound")
	mix.play("steel")
	check(not mix.players["steel"].playing and not mix.enabled,"master mute")
	await create_timer(0.3).timeout
	rec.set_recording_active(false)
	var wav=rec.get_recording()
	AudioServer.remove_bus_effect(0,AudioServer.get_bus_effect_count(0)-1)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://test-output"))
	check(wav.get_length()>0 and wav.save_to_wav("res://test-output/battle-mix.wav")==OK,"record internal game audio")
	quit(1 if failed else 0)
