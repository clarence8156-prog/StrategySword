extends Node2D
const Game=preload("res://game/siege.gd")
const Land=preload("res://game/landscape.gd")
const ROOT="res://assets/tiny_swords/"
const FREE=ROOT+"free/"
const TILES="Terrain/Tileset/"
const UI="UI Elements/UI Elements/"
var cache={}
var bridge=preload("res://assets/tiny_swords/legacy_cc0/Terrain/Bridge/Bridge_All.png")
var decor=[]
var valley=ColorRect.new()
var chapter=1
# Bake thousands of static meadow strokes and decorations only on map changes.
var background=SubViewport.new()
var paper=Node2D.new()
func set_chapter(number):
	chapter=number
	valley.material.set_shader_parameter("chapter",chapter)
	paper.queue_redraw()
	background.render_target_update_mode=SubViewport.UPDATE_ONCE
var rng=RandomNumberGenerator.new()

func update_clock(t):
	valley.material.set_shader_parameter("clock",t)

func pic(path):
	if not cache.has(path):
		cache[path]=load(FREE+path+".png")
	return cache[path]

func patch(tex,where,source):
	paper.draw_texture_rect_region(tex,where,source)

func _ready():
	valley.size=Game.WORLD
	valley.mouse_filter=Control.MOUSE_FILTER_IGNORE
	valley.material=ShaderMaterial.new()
	valley.material.shader=preload("res://game/valley.gdshader")
	valley.z_index=-1
	add_child(valley)
	background.size=Vector2i(Game.WORLD)
	background.transparent_bg=true
	background.disable_3d=true
	background.render_target_update_mode=SubViewport.UPDATE_DISABLED
	add_child(background)
	background.add_child(paper)
	paper.draw.connect(bake)
	var layer=Sprite2D.new()
	layer.texture=background.get_texture()
	layer.centered=false
	# Offscreen canvas renders premultiplied pixels.
	layer.material=CanvasItemMaterial.new()
	layer.material.blend_mode=CanvasItemMaterial.BLEND_MODE_PREMULT_ALPHA
	add_child(layer)
	rng.seed=190815
	for side in 2:
		for j in 54:
			var x=rand(0,1085)
			var y=rand(8,138) if j%2==0 else rand(1060,1215)
			decor.append([Vector2(x if side==0 else 2400-x,y),"tree",rand(0.53,0.85),rng.randi_range(1,4)])
		for i in 23:
			var x=rand(0,90)
			decor.append([Vector2(x if side==0 else 2400-x,rand(156,1145)),"tree",rand(0.54,0.83),rng.randi_range(1,3)])
		for i in 70:
			var p=Vector2(rand(98,1080),[187,398,467,705,985][i%5]+rand(-35,35))
			if p.x<400 and absf(p.y-576)<173:continue
			if side:p.x=2400-p.x
			decor.append([p,"bush" if i%3 else "rock",rand(0.58,0.96),rng.randi_range(1,4)])
		for center in [Vector2(227,250),Vector2(250,968),Vector2(580,511),Vector2(712,1034),Vector2(956,184),Vector2(1018,728)]:
			for j in 6:
				var p=center+Vector2(rand(-66,66),rand(-40,40))
				if side:p.x=2400-p.x
				decor.append([p,"tree",rand(0.47,0.8),rng.randi_range(1,4)])
	for pos in [Vector2(389,206),Vector2(423,999),Vector2(2015,229),Vector2(1976,1002),Vector2(231,431),Vector2(2171,431)]:
		decor.append([pos,"house",0.74,rng.randi_range(1,3)])
	for pos in [Vector2(376,911),Vector2(410,932),Vector2(1983,937),Vector2(677,156),Vector2(722,135)]:
		decor.append([pos,"sheep",0.75,1])
	decor.sort_custom(func(a,b): return a[0].y<b[0].y)

func rand(a,b): return rng.randf_range(a,b)

func sprite(canvas,path,pos,scale_factor=1.0,frame_w=0,idx=0,flip=false,tint=Color.WHITE):
	var tex=pic(path)
	var w=tex.get_width() if not frame_w else frame_w
	var size=Vector2(w,tex.get_height())*scale_factor
	var dst=Rect2((pos-size*0.5).round(),size.round())
	if flip: dst.size.x*=-1
	canvas.draw_texture_rect_region(tex,dst,Rect2((idx%(tex.get_width()/w))*w,0,w,tex.get_height()),tint)

func bake():
	draw_ground()
	land(paper,0)

func draw_ground():
	rng.seed=1024+chapter
	Land.paths(self,paper,chapter)
	Land.borders(self,paper,chapter)
	if chapter==5:
		for i in 135:
			var p=Vector2(rand(0,2400),rand(20,1140))
			paper.draw_arc(p,rand(34,83),1.1,1.97,11,Color("ffecaa44"),3,true)
		return
	# Meadow flower beds and clumps of grass along the eroded banks.
	for i in (230 if chapter==1 else 65):
		var p=Vector2(rand(95,1099),rand(78,1110))
		if i%2:p.x=2400-p.x
		if chapter==4 and absf(p.x-1200)<182:continue
		if p.x<470 or p.x>1930 or absf(p.y-576)<42 or absf(absf(p.y-576)-276)<58:continue
		var color=[Color("f8ce5f"),Color("fbf4b9"),Color("b1b0ef"),Color("ffd89c")][i%4]
		for j in rng.randi_range(4,13):
			var q=(p+Vector2(rand(-28,28),rand(-10,10))).round()
			paper.draw_rect(Rect2(q,Vector2(5,3)),Color("385c3978"))
			paper.draw_line(q,q+Vector2(3,-6),Color("6e9649"),2)
			if j%3==1:paper.draw_rect(Rect2(q+Vector2(0,-6),Vector2(4,3)),color)
	if chapter not in [1,4]:return
	var extra=84 if chapter==4 else 0
	for i in 90:
		var y=rand(0,1152)
		if absf(y-576)<56 or absf(absf(y-576)-276)<55:continue
		var q=Vector2(1200+(-1 if i%2 else 1)*(rand(91,105)+extra),y)
		for j in 5:
			var at=q+Vector2(rand(-7,7),rand(-4,4))
			var tip=at+Vector2(rand(-7,7),-rand(5,18))
			paper.draw_line(at,tip,Color("43643b"),4)
			paper.draw_line(at,tip-Vector2(0,2),Color("9dbd52"),2)
			if j==1:paper.draw_line(tip,tip-Vector2(1,6),Color("a26934"),3)
	for i in 27:
		var q=Vector2(rng.randi_range(1110-extra,1288+extra),rng.randi_range(542,608))
		var size=Vector2(rand(7,19),rand(5,12))
		paper.draw_rect(Rect2(q.round(),size),Color("34696387"))
		paper.draw_rect(Rect2(q.round()-Vector2(2,3),size),Color("ceb983ad"))
		paper.draw_line(q-Vector2(2,4),q+Vector2(size.x-3,-4),Color("f2efd590"),2)
	for y in [300,852]:
		paper.draw_rect(Rect2(1082-extra,y-38,236+extra*2,96),Color(0.09,0.19,0.23,0.32))
		for off in [-22,22]:
			patch(bridge,Rect2(1074-extra,y+off-26,252+extra*2,54),Rect2(18,0,156,64))
		for x in [1086-extra,1294+extra]:
			for y2 in [y-39,y+43]:
				patch(bridge,Rect2(x,y2-10,20,26),Rect2(0,0,23,32))

func standard(c,p,side,t):
	var dir=-1 if side else 1
	var dark=Color("7b2b2b") if side else Color("21345c")
	var light=Color("dc4035") if side else Color("307ad3")
	c.draw_line(p,p+Vector2(23,9),Color("0d1b3273"),5,true)
	c.draw_line(p,p-Vector2(0,68),Color("52351d"),5,true)
	c.draw_line(p,p-Vector2(0,68),Color("f9ca67"),1.6,true)
	c.draw_circle(p-Vector2(0,70),4,Color("ffdd81"))
	for j in 10:
		var sway=sin(t*3-j*0.51)
		var a=p+Vector2(j*3*dir,-63+sway*2)
		var stripe=light.lerp(dark,sway*0.33+0.37)
		var b=a+Vector2(0,26-maxi(0,j-5)*3)
		c.draw_line(a,b,stripe,3.5)
		for tip in [a,b]:c.draw_rect(Rect2(tip-Vector2(2,1),Vector2(4,2)),Color("f2be59"))
		if j>1 and j<7:c.draw_line(a+Vector2(0,7+abs(j-4)*2),a+Vector2(0,19-abs(j-4)*2),Color("fff1a3"),3)

func details(canvas,t):
	for side in 2:
		for y in [300,852]:
			if chapter in [1,4]:standard(canvas,Vector2((1430 if side else 970) if chapter==4 else (1345 if side else 1055),y-50),side,t)
			if chapter==1:standard(canvas,Vector2(1702 if side else 698,y+58),side,t+0.9)
	if chapter in [1,4]:water(canvas,t)
	drift(canvas,t)

func water(canvas,t):
	for i in 64:
		var x=(1030+(i*37)%341) if chapter==4 else 1112+(i*37)%171
		var y=fmod(i*61+t*7,1152)
		if minf(absf(y-300),absf(y-852))<58:continue
		canvas.draw_rect(Rect2(x,y,8+sin(t*2+i)*6,2),Color("cef8e683"))
	for i in 17:
		var y=fmod(i*143+t*10,1152)
		if minf(absf(y-300),absf(y-852))<58:continue
		var p=Vector2(1122+(i*71)%154,y)
		var len=pow(maxf(sin(t*2.7+i*57),0),5)*6
		if len>0.5:
			canvas.draw_line(p-Vector2(len*1.5,0),p+Vector2(len*1.5,0),Color("fffde9"),1.6,true)
			canvas.draw_line(p-Vector2(0,len),p+Vector2(0,len),Color.WHITE,1.6,true)
	for i in 5:
		var y=[187,385,464,735,1017][i]
		var p=Vector2(1135 if i%2 else 1264,y)
		sprite(canvas,"Terrain/Decorations/Rocks in the Water/Water Rocks_0"+str(1+i%4),p,0.83,64,int(t*9))
func land(canvas,t):
	for obj in decor:
		var p=obj[0]
		if chapter>1 and obj[1] in ["house","sheep"]:continue
		if chapter==5 and obj[1]!="rock":continue
		if chapter in [3,6] and obj[1]=="tree" and (p.x<100 or p.x>2300):
			sprite(canvas,"Terrain/Resources/Wood/Trees/Tree3",p-Vector2(0,42),obj[2],192,int(p.y),false,Color("748ba2"))
			continue
		if chapter>1 and p.x>110 and p.x<2290 and p.y>148 and p.y<1050:
			if chapter==2 or obj[1]=="tree" or (chapter==4 and absf(p.x-1200)<230):continue
		if chapter in [3,6] and obj[1] in ["house","sheep"]:continue
		if chapter==2 and p.distance_to(Vector2(487,578))<125:continue
		var s=obj[2]
		var n=str(obj[3])
		var f=int(t*7+p.x)
		if obj[1]=="tree" or obj[1]=="house":
			canvas.draw_set_transform(p+Vector2(19,3),0.24,Vector2(1,0.41))
			canvas.draw_circle(Vector2.ZERO,76*s,Color("14283926"))
			canvas.draw_circle(Vector2.ZERO,56*s,Color("0b1f362d"))
			canvas.draw_set_transform(Vector2.ZERO)
		match obj[1]:
			"tree":
				var h=256 if obj[3]<=2 else 192
				sprite(canvas,"Terrain/Resources/Wood/Trees/Tree"+n,p-Vector2(0,(h/2-36)*s),s,192,f)
			"bush":sprite(canvas,"Terrain/Decorations/Bushes/Bushe"+n,p,s,128,f)
			"rock":sprite(canvas,"Terrain/Decorations/Rocks/Rock"+n,p,s)
			"sheep":sprite(canvas,"Terrain/Resources/Meat/Sheep/Sheep_Idle",p,s,128,f)
			"house":sprite(canvas,"Buildings/"+("Blue" if p.x<1200 else "Red")+" Buildings/House"+n,p-Vector2(0,34),s)
func drift(canvas,t):
	for i in 44:
		var p=Vector2(fposmod(i*337+t*16,2400),fposmod(i*613+9*sin(t+i*13)+t*4,1152))
		if chapter==5:
			canvas.draw_line(p,p+Vector2(25,-3),Color("ffe1a34d"),1.6,true)
			continue
		if absf(p.x-1200)<97:continue
		var fade=pow(maxf(sin(t*1.5+i),0.0),3)
		if fade>0.1:
			canvas.draw_circle(p,5,Color("fff798",fade*0.26))
			canvas.draw_circle(p,1.8,Color("fffdd1",fade))
