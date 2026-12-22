extends SceneTree
# Offline import. Use source alpha gutters rather than assuming that a concept
# sheet is pixel-perfect. Published sheets use the same pivot in every cell.
const SOURCE="res://art/hero-sheets/source/"
const OUTPUT="res://assets/units/heroes/"
const CELL=128
const PIVOT=Vector2i(54,104)
const INK=90
const NAMES=["Jeanne","Lancelot","Aela","Pierre","Marguerite","Gilles","Bertrand","Isabelle","Alain","Claude","Odette","Philippe","Captain"]
const HEIGHT=[71,73,69,70,71,72,69,76,68,70,71,73,76]
# Optional sheet-specific layout and pose registration, in original image pixels.
const ROWS={}
const COLS={}
const OFFSETS={}
const ZOOM={}
var failed=false

func _init():
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUTPUT))
	var requested=OS.get_cmdline_user_args()
	for i in NAMES.size():
		var name=NAMES[i]
		if not requested.is_empty() and not requested.has(name):continue
		if not FileAccess.file_exists(SOURCE+name+".png"):
			printerr("Missing ",name)
			failed=true
			continue
		pack(name,HEIGHT[i])
	quit(1 if failed else 0)

func gutters(counts):
	var size=counts.size()
	var edges=[0]
	for i in range(1,4):
		var target=size*i/4
		var span=int(size*0.10)
		var best=INF
		var at=target
		for j in range(target-span,target+span):
			var weight=0.0
			for k in range(-3,4):weight+=counts[j+k]*(4-absi(k))
			weight+=0.009*absf(target-j)
			if weight<best:
				best=weight
				at=j
		edges.append(at)
	edges.append(size)
	return edges

func register(pixels,w,rect):
	var x0=rect.end.x
	var x1=-1
	var y0=rect.end.y
	var y1=-1
	for y in range(rect.position.y,rect.end.y):
		var pos=(y*w+rect.position.x)*4+3
		for x in range(rect.position.x,rect.end.x):
			if pixels[pos]>INK:
				x0=mini(x0,x)
				x1=maxi(x1,x)
				y0=mini(y0,y)
				y1=maxi(y1,y)
			pos+=4
	if x1<0:return {}
	var ink=Rect2i(x0,y0,x1-x0+1,y1-y0+1)
	var xs=PackedInt32Array()
	xs.resize(ink.size.x)
	var weight=0
	# Body median rejects isolated sword tips and sparks. Ground line is y1.
	for y in range(y0+int(ink.size.y*0.43),y0+int(ink.size.y*0.87)):
		for x in range(x0,x1+1):
			if pixels[(y*w+x)*4+3]>178:
				xs[x-x0]+=1
				weight+=1
	var anchor=x0
	var total=0
	for i in xs.size():
		total+=xs[i]
		if total*2>=weight:
			anchor=x0+i
			break
	var contact=x0<=rect.position.x or x1>=rect.end.x-1 or y0<=rect.position.y or y1>=rect.end.y-1
	return {rect=ink.grow(19).intersection(rect),foot=Vector2i(anchor,y1+1),height=ink.size.y,touch=contact}

func pack(name,height):
	var image=Image.load_from_file(SOURCE+name+".png")
	if image==null or image.is_empty():
		failed=true
		return
	image.convert(Image.FORMAT_RGBA8)
	var w=image.get_width()
	var h=image.get_height()
	var pixels=image.get_data()
	var rows=PackedInt32Array()
	rows.resize(h)
	var coverage=0
	for y in h:
		for x in w:
			if pixels[(y*w+x)*4+3]>INK:rows[y]+=1
		coverage+=rows[y]
	if coverage>0.80*w*h:
		printerr("Opaque source ",name)
		failed=true
		return
	var edges=ROWS.get(name,gutters(rows))
	var frames=[]
	var contact=[]
	var heights=[]
	var cuts=[]
	for r in 4:
		var xs=PackedInt32Array()
		xs.resize(w)
		for y in range(edges[r],edges[r+1]):
			for x in w:
				if pixels[(y*w+x)*4+3]>INK:xs[x]+=1
		var cols=COLS.get(name+str(r),gutters(xs))
		cuts.append(cols)
		for j in 4:
			var cell=Rect2i(cols[j],edges[r],cols[j+1]-cols[j],edges[r+1]-edges[r])
			var f=register(pixels,w,cell)
			if f.is_empty():
				printerr("Missing pose ",name," ",r," ",j)
				failed=true
				return
			if f.touch:contact.append(frames.size())
			heights.append(f.height)
			frames.append(f)
	var atlas=Image.create(CELL*4,CELL*4,false,Image.FORMAT_RGBA8)
	var idle=heights.slice(0,4)
	idle.sort()
	var base_height=float(idle[1]+idle[2])*0.5
	var fits=[]
	for i in frames.size():
		var f=frames[i]
		var sprite=image.get_region(f.rect)
		var key=name+str(i)
		var foot=f.foot-f.rect.position+OFFSETS.get(key,Vector2i.ZERO)
		var scale_factor=height/base_height*ZOOM.get(key,1.0)
		var fit=minf(float(PIVOT.x-1)/maxi(1,foot.x),float(CELL-PIVOT.x-1)/maxi(1,f.rect.size.x-foot.x))
		fit=minf(fit,float(PIVOT.y-1)/maxi(1,foot.y))
		fit=minf(fit,float(CELL-PIVOT.y-1)/maxi(1,f.rect.size.y-foot.y))
		if fit<scale_factor:
			fits.append(i)
			scale_factor=fit
		var size=(Vector2(f.rect.size)*scale_factor).round()
		sprite.resize(int(size.x),int(size.y),Image.INTERPOLATE_BILINEAR)
		var origin=Vector2i(i%4,i/4)*CELL+PIVOT-Vector2i((Vector2(foot)*scale_factor).round())
		atlas.blit_rect(sprite,Rect2i(Vector2i.ZERO,sprite.get_size()),origin)
	print(name," ",w,"x",h," heights ",heights," edge ",contact," fit ",fits," rows ",edges," cols ",cuts)
	if atlas.save_png(OUTPUT+name+"_sprites.png")!=OK:failed=true
