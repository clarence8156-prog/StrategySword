extends SceneTree
const Game=preload("res://game/siege.gd")
const Book=preload("res://game/chronicle.gd")
var failures=0

func check(ok,label):
	if ok:print("PASS: ",label)
	else:
		printerr("FAIL: ",label)
		failures+=1

func _init():
	for n in range(2,7):
		trial(n)
		failure(n)
		aftermath(n)
	for n in [3,6]:
		alarm(n)
		quiet_route(n)
	check_wells()
	check_sniper()
	check_geography()
	quit(1 if failures else 0)

func check_geography():
	var one=Game.new(1)
	var ferry=Game.new(4)
	check(not one.on_river(Vector2(1050,381)) and ferry.on_river(Vector2(1050,381)),"different crossing widths")
	check(ferry.legal(Vector2(1050,381)).x<ferry.west(),"river bank aligned with collision")
	var trails=[]
	for n in range(2,7):
		var s=Game.new(n)
		var m=s.mission
		check(not m.trails.is_empty() and not trails.has(m.trails),"distinct road network "+str(n))
		trails.append(m.trails)
		if n in [3,5,6]:
			var a=m.Land.ROUGH[n-1][0]
			var h=s.heroes[0]
			var normal=s.terrain_speed(h)
			h.pos=Vector2(a.x,a.y)
			check(s.terrain_speed(h)<normal,"slow ground "+str(n))

func aftermath(n):
	var s=Game.new(n)
	for i in Book.AFTER[n].size():
		if s.mission.raid:s.mission.alerted=i==1
		elif s.mission.defense:s.bases[0].hp=s.bases[0].cap*0.5-i
		elif i>0:s.mission.wells[i-1]=4
		var lines=Book.aftermath(s)
		check(lines[0]==Book.AFTER[n][i] and lines.slice(1)==Book.CLOSE[n-1],"aftermath %d variant %d"%[n,i])

func failure(n):
	var s=Game.new(n)
	s.started=true
	if s.mission.defense:s.hurt(s.bases[0],99999,s.spawn(1,1,Vector2(234,545)))
	else:s.elapsed=s.mission.limit-0.04
	s.step(0.05)
	check(s.outcome==-1,"objective loss "+str(n))
	s=Game.new(n)
	s.started=true
	for h in s.heroes:h.hp=0
	s.step(0.05)
	check(s.outcome==-1,"party defeat "+str(n))

func alarm(n):
	var s=Game.new(n)
	var m=s.mission
	var watch=m.scouts[0]
	var h=s.heroes[0]
	h.pos=watch.pos-watch.look*97
	m.stealth(s,1)
	check(m.alarm==0,"behind patrol "+str(n))
	h.pos=watch.pos+watch.look*81
	m.stealth(s,3)
	check(m.alarm==30,"patrol line of sight "+str(n))
	s.hurt(watch,99999,h)
	check(m.alarm==10,"remove witness "+str(n))
	watch=m.scouts[1]
	h.pos=watch.pos+watch.look*82
	var count=s.units.size()
	m.tick(s,9)
	m.tick(s,1)
	check(m.alerted and m.alarm==100 and s.units.size()==count+8,"single alarm wave "+str(n))

func quiet_route(n):
	var s=Game.new(n)
	s.started=true
	s.advance(true)
	# The same units can bypass the watch by moving in a wedge, then striking
	# from the far side. No visibility, cooldown, health or AI overrides.
	s.set_formation(-1,1)
	var y=576 if n==3 else 925
	var rear=Vector2(1950,580) if n==3 else Vector2(1940,485)
	s.order(s.group_units(-1,0),[Vector2(580,y),Vector2(1700,y),rear],-1,true)
	for i in s.mission.limit*20:
		if i==(500 if n==3 else 510):s.advance()
		s.step(0.05)
		if s.outcome or s.mission.alerted:break
	check(s.outcome==1 and not s.mission.alerted,"raid without the horn "+str(n))

func check_wells():
	var s=Game.new(5)
	var hero=s.heroes[0]
	var pos=s.mission.WELLS[0]
	for u in s.units:
		if u.team==1 and u.pos.distance_to(pos)<130:s.hurt(u,99999,hero)
	check(s.points==6 and s.mission.survivors==11,"no kill rewards or early victory")
	hero.pos=pos
	hero.hp=hero.cap/2.0
	s.mission.oasis(s,4)
	s.mission.oasis(s,4)
	check(s.points==8 and is_equal_approx(hero.hp,hero.cap*0.65),"one-time oasis capture")

func check_sniper():
	var s=Game.new(6)
	var h=s.heroes[3]
	var guard=s.mission.scouts[0]
	h.pos=s.mission.WOODS[0]
	check(s.cast(3,0,guard.pos),"Bertrand fires from the woods")
	for j in 17:s.update_unit(h,0.05)
	check(not s.alive(guard) and s.mission.alarm==0,"silent takedown")
	s=Game.new(6)
	guard=s.mission.scouts[0]
	guard.pos=s.mission.WOODS[0]+Vector2(183,0)
	guard.look=Vector2.LEFT
	s.heroes[0].pos=s.mission.WOODS[0]
	s.mission.stealth(s,1)
	check(s.mission.alarm==0,"concealment at half sight range")

# Play the actual timed missions with public commands only.
func trial(n):
	var s=Game.new(n)
	s.started=true
	s.advance(true)
	if s.mission.raid:s.advance()
	for i in s.mission.limit*20+2:
		if i%20==0:
			if n==2 or n==4:
				var center=s.mission.goal
				if i%400==0:
					s.reinforce(0,2)
					if i>=800:s.order(s.group_units(-1,0),[center+Vector2(60,0)])
				for g in 3:
					var h=s.heroes[g]
					if h.hp<=0:continue
					var foe=s.near(h.pos,1,270,false)
					if foe!=null:
						if not s.cast(g,2,foe.pos):
							if not s.cast(g,1,foe.pos):s.cast(g,0,foe.pos)
			elif n==5 and i%100==0:s.advance()
		s.step(0.05)
		if s.outcome:break
	print("chapter ",n," time ",s.elapsed," hp ",s.bases[0].hp," result ",s.reason)
	check(s.outcome==1,"winnable "+str(n))
	if n==2:check(s.mission.returned and s.elapsed>=179.99,"arrival and hold until bell")
	if n==3:check(s.towers[1].all(func(t):return t.hp==0),"both targets destroyed")
	if n==4:check(s.mission.wave==3 and s.elapsed>=239.99,"three river waves")
	if n==5:check(s.kills==15 and s.elapsed>=120,"all fifteen including late chief")
	if n==6:check(s.commander.hp<=0,"commander defeated")
