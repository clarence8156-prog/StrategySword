extends Node2D
const Game=preload("res://game/siege.gd")
const ROOT="res://assets/tiny_swords/"
const FREE=ROOT+"free/"
const TILES="Terrain/Tileset/"
const UI="UI Elements/UI Elements/"
var cache={}
var bridge=preload("res://assets/tiny_swords/legacy_cc0/Terrain/Bridge/Bridge_All.png")
var decor=[]
var rng=RandomNumberGenerator.new()

func pic(path):
	if not cache.has(path):
		cache[path]=load(FREE+path+".png")
	return cache[path]

func patch(tex,where,source):
	draw_texture_rect_region(tex,where,source)

func _ready():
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
			decor.append([p,"bush" if i%3 else "rock",rand(0.64,1.13),rng.randi_range(1,4)])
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

func _draw():
	rng.seed=1024
	draw_rect(Rect2(Vector2.ZERO,Game.WORLD),Color("47aba9"))
	var tile=pic(TILES+"Tilemap_color1")
	for row in 24:
		for col in 50:
			if col in [23,24,25,26]: continue
			var edge=2 if col==22 else (0 if col==27 else 1)
			patch(tile,Rect2(col*48,row*48,48,48),Rect2(edge*64,64,64,64))
	for i in 3900:
		var p=Vector2(rng.randi_range(0,2400),rng.randi_range(0,1152))
		if absf(p.x-1200)<108:continue
		draw_rect(Rect2(p,Vector2(4,3)),[Color("759e51"),Color("c7d96c"),Color("eadd86")][i%3])
	for y in Game.LANES:
		for side in 2:
			var path=PackedVector2Array()
			for p in [Vector2(185,576),Vector2(356,576),Vector2(477,y),Vector2(658,y),Vector2(876,y+9),Vector2(1094,y)]:
				path.append(p if not side else Vector2(2400-p.x,p.y))
			var ratio=0.63 if y==576 else 1.0
			for width in [81,73,61]:
				draw_polyline(path,Color({81:"abbf61",73:"d1bb73",61:"e2c788"}[width]),width*ratio)
			for i in 950:
				var j=rng.randi_range(0,4)
				var offset=rand(-39,39)
				var p=path[j].lerp(path[j+1],rand(0,1))+Vector2(rand(-5,5),offset*ratio)
				draw_rect(Rect2(p.round(),Vector2(rng.randi_range(3,11),rng.randi_range(2,5))),Color("bad065") if absf(offset)>33 else [Color("cfb378"),Color("ecd398")][i%2])
	draw_rect(Rect2(1102,532,196,88),Color("82c9ad"))
	for i in 82:
		draw_rect(Rect2(rng.randi_range(1105,1280),rng.randi_range(531,619),rng.randi_range(5,16),6),Color("bad8ae") if i%4 else Color("80a68c"))
	for y in [300,852]:
		draw_rect(Rect2(1082,y-38,236,96),Color(0.09,0.19,0.23,0.32))
		for off in [-22,22]:
			patch(bridge,Rect2(1074,y+off-26,252,54),Rect2(18,0,156,64))
		for x in [1086,1294]:
			for y2 in [y-39,y+43]:
				patch(bridge,Rect2(x,y2-10,20,26),Rect2(0,0,23,32))

func details(canvas,t):
	for i in 64:
		var x=1112+(i*37)%171
		var y=fmod(i*61+t*7,1152)
		if minf(absf(y-300),absf(y-852))<58:continue
		canvas.draw_rect(Rect2(x,y,8+sin(t*2+i)*6,3),Color("87d6c3"))
	for i in 5:
		var y=[187,385,464,735,1017][i]
		var p=Vector2(1135 if i%2 else 1264,y)
		sprite(canvas,"Terrain/Decorations/Rocks in the Water/Water Rocks_0"+str(1+i%4),p,0.83,64,int(t*9))
	for obj in decor:
		var p=obj[0]
		var s=obj[2]
		var n=str(obj[3])
		var f=int(t*7+p.x)
		match obj[1]:
			"tree":
				var h=256 if obj[3]<=2 else 192
				sprite(canvas,"Terrain/Resources/Wood/Trees/Tree"+n,p-Vector2(0,(h/2-36)*s),s,192,f)
			"bush":sprite(canvas,"Terrain/Decorations/Bushes/Bushe"+n,p,s,128,f)
			"rock":sprite(canvas,"Terrain/Decorations/Rocks/Rock"+n,p,s)
			"sheep":sprite(canvas,"Terrain/Resources/Meat/Sheep/Sheep_Idle",p,s,128,f)
			"house":sprite(canvas,"Buildings/"+("Blue" if p.x<1200 else "Red")+" Buildings/House"+n,p-Vector2(0,34),s)
