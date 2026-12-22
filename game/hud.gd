extends Node2D
const Story=preload("res://game/prologue.gd")
const HeroSprites=preload("res://game/hero_sprites.gd")
const Game=preload("res://game/siege.gd")
const GOLD=Color("ffda87")
const WHITE=Color("fff3da")
const DIM=Color("a9b9cc")
const BASE=Color("111e2f")
const EDGE=Color("486078")
const INK=Color("0b1423")
const BLUE=Color("62ceff")
const RED=Color("ff8775")
var scene
var font=SystemFont.new()
var title_font=SystemFont.new()
var buttons={}
var styles={}
var hint=""
var sim

func _ready():
	title_font.font_names=PackedStringArray(["SimSun","Noto Serif CJK SC","STSong","Microsoft YaHei"])
	title_font.font_weight=600
	title_font.antialiasing=TextServer.FONT_ANTIALIASING_GRAY
	font.font_names=PackedStringArray(["Microsoft YaHei UI","Microsoft YaHei","Noto Sans CJK SC","SimHei","Arial"])
	font.font_weight=600
	font.antialiasing=TextServer.FONT_ANTIALIASING_GRAY
	font.subpixel_positioning=TextServer.SUBPIXEL_POSITIONING_DISABLED

func label_at(canvas,s,p,sz=16,c=WHITE,outline=false,align=0):
	var dim=font.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,sz)
	var start=(p+Vector2(-dim.x*(1-align)*0.5,(font.get_ascent(sz)-font.get_descent(sz))*0.5)).round()
	if outline:canvas.draw_string_outline(font,start,s,HORIZONTAL_ALIGNMENT_LEFT,-1,sz,5,Color("172433"))
	canvas.draw_string(font,start,s,HORIZONTAL_ALIGNMENT_LEFT,-1,sz,c)

func txt(s,x,y,sz=16,c=WHITE,align=0):
	label_at(self,s,Vector2(x,y),sz,c,false,align)

func box(r,fill=BASE,edge=EDGE,radius=8,border=1):
	var id=[fill,edge,radius,border]
	if not styles.has(id):
		var style=StyleBoxFlat.new()
		style.bg_color=fill
		style.border_color=edge
		style.set_border_width_all(border)
		style.set_corner_radius_all(radius)
		styles[id]=style
	draw_style_box(styles[id],r)

const SKILL_ART=preload("res://assets/battle/skills.png")
const COMPANIONS=preload("res://assets/campaign/companions.png")
const Book=preload("res://game/chronicle.gd")
const ENAMEL=preload("res://assets/battle/enamel.png")
const BRASS=Color("ac8248")
const SHINE=Color("ffe3a4")
const SHADE=Color("060d19")
var faces={}

func face(i):
	var name=sim.group_name(i)
	if not faces.has(name):
		var image=Story.portrait_for(name).get_image()
		image.resize(96,96,Image.INTERPOLATE_LANCZOS)
		image.generate_mipmaps()
		faces[name]=ImageTexture.create_from_image(image)
	return faces[name]

func illuminated(text,p,size,col=SHINE):
	var dim=title_font.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,size)
	var origin=(p+Vector2(-dim.x/2,(title_font.get_ascent(size)-title_font.get_descent(size))/2)).round()
	draw_string_outline(title_font,origin+Vector2(0,1),text,HORIZONTAL_ALIGNMENT_LEFT,-1,size,3,Color("090b16"))
	draw_string(title_font,origin,text,HORIZONTAL_ALIGNMENT_LEFT,-1,size,col)

func rail(a,b):
	draw_line(a,b,Color("291911"),5)
	draw_line(a,b,BRASS,3)
	draw_line(a-Vector2(0,1),b-Vector2(0,1),SHINE,1)

func leather(r):
	draw_texture_rect_region(ENAMEL,r,Rect2(198,80,1135,215),Color("cce5ff"))
	draw_rect(Rect2(r.position,Vector2(r.size.x,6)),Color("05091073"))
	draw_rect(Rect2(r.end-Vector2(r.size.x,6),Vector2(r.size.x,6)),Color("05091073"))

# Keep the ornaments at their original aspect ratio; stretch just the damask.
func plaque(r,tone=0,lit=false):
	var y=[53,375,696][tone]
	var end=minf(r.size.x*0.17,r.size.y*0.68)
	var mod=Color(1.34,1.28,1.2) if lit else Color.WHITE
	draw_rect(Rect2(r.position+Vector2(1,3),r.size),Color("060912a0"))
	draw_texture_rect_region(ENAMEL,Rect2(r.position,Vector2(end,r.size.y)),Rect2(13,y,182,272),mod)
	draw_texture_rect_region(ENAMEL,Rect2(r.position.x+end,r.position.y,r.size.x-2*end,r.size.y),Rect2(195,y,1146,272),mod)
	draw_texture_rect_region(ENAMEL,Rect2(r.end.x-end,r.position.y,end,r.size.y),Rect2(1341,y,182,272),mod)

func bevel(r,fill,trim=BRASS,cut=5):
	var a=r.position
	var b=r.end
	var h=Vector2(cut,0)
	var v=Vector2(0,cut)
	var x=Vector2(b.x,a.y)
	var y=Vector2(a.x,b.y)
	var shape=PackedVector2Array([a+h,x-h,x+v,b-v,b-h,y+h,y-v,a+v])
	draw_colored_polygon(shape,fill)
	shape.append(a+h)
	draw_polyline(shape,Color("070c19"),4,true)
	draw_polyline(shape,trim,1.45,true)
	draw_line(a+h+Vector2.DOWN,x-h+Vector2.DOWN,Color("ffefbb55"),1,true)
	draw_line(y+h-Vector2.DOWN*2,b-h-Vector2.DOWN*2,Color("05071172"),2)

func button(id,r,title,sz=17,accent=false):
	buttons[id]=r
	var hover=r.has_point(scene.pointer)
	if id in ["start","again","title","close","supply","hero3","hire0","hire1","hire2"]:
		plaque(r,1 if id in ["start","again"] else (2 if accent or hover else 0),hover)
	else:
		var color=Color("285988") if accent else Color("172b42")
		bevel(r,color.lightened(0.17) if hover else color,SHINE if accent or hover else Color("887758"))
		draw_rect(Rect2(r.position+Vector2(5,3),Vector2(r.size.x-10,r.size.y*0.42)),Color("bddbff0d"))
		if accent:
			draw_line(Vector2(r.position.x+6,r.end.y-3),r.end-Vector2(6,3),GOLD,2)
	if title!="":txt(title,r.get_center().x,r.get_center().y,sz,SHINE if accent or hover else WHITE)
	return hover

func at(p):
	for id in buttons:
		if buttons[id].has_point(p):return id
	return ""

func world_bar(canvas,p,w,ratio,c):
	canvas.draw_rect(Rect2(p.round(),Vector2(w,7)),Color("172433"))
	canvas.draw_rect(Rect2(p.round()+Vector2(2,2),Vector2((w-4)*clampf(ratio,0,1),3)),c)

func bar(x,y,w,h,f,c):
	draw_rect(Rect2(x-1,y-1,w+2,h+2),Color("796344"))
	draw_rect(Rect2(x,y,w,h),Color("09111c"))
	if f<=0:return
	var length=(w-2)*clampf(f,0,1)
	draw_rect(Rect2(x+1,y+1,length,h-2),c.darkened(0.28))
	draw_rect(Rect2(x+1,y+1,length,(h-2)*0.62),c)
	draw_rect(Rect2(x+1,y+1,length,1),c.lightened(0.57))

func diamond(p,r,c):
	draw_colored_polygon(PackedVector2Array([p+Vector2(0,-r),p+Vector2(r,0),p+Vector2(0,r),p+Vector2(-r,0)]),c)

func gauge(x,title,value,limit,col):
	txt(title,x,23,17,col.lightened(0.24),1)
	txt("%d  /  %d"%[ceili(value),int(limit)],x+276,23,15,WHITE,-1)
	bar(x,41,276,13,value/float(limit),col)
	for tick in range(1,10):draw_line(Vector2(x+tick*27.6,42),Vector2(x+tick*27.6,53),Color("11152f69"),1.6)

func top():
	leather(Rect2(0,0,1440,72))
	rail(Vector2(0,71),Vector2(1440,71))
	# The sword banner and plate ends share the same engraved fleur-de-lis.
	var flag=PackedVector2Array([Vector2(18,0),Vector2(81,0),Vector2(81,62),Vector2(49,82),Vector2(18,62),Vector2(18,0)])
	draw_colored_polygon(flag,Color("720f1c"))
	draw_polyline(flag,BRASS,3,true)
	draw_texture_rect_region(ENAMEL,Rect2(19,-9,61,77),Rect2(14,376,170,271))
	diamond(Vector2(49,73),4,GOLD)
	illuminated("火焰之诗",Vector2(156,25),26)
	var m=sim.mission
	txt("0%d  ·  "%m.chapter+m.title(),157,53,15,Color("ddc99d"))
	if m.defense:
		gauge(305,"村口哨所" if m.chapter==2 else "渡口防线",sim.bases[0].hp,sim.bases[0].cap,BLUE)
		gauge(840,"已抵达波次",m.wave,m.TIMES[m.chapter-1].size(),GOLD)
	elif m.raid:
		if m.chapter==3:gauge(305,"焚毁军需",sim.towers[1].filter(func(u):return u.hp<=0).size(),2,GOLD)
		else:gauge(305,"指挥官",sim.commander.hp,sim.commander.cap,RED)
		gauge(840,"全营警报" if m.alerted else "敌军警戒",m.alarm,100,RED if m.alarm>55 else GOLD)
	elif m.chapter==5:
		gauge(305,"井水补给",m.wells.filter(func(v):return v>=4).size(),2,BLUE)
		gauge(840,"击败劫掠者",15-m.survivors,15,RED)
	for side in (2 if m.chapter==1 else 0):
		var u=sim.bases[side]
		var x=324 if side==0 else 826
		var col=Color("ff6959") if side else Color("54c7ff")
		var castle=Vector2(x+312 if side else x-44,32)
		scene.field.sprite(self,"Buildings/"+("Red" if side else "Blue")+" Buildings/Castle",castle,0.22)
		gauge(x,"红方主堡" if side else "蓝方主堡",u.hp,u.cap,col)
		for j in 2:
			var p=Vector2(x+93+j*18,23)
			diamond(p,7,BRASS)
			diamond(p,5,col if sim.towers[side][j].hp>0 else INK)
	plaque(Rect2(633,-3,174,78))
	var left=maxi(0,ceili(m.limit-sim.elapsed))
	txt("%02d:%02d"%[left/60,left%60],720,27,30,SHINE if left>30 else RED)
	txt("战术暂停" if scene.paused else ("交 战 中" if sim.started else "布 阵 中"),720,55,14,DIM)
	if button("pause",Rect2(1166,15,62,39),"继续" if scene.paused else "暂停",16,scene.paused>0):hint="空格  ·  暂停不限次数，每次最多 15 秒，可布置路线"
	button("speed",Rect2(1235,15,47,39),str(scene.speed)+"×",16,scene.speed>1)
	for i in 2:
		var p=Vector2(1309+i*47,34)
		var enabled=scene.sound.music_enabled if i else scene.sound.enabled
		var col=SHINE if enabled else DIM
		if button("music" if i else "sound",Rect2(p-Vector2(20,19),Vector2(40,39)),""):
			hint="B  ·  单独开关配乐" if i else "M  ·  全部声音开关"
		if i==0:
			draw_set_transform(p)
			draw_colored_polygon(PackedVector2Array([Vector2(-11,-4),Vector2(-7,-4),Vector2(-1,-10),Vector2(-1,10),Vector2(-7,4),Vector2(-11,4)]),col)
			for j in 2:draw_arc(Vector2(-3,0),8+j*5,-0.81,0.81,12,col,2,true)
			draw_set_transform(Vector2.ZERO)
		else:
			for j in 2:
				var v=p+Vector2(-6+j*12,6-j*3)
				draw_line(v,v-Vector2(0,13),col,2.3,true)
				draw_circle(v-Vector2(3,0),4,col,true,-1,true)
			draw_line(p+Vector2(-7,-7),p+Vector2(7,-10),col,3,true)
		if not enabled:draw_line(p-Vector2(11,-11),p+Vector2(11,-11),RED,2.7,true)
	button("help",Rect2(1383,15,40,39),"?",21)

func map_point(p):
	return scene.MINI.position+p/Game.WORLD*scene.MINI.size

func tactical():
	var map=scene.MINI
	bevel(map.grow(7),INK,BRASS)
	draw_rect(map,Color("476149"))
	for i in 48:
		var p=map.position+Vector2(4+(i*73)%192,4+(i*53)%88)
		draw_circle(p,2+i%3,Color("112c304a"))
	if sim.mission.river:
		var bank=map_point(Vector2(sim.west(),0))
		draw_rect(Rect2(bank,Vector2(map_point(Vector2(sim.east(),0)).x-bank.x,96)),Color("338497"))
		draw_rect(Rect2(map.position+Vector2(95,0),Vector2(9,96)),Color("226588"))
	if scene.chapter==5:draw_rect(map,Color("9c7348"))
	if scene.chapter==6:
		for pos in sim.mission.WOODS:draw_circle(map_point(pos),11,Color("244331"))
	for zone in sim.mission.Land.ROUGH[scene.chapter-1]:
		draw_circle(map_point(Vector2(zone.x,zone.y)),zone.w/12,Color("211d1f77"))
	for path in sim.mission.trails:
		var points=PackedVector2Array()
		for point in path:points.append(map_point(point))
		draw_polyline(points,Color("e1c797b2"),2,true)
	if scene.chapter==5:
		for pos in sim.mission.WELLS:draw_circle(map_point(pos),7,Color("6ddddd"))
	if sim.mission.river:
		for y in Game.LANES:
			var at_y=map_point(Vector2(0,y)).y
			var a=map.position
			if scene.chapter==1:
				draw_polyline(PackedVector2Array([a+Vector2(14,48),a+Vector2(29,48),Vector2(a.x+40,at_y),Vector2(a.x+160,at_y),a+Vector2(171,48),a+Vector2(186,48)]),Color("c7b9889f"),2,true)
			draw_line(map_point(Vector2(sim.west(),y)),map_point(Vector2(sim.east(),y)),Color("e1bb87") if y!=576 else Color("76cac0"),5)
	if scene.chapter==1:diamond(map_point(Game.CAMP),5,GOLD)
	for u in sim.units:
		if u.hp<=0:continue
		var p=map_point(u.pos)
		var color=BLUE if u.team==0 else RED
		if u.team==1 and scene.chapter==5 and sim.mission.survivors<=5:draw_arc(p,5,0,TAU,18,GOLD,1.5)
		if u.building:
			var w=5 if u.kind==5 else 3
			draw_rect(Rect2(p-Vector2.ONE*w,Vector2.ONE*w*2).grow(1),SHADE)
			draw_rect(Rect2(p-Vector2.ONE*w,Vector2.ONE*w*2),color)
		elif u.hero:
			diamond(p,5,INK)
			diamond(p,3.8,WHITE if u.team==0 else RED)
		else:draw_circle(p,2.2,color)
	var half=Vector2(720,291)/scene.zoom
	var a=map_point(scene.view-half)
	draw_rect(Rect2(a,map_point(scene.view+half)-a),Color("ffffeb"),false,1.5)
	for v in [map.position,map.end,Vector2(map.position.x,map.end.y),Vector2(map.end.x,map.position.y)]:
		diamond(v,4,BRASS)
		diamond(v,2,SHINE)
	if button("overview",Rect2(1207,206,102,32),"全景  Home",14):hint="滚轮缩放，左键拖动或方向键移动视野"
	if button("focus",Rect2(1315,206,102,32),"跟随  G" if not scene.following else "跟随中  G",14):hint="双击头像或按 G 跟随，拖动地图解锁"
	if map.has_point(scene.pointer):hint="左键移动视野，右键添加路点，Ctrl + 右键改道"
	var g=scene.group
	bevel(Rect2(16,583,486 if scene.chapter==1 else 340,58),Color("0e182bf5"),BRASS,8)
	for i in 3:
		var active=sim.forms[g]==i
		if scene.all_selected:active=sim.forms.all(func(style):return style==i)
		var x=24+i*110
		if button("form"+str(i),Rect2(x,591,102,39),"",16,active):
			hint=Game.FORM_NAMES[i]+"   ·   "+Game.FORM_INFO[i]
		var color=SHINE if active else WHITE
		txt(["Z","X","C"][i]+" "+Game.FORM_NAMES[i],x+67,610,15,color)
		for n in 4:
			var off=sim.formation_offset(i,n)
			var p=Vector2(x+14+off.x*0.22,610+off.y*0.11)
			draw_circle(p,2.4,color)
	if scene.chapter==1 and button("hero3",Rect2(356,591,137,39),"4   骑兵  ×%d"%sim.group_units(3,0).size(),16,g==3 or scene.all_selected):
		hint="骑兵移动速度为步兵的两倍，直线跑满 144 像素冲锋穿阵"
	if scene.aiming<0 and scene.menu=="":
		var status=sim.group_name(g)+"   ·   "+Game.FORM_NAMES[sim.forms[g]]
		if scene.all_selected:status="全军  ·  "+(Game.FORM_NAMES[sim.forms[0]] if sim.forms.all(func(n):return n==sim.forms[0]) else "混合阵型")
		elif scene.individual!=null:status=sim.group_name(g)+"  ·  "+("单骑" if g>=sim.heroes.size() else "单兵")
		plaque(Rect2(17,92,205,39))
		txt(status,119,111,16,Game.ROUTE_COLORS[g] if not scene.all_selected else GOLD)
	if button("stop",Rect2(17,140,106,37),"停止所选  S",14):
		hint="取消选中部队的行军路线，原地警戒"
	if button("stop_all",Rect2(130,140,92,37),"全军停止",15):
		hint="取消所有我方英雄、士兵和骑兵的行军命令"

func riders_panel():
	var riders=scene.selected() if scene.individual!=null else sim.group_units(3,0)
	var progress=0.0
	for u in riders:progress=maxf(progress,u.run_length/Game.CHARGE_DISTANCE)
	txt("骑兵队   /   %d 骑"%riders.size(),548,678,18,GOLD,1)
	txt("冲锋中" if progress>=1 else ("加速中" if progress>0 else "待命"),917,678,16,GOLD,-1)
	bar(548,703,368,10,minf(1,progress),GOLD)
	txt("右键点敌阵后方，直跑 144 像素开始冲锋",548,737,16,WHITE,1)
	txt("穿阵时对步兵伤害 ×2，停下近战伤害 ×0.5",548,766,16,DIM,1)

func hero_card(i):
	var h=sim.heroes[i]
	var compact=sim.heroes.size()==4
	var width=115 if compact else 157
	var x=17+i*(width+9)
	var rect=Rect2(x,695,width,100)
	var current=scene.all_selected or i==scene.group
	var over=rect.has_point(scene.pointer)
	buttons["hero"+str(i)]=rect
	var tint=Game.ROUTE_COLORS[i]
	var rim=SHINE if current else (WHITE if over else Color("786955"))
	bevel(rect,Color("223d56") if current else Color("101c30"),rim,8)
	draw_texture_rect_region(ENAMEL,rect.grow(-4),Rect2(210,82 if i!=0 else 407,530,209),Color(1,1,1,0.32 if current else 0.15))
	var face_box=Rect2(x+6,707,50,54) if compact else Rect2(x+6,701,70,70)
	draw_rect(face_box.grow(2),SHADE)
	draw_texture_rect(face(i),face_box,false,Color.WHITE if h.hp>0 else Color("63586a"))
	draw_rect(face_box,rim,false,1)
	bevel(Rect2(x+2,697,22,23),INK,rim,3)
	txt(str(i+1),x+13,708,14,GOLD)
	txt(sim.group_name(i),x+(59 if compact else 84),714,14 if compact else 18,tint if h.hp>0 else DIM,1)
	txt("士兵 %d"%sim.group_units(i,2).size() if h.hp>0 else ("待归队" if h.job=="away" else "已退阵"),x+(60 if compact else 84),739,14,DIM,1)
	txt("%d%%"%ceili(h.hp*100/h.cap),x+(60 if compact else 84),761,14,Color("a8efcb"),1)
	bar(x+9,776,width-18,7,h.hp/h.cap,Color("60cf96"))
	bar(x+9,786,width-18,4,h.fury/100,Color("c88bff"))
	if current:
		draw_line(Vector2(x+12,695),Vector2(x+width-12,695),SHINE,2.5)
		diamond(Vector2(x+width/2,695),6,BRASS)
		diamond(Vector2(x+width/2,695),4,SHINE)
	if over:hint="点击选中整队，右键连续点地追加路点，按住右键画新路线"

func skill_button(g,k):
	var hero=sim.heroes[g]
	var p=Vector2(594+k*131,733)
	var r=Rect2(p-Vector2(54,43),Vector2(108,111))
	buttons["skill"+str(k)]=r
	var hover=r.has_point(scene.pointer)
	var active=scene.aiming==k
	var ready=sim.can_cast(g,k)
	var art=Rect2(p-Vector2(38,38),Vector2(76,76))
	var trim=SHINE if ready or hover else Color("937a55")
	var fire=Color("ffb44b") if g==0 else (Color("84d2ff") if g==1 else Color("8aface"))
	if active or hover or (ready and k==2):
		for j in range(4,11):
			draw_rect(art.grow(j),Color(fire,(11-j)*0.032),false,2,true)
	draw_rect(art.grow(5),SHADE)
	draw_rect(art.grow(3),trim,false,2)
	draw_rect(art.grow(1),Color("523216"),false,1)
	var role=sim.role(g)
	var sheet=SKILL_ART if role<3 else COMPANIONS
	var tile=Vector2.ONE*(sheet.get_width()/3)
	var src=Rect2(Vector2(k,role if role<3 else role-3)*tile,tile).grow(-3)
	draw_texture_rect_region(sheet,art,src,Color(1.16,1.16,1.16) if active or hover else Color.WHITE)
	if not ready:
		var f=hero.cd[k]/Game.COOLDOWNS[role][k] if k!=2 else 1-hero.fury/100
		if not sim.alive(hero) or hero.casting>0:f=1
		var shade=PackedVector2Array([p])
		var count=ceili(64*clampf(f,0,1))
		if count>0:
			for j in count+1:
				var v=Vector2.from_angle(-PI/2+j*TAU/64)
				shade.append(p+v*38/maxf(absf(v.x),absf(v.y)))
			draw_colored_polygon(shade,Color("030810bb"))
		if hero.cd[k]>0:label_at(self,str(ceili(hero.cd[k])),p,29,WHITE,true)
		elif k==2 and hero.hp>0:
			box(Rect2(p+Vector2(-29,13),Vector2(58,22)),Color("0b1020db"),Color("bea16c"),3)
			txt("%d%%"%int(hero.fury),p.x,p.y+24,14,Color("f2d4ff"))
	if ready and k==2:
		for i in 4:
			var at=fposmod(scene.intro_clock*0.56+i*0.25,1.0)*TAU
			var v=Vector2.from_angle(at)
			Story.flare(self,p+v*41/maxf(absf(v.x),absf(v.y)),6,WHITE)
	for v in [Vector2(1,-1),Vector2(-1,1),Vector2(1,1)]:
		var corner=p+v*40
		draw_line(corner,corner-Vector2(v.x*10,0),trim,3,true)
		draw_line(corner,corner-Vector2(0,v.y*10),trim,3,true)
		diamond(corner,4,SHINE)
	bevel(Rect2(p-Vector2(48,44),Vector2(27,26)),INK,trim,4)
	txt(["Q","W","E"][k],p.x-34,p.y-31,16,GOLD)
	txt(Game.SKILLS[role][k],p.x,790,16,SHINE if active or ready or hover else DIM)
	if hover or active:hint=Game.DESC[role][k]+"   ·   "+("怒气 100" if k==2 else "冷却 %d 秒"%Game.COOLDOWNS[role][k])

func bottom():
	leather(Rect2(0,654,1440,156))
	rail(Vector2(0,654),Vector2(1440,654))
	for x in [521,930]:
		draw_line(Vector2(x,665),Vector2(x,798),BRASS,1.5,true)
		for y in [668,731,795]:
			diamond(Vector2(x,y),5,BRASS)
			diamond(Vector2(x,y),2,SHINE)
	txt("英雄编队",20,675,17,GOLD,1)
	txt("1 / 2 / 3 / 4  切换队伍" if sim.heroes.size()==4 else "1 / 2 / 3  切换队伍",503,675,14,DIM,-1)
	for i in sim.heroes.size():hero_card(i)
	var g=scene.group
	if g>=sim.heroes.size():riders_panel()
	else:
		txt(sim.group_name(g)+"  ·  "+Game.JOBS[sim.role(g)],548,674,17,SHINE,1)
		txt("怒气  %d / 100"%int(sim.heroes[g].fury),905,674,15,Color("e3c0ff"),-1)
		for k in 3:skill_button(g,k)
	txt("战场指令",964,678,17,GOLD,1)
	txt("增援点  %d"%sim.points,1417,678,16,GOLD,-1)
	if button("all",Rect2(963,702,125,40),"A  "+("已选全军" if scene.all_selected else "选择全军"),15,scene.all_selected):hint="全军统一行动，再按 A 切回当前队伍"
	var mode_label="单个单位" if scene.individual!=null else ["整队","仅英雄","仅士兵"][scene.mode]
	if button("mode",Rect2(1098,702,129,40),"Tab  "+mode_label,15):hint="点击切换控制对象  ·  整队 / 仅英雄 / 仅士兵"
	if button("supply",Rect2(963,753,264,38),("R   增援 2 骑   −3" if g>=sim.heroes.size() else "R   请求增援   −2") if sim.reinforce_cd<=0 else "增援冷却   %d 秒"%ceili(sim.reinforce_cd),16):hint="消耗 3 点补充 2 骑" if g>=sim.heroes.size() else "消耗 2 点，增援 3 名士兵加入当前英雄的小队"
	if button("start",Rect2(1241,702,178,89),"",20,true):hint=Book.ORDERS[scene.chapter-1]
	txt(("全军回防" if sim.mission.defense else "全军进攻") if sim.started else "开始战斗",1330,733,23,SHINE)
	txt("F   /   ENTER",1330,769,14,WHITE)

func banner(s,y=617):
	var w=font.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,17).x+54
	w+=24
	var center=924 if y==617 else 720
	plaque(Rect2(center-w/2,y-19,w,38))
	txt(s,center,y,17,WHITE)

func folio(r):
	bevel(r,INK,BRASS,18)
	leather(r.grow(-7))
	draw_rect(r.grow(-12),Color("966638"),false,1.3)
	draw_rect(r.grow(-15),Color("c9945559"),false,1)
	for x in [-1,1]:
		for y in [-1,1]:
			var corner=r.get_center()+(r.size/2-Vector2(14,14))*Vector2(x,y)
			draw_line(corner,corner-Vector2(x*58,0),BRASS,3)
			draw_line(corner,corner-Vector2(0,y*58),BRASS,3)
			diamond(corner,11,BRASS)
			diamond(corner,8,SHADE)
			diamond(corner,5,SHINE)

func modal():
	buttons.clear()
	draw_rect(Rect2(0,0,1440,810),Color(0.02,0.05,0.10,0.72))
	if sim.outcome:
		folio(Rect2(431,197,578,415))
		var win=sim.outcome==1
		var unbroken=sim.heroes.all(func(u):return u.hp>0)
		var secondary=sim.elapsed<sim.mission.limit*0.7
		if sim.mission.raid:secondary=not sim.mission.alerted
		elif sim.mission.defense:secondary=sim.bases[0].hp>sim.bases[0].cap*0.5
		elif scene.chapter==5:secondary=sim.mission.wells.min()>=4
		var rank="S" if unbroken and secondary else ("A" if unbroken or secondary else "B")
		plaque(Rect2(523,220,394,82),2 if win else 1)
		illuminated("战役胜利" if win else "战役失败",Vector2(720,260),38)
		for x in [475,965]:
			draw_line(Vector2(x,352),Vector2(x,425),BRASS,1.5)
			diamond(Vector2(x,389),6,SHINE)
		txt(sim.reason+("   ·   评级 "+rank if win else ""),720,324,21)
		txt("战斗用时  %02d:%02d      击破敌军  %d"%[int(sim.elapsed/60),int(sim.elapsed)%60,sim.kills],720,390,21,BLUE)
		var ending=["堡门开了，磨坊妇还活着。","面包出炉了。","两把火，一串名字。","最后一船靠了岸。","盐道上的水，又肯给人喝了。","名册上，写着谁的名字？"][scene.chapter-1]
		txt(ending if win else Book.TIPS[scene.chapter-1],720,448,16 if win else 14,DIM)
		button("again",Rect2(466,505,163,60),"重新布阵",17,not win)
		if win:button("epilogue",Rect2(646,505,194,60),"战后剧情  ↵",18,true)
		else:button("chapters",Rect2(646,505,194,60),"选择篇章",17)
		button("title",Rect2(855,505,118,60),"主菜单",16)
	else:
		folio(Rect2(299,113,842,584))
		plaque(Rect2(495,140,450,65))
		illuminated(sim.mission.title()+"  ·  指挥手册",Vector2(720,172),24)
		var lines=[
			["目标","4 分钟内破一座红方箭塔，再攻主堡。保护己方主堡和英雄。"],
			["编队","左键点选单个单位，1 / 2 / 3 选队，Tab 切换，A 全选，F 开战或总攻。"],
			["骑兵","4 选骑兵，右键敌后。跑满 144 像素穿阵，克步兵，急转或停下重置。"],
			["阵型","Z 盾墙减伤，X 锋矢快攻，C 散阵防范围伤害。悬停阵型查看数值。"],
			["行军","右键单击自动寻路，连续点击追加路点。按住右键画新路线，沿途接战。"],
			["地图","左键拖动平移，滚轮缩放，G 跟随，Home 全景。Ctrl + 右键改道，S 停止。"],
			["补给","走中央浅滩可绕后。占营 4 秒后就地增援，持续占领每 18 秒补 2 点。"],
			["技能","Q / W 主动技，E 满怒大招。右键取消瞄准，R 召援，避开敌方红圈。"]]
		if scene.chapter>1:
			lines[0]=["目标",Book.ORDERS[scene.chapter-1]]
			lines[1]=["编队","数字键选择英雄，左键点选单个单位，Tab 切换，A 全选，F 开战。"]
			lines[2]=["战术",Book.TIPS[scene.chapter-1]]
			lines[5]=["地形",sim.mission.Land.HINTS[scene.chapter-1]]
			lines[6]=["调兵","空格暂停下令。再按 F 全军回防。" if sim.mission.defense else "空格暂停下令。战斗中再按 F 会替换已有路线，全军进攻。"]
		for i in lines.size():
			if i%2==0:draw_rect(Rect2(329,219+i*43,782,39),Color("88a6c813"))
			txt(lines[i][0],351,238+i*43,18,GOLD,1)
			txt(lines[i][1],432,238+i*43,17,WHITE,1)
		if scene.screen=="guide":button("title",Rect2(601,596,238,60),"返回主菜单   Esc",19,true)
		else:
			button("title",Rect2(385,596,197,60),"主菜单",19)
			button("again",Rect2(600,596,213,60),"重新布阵",19)
			button("close",Rect2(829,596,230,60),"返回战场   Esc",19,true)

func nameplates():
	# Anchor to world positions, lay out in viewport pixels at every zoom level.
	var occupied=[scene.MINI.grow(8),Rect2(1210,201,201,40),Rect2(15,91,212,89),Rect2(570,75,300,53),Rect2(15,582,491,64)]
	var tags=sim.heroes.duplicate()
	if sim.commander!=null:tags.append(sim.commander)
	tags.sort_custom(func(a,b):return a.pos.y>b.pos.y)
	for h in tags:
		if h.hp<=0:continue
		var anchor=scene.to_global(scene.render_pos(h))
		if not Rect2(0,74,1440,616).has_point(anchor):continue
		var ally=h.team==0
		var selected=ally and scene.is_selected(h)
		var title=sim.group_name(h.group) if ally else ("指挥官" if scene.chapter==6 else "敌将")
		var tint=Game.ROUTE_COLORS[h.group] if ally else RED
		var rim=SHINE if selected else tint.darkened(0.23)
		var height=HeroSprites.LABEL_HEIGHT
		for f in sim.fx:
			if f.kind=="spell" and f.spell in [4,7] and f.pos.distance_to(h.pos)<60:
				height+=107*smoothstep(0,0.22,1-f.t/f.life)*smoothstep(0,0.32,f.t/f.life)
		var pos=anchor-Vector2(0,scene.zoom*height+19)
		pos=pos.clamp(Vector2(46,94),Vector2(1394,632)).round()
		var at=pos
		for offset in [Vector2.ZERO,Vector2(0,-37),Vector2(-89,0),Vector2(89,0),Vector2(0,-74),Vector2(-89,-37),Vector2(89,-37),Vector2(-89,38),Vector2(89,38)]:
			var candidate=Rect2(pos+offset-Vector2(43,17),Vector2(86,34))
			if not Rect2(0,74,1440,580).encloses(candidate):continue
			if not occupied.any(func(r):return r.intersects(candidate)):
				at=pos+offset
				break
		occupied.append(Rect2(at-Vector2(43,17),Vector2(86,34)))
		if at!=pos:
			draw_line(at,anchor-Vector2(0,32*scene.zoom),Color("192137d0"),3,true)
			draw_line(at,anchor-Vector2(0,32*scene.zoom),rim,1,true)
		bevel(Rect2(at-Vector2(40,15),Vector2(80,30)),Color("0d192bec") if ally else Color("341623ed"),rim,5)
		txt(title,at.x,at.y-5,14,SHINE if selected else WHITE)
		bar(at.x-34,at.y+5,68,6,h.hp/h.cap,BLUE if ally else RED)
		if selected:
			diamond(at-Vector2(40,0),5,BRASS)
			diamond(at-Vector2(40,0),3,SHINE)
		if h.casting>0:draw_line(at+Vector2(-34,13),at+Vector2(34-85*maxf(0,h.casting-scene.render_time()),13),SHINE,2,true)

func _draw():
	sim=scene.sim
	buttons.clear()
	hint=""
	if scene.screen!="battle":
		texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR
		Story.landscape(self,scene.intro_clock)
		if scene.screen=="title":Story.title(self)
		elif scene.screen=="story":Story.story(self)
		elif scene.screen=="chapters":Story.chapters(self)
		else:modal()
		return
	texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	for j in 16:
		var tint=Color(0.036,0.052,0.113,0.22*pow(1-j/16.0,2))
		draw_rect(Rect2(0,72+j*3,1440,3),tint)
		draw_rect(Rect2(0,651-j*3,1440,3),tint)
	nameplates()
	top()
	bottom()
	tactical()
	if scene.menu=="help" or sim.outcome:
		modal()
		return
	var m=sim.mission
	var objective=m.objective(sim)
	if scene.paused>0:objective="战术暂停   %d 秒   ·   空格继续"%ceili(scene.paused)
	elif scene.aiming>=0:objective="选择目标   ·   右键取消"
	elif sim.note_time>0:objective=sim.notice
	elif scene.group<sim.heroes.size():
		var hero=sim.heroes[scene.group]
		if hero.hp>0 and hero.casting>0:objective=sim.group_name(scene.group)+"   ·   "+Game.SKILLS[sim.role(scene.group)][hero.chosen]
	banner(objective,106)
	if scene.menu=="supply" and scene.group<sim.heroes.size():
		bevel(Rect2(951,457,295,190),BASE,BRASS,9)
		leather(Rect2(957,463,283,178))
		txt("增援 "+sim.group_name(scene.group)+"   ·   每队 2 点",1098,483,17,GOLD)
		for k in 3:
			button("hire"+str(k),Rect2(966,506+k*44,265,36),["步兵 ×3    近战突击","枪兵 ×3    前线抗伤","弓兵 ×3    远程支援"][k],16)
	elif scene.drag.size()>1:banner("松开右键替换路线   ·   Esc 取消绘制")
	elif hint!="":banner(hint,550)
	elif not sim.started:banner("左键拖动地图   ·   右键点地或画路线   ·   F 开战   ·   H 帮助" if scene.chapter==1 else Book.TIPS[scene.chapter-1]+"  ·  F 开战")
	elif scene.aiming<0:banner(m.status(sim))
