extends SceneTree
const Game=preload("res://game/siege.gd")
func _init():
	var failures=0
	for tactic in ["idle","rush","casual","skills"]:
		var sim=Game.new()
		sim.started=true
		if tactic!="idle": sim.advance()
		for i in 4801:
			if tactic=="skills" and i%20==0:
				var h=sim.heroes[0]
				var victim=sim.near(h.pos,1,285)
				if victim!=null:
					for skill in [2,1,0]:
						if sim.cast(0,skill,victim.pos):break
				if sim.near(sim.heroes[1].pos,1,150)!=null:
					for k in [2,1,0]:
						if sim.cast(1,k,Vector2.ZERO):break
				sim.cast(2,1,Vector2.ZERO)
				if sim.points>=2 and sim.reinforce_cd<=0:sim.reinforce(0,2)
			if tactic=="casual" and i%160==0:
				var p=sim.heroes[0].pos
				var victim=sim.near(p,1,278)
				if victim!=null:sim.cast(0,1,victim.pos)
				if i>0 and i%320==0:sim.reinforce(0,0)
			sim.step(0.05)
			sim.cues.clear()
			if i%600==0 or sim.outcome:
				print(tactic," time ",int(sim.elapsed)," result ",sim.outcome," bases ",sim.bases.map(func(u):return int(u.hp)), " towers ",sim.towers[1].map(func(u):return int(u.hp))," heroes ",sim.heroes.map(func(u):return [int(u.hp),Vector2i(u.pos)])," n=",sim.units.size())
			if sim.outcome:break
		var expected=-1 if tactic in ["idle","rush"] else 1
		if sim.outcome!=expected:
			printerr("Unexpected result for ",tactic)
			failures+=1
	quit(1 if failures else 0)
