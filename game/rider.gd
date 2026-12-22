extends RefCounted

const ATLAS = preload("res://assets/units/chestnut_knight.png")
enum Pose { IDLE, RUN, CHARGE, THRUST }
# Each row's ground line stays fixed through the airborne frames.
const GROUND = [284, 282, 270, 286]
const SADDLE_X = [
	[145, 145, 145, 145],
	[146, 148, 150, 154],
	[134, 136, 130, 124],
	[142, 143, 140, 142]
]
const FRAME_SIZE = 100
const CELL_SIZE = 313
const FRAME_RATES = [3, 9, 12]
static var frames = {}

static func pose_for(u):
	if u.riding:return Pose.CHARGE
	if u.swing>0:return Pose.THRUST
	return Pose.RUN if u.walk else Pose.IDLE

static func frame_for(u,time,pose):
	if pose==Pose.THRUST:
		# Quantize to milliseconds before indexing the four 100 ms frames.
		return clampi(floori(roundi((0.4-u.swing)*1000.0)/100.0),0,3)
	return (int(time*FRAME_RATES[pose])+u.id)%4

# Prepare at battlefield resolution once. Swap only the blue heraldry for the
# enemy, preserving the chestnut coat, gold armour, lance and navy outline.
static func prepare_frames():
	var atlas=ATLAS.get_image()
	var cell=atlas.get_width()/4.0
	for row in 4:
		for col in 4:
			var rect=Rect2i(roundi(col*cell),roundi(row*cell),CELL_SIZE,CELL_SIZE)
			var blue=atlas.get_region(rect)
			blue.resize(FRAME_SIZE,FRAME_SIZE,Image.INTERPOLATE_BILINEAR)
			var red=blue.duplicate()
			for y in FRAME_SIZE:
				for x in FRAME_SIZE:
					var color=blue.get_pixel(x,y)
					if color.a<0.16:
						blue.set_pixel(x,y,Color.TRANSPARENT)
						red.set_pixel(x,y,Color.TRANSPARENT)
					elif color.b>color.r*1.24 and color.b>0.31 and color.g>color.r:
						red.set_pixel(x,y,Color(color.b*1.2,color.r*0.89,color.g*0.53,color.a))
			frames[row*4+col]=[ImageTexture.create_from_image(blue),ImageTexture.create_from_image(red)]

static func draw_mount(c,u,time,p):
	if frames.is_empty():prepare_frames()
	var pose=pose_for(u)
	var frame=frame_for(u,time,pose)
	var origin=Vector2(SADDLE_X[pose][frame],GROUND[pose])
	var tint=Color(1.8,1.4,1.25) if u.flash>0 else Color.WHITE
	if u.slow>0:tint=Color(0.6,0.85,1.4)
	c.draw_set_transform(p,0,Vector2(u.face,1))
	c.draw_texture(frames[pose*4+frame][u.team],-(origin*FRAME_SIZE/CELL_SIZE).round(),tint)
	c.draw_set_transform(Vector2.ZERO)

static func paint(c,u,time,selected):
	var p=c.render_pos(u)+Vector2(0,12)
	var edge=Color("86d6ed") if not u.team else Color("ffa270")
	var gold=Color("ffce70")
	if u.riding:
		for i in 3:
			var tail=p-Vector2(31*u.face,10+i*6)
			c.draw_line(tail,tail-Vector2((27+i*12)*u.face,0),Color("ffdf85"),2)
		c.field.sprite(c,"Particle FX/Dust_01",p-Vector2(40*u.face,12),0.85,64,int(time*14))
	c.draw_set_transform(p,0,Vector2(1,0.37))
	c.draw_circle(Vector2.ZERO,39,Color(0.12,0.08,0.07,0.35))
	if selected or u.riding:c.ring(Vector2.ZERO,41,gold)
	draw_mount(c,u,time,p)
	if u.riding:c.hud.label_at(c,"冲锋",p-Vector2(0,114),16,gold,true)
	if u.slow>0:c.ring(c.render_pos(u),30,Color("88dcff"))
	c.hud.world_bar(c,p-Vector2(22,100),44,u.hp/u.cap,edge)
	c.draw_rect(Rect2(p-Vector2(20,92),Vector2(40*minf(1,u.run_length/c.sim.CHARGE_DISTANCE),3)),gold)
