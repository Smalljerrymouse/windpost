extends Node
## Layer 4: Postal Exclusive SFX, 6-Surface Footsteps, Climbing/Breath & 3D Multiplayer Spatial Audio
## Deduplicates simultaneous events and enforces mobile-safe voice budgets.

const Bank=preload("res://audio_env/postal_foley_bank.gd")

var _cache={}
var _rng=RandomNumberGenerator.new()
var _dedup={} # key -> last_ms
var _step_idx=0
var _grip_idx=0
var _bag_timer=0.0
var _strain_timer=0.0
var _breath_timer=0.0
var _chick_timer=0.0
var _was_riding=false
var _peer_state={} # peer_id -> {down:bool, state:String, p:Vector3}
var _peer_players:Array=[] # [AudioStreamPlayer3D]
var _local_players:Array=[] # [AudioStreamPlayer]
var _diag_dedup_blocked=0
var _diag_peer_events=0
var _audible=false

func _init():
	_rng.seed=198705
	for i in 4:
		var p=AudioStreamPlayer.new()
		add_child(p)
		_local_players.append(p)
	for i in 4:
		var sp=AudioStreamPlayer3D.new()
		sp.unit_size=4.5
		sp.max_distance=30.0
		sp.attenuation_model=AudioStreamPlayer3D.ATTENUATION_INVERSE_DISTANCE
		add_child(sp)
		_peer_players.append(sp)

func _clip(key:String)->AudioStreamWAV:
	if _cache.has(key): return _cache[key]
	if not Bank.SPANS.has(key): return null
	var span:Vector2i=Bank.SPANS[key]
	var src=Bank.WAV
	if src==null or src.data.size()<span.y: return null
	var c=AudioStreamWAV.new()
	c.resource_name=key
	c.format=src.format
	c.mix_rate=src.mix_rate
	c.data=src.data.slice(span.x,span.y)
	_cache[key]=c
	return c

func _allow(key:String,cooldown_ms:int=160)->bool:
	var now=Time.get_ticks_msec()
	if now-_dedup.get(key,-9999)<cooldown_ms:
		_diag_dedup_blocked+=1
		return false
	_dedup[key]=now
	return true

func play_2d(key:String,db:float=-15.0,pitch_spread:float=0.06,cd_ms:int=140)->bool:
	if not _allow(key,cd_ms): return false
	var c=_clip(key)
	if c==null: return false
	_audible=true
	for p in _local_players:
		if not p.playing:
			p.stream=c
			p.volume_db=db
			p.pitch_scale=_rng.randf_range(1.0-pitch_spread,1.0+pitch_spread)
			p.play()
			return true
	return false

func play_3d(key:String,pos:Vector3,db:float=-12.0,low_mode:bool=false,cd_ms:int=180)->bool:
	if not _allow("3d_"+key,cd_ms): return false
	var c=_clip(key)
	if c==null: return false
	_audible=true
	var cap=2 if low_mode else 4
	for i in cap:
		var sp:AudioStreamPlayer3D=_peer_players[i]
		if not sp.playing:
			sp.global_position=pos
			sp.stream=c
			sp.volume_db=db
			sp.pitch_scale=_rng.randf_range(0.94,1.06)
			sp.play()
			_diag_peer_events+=1
			return true
	return false

func stop_all():
	for p in _local_players: p.stop()
	for sp in _peer_players: sp.stop()
	_was_riding=false
	_peer_state.clear()
	_audible=false

# 6-Surface Footstep Selector: wood, water, snow, sand, grass, rock (3 variants each)
func surface_for(j,pos:Vector3,is_local:bool=true)->String:
	if j.aboard: return "wood"
	var r=j.r
	var p=j.me
	if is_local and p.on_bridge: return "wood"
	if is_local and p.water>0.016: return "water"
	if r.zone==3: return "snow"
	if r.zone in [0,6,7]:
		if r.zone==7 or pos.z>-52.0 or pos.y<4.5: return "sand"
	if r.zone in [2,8]: return "grass"
	return "rock"

func footstep_clip(j)->AudioStreamWAV:
	if not j.running or j.me==null: return null
	var surf=surface_for(j,j.me.p,true)
	_step_idx=(_step_idx+1)%3
	return _clip("step_%s_%d"%[surf,_step_idx])

func climb_clip(j)->AudioStreamWAV:
	_grip_idx=(_grip_idx+1)%3
	if j.running and j.me!=null and j.me.stam<26.0 and _rng.randf()<0.28:
		return _clip("climb_slip_%d"%(_grip_idx%2))
	return _clip("climb_grip_%d"%_grip_idx)

# Intercept & enrich postal/animal events from foley.play(name)
func try_event(j,name:String)->bool:
	if j==null or not j.running: return false
	match name:
		"post_throw":
			return play_2d("mail_whoosh_%d"%_rng.randi_range(0,1),-13.5,0.08,160)
		"post_drop":
			var surf=surface_for(j,j.me.p,true)
			var land_key="bag_land_%s"%("rock" if surf=="grass" else surf)
			return play_2d(land_key,-12.5,0.07,180)
		"post_chime":
			return play_2d("chime_soft_%d"%_rng.randi_range(0,1),-14.0,0.05,220)
		"stamp":
			return play_2d("stamp_thump",-11.0,0.04,220)
		"parcel":
			return play_2d("mailbox_open" if _rng.randf()<0.5 else "mail_insert",-12.5,0.06,220)
		"nest_tap":
			return play_2d("chick_peck",-13.0,0.07,180)
		"nest_open":
			return play_2d("chick_flutter",-12.0,0.06,260)
		"nest_fed":
			return play_2d("chick_eat",-12.5,0.06,220)
		"nest_flight":
			return play_2d("chick_flutter",-11.5,0.08,260)
		"paw":
			return play_2d("animal_eat" if _rng.randf()<0.5 else "animal_spot",-15.0,0.07,350)
		"twig":
			return play_2d("animal_nest",-15.5,0.07,350)
	return false

func tick(dt:float,j,sound:bool):
	if not sound or not j.running or j.me==null:
		if _audible or not _peer_state.is_empty():stop_all()
		return
	_audible=true
	var p=j.me
	var low_mode=bool(j.book.prefs.low)

	# 1) Postal zip-line cable tension & arrival
	var riding=j.cables!=null and j.cables.riding
	if riding and not _was_riding:
		play_2d("cable_tight",-12.0,0.05,300)
	elif not riding and _was_riding:
		play_2d("cable_arrive",-11.5,0.05,300)
	_was_riding=riding

	# 2) Stamina-driven breathing feedback (subtle, rate-limited)
	if not j.aboard and p.down<=0.0 and not p.lost and not p.did_finish:
		_breath_timer-=dt
		if _breath_timer<=0.0:
			if p.stam<18.0:
				play_2d("breath_heavy",-18.5,0.06,1800)
				_breath_timer=_rng.randf_range(2.6,3.8)
			elif p.stam<36.0 and p.state in ["climb","run","carry"]:
				play_2d("breath_med",-22.5,0.05,2400)
				_breath_timer=_rng.randf_range(3.8,5.5)

	# 3) Running bag jingle / glass chime / special parcel environmental feedback
	if not j.aboard and j.dispatch!=null:
		var d=j.dispatch
		var k=d.active_kind()
		if k>0:
			if p.state in ["run","carry"] and not d.cast.away():
				_bag_timer-=dt
				if _bag_timer<=0.0:
					if k==3:
						play_2d("chime_soft_%d"%_rng.randi_range(0,1),-23.0,0.05,1200)
					else:
						play_2d("bag_jingle_%d"%_rng.randi_range(0,1),-24.5,0.08,1200)
					_bag_timer=_rng.randf_range(1.6,2.8)
			if d.strain>0.0:
				_strain_timer-=dt
				if _strain_timer<=0.0:
					if k==1: play_2d("blueprint_wet",-17.5,0.06,2400)
					elif k==2: play_2d("ice_melt" if _rng.randf()<0.6 else "ice_clink",-17.0,0.06,2400)
					elif k==3: play_2d("chime_soft_0",-17.0,0.05,2400)
					_strain_timer=_rng.randf_range(3.8,6.5)
			if k==4 and d.nest!=null and d.nest.hungry:
				_chick_timer-=dt
				if _chick_timer<=0.0:
					play_2d("chick_hungry",-17.5,0.06,4000)
					_chick_timer=_rng.randf_range(7.0,12.0)

	# 4) Multiplayer 3D spatialized teammate events (falls, jumps, footsteps, calls) with deduplication
	if j.lan!=null and j.lan.online():
		for pid in j.players:
			if pid==j.id: continue
			var peer=j.players[pid]
			if peer==null: continue
			var dist_sq=peer.p.distance_squared_to(p.p)
			# The pose packet uses a boolean and the compact 's' state.
			# Only genuine changes make sound. A rejoin isn't a landing.
			var old=_peer_state.get(pid)
			var travel=0.
			var near=dist_sq<=28.*28.
			if near and old!=null and old.near and not peer.lost:
				var dist=old.p.distance_to(peer.p)
				if peer.down and not old.down:
					play_3d("climb_slip_0",peer.p,-10.0,low_mode,260)
				elif not peer.down and dist<2.3:
					if peer.g>=0 and old.g<0 and old.vy< -2.7:
						var surf="wood" if peer.get("bridge",false) else surface_for(j,peer.p,false)
						play_3d("bag_land_%s"%("rock" if surf=="grass" else surf),peer.p,-14.,low_mode,200)
					elif peer.s=="climb" and old.s!="climb":
						play_3d("climb_grip_0",peer.p+Vector3.UP,-16.,low_mode,240)
					elif peer.g>=0 and peer.s in ["run","carry"] and dist_sq<12.*12.:
						travel=old.travel+dist
						if travel>1.29:
							var surf="wood" if peer.get("bridge",false) else surface_for(j,peer.p,false)
							play_3d("step_%s_%d"%[surf,_rng.randi_range(0,2)],peer.p,-20.,low_mode,195)
							travel=fmod(travel,1.29)
			_peer_state[pid]={"down":peer.down,"s":peer.s,"g":peer.g,"p":peer.p,"vy":peer.v.y,"travel":travel,"near":near and not peer.lost}
		for old_id in _peer_state.keys():
			if not j.players.has(old_id):_peer_state.erase(old_id)
	elif not _peer_state.is_empty():
		_peer_state.clear()

func get_diagnostics()->Dictionary:
	var active_2d=0
	for p in _local_players:
		if p.playing: active_2d+=1
	var active_3d=0
	for sp in _peer_players:
		if sp.playing: active_3d+=1
	return {
		"playing_postal_2d":active_2d,
		"playing_peer_3d":active_3d,
		"dedup_blocked":_diag_dedup_blocked,
		"peer_events":_diag_peer_events
	}
