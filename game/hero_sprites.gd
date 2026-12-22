extends RefCounted

# Same role order as the mission roster. The last entry is reserved for the enemy.
const ATLAS=[
	preload("res://assets/units/heroes/Jeanne_sprites.png"),
	preload("res://assets/units/heroes/Lancelot_sprites.png"),
	preload("res://assets/units/heroes/Aela_sprites.png"),
	preload("res://assets/units/heroes/Pierre_sprites.png"),
	preload("res://assets/units/heroes/Marguerite_sprites.png"),
	preload("res://assets/units/heroes/Gilles_sprites.png"),
	preload("res://assets/units/heroes/Bertrand_sprites.png"),
	preload("res://assets/units/heroes/Isabelle_sprites.png"),
	preload("res://assets/units/heroes/Alain_sprites.png"),
	preload("res://assets/units/heroes/Claude_sprites.png"),
	preload("res://assets/units/heroes/Odette_sprites.png"),
	preload("res://assets/units/heroes/Philippe_sprites.png"),
	preload("res://assets/units/heroes/Captain_sprites.png"),
]
const CAPTAIN=12
const BERTRAND=6
const SHOT_RELEASE=0.2
const CELL=128
const PIVOT=Vector2(54,104)
const LABEL_HEIGHT=70.0
enum Pose { IDLE, RUN, ATTACK, CAST }

static func role_for(sim,u):
	return CAPTAIN if u.team!=0 else sim.role(u.group)

static func frame_for(u,time,between=0.0,warning=null,role=-1):
	var remaining=warning.time if warning!=null else u.casting
	if remaining>0 and remaining<=0.8:
		return Pose.CAST*4+clampi(floori((0.8-remaining+between)*5.0),0,3)
	if u.swing>0:
		# Bertrand still has an arrow on the string in pose 2. Hold the
		# empty bow in pose 3 once the projectile is visible.
		var rate=3.0/SHOT_RELEASE if role==BERTRAND else 10.0
		return Pose.ATTACK*4+clampi(floori((0.4-u.swing+between)*rate+0.00001),0,3)
	if u.walk:return Pose.RUN*4+int(time*10+u.id)%4
	return Pose.IDLE*4+int(time*4+u.id)%4

static func facing(u,frame,warning=null):
	if frame>=Pose.CAST*4:
		var target=warning.pos if warning!=null else u.dest
		if absf(target.x-u.pos.x)>1:return signf(target.x-u.pos.x)
	return u.face

static func paint(c,sim,u,time,feet,tint,between):
	var warning=sim.warnings.front() if u.team!=0 and not sim.warnings.is_empty() else null
	var role=role_for(sim,u)
	var frame=frame_for(u,time,between,warning,role)
	var face=facing(u,frame,warning)
	var source=Rect2(Vector2(frame%4,frame/4)*CELL,Vector2(CELL,CELL))
	c.draw_set_transform(feet.round(),0,Vector2(face,1))
	c.draw_texture_rect_region(ATLAS[role],Rect2(-PIVOT,source.size),source,tint)
	c.draw_set_transform(Vector2.ZERO)
