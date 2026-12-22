extends SceneTree

var b
var failed=false
var frames=""

func _initialize():
	frames=OS.get_environment("STRATEGYSWORD_CAPTURE_DIR")
	run.call_deferred()

func snap(name):
	await process_frame
	await RenderingServer.frame_post_draw
	var err=root.get_texture().get_image().save_png(name+".png")
	if err!=OK:failed=true

func run():
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://test-output/magic"))
	b=load("res://battle.tscn").instantiate()
	root.add_child(b)
	b.set_process_input(false)
	b.sound.enabled=false
	b.set_process(false)
	b.reset()
	b._process(0.016)
	b.pointer=Vector2(843,463)
	await snap("res://test-output/command")
	for g in 3:
		for k in 3:
			b.reset()
			b.select(g)
			var sim=b.sim
			sim.started=true
			var h=sim.heroes[g]
			h.fury=100
			if g==2:
				h.hp-=500
				for a in sim.group_units(2,2):a.hp-=190
			b.zoom=1.12
			b.camera(h.pos+Vector2(165,15))
			var dest=h.pos+Vector2(210,-12)
			if k==0 and g==2:dest=sim.group_units(2,2)[1].pos
			if g==0 or (g==2 and k==2):
				for j in 4:sim.spawn(1,j%3,dest+Vector2(j%2,j/2)*42)
			b.pointer=b.to_global(dest)
			if not sim.is_self(g,k):
				b.skill(k)
				b._process(0.015)
				if g==0 and k==1:await snap("res://test-output/targeting")
				b.aiming=-1
			if not sim.cast(g,k,dest):
				failed=true
				printerr("FAIL: cast ",g,k)
				continue
			b.pointer=Vector2(1144,477)
			for i in 54:
				b._process(0.05)
				if frames!="":
					var name=frames.path_join("cast-%04d"%((g*3+k)*54+i))
					if not FileAccess.file_exists(name+".png"):await snap(name)
				if i==10 and k==2:await snap("res://test-output/magic/windup%d"%g)
				if i==21:
					if not sim.fx.any(func(f):return f.kind=="spell" and f.spell==3*g+k):
						failed=true
						printerr("FAIL: missing skill effect ",g,k)
					await snap("res://test-output/magic/spell%d%d"%[g,k])
			if h.casting>0 or h.chosen!=k:failed=true
			print("PASS: ",sim.SKILLS[g][k])
	quit(1 if failed else 0)
