extends SceneTree
const Game=preload("res://game/siege.gd")
var failures=0

func check(ok,label):
	if not ok:
		printerr("FAIL: ",label)
		failures+=1
	else:print("PASS: ",label)

func _init():
	for i in 3:check_combat(i)
	check_crossings()
	check_auto_route()
	check_squad()
	quit(1 if failures else 0)

func check_combat(g):
	var game=Game.new()
	game.started=true
	game.next_think=999
	var h=game.heroes[g]
	h.pos=Vector2(235,375)
	var foe=game.spawn(1,0,Vector2(593,375))
	foe.slow=100
	game.units=[h,foe]
	var end=Vector2(814,602)
	game.append_point([h],Vector2(328,375))
	game.append_point([h],Vector2(775,375))
	var fought=false
	var attack_pos=Vector2.ZERO
	for i in 700:
		game.step(0.05)
		if foe.hp<foe.cap and not fought:
			fought=true
			attack_pos=h.pos
			check(h.road.size()==1 and h.pos.distance_to(foe.pos)<=game.attack_range(h),"first leg completed and enemy in range "+str(g))
			game.append_point([h],end)
		if h.road.is_empty():break
	check(fought and foe.hp==0,"automatic combat "+str(g))
	check(h.road.is_empty() and h.pos.distance_to(end)<13,"resumed after combat and reached appended point "+str(g))
	var guard=game.spawn(1,0,h.pos+Vector2(game.attack_range(h)+7,0))
	guard.slow=100
	var held=h.pos
	for i in 50:game.step(0.05)
	check(h.pos==held and guard.hp==guard.cap,"hold position outside range "+str(g))

func check_crossings():
	var game=Game.new()
	var h=game.heroes[0]
	game.units=[h]
	var points=[Vector2(1200,300),Vector2(1510,300),Vector2(1510,852),Vector2(1200,852),Vector2(891,852)]
	for p in points:game.append_point([h],p)
	var passed=[]
	for i in 800:
		var before=h.road.size()
		game.update_unit(h,0.05)
		if before!=h.road.size():passed.append(h.pos)
		if h.road.is_empty():break
	var ok=passed.size()==points.size()
	for i in passed.size():
		ok=ok and points[i].distance_to(passed[i])<13
	check(ok,"five points across both bridges in order")

func check_auto_route():
	var game=Game.new()
	var h=game.heroes[0]
	game.units=[h]
	for trip in [[Vector2(530,480),Vector2(1400,855),1],
			[Vector2(1580,635),Vector2(970,240),0],
			[Vector2(1010,560),Vector2(1370,570),2]]:
		h.pos=trip[0]
		game.append_point([h],trip[1],null,true)
		var crossed=-1
		for tick in 600:
			game.update_unit(h,0.05)
			if game.on_river(h.pos):crossed=game.crossing(h.pos.y)
			if h.road.is_empty():break
		check(crossed==trip[2] and h.pos.distance_to(trip[1])<13,"auto-route via crossing "+str(trip[2]))

func check_squad():
	var game=Game.new()
	game.started=true
	game.next_think=999
	var squad=game.group_units(1,0)
	game.units=squad
	for p in [Vector2(957,576),Vector2(1200,576),Vector2(1515,576)]:game.append_point(squad,p)
	for i in 500:game.step(0.05)
	check(squad.all(func(u):return u.road.is_empty() and u.pos.x>1420),"entire formation crossed ford")
	game.append_point(squad,Vector2(920,300))
	game.stop_orders(squad)
	var en=game.spawn(1,0,squad[0].pos+Vector2(-29,0))
	en.slow=100
	var here=squad[0].pos
	for i in 60:game.step(0.05)
	check(here==squad[0].pos and en.hp<en.cap,"stop clears route and permits nearby attacks")
