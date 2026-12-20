extends SceneTree

# Load all heroes through the dialogue renderer, including future chapters.
const Story=preload("res://game/prologue.gd")
var canvas=Node2D.new()
var font=SystemFont.new()

func _initialize():
	font.font_names=["Microsoft YaHei","Noto Sans CJK SC","SimHei"]
	font.font_weight=600
	canvas.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR
	root.add_child(canvas)
	canvas.draw.connect(draw_gallery)
	save_gallery.call_deferred()

func save_gallery():
	for speaker in Story.AVATARS:
		var file="res://assets/hero/avatar/"+Story.AVATARS[speaker]+".png"
		if not ResourceLoader.exists(file):
			printerr("Missing avatar: ",file)
			quit(1)
			return
		var source=load(file)
		if source.get_width()!=source.get_height() or Story.portrait_for(speaker)==null:
			printerr("Invalid avatar: ",file)
			quit(1)
			return
	await RenderingServer.frame_post_draw
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://test-output"))
	var result=root.get_texture().get_image().save_png("res://test-output/hero-avatars.png")
	print("Checked ",Story.AVATARS.size()," hero portraits")
	quit(result)

func draw_gallery():
	canvas.draw_rect(Rect2(0,0,1440,810),Story.INK)
	var index=0
	for speaker in Story.AVATARS:
		var center=Vector2(180+360*(index%4),122+266*floori(index/4.0))
		var frame=Rect2(center-Vector2(103,103),Vector2(206,206))
		canvas.draw_rect(frame.grow(5),Story.BRONZE,false,1)
		canvas.draw_texture_rect(Story.portrait_for(speaker),frame,false)
		canvas.draw_rect(frame.grow(1),Story.GOLD,false,2)
		var label=speaker+"   ·   "+Story.AVATARS[speaker]
		canvas.draw_string(font,center+Vector2(-175,136),label,HORIZONTAL_ALIGNMENT_CENTER,350,21,Story.IVORY)
		index+=1
