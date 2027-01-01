extends RefCounted
## Optional art handoff. An absent or partial set uses existing effects;
## the game never needs these assets to run or to resolve a transaction.
const KEYS=["catch","bump","sizzle","toast","sniff","rustle"]
const COLUMN={"catch":0,"bump":1,"lid":2,"cook":3,"sniff":4,"rustle":5}
const ROOT="res://relay_cat/"
var clips={}
var cursor={}
var soil={}
const SCRATCH="res://relay_tracks/dig_%02d.wav"
var sheet
var _pool=[]
var _active=0

func audio():
	for key in KEYS:
		var pair=[]
		for i in 2:
			var path=ROOT+key+"_"+str(i)+".wav"
			if not ResourceLoader.exists(path):continue
			var sound=load(path)
			if sound is AudioStreamWAV and not sound.stereo and sound.loop_mode==AudioStreamWAV.LOOP_DISABLED and sound.get_length()>=.05 and sound.get_length()<1.:
				pair.append(sound)
		if not pair.is_empty():clips[key]=pair

func sample(event,zone=-1):
	if event=="dig" and zone>=0 and zone<11:
		if not soil.has(zone):
			var path=SCRATCH%zone
			var sound=load(path) if ResourceLoader.exists(path) else null
			soil[zone]=sound if sound is AudioStreamWAV and not sound.stereo and sound.loop_mode==AudioStreamWAV.LOOP_DISABLED and sound.get_length()<1. else null
		return soil[zone]
	if not COLUMN.has(event):return null
	var key=KEYS[COLUMN[event]]
	if not clips.has(key):return null
	var bank=clips[key]
	var i=cursor.get(key,0)%bank.size()
	cursor[key]=i+1
	return bank[i]

func visuals():
	var path=ROOT+"motes.png"
	if ResourceLoader.exists(path):
		var image=load(path)
		if image is Texture2D and image.get_width()==768 and image.get_height()==512:sheet=image

func begin():
	_active=0

func show_fx(stage,cam,fx,t,low):
	if sheet==null or not COLUMN.has(fx.name) or _active>=(1 if low else 3):return false
	if t>=.88:return true
	if cam.is_position_behind(fx.at) or cam.global_position.distance_squared_to(fx.at)>16.*16.:return false
	if _active==_pool.size():
		var node=Sprite3D.new()
		node.texture=sheet
		node.hframes=6
		node.vframes=4
		node.billboard=BaseMaterial3D.BILLBOARD_ENABLED
		node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.pixel_size=.0045
		stage.add_child(node)
		_pool.append(node)
	var sprite=_pool[_active]
	_active+=1
	sprite.visible=true
	# Keep depth testing. Steam should rise *above* the jar, and
	# sniffing dust belongs in front of a nose rather than inside it.
	var eye=cam.global_position-fx.at
	var lift=.072
	var rim=.035
	match fx.name:
		"lid","cook":
			lift=.285
			rim=.115
		"sniff":
			lift=.138
			rim=.245
		"rustle":
			lift=.112
			rim=.085
		"catch":
			lift=.012
			rim=.0
	sprite.position=fx.at+Vector3.UP*(lift+.101*t)+eye.normalized()*minf(rim,eye.length()*.35)
	sprite.pixel_size=minf(.0054,eye.length()*.0039)
	sprite.frame=COLUMN[fx.name]+6*clampi(floori(t*4.55),0,3)
	sprite.modulate=Color(1.,1.,1.,1.-smoothstep(.6,.88,t))
	return true

func finish():
	for i in range(_active,_pool.size()):_pool[i].visible=false
