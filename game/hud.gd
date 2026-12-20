extends Node2D
const Story=preload("res://game/prologue.gd")
const Jeanne=preload("res://game/jeanne.gd")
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

func button(id,r,title,sz=17,accent=false):
	buttons[id]=r
	var hover=r.has_point(scene.pointer)
	var fill=Color("f7bf5c") if accent else Color("243850")
	var edge=Color("ffdf94") if accent else EDGE
	box(Rect2(r.position+Vector2(0,3),r.size),Color("97572a") if accent else INK,INK)
	box(r,fill.lightened(0.12) if hover else fill,WHITE if hover else edge,8,2 if accent else 1)
	if title!="":txt(title,r.get_center().x,r.get_center().y,sz,Color("412716") if accent else WHITE)
	return hover

func at(p):
	for id in buttons:
		if buttons[id].has_point(p):return id
	return ""

func world_bar(canvas,p,w,ratio,c):
	canvas.draw_rect(Rect2(p.round(),Vector2(w,7)),Color("172433"))
	canvas.draw_rect(Rect2(p.round()+Vector2(2,2),Vector2((w-4)*clampf(ratio,0,1),3)),c)

func bar(x,y,w,h,f,c):
	box(Rect2(x,y,w,h),INK,INK,3)
	if f<=0:return
	draw_rect(Rect2(x+1,y+1,(w-2)*clampf(f,0,1),h-2),c)
	draw_rect(Rect2(x+1,y+1,(w-2)*clampf(f,0,1),2),Color(1,1,1,0.27))

func diamond(p,r,c):
	draw_colored_polygon(PackedVector2Array([p+Vector2(0,-r),p+Vector2(r,0),p+Vector2(0,r),p+Vector2(-r,0)]),c)

func top():
	draw_rect(Rect2(0,0,1440,78),Color(0,0,0,0.25))
	draw_rect(Rect2(0,0,1440,72),BASE)
	draw_line(Vector2(0,72),Vector2(1440,72),Color("c59854"),3)
	# Heraldic pennant.
	var pts=PackedVector2Array([Vector2(22,0),Vector2(78,0),Vector2(78,57),Vector2(50,75),Vector2(22,57)])
	draw_colored_polygon(pts,Color("913934"))
	draw_polyline(pts,GOLD,2,true)
	icon(0,1,Vector2(50,34),1.03)
	txt("火焰之诗",95,26,24,GOLD,1)
	txt("双桥攻城战",96,54,15,DIM,1)
	for side in 2:
		var u=sim.bases[side]
		var x=334+side*472
		var col=RED if side else BLUE
		txt("红方主堡" if side else "蓝方主堡",x,23,17,col,1)
		txt("%d / %d"%[ceili(u.hp),int(u.cap)],x+300,23,15,WHITE,-1)
		bar(x,42,300,13,u.hp/u.cap,col)
		for tick in range(1,10):draw_line(Vector2(x+tick*30,43),Vector2(x+tick*30,54),Color(0,0,0,0.22),2)
		var i=1128 if side else 312
		for j in 2:diamond(Vector2(i,26+j*20),7,col if sim.towers[side][j].hp>0 else EDGE)
	box(Rect2(654,4,132,64),INK,Color("876d49"),12)
	var left=maxi(0,ceili(240-sim.elapsed))
	txt("%02d:%02d"%[left/60,left%60],720,26,27,GOLD if left>30 else RED)
	txt("战斗中" if sim.started else "部署阶段",720,54,13,DIM)
	if button("pause",Rect2(1150,14,63,42),("继续" if scene.paused else "暂停"),16):hint="空格  ·  暂停不限次数，每次最多 15 秒，可布置路线"
	button("speed",Rect2(1219,14,44,42),str(scene.speed)+"×")
	if button("sound",Rect2(1269,14,44,42),"音" if scene.sound.enabled else "静",16):hint="M  ·  全部声音开关"
	if button("music",Rect2(1319,14,47,42),"乐" if scene.sound.music_enabled else "停乐",15):hint="B  ·  单独开关配乐，保留战斗音效"
	button("help",Rect2(1372,14,46,42),"?",22)

func icon(g,k,p,s=1.0):
	draw_set_transform(p,0,Vector2.ONE*s)
	var col=[Color("ff8440"),Color("65c5ff"),Color("68e8b1")][g]
	var bright=[Color("ffe49a"),Color("e2f5ff"),Color("e0ffeb")][g]
	if k==2:col=[Color("ff6542"),Color("e1a55d"),Color("80d5ff")][g]
	if g==0 and k!=1:
		for j in 3:
			var start=Vector2(13-j*8,-18)
			draw_line(start,start+Vector2(-14,20),col,4,true)
		draw_circle(Vector2(-6,6),11,col)
		draw_circle(Vector2(-6,6),6,bright)
		if k==2:
			draw_arc(Vector2.ZERO,21,0,TAU,30,GOLD,2,true)
			diamond(Vector2(14,12),6,GOLD)
	elif g==0:
		draw_colored_polygon(PackedVector2Array([Vector2(-10,15),Vector2(-16,5),Vector2(-13,-9),Vector2(-7,-2),Vector2(1,-21),Vector2(10,-4),Vector2(13,-10),Vector2(16,5),Vector2(8,15),Vector2.ZERO+Vector2(0,18)]),col)
		draw_colored_polygon(PackedVector2Array([Vector2(-7,12),Vector2(1,-5),Vector2(7,12),Vector2(1,18)]),bright)
	elif g==1 and k!=2:
		draw_colored_polygon(PackedVector2Array([Vector2(-15,-12),Vector2(0,-18),Vector2(15,-12),Vector2(11,8),Vector2(0,18),Vector2(-11,8)]),col)
		diamond(Vector2.ZERO,9,bright)
		if k==1:draw_arc(Vector2.ZERO,21,0,TAU,30,GOLD,2,true)
	elif g==1:
		for i in 7:
			var v=Vector2.from_angle(TAU*i/7)
			draw_line(v*10,v*20,col,4,true)
		diamond(Vector2.ZERO,10,GOLD)
	elif k==2:
		for i in 6:
			var v=Vector2.from_angle(TAU*i/6)
			draw_line(Vector2.ZERO,v*20,col,3,true)
			draw_circle(v*13,3,bright)
	else:
		draw_rect(Rect2(-5,-15,10,30),col)
		draw_rect(Rect2(-15,-5,30,10),col)
		if k==1:draw_arc(Vector2.ZERO,20,0,TAU,30,bright,2,true)
	draw_set_transform(Vector2.ZERO)

func map_point(p):
	return scene.MINI.position+p/Game.WORLD*scene.MINI.size

func tactical():
	var map=scene.MINI
	box(map.grow(6),INK,Color("d0af72"),6,2)
	draw_rect(map,Color("496343"))
	draw_rect(Rect2(map.position+Vector2(92,0),Vector2(16,96)),Color("489fa4"))
	for y in Game.LANES:
		var at_y=map_point(Vector2(0,y)).y
		draw_line(Vector2(map.position.x+14,at_y),Vector2(map.end.x-14,at_y),Color("b6a475"),2)
		draw_line(Vector2(map.position.x+91,at_y),Vector2(map.position.x+109,at_y),Color("ead3a6") if y!=576 else Color("75c8b9"),5)
	diamond(map_point(Game.CAMP),5,GOLD)
	for u in sim.units:
		if u.hp<=0:continue
		var p=map_point(u.pos)
		var color=BLUE if u.team==0 else RED
		if u.building:
			var w=5 if u.kind==5 else 3
			draw_rect(Rect2(p-Vector2.ONE*w,Vector2.ONE*w*2),color)
		elif u.hero:diamond(p,4,WHITE if u.team==0 else RED)
		else:draw_circle(p,2,color)
	var half=Vector2(720,291)/scene.zoom
	var a=map_point(scene.view-half)
	draw_rect(Rect2(a,map_point(scene.view+half)-a),Color.WHITE,false,1.5)
	if button("overview",Rect2(1207,206,102,32),"全景  Home",14):hint="滚轮缩放，左键拖动或方向键移动视野"
	if button("focus",Rect2(1315,206,102,32),"跟随  G" if not scene.following else "跟随中  G",14):hint="双击头像或按 G 跟随，拖动地图解锁"
	if map.has_point(scene.pointer):hint="左键移动视野，右键添加路点，Ctrl + 右键改道"
	var g=scene.group
	box(Rect2(16,583,486,58),Color("101e2ff5"),Color("987346"),10)
	for i in 3:
		var active=sim.forms[g]==i
		if scene.all_selected:active=sim.forms.all(func(style):return style==i)
		var x=24+i*110
		if button("form"+str(i),Rect2(x,591,102,39),"",16,active):
			hint=Game.FORM_NAMES[i]+"   ·   "+Game.FORM_INFO[i]
		var color=INK if active else WHITE
		txt(["Z","X","C"][i]+" "+Game.FORM_NAMES[i],x+67,610,15,color)
		for n in 4:
			var off=sim.formation_offset(i,n)
			var p=Vector2(x+14+off.x*0.22,610+off.y*0.11)
			draw_circle(p,2.4,color)
	if button("hero3",Rect2(356,591,137,39),"4   骑兵  ×%d"%sim.group_units(3,0).size(),16,g==3 or scene.all_selected):
		hint="骑兵移动速度为步兵的两倍，直线跑满 144 像素冲锋穿阵"
	if scene.aiming<0 and scene.menu=="":
		var status=Game.NAMES[g]+"   ·   "+Game.FORM_NAMES[sim.forms[g]]
		if scene.all_selected:status="全军  ·  "+(Game.FORM_NAMES[sim.forms[0]] if sim.forms.all(func(n):return n==sim.forms[0]) else "混合阵型")
		elif scene.individual!=null:status=Game.NAMES[g]+"  ·  "+("单骑" if g==3 else "单兵")
		box(Rect2(17,92,205,39),Color("112034eb"),EDGE)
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

func bottom():
	draw_rect(Rect2(0,654,1440,156),Color("101c2c"))
	draw_line(Vector2(0,654),Vector2(1440,654),Color("c49654"),3)
	for x in [526,941]:draw_line(Vector2(x,675),Vector2(x,792),Color("374c62"),2)
	txt("英雄编队",22,678,17,GOLD,1)
	txt("1 / 2 / 3  切换队伍",505,678,14,DIM,-1)
	for i in 3:
		var h=sim.heroes[i]
		var x=20+165*i
		var r=Rect2(x,699,156,93)
		var chosen=scene.all_selected or i==scene.group
		var hover=r.has_point(scene.pointer)
		buttons["hero"+str(i)]=r
		box(r,Color("273c51") if chosen else Color("1b2d40"),GOLD if chosen else (WHITE if hover else EDGE),10,2 if chosen else 1)
		var p=Vector2(x+36,737)
		draw_circle(p,28,INK)
		var tint=Color.WHITE if h.hp>0 else Color("616875")
		if Jeanne.is_jeanne(h):
			Jeanne.icon(self,p,tint)
		else:
			scene.field.sprite(self,scene.field.UI+"Human Avatars/Avatars_0"+str([2,1,4][i]),p,0.24,0,0,false,tint)
		txt(Game.NAMES[i],x+69,721,17,Game.ROUTE_COLORS[i] if h.hp>0 else DIM,1)
		txt("士兵 %d"%sim.group_units(i,2).size() if h.hp>0 else "已阵亡",x+69,746,14,DIM,1)
		bar(x+12,766,132,9,h.hp/h.cap,Color("70d997"))
		bar(x+12,779,132,6,h.fury/100,Color("c299ff"))
		if hover:hint="点击选中整队，右键连续点地追加路点，按住右键画新路线"
	var g=scene.group
	if g==3:riders_panel()
	else:
		var hero=sim.heroes[g]
		txt(Game.NAMES[g]+"  /  "+["火焰剑士","重装骑士","战地修女"][g],548,678,17,GOLD,1)
		txt("怒气  %d / 100"%int(hero.fury),918,678,15,Color("d9b5ff"),-1)
		for k in 3:
			var x=606+k*125
			var p=Vector2(x,735)
			var r=Rect2(x-55,698,110,100)
			buttons["skill"+str(k)]=r
			var hover=r.has_point(scene.pointer)
			var active=scene.aiming==k
			var ready=sim.can_cast(g,k)
			draw_circle(p,34,Color("2a425b") if active or hover else INK)
			draw_arc(p,33,0,TAU,48,GOLD if ready else EDGE,2,true)
			icon(g,k,p)
			if not ready:
				draw_circle(p,31,Color(0.03,0.07,0.13,0.62))
				var ratio=hero.fury/100.0 if k==2 else 1.0-hero.cd[k]/Game.COOLDOWNS[g][k]
				draw_arc(p,33,-PI/2,-PI/2+TAU*ratio,48,Color("be91fb") if k==2 else BLUE,3,true)
				if hero.cd[k]>0: txt(str(ceili(hero.cd[k])),x,734,22)
			box(Rect2(x-50,704,24,24),BASE,EDGE,5)
			txt(["Q","W","E"][k],x-38,716,14,GOLD)
			txt(Game.SKILLS[g][k],x,784,16,WHITE if ready else DIM)
			if hover or active:hint=Game.DESC[g][k]+"   ·   "+("怒气 100" if k==2 else "冷却 %d 秒"%Game.COOLDOWNS[g][k])
	txt("战场指令",964,678,17,GOLD,1)
	txt("增援点  %d"%sim.points,1417,678,16,GOLD,-1)
	if button("all",Rect2(963,702,125,40),"A  "+("已选全军" if scene.all_selected else "选择全军"),15,scene.all_selected):hint="全军统一行动，再按 A 切回当前队伍"
	var mode_label="单个单位" if scene.individual!=null else ["整队","仅英雄","仅士兵"][scene.mode]
	if button("mode",Rect2(1098,702,129,40),"Tab  "+mode_label,15):hint="点击切换控制对象  ·  整队 / 仅英雄 / 仅士兵"
	if button("supply",Rect2(963,753,264,38),("R   增援 2 骑   −3" if g==3 else "R   请求增援   −2") if sim.reinforce_cd<=0 else "增援冷却   %d 秒"%ceili(sim.reinforce_cd),16):hint="消耗 3 点补充 2 骑" if g==3 else "消耗 2 点，增援 3 名士兵加入当前英雄的小队"
	if button("start",Rect2(1241,702,178,89),"",20,true):hint="开战时未部署的队伍自动进攻。战斗中再次按 F，全军向敌方主堡推进"
	txt("全军进攻" if sim.started else "开始战斗",1330,733,23,Color("3c281b"))
	txt("F   /   ENTER",1330,769,14,Color("764724"))

func banner(s,y=617):
	var w=font.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,17).x+54
	box(Rect2(720-w/2,y-21,w,42),Color("112034f1"),Color("b19764"),20)
	txt(s,720,y,17,WHITE)

func modal():
	buttons.clear()
	draw_rect(Rect2(0,0,1440,810),Color(0.02,0.05,0.10,0.72))
	if sim.outcome:
		box(Rect2(431,197,578,415),BASE,GOLD,16,2)
		var win=sim.outcome==1
		var rank="S" if sim.elapsed<130 and sim.heroes.all(func(u):return u.hp>0) else ("A" if sim.elapsed<180 else "B")
		txt("攻城胜利" if win else "战役失败",720,263,44,GOLD if win else RED)
		txt(sim.reason+("   ·   评级 "+rank if win else ""),720,324,21)
		txt("战斗用时  %02d:%02d      击破敌军  %d"%[int(sim.elapsed/60),int(sim.elapsed)%60,sim.kills],720,390,21,BLUE)
		txt("守住了双桥，前路已通。" if win else "试试集中兵力攻一座塔，用艾拉维持前线。",720,448,18,DIM)
		button("again",Rect2(497,505,240,60),"重新布阵   Enter",19,true)
		button("title",Rect2(755,505,180,60),"主菜单",19)
	else:
		box(Rect2(299,113,842,584),BASE,GOLD,16,2)
		txt("双桥攻城战   /   指挥手册",720,171,30,GOLD)
		var lines=[
			["目标","4 分钟内破一座红方箭塔，再攻主堡。保护己方主堡和英雄。"],
			["编队","左键点选单个单位，1 / 2 / 3 选队，Tab 切换，A 全选，F 开战或总攻。"],
			["骑兵","4 选骑兵，右键敌后。跑满 144 像素穿阵，克步兵，急转或停下重置。"],
			["阵型","Z 盾墙减伤，X 锋矢快攻，C 散阵防范围伤害。悬停阵型查看数值。"],
			["行军","右键单击自动寻路，连续点击追加路点。按住右键画新路线，沿途接战。"],
			["地图","左键拖动平移，滚轮缩放，G 跟随，Home 全景。Ctrl + 右键改道，S 停止。"],
			["补给","走中央浅滩可绕后。占营 4 秒后就地增援，持续占领每 18 秒补 2 点。"],
			["技能","Q / W 主动技，E 满怒大招。右键取消瞄准，R 召援，避开敌方红圈。"]]
		for i in lines.size():
			txt(lines[i][0],351,238+i*43,18,GOLD,1)
			txt(lines[i][1],432,238+i*43,17,WHITE,1)
		if scene.screen=="guide":button("title",Rect2(601,596,238,60),"返回主菜单   Esc",19,true)
		else:
			button("title",Rect2(385,596,197,60),"主菜单",19)
			button("again",Rect2(600,596,213,60),"重新布阵",19)
			button("close",Rect2(829,596,230,60),"返回战场   Esc",19,true)

func _draw():
	sim=scene.sim
	buttons.clear()
	hint=""
	if scene.screen!="battle":
		texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR
		Story.landscape(self,scene.intro_clock)
		if scene.screen=="title":Story.title(self)
		elif scene.screen=="story":Story.story(self)
		else:modal()
		return
	texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
	top()
	bottom()
	tactical()
	if scene.menu=="help" or sim.outcome:
		modal()
		return
	var protected_keep=sim.towers[1].all(func(u):return u.hp>0)
	var objective="摧毁任一红方箭塔" if protected_keep else "攻破红方主堡"
	if scene.paused>0:objective="战术暂停   %d 秒   ·   空格继续"%ceili(scene.paused)
	elif scene.aiming>=0:objective="选择目标   ·   右键取消"
	elif sim.note_time>0:objective=sim.notice
	banner(objective,106)
	if scene.menu=="supply" and scene.group!=3:
		box(Rect2(951,457,295,190),BASE,GOLD,11,2)
		txt("增援 "+Game.NAMES[scene.group]+"   ·   每队 2 点",1098,483,17,GOLD)
		for k in 3:
			button("hire"+str(k),Rect2(966,506+k*44,265,36),["步兵 ×3    近战突击","枪兵 ×3    前线抗伤","弓兵 ×3    远程支援"][k],16)
	elif scene.drag.size()>1:banner("松开右键替换路线   ·   Esc 取消绘制")
	elif hint!="":banner(hint,550)
	elif not sim.started:banner("左键拖动地图   ·   右键点地或画路线   ·   F 开战   ·   H 帮助")
	elif scene.aiming<0:banner("红方援军  %d 秒     ·     已击破  %d     ·     H  帮助"%[ceili(sim.next_wave-sim.elapsed),sim.kills])
