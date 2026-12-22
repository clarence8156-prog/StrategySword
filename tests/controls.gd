extends SceneTree
const Story=preload("res://game/prologue.gd")
var scene
var failed=false

func _initialize():
	run.call_deferred()

func check(ok,description):
	if not ok:
		printerr("FAIL: ",description)
		failed=true
	else: print("PASS: ",description)

func button_event(p,button,down,ctrl=false,shift=false):
	var e=InputEventMouseButton.new()
	e.position=p
	e.button_index=button
	e.pressed=down
	e.ctrl_pressed=ctrl
	e.shift_pressed=shift
	scene._input(e)

func move_mouse(p):
	var e=InputEventMouseMotion.new()
	e.relative=p-scene.pointer
	e.position=p
	scene._input(e)

func mouse(p,button=MOUSE_BUTTON_LEFT,ctrl=false,shift=false):
	for down in [true,false]:
		button_event(p,button,down,ctrl,shift)

func drag_mouse(start,end,button=MOUSE_BUTTON_LEFT):
	button_event(start,button,true)
	move_mouse(end)
	button_event(end,button,false)

func key(k):
	var e=InputEventKey.new()
	e.keycode=k
	e.pressed=true
	scene._input(e)

func snapshot(id):
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://test-output/"+id+".png")

func run():
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://test-output"))
	scene=load("res://battle.tscn").instantiate()
	scene.record_path=""
	root.add_child(scene)
	# Only the scripted key/mouse events drive this run, regardless of desktop cursor position.
	scene.set_process_input(false)
	scene.sound.enabled=false
	await create_timer(0.4).timeout
	await snapshot("title")
	key(KEY_DOWN)
	await snapshot("quick")
	check(scene.title_index==1,"title keyboard focus")
	key(KEY_ENTER)
	check(scene.screen=="battle","quick deployment from keyboard")
	scene.action("title")
	await snapshot("menu_return")
	var motion=InputEventMouseMotion.new()
	motion.position=Vector2(300,620)
	scene._input(motion)
	check(scene.title_index==2,"mouse hover selects manual")
	mouse(Vector2(300,620))
	await snapshot("guide")
	check(scene.screen=="guide","title menu")
	key(KEY_ESCAPE)
	key(KEY_ENTER)
	key(KEY_SPACE)
	key(KEY_SPACE)
	key(KEY_SPACE)
	await snapshot("story")
	check(scene.screen=="story" and scene.dialogue==1 and not scene.sim.started,"prologue")
	key(KEY_LEFT)
	check(scene.dialogue==0,"previous line")
	key(KEY_ESCAPE)
	await snapshot("deploy")
	check(scene.screen=="battle","skip story")
	await check_story_skip()
	scene.action("title")
	await snapshot("menu")
	mouse(Vector2(330,460))
	for line in Story.LINES.size():
		scene.spoken=999
		key(KEY_ENTER)
	check(scene.screen=="battle" and not scene.sim.started,"story through to deployment")
	await snapshot("deployment")
	key(KEY_1)
	scene.zoom_at(Vector2(720,363),2)
	scene.focus_hero()
	await snapshot("jeanne")
	key(KEY_HOME)
	await snapshot("overview")
	await route_controls()
	await mouse_controls()
	scene.reset()
	key(KEY_HOME)
	await snapshot("route_reset")
	mouse(scene.MINI.end-Vector2(12,20))
	check(scene.view.y>576,"mini-map camera")
	mouse(scene.MINI.position+Vector2(90,48),MOUSE_BUTTON_RIGHT)
	check(scene.sim.heroes[0].ordered,"mini-map command")
	scene.reset()
	await snapshot("reset")
	key(KEY_4)
	key(KEY_G)
	scene.zoom_at(Vector2(720,363),2)
	scene.focus_hero()
	scene.pointer=Vector2(1110,375)
	await snapshot("riders")
	check(scene.selected().size()==3 and scene.selected()[0].kind==6,"cavalry selection")
	mouse(Vector2(1162,407),MOUSE_BUTTON_RIGHT)
	scene.sim.started=true
	scene.sim.advance(true)
	for i in 28:scene.sim.step(0.05)
	await snapshot("charge")
	check(scene.selected().any(func(u):return u.riding),"active charge on screen")
	key(KEY_Z)
	check(scene.sim.forms[3]==0,"shield formation")
	scene.reset()
	await snapshot("ready")
	var sim=scene.sim
	mouse(scene.to_global(sim.heroes[0].pos))
	mouse(scene.to_global(Vector2(1190,300)),MOUSE_BUTTON_RIGHT)
	check(scene.mode==1 and sim.heroes[0].ordered and not sim.group_units(0,2)[0].ordered,"hero command")
	mouse(scene.to_global(sim.group_units(0,2)[0].pos))
	mouse(scene.to_global(Vector2(1340,300)),MOUSE_BUTTON_RIGHT)
	check(scene.mode==2 and scene.selected().size()==1 and sim.group_units(0,2).filter(func(u):return u.ordered).size()==1,"single soldier command")
	key(KEY_TAB)
	mouse(scene.to_global(Vector2(1400,399)),MOUSE_BUTTON_RIGHT,true)
	check(scene.selected().size()==4 and sim.group_units(0,2).all(func(u):return u.ordered),"soldier group command")
	key(KEY_2)
	mouse(scene.to_global(Vector2(1200,852)),MOUSE_BUTTON_RIGHT)
	check(sim.group_units(1,0).all(func(u):return u.lane==1),"squad routing")
	key(KEY_A)
	check(scene.selected().size()==18,"select army")
	scene.reset()
	sim=scene.sim
	mouse(Vector2(1320,743))
	check(sim.started and sim.heroes[0].ordered,"deploy and attack")
	sim.hurt(sim.bases[1],1000,sim.heroes[0])
	check(sim.bases[1].hp==sim.bases[1].cap,"locked castle")
	for attempt in 5:
		key(KEY_SPACE)
		scene._process(0.1)
		check(scene.paused>0 and sim.elapsed==0,"tactical pause "+str(attempt+1))
		key(KEY_SPACE)
		check(scene.paused==0,"resume "+str(attempt+1))
	mouse(scene.hud.buttons["pause"].get_center())
	check(scene.paused==15.0,"pause button after five keyboard pauses")
	for tick in 151:scene._process(0.1)
	check(scene.paused==0,"pause expires after 15 seconds")
	mouse(scene.hud.buttons["pause"].get_center())
	check(scene.paused==15.0,"immediate pause after timeout")
	mouse(scene.hud.buttons["pause"].get_center())
	check(scene.paused==0,"resume button")
	key(KEY_R)
	await snapshot("supply")
	mouse(Vector2(1060,612))
	check(sim.group_units(0,2).size()==7 and sim.points==4 and sim.reinforce_cd>0,"reinforcements")
	for i in 150:sim.step(0.05)
	scene.camera(sim.heroes[0].pos)
	key(KEY_W)
	check(scene.aiming==1,"skill targeting")
	scene.pointer=scene.to_global(sim.heroes[0].pos+Vector2(105,0))
	await snapshot("battle")
	mouse(scene.pointer)
	check(sim.heroes[0].casting>0,"skill cast")
	for i in 18:sim.step(0.05)
	check(sim.heroes[0].cd[1]>0 and not sim.can_cast(0,1),"cooldown")
	key(KEY_H)
	await snapshot("help")
	check(scene.menu=="help","help")
	key(KEY_ESCAPE)
	sim.hurt(sim.towers[1][0],5000,sim.heroes[0])
	sim.hurt(sim.bases[1],8000,sim.heroes[0])
	await snapshot("finish")
	check(sim.outcome==1,"victory")
	mouse(Vector2(620,535))
	check(not scene.sim.started and scene.sim.outcome==0 and scene.sim.points==6,"restart")
	scene.start(true)
	scene.sim.elapsed=239.99
	scene.sim.step(0.05)
	check(scene.sim.outcome==-1,"time limit")
	quit(1 if failed else 0)

func check_story_skip():
	for i in Story.LINES.size():
		scene.action("story")
		for j in i:
			scene.spoken=999
			key(KEY_ENTER)
		var speaker=Story.LINES[i][0]
		var face=Story.portrait_for(speaker)
		var expected=["","Jeanne","","Lancelot","Aela","Jeanne","Lancelot","Jeanne"][i]
		var matches=face==null if expected=="" else (face!=null and Story.AVATARS[speaker]==expected)
		check(scene.dialogue==i and matches,"portrait on line "+str(i+1))
		if i%2:scene.action("autoline")
		scene.spoken=Story.LINES[i][1].length() if i in [0,3,4,7] else 0
		if i in [0,3,4,7]:await snapshot("story_"+str(i+1))
		else:await RenderingServer.frame_post_draw
		check(scene.hud.at(Story.SKIP_RECT.get_center())=="skip","skip visible on line "+str(i+1))
		mouse(Story.SKIP_RECT.get_center())
		check(scene.screen=="battle" and not scene.sim.started and not scene.auto_read and scene.drag.is_empty(),"one click skips all from line "+str(i+1))

func route_controls():
	var game=scene.sim
	var first=game.heroes[0]
	mouse(scene.to_global(first.pos))
	for p in [Vector2(985,235),Vector2(1200,300),Vector2(1430,386),Vector2(1640,290)]:
		mouse(scene.to_global(p),MOUSE_BUTTON_RIGHT)
	check(first.road.size()==4 and first.road[0].distance_to(Vector2(985,235))<1,"four map clicks retained in order")
	check(game.group_units(0,2).all(func(u):return u.road.is_empty()),"hero-only routing")
	mouse(Vector2(224,735))
	for p in [Vector2(942,496),Vector2(1200,576),Vector2(1410,612)]:mouse(scene.to_global(p),MOUSE_BUTTON_RIGHT)
	check(game.group_units(1,0).all(func(u):return u.road.size()==3),"portrait selects whole squad for multi-point routing")
	key(KEY_3)
	for p in [Vector2(1040,767),Vector2(1200,852),Vector2(1480,737)]:mouse(scene.to_global(p),MOUSE_BUTTON_RIGHT)
	game.ai()
	check(scene.visible_routes().size()==3 and scene.visible_routes().all(func(u):return u.hero and u.team==0),"three friendly hero paths and no enemy route")
	await snapshot("routes")
	mouse(Vector2(60,155))
	check(game.heroes[2].road.is_empty() and first.road.size()==4 and game.heroes[1].road.size()==3,"stop selected only")
	key(KEY_1)
	mouse(scene.to_global(Vector2(910,474)),MOUSE_BUTTON_RIGHT,true)
	check(first.road.size()==1 and first.road[0].distance_to(Vector2(910,474))<1,"Ctrl + right click replaces queue")
	key(KEY_F)
	key(KEY_F)
	key(KEY_SPACE)
	mouse(scene.to_global(Vector2(1010,300)),MOUSE_BUTTON_RIGHT)
	mouse(scene.to_global(Vector2(1300,300)),MOUSE_BUTTON_RIGHT)
	check(first.road.size()==2 and first.queued,"first click overrides automatic order, next click appends")
	var enemy_order=game.commander.road.duplicate()
	mouse(Vector2(170,157))
	check(game.group_units(-1,0).all(func(u):return u.hold and u.road.is_empty() and u.plan.is_empty() and u.focus<0 and u.march==0),"global cancel clears all orders in pause")
	check(not enemy_order.is_empty() and game.commander.road==enemy_order and scene.visible_routes().is_empty(),"cancel does not change enemy orders")
	await snapshot("stopped")

func mouse_controls():
	scene.reset()
	await RenderingServer.frame_post_draw
	var game=scene.sim
	var first=game.heroes[0]
	var a=scene.to_global(first.pos)
	var view=scene.view
	var offset=Vector2(-90,76)
	key(KEY_2)
	drag_mouse(a,a+offset)
	check(scene.view.is_equal_approx(view-offset/scene.zoom) and scene.group==1,"pan from a hero without selecting or issuing orders")
	drag_mouse(a+offset,a)
	check(scene.view.is_equal_approx(view),"pan back in both axes at current zoom")
	mouse(Vector2(400,360))
	check(game.group_units(-1,0).all(func(u):return not u.ordered),"left click on terrain gives no order")
	drag_mouse(a,a+Vector2(2,1))
	check(scene.selected()==[first],"small pointer jitter still selects")
	mouse(scene.to_global(Vector2(1690,790)),MOUSE_BUTTON_RIGHT)
	check(first.queued and first.road.size()==1 and first.lane==0,"one click auto-routes across the river")
	var previous=first.road.duplicate()
	var bends=[Vector2(970,456),Vector2(985,620),Vector2(1070,300),Vector2(1330,300),Vector2(1425,435),Vector2(1620,400)]
	button_event(a,MOUSE_BUTTON_RIGHT,true)
	var start=first.pos
	for point in bends:
		for i in 20:move_mouse(scene.to_global(start.lerp(point,(i+1)/20.0)))
		start=point
	await snapshot("route_preview")
	check(first.road==previous and scene.view.is_equal_approx(view),"preview does not commit or pan")
	button_event(scene.to_global(bends.back()),MOUSE_BUTTON_RIGHT,false)
	var ok=first.road.size()==bends.size()
	for i in mini(first.road.size(),bends.size()):ok=ok and first.road[i].distance_to(bends[i])<12
	check(ok and first.queued and first.march==0,"freehand attack route retains all bends and exact destination")
	mouse(scene.to_global(Vector2(1740,508)),MOUSE_BUTTON_RIGHT)
	check(first.road.size()==bends.size()+1,"right click extends a drawn route")
	await snapshot("drawn_route")
	previous=first.road.duplicate()
	button_event(a,MOUSE_BUTTON_RIGHT,true)
	move_mouse(a+Vector2(90,46))
	key(KEY_ESCAPE)
	button_event(a+Vector2(90,46),MOUSE_BUTTON_RIGHT,false)
	drag_mouse(a,Vector2(900,730),MOUSE_BUTTON_RIGHT)
	mouse(scene.hud.buttons["start"].get_center(),MOUSE_BUTTON_RIGHT)
	check(first.road==previous and scene.menu=="" and not game.started,"cancel, HUD release and right click on buttons are safe")
	mouse(scene.to_global(game.towers[1][1].pos),MOUSE_BUTTON_RIGHT,true)
	check(first.road.size()==1 and first.focus==game.towers[1][1].id,"direct enemy targeting")
	mouse(a+Vector2(88,80),MOUSE_BUTTON_RIGHT,false,true)
	check(first.march>1 and not first.queued,"shift right click still force marches")
	var riders=game.group_units(3,0)
	mouse(scene.to_global(riders[1].pos))
	mouse(scene.to_global(Vector2(880,675)),MOUSE_BUTTON_RIGHT)
	check(scene.selected()==[riders[1]] and riders[1].ordered and not riders[0].ordered,"individual cavalry routing")
	key(KEY_1)
	game.started=true
	key(KEY_W)
	drag_mouse(a,a+Vector2(-25,-30))
	check(scene.aiming==1 and first.casting==0,"panning does not cast spells")
	previous=first.road.duplicate()
	mouse(a,MOUSE_BUTTON_RIGHT)
	check(scene.aiming<0 and first.road==previous,"right click cancels aiming without ordering movement")
	a=scene.to_global(first.pos)
	mouse(a)
	button_event(a,MOUSE_BUTTON_RIGHT,true)
	for tick in 16:game.update_unit(first,0.05)
	var end=scene.to_global(Vector2(1010,491))
	move_mouse(end)
	button_event(end,MOUSE_BUTTON_RIGHT,false)
	check(first.pos.distance_to(scene.world_at(a))>36 and first.road.size()==1 and first.road.front().distance_to(Vector2(1010,491))<1,"a moving hero never doubles back to the start of a stroke")
