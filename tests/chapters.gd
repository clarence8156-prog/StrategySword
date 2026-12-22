extends SceneTree
const Story=preload("res://game/prologue.gd")
const Book=preload("res://game/chronicle.gd")
var b
var failed=false

func _initialize():
	run.call_deferred()

func check(value,label):
	if value:print("PASS: ",label)
	else:
		printerr("FAIL: ",label)
		failed=true

func snap(name):
	b.queue_redraw()
	b.hud.queue_redraw()
	await process_frame
	await RenderingServer.frame_post_draw
	var err=root.get_texture().get_image().save_png("res://test-output/campaign/"+name+".png")
	if err!=OK:failed=true

func press(k):
	var e=InputEventKey.new()
	e.keycode=k
	e.pressed=true
	b._input(e)

func finish():
	for j in 16:
		if b.screen!="story":return
		b.spoken=999
		b.next_line()
		if b.dialogue==0:return

func run():
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://test-output/campaign"))
	b=load("res://battle.tscn").instantiate()
	var test_record="user://test-chronicle-%d-%d.cfg"%[OS.get_process_id(),Time.get_ticks_usec()]
	b.record_path=test_record
	root.add_child(b)
	b.sound.enabled=false
	b.set_process_input(false)
	b.set_process(false)
	b.pointer=Vector2(820,432)
	b._process(0.05)
	await snap("title")
	press(KEY_C)
	press(KEY_3)
	await snap("chapters")
	check(b.screen=="chapters" and b.selected_chapter==3,"select chapter")
	press(KEY_ENTER)
	press(KEY_ESCAPE)
	check(b.screen=="battle" and b.chapter==3,"skip enters selected battle")
	b.action("title")
	b.action("story")
	for n in range(1,7):
		check(b.chapter==n and b.screen=="story" and b.section=="open","opening "+str(n))
		var valid=true
		var script_lines=Book.OPEN[n-1]+Book.CLOSE[n-1]+Book.AFTER.get(n,[])
		if n==2:script_lines+=Book.RETURNING
		for line in script_lines:
			if line[0]!="旁白" and Story.portrait_for(line[0])==null:valid=false
			if line[1].length()>70:valid=false
		check(valid,"dialogue portraits and length "+str(n))
		b.dialogue=[1,2,1,1,1,4][n-1]
		b.spoken=999
		await snap("story"+str(n))
		finish()
		check(b.chapter==n and b.screen=="battle" and not b.sim.started,"deployment "+str(n))
		b._process(0.05)
		if n>=3:press(KEY_4 if n>=5 else KEY_3)
		await snap("map"+str(n))
		if n>=3:check(b.group==(3 if n>=5 else 2),"new hero selectable "+str(n))
		press(KEY_F)
		var s=b.sim
		check(s.started,"start "+str(n))
		if n==2:
			check(s.group_units(1,0).is_empty() and not s.can_cast(2,0),"allies away")
			for i in 405:
				b._process(0.1)
				if b.screen=="story":break
			var elapsed=s.elapsed
			b._process(0.09)
			check(b.section=="return" and b.screen=="story" and elapsed==s.elapsed and s.heroes[1].hp>0,"midbattle story freezes sim")
			b.spoken=999
			await snap("return")
			press(KEY_ESCAPE)
			check(b.screen=="battle" and b.sim==s and s.elapsed==elapsed,"resume after arrival")
		if n>=3:
			var h=s.heroes[b.group]
			for k in 3:
				h.fury=100
				var p=h.pos+Vector2(75,20)
				var foe=s.spawn(1,0,p)
				if n==3 and k==2:p=h.pos
				check(s.cast(b.group,k,p),"cast "+s.SKILLS[s.role(b.group)][k])
				for i in 17:b._process(0.05)
				check(h.casting<=0 and h.chosen==k,"spell resolves")
				if k==1:await snap("companion"+str(n))
				foe.hp=0
		s.outcome=1
		s.reason="胜利"
		b.record_victory()
		await snap("win"+str(n))
		press(KEY_ENTER)
		check(b.section=="close" and b.screen=="story","epilogue "+str(n))
		b.spoken=999
		if n==6:await snap("ending")
		finish()
	check(b.cleared.size()==6 and b.screen=="chapters","campaign finishes and returns to chapter book")
	var cfg=ConfigFile.new()
	check(cfg.load(test_record)==OK and cfg.get_value("campaign","cleared",[])==[1,2,3,4,5,6],"completion marks saved")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(test_record))
	b.record_path=""
	press(KEY_5)
	press(KEY_F)
	check(b.chapter==5 and b.screen=="battle","direct deployment")
	b.sim.outcome=-1
	press(KEY_ENTER)
	check(b.chapter==5 and not b.sim.outcome,"retry same chapter")
	b.action("chapters")
	press(KEY_2)
	press(KEY_ENTER)
	press(KEY_ESCAPE)
	press(KEY_F)
	for i in 410:b._process(0.1)
	check(b.sim.mission.returned and b.screen=="battle","skip keeps reinforcements without interlude")
	quit(1 if failed else 0)
