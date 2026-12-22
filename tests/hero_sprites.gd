extends SceneTree
const Game=preload("res://game/siege.gd")
const Sprites=preload("res://game/hero_sprites.gd")
const NAMES=["Jeanne","Lancelot","Aela","Pierre","Marguerite","Gilles","Bertrand","Isabelle","Alain","Claude","Odette","Philippe","Captain"]
var failed=false

func check(ok,label):
	if ok:print("PASS: ",label)
	else:
		printerr("FAIL: ",label)
		failed=true

func _init():
	check(Sprites.ATLAS.size()==NAMES.size(),"complete cast")
	for i in NAMES.size():check_sheet(i)
	for chapter in range(1,7):
		var sim=Game.new(chapter)
		var correct=true
		for h in sim.heroes:
			if Sprites.role_for(sim,h)!=sim.mission.roster[h.group]:correct=false
		if sim.commander!=null and Sprites.role_for(sim,sim.commander)!=Sprites.CAPTAIN:correct=false
		check(correct,"chapter %d uses roster identities"%chapter)
	check_animation()
	quit(1 if failed else 0)

func check_sheet(i):
	var sheet=Sprites.ATLAS[i]
	var path="res://assets/units/heroes/"+NAMES[i]+"_sprites.png"
	var size=Vector2i.ONE*Sprites.CELL
	if sheet.resource_path!=path or sheet.get_size()!=Vector2(size*4):
		check(false,path)
		return
	var image=Image.new()
	if image.load_png_from_buffer(FileAccess.get_file_as_bytes(path))!=OK:
		check(false,path)
		return
	var distinct={}
	for j in 16:
		var pose=image.get_region(Rect2i(Vector2i(j%4,j/4)*size,size))
		var box=pose.get_used_rect()
		if box.size.y<40 or box.position.x<=0 or box.position.y<=0 or box.end.x>=size.x or box.end.y>=size.y or absf(box.end.y-Sprites.PIVOT.y)>8:
			check(false,"%s frame %d bounds %s"%[NAMES[i],j,box])
		distinct[hash(pose.get_data())]=true
	check(distinct.size()==16,NAMES[i]+" has 16 separate frames")

func check_animation():
	var sim=Game.new(1)
	var h=sim.heroes[0]
	h.id=0
	h.dest=h.pos-Vector2(70,0)
	var warning={pos=sim.commander.pos+Vector2(45,0),time=1.1}
	check(Sprites.frame_for(sim.commander,0,0,warning)<12,"early warning does not play release")
	for i in 4:
		h.walk=false
		h.swing=0
		h.casting=0
		check(Sprites.frame_for(h,i*0.25)==i,"idle "+str(i))
		h.walk=true
		check(Sprites.frame_for(h,i*0.1)==4+i,"run "+str(i))
		h.swing=0.4-i*0.1
		check(Sprites.frame_for(h,0,0.02)==8+i,"attack "+str(i))
		h.casting=0.8-i*0.2
		var frame=Sprites.frame_for(h,0,0.02)
		check(frame==12+i and Sprites.facing(h,frame)==-1,"targeted cast "+str(i))
		warning.time=h.casting
		frame=Sprites.frame_for(sim.commander,0,0.02,warning)
		check(frame==12+i and Sprites.facing(sim.commander,frame,warning)==1,"commander "+str(i))
	h.dest=h.pos
	check(Sprites.facing(h,14)==h.face,"self cast holds facing")
	h.casting=0
	h.swing=0.4-Sprites.SHOT_RELEASE
	check(Sprites.frame_for(h,0,0,null,Sprites.BERTRAND)==11,"arrow leaves an empty bow")
