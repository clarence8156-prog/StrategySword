extends RefCounted

const ATLAS=preload("res://assets/units/jeanne_battle.png")
enum Pose { IDLE, RUN, ATTACK, CAST }
const SIZE=88
# The center of the stance shifts toward the left in the outstretched sword poses.
const ANCHORS=[
	[159,159,159,159], [166,166,166,166],
	[155,152,124,124], [159,159,159,159]
]
const BASELINE=[280,276,277,281]
static var frames=[]

static func is_jeanne(u):
	return u.hero and u.team==0 and u.group==0

static func prepare_frames():
	if not frames.is_empty():return
	var image=ATLAS.get_image()
	var cell=image.get_width()/4.0
	for row in 4:
		for col in 4:
			var rect=Rect2i(roundi(col*cell),roundi(row*cell),floori(cell),floori(cell))
			var frame=image.get_region(rect)
			frame.resize(SIZE,SIZE,Image.INTERPOLATE_BILINEAR)
			frames.append(ImageTexture.create_from_image(frame))

static func pose_for(u):
	if u.casting>0:return Pose.CAST
	if u.swing>0:return Pose.ATTACK
	return Pose.RUN if u.walk else Pose.IDLE

static func frame_for(u,time,pose):
	match pose:
		Pose.CAST:return clampi(floori((0.8-u.casting)*5.0),0,3)
		Pose.ATTACK:return clampi(floori((0.4-u.swing)*10.0),0,3)
		Pose.RUN:return int(time*10)%4
		_:return int(time*4)%4

static func paint(c,u,time,feet,tint):
	prepare_frames()
	var pose=pose_for(u)
	var frame=frame_for(u,time,pose)
	var face=u.face
	if pose==Pose.CAST and absf(u.dest.x-u.pos.x)>1:
		face=signf(u.dest.x-u.pos.x)
	var anchor=Vector2(ANCHORS[pose][frame],BASELINE[pose])
	c.draw_set_transform(feet,0,Vector2(face,1))
	c.draw_texture(frames[pose*4+frame],-(anchor*SIZE/floorf(ATLAS.get_width()/4.0)).round(),tint)
	c.draw_set_transform(Vector2.ZERO)

static func icon(c,center,tint):
	prepare_frames()
	c.draw_texture_rect_region(frames[0],Rect2(center-Vector2(24,23),Vector2(48,46)),Rect2(17,12,48,46),tint)
