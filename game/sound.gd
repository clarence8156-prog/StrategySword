extends Node

const MENU=preload("res://assets/audio/music1.mp3")
const BATTLE=preload("res://assets/audio/music2.mp3")
const SWORDS=[
	preload("res://assets/audio/sword_a.ogg"),
	preload("res://assets/audio/sword_b.ogg"),
	preload("res://assets/audio/sword_c.ogg")
]
const ARROWS=[preload("res://assets/audio/arrow_a.ogg"),preload("res://assets/audio/arrow_b.ogg")]
const MAGIC=preload("res://assets/audio/magic.ogg")
const HEAL=preload("res://assets/audio/heal.ogg")
const IMPACT=preload("res://assets/audio/impact.ogg")
const FALL=preload("res://assets/audio/fall.ogg")
# Samples, trim in dB, minimum interval in ms, base pitch. Short limits
# keep simultaneous attacks from stacking into a single loud transient.
const EFFECTS={
	"steel":[SWORDS,-8.0,225,1.0],
	"sword":[SWORDS,-4.0,195,0.94],
	"charge":[SWORDS,-4.0,220,0.75],
	"arrow":[ARROWS,-16.0,310,1.52],
	"fire":[[MAGIC],-4.5,160,0.90],
	"blast":[[IMPACT],-5.0,210,0.84],
	"shield":[[MAGIC],-6.0,220,1.32],
	"ice":[[IMPACT],-5.0,220,1.38],
	"heal":[[HEAL],-8.0,360,1.0],
	"fall":[[FALL],-7.0,520,1.12],
	"collapse":[[FALL],-4.0,460,0.74],
	"bell":[[HEAL],-11.0,180,1.46],
	"warn":[[preload("res://assets/audio/warning.ogg")],-4.0,800,1.0],
	"click":[[preload("res://assets/audio/click.ogg")],-8.0,65,1.6],
	"victory":[[preload("res://assets/audio/victory.ogg")],-3.0,1000,1.0],
	"defeat":[[preload("res://assets/audio/defeat.ogg")],-8.0,1000,1.0],
}
const BATTLE_DB=-22.0
var enabled=true:
	set(value):
		enabled=value
		if not enabled:
			stop_effects()
			stop_music()
var music_enabled=true:
	set(value):
		music_enabled=value
		if not music_enabled:stop_music()
var music=[]
var players={}
var last={}
var variant={}
var duck_time=0.0

func _ready():
	for track in [MENU,BATTLE]:
		var player=AudioStreamPlayer.new()
		track.loop=true
		player.stream=track
		player.volume_linear=0
		add_child(player)
		music.append(player)
	for cue in EFFECTS:
		var player=AudioStreamPlayer.new()
		add_child(player)
		players[cue]=player

func _exit_tree():
	stop_effects()
	stop_music()

func stop_music():
	for player in music:
		player.stop()
		player.volume_linear=0
	for cue in ["victory","defeat"]:
		if players.has(cue):players[cue].stop()

func stop_effects():
	for player in players.values():player.stop()
	last.clear()
	duck_time=0

# Run on the real clock so 2x simulation speed never speeds up the music.
func update_music(dt,screen,fighting,paused,finished):
	duck_time=maxf(0,duck_time-dt)
	if not enabled or not music_enabled:return
	var active=1 if fighting else 0
	var gain=BATTLE_DB if fighting else (-24.0 if screen=="story" else -18.0)
	var level=db_to_linear(gain)
	if paused:level*=0.4
	elif duck_time>0:level*=0.3
	for i in music.size():
		var player=music[i]
		var target=level if i==active and not finished else 0.0
		if target>0 and not player.playing:
			player.play()
		if not player.playing:continue
		var fade=1.5 if target>player.volume_linear else 0.65
		if (paused or duck_time>0) and target<player.volume_linear:fade=0.12
		var speed=db_to_linear(BATTLE_DB if i==1 else -18.0)/fade
		player.volume_linear=move_toward(player.volume_linear,target,dt*speed)
		if target==0 and player.volume_linear<0.0001:player.stop()

func play_battle(events,center,zoom):
	# Prefer the closest instance when several ranks strike on the same tick.
	var levels={}
	for event in events:
		var distance=0.0 if event.pos==null else center.distance_to(event.pos)*zoom
		var level=-16.0*smoothstep(200,870,distance)
		levels[event.sound]=maxf(level,levels.get(event.sound,-80.0))
	for cue in levels:play(cue,levels[cue])

func play(cue,attenuation=0.0):
	if not enabled:return
	if not music_enabled and cue in ["victory","defeat"]:return
	if cue=="ultimate":
		duck_time=1.2
		return
	var config=EFFECTS[cue]
	var now=Time.get_ticks_msec()
	if now-last.get(cue,-2000)<config[2]:return
	last[cue]=now
	var clips=config[0]
	var index=0
	if clips.size()>1:
		index=randi_range(0,clips.size()-1)
		if index==variant.get(cue,-1):index=(index+1)%clips.size()
		variant[cue]=index
	var player=players[cue]
	player.stream=clips[index]
	player.pitch_scale=config[3]*(randf_range(0.95,1.05) if clips.size()>1 else 1.0)
	player.volume_db=config[1]+attenuation
	player.play()
