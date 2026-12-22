extends RefCounted

static func bakehouse(b):
	var p=Vector2(214,724)
	var f=int(b.anim*8)
	b.field.sprite(b,"Buildings/Blue Buildings/House2",p-Vector2(30,58),0.94)
	b.field.sprite(b,"Units/Blue Units/Pawn/Pawn_Idle Wood",p+Vector2(-8,19),0.56,192,f)
	b.draw_set_transform(p+Vector2(45,12))
	b.draw_rect(Rect2(-43,-12,85,21),Color("432c27"))
	b.draw_circle(Vector2(0,-15),37,Color("4e3329"))
	b.draw_arc(Vector2(0,-15),31,PI,TAU,12,Color("bd7951"),10)
	for i in 9:
		var d=Vector2.from_angle(PI+i*PI/8)
		b.draw_line(Vector2(0,-15)+d*26,Vector2(0,-15)+d*36,Color("81422f"),2)
	b.draw_circle(Vector2(0,-15),21,Color("321d22"))
	b.draw_circle(Vector2(0,-13),15,Color("ac321c"))
	b.draw_arc(Vector2(0,-13),10,0,PI,12,Color("ffae29"),5)
	b.field.sprite(b,"Particle FX/Fire_01",Vector2(0,-16),0.77,64,f+3)
	b.draw_rect(Rect2(-44,-3,88,13),Color("8f5131"))
	b.draw_rect(Rect2(-45,-3,90,4),Color("e9b66e"))
	for i in 6:
		var t=fposmod(b.anim*0.36+i/6.0,1)
		b.draw_circle(Vector2(sin(t*6)*9,-48-t*70),6+t*11,Color("ffebcb",0.38*(1-t)))
	b.draw_set_transform(Vector2.ZERO)
	b.hud.label_at(b,"面包炉",p+Vector2(20,48),18,Color("fff3cc"),true)

static func well(b,p,opened):
	# Keep the centre of the capture area free for units.
	b.draw_set_transform(p-Vector2(62,13))
	b.draw_rect(Rect2(-32,-13,64,28),Color("624336"))
	for row in 2:
		for i in 4:
			b.draw_rect(Rect2(-31+i*16,-11+row*12,14,10),Color("cf9964") if (row+i)%2 else Color("f1c587"))
	b.draw_rect(Rect2(-32,-15,64,6),Color("352833"))
	for x in [-28,24]:
		b.draw_rect(Rect2(x,-61,6,56),Color("52311e"))
		b.draw_line(Vector2(x,-61),Vector2(x,-5),Color("bf7842"),2)
	b.draw_rect(Rect2(-36,-60,72,7),Color("8e4626"))
	b.draw_rect(Rect2(-36,-60,72,2),Color("ffce7d"))
	b.draw_line(Vector2(1,-53),Vector2(1,-19),Color("f7dda3"),2)
	if opened:
		b.draw_rect(Rect2(-23,-14,47,4),Color("79e8fd"))
		b.draw_rect(Rect2(-9,-32,20,13),Color("83503a"))
		b.draw_rect(Rect2(-10,-32,22,4),Color("a1e9ff"))
	else:
		for i in 2:
			var y=-15-i*7
			b.draw_rect(Rect2(-33,y,66,6),Color("a66839"))
			b.draw_rect(Rect2(-33,y,66,2),Color("f3b760"))
			for x in [-21,20]:b.draw_circle(Vector2(x,y+3),1.8,Color("3b2531"))
	b.draw_set_transform(Vector2.ZERO)

static func ground(b):
	var s=b.sim
	var m=s.mission
	for zone in m.Land.ROUGH[m.chapter-1]:
		b.hud.label_at(b,{3:"荆棘",5:"流沙",6:"碎石"}[m.chapter]+" · 减速",Vector2(zone.x,zone.y),16,Color("ffebbf"),true)
	if m.defense:
		if m.chapter==2:bakehouse(b)
		b.hud.label_at(b,"哨门" if m.chapter==2 else "渡口",m.goal-Vector2(0,163),21,Color("ffedbb"),true)
		b.hud.world_bar(b,m.goal+Vector2(-65,45),130,s.bases[0].hp/s.bases[0].cap,Color("67caff"))
		if m.chapter==4:
			var p=Vector2(1200,702)
			b.hud.label_at(b,"浅滩  ·  骑兵失速",Vector2(1200,492),17,Color.WHITE,true)
			# One crossing per minute. The last boat marks the time remaining.
			p.x+=142*(fposmod(minf(239.99,s.elapsed),60.0)/30.0-1)
			b.draw_set_transform(p,0.08*sin(s.elapsed*2))
			for i in 3:
				b.field.sprite(b,"Units/Blue Units/Pawn/Pawn_Idle",Vector2(-23+i*13,-7),0.29,192,int(b.anim*6)+i)
			b.draw_colored_polygon(PackedVector2Array([Vector2(-34,0),Vector2(34,0),Vector2(16,14),Vector2(-22,14)]),Color("794229"))
			b.draw_line(Vector2(-32,0),Vector2(33,0),Color("edbc77"),3)
			b.draw_line(Vector2.ZERO,Vector2(0,-46),Color("5a331c"),3)
			b.draw_colored_polygon(PackedVector2Array([Vector2(3,-42),Vector2(3,-5),Vector2(26,-6)]),Color("fff0c1"))
			b.draw_set_transform(Vector2.ZERO)
	elif m.chapter==5:
		for i in 2:
			var p=m.WELLS[i]
			var done=m.wells[i]>=4
			var color=Color("91f4ff") if done else Color("ffe7a1")
			b.ring(p,130,color)
			for j in [0,1,3]:
				var q=p+Vector2.from_angle(j*PI/2+0.6)*93
				b.field.sprite(b,"Terrain/Decorations/Bushes/Bushe1",q,0.83,128,int(b.anim*7))
			b.hud.label_at(b,("北井" if i==0 else "南井")+("   ·   已开井" if done else "   ·   驻守 4 秒"),p-Vector2(0,147),20,color,true)
			b.hud.world_bar(b,p+Vector2(-55,143),110,m.wells[i]/4,color)
			well(b,p,done)
			if done:b.field.standard(b,p+Vector2(54,0),false,b.anim)
	elif m.raid:
		if m.chapter==6:
			b.field.sprite(b,"Buildings/Red Buildings/Barracks",Vector2(2206,542),0.82,0,0,false,Color("b997ac"))
			b.field.sprite(b,"Particle FX/Fire_01",Vector2(2146,572),0.69,64,int(b.anim*9))
			b.hud.label_at(b,"中军帐",Vector2(2206,457),18,Color("ffdfab"),true)
			for p in m.WOODS:
				b.draw_circle(p,155,Color("27754958"))
				for j in 8:
					var a=j*PI/4
					b.draw_arc(p,155,a,a+0.68,20,Color("9bdb9799"),2,true)
					if j%2:
						b.field.sprite(b,"Terrain/Resources/Wood/Trees/Tree3",p+Vector2.from_angle(a)*150-Vector2(0,42),0.52,192,int(b.anim*7),false,Color("7fb7b1"))
				b.hud.label_at(b,"林荫",p-Vector2(0,127),16,Color("bcf4c7"),true)
		for i in 2:
			var tower=s.towers[1][i]
			if tower.hp>0:
				var name=["箭库","沥青棚"][i] if m.chapter==3 else "望楼"
				b.hud.label_at(b,name,tower.pos-Vector2(0,125),19,Color("ffd48a"),true)
		for u in m.scouts:
			if not s.alive(u) or m.alerted:continue
			var a=u.look.angle()
			var poly=PackedVector2Array([u.pos])
			var color=Color("ff7051") if m.found.has(u.id) else Color("ffd172")
			for j in 29:
				var dir=Vector2.from_angle(a-0.57+j*1.14/28)
				poly.append(u.pos+dir*m.vision(u))
			b.draw_colored_polygon(poly,Color(color,0.16))
			poly.append(u.pos)
			b.draw_polyline(poly,Color(color,0.83),2,true)
			if m.chapter==6:b.draw_arc(u.pos,m.vision(u)/2,a-0.57,a+0.57,24,Color("b5efba"),2,true)
			b.field.sprite(b,"Particle FX/Fire_01",u.pos+Vector2(4,-39),0.44,64,int(b.anim*10))
	if m.chapter==5 and m.survivors<=5:
		for u in s.units:
			if u.team==1 and u.hp>0:b.ring(u.pos,34+4*sin(b.anim*4),Color("ff6653"))
	for z in m.fields:
		var c=Color("91e08e") if z.kind=="snare" else Color("ffdfab")
		b.draw_circle(z.pos,z.radius,Color(c,0.13))
		b.ring(z.pos,z.radius,c)
		for j in 18:
			var p=z.pos+Vector2.from_angle(j*2.4)*(j%6+1)*z.radius*0.15
			if z.kind=="rain":
				p+=Vector2(21,-84)*fposmod(z.time*2+0.17*j,1)
				b.draw_line(p,p+Vector2(5,-19),c,2.5,true)
			else:b.draw_line(p,p+Vector2(4,-9-7*sin(j+b.anim*6)),c,3,true)
