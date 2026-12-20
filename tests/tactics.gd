extends SceneTree
const Game=preload("res://game/siege.gd")
const Rider=preload("res://game/rider.gd")
var failed=false

func check(ok,description):
	if not ok:
		printerr("FAIL: ",description)
		failed=true
	else:print("PASS: ",description)

func check_health():
	var sim=Game.new()
	check(sim.heroes.map(func(h):return h.cap)==[2260.0,3700.0,2020.0] and sim.commander.cap==3520,"fourfold hero and commander health")
	check(sim.units.all(func(u):return u.hp==u.cap),"full initial health")
	var expected={0:528,1:688,2:360,3:360,Game.CAV:860}
	for team in 2:
		check(sim.bases[team].cap==3800 and sim.towers[team].all(func(t):return t.cap==1150),"unchanged structures "+str(team))
		for kind in expected:
			var unit=sim.spawn(team,kind,Vector2.ZERO,0)
			check(unit.hp==expected[kind] and unit.hp==unit.cap,"spawn health "+str(team)+" "+Game.TYPES[kind])

func _init():
	check_health()
	var sim=Game.new()
	var riders=sim.group_units(3,0)
	var horse=riders[0]
	check(Rider.pose_for(horse)==Rider.Pose.IDLE,"cavalry idle")
	check(horse.speed==2*sim.group_units(0,2)[0].speed,"base speed 130 vs 65")
	horse.pos=Vector2(250,1000)
	var a=sim.spawn(1,0,Vector2(485,1000))
	var b=sim.spawn(1,0,Vector2(565,1000))
	var c=sim.spawn(1,2,Vector2(655,1000))
	sim.order([horse],[Vector2(875,1000)])
	for i in 20:sim.update_unit(horse,0.05)
	check(horse.pos.x==380 and not horse.riding,"not charged after 130 px")
	check(Rider.pose_for(horse)==Rider.Pose.RUN,"upright running pose")
	for i in 3:sim.update_unit(horse,0.05)
	check(horse.riding,"charge at 144 px")
	check(Rider.pose_for(horse)==Rider.Pose.CHARGE,"lowered lance on charge")
	for i in 49:sim.update_unit(horse,0.05)
	check(horse.pos.x>c.pos.x and a.hp==a.cap-108 and b.hp==b.cap-108,"pierce two ranks for 108 each")
	check(c.hp==c.cap-54,"ordinary charge damage against archers")
	horse.slow=1.0
	sim.update_unit(horse,0.05)
	check(not horse.riding and horse.run_length==0,"stun resets momentum")
	horse.slow=0.0
	var blocker=sim.spawn(1,0,horse.pos+Vector2(40,0))
	horse.wait=0
	var pos=horse.pos
	sim.update_unit(horse,0.05)
	check(blocker.hp==blocker.cap-27 and horse.pos==pos,"blocked before charge, 27 melee")
	check(Rider.pose_for(horse)==Rider.Pose.THRUST,"stationary melee thrust")
	for frame in 4:
		check(Rider.frame_for(horse,0,Rider.Pose.THRUST)==frame,"thrust frame "+str(frame))
		sim.update_unit(horse,0.1)
	horse.pos=Vector2(1150,576)
	horse.run_length=160
	sim.ride(horse,Vector2(1140,576))
	check(not horse.riding,"shallow water cancels charge")
	for i in 3:
		sim.set_formation(0,i)
		var soldier=sim.group_units(0,2)[0]
		var prev=soldier.hp
		sim.hurt(soldier,10,sim.commander,true)
		check(is_equal_approx(prev-soldier.hp,[7.0,11.2,4.0][i]),"formation damage "+str(i))
	check(sim.attack_range(sim.heroes[0])==39,"Jeanne keeps sword reach when dispersed")
	var archer=sim.spawn(0,2,sim.heroes[0].pos,0)
	check(sim.attack_range(archer)==186,"dispersed archer range")
	sim.commander.pos=Vector2(1900,576)
	horse.pos=Game.CAMP
	for i in 82:sim.camp_tick(0.05)
	check(sim.owner==1 and sim.points==8,"capture supply camp")
	sim.reinforce(3,6)
	check(sim.units[-1].hp==860 and sim.units[-2].hp==860,"reinforcements at full scaled health")
	check(sim.group_units(3,0).size()==5 and sim.points==5,"buy two riders at camp")
	var foot=sim.heroes[1]
	sim.order([foot],[Vector2(1200,576),Vector2(1440,576)],-1,true)
	for i in 450:sim.update_unit(foot,0.05)
	check(foot.pos.x>1390,"ford crossing")
	quit(1 if failed else 0)
