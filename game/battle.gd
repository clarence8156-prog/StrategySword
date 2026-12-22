extends Node2D
const Game=preload("res://game/siege.gd")
const Field=preload("res://game/field.gd")
const Rider=preload("res://game/rider.gd")
const HeroSprites=preload("res://game/hero_sprites.gd")
const Sound=preload("res://game/sound.gd")
const Hud=preload("res://game/hud.gd")
const Arcana=preload("res://game/arcana.gd")
var arcana=Arcana.new()
var ground_magic=Arcana.new()
var sim=Game.new()
var field=Field.new()
var sound=Sound.new()
var hud=Hud.new()
var group=0
var mode=0
var all_selected=false
var individual=null
const DRAG_THRESHOLD=6.0
var held_button=MOUSE_BUTTON_NONE
var drag=[]
var origin=Vector2.ZERO
var pan_last=Vector2.ZERO
var force_march=false
var replace_route=false
var stroke_from_unit=false
var pointer=Vector2.ZERO
var aiming=-1
var aiming_time=0.0
var speed=1
var paused=0.0
var menu=""
var anim=0.0
var clock=0.0
var marker=null

const Story=preload("res://game/prologue.gd")
const Book=preload("res://game/chronicle.gd")
const Objectives=preload("res://game/objectives.gd")
var chapter=1
var selected_chapter=1
var section="open"
var lines=Book.OPEN[0]
var skip_events=false
var cleared=[]
var record_path="user://chronicle.cfg"
const CENTER=Vector2(720,363)
const MINI=Rect2(1212,99,200,96)
var screen="title"
var title_index=0
var dialogue=0
var spoken=0.0
var auto_read=false
var intro_clock=0.0
var view=Vector2(1030,576)
var zoom=0.78
var panning=false
var mini_drag=false
var following=false

func camera(pos):
	var half=Vector2(720,291)/zoom
	view=pos.clamp(half,Game.WORLD-half)
	scale=Vector2.ONE*zoom
	position=(CENTER-view*zoom).round()

func world_at(p):
	return (p-position)/zoom

func zoom_at(p,amount):
	var anchor=world_at(p)
	zoom=clampf(zoom*amount,0.6,1.45)
	camera(anchor+(CENTER-p)/zoom)
	following=false

func mini_target(p):
	return ((p-MINI.position)/MINI.size).clamp(Vector2.ZERO,Vector2.ONE)*Game.WORLD

func leader_pos():
	if sim.alive(individual):return individual.pos
	if group<sim.heroes.size():return sim.heroes[group].pos
	var riders=sim.group_units(3,0)
	return riders[0].pos if not riders.is_empty() else Game.HOME

func focus_hero():
	camera(leader_pos())
	following=true

func book_menu():
	screen="chapters"
	section="open"
	aiming=-1
	menu=""
	hud.buttons.clear()

func record_victory():
	if chapter in cleared:return
	cleared.append(chapter)
	if record_path.is_empty():return
	var cfg=ConfigFile.new()
	cfg.set_value("campaign","cleared",cleared)
	if cfg.save(record_path)!=OK:push_warning("战役印记未能保存")

func show_part(part):
	screen="story"
	section=part
	hud.buttons.clear()
	cancel_gesture()
	dialogue=0
	spoken=0
	auto_read=false
	match part:
		"open":
			skip_events=false
			lines=Book.OPEN[chapter-1]
		"return":lines=Book.RETURNING
		"close":lines=Book.aftermath(sim)

func finish_lines(skip=false):
	hud.buttons.clear()
	if section=="return":
		screen="battle"
		auto_read=false
		return
	if section=="close":
		if chapter==Book.TITLES.size():
			selected_chapter=chapter
			book_menu()
			return
		chapter+=1
		if not skip:
			show_part("open")
			return
	reset()
	skip_events=skip

func next_line():
	if spoken<lines[dialogue][1].length():
		spoken=999 if not auto_read else lines[dialogue][1].length()
	elif dialogue+1<lines.size():
		dialogue+=1
		spoken=0
	else:finish_lines()
	sound.play("click")

func intro_key(k):
	if screen=="title":
		match k:
			KEY_ENTER,KEY_SPACE:action(Story.ITEMS[title_index])
			KEY_UP,KEY_DOWN:
				pointer=Vector2(-1,-1)
				title_index=posmod(title_index+(1 if k==KEY_DOWN else -1),Story.ITEMS.size())
				sound.play("click")
			KEY_F:action("quick")
			KEY_C:action("chapters")
			KEY_H:action("guide")
	elif screen=="chapters":
		if k==KEY_ESCAPE:action("title")
		elif k>=KEY_1 and k<=KEY_6:selected_chapter=k-KEY_1+1
		elif k in [KEY_DOWN,KEY_RIGHT]:selected_chapter=selected_chapter%6+1
		elif k in [KEY_UP,KEY_LEFT]:selected_chapter=posmod(selected_chapter-2,6)+1
		elif k in [KEY_ENTER,KEY_SPACE]:action("read")
		elif k==KEY_F:action("deploy")
	elif screen=="guide":
		if k in [KEY_H,KEY_ESCAPE,KEY_ENTER]:
			screen="title"
			title_index=0
	elif screen=="story":
		if k in [KEY_ENTER,KEY_SPACE,KEY_RIGHT]:next_line()
		elif k==KEY_LEFT:action("backline")
		elif k==KEY_ESCAPE:action("skip")

func _ready():
	var cfg=ConfigFile.new()
	if not record_path.is_empty() and cfg.load(record_path)==OK:
		var value=cfg.get_value("campaign","cleared",[])
		if value is Array:cleared=value.filter(func(n):return n is int and n>=1 and n<=6)
	field.z_index=-1
	add_child(field)
	ground_magic.floor_pass=true
	add_child(ground_magic)
	add_child(arcana)
	add_child(sound)
	camera(view)
	hud.top_level=true
	hud.z_index=10
	hud.scene=self
	add_child(hud)

func reset():
	if screen!="battle":hud.buttons.clear()
	sound.stop_effects()
	screen="battle"
	section="open"
	skip_events=false
	auto_read=false
	dialogue=0
	spoken=0
	following=false
	cancel_gesture()
	zoom=0.78
	camera(Vector2(1030,576))
	sim=Game.new(chapter)
	field.set_chapter(chapter)
	if chapter>1:
		zoom=0.60 if sim.mission.raid else (0.68 if chapter!=2 else 0.76)
		camera(Vector2(915 if chapter==2 else 1200,576))
	group=0
	mode=0
	all_selected=false
	individual=null
	paused=0
	menu=""
	aiming=-1
	marker=null
	clock=0
	speed=1
	anim=0

func selected():
	if individual!=null:return [individual] if sim.alive(individual) else []
	return sim.group_units(-1 if all_selected else group,mode)

func is_selected(u):
	if individual!=null:return individual==u
	return u.team==0 and (all_selected or u.group==group) and mode!=(2 if u.hero else 1)

func select(g,new_mode=0,unit=null):
	if g>=sim.heroes.size() and chapter!=1:return
	if g<sim.heroes.size() and sim.heroes[g].job=="away":
		sim.tell("第 40 秒归队")
		return
	group=g
	mode=new_mode
	individual=unit
	aiming=-1
	all_selected=false
	cancel_gesture()
	menu=""
	sound.play("click")

func start(send_all=false):
	if sim.outcome: return
	if not sim.started:
		sim.started=true
		sound.play("bell")
		if send_all: sim.advance(true)
		sim.tell(sim.mission.objective(sim))
	elif send_all:
		sim.advance()
		sim.tell("全军回防！" if sim.mission.defense else "全军进攻！")
	aiming=-1
	menu=""

func pause_game():
	if not sim.started or sim.outcome:return
	if paused>0:
		paused=0
	else:
		paused=15.0
		aiming=-1
		menu=""
		cancel_gesture()

func skill(k):
	if group>=sim.heroes.size():
		sim.tell("骑兵右键指定冲锋终点，直线加速后可穿阵")
		return
	if not sim.started or paused>0:
		sim.tell("开战后可施法" if not sim.started else "战术暂停时只能下达行军命令")
		return
	if not sim.can_cast(group,k):
		sim.tell("英雄已阵亡" if not sim.alive(sim.heroes[group]) else ("怒气未满" if k==2 else "技能尚未就绪"))
		return
	menu=""
	if sim.is_self(group,k):
		sim.cast(group,k,Vector2.ZERO)
		aiming=-1
	else:
		aiming=-1 if aiming==k else k
		aiming_time=0.0

func command_route(path,replace=false,force=false):
	var list=selected()
	if list.is_empty():
		sim.tell("当前没有可指挥的单位")
		return
	var p=path.back()
	var enemy=null if force else sim.near(p,1,36)
	if enemy!=null:
		if enemy.kind==5 and sim.alive(sim.towers[1][0]) and sim.alive(sim.towers[1][1]):
			sim.tell("红方主堡受保护，请先摧毁任意一座敌塔")
			enemy=sim.towers[1][sim.nearest_lane(list.front().pos.y)]
		path[-1]=enemy.pos
	else:
		path[-1]=sim.legal(p)
	if force:
		sim.order(list,path,-1,true)
	else:
		for i in path.size():
			sim.append_point(list,path[i],enemy if i==path.size()-1 else null,replace and i==0)
	marker={pos=path.back(),t=1.0,attack=enemy!=null}
	sound.play("click")

func stop_march(everyone):
	sim.stop_orders(sim.group_units(-1,0) if everyone else selected())
	cancel_gesture()
	marker=null
	menu=""
	aiming=-1
	sim.tell("全军已停止行军" if everyone else "所选部队已停止行军",1.7)

func action(key):
	sound.play("click")
	if key=="again":reset()
	elif key=="skip":finish_lines(true)
	elif key=="epilogue":show_part("close")
	elif key=="chapters":
		selected_chapter=1
		while selected_chapter in cleared and selected_chapter<6:selected_chapter+=1
		book_menu()
	elif key.begins_with("chapter_"):selected_chapter=int(key[-1])
	elif key in ["quick","deploy"]:
		chapter=1 if key=="quick" else selected_chapter
		reset()
		skip_events=true
	elif key=="stop":stop_march(false)
	elif key=="stop_all":stop_march(true)
	elif key in ["story","read"]:
		chapter=1 if key=="story" else selected_chapter
		show_part("open")
	elif key=="nextline":next_line()
	elif key=="backline":
		dialogue=maxi(0,dialogue-1)
		spoken=0
	elif key=="autoline":
		auto_read=not auto_read
		if auto_read:spoken=minf(spoken,lines[dialogue][1].length())
	elif key=="guide":screen="guide"
	elif key=="title":
		chapter=1
		reset()
		screen="title"
		title_index=0
	elif key=="focus":focus_hero()
	elif key=="overview":
		following=false
		zoom=0.60
		camera(Game.WORLD/2)
	elif key.begins_with("form"):
		sim.set_formation(-1 if all_selected else group,int(key[-1]))
		if all_selected:sim.tell("全军换阵  ·  "+Game.FORM_NAMES[int(key[-1])])
		aiming=-1
		menu=""
	elif key=="close":menu=""
	elif key=="help":
		menu="help"
		aiming=-1
	elif key=="start":start(true)
	elif key=="speed":speed=3-speed
	elif key=="sound":sound.enabled=not sound.enabled
	elif key=="music":sound.music_enabled=not sound.music_enabled
	elif key=="pause":pause_game()
	elif key=="all":
		individual=null
		all_selected=not all_selected
		mode=0
		aiming=-1
	elif key=="mode":
		if individual!=null:
			individual=null
			mode=0 if group>=sim.heroes.size() else 2
		else:mode=0 if group>=sim.heroes.size() and not all_selected else (mode+1)%3
	elif key=="supply":
		if not sim.started or paused>0:sim.tell("战斗进行时可召唤援军")
		elif group>=sim.heroes.size():
			if not sim.reinforce(3,Game.CAV):sim.tell("骑兵增援需要 3 点，冷却 12 秒")
		elif sim.reinforce_cd>0 or sim.points<2:sim.tell("增援需要 2 点，冷却 12 秒")
		else:
			menu="supply" if menu!="supply" else ""
			aiming=-1
	elif key.begins_with("hire"):
		sim.reinforce(group,int(key[-1]))
		menu=""
	elif key.begins_with("hero"):select(int(key[-1]))
	elif key.begins_with("skill"):skill(int(key[-1]))

func hotkey(k):
	if held_button!=MOUSE_BUTTON_NONE:
		cancel_gesture()
		if k==KEY_ESCAPE:return
	if k==KEY_ESCAPE:
		if menu!="":menu=""
		elif aiming>=0:aiming=-1
		elif paused>0:paused=0
		elif not sim.outcome:menu="help"
		return
	if sim.outcome:
		if k==KEY_ENTER:action("epilogue" if sim.outcome==1 else "again")
		return
	if menu=="help":
		if k in [KEY_H,KEY_SPACE,KEY_ENTER]:menu=""
		return
	if k in [KEY_1,KEY_2,KEY_3,KEY_4]:select(k-KEY_1)
	elif k in [KEY_Q,KEY_W,KEY_E]:skill([KEY_Q,KEY_W,KEY_E].find(k))
	elif k==KEY_SPACE:pause_game()
	elif k in [KEY_F,KEY_ENTER]:start(true)
	elif k==KEY_A:action("all")
	elif k in [KEY_Z,KEY_X,KEY_C]:action("form"+str([KEY_Z,KEY_X,KEY_C].find(k)))
	elif k==KEY_HOME:action("overview")
	elif k==KEY_G:focus_hero()
	elif k==KEY_TAB:action("mode")
	elif k==KEY_R:action("supply")
	elif k==KEY_H:action("help")
	elif k==KEY_S:stop_march(false)

func _input(ev):
	if ev is InputEventKey and ev.pressed and not ev.echo:
		if ev.keycode==KEY_B:action("music")
		elif ev.keycode==KEY_M:action("sound")
		elif screen!="battle":intro_key(ev.keycode)
		else:hotkey(ev.keycode)
		return
	if not (ev is InputEventMouseMotion or ev is InputEventMouseButton):return
	pointer=ev.position
	if screen!="battle":
		if screen=="title" and ev is InputEventMouseMotion:
			var hovered=Story.ITEMS.find(hud.at(pointer))
			title_index=maxi(0,hovered)
		if ev is InputEventMouseButton and ev.pressed and ev.button_index==MOUSE_BUTTON_LEFT:
			# Skip is active immediately, including before the first story draw.
			var key="skip" if screen=="story" and Story.SKIP_RECT.has_point(pointer) else hud.at(pointer)
			if key!="":action(key)
			elif screen=="story":next_line()
		return
	if ev is InputEventMouseMotion:
		move_pointer()
		return
	var movable=not sim.outcome and menu!="help"
	if ev.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
		if ev.pressed and held_button==MOUSE_BUTTON_NONE and battlefield_at(pointer) and movable:
			zoom_at(pointer,1.16 if ev.button_index==MOUSE_BUTTON_WHEEL_UP else 1.0/1.16)
		return
	if ev.button_index not in [MOUSE_BUTTON_LEFT,MOUSE_BUTTON_RIGHT,MOUSE_BUTTON_MIDDLE]:return
	if not ev.pressed:
		if held_button==ev.button_index:
			move_pointer()
			finish_gesture()
		return
	if held_button!=MOUSE_BUTTON_NONE:
		cancel_gesture()
		return
	if ev.button_index==MOUSE_BUTTON_RIGHT and (aiming>=0 or menu!=""):
		aiming=-1
		menu=""
		return
	var key=hud.at(pointer)
	if key!="":
		if ev.button_index==MOUSE_BUTTON_LEFT:
			action(key)
			if key.begins_with("hero") and ev.double_click:focus_hero()
		return
	if not movable:return
	if MINI.has_point(pointer):
		if ev.button_index==MOUSE_BUTTON_LEFT:
			held_button=MOUSE_BUTTON_LEFT
			mini_drag=true
			following=false
			camera(mini_target(pointer))
		elif ev.button_index==MOUSE_BUTTON_RIGHT:
			command_route([mini_target(pointer)],ev.ctrl_pressed,ev.shift_pressed)
		return
	if menu=="supply":menu=""
	if not battlefield_at(pointer):return
	held_button=ev.button_index
	origin=pointer
	pan_last=pointer
	if held_button==MOUSE_BUTTON_RIGHT:
		drag=[world_at(pointer)]
		# The unit can advance while the player is drawing. Never send it back
		# to the position it occupied when the button was pressed.
		stroke_from_unit=selected().any(func(u):return u.pos.distance_to(drag[0])<36)
		force_march=ev.shift_pressed
		replace_route=ev.ctrl_pressed
	elif held_button==MOUSE_BUTTON_MIDDLE:
		panning=true
		following=false

func battlefield_at(p):
	return p.x>=0 and p.x<1440 and p.y>74 and p.y<654 and not MINI.has_point(p) and hud.at(p)==""

func move_pointer():
	if held_button==MOUSE_BUTTON_NONE:return
	if mini_drag:
		camera(mini_target(pointer))
	elif held_button==MOUSE_BUTTON_RIGHT:
		var world=world_at(pointer)
		if battlefield_at(pointer) and world.distance_to(drag.back())*zoom>=DRAG_THRESHOLD:
			drag.append(world)
	elif panning or pointer.distance_to(origin)>=DRAG_THRESHOLD:
		panning=true
		following=false
		camera(view+(pan_last-pointer)/zoom)
		pan_last=pointer

func finish_gesture():
	if not panning and not mini_drag and battlefield_at(pointer) and not sim.outcome and menu!="help":
		var world=world_at(pointer)
		if held_button==MOUSE_BUTTON_LEFT:
			# Wait for release so a pan can start on a unit or during spell targeting.
			if aiming>=0:
				if sim.cast(group,aiming,world):aiming=-1
			else:
				var ally=sim.near(world,0,36,false)
				if ally!=null:select(ally.group,1 if ally.hero else 2,null if ally.hero else ally)
		elif held_button==MOUSE_BUTTON_RIGHT:
			if drag.size()==1:
				command_route([world],replace_route,force_march)
			else:
				if drag.back()!=world:drag.append(world)
				var route=stroke_route()
				command_route(route,true,force_march)
	cancel_gesture()

func cancel_gesture():
	held_button=MOUSE_BUTTON_NONE
	panning=false
	mini_drag=false
	drag=[]

# Simplify the stroke in screen pixels. Keep significant bends and the exact
# release point regardless of mouse event rate, zoom level or stroke length.
func stroke_route():
	var last=drag.size()-1
	var keep={0:true,last:true}
	var parts=[Vector2i(0,last)]
	while not parts.is_empty():
		var span=parts.pop_back()
		var a=drag[span.x]
		var b=drag[span.y]
		var farthest=12.0/zoom
		var corner=-1
		for i in range(span.x+1,span.y):
			var projection=a if a==b else Geometry2D.get_closest_point_to_segment(drag[i],a,b)
			var distance=drag[i].distance_to(projection)
			if distance>farthest:
				farthest=distance
				corner=i
		if corner>=0:
			keep[corner]=true
			parts.append(Vector2i(span.x,corner))
			parts.append(Vector2i(corner,span.y))
	var path=[]
	for i in drag.size():
		if not keep.has(i):continue
		if i==0 and stroke_from_unit:continue
		path.append(drag[i])
	return path

func _notification(what):
	if what==NOTIFICATION_APPLICATION_FOCUS_OUT:cancel_gesture()

const STEP=0.05

# Keep combat deterministic while animating the time between ticks.
func render_time():
	return clampf(clock,0.0,STEP) if sim.started else 0.0

func render_pos(u):
	if not sim.started or sim.outcome or not u.has("previous"):return u.pos
	return u.previous.lerp(u.pos,render_time()/STEP)

func _process(delta):
	var dt=minf(delta,0.1)
	intro_clock+=dt
	sound.update_music(dt,screen,screen=="battle" and sim.started,paused>0 or menu=="help",sim.outcome!=0)
	if screen!="battle":
		arcana.visible=false
		ground_magic.visible=false
		if screen=="story":
			spoken+=dt*24.0
			if auto_read and spoken>=lines[dialogue][1].length()+50:next_line()
		field.visible=false
		queue_redraw()
		hud.queue_redraw()
		return
	field.visible=true
	field.update_clock(anim)
	arcana.visible=true
	arcana.queue_redraw()
	ground_magic.visible=true
	ground_magic.queue_redraw()
	if not sim.outcome and menu!="help" and held_button==MOUSE_BUTTON_NONE:
		var arrow=Input.get_vector("ui_left","ui_right","ui_up","ui_down")
		if arrow.length()>0:
			following=false
			camera(view+arrow*780*dt/zoom)
		if following:
			if not sim.group_units(group,0).is_empty():camera(view.lerp(leader_pos(),1-exp(-dt*8)))
			else:following=false
	if group>=sim.heroes.size() or not sim.alive(sim.heroes[group]):aiming=-1
	sim.note_time-=dt
	if marker!=null:
		marker.t-=dt
		if marker.t<=0: marker=null
	if not sim.outcome and menu!="help":
		if paused>0: paused=maxf(0,paused-dt)
		else:
			if aiming>=0:
				aiming_time+=dt
				if aiming_time>10:aiming=-1
			dt*=speed

			anim+=dt
			if sim.started:
				clock+=dt
				while clock+0.0000001>=STEP:
					clock=maxf(0.0,clock-STEP)
					for actor in sim.units:
						if not actor.building:actor.previous=actor.pos
					sim.step(STEP)
					if sim.mission.interlude:
						sim.mission.interlude=false
						if not skip_events and not sim.outcome:
							show_part("return")
							return
				if sim.outcome:
					if sim.outcome==1:record_victory()
					menu=""
					aiming=-1
					cancel_gesture()
					sound.stop_effects()
					sound.play("victory" if sim.outcome==1 else "defeat")
	if not sim.outcome and not sim.cues.is_empty():sound.play_battle(sim.cues,view,zoom)
	sim.cues.clear()
	queue_redraw()
	hud.queue_redraw()

func ring(p,r,c):
	draw_arc(p,r,0,TAU,48,c,2.5,true)

func dashed(a,b,c):
	if a.distance_to(b)>2:draw_dashed_line(a,b,c,3,9,true,true)

func cavalry_guide(cursor):
	if chapter!=1 or group!=3 or all_selected or menu!="" or sim.outcome or mini_drag or panning or drag.size()>1:return
	if pointer.y<76 or pointer.y>652 or MINI.has_point(pointer) or hud.at(pointer)!="":return
	var riders=selected()
	if riders.is_empty():return
	var horse=riders[0]
	var dir=horse.pos.direction_to(cursor)
	var remain=Game.CHARGE_DISTANCE
	if horse.run_dir.dot(dir)>=0.5:remain=maxf(0,remain-horse.run_length)
	var length=horse.pos.distance_to(cursor)
	if length<35:return
	var point=horse.pos+dir*minf(length,remain)
	var ready=length>=remain
	var color=Color("ffdc79") if ready else Color("ff8d74")
	draw_line(horse.pos,point,Color("27394d"),5)
	dashed(horse.pos,point,color)
	if ready:
		draw_line(point,point+dir*minf(65,length-remain),color,4)
	ring(point,8,color)
	if remain>0:
		var label_pos=point-Vector2(0,24)
		for rider in riders:
			if Rect2(rider.pos-Vector2(80,80),Vector2(160,110)).has_point(label_pos):
				label_pos=point+Vector2(0,42)
				break
		hud.label_at(self,"冲锋距离" if ready else "助跑不足",label_pos,16,color,true)

func draw_unit(u):
	if u.kind==Game.CAV:
		Rider.paint(self,u,anim,is_selected(u))
		return
	var p=render_pos(u)
	var team=["Blue","Red"][u.team]
	var col=Color("6acbff") if not u.team else Color("ff8066")
	var tint=Color(2.0,1.6,1.4) if u.flash>0 else Color.WHITE
	if u.slow>0:tint=Color(0.5,0.83,1.4)
	if u.building:
		if u.hp<=0:
			for i in 4:field.sprite(self,"Terrain/Decorations/Rocks/Rock"+str(i+1),p+Vector2(24*i-39,0),1.25)
			field.sprite(self,"Particle FX/Fire_02",p-Vector2(0,31),1.2,64,int(anim*10))
			return
		var tower=u.kind==4
		var scale_b=0.68 if tower else 0.76
		var building=Game.TYPES[u.kind]
		if u.job=="store":building="Archery" if u.pos.y<576 else "Barracks"
		elif sim.mission.defense:building="Monastery" if chapter==2 else "Barracks"
		field.sprite(self,"Buildings/"+team+" Buildings/"+building,p-Vector2(0,45 if tower else 48),scale_b,0,0,false,tint)
		if u.hp<u.cap*0.55:
			field.sprite(self,"Particle FX/Fire_03",p-Vector2(0,80),1.44,64,int(anim*10))
		if tower:
			hud.world_bar(self,p+Vector2(-38,29),76,u.hp/u.cap,col)
		return
	var hero=u.hero
	var feet=p+Vector2(0,12 if hero else 9)
	draw_set_transform(feet,0,Vector2(1,0.44))
	draw_circle(Vector2.ZERO,30 if hero else 19,Color(0.1,0.15,0.12,0.28))
	var chosen=is_selected(u)
	if hero or chosen:
		var color=Color("ffe17d") if chosen else col
		var radius=33 if hero else 20
		draw_arc(Vector2.ZERO,radius,0,TAU,48,Color("261b24a9"),5,true)
		ring(Vector2.ZERO,radius,color)
		if hero and chosen:
			for j in 4:
				var a=anim*1.2+j*PI/2
				draw_arc(Vector2.ZERO,39,a,a+1.01,13,Color("fff3b8"),3.0,true)
	draw_set_transform(Vector2.ZERO)
	if hero:
		HeroSprites.paint(self,sim,u,anim,feet,tint,render_time())
	else:
		var role=Game.TYPES[u.kind]
		var path="Units/"+team+" Units/"+role+"/"
		var state="Run" if u.walk else "Idle"
		if u.swing>0:state=["Attack1","Right_Attack","Shoot","Heal"][u.kind]
		path+=state if u.kind==3 else role+"_"+state
		var size=320 if u.kind==1 else 192
		var frame=int(anim*10+u.id*3)
		if u.swing>0:frame=int((0.401-u.swing)*[9,7,19,26][u.kind])
		field.sprite(self,path,p-Vector2(0,5),0.51,size,frame,u.face<0,tint)
	if u.burn>0: field.sprite(self,"Particle FX/Fire_01",p-Vector2(0,22),0.8,64,int(anim*10))
	if not hero and u.hp<u.cap:
		hud.world_bar(self,p-Vector2(15,32),30,u.hp/u.cap,col)

func visible_routes():
	var routes=[]
	# Draw a shared squad plan only once, keeping all independently drawn routes.
	for g in 4:
		var plans=[]
		for u in sim.group_units(g,0):
			if u.road.is_empty():continue
			if not u.plan.is_empty():
				if plans.has(u.plan):continue
				plans.append(u.plan)
			routes.append(u)
	return routes

# Use the same river entrances as movement, without numbering detours.
func draw_leg(p,dest,lane,color,width,preview=false):
	for corner in 5:
		var q=sim.next_corner(p,lane,dest)
		if q.distance_to(p)>1:
			if preview:
				draw_line(p,q,Color("142439ce"),width+3/zoom,true)
				draw_line(p,q,color,width,true)
			else:
				draw_dashed_line(p,q,Color("112133c9"),width+2.3/zoom,9/zoom,true,true)
				draw_dashed_line(p,q,color,width,9/zoom,true,true)
		if q==dest or q==p:break
		p=q

func draw_routes():
	var pins=[]
	for u in visible_routes():
		var p=render_pos(u)
		var lane=u.lane
		var tint=Game.ROUTE_COLORS[u.group]
		var highlighted=is_selected(u)
		var color=Color(tint,1.0 if highlighted else 0.86)
		var width=(3.8 if highlighted else 2.6)/zoom
		var points=u.road
		for i in points.size():
			var dest=points[i]
			if i>0 and u.queued:lane=sim.segment_lane(p,dest)
			draw_leg(p,dest,lane,color,width)
			p=dest
			var number=i+1 if u.queued or (u.hero and u.road.size()>1) else 0
			pins.append({pos=p,number=number,active=highlighted,color=tint})
	for pin in pins:
		var radius=12.5 if pin.active else 11.5
		if not pin.number:radius=4
		draw_circle(pin.pos,(radius+1.8)/zoom,Color("142439"))
		draw_circle(pin.pos,radius/zoom,pin.color)
		if pin.number:
			hud.label_at(self,str(pin.number),pin.pos,maxi(10,roundi(15/zoom)),Color("102337"))

func draw_stroke():
	var list=selected()
	if list.is_empty():return
	var points=stroke_route()
	var previous=list[0].pos
	var color=Color("ffd064") if not force_march else Color("90e8ff")
	for raw in points:
		var point=sim.legal(raw)
		draw_leg(previous,point,sim.segment_lane(previous,point),color,3/zoom,true)
		draw_circle(point,5/zoom,Color("142439"))
		draw_circle(point,3.5/zoom,color)
		previous=point
	draw_arc(previous,10/zoom,0,TAU,32,color,2/zoom,true)

func draw_camp():
	var camp_color=Color("65ccff") if sim.owner==1 else (Color("ff7167") if sim.owner==-1 else Color("ffe5a3"))
	draw_circle(Game.CAMP,118,Color(camp_color,0.11))
	for j in 12:
		var a=j*PI/6
		draw_arc(Game.CAMP,118,a+0.025,a+0.5,12,Color(camp_color,0.86),2.1,true)
		draw_circle(Game.CAMP+Vector2.from_angle(a)*118,2.7,camp_color)
	field.sprite(self,"Buildings/"+("Blue" if sim.owner==1 else ("Red" if sim.owner==-1 else "Yellow"))+" Buildings/Barracks",Game.CAMP-Vector2(0,44),0.58)
	hud.label_at(self,["补给营","我方补给营","敌方补给营"][sim.owner],Game.CAMP-Vector2(0,117),19,camp_color,true)
	hud.world_bar(self,Game.CAMP+Vector2(-44,32),88,absf(sim.capture)/4,Color("65ccff") if sim.capture>0 else Color("ff7167"))
	hud.label_at(self,"浅滩 · 减速",Vector2(1200,500),17,Color.WHITE,true)

func _draw():
	if screen!="battle":return
	var cursor=world_at(pointer)
	field.details(self,anim)
	if chapter==1:draw_camp()
	else:Objectives.ground(self)
	draw_routes()
	if drag.size()>1:draw_stroke()
	for b in sim.towers[1]:
		if b.hp>0 and b.job!="store" and (cursor.distance_to(b.pos-Vector2(0,45))<63 or drag.size()>2):
			draw_circle(b.pos,215,Color(0.91,0.13,0.05,0.1))
			ring(b.pos,215,Color(1,0.4,0.2,0.74))
	var list=sim.units.duplicate()
	list.sort_custom(func(a,b):return a.pos.y<b.pos.y)
	for u in list:
		if u.building:draw_unit(u)
	cavalry_guide(cursor)
	for u in list:
		if u.hp>0 and not u.building: draw_unit(u)
	for s in sim.shots:
		var role=sim.role(s.src.group) if s.src.hero and s.src.team==0 else -1
		var elapsed=s.t+render_time()
		# Wait for the extended hand or bow release.
		# Only the visual flight changes. The simulation still controls impact.
		var release=HeroSprites.SHOT_RELEASE if role in [2,4,HeroSprites.BERTRAND] else 0.0
		if elapsed<release:continue
		var target=render_pos(s.victim)
		var origin=s.from
		if release>0:
			target.y-=14
			origin.y-=11
			origin=origin.move_toward(target,32)
		var p=origin.lerp(target,minf(1,(elapsed-release)/(s.life-release)))
		var dir=origin.direction_to(target)
		if role in [2,4]:
			var light=Color("6eead8") if role==2 else Color("cd8aff")
			draw_line(p-dir*19,p,Color(light,0.6),5,true)
			draw_circle(p,9,Color(light,0.28))
			draw_circle(p,5,light)
			draw_line(p-dir*13,p,Color.WHITE,2,true)
			draw_circle(p,3,Color.WHITE)
			continue
		draw_line(p-dir*23,p,Color("492933"),4)
		draw_line(p-dir*16,p,Color("ffde95"),2)
		draw_circle(p,3,Color.WHITE)
	for f in sim.fx:
		var progress=1-maxf(0,f.t-render_time())/f.life
		if f.kind in ["blast","dust","fire"]:
			var path="Particle FX/"+("Dust_01" if f.kind=="dust" else "Explosion_01")
			field.sprite(self,path,f.pos,f.r/56.0,64 if f.kind=="dust" else 192,int(progress*8))
		elif f.kind=="quake":
			ring(f.pos,f.r*(0.3+0.7*progress),Color("ff8053",1-progress))
			draw_circle(f.pos,f.r,Color("ff7a45",0.28*(1-progress)))
	if marker!=null:
		ring(marker.pos,14+20*marker.t,Color("ff5336") if marker.attack else Color("fff099"))
