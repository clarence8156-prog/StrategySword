extends RefCounted
const Book=preload("res://game/chronicle.gd")
const PAINTINGS=preload("res://assets/campaign/chapters.png")
const LINES=Book.OPEN[0]
const AVATARS={
	"让娜":"Jeanne", "兰斯洛":"Lancelot", "艾拉":"Aela", "皮埃尔":"Pierre",
	"玛格丽特":"Marguerite", "吉尔":"Gilles", "贝特朗":"Bertrand", "伊莎贝尔":"Isabelle",
	"阿兰":"Alain", "克洛德":"Claude", "奥黛特":"Odette", "菲利普":"Philippe"
}
const SKIP_RECT=Rect2(1122,42,262,62)
const LANDSCAPE=preload("res://assets/title/lorraine.png")
const LOGO=preload("res://assets/title/poem_of_fire.png")
const ITEMS=["story","quick","guide","sound","music","chapters"]
const GOLD=Color("e5bd79")
const IVORY=Color("fff0cb")
const INK=Color("0b131f")
const BRONZE=Color("996942")
static var portraits={}

static func portrait_for(speaker):
	if not AVATARS.has(speaker):return null
	if not portraits.has(speaker):
		# Keep the high-resolution source reusable, cache just the dialogue size.
		var source=load("res://assets/hero/avatar/"+AVATARS[speaker]+".png")
		var image=source.get_image()
		image.resize(320,320,Image.INTERPOLATE_LANCZOS)
		portraits[speaker]=ImageTexture.create_from_image(image)
	return portraits[speaker]

static func line(h,a,b,color=GOLD,w=1.1):
	h.draw_line(a,b,color,w,true)

static func flare(h,p,r,c):
	var points=PackedVector2Array()
	for i in 8:
		var v=Vector2.from_angle(i*PI/4)
		points.append(p+v*(r if i%2==0 else r*0.24))
	h.draw_colored_polygon(points,c)

static func landscape(h,t):
	h.draw_texture_rect(LANDSCAPE,Rect2(0,0,1440,810),false)
	# Taper the shadows near the edges, keeping the painted sky unobstructed.
	for i in 50:
		var f=1.0-i/50.0
		h.draw_rect(Rect2(0,810-4*(i+1),1440,4),Color(0.012,0.018,0.04,0.69*f*f))
		h.draw_rect(Rect2(i*12,0,12,810),Color(0.012,0.027,0.065,0.27*f))
	for i in 85:
		var speed=0.03+float(i%8)*0.006
		var age=fposmod(t*speed+i*0.618,1)
		var alpha=sin(PI*age)*(0.67+0.27*cos(4*t+i*13))
		var p=Vector2(fposmod(133*i+130*age+22*sin(i+t*1.4),1440),830-(260+(i*153)%584)*age)
		var r=0.8+i%4*0.36
		h.draw_circle(p,3.1*r,Color(1,0.27,0.025,alpha*0.12))
		line(h,p,p+Vector2(-r,r*1.7),Color(1,0.56,0.16,alpha),r)
	var glimmer=pow(maxf(0,sin(t*1.47)),8)
	if glimmer>0.01:
		flare(h,Vector2(943,721),11+13*glimmer,Color(1,0.91,0.64,glimmer))
	for corner in [Vector2(22,22),Vector2(1418,22),Vector2(22,788),Vector2(1418,788)]:
		var dx=Vector2(1 if corner.x<720 else -1,0)
		var dy=Vector2(0,1 if corner.y<405 else -1)
		for v in [dx,dy]:
			line(h,corner,corner+v*63,Color(GOLD,0.65))
			line(h,corner+dx*5+dy*5,corner+dx*5+dy*5+v*26,Color(GOLD,0.47))
		flare(h,corner+(dx+dy)*11,5,GOLD)

static func type_at(h,s,p,size,color=IVORY):
	var f=h.title_font
	var dim=f.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,size)
	var start=(p+Vector2(-dim.x/2,(f.get_ascent(size)-f.get_descent(size))/2)).round()
	h.draw_string_outline(f,start+Vector2(0,2),s,HORIZONTAL_ALIGNMENT_LEFT,-1,size,4,Color("080d199c"))
	h.draw_string_outline(f,start,s,HORIZONTAL_ALIGNMENT_LEFT,-1,size,1,color)
	h.draw_string(f,start,s,HORIZONTAL_ALIGNMENT_LEFT,-1,size,color)

static func plaque(h,p,w,height,fill,edge):
	var x=w/2.0
	var y=height/2.0
	var points=PackedVector2Array([p+Vector2(-x,0),p+Vector2(-x+16,-y+8),p+Vector2(-x+16,-y),p+Vector2(x-16,-y),p+Vector2(x-16,-y+8),p+Vector2(x,0),p+Vector2(x-16,y-8),p+Vector2(x-16,y),p+Vector2(-x+16,y),p+Vector2(-x+16,y-8)])
	h.draw_colored_polygon(points,fill)
	points.append(points[0])
	h.draw_polyline(points,edge,1.4,true)

static func rule(h,p,inner,outer):
	for d in [-1,1]:
		line(h,p+Vector2(d*inner,0),p+Vector2(d*outer,0),Color(GOLD,0.75))
		h.diamond(p+Vector2(d*inner,0),3.7,GOLD)
		flare(h,p+Vector2(d*outer,0),4,GOLD)

static func title(h):
	var t=h.scene.intro_clock
	var cx=306.0
	var logo_rect=Rect2(54,83,504,202)
	h.draw_texture_rect(LOGO,Rect2(logo_rect.position+Vector2(1,5),logo_rect.size),false,Color(0.1,0.016,0.01,0.7))
	h.draw_texture_rect(LOGO,logo_rect,false)
	rule(h,Vector2(cx,309),131,216)
	type_at(h,"王  国  崛  起",Vector2(cx,309),32)
	for i in 3:
		var r=Rect2(cx-175,[407,494,565][i],350,[72,62,62][i])
		h.buttons[ITEMS[i]]=r
	h.buttons["sound"]=Rect2(cx-172,691,166,48)
	h.buttons["music"]=Rect2(cx+6,691,166,48)
	var focus=h.scene.title_index
	var p=Vector2(cx,443)
	var pulse=0.5+0.5*sin(t*2.6)
	plaque(h,p+Vector2(0,3),360,76,Color("160e15"),Color("39191c"))
	plaque(h,p,360,74,Color("521c23"),IVORY if focus==0 else BRONZE)
	plaque(h,p,348,64,Color("77171e") if focus==0 else Color("491621"),GOLD)
	for i in 30:
		var width=156+maxf(0,21-absf(i*2-30))*0.7
		var opacity=(0.21-i*0.006)*(1 if focus==0 else 0.4)
		h.draw_rect(Rect2(cx-width,p.y-30+i*2,width*2,2),Color(1,0.55,0.15,opacity))
	for d in [-1,1]:
		var base=p+Vector2(0,26*d)
		line(h,base-Vector2(151,0),base+Vector2(151,0),Color(GOLD,0.29),0.8)
		for x in [-1,1]:
			var point=base+Vector2(x*150,0)
			line(h,point,point-Vector2(x*10,d*10),GOLD)
			h.diamond(point-Vector2(x*10,d*10),2.5,GOLD)
	if focus==0:
		var shine=Vector2(cx+sin(t*0.64)*140,p.y-32)
		flare(h,shine,4+3*pulse,Color(IVORY,pulse*0.9))
	for d in [-1,1]:
		var jewel=p+Vector2(d*132,0)
		h.diamond(jewel,8,GOLD)
		h.diamond(jewel,6,Color("6b2020"))
		h.diamond(jewel,3,IVORY)
		line(h,jewel+Vector2(8*d,0),jewel+Vector2(30*d,0))
		if focus==0:
			line(h,p+Vector2(d*176,0),p+Vector2(d*206,0))
			flare(h,p+Vector2(d*(204+pulse*6),0),6+pulse*3,IVORY)
	type_at(h,"开 始 战 役",p,30,IVORY)
	for i in [1,2]:
		var y=525 if i==1 else 596
		var active=focus==i
		var center=Vector2(cx,y)
		if active:
			plaque(h,center,320,56,Color("212435d8"),Color(GOLD,0.72))
			rule(h,center,94,128)
		type_at(h,"直 接 布 阵" if i==1 else "指 挥 手 册",center,25 if active else 23,IVORY if active else Color("e7d9c1"))
	rule(h,Vector2(cx,561),9,85)
	h.diamond(Vector2(cx,561),4,GOLD)
	var sound=h.scene.sound.enabled
	h.buttons["chapters"]=Rect2(cx-168,632,336,51)
	plaque(h,Vector2(cx,657),336,47,Color("151827eb"),IVORY if focus==5 else BRONZE)
	type_at(h,"战役篇章  ·  六章选关  C",Vector2(cx,656),20,GOLD if focus!=5 else IVORY)
	var tint=IVORY if focus==3 else Color("d6bd92")
	var icon=Vector2(cx-145,715)
	h.draw_colored_polygon(PackedVector2Array([icon+Vector2(-10,-4),icon+Vector2(-5,-4),icon+Vector2(2,-10),icon+Vector2(2,10),icon+Vector2(-5,4),icon+Vector2(-10,4)]),tint)
	if sound:
		for r in [9,14]:h.draw_arc(icon,r,-0.7,0.7,14,tint,1.8,true)
	else:
		line(h,icon+Vector2(7,-4),icon+Vector2(15,4),tint,2)
		line(h,icon+Vector2(7,4),icon+Vector2(15,-4),tint,2)
	h.txt("声音  "+("开" if sound else "关")+"  M",cx-75,715,16,tint)
	h.diamond(Vector2(cx,715),4,GOLD)
	var music=h.scene.sound.music_enabled
	h.txt("配乐  "+("开" if music else "关")+"  B",cx+88,715,16,IVORY if focus==4 else Color("d6bd92"))
	if focus in [3,4]:
		var pos=h.buttons[ITEMS[focus]].get_center()
		line(h,pos+Vector2(-56,19),pos+Vector2(56,19),GOLD)

static func speaker_portrait(h,portrait):
	var rect=Rect2(88,499,226,226)
	h.draw_rect(rect.grow(10),Color("080e1af0"))
	h.draw_rect(rect.grow(8),BRONZE,false,2)
	h.draw_texture_rect(portrait,rect,false)
	h.draw_rect(rect.grow(1),GOLD,false,2)
	for x in [-1,1]:
		for y in [-1,1]:
			var corner=rect.get_center()+Vector2(x,y)*121
			line(h,corner,corner-Vector2(x*42,0),GOLD,2)
			line(h,corner,corner-Vector2(0,y*42),GOLD,2)
			h.diamond(corner,7,INK)
			h.diamond(corner,5,GOLD)
			h.diamond(corner,2,IVORY)

static func skip_button(h):
	var p=SKIP_RECT.get_center()
	var hover=SKIP_RECT.has_point(h.scene.pointer)
	h.buttons["skip"]=SKIP_RECT
	plaque(h,p,262,62,INK,IVORY if hover else GOLD)
	plaque(h,p,252,52,Color("9a3025") if hover else Color("671f24"),BRONZE)
	type_at(h,"跳过全部对话",p-Vector2(17,0),21,IVORY)
	for dx in [72,82]:
		var tip=p+Vector2(dx,0)
		line(h,tip-Vector2(7,7),tip,GOLD,2.5)
		line(h,tip,tip+Vector2(-7,7),GOLD,2.5)

static func painting(h,i,r):
	var size=PAINTINGS.get_size()/Vector2(2,3)
	var src=Rect2(Vector2(i%2,i/2)*size,size).grow(-3)
	h.draw_texture_rect_region(PAINTINGS,r,src)

static func chapters(h):
	var s=h.scene
	var i=s.selected_chapter-1
	h.draw_rect(Rect2(0,0,1440,810),Color("050c19cf"))
	h.folio(Rect2(78,58,1284,694))
	type_at(h,"火 焰 之 诗    ·    战 役 篇 章",Vector2(720,115),34)
	rule(h,Vector2(720,116),291,456)
	for j in 6:
		var n=j+1
		var r=Rect2(130,181+j*77,397,61)
		h.button("chapter_"+str(n),r,"",17,j==i)
		h.txt("0"+str(n),167,r.get_center().y,19,GOLD)
		h.txt(Book.TITLES[j],205,r.get_center().y,19,IVORY,1)
		h.txt("已胜" if n in s.cleared else Book.KINDS[j],493,r.get_center().y,16,Color("a8edc1") if n in s.cleared else GOLD,-1)
	var panel=Rect2(565,180,739,253)
	h.draw_rect(panel.grow(3),BRONZE)
	painting(h,i,panel)
	type_at(h,Book.PLACES[i]+"   ·   "+Book.KINDS[i]+"   ·   "+str(Book.LIMITS[i]/60)+" 分钟",Vector2(932,466),24,GOLD)
	h.txt(Book.ORDERS[i],932,516,20,IVORY)
	h.txt(Book.TIPS[i],932,557,16,Color("c1d2e0"))
	h.txt(["让娜  ·  兰斯洛  ·  艾拉  ·  骑兵队","让娜  ·  兰斯洛与艾拉途中归队","让娜  ·  兰斯洛  ·  皮埃尔","让娜  ·  兰斯洛  ·  玛格丽特","让娜  ·  兰斯洛  ·  艾拉  ·  吉尔","让娜  ·  兰斯洛  ·  艾拉  ·  贝特朗"][i],932,606,18,GOLD)
	h.button("title",Rect2(131,658,197,55),"返回   Esc",17)
	h.txt("1 – 6  选章",418,683,16,GOLD)
	h.button("deploy",Rect2(577,651,330,62),"直接布阵   F",19)
	h.button("read",Rect2(942,651,349,62),"阅读剧情   Enter",20,true)

static func story(h):
	var s=h.scene
	var line_data=s.lines[s.dialogue]
	h.draw_rect(Rect2(0,0,1440,810),INK)
	painting(h,s.chapter-1,Rect2(0,0,1440,504))
	for j in 52:
		h.draw_rect(Rect2(0,j*3,1440,3),Color(INK,0.8*(1-j/52.0)))
		h.draw_rect(Rect2(0,348+j*3,1440,3),Color(INK,smoothstep(0,51,j)))
	var label={"open":"战前","return":"归队","close":"战后"}[s.section]
	type_at(h,"第 "+str(s.chapter)+" 章   ·   "+Book.TITLES[s.chapter-1]+"   /   "+label,Vector2(271,69),25)
	rule(h,Vector2(271,102),10,176)
	h.diamond(Vector2(193,111),5,GOLD)
	skip_button(h)
	for i in 58:
		h.draw_rect(Rect2(0,462+i*6,1440,6),Color(0.014,0.028,0.071,smoothstep(0,23,i)*0.94))
	var portrait=portrait_for(line_data[0])
	var left=364 if portrait else 125
	if portrait:speaker_portrait(h,portrait)
	var name_pos=Vector2(left+94,566)
	line(h,Vector2(left-42,566),Vector2(1367,566),Color(GOLD,0.72))
	for x in [left-42,1367]:flare(h,Vector2(x,566),8,GOLD)
	plaque(h,name_pos,212,52,Color("531a20"),GOLD)
	type_at(h,line_data[0],name_pos,24)
	var text=line_data[1].left(int(s.spoken))
	var split=37 if portrait else 42
	if line_data[1].length()>split:
		for i in range(split-1,18,-1):
			if line_data[1][i] in "，。！？；":
				split=i+1
				break
	h.txt(text.left(split),left,633,26,IVORY,1)
	h.txt(text.substr(split),left,680,26,IVORY,1)
	for i in s.lines.size():
		var dot=Vector2(left+7+i*24,745)
		h.diamond(dot,7 if i==s.dialogue else 4,GOLD if i<=s.dialogue else Color("536072"))
		if i==s.dialogue:h.diamond(dot,4,INK)
	var finish={"open":"进入布阵","return":"返回战场","close":"下一章" if s.chapter<6 else "战役篇章"}[s.section]
	var labels=["上一句","自动  "+("开" if s.auto_read else "关"),finish+"   ›" if s.dialogue==s.lines.size()-1 else "下一句   ›"]
	for i in 3:
		var p=Vector2([910,1058,1232][i],745)
		var key=["backline","autoline","nextline"][i]
		var width=185 if i==2 else 135
		h.buttons[key]=Rect2(p-Vector2(width/2.0,23),Vector2(width,46))
		var hover=h.buttons[key].has_point(s.pointer)
		if i==2 or hover:plaque(h,p,width,44,Color("752820") if i==2 else INK,IVORY if hover else GOLD)
		type_at(h,labels[i],p,19,IVORY if i==2 or hover else GOLD)
