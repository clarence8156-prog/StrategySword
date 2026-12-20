extends SceneTree

const Game=preload("res://game/siege.gd")
var failures=0

func check(ok,label):
	if not ok:
		printerr("FAIL: ",label)
		failures+=1

func _init():
	for team in 2:
		for kind in [0,1,2,3,Game.CAV]:
			check_priority(team,kind,false)
		if team==0:
			for kind in [0,3]:check_priority(team,kind,true)
		else:check_priority(team,1,true)
	check_siege()
	check_retaliation()
	print("Targeting failures: ", failures)
	quit(1 if failures else 0)

func check_priority(team,kind,hero):
	var sim=Game.new()
	var pos=Vector2(620,300)
	var unit=sim.spawn(team,kind,pos,0,hero)
	var ally=sim.spawn(team,0,pos+Vector2(0,35),0)
	var tower=sim.spawn(1-team,4,pos+Vector2(40,0))
	var close=sim.spawn(1-team,0,pos+Vector2(-32,0),0)
	var archer=sim.spawn(1-team,2,pos+Vector2(86,0),0)
	var lancer=sim.spawn(1-team,1,pos+Vector2(0,-51),0)
	sim.units=[tower,unit,ally,close,archer,lancer]
	unit.focus=tower.id
	var label=" team %d, kind %d, hero %s"%[team,kind,hero]
	check(sim.target_for(unit).id==close.id,"unit before focused tower"+label)
	archer.wait=0
	archer.focus=ally.id
	sim.update_unit(archer,0.05)
	check(sim.target_for(unit).id==archer.id,"defend ally before arrow lands"+label)
	sim.hurt(unit,10,lancer)
	if kind==3:
		check(sim.target_for(unit).id==unit.id,"keep healer support"+label)
		sim.heal(unit,unit.cap,unit)
	check(sim.target_for(unit).id==lancer.id,"counter direct attacker first"+label)
	sim.elapsed+=3
	check(sim.target_for(unit).id==close.id,"stale threat expires"+label)
	for enemy in [close,archer,lancer]:enemy.hp=0
	check(sim.target_for(unit).id==tower.id,"return to siege"+label)

func check_siege():
	var sim=Game.new()
	var h=sim.heroes[0]
	var tower=sim.towers[1][0]
	h.pos=tower.pos-Vector2(105,0)
	sim.units=[h,tower]
	sim.order([h],[tower.pos],tower.id)
	h.wait=0
	sim.update_unit(h,0.05)
	check(h.walk and tower.hp==tower.cap and sim.shots.is_empty(),"Jeanne must close on the tower")
	for i in 15:sim.update_unit(h,0.05)
	check(tower.hp<tower.cap and sim.shots.is_empty(),"sword hits tower in melee")
	var tower_hp=tower.hp
	var foe=sim.spawn(1,2,h.pos-Vector2(135,0))
	sim.hurt(h,14,foe)
	h.wait=0
	sim.update_unit(h,0.05)
	check(h.walk and h.face<0 and foe.hp==foe.cap and sim.shots.is_empty(),"Jeanne pursues archer without firing")
	for i in 30:sim.update_unit(h,0.05)
	check(foe.hp<foe.cap and h.pos.distance_to(foe.pos)<=39 and tower.hp==tower_hp and sim.shots.is_empty(),"counter archer with sword at close range")
	foe.hp=0
	h.wait=0
	for i in 35:sim.update_unit(h,0.05)
	check(tower.hp<tower_hp and h.road.front()==tower.pos,"resume original tower order")
	var far=sim.spawn(1,0,h.pos+Vector2(220,0))
	check(sim.cast(0,0,far.pos),"fire arrow remains a ranged active spell")
	for i in 17:sim.update_unit(h,0.05)
	check(far.hp<far.cap,"fire arrow lands")

func check_retaliation():
	for kind in [0,Game.CAV]:
		var sim=Game.new()
		var pos=Vector2(1650,300)
		var unit=sim.spawn(0,kind,pos,0)
		var tower=sim.spawn(1,4,pos+Vector2(60,0))
		var archer=sim.spawn(1,2,pos-Vector2(145,0))
		sim.units=[unit,tower,archer]
		sim.order([unit],[tower.pos],tower.id)
		sim.hurt(unit,14,archer)
		sim.update_unit(unit,0.05)
		check(unit.pos.x<pos.x and unit.focus==tower.id,"pursue while keeping focus "+str(kind))
		sim.stop_orders([unit])
		var held=unit.pos
		sim.update_unit(unit,0.05)
		check(unit.pos==held,"no chase while holding "+str(kind))
