extends RefCounted

const Book=preload("res://game/chronicle.gd")
const Land=preload("res://game/landscape.gd")
const WELLS=Land.WELLS
const WOODS=Land.WOODS
const TIMES=[[],[6,27,60,93,120,150],[],[20,70,120], [60,120],[]]
const PARTY=[[0,1,2],[0,1,2],[0,1,3],[0,1,4],[0,1,2,5],[0,1,2,6]]
var trails=[]
var chapter=1
var defense=false
var raid=false
var river=true
var limit=240
var roster=[]
var alarm=0.0
var alerted=false
var scouts=[]
var found={}
var wells=[0.0,0.0]
var wave=0
var returned=false
var interlude=false
var survivors=0
var rally=60.0
var goal=Vector2(460,576)
var fields=[]

func _init(number):
	chapter=clampi(number,1,6)
	roster=PARTY[chapter-1]
	trails=Land.trails(chapter)
	defense=chapter in [2,4]
	raid=chapter in [3,6]
	river=chapter in [1,4]
	limit=Book.LIMITS[chapter-1]

func title():
	return Book.TITLES[chapter-1]

func hp(u,value):
	u.cap=float(value)
	u.hp=u.cap
	return u

func setup(s):
	# Retain the two base/tower slots as inactive references; only real
	# objectives enter the spatial, selection, targeting and rendering lists.
	for b in s.bases+s.towers[0]+s.towers[1]:
		b.hp=0
		s.units.erase(b)
	if defense:
		goal=Vector2(658,589) if chapter==2 else Vector2(590,674)
		var post=hp(s.bases[0],1500 if chapter==2 else 1800)
		post.pos=goal
		post.atk=13
		post.reach=152
		s.units.append(post)
	if raid:
		for i in 2:
			var tower=s.towers[1][i]
			tower.pos=([Vector2(1450,250),Vector2(2040,802)] if chapter==3 else [Vector2(1644,259),Vector2(1780,820)])[i]
			hp(tower,720 if chapter==3 else 910)
			if chapter==3:
				tower.job="store"
				tower.atk=0
			s.units.append(tower)
	s.points=[6,5,3,6,6,4][chapter-1]
	for g in roster.size():
		var p=Vector2(436 if raid else 552,[342,588,785,478][g])
		if chapter==2:p=Vector2(815,533)
		if chapter==3:p=[Vector2(398,545),Vector2(274,711),Vector2(512,903)][g]
		if chapter==6:p=[Vector2(453,410),Vector2(337,654),Vector2(297,877),Vector2(520,757)][g]
		if chapter==4:p=Vector2([837,884,770][g],[300,576,842][g])
		if chapter==5 and g==3:p=Vector2(295,539)
		var id=roster[g]
		var hero=s.spawn(0,[0,0,3,0,2,0,2][id],p,g,true)
		s.heroes.append(hero)
		if chapter==2 and g>0:
			hero.hp=0
			hero.job="away"
			s.units.erase(hero)
		else:add_men(s,g,3 if raid else {2:6,4:4,5:2}[chapter])
	if raid:
		for team in (3 if chapter==3 else 4):
			var a=Vector2(838+team*244,170 if team%2==0 else 980)
			var b=Vector2(a.x+(110 if team%2 else -110),1152-a.y)
			if chapter==6:
				a=[Vector2(800,186),Vector2(1030,949),Vector2(1390,160),Vector2(1590,979)][team]
				b=[Vector2(549,672),Vector2(1260,402),Vector2(1060,819),Vector2(1827,397)][team]
			for j in (4 if chapter==3 else 2):
				var offset=Vector2((143 if chapter==6 else 43)*(j%2),43*(j/2))
				var guard=s.spawn(1,[0,1,2,0][j],a+offset)
				guard.speed=33
				guard.job="patrol"
				guard.goal_a=a+offset
				guard.goal_b=b+offset
				guard.road=[guard.goal_b]
				guard.look=guard.pos.direction_to(guard.goal_b)
				guard.lead=j==0
				if guard.lead:scouts.append(guard)
		if chapter==3:
			for b in s.towers[1]:
				for j in 2:s.spawn(1,1-j,b.pos+Vector2(-55,44*j-20))
		else:
			boss(s,Vector2(2070,522),2650)
			for j in 4:s.spawn(1,[1,0,2,0][j],s.commander.pos+Vector2(-70+30*(j%2),-84+52*j))
	elif chapter==5:
		for pos in WELLS:
			for j in 4:s.spawn(1,[0,0,1,2][j],pos+Vector2(40*(j%2),45*(j/2)))
		survivors=15
	s.next_wave=TIMES[chapter-1][0] if not TIMES[chapter-1].is_empty() else INF
	s.note_time=0

func add_men(s,g,n):
	var h=s.heroes[g]
	for j in n:
		var soldier=s.spawn(0,[0,1,2,1,2,6,2][roster[g]],h.pos+Vector2(44,35*j),g)
		soldier.job="guard"
	s.set_formation(g,s.forms[g])
	if chapter==5 and g==3:
		for u in s.group_units(3,2):
			u.pos=h.pos+Vector2(92*(u.slot/2),(-1 if u.slot%2 else 1)*(72+8*(u.slot/2)))
			u.home=u.pos

func boss(s,p,health):
	s.commander=hp(s.spawn(1,1,p,0,true),health)
	s.commander.job="chief"
	s.commander.atk=56

func return_party(s):
	returned=true
	for g in [1,2]:
		var h=s.heroes[g]
		h.pos=goal+Vector2(-105,145 if g==1 else -145)
		h.home=h.pos
		h.hp=h.cap
		h.job="hold"
		s.units.append(h)
		add_men(s,g,4)
		s.order(s.group_units(g,0),[goal+Vector2(70,85 if g==1 else -88)])
	interlude=true
	s.tell("兰斯洛与艾拉已归队   ·   2 / 3 选队")
	s.cue("bell")

func invaders(s,p,kinds,lane):
	for j in kinds.size():
		var u=s.spawn(1,kinds[j],p+Vector2(40*(j%3),38*(j/3)))
		u.job="attack"
		u.lane=lane
		u.atk*=1.25 if chapter==4 else 1.12

func send_wave(s):
	if chapter==2:
		match wave:
			0:invaders(s,Vector2(600,120),[0,0,1,0,2,0,1,0],0)
			1:invaders(s,Vector2(1590,525),[0,1,0,2,3,2],1)
			2:invaders(s,Vector2(498,120),[1,2,0,2,0],0)
			3:invaders(s,Vector2(1540,575),[0,2,1,3,0,2],1)
			4:
				boss(s,Vector2(1320,572),2150)
				invaders(s,Vector2(1380,520),[0,1,3,2,0,1,2],1)
			5:invaders(s,Vector2(582,153),[1,1,0,2,0,0],0)
		s.tell(["北坡的林子里有甲响！","东道来敌，留神他们的巫医！","北门告急！","东道又有火把！","流寇头目到了，守紧哨门！","最后一炉，别叫他们闯进来！"][wave])
	elif chapter==4:
		if wave==0:invaders(s,Vector2(1680,268),[0,1,0,0,0,2,1,0],0)
		elif wave==1:invaders(s,Vector2(1710,554),[6,6,6,6,6,6],2)
		else:
			boss(s,Vector2(2070,300),3100)
			s.commander.lane=0
			for i in 2:invaders(s,Vector2(1850,278+i*552),[2,2,2],i)
		s.tell(["北桥   ·   英军步卒列队过河","浅滩   ·   骑兵下水，长枪迎敌！","两桥同时来敌，护住最后一船！"][wave])
	elif chapter==5:
		if wave==0:invaders(s,Vector2(2070,510),[0,0,1,0,2,2],0)
		else:boss(s,Vector2(2100,580),2850)
		s.tell("东边的六名押队人来了！" if wave==0 else "熊皮首领现身！")
	wave+=1
	var sequence=TIMES[chapter-1]
	s.next_wave=sequence[wave] if wave<sequence.size() else INF
	s.cue("warn")

func forest(p):
	return chapter==6 and WOODS.any(func(center):return center.distance_to(p)<155)

func vision(u):
	return 255.0 if chapter==6 else 224.0

func stealth(s,dt):
	var seen=false
	for u in scouts:
		if not s.alive(u) or u.slow>0:continue
		for friend in s.group_units(-1,0):
			var gap=friend.pos-u.pos
			var reach=vision(u)*(0.5 if forest(friend.pos) else 1.0)
			if gap.length()<=reach and (gap.length()<44 or u.look.dot(gap.normalized())>cos(0.57)):
				found[u.id]=true
				seen=true
				break
	if seen:alarm=minf(100,alarm+dt*10)
	if alarm>=100:
		alerted=true
		invaders(s,Vector2(2030,540),[0,1,2,0,2,1,0,2],0)
		s.tell("号角响了！全营围攻，仍可完成任务",3)
		s.cue("warn")

func oasis(s,dt):
	for i in 2:
		if wells[i]>=4:continue
		var balance=0
		for u in s.units:
			if u.hp>0 and u.pos.distance_to(WELLS[i])<130:balance+=1 if u.team==0 else -1
		wells[i]=clampf(wells[i]+signi(balance)*dt,0,4)
		if wells[i]>=4:
			s.points+=2
			for u in s.group_units(-1,0):s.heal(u,0.15*u.cap,s.heroes[0])
			s.tell("井水甘甜   ·   全军恢复 15%   ·   增援 +2")
			s.cue("heal")
	if s.elapsed>=rally:
		rally+=60
		for u in s.units:
			if u.team==1:u.job="attack"

func tick(s,dt):
	if chapter==2 and not returned and s.elapsed>=40:return_party(s)
	if s.elapsed>=s.next_wave:send_wave(s)
	if raid and not alerted:stealth(s,dt)
	if chapter==5:oasis(s,dt)
	for zone in fields.duplicate():
		zone.time-=dt
		zone.next-=dt
		if zone.next<=0:
			zone.next+=1.0
			for u in s.units:
				if u.team!=1 or u.hp<=0 or u.pos.distance_to(zone.pos)>zone.radius:continue
				if zone.kind=="snare":u.snared=1.1
				else:s.hurt(u,zone.power,zone.source,true)
			s.effect(zone.pos,"dust",zone.radius,0.32)
		if zone.time<=0:fields.erase(zone)

func think(s):
	for u in s.units:
		if u.team==0 or u.building or u.hp<=0:continue
		if defense:
			u.road=[goal]
		elif u.job=="attack" or alerted or (chapter==5 and u.hero):
			var target=s.near(u.pos,0,3200,false)
			if target!=null:u.road=[target.pos]
		elif u.job=="patrol":
			if u.road.is_empty():u.road=[u.goal_a if u.pos.distance_to(u.goal_b)<24 else u.goal_b]
			u.look=u.pos.direction_to(u.road[0])
		elif u.pos.distance_to(u.home)>60:u.road=[u.home]

func advance(s,only_idle):
	for g in roster.size():
		var squad=s.group_units(g,0).filter(func(u):return not only_idle or not u.ordered)
		if squad.is_empty():continue
		var path=[]
		if defense:
			path=[goal+([Vector2(72,-92),Vector2(118,23),Vector2(35,72)][g] if chapter==2 else [Vector2(257,-374),Vector2(282,-98),Vector2(257,178)][g])]
		elif raid:
			# A start command must not send an unassigned party through the sentries.
			if only_idle:continue
			if chapter==3:
				for i in [g%2,1-g%2]:
					if s.alive(s.towers[1][i]):path.append(s.towers[1][i].pos)
			else:path=[s.commander.pos]
		elif chapter==5:
			var nearest=s.near(squad[0].pos,1,3200,false)
			if nearest!=null:path=[nearest.pos]
		if not path.is_empty():s.order(squad,path)

func kill(s,t):
	if t.team==0:
		if t.building:
			s.outcome=-1
			s.reason="哨门已破" if chapter==2 else "渡口失守"
		elif t.hero:s.tell(s.group_name(t.group)+" 重伤退阵")
		return
	s.kills+=1
	if not t.building:
		if found.has(t.id) and not alerted:alarm=maxf(0,alarm-20)
		if chapter==5:survivors-=1
		if chapter not in [3,5,6] and s.kills%6==0:s.points+=1
	if chapter==3 and t.building:
		s.tell("一处军需已焚毁")
		if s.towers[1].all(func(b):return b.hp<=0):win(s,"两处军需尽毁")
	if chapter==6 and t.hero:win(s,"叛军指挥官已伏诛")
	if chapter==5 and survivors==0:win(s,"十五名劫掠者已尽数击败")

func win(s,why):
	s.outcome=1
	s.reason=why

func finish(s):
	if s.outcome:return
	if s.heroes.all(func(h):return h.hp<=0):
		s.outcome=-1
		s.reason="出战英雄全部阵亡"
	elif s.elapsed>=limit-0.001:
		if defense:win(s,"村庄守住了" if chapter==2 else "最后一船已靠岸")
		else:
			s.outcome=-1
			s.reason="天已破晓，突袭失利" if raid else "商队已断水"

func objective(s):
	match chapter:
		2:return "守住村口哨所   ·   等待援军" if not returned else "守住村口哨所"
		3:return "焚毁两处军需   %d / 2"%s.towers[1].filter(func(v):return v.hp<=0).size()
		4:return "坚守渡口   ·   护送最后一船"
		5:return "消灭劫掠者   %d / 15"%(15-survivors)
		6:return "潜入营地   ·   击败指挥官"
	return "摧毁任一红方箭塔" if s.towers[1].all(func(v):return v.hp>0) else "攻破红方主堡"

func status(s):
	var seconds=maxi(0,ceili(s.next_wave-s.elapsed)) if s.next_wave!=INF else 0
	match chapter:
		2:
			if not returned:return "同伴归队   %d 秒    ·    北坡与东道来敌"%ceili(40-s.elapsed)
			return "守卫哨门   ·   下批来敌 %d 秒"%seconds if seconds else "守至钟响   ·   护住哨门"
		3,6:return "全营警报   ·   援兵来袭" if alerted else "避开巡哨   ·   右键画路线   ·   Shift 强行军"
		4:return ["北桥步卒","浅滩骑兵","两桥夹击"][wave]+"   ·   %d 秒"%seconds if wave<3 else "守到最后一船靠岸"
		5:return "绿洲  %d / 2   ·   "%wells.filter(func(v):return v>=4).size()+("下批来敌 %d 秒"%seconds if seconds else "清剿余敌")
	return "红方援军  %d 秒     ·     已击破  %d     ·     H  帮助"%[seconds,s.kills]
