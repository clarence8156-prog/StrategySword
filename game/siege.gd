extends RefCounted

const Mission=preload("res://game/mission.gd")
var mission

const WORLD=Vector2(2400,1152)
const MID=1200.0
const LEFT=1104.0
const RIGHT=1296.0
const LANES = [300.0,852.0,576.0]
const HOME = Vector2(188,576)
const KEEP = Vector2(2212,576)
const CAMP = Vector2(1480,576)
const FORM_NAMES=["盾墙","锋矢","散阵"]
const FORM_INFO=["承伤 −30%   移速 −20%","攻击与移速 +20%   承伤 +12%","范围承伤 −60%   远程射程 +35"]
const CAV=6
const CHARGE_DISTANCE=144.0
const PURSUIT_LIMIT=245.0
var forms=[1,0,2,2]
var owner=0
var capture=0.0
var supply_time=0.0
const NAMES = ["让娜","兰斯洛","艾拉","皮埃尔","玛格丽特","吉尔","贝特朗"]
const JOBS = ["火焰剑士","重装骑士","战地修女","铁匠","风语女巫","狂战士","守林人"]
const ROUTE_COLORS=[Color("ffda72"), Color("71d3ff"), Color("7effbe"), Color("edacff")]
const SKILLS = [
	["火焰箭", "烈焰风暴", "陨石术"],
	["石肤", "守护之盾", "大地震击"],
	["疗伤", "群体治疗", "冰封结界"],
	["铁壁","地刺","淬火"],
	["闪电箭","闪电链","疾风"],
	["烈焰斩","狂暴","炼狱冲锋"],
	["穿云箭","荆棘陷阱","箭雨"]
]
const DESC = [
	["单体 160 伤害，可打建筑", "范围 110 伤害并灼烧 4 秒", "范围 320 伤害，眩晕 2 秒"],
	["自身减伤 65%，持续 8 秒", "周围友军获得 115 点护盾", "震击周围敌人，造成 245 伤害并击晕"],
	["单体回复 210 生命", "周围友军回复 135 生命", "冻结目标区域 5 秒，造成 120 伤害"],
	["周围友军减伤 20%，持续 8 秒","地刺每秒造成 46 伤害，持续 5 秒","指定友军攻防提高 25%，持续 12 秒"],
	["雷击单体，造成 190 伤害","连锁击中 3 人，每次衰减 30%","友军移速 +40%，攻速 +30%，持续 10 秒"],
	["朝目标方向挥斩，造成 188 伤害","攻击 +40%，受伤 +20%，持续 8 秒","冲锋沿途造成 260 伤害，终点震慑 3 秒"],
	["远射 220 伤害，林中可狙杀落单巡哨","区域减速 50%，持续 6 秒","区域每秒 130 伤害，持续 3 秒"]
]
const COOLDOWNS = [[5.0,12.0,0.0],[10.0,15.0,0.0],[6.0,14.0,0.0],[8,12,0],[5,10,0],[6,15,0],[5,12,0]]
const RADII = [[52,105,147],[0,184,168],[56,210,150],[185,122,54],[54,64,210],[145,0,116],[56,125,162]]
const VFX=[[0,1,2],[3,4,5],[6,7,8],[4,5,3],[8,8,7],[1,3,2],[0,3,5]]
func role(g):
	return mission.roster[g] if g<mission.roster.size() else -1

func group_name(g):
	return NAMES[role(g)] if role(g)>=0 else "骑兵队"

func cast_range(g,k):
	if role(g)==5:return 152 if k==0 else 312
	return 460 if role(g)==6 else 340
const TYPES = ["Warrior","Lancer","Archer","Monk","Tower","Castle","Cavalry"]
# health, hit, attack distance, speed, period
const FOOT_SPEED=65
const UNIT_HP_MULTIPLIER=4.0
const STATS = [[132,17,39,FOOT_SPEED,1.02],[172,20,54,59,1.14],[90,14,151,65,1.24],
	[90,17,144,63,1.4],[1150,27,215,0,1.18],[3800,25,186,0,1.35],[215,54,46,FOOT_SPEED*2,1.22]]
var units = []
var heroes = []
var towers = [[],[]]
var bases = []
var commander
var fx = []
var shots = []
var warnings = []
var cues = []
var elapsed = 0.0
var points = 6
var kills = 0
var wave = 0
var next_wave = 21.0
var next_spell = 6.0
var next_think = 0.0
var reinforce_cd = 0.0
var outcome = 0
var reason = ""
var notice = ""
var note_time = 0.0
var serial = 0
var started = false

func spawn(team, kind, pos, group_id=-1, hero=false):
	var st = STATS[kind]
	var building=kind in [4,5]
	var health=float(st[0])
	if hero:
		health=[565,925,505,750,480,710,510][role(group_id)] if team==0 else 880.0
	if not building:
		health*=UNIT_HP_MULTIPLIER
	serial += 1
	var u = {id=serial, team=team, kind=kind, building=building, pos=pos, run_length=0.0, riding=false, passed={}, run_dir=Vector2.ZERO, group=group_id, hero=hero,
		hp=health, cap=health, atk=st[1], reach=st[2], speed=st[3], period=st[4],
		attacked_by={}, threat_until=0.0,fortified=0.0,forged=0.0,haste=0.0,rage=0.0,snared=0.0,ford=0.0,
		wait=0.07*(serial%7), flash=0.0, swing=0.0, walk=false, face=1 if team==0 else -1,
		road=[], plan=[], queued=false, hold=false, slot=-1, heading=1, in_rank=false, focus=-1, march=0.0, slow=0.0, guard=0.0, shield=0.0, shield_time=0.0,
		burn=0.0, tick=0.0, fury=0.0, cd=[0.0,0.0,0.0], casting=0.0, chosen=-1,
		dest=pos, marked=-1, home=pos, lane=nearest_lane(pos.y), job="hold", ordered=false}
	if hero:
		u.atk = [44,39,32,48,38,62,58][role(group_id)] if team==0 else 40
		if team==0 and role(group_id)==6:u.reach=212
		u.speed = 76.0
		u.fury = 18.0
	units.append(u)
	return u

func _init(chapter=1):
	mission=Mission.new(chapter)
	for side in 2:
		bases.append(spawn(side,5,HOME if side==0 else KEEP))
		for y in LANES.slice(0,2):
			towers[side].append(spawn(side,4,Vector2(612 if side==0 else 1788,y-6)))
	if chapter!=1:
		mission.setup(self)
		return
	for g in 3:
		var p = Vector2([821,764,821][g],[300,576,852][g])
		heroes.append(spawn(0,[0,0,3][g],p,g,true))
		for j in 4:
			var off = Vector2(51+38*(j%2),-17+38*(j/2))
			spawn(0,[0,1,2][g],p+off,g)
		set_formation(g,forms[g])
	for i in 3:spawn(0,CAV,Vector2(450+110*(i%2),686+86*(i/2)),3)
	note_time=0
	commander = spawn(1,1,Vector2(1600,576),0,true)
	for lane in 2:
		for j in 5:
			var p = Vector2(1395+43*(j%3),LANES[lane]-22+44*(j/3))
			var u = spawn(1,[0,1,2,0,2][j],p)
			if j!=2: u.job="raid"
	# Initial archers and the captain guard the enemy bank.
	commander.job="guard"

func nearest_lane(y):
	return 0 if y<576.0 else 1

func west():
	return 1020.0 if mission.chapter==4 else LEFT

func east():
	return 1380.0 if mission.chapter==4 else RIGHT

func on_river(p):
	return mission.river and p.x>west() and p.x<east()

func legal(p):
	p=Vector2(clampf(p.x,52,2348),clampf(p.y,115,1076))
	if on_river(p):
		var y = LANES[crossing(p.y)]
		if absf(p.y-y)>42:
			p.x=west()-2 if p.x<MID else east()+2
	return p

func tell(s,seconds=2.5):
	notice=s
	note_time=seconds

func alive(u):
	return u!=null and u.hp>0

func near(p,side,radius,buildings=true,injured=false):
	var best=null
	var distance=float(radius)
	for u in units:
		if u.team!=side or u.hp<=0 or (not buildings and u.building): continue
		if injured and u.hp>=u.cap: continue
		var d=minf(p.distance_to(u.pos),p.distance_to(u.pos-Vector2(0,18 if u.hero else 9)))
		if buildings and u.building: d=minf(d,p.distance_to(u.pos-Vector2(0,48)))
		if d<distance:
			distance=d
			best=u
	return best

func group_units(g,mode):
	var result=[]
	for u in units:
		if u.team!=0 or u.building or u.hp<=0 or (g>=0 and u.group!=g): continue
		if (mode==1 and not u.hero) or (mode==2 and u.hero): continue
		result.append(u)
	return result

func formation_offset(style,index,direction=1):
	if index<0:return Vector2.ZERO
	var flank=1 if index%2 else -1
	var row=index/2
	match style:
		0: return Vector2((68-34*(index/4))*direction,(20+38*(row%2))*flank)
		1: return Vector2((62-row*36)*direction,(17+row*26)*flank)
		_: return Vector2((38-52*(index/4))*direction,(42+67*(row%2))*flank)

func formation_speed(u):
	if u.team!=0 or u.group<0:return 1.0
	return [0.8,1.20,1.0][forms[u.group]]

func set_formation(g,style):
	if g<0:
		for n in 4:set_formation(n,style)
		return
	forms[g]=style
	var team=group_units(g,0)
	if team.is_empty():return
	var lead=team[0]
	var anchor=lead.pos
	var dir=lead.face
	var members=group_units(g,2)
	for i in members.size():
		var u=members[i]
		if u==lead:continue
		u.slot=i
		var spot=legal(anchor+formation_offset(style,i,dir))
		if not started:
			u.pos=spot
			u.home=spot
		else:
			u.road.push_front(spot)
			u.march=0.0 if u.queued else 0.9
		if not u.plan.is_empty():
			var end=u.plan.back()
			if u.road.size()>1 or not started:u.road[-1]=legal(end+formation_offset(style,i,u.heading))
	tell(group_name(g)+"  ·  "+FORM_NAMES[style]+"    "+FORM_INFO[style])

func segment_lane(from,to):
	if on_river(to):return crossing(to.y)
	if on_river(from):return crossing(from.y)
	if absf(from.y-LANES[2])<=120 and to.distance_to(CAMP)<118:return 2
	if (from.x-MID)*(to.x-MID)>0:return nearest_lane(from.y)
	# Estimate travel time over both bridges and the slower ford, in either direction.
	var start=west() if from.x<MID else east()
	var end=east() if from.x<MID else west()
	var best=INF
	var lane=0
	for i in LANES.size():
		var y=LANES[i]
		var cost=from.distance_to(Vector2(start,y))+to.distance_to(Vector2(end,y))
		cost+=(east()-west())/((0.30 if mission.chapter==4 else 0.48) if i==2 else 1.0)
		if cost<best:
			best=cost
			lane=i
	return lane

func stop_orders(list):
	for u in list:
		if u.team!=0 or u.building:continue
		u.road.clear()
		u.plan.clear()
		u.queued=false
		u.hold=true
		u.in_rank=false
		u.focus=-1
		u.march=0
		u.walk=false
		u.ordered=true
		if u.kind==CAV:halt_horse(u)

# Preserve the active leg and combat timers when adding a point. The plan
# holds clicked coordinates, while road contains the individual squad slots.
func append_point(list,point,target=null,replace=false):
	var p=legal(point)
	var slots=[0,0,0,0]
	var shared=[false,false,false,false]
	for u in list:
		if u.hero:shared[u.group]=true
	for u in list:
		var g=u.group
		if replace or not u.queued or u.road.is_empty():
			u.road=[]
			u.plan=[]
			u.lane=segment_lane(u.pos,p)
		u.queued=true
		u.hold=false
		u.ordered=true
		u.focus=target.id if target!=null else -1
		u.march=0.0
		u.slot=-1
		if not u.hero and list.size()>1:
			u.slot=slots[g]
			slots[g]+=1
		u.in_rank=shared[g] and list.size()>1
		var start=u.pos if u.plan.is_empty() else u.plan.back()
		if not u.plan.is_empty() and start.distance_to(p)<6:continue
		var dir=1 if p.x>=start.x else -1
		if u.plan.is_empty():u.heading=dir
		var offset=formation_offset(forms[g],u.slot,dir) if target==null else Vector2.ZERO
		if on_river(p):
			offset=Vector2(clampf(offset.x,-45,45),clampf(offset.y,-29,29))
		u.plan.append(p)
		u.road.append(legal(p+offset))
		if u.kind==CAV and target!=null and not target.building:
			var through=legal(p+start.direction_to(p)*134)
			u.plan.append(through)
			u.road.append(through)

func finish_leg(u):
	u.road.pop_front()
	if u.queued and u.plan.size()>u.road.size():u.plan.pop_front()
	if u.road.is_empty():
		u.march=0.0
		u.plan=[]
		if u.queued:u.hold=true
		u.queued=false
	elif u.queued:
		u.lane=segment_lane(u.pos,u.road.front())
		u.heading=1 if u.road.front().x>=u.pos.x else -1

func order(list,path,focus=-1,force=false):
	if path.is_empty():return
	var siege_order=focus>=0 and units.any(func(v):return v.id==focus and v.building)
	var slots=[0,0,0,0]
	var shared=[false,false,false,false]
	for u in list:
		if u.hero:shared[u.group]=true
	for u in list:
		var g=u.group
		u.ordered=true
		u.queued=false
		u.hold=false
		u.focus=focus
		u.road=[]
		u.plan=path.duplicate()
		u.heading=1 if path.back().x>=u.pos.x else -1
		u.march=99.0 if force else (0.0 if siege_order else 0.85)
		u.slot=-1
		if not u.hero and list.size()>1:
			u.slot=slots[g]
			slots[g]+=1
		u.in_rank=shared[g] and list.size()>1
		var offset=formation_offset(forms[g],u.slot,u.heading)
		u.lane=nearest_lane(u.pos.y)
		if absf(u.pos.y-LANES[2])<=120 and path[0].distance_to(CAMP)<118:u.lane=2
		for i in path.size():
			var p=path[i]
			if on_river(p):
				u.lane=crossing(p.y)
			elif i==0 and (p.x-MID)*(u.pos.x-MID)>0:
				u.lane=nearest_lane(p.y)
			if i==path.size()-1 and focus<0 and p!=KEEP:
				p+=offset
			elif on_river(p):
				p.y+=clampf(offset.y,-28,28)
			u.road.append(legal(p))
		if u.kind==CAV and focus>=0:
			var target=units.filter(func(v):return v.id==focus)
			if not target.is_empty() and not target[0].building:
				u.road.append(legal(path.back()+u.pos.direction_to(path.back())*134))

func advance(only_idle=false):
	if mission.chapter!=1:
		mission.advance(self,only_idle)
		return
	for g in 4:
		var team=group_units(g,0).filter(func(u):return not only_idle or not u.ordered)
		if team.is_empty():continue
		var lane=[0,0,1,1][g]
		if team[0].pos.x>RIGHT:
			lane=nearest_lane(team[0].pos.y)
		var path=[]
		if team[0].pos.x<RIGHT:path.append(Vector2(MID,LANES[lane]))
		if alive(towers[1][lane]):path.append(towers[1][lane].pos)
		path.append(KEEP)
		order(team,path)
		for u in team:u.lane=lane

func reinforce(g,kind):
	if g>=heroes.size():
		if points<3 or reinforce_cd>0:return false
		points-=3
		reinforce_cd=12.0
		var landing=CAMP if owner==1 else HOME+Vector2(136,85)
		for i in 2:spawn(0,CAV,landing+Vector2(0,i*65),3)
		tell("骑兵增援抵达  ·  +2")
		cue("bell")
		return true
	if points<2 or reinforce_cd>0 or heroes[g].job=="away": return false
	points-=2
	reinforce_cd=12.0
	var h=heroes[g]
	var rally=h.pos if alive(h) else Vector2(798,LANES[g%2])
	for j in 3:
		var entry=CAMP if owner==1 else HOME+Vector2(105,(g-1)*65)
		var u=spawn(0,kind,entry+Vector2(j*30,0),g)
		order([u],[rally]+h.road.duplicate())
		u.lane=h.lane
	tell(group_name(g)+" 的援军已出发  ·  +3")
	cue("bell")
	return true

func is_self(g,k):
	var id=role(g)
	return id==1 or (id in [2,5] and k==1) or (id==3 and k==0) or (id==4 and k==2)

func can_cast(g,k):
	if g>=heroes.size():return false
	var h=heroes[g]
	return alive(h) and h.casting<=0 and h.cd[k]<=0 and (k<2 or h.fury>=100)

func cast(g,k,p):
	if not can_cast(g,k): return false
	var h=heroes[g]
	h.marked=-1
	if is_self(g,k): p=h.pos
	var id=role(g)
	if (k==0 and id in [0,2,4,6]) or (id==3 and k==2) or (id==4 and k==1):
		var friendly=id in [2,3]
		var t=near(p,0 if friendly else 1,RADII[id][k],not friendly,id==2)
		if t==null:
			tell(("请选择受伤的友军" if id==2 else "请选择友军") if friendly else "请选择敌军或建筑")
			return false
		p=t.pos
		h.marked=t.id
	if h.pos.distance_to(p)>cast_range(g,k):
		tell("超出施法范围，请先靠近目标")
		return false
	h.dest=p
	h.chosen=k
	h.casting=0.8
	h.cd[k]=float(COOLDOWNS[id][k])
	if k==2: h.fury=0.0
	return true

func effect(p,kind,r=60.0,duration=0.6,label=""):
	fx.append({pos=p,kind=kind,r=r,t=duration,life=duration,label=label})

func cue(sound,position=null):
	cues.append({sound=sound,pos=position})

func emit_spell(h):
	var g=h.group
	var k=h.chosen
	var p=h.pos if is_self(g,k) else h.dest
	if role(g)>=3:
		emit_companion(h,role(g),k,p)
		return
	var r=RADII[g][k]
	var friendly=(g==1 and k<2) or (g==2 and k<2)
	for u in units:
		if u.hp<=0 or u.team!=(0 if friendly else 1): continue
		if h.marked>=0:
			if u.id!=h.marked: continue
			p=u.pos
		elif u.pos.distance_to(p)>r: continue
		if friendly:
			if u.building: continue
			if g==1:
				if k==0: u.guard=8.0
				else:
					u.shield=115.0
					u.shield_time=8.0
			else: heal(u,[210,135][k],h)
		else:
			hurt(u,[[160,110,320],[0,0,245],[0,0,120]][g][k],h)
			if g==0 and k==1: u.burn=4.0
			if k==2 and not u.building: u.slow=[2.0,2.5,5.0][g]
	# Visual lifetimes are independent of the instant damage and buff timers.
	var life=[0.62,1.35,1.2,0.96,1.45,1.15,1.05,1.42,1.55][3*g+k]
	fx.append({pos=p,kind="spell",spell=3*g+k,r=maxf(r,64),t=life,life=life,label=""})
	if k==2:cue("ultimate")
	cue([["fire","fire","blast"],["shield","shield","blast"],["heal","heal","ice"]][g][k])

func emit_companion(h,id,k,p):
	var r=RADII[id][k]
	var target=null
	if h.marked>=0:
		for u in units:
			if u.id==h.marked and alive(u):target=u
		if target==null:return
		p=target.pos
	if id==3:
		if k==0:
			for u in group_units(-1,0):
				if u.pos.distance_to(p)<=r:u.fortified=8.0
		elif k==1:zone(h,p,r,"spikes",5,46)
		else:target.forged=12.0
	elif id==4:
		if k==2:
			for u in group_units(-1,0):
				if u.pos.distance_to(p)<=r:u.haste=10.0
		else:
			var visited=[]
			var last=h.pos
			for i in (1 if k==0 else 3):
				if target==null:break
				visited.append(target.id)
				fx.append({kind="bolt",pos=last,end=target.pos,life=0.55,t=0.55,label=""})
				hurt(target,(190 if k==0 else 155)*pow(0.7,i),h)
				last=target.pos
				target=null
				var best=196.0
				for u in units:
					if u.team==1 and alive(u) and u.id not in visited and u.pos.distance_to(last)<best:
						best=u.pos.distance_to(last)
						target=u
	elif id==5:
		if k==1:h.rage=8.0
		else:
			var dir=h.pos.direction_to(p)
			if dir==Vector2.ZERO:dir=Vector2(h.face,0)
			for u in units:
				if u.team!=1 or not alive(u):continue
				if k==0:
					if h.pos.distance_to(u.pos)<=r and dir.dot(h.pos.direction_to(u.pos))>=0.36:hurt(u,188,h,true)
				else:
					var closest=Geometry2D.get_closest_point_to_segment(u.pos,h.pos,p) if h.pos!=p else p
					if closest.distance_to(u.pos)<61:hurt(u,260,h,true)
					if u.pos.distance_to(p)<r and not u.building:u.slow=3.0
			if k==2:h.pos=legal(p)
			else:p=h.pos+dir*73
	elif id==6:
		if k==0:
			var silent=target.job=="patrol" and mission.forest(h.pos) and units.all(func(v):return v.team!=1 or v.id==target.id or not alive(v) or v.pos.distance_to(target.pos)>112)
			hurt(target,target.cap*2 if silent else 220,h)
			if silent:tell("无声一箭   ·   巡哨倒下了")
		elif k==1:zone(h,p,r,"snare",6,0)
		else:zone(h,p,r,"rain",3,130)
	fx.append({pos=p,kind="spell",spell=VFX[id][k],r=maxf(48,r),t=0.94,life=0.94,label=""})
	cue("ultimate" if k==2 else ["shield","ice","fire","arrow"][id-3],p)

func zone(h,p,r,kind,duration,power):
	mission.fields.append({source=h,pos=p,radius=r,kind=kind,time=float(duration),next=0.05,power=power})

func gain(u,amount):
	if u.team!=0 or u.building or u.group<0 or u.group>=heroes.size(): return
	var h=heroes[u.group]
	if alive(h): h.fury=minf(100,h.fury+amount)

func heal(t,amount,source):
	var actual=minf(amount,t.cap-t.hp)
	if actual<=0: return
	t.hp+=actual
	gain(source,actual*0.12)
	effect(t.pos,"plus",0,0.64,"+%d"%int(actual))

# Remember each attacker for one swing plus a small margin between ticks.
# Use IDs so that a dead unit cannot be kept alive through a target reference.
func record_attack(t,attacker):
	if t.building or attacker.building or attacker.team==t.team:return
	attacker.threat_until=elapsed+attacker.period+0.2
	t.attacked_by[attacker.id]=attacker.threat_until

func hurt(t,amount,attacker,area=false):
	if not alive(t) or outcome!=0: return
	if t.kind==5 and (alive(towers[t.team][0]) and alive(towers[t.team][1])): return
	record_attack(t,attacker)
	if t.fortified>0:amount*=0.8
	if t.forged>0:amount*=0.75
	if t.rage>0:amount*=1.2
	if attacker.forged>0:amount*=1.25
	if attacker.rage>0:amount*=1.4
	if mission.chapter==5:amount*=1.08
	if t.ford>0:amount*=1.05
	if attacker.team==0 and attacker.hero:
		if role(attacker.group)==5:amount*=1+floor((1-attacker.hp/attacker.cap)*10)*0.05
		if role(attacker.group)==6 and t.hp<t.cap*0.3:amount*=1.25
	if t.team==0 and not t.building:
		var style=forms[t.group]
		amount*=[0.70,1.12,0.4 if area else 1.0][style]
	if attacker.team==0 and not attacker.building and forms[attacker.group]==1:amount*=1.20
	if t.guard>0: amount*=0.35
	if t.building: amount*=0.57
	if t.shield>0:
		var block=minf(t.shield,amount)
		t.shield-=block
		amount-=block
		gain(heroes[1],block*0.065)
	t.hp=maxf(0,t.hp-amount)
	t.flash=0.13
	gain(attacker,3 if attacker.hero else 1.3)
	gain(t,2 if t.hero else 0.6)
	if amount>=65: effect(t.pos,"hit",0,0.66,"−%d"%roundi(amount))
	if t.hp>0: return
	cue("collapse" if t.building else "fall",t.pos)
	effect(t.pos,"blast" if t.building else "dust",100 if t.building else 42)
	if mission.chapter!=1:
		mission.kill(self,t)
		return
	if t.team==1:
		kills+=1
		gain(attacker,12)
		if t.kind==4 or t.hero or kills%6==0: points+=2
	if t.kind==4:
		tell("敌塔已破！可进攻红方主堡" if t.team else "我方箭塔失守，注意回防！")
	elif t.hero: tell("敌军统帅已被击败" if t.team else NAMES[t.group]+" 已阵亡")
	if t.kind==5:
		outcome=1 if t.team else -1
		reason="敌军主堡已攻破" if t.team else "我方主堡已失守"

func ai():
	if mission.chapter!=1:
		mission.think(self)
		enemy_spell()
		return
	if elapsed>=next_wave:
		wave+=1
		next_wave+=17 if owner==-1 else 24
		var strength=[0,0]
		for u in group_units(-1,0): strength[nearest_lane(u.pos.y)]+=1
		var lane=0 if strength[0]<strength[1] else 1
		if near(KEEP,0,350,false)!=null: lane=nearest_lane(near(KEEP,0,350,false).pos.y)
		for j in mini(5+wave/3,8):
			var u=spawn(1,CAV if j==0 else [0,1,2][j%3],Vector2(1990+37*(j%3),LANES[lane]+34*(j/3)))
			u.job="raid"
		tell("红方增援  ·  "+("北桥" if lane==0 else "南桥")+" 来袭")
	var invader=near(KEEP,0,490,false)
	for u in units:
		if u.team!=1 or u.hp<=0 or u.building: continue
		var tower=towers[0][u.lane]
		var goal=tower.pos if alive(tower) else HOME
		if u.job!="raid": goal=u.home
		if u.pos.x>RIGHT and invader!=null and (u.hero or u.job!="raid" or u.id%2==0):
			goal=invader.pos
		elif u.hero:
			var intruder=near(u.home,0,320,false)
			if intruder!=null: goal=intruder.pos
			elif elapsed>44 and owner!=1:goal=CAMP
		u.road=[goal]
	enemy_spell()

func enemy_spell():
	if alive(commander) and commander.slow<=0 and elapsed>=next_spell:
		var victim=near(commander.pos,0,230,false)
		if victim!=null:
			next_spell=elapsed+10
			warnings.append({pos=victim.pos,time=1.55})
			cue("warn")

func crossing(y):
	return 2 if absf(y-LANES[2])<138 else nearest_lane(y)

func waypoint(u,p):
	return next_corner(u.pos,u.lane,p)

func next_corner(pos,preferred_lane,p):
	if not mission.river:return p
	var x=pos.x
	var at=on_river(pos)
	var lane=crossing(pos.y) if at else preferred_lane
	if on_river(p) and not at:lane=crossing(p.y)
	var y=LANES[lane]
	if at:
		if on_river(p) and crossing(p.y)==lane:return p
		return Vector2(west()-25 if p.x<MID else east()+25,y+clampf(p.y-y,-32,32))
	if (x<=west() and p.x>west()) or (x>=east() and p.x<east()):
		if absf(pos.y-y)>38:return Vector2(west()-25 if x<=west() else east()+25,y)
		return Vector2(MID+8 if x<=west() else MID-8,y+clampf(p.y-y,-30,30))
	return p

func camp_tick(dt):
	var control=0
	for u in units:
		if not u.building and alive(u) and u.pos.distance_to(CAMP)<118:control+=1 if u.team==0 else -1
	if control!=0:
		capture=clampf(capture+dt*signi(control),-4.0,4.0)
		var prev=owner
		if capture>=4:owner=1
		elif capture<=-4:owner=-1
		elif capture*owner<=0:owner=0
		if prev!=owner:
			tell({1:"夺下补给营！援军改从营地出发",0:"补给营争夺中",-1:"红方占领补给营，增援加快"}[owner])
			if owner==1:points+=2
			supply_time=0
	if owner==1:
		supply_time+=dt
		if supply_time>=18:
			supply_time-=18
			points+=2
			tell("补给营送来 2 点增援")

func attack_range(u):
	return u.reach+(35 if u.team==0 and u.group>=0 and forms[u.group]==2 and u.kind in [2,3] else 0)

func target_for(u,offensive=false):
	var target=null
	var best_priority=INF
	var score=INF
	var aggro=u.reach if u.building else maxf(attack_range(u)+25,112)
	var healing=u.kind==3 and not offensive
	var following_route=u.queued and (u.focus<0 or u.road.size()>1)
	if following_route or u.hold:aggro=attack_range(u)
	for v in units:
		if v.hp<=0 or (v.team==u.team)!=healing: continue
		if healing and (v.hp>=v.cap or v.building): continue
		if v.kind==5 and alive(towers[v.team][0]) and alive(towers[v.team][1]): continue
		var distance=u.pos.distance_to(v.pos)
		if u.job=="patrol" and not mission.alerted and not retaliating(u,v):
			if distance>44 and (u.look.dot(u.pos.direction_to(v.pos))<cos(0.57) or (mission.forest(v.pos) and distance>127)):continue
		var bonus=45 if v.kind==5 else (29 if v.kind==4 else 0)
		var retaliate=u.attacked_by.get(v.id,0.0)>elapsed
		var radius=aggro+bonus
		if not (following_route or u.hold or u.building) and (retaliate or v.id==u.focus):
			radius=maxf(radius,PURSUIT_LIMIT)
		if distance>radius:continue
		if healing and distance>attack_range(u): continue
		if mission.river and u.kind<2 and distance>attack_range(u)+bonus and absf(u.pos.x-v.pos.x)>85 and (u.pos.x-MID)*(v.pos.x-MID)<0 and not on_river(u.pos): continue
		# Focus and distance only break ties within the same priority.
		var priority=0
		if not healing and not u.building:
			if v.building:priority=3
			elif retaliate:priority=0
			elif v.threat_until>elapsed:priority=1
			else:priority=2
		var rank=distance-bonus
		if v.id==u.focus: rank-=500
		if healing: rank=v.hp/v.cap*100
		if priority<best_priority or (priority==best_priority and rank<score):
			best_priority=priority
			score=rank
			target=v
	if healing and target==null:
		return target_for(u,true)
	return target

func retaliating(u,v):
	return u.attacked_by.get(v.id,0.0)>elapsed

func halt_horse(u):
	u.run_length=0.0
	u.riding=false
	u.passed.clear()
	u.run_dir=Vector2.ZERO

func ride(u,from):
	var motion=u.pos-from
	if motion.length()<0.2 or (on_river(u.pos) and crossing(u.pos.y)==2):
		halt_horse(u)
		return
	var heading=motion.normalized()
	if u.run_dir.dot(heading)<0.5:halt_horse(u)
	u.run_dir=heading
	u.run_length+=motion.length()
	if u.run_length<CHARGE_DISTANCE:return
	u.riding=true
	for v in units:
		if v.team==u.team or v.hp<=0 or v.building or u.passed.has(v.id):continue
		var closest=Geometry2D.get_closest_point_to_segment(v.pos,from,u.pos)
		if v.pos.distance_to(closest)>37:continue
		u.passed[v.id]=true
		var impact=u.atk*(2.0 if v.kind==0 and not v.hero else 1.0)
		hurt(v,impact,u)
		u.swing=0.33
		effect(v.pos,"dust",30,0.32)
		cue("charge",v.pos)

func cavalry_step(u,dt):
	# A moving horse follows the order through the enemy ranks, ignoring body blocking.
	if u.road.is_empty():return false
	if not u.riding:
		# Keep the planned charge path and siege focus after a counterattack.
		var enemy=target_for(u)
		if enemy!=null and not enemy.building and (u.pos.distance_to(enemy.pos)<=u.reach or (u.march<=0 and enemy.threat_until>elapsed)):
			halt_horse(u)
			u.march=0
			return false
	var p=u.road.front()
	if p.distance_to(u.pos)<12:
		finish_leg(u)
		if u.road.is_empty():
			halt_horse(u)
			return false
		p=u.road.front()
	for tower in towers[1-u.team]+[bases[1-u.team]]:
		if not alive(tower):continue
		var gap=tower.pos.distance_to(u.pos)
		if gap<(82 if tower.kind==5 else 66):
			halt_horse(u)
			u.march=0
			return false
	var prev=u.pos
	var dest=waypoint(u,p)
	var speed=u.speed*formation_speed(u)
	speed*=terrain_speed(u)
	u.pos=legal(prev.move_toward(dest,speed*dt*(1.25 if u.march>1 else 1)))
	u.walk=true
	if absf(dest.x-prev.x)>1:u.face=signf(dest.x-prev.x)
	ride(u,prev)
	return true

func terrain_speed(u):
	var mult=1.4 if u.haste>0 else 1.0
	mult*=mission.Land.speed(mission.chapter,u.pos)
	if u.snared>0:mult*=0.5
	if u.ford>0:return mult*0.3
	if on_river(u.pos) and crossing(u.pos.y)==2:mult*=0.48
	return mult

func update_unit(u,dt):
	if u.job=="store":
		u.flash=maxf(0,u.flash-dt)
		return
	u.fortified-=dt
	u.forged-=dt
	u.rage-=dt
	u.haste-=dt
	u.snared-=dt
	u.ford-=dt
	if mission.chapter==4 and on_river(u.pos) and crossing(u.pos.y)==2:u.ford=3.0
	u.walk=false
	u.flash=maxf(0,u.flash-dt)
	u.swing=maxf(0,u.swing-dt)
	u.slow=maxf(0,u.slow-dt)
	u.wait=maxf(0,u.wait-dt)
	u.guard-=dt
	u.shield_time-=dt
	if u.shield_time<=0: u.shield=0
	if u.burn>0:
		u.burn-=dt
		u.tick-=dt
		if u.tick<=0:
			hurt(u,14,heroes[0])
			u.tick=1.0
			if not alive(u): return
	if u.hero:
		for k in 2: u.cd[k]=maxf(0,u.cd[k]-dt)
		if u.slow>0: u.casting=0
		if u.casting>0:
			u.casting-=dt
			if u.casting<=0: emit_spell(u)
			return
	if u.slow>0:
		if u.kind==CAV:halt_horse(u)
		return
	u.march=maxf(0,u.march-dt)
	if u.kind==CAV and cavalry_step(u,dt):return
	var t=target_for(u) if u.march<=0 else null
	var dest=u.pos
	if t!=null:
		u.face=1 if t.pos.x>=u.pos.x else -1
		var reach=attack_range(u)+(45 if t.kind==5 else (29 if t.kind==4 else 0))
		if u.pos.distance_to(t.pos)<=reach:
			if u.wait<=0:
				u.wait=u.period/(1.3 if u.haste>0 else 1.0)
				u.swing=0.4
				if u.kind==3 and t.team==u.team: heal(t,u.atk,u)
				elif u.reach>100:
					cue("arrow",u.pos)
					record_attack(t,u)
					shots.append({from=u.pos-Vector2(0,67 if u.building else 19),victim=t,src=u,t=0.0,life=0.32})
				else:
					var melee=u.atk*1.3 if u.kind==0 and t.kind==1 else u.atk
					if u.kind==CAV:
						halt_horse(u)
						melee=u.atk*0.5
					hurt(t,melee,u)
					cue("sword" if u.hero else "steel",u.pos)
			return
		dest=t.pos
	elif not u.road.is_empty():
		dest=u.road.front()
		var stop_distance=13.0 if not u.queued or u.hero else 24.0
		if u.kind==3 and dest==KEEP: stop_distance=135.0
		if u.pos.distance_to(dest)<stop_distance:
			finish_leg(u)
			return
	else: return
	if u.building: return
	var step=waypoint(u,dest)
	u.walk=true
	if absf(step.x-u.pos.x)>1: u.face=signf(step.x-u.pos.x)
	var pace=u.speed*formation_speed(u)
	if u.in_rank and not u.queued and u.march<=1 and t==null and not on_river(u.pos):
		var leader=heroes[u.group]
		if alive(leader) and leader.in_rank and not leader.road.is_empty() and leader.road.back().distance_to(u.road.back())<170:
			pace=FOOT_SPEED*formation_speed(u)
			if not u.hero and not on_river(leader.pos) and (not mission.river or (leader.pos.x-MID)*(u.pos.x-MID)>0):
				var spot=leader.pos+formation_offset(forms[u.group],u.slot,u.heading)
				if u.pos.distance_to(spot)>13 and u.pos.distance_to(leader.pos)<280:
					step=waypoint(u,legal(spot))
					pace*=1.4
	pace*=terrain_speed(u)
	u.pos=legal(u.pos.move_toward(step,pace*dt*(1.25 if u.march>1 else 1.0)))

func step(dt):
	if outcome or not started: return
	elapsed+=dt
	if mission.chapter==1:camp_tick(dt)
	else:mission.tick(self,dt)
	reinforce_cd=maxf(0,reinforce_cd-dt)
	if elapsed>=next_think:
		next_think=elapsed+0.4
		ai()
	for w in warnings.duplicate():
		w.time-=dt
		if w.time<=0 or not alive(commander):
			warnings.erase(w)
			if alive(commander):
				for u in group_units(-1,0):
					if u.pos.distance_to(w.pos)<94: hurt(u,135,commander,true)
					if u.kind==CAV and u.pos.distance_to(w.pos)<94:u.slow=1.0
				effect(w.pos,"quake",94)
				cue("blast",w.pos)
	for s in shots.duplicate():
		s.t+=dt
		if s.t>=s.life:
			hurt(s.victim,s.src.atk,s.src)
			shots.erase(s)
	for f in fx.duplicate():
		f.t-=dt
		if f.t<=0: fx.erase(f)
	for u in units:
		if alive(u): update_unit(u,dt)
	# Soft separation keeps rank and file legible in a melee.
	for i in units.size():
		var a=units[i]
		if not alive(a) or a.building: continue
		for j in range(i):
			var b=units[j]
			if not alive(b) or b.building: continue
			if a.team!=b.team and (a.riding or b.riding):continue
			var gap=a.pos-b.pos
			if gap.length_squared()>=784: continue
			var push=(gap.normalized() if gap!=Vector2.ZERO else Vector2.RIGHT)*minf(100*dt,(28-gap.length())*0.5)
			a.pos=legal(a.pos+push)
			b.pos=legal(b.pos-push)
	units=units.filter(func(u): return u.hp>0 or u.hero or u.building)
	if mission.chapter!=1:
		mission.finish(self)
		return
	if not outcome and (elapsed>=240 or heroes.all(func(h):return h.hp<=0)):
		outcome=-1
		reason="攻城时间已耗尽" if elapsed>=240 else "我方英雄全部阵亡"
