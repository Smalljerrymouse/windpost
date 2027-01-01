extends Node
const Soundscape=preload("res://soundscape.gd")
const PostalAudio=preload("res://postal_audio.gd")
var environment
var postal
var book
var sounds={}
var pool=[]
const TrailClips=preload("res://windfall_foley.gd")
var grounds=[]
var wind_sounds={}
var relay=preload("res://relay_media.gd").new()
var air
var score
var hidden=false
var muted=false
var score_ready=false
var voices
var _source
var _held=false
var _on_trip=false
var _exit_deadline_ms=0
var volume_goal=0.0
var interval=0.0
var rng=RandomNumberGenerator.new()
func sample(seconds:float,start:float,finish:float,hiss:float,roll:float,shape:float,loop=false):
	var clip=AudioStreamWAV.new()
	clip.mix_rate=22050
	clip.format=AudioStreamWAV.FORMAT_16_BITS
	var n=int(seconds*22050)
	var data=PackedByteArray()
	data.resize(n*2)
	var phase=0.0
	var noise=0.0
	var sub=0.0
	for i in n:
		var t=float(i)/n
		var rate=lerpf(start,finish,t)
		phase+=TAU*rate/22050.0
		var raw=rng.randf_range(-1,1)
		noise+=roll*(raw-noise)
		sub+=0.05*(noise-sub)
		var volume=pow(1.0-t,shape)*minf(1.0,i/82.0)
		var value=lerpf(sin(phase)+0.26*sin(phase*2.04),noise*1.8,hiss)
		if loop:
			volume=0.28*(0.91+0.15*sin(TAU*t*2)+0.18*cos(TAU*t*3))
			value=(noise-sub)*3.8
		data.encode_s16(i*2,clampi(int(value*volume*24900),-32000,32000))
	clip.data=data
	if loop:
		clip.loop_mode=AudioStreamWAV.LOOP_FORWARD
		clip.loop_end=n
	return clip
func setup(b):
	book=b
	rng.seed=1967
	var spec={"click":[0.07,740,310,0.4,0.44,3.0],"jump":[0.21,175,422,0.74,0.19,2.0],"step":[0.105,128,66,0.88,0.17,2.9],"land":[0.17,112,39,0.63,0.22,2.8],"grip":[0.148,244,77,0.89,0.34,2.3],"vault":[0.18,260,560,0.68,0.15,2.2],"pickup":[0.19,637,1066,0.23,0.32,2.1],"stamp":[0.44,976,1548,0.21,0.12,3.7],"hurt":[0.27,225,43,0.65,0.34,1.9],"camp":[0.43,414,822,0.55,0.12,2.7],"finish":[0.96,417,1040,0.65,0.17,2.8],"rope":[0.28,560,127,0.89,0.28,2.2],"ping":[0.27,914,825,0.18,0.27,2.2],"item":[0.14,516,248,0.59,0.38,1.9],"spring":[0.34,121,893,0.39,0.09,2.0],"tired":[0.4,237,83,0.83,0.085,1.7]}
	spec["shell_low"]=[.84,203.,186.,.23,.33,1.2]
	spec["shell_up"]=[.7,335.,378.,.21,.37,1.1]
	spec["parcel"]=[.38,165.,385.,.48,.26,1.6]
	spec["chirp"]=[.31,960.,496.,.14,.34,1.47]
	spec["crack"]=[.18,454.,78.,.82,.71,3.5]
	# Envelope rustle, a buckle catching and the reply of the postal gull.
	spec["post_throw"]=[.27,290.,88.,.94,.18,1.62]
	spec["post_drop"]=[.13,120.,47.,.51,.16,3.1]
	spec["post_catch"]=[.16,398.,753.,.36,.18,2.6]
	spec["post_chime"]=[.53,1354.,1342.,.04,.11,2.6]
	spec["post_call"]=[.32,518.,1110.,.09,.15,1.63]
	spec["nest_tap"]=[.132,726.,403.,.69,.18,2.8]
	spec["nest_open"]=[.34,1290.,2130.,.08,.20,1.88]
	spec["nest_fed"]=[.17,1710.,1240.,.12,.26,1.64]
	spec["nest_flight"]=[.39,1020.,345.,.82,.15,1.6]
	for key in spec:
		var f=spec[key]
		sounds[key]=sample.callv(f)
	sounds.bell=load("res://ship_bell.wav")
	sounds.camera=load("res://shutter.wav")
	sounds.surf=load("res://breaker.wav")
	sounds.signal=load("res://signal.wav")
	for i in 8:
		var voice=AudioStreamPlayer.new()
		add_child(voice)
		pool.append(voice)
	if DisplayServer.get_name()!="headless":
		relay.audio()
		var pcm=TrailClips.WAV.data
		for key in TrailClips.SPANS:
			var pair=TrailClips.SPANS[key]
			var short=AudioStreamWAV.new()
			short.resource_name=key
			short.format=TrailClips.WAV.format
			short.mix_rate=TrailClips.WAV.mix_rate
			short.data=pcm.slice(pair.x,pair.y)
			wind_sounds[key]=short
		for i in 4:
			var voice=AudioStreamPlayer3D.new()
			voice.unit_size=3.8
			voice.max_distance=24.
			voice.attenuation_model=AudioStreamPlayer3D.ATTENUATION_INVERSE_DISTANCE
			voice.max_db=-10.
			add_child(voice)
			grounds.append(voice)
	air=AudioStreamPlayer.new()
	add_child(air)
	air.stream=sample(2.92,0,0,1.0,0.087,0,true)
	air.volume_db=-37
	score=AudioStreamPlayer.new()
	add_child(score)
	score.stream=load("res://deck_waltz.ogg")
	score.stream.loop=true
	score.volume_db=-42.0
	environment=Soundscape.new()
	add_child(environment)
	postal=PostalAudio.new()
	add_child(postal)
	score_ready=DisplayServer.get_name()!="headless"
func setup_voices(j):
	_source=weakref(j)
	j.built.connect(_cut_motion)
	if not score_ready:return
	voices=preload("res://frog_voice.gd").new()
	add_child(voices)
	voices.setup(j)
	j.built.connect(voices.silence)

func play(name):
	# The summit belongs to the music switch, independent of the short sting.
	if name=="finish" and score_ready and not hidden: environment.arrival()
	if not book.prefs.sound or hidden or not score_ready: return
	var extra=null
	var now=_source.get_ref() if _source!=null else null
	if now!=null and now.running and now.dispatch!=null:
		var event=now.dispatch.bait.contact_sound
		if event!="":
			extra=relay.sample(event,now.r.zone)
			if extra==null:
				if event=="catch":extra=postal._clip("bag_jingle_0")
				elif event=="rustle":extra=postal._clip("paper_fold")
				elif event=="sniff":extra=postal._clip("animal_spot")
	if extra!=null or wind_sounds.has(name):
		var j=now
		if j==null or not j.running or j.dispatch==null or _paused(j):return
		var b=j.dispatch.bait
		if not b.spot.is_finite() or b.spot.distance_squared_to(j.me.p)>24.*24.:return
		for index in mini(grounds.size(),2 if book.prefs.low else 4):
			var node=grounds[index]
			if node.playing:continue
			node.global_position=b.spot
			node.stream=extra if extra!=null else wind_sounds[name]
			node.volume_db=-14. if name.begins_with("tap_") else -11.
			node.pitch_scale=rng.randf_range(.93,1.055)
			node.play()
			return
		return
	if name is String and name.begins_with("nf_"):
		var j=_source.get_ref() if _source!=null else null
		if j!=null and not _paused(j):environment.nature.contact(j,name)
		return
	if voices and name in ["shell_low","shell_up","signal","surf"]:
		voices.silence()
		voices.block=1.6
	if postal!=null and name is String:
		var j_ref=_source.get_ref() if _source!=null else null
		if j_ref!=null and postal.try_event(j_ref,name): return
	name={"return":"land","revived":"camp","sick":"hurt"}.get(name,name)
	if not sounds.has(name): return
	for player in pool:
		if not player.playing:
			var clip=null
			if name=="step" and _source!=null:
				var j=_source.get_ref()
				if j!=null:
					clip=environment.nature.footstep(j)
					if clip==null and postal!=null: clip=postal.footstep_clip(j)
			elif name=="grip" and _source!=null and postal!=null:
				var j=_source.get_ref()
				if j!=null: clip=postal.climb_clip(j)
			player.stream=clip if clip!=null else sounds[name]
			player.volume_db=-22 if name in ["click","grip","step"] else -13
			if name in ["surf","bell","camera","signal"]: player.volume_db=-6
			player.pitch_scale=rng.randf_range(0.94,1.065)
			player.play()
			return
func stop_all():
	var app=get_parent()
	if app and "view" in app and is_instance_valid(app.view) and "senses_art" in app.view and is_instance_valid(app.view.senses_art):app.view.senses_art.silence()
	for source in grounds:
		if is_instance_valid(source):source.stop()
	if is_instance_valid(voices):voices.silence()
	if is_instance_valid(environment): environment.stop_all()
	if is_instance_valid(postal): postal.stop_all()
	if is_instance_valid(air): air.stop()
	if is_instance_valid(score): score.stop()
	for v in pool:
		if is_instance_valid(v): v.stop()

# Only for an explicit quit. stop() is synchronous on the scene thread,
# but decoded Ogg and WAV readers are released by a later audio mix.
# Counting render frames is insufficient for fast captures or fast phones.
func drain_for_exit():
	if not _exit_deadline_ms:
		hidden=true
		stop_all()
		var period=AudioServer.get_time_since_last_mix()+AudioServer.get_time_to_next_mix()
		var grace=clampf(period*4.+AudioServer.get_output_latency(),.105,.28)
		_exit_deadline_ms=Time.get_ticks_msec()+ceili(1000.*grace)
	while is_inside_tree() and Time.get_ticks_msec()<_exit_deadline_ms:
		await get_tree().process_frame

func _exit_tree():
	stop_all()

func _notification(event):
	if event==NOTIFICATION_APPLICATION_PAUSED or event==NOTIFICATION_WM_CLOSE_REQUEST:
		hidden=true
		stop_all()
	elif event==NOTIFICATION_APPLICATION_RESUMED and not _exit_deadline_ms: hidden=false

# The long landfall breaker uses the ordinary effect pool. It must
# leave with the shore, even when paused during the first few seconds.
func _cut_motion():
	if is_instance_valid(postal):postal.stop_all()
	for source in grounds:source.stop()
	for player in pool:
		if not player.playing:continue
		var clip=player.stream
		if clip==sounds.step or clip==sounds.grip or clip==sounds.surf or (clip!=null and (clip.resource_name.begins_with("heel_") or clip.resource_name.begins_with("step_") or clip.resource_name.begins_with("climb_"))):
			player.stop()

# Match the single-player physics gate. A frozen running pose in a
# backpack or pause screen must not drive an endless footstep loop.
func _paused(j)->bool:
	if not j.running:return false
	var app=get_parent()
	if app==null or not ("ui" in app) or app.ui==null:return false
	return not app.ui.live() and j.photo_left<=0. and not j.lan.online()

func tick(dt,j):
	if hidden or not score_ready: return
	if voices:voices.tick(dt)
	var music=book.prefs.get("music",true)
	var paused=_paused(j)
	if _on_trip and not j.running:_cut_motion()
	_on_trip=j.running
	environment.tick(dt,j,music,book.prefs.sound and not paused)
	if postal!=null: postal.tick(dt,j,book.prefs.sound and not paused)
	var want_score=music and (not j.running or j.aboard and j.photo_left<=0)
	if want_score:
		if not score.playing:
			score.volume_db=-38.0
			score.play()
		var level=-16.8 if not j.running else -20.0
		if j.running and j.r.in_museum(j.me.p): level=-23.2
		score.volume_db=move_toward(score.volume_db,level,dt*18.0)
	elif score.playing:
		score.volume_db-=dt*28
		if score.volume_db< -51.0: score.stop()
	if not book.prefs.sound:
		if not muted:
			for source in grounds:source.stop()
			air.stop()
			for player in pool: player.stop()
		muted=true
		return
	muted=false
	if paused:
		if not _held:
			_held=true
			air.stop()
			air.volume_db=-49.
			interval=.16
			_cut_motion()
		return
	_held=false
	if not air.playing: air.play()
	var volume=-36.0
	if j.running:
		var st=j.me.state
		if st in ["run","carry","climb"]:
			interval-=dt
			if interval<=0:
				play("step" if st!="climb" else "grip")
				interval=0.265 if st!="climb" else 0.405
		var breeze=j.r.wind(j.clock)
		if not j.aboard:breeze=preload("res://lee_air.gd").flow(j.r,j.me.p+Vector3.UP*.95,breeze)
		volume=-31.0+absf(breeze)*3.4+(6 if st=="glide" else 0)
		if j.aboard and j.r.in_museum(j.me.p): volume=-46.0
		elif not j.aboard:
			if j.r.biome==0 and j.me.p.z> -48: volume+=2.0
			volume=minf(volume,-22.)-environment.air_drop
	air.volume_db=lerpf(air.volume_db,volume,1.0-exp(-3.0*dt))
