extends SceneTree
# A 60 Hz input trace, real rendering. Sample gameplay clocks separately
# from wall time to distinguish an intentional slow clock from dropped frames.
var b
var last=0
var failed=false
func _initialize():
	run.call_deferred()

func sample(label,count):
	var costs=[]
	var stamps={}
	var motion={}
	var s=b.sim
	var h=s.heroes[0]
	var runner=s.heroes[1]
	for i in count:
		b._process(1.0/60)
		await RenderingServer.frame_post_draw
		var now=Time.get_ticks_usec()
		costs.append((now-last)*0.001)
		last=now
		motion[b.render_pos(runner) if b.has_method("render_pos") else runner.pos]=true
		var remainder=b.render_time() if b.has_method("render_time") else 0.0
		if label=="release":stamps[snappedf(maxf(0,h.casting-remainder),0.0001)]=true
		elif label=="impact":
			for fx in s.fx:
				if fx.kind=="spell":stamps[snappedf(fx.t-remainder,0.0001)]=true
		else:stamps[s.elapsed]=true
	costs.sort()
	print(label," frames=",count," states=",stamps.size()," moving=",motion.size()," median_ms=",costs[count/2]," p95_ms=",costs[int(count*0.95)]," max_ms=",costs[-1])
	if label in ["release","impact"] and stamps.size()<count*0.8:failed=true
	if label=="aim" and motion.size()<count*0.8:failed=true

func run():
	b=load("res://battle.tscn").instantiate()
	b.record_path=""
	root.add_child(b)
	b.set_process(false)
	b.set_process_input(false)
	b.reset()
	var s=b.sim
	b.start()
	s.order(s.group_units(1,0),[Vector2(180,576)])
	s.heroes[0].fury=100
	b.pointer=b.to_global(s.heroes[0].pos+Vector2(212,15))
	for i in 22:
		b._process(1.0/60)
		await RenderingServer.frame_post_draw
	last=Time.get_ticks_usec()
	await sample("move",60)
	b.skill(2)
	await sample("aim",60)
	b.aiming=-1
	if not s.cast(0,2,b.world_at(b.pointer)):failed=true
	await sample("release",48)
	await sample("impact",45)
	b.paused=5
	var frozen=s.elapsed
	var clock=b.clock
	await sample("pause",12)
	if s.elapsed!=frozen or b.clock!=clock:failed=true
	b.sound.enabled=false
	await create_timer(0.4).timeout
	b.queue_free()
	await process_frame
	await process_frame
	quit(1 if failed else 0)
