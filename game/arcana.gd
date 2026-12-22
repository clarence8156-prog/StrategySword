extends Node2D

const G=preload("res://game/siege.gd")
const SHEET=preload("res://assets/battle/arcana.png")
const LIGHT=preload("res://game/arcana.gdshader")
const TONES=[Color("ff882f"),Color("ff661c"),Color("ff9c3e"),Color("ffcf72"),Color("58baff"),Color("ffac42"),Color("61ffb0"),Color("68ffc9"),Color("76ddff")]
const RECT=[Rect2(6,1,402,402),Rect2(430,1,395,400),Rect2(839,1,410,399),
	Rect2(14,405,391,381),Rect2(426,411,396,367),Rect2(838,411,410,361),
	Rect2(5,793,404,383),Rect2(432,790,390,391),Rect2(837,791,410,385)]
var scene
var time=0.0
var floor_pass=false
var between=0.0

func _ready():
	scene=get_parent()
	material=ShaderMaterial.new()
	material.shader=LIGHT
	texture_filter=TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	z_index=-1 if floor_pass else 2

func stamp(id,p,w,h,opacity=1.0,angle=0.0,tint=Color.WHITE):
	if opacity<=0:return
	draw_set_transform(p,angle)
	draw_texture_rect_region(SHEET,Rect2(-w/2,-h/2,w,h),RECT[id],Color(tint,opacity))
	draw_set_transform(Vector2.ZERO)

func spark(p,r,c):
	if r<0.35:return
	var pts=PackedVector2Array()
	for j in 8:
		pts.append(p+Vector2.from_angle(j*PI/4)*Vector2(0.78,1.25)*r*(0.24 if j%2 else 1.0))
	draw_colored_polygon(pts,c)

func halo(p,r,c,alpha):
	for i in range(6,0,-1):
		draw_circle(p,r*i/6,Color(c,alpha*(7-i)/21))

func wave(p,r,c,alpha,phase=0.0):
	if r<2:return
	draw_arc(p,r,0,TAU,80,Color(c,alpha*0.34),4,true)
	for i in 6:
		var a=i*PI/3+phase
		draw_arc(p,r,a+0.09,a+0.96,16,Color(c,alpha),1.75,true)
		var tip=p+Vector2.from_angle(a)*r
		spark(tip,4.7,Color(Color.WHITE,alpha))

func targeting(sim):
	var h=sim.heroes[scene.group]
	var k=scene.aiming
	var target=scene.world_at(scene.pointer)
	var role=sim.role(scene.group)
	var r=G.RADII[role][k]
	var reach=sim.cast_range(scene.group,k)
	var ok=scene.render_pos(h).distance_to(target)<=reach
	var c=TONES[G.VFX[role][k]] if ok else Color("ff4a4d")
	draw_dashed_line(scene.render_pos(h),target,Color(c,0.76),1.7,7,true,true)
	draw_arc(scene.render_pos(h),reach,0,TAU,144,Color("fff5cea0"),1.8,true)
	draw_circle(target,r,Color("0a0d274d"))
	draw_circle(target,r,Color(c,0.14))
	wave(target,r,c,0.97,time*0.7)
	stamp(3,target,r*1.95,r*1.95,0.52,-time*0.32)
	for i in 4:
		var v=Vector2.from_angle(i*PI/2)
		draw_line(target+v*6,target+v*14,Color.WHITE,2,true)
	if not ok:scene.hud.label_at(self,"超出施法范围",target+Vector2(0,r+21),16,Color("ffaf9e"),true)

func cast(h,sim):
	var id=G.VFX[sim.role(h.group)][h.chosen]
	var c=TONES[id]
	var t=clampf(1-(h.casting-between)/0.8,0,1)
	var src=scene.render_pos(h)-Vector2(0,35)
	var target=h.dest
	if h.marked!=-1:
		for unit in sim.units:
			if unit.id==h.marked:target=scene.render_pos(unit)
	var r=G.RADII[sim.role(h.group)][h.chosen]
	var radius=38 if r==0 else r
	# Charge and projectile motion use the simulation windup, including slow motion.
	halo(src,57,c,0.36)
	stamp(3,scene.render_pos(h)+Vector2(0,6),106,56,0.88,0.0)
	draw_arc(scene.render_pos(h),36,-PI*0.5,t*TAU-PI*0.5,48,Color.WHITE,2.2,true)
	for i in 13:
		var f=fposmod(i*0.618+t*1.45,1.0)
		var a=TAU*i/13+t*2.8
		spark(src+Vector2(cos(a)*36*(1-f),28-f*70),5*sin(PI*f),c.lightened(0.42))
	if not sim.is_self(h.group,h.chosen):
		draw_circle(target,radius,Color(c,0.12))
		wave(target,radius,c,0.8,-t*1.4)
		stamp(3,target,radius*1.86,radius*1.86,t*0.79,t)
	if id==0 or id==2 or id==6:
		var meteor=id==2
		var launch=target+Vector2(145,-305) if meteor else src
		var end=target-Vector2(0,14)
		var dir=launch.direction_to(end)
		var f=smoothstep(0.28,1.0,t)
		var pos=launch.lerp(end,f)
		var size=137 if meteor else 73
		for j in 9:
			var q=launch.lerp(end,maxf(0,f-j*0.026))
			draw_circle(q,size*(0.14-j*0.012),Color(c,(9-j)*0.056))
		if id==6:
			spark(pos,16,Color.WHITE)
		else:
			stamp(0,pos-dir*size*0.27,size,size,smoothstep(0.12,0.3,t),dir.angle()-3*PI/4)
	else:
		spark(src+Vector2(0,-8),6+t*11,Color("fff7cc"))

func motes(p,r,t,c,total=26):
	for i in total:
		var f=t*1.24-fmod(i*0.371,0.38)
		if f<=0 or f>=1:continue
		var a=i*2.4+f*0.86
		var q=p+Vector2(cos(a),sin(a)*0.62)*r*(0.48+0.46*sin(i*91.0))-Vector2(0,f*(56+i%74))
		var alpha=sin(PI*f)
		if i%3:
			draw_line(q,q+Vector2(1,5+5*alpha),Color(c,alpha),1.8,true)
		else:spark(q,alpha*7,Color(c.lightened(0.52),alpha))

func shards(p,r,t,c,ice=false):
	for i in 17:
		var angle=i*2.4
		var v=Vector2.from_angle(angle)
		var f=clampf(t*1.37-fmod(i*0.721,0.32),0,1)
		if f<=0 or f>=1:continue
		var base=p+v*r*(0.27+fmod(i*0.758,0.68))*sqrt(f)
		var height=sin(PI*f)*float(27+i%7*9)
		var q=base-Vector2(0,height)
		var w=(4+i%6)*sin(PI*sqrt(f))
		# At birth and expiry a fragment can be narrower than a screen pixel.
		if w<0.5:continue
		if ice:
			q=base-Vector2(0,height*0.5)
			w*=0.85
		# Triangulate in object space. Very small faces lose precision at world X > 1000.
		draw_set_transform(q,0.47*v.x,Vector2.ONE*w)
		var a=Vector2(-1,0)
		var b=Vector2(1,0.23)
		var tip=Vector2(0,-4.0 if ice else -1.43)
		var foot=Vector2(0,1.5)
		var mid=Vector2(0,-0.34)
		draw_colored_polygon(PackedVector2Array([mid,b,tip]),Color("3281d7") if ice else Color("693d32"))
		draw_colored_polygon(PackedVector2Array([a,mid,tip]),c)
		draw_colored_polygon(PackedVector2Array([a,mid,b,foot]),Color("2557a0") if ice else Color("412b2a"))
		draw_line(tip,mid,Color("fffdea"),0.12,true)
		draw_line(a,tip,Color("fff3c9"),0.23,true)
		draw_set_transform(Vector2.ZERO)

func spiral(p,r,t,ice):
	for j in 3:
		var path=PackedVector2Array()
		for i in 30:
			var s=float(i)/29
			var a=t*10.0+j*TAU/3+s*3.7
			var x=cos(a)*r*(0.3+0.57*s)
			path.append(p+Vector2(x,sin(a)*18-(s+0.1)*r*0.85))
		var col=Color("9ffaff") if ice else Color("ffb230")
		draw_polyline(path,Color(col,sin(t*PI)*0.48),5,true)
		draw_polyline(path,Color(Color.WHITE,sin(t*PI)*0.81),1.5,true)

func spell(f):
	var id=f.spell
	var t=1-maxf(f.t-between,0.0)/f.life
	var c=TONES[id]
	var p=f.pos
	var r=f.r
	var grow=1-pow(1-clampf(t*2.8,0,1),3)
	var alpha=1-smoothstep(0.44,1,t)
	var size=grow*r
	if floor_pass:
		halo(p,r*1.13,c,alpha*0.44)
		draw_circle(p,size,Color("221328",0.16*alpha))
		wave(p,r*sqrt(t),c,alpha,t)
		if id in [2,5]:stamp(5,p,size*2.18,size*2.0,alpha)
		if id==7:stamp(7,p-Vector2(0,32),size*0.62,size*0.62,alpha*0.9)
		return
	if t<0.17:halo(p,r*0.65,Color.WHITE,(1-t/0.17)*0.65)
	match id:
		0:
			stamp(2,p,size*1.8,size*1.6,alpha,-0.33)
			spark(p,37*alpha,Color("fffde3"))
		1:
			stamp(2,p,size*2.28,size*1.55,alpha,t*0.72)
			stamp(1,p-Vector2(0,size*0.54),size*1.52,size*1.56,alpha)
			spiral(p,size,t,false)
		2:
			stamp(2,p,size*2.28,size*1.93,alpha,-t*0.24)
			shards(p,r,t,c)
			for i in 6:
				var q=p+Vector2.from_angle(i*PI/3)*r*t
				stamp(0,q,36,36,alpha,i*PI/3-3*PI/4)
		3:
			stamp(3,p,size*1.8,size*1.3,alpha)
			shards(p,r*0.72,t,c)
			wave(p,size*0.76,c,alpha,-t)
		4:
			var center=p-Vector2(0,18)
			draw_arc(center,size*0.78,-PI,0,64,Color(c,0.64*alpha),3,true)
			for j in 11:
				var dir=Vector2.from_angle(PI+j*PI/10)
				draw_line(center+dir*size*0.78,center+dir*size*0.52,Color(c,0.32*alpha),2,true)
			stamp(4,p-Vector2(0,83+18*t),size*0.76,size*0.68,alpha)
		5:
			shards(p,r,t,c)
			wave(p,size,c,alpha,-t)
		6,7:
			for j in 7:
				var u=fposmod(t+j*0.38,1)
				var at=p+Vector2(cos(j*4.7+t)*size*0.79,sin(j*4.7+t)*size*0.5)
				draw_line(at,at-Vector2(0,60+85*u),Color(c,0.42*alpha*sin(PI*u)),4,true)
				spark(at-Vector2(0,105*u),10*alpha,Color("efffdc"))
			if id==7:
				stamp(6,p-Vector2(0,83),size*0.9,size*0.79,alpha)
			else:stamp(7,p-Vector2(0,41),size*1.72,size*1.91,alpha)
		8:
			stamp(3,p,size*2.04,size*2.04,alpha*0.55,t,Color(0.35,1.1,1.8))
			for j in 6:
				var a=j*TAU/6
				var edge=p+Vector2.from_angle(a)*size*0.75
				var scale_factor=0.75+sin(j*12.7+0.5)*0.25
				stamp(8,edge-Vector2(0,25),size*0.52*scale_factor,size*0.65*scale_factor,alpha,0.35*cos(a))
			shards(p,r,t,c,true)
			spiral(p,size*0.82,t,true)
	motes(p,r,t,c)

func _draw():
	if scene.screen!="battle":return
	var sim=scene.sim
	time=scene.anim
	between=scene.render_time()
	if floor_pass:
		for f in sim.fx:
			if f.kind=="spell":spell(f)
		return
	if scene.aiming>=0:targeting(sim)
	for warning in sim.warnings:
		var t=1-maxf(warning.time-between,0.0)/1.55
		var pos=warning.pos
		draw_circle(pos,94,Color("ac0a1b",0.2+t*0.18))
		draw_arc(pos,94,0,TAU,76,Color("ff3028"),3.6,true)
		stamp(3,pos,187,187,0.72,t*PI*0.58,Color(1.3,0.33,0.23))
		wave(pos,t*94,Color("fff3ab"),1.0,-t*PI)
		for j in 4:
			var a=j*PI/2
			var v=Vector2.from_angle(a)
			var mid=pos+v*(107-7*sin(t*PI*6))
			draw_polyline(PackedVector2Array([mid+v.rotated(0.63)*12,mid,mid+v.rotated(-0.63)*12]),Color("ff4828"),4,true)
	for h in sim.heroes:
		if h.hp>0 and h.casting>0:cast(h,sim)
	for f in sim.fx:
		if f.kind=="spell":spell(f)
		elif f.kind=="bolt":
			var points=PackedVector2Array([f.pos])
			for j in range(1,8):
				points.append(f.pos.lerp(f.end,j/8.0)+Vector2.from_angle(j*32+time*15)*11)
			points.append(f.end)
			draw_polyline(points,Color("87c2ff",f.t/f.life),7,true)
			draw_polyline(points,Color.WHITE,2,true)
	for u in sim.units:
		if u.hp<=0 or u.building:continue
		if u.shield>0 or u.guard>0:
			var tint=Color("ffcf74") if u.guard>0 else Color("89ddff")
			var center=scene.render_pos(u)-Vector2(0,13)
			draw_circle(center,32,Color(tint,0.13))
			draw_arc(center,32,0,TAU,36,Color(tint,0.8),1.5,true)
			draw_arc(center,29,-2.94,-1.6,12,Color("edfcff"),2.4,true)
			spark(center+Vector2.from_angle(time*2)*32,5,tint)
		if u.slow>0.1:
			stamp(8,scene.render_pos(u)-Vector2(0,4),46,34,minf(u.slow,0.95))
		if u.flash>0.05:
			spark(scene.render_pos(u)-Vector2(5*u.face,14),u.flash*89,Color("fff8d9"))
		if u.hero and u.swing>0.13 and u.kind<2:
			var end=1-u.swing*2.5
			var a=(PI if u.face<0 else 0)+u.face*end*3.0
			var center=scene.render_pos(u)-Vector2(0,14)
			draw_arc(center,42,a-1.98,a-0.45,18,Color("ffad5e80"),6,true)
			draw_arc(center,44,a-1.98,a-0.45,18,Color("fff2c6"),2,true)
	var slots=[]
	for f in sim.fx:
		if f.label=="":continue
		var t=1.0-f.t/f.life
		var p=f.pos-Vector2(0,37+46*sqrt(t))
		if f.kind=="plus":p.x+=29
		for prior in slots:
			if absf(p.x-prior.x)<52 and absf(p.y-prior.y)<19:p.y=prior.y-20
		slots.append(p)
		var tint=Color("a4ffb9") if f.kind=="plus" else Color("fff0ae")
		scene.hud.label_at(self,f.label,p,18,Color(tint,1-smoothstep(0.72,1,t)),true)
