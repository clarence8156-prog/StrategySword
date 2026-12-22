extends RefCounted
# World-space paths and slow ground shared by rendering, combat and the minimap.
const WELLS=[Vector2(1550,328),Vector2(810,801)]
const WOODS=[Vector2(714,314),Vector2(955,800),Vector2(1360,442),Vector2(1620,830)]
const TRACKS=[
	[],
	[[0,610,410,612,658,589,1020,605,1570,523,2400,548],[600,0,543,272,658,589,630,822,395,1152],[36,255,543,272,862,244,1020,605,970,921,630,822,231,840],[1570,523,1730,855,2150,1152]],
	[[0,737,398,545,702,566,899,428,1163,408,1450,250,1715,184],[899,428,1170,672,1380,717,1675,890,2040,802,2400,922],[1450,250,1720,540,2040,802],[1170,672,936,964,514,1037]],
	[[0,703,590,674,804,563,1020,574],[590,674,690,390,812,300,1024,300],[590,674,785,829,1024,852],[1376,300,1634,300,2074,185,2400,200],[1376,852,1776,845,2084,969,2400,887],[1390,576,1613,605,2046,501,2400,551]],
	[[0,368,440,585,810,801,1214,674,1550,328,1915,372,2400,609],[440,585,692,329,1159,226,1550,328],[810,801,1385,944,1807,873,2400,609]],
	[[0,922,470,792,892,924,1280,842,1570,625,1808,501,2085,424,2400,421],[470,792,616,483,956,313,1210,174,1644,259,1808,501],[892,924,1181,620,956,313],[1570,625,1830,870,2280,965]]
]
# Ellipses in world space. Areas without roads are still traversable.
const ROUGH=[
	[],[],
	[Vector4(720,276,156,115),Vector4(1190,890,200,107),Vector4(1490,538,185,101)],
	[],
	[Vector4(934,499,194,104),Vector4(1550,744,242,111),Vector4(2004,642,112,86)],
	[Vector4(795,574,125,113),Vector4(1368,648,133,90)]
]
const PACE=[1.0,1.0,0.55,1.0,0.62,0.57]
const HINTS=["","麦田间的小路通往哨门。北坡先到，东道随后。","暗色荆棘减速，借林间空隙绕过巡哨。","宽河拦路。守北岸桥头，再把长枪调至浅滩。","绕开红沙丘，沿盐道在两井间调兵。","避开石滩，借四片林荫逼近东北营帐。"]

static func trails(n):
	var result=[]
	for coords in TRACKS[n-1]:
		var path=PackedVector2Array()
		for i in range(0,coords.size(),2):path.append(Vector2(coords[i],coords[i+1]))
		result.append(path)
	return result

static func speed(n,p):
	for area in ROUGH[n-1]:
		if ((p-Vector2(area.x,area.y))/Vector2(area.z,area.w)).length_squared()<1:return PACE[n-1]
	return 1.0

static func ink(n):
	return [Color("00000000"),Color("efd29b"),Color("9b805b"),Color("dac499"),Color("ffe0a1"),Color("949689")][n-1]

static func paths(b,paper,n):
	var rng=b.rng
	var tone=ink(n)
	var width=78 if n==2 or n==4 else 54
	if n==5:width=39
	for line in trails(n):
		for size in [width+22,width+12,width]:
			paper.draw_polyline(line,Color(tone,0.19 if size>width else 0.52),size,true)
			for p in line:paper.draw_circle(p,size*0.5,Color(tone,0.19))
		for i in range(1,line.size()):
			var a=line[i-1]
			var edge=line[i]-a
			var along=edge.normalized()
			var normal=along.orthogonal()
			for j in int(edge.length()/6):
				var p=a+along*j*6
				for d in [-1,1]:
					var offset=normal*d*(13+2*sin(j*0.28))
					paper.draw_line(p+offset,p+offset+along*7,Color("3e291f30"),2)
					var grit=p+normal*d*rng.randf_range(1,width*0.69)
					paper.draw_rect(Rect2(grit,Vector2(rng.randi_range(2,7),3)),Color("fff1bf55") if j%3 else Color("42251e33"))
	for area in ROUGH[n-1]:
		var p=Vector2(area.x,area.y)
		var r=Vector2(area.z,area.w)
		var shade={3:Color("142535"),5:Color("a55329"),6:Color("283e39")}[n]
		for j in 6:
			paper.draw_set_transform(p,0,r*(1.08-j*0.055))
			paper.draw_circle(Vector2.ZERO,1,Color(shade,0.15))
		paper.draw_set_transform(Vector2.ZERO)
		for j in 35:
			var q=p+Vector2.from_angle(j*2.4)*r*sqrt((j+1)/36.0)
			if n==5:
				paper.draw_arc(q,24,0.8,2.4,9,Color("ffde944d"),3)
			elif n==3:
				b.sprite(paper,"Terrain/Decorations/Bushes/Bushe"+str(1+j%4),q,0.8,128,j,false,Color("7296aa"))
			else:b.sprite(paper,"Terrain/Decorations/Rocks/Rock"+str(1+j%4),q,1.12)
		if n==5:
			for j in 7:b.sprite(paper,"Terrain/Decorations/Rocks/Rock"+str(1+j%4),p+Vector2(j*23-75,sin(j)*24),1.3,0,0,false,Color("f5b072"))

static func farms(b,c):
	for p in [Vector2(1090,318),Vector2(1408,318),Vector2(1230,831),Vector2(1548,831),Vector2(1902,289),Vector2(2205,289)]:
		c.draw_rect(Rect2(p-Vector2(145,103),Vector2(290,206)),Color("93633c"))
		for j in 13:
			var origin=p+Vector2(-137+22*j,-98)
			c.draw_rect(Rect2(origin,Vector2(18,196)),Color("cb8b38"))
			for k in 21:
				var q=origin+Vector2(b.rand(3,13),10+k*9)
				c.draw_line(q,q+Vector2(2,-12),Color("ffd566") if (j+k)%3 else Color("e7ad44"),5)
		for d in [-1,1]:
			var start=p+Vector2(-149,d*102)
			c.draw_line(start,start+Vector2(298,0),Color("583726"),6)
			c.draw_line(start,start+Vector2(298,0),Color("dda05b"),2)
			for j in 7:
				var q=start+Vector2(j*49,0)
				c.draw_rect(Rect2(q-Vector2(3,10),Vector2(7,16)),Color("73442f"))
				c.draw_circle(q-Vector2(0,10),4,Color("eac480"))
	for p in [Vector2(158,485),Vector2(345,488),Vector2(335,304),Vector2(770,764),Vector2(416,830),Vector2(786,422)]:
		b.sprite(c,"Buildings/Blue Buildings/House"+str(b.rng.randi_range(1,3)),p,0.91)

static func borders(b,c,n):
	var rng=b.rng
	if n==2:farms(b,c)
	if n==4:
		for side in [-1,1]:
			for j in 4:
				var q=Vector2(1200+side*182,668+20*j)
				c.draw_rect(Rect2(q-Vector2(64,8),Vector2(126,18)),Color("513529"))
				c.draw_rect(Rect2(q-Vector2(61,8),Vector2(120,14)),Color("b6885e"))
				for k in [-1,1]:c.draw_circle(q+Vector2(k*52,0),4,Color("663d23"))
		for pos in [Vector2(225,559),Vector2(389,560),Vector2(341,892),Vector2(187,887)]:
			b.sprite(c,"Buildings/Blue Buildings/House2",pos,0.89)
	if n==5:
		for center in [Vector2(420,204),Vector2(1094,945),Vector2(1320,165),Vector2(1850,1000),Vector2(2200,198)]:
			for j in 14:
				var pos=center+Vector2(b.rand(-152,152),b.rand(-66,66))
				b.sprite(c,"Terrain/Decorations/Rocks/Rock"+str(j%4+1),pos,b.rand(1.4,3),0,0,false,Color("ebab7d"))
	if n in [3,6]:
		var tint=Color("7594bc") if n==3 else Color("749b88")
		var groves=[Vector2(569,197),Vector2(932,827),Vector2(1254,224),Vector2(1627,705),Vector2(1934,416),Vector2(2202,990)] if n==3 else [Vector2(317,423),Vector2(663,960),Vector2(1085,497),Vector2(1439,274),Vector2(1950,725),Vector2(2167,805)]
		for center in groves:
			for j in 16:
				var p=center+Vector2(b.rand(-110,110),8*j-106)
				b.sprite(c,"Terrain/Resources/Wood/Trees/Tree3",p,b.rand(0.46,0.84),192,j,false,tint)
		if n==6:
			var court=Vector2(2098,513)
			for x in range(-7,8):
				for y in range(-5,6):
					c.draw_rect(Rect2(court+Vector2(x*34+(y%2)*13,y*29),Vector2(32,27)),Color("979485" if rng.randf()>0.5 else "818573",0.59))
