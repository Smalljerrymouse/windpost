extends Node
## 4-Layer Spatial Environmental Soundscape for Windpost (11 Biomes)
## Layer 1: Lazy-loaded per-zone OGG distant ambience bed (equal-power crossfade)
## Layer 2: 3D spatial local loops bound to real scene objects (campfire, cave drip, vents, cables, pulley)
## Layer 3: 3D spatial biome random detail events + distance-delayed thunder + quiet breathing pauses
## Occlusion & Cave Muffler: Dynamic low-pass bus filter + throttled rock-wall occlusion check
## Mobile Optimization: Lazy stream unload on zone change, capped 3D voice pools (Low vs High quality)

const EvBank=preload("res://audio_env/env_events_bank.gd")
const OFF=-58.0

const ZONE_BEDS=[
	"res://audio_env/amb_00_coast.ogg",
	"res://audio_env/amb_01_cliff.ogg",
	"res://audio_env/amb_02_rain.ogg",
	"res://audio_env/amb_03_ice.ogg",
	"res://audio_env/amb_04_night.ogg",
	"res://audio_env/amb_05_summit.ogg",
	"res://audio_env/amb_06_archipelago.ogg",
	"res://audio_env/amb_07_desert.ogg",
	"res://audio_env/amb_08_fungi.ogg",
	"res://audio_env/amb_09_lava.ogg",
	"res://audio_env/amb_10_storm.ogg"
]

const ZONE_EVENTS=[
	["z0_gull","z0_palm","z0_shell"],
	["z1_eagle","z1_scree","z1_creak"],
	["z2_frog","z2_leaf_rain","z2_vine"],
	["z3_whale","z3_ice_crack","z3_snow_gust"],
	["z4_lantern","z4_cricket","z4_echo"],
	["z5_flock","z5_flag","z5_gust"],
	["z6_surge","z6_spray","z6_cavity"],
	["z7_sand_scrape","z7_thermal_pop","z7_dust_whirl"],
	["z8_trunk_creak","z8_cap_boing","z8_spore"],
	["z9_magma_pop","z9_rock_snap","z9_ember"],
	["z10_thunder_far","z10_thunder_near","z10_charge"]
]

const LOCAL_PATHS={
	"campfire":"res://audio_env/loc_campfire.ogg",
	"cave_drip":"res://audio_env/loc_cave_drip.ogg",
	"vent":"res://audio_env/loc_vent_steam.ogg",
	"cable_wind":"res://audio_env/loc_flag_cable.ogg",
	"pulley":"res://audio_env/loc_pulley_loop.ogg"
}

var _bed_players:Array=[]
var _bed_cur=0
var _bed_level=OFF
var _bed_len=0.0
var _bed_zone=-1
var _bed_stream:AudioStream=null

var _local_streams={}
var _local_slots:Array=[] # [{player:AudioStreamPlayer3D, tag:String, level:float, target:float, occluded:bool}]
var _event_slots:Array=[] # [AudioStreamPlayer3D]
var _ev_cache={}

var _rng=RandomNumberGenerator.new()
var _next_event=0.0
var _seen_clock=-1.
var _ev_cool={}
var _pending_thunder:Array=[] # [{at:float, pos:Vector3, near:bool, db:float}]
var _occ_poll=0.0
var _low_mode=false
var _bus_world="Master"
var _bus_close="Master"
var _lp_effect:AudioEffectLowPassFilter=null
var _lp_cutoff=18500.0
var _diag_occluded=0
var _diag_events_fired=0
var _diag_zone=-1

func _init():
	_rng.seed=20261231
	_setup_buses()
	for i in 2:
		var p=AudioStreamPlayer.new()
		p.bus=_bus_world
		p.volume_db=-80.0
		add_child(p)
		_bed_players.append(p)
	for i in 4:
		var sp=AudioStreamPlayer3D.new()
		sp.bus=_bus_world
		sp.unit_size=4.5
		sp.max_distance=28.0
		sp.attenuation_model=AudioStreamPlayer3D.ATTENUATION_INVERSE_DISTANCE
		sp.volume_db=-80.0
		add_child(sp)
		_local_slots.append({"player":sp,"tag":"","level":OFF,"target":OFF,"occluded":false})
	for i in 4:
		var ep=AudioStreamPlayer3D.new()
		ep.bus=_bus_world
		ep.unit_size=6.5
		ep.max_distance=46.0
		ep.attenuation_model=AudioStreamPlayer3D.ATTENUATION_INVERSE_DISTANCE
		ep.volume_db=-80.0
		add_child(ep)
		_event_slots.append(ep)

func _setup_buses():
	if DisplayServer.get_name()=="headless": return
	var idx_w=AudioServer.get_bus_index("EnvWorld")
	if idx_w<0:
		idx_w=AudioServer.bus_count
		AudioServer.add_bus(idx_w)
		AudioServer.set_bus_name(idx_w,"EnvWorld")
		AudioServer.set_bus_send(idx_w,"Master")
		_lp_effect=AudioEffectLowPassFilter.new()
		_lp_effect.cutoff_hz=18500.0
		_lp_effect.resonance=0.55
		AudioServer.add_bus_effect(idx_w,_lp_effect)
	else:
		if AudioServer.get_bus_effect_count(idx_w)>0 and AudioServer.get_bus_effect(idx_w,0) is AudioEffectLowPassFilter:
			_lp_effect=AudioServer.get_bus_effect(idx_w,0)
	_bus_world="EnvWorld"
	var idx_c=AudioServer.get_bus_index("EnvClose")
	if idx_c<0:
		idx_c=AudioServer.bus_count
		AudioServer.add_bus(idx_c)
		AudioServer.set_bus_name(idx_c,"EnvClose")
		AudioServer.set_bus_send(idx_c,"Master")
	_bus_close="EnvClose"

func _load_zone_bed(zone:int):
	if zone==_bed_zone: return
	for p in _bed_players:
		p.stop()
		p.stream=null
	_bed_stream=null
	_bed_level=OFF
	_bed_cur=0
	_bed_len=0.0
	_bed_zone=zone
	_ev_cache.clear()
	_ev_cool.clear()
	_pending_thunder.clear()
	if zone<0 or zone>=ZONE_BEDS.size(): return
	var path:String=ZONE_BEDS[zone]
	if ResourceLoader.exists(path):
		_bed_stream=load(path)
		if _bed_stream!=null:
			_bed_len=_bed_stream.get_length()
			for p in _bed_players:
				p.stream=_bed_stream

func _get_local_stream(tag:String)->AudioStream:
	if _local_streams.has(tag): return _local_streams[tag]
	if not LOCAL_PATHS.has(tag): return null
	var path:String=LOCAL_PATHS[tag]
	if not ResourceLoader.exists(path): return null
	var st=load(path)
	if st!=null and "loop" in st: st.loop=true
	_local_streams[tag]=st
	return st

func _get_event_clip(key:String)->AudioStreamWAV:
	if _ev_cache.has(key): return _ev_cache[key]
	if not EvBank.SPANS.has(key): return null
	var span:Vector2i=EvBank.SPANS[key]
	var src=EvBank.WAV
	if src==null or src.data.size()<span.y: return null
	var clip=AudioStreamWAV.new()
	clip.resource_name=key
	clip.format=src.format
	clip.mix_rate=src.mix_rate
	clip.data=src.data.slice(span.x,span.y)
	_ev_cache[key]=clip
	return clip

func stop_all():
	for p in _bed_players: p.stop()
	_bed_level=OFF
	for s in _local_slots:
		s.player.stop()
		s.level=OFF
		s.target=OFF
		s.tag=""
		s.occluded=false
	for e in _event_slots: e.stop()
	_pending_thunder.clear()

func unload_unused():
	stop_all()
	_load_zone_bed(-1)
	_local_streams.clear()

func _mix_bed(dt:float,target:float):
	if _bed_stream==null or _bed_len<=0.2: return
	if _bed_level<=OFF and target<=OFF: return
	_bed_level=move_toward(_bed_level,target,(16.0 if target>_bed_level else 20.0)*dt)
	if _bed_level<=OFF:
		for p in _bed_players: p.stop()
		return
	var head:AudioStreamPlayer=_bed_players[_bed_cur]
	var tail:AudioStreamPlayer=_bed_players[1-_bed_cur]
	var overlap=1.15
	if not head.playing:
		head.volume_db=-70.0
		head.play()
	if not tail.playing and _bed_len-head.get_playback_position()<overlap+0.08:
		_bed_cur=1-_bed_cur
		tail=head
		head=_bed_players[_bed_cur]
		head.volume_db=-80.0
		head.play()
	if not tail.playing:
		head.volume_db=_bed_level
		return
	var ratio=clampf((_bed_len-tail.get_playback_position()-0.08)/overlap,0.0,1.0)
	head.volume_db=_bed_level+linear_to_db(maxf(0.0001,cos(ratio*PI*0.5)))
	tail.volume_db=_bed_level+linear_to_db(maxf(0.0001,sin(ratio*PI*0.5)))
	if ratio<=0.0: tail.stop()

func _set_local_slot(idx:int,tag:String,pos:Vector3,target_db:float,bus_name:String,dt:float,r,ear:Vector3,check_occ:bool):
	if idx>=_local_slots.size(): return
	var slot=_local_slots[idx]
	var sp:AudioStreamPlayer3D=slot.player
	if tag=="" or target_db<=OFF:
		slot.target=OFF
		slot.level=move_toward(slot.level,OFF,26.0*dt)
		if slot.level<=OFF:
			if sp.playing: sp.stop()
			slot.tag=""
		else:
			sp.volume_db=slot.level
		return
	if slot.tag!=tag:
		slot.occluded=false
		sp.stop()
		sp.stream=_get_local_stream(tag)
		sp.bus=bus_name
		slot.tag=tag
		slot.level=OFF
	sp.global_position=pos
	# On non-poll frames retain the last answer. Clearing it every frame
	# produced a brief dip in volume at each obstruction check.
	if check_occ:
		slot.occluded=r!=null and ear.distance_squared_to(pos)>6.25 and (r.camera_blocked(ear.lerp(pos,0.45)) or r.camera_blocked(ear.lerp(pos,0.72)))
	var eff_db=target_db-(9.5 if slot.occluded else 0.0)
	slot.target=eff_db
	slot.level=move_toward(slot.level,eff_db,(18.0 if eff_db>slot.level else 22.0)*dt)
	if slot.level>OFF:
		if not sp.playing and sp.stream!=null: sp.play()
		sp.volume_db=slot.level

func _update_locals(dt:float,j,r,p,inside:bool,shelter:bool,soften:float):
	var max_locals=2 if _low_mode else 4
	var ear=p.p+Vector3.UP*1.3
	_occ_poll-=dt
	var do_occ=_occ_poll<=0.0
	if do_occ: _occ_poll=0.18 if _low_mode else 0.12
	var candidates:Array=[]

	# 1) Campfire / stove bound to real camp location
	if j.dispatch!=null and not j.dispatch.bait.kitchen.fires.is_empty():
		var hearth=Vector3.INF
		var gap=22.*22.
		for at in j.dispatch.bait.kitchen.fires:
			var dd=at.distance_squared_to(p.p)
			if dd<gap:
				hearth=at
				gap=dd
		if hearth.is_finite():candidates.append(["campfire",hearth+Vector3.UP*.51,-14.5-soften,_bus_close,true])
	elif r.get("camps")!=null and r.camps is Array:
		var best_d=22.0*22.0
		var best_c=Vector3.ZERO
		var found=false
		for c in r.camps:
			var cp:Vector3=c.p if c is Dictionary and c.has("p") else (c if c is Vector3 else Vector3.ZERO)
			var d=cp.distance_squared_to(p.p)
			if d<best_d:
				best_d=d; best_c=cp; found=true
		if found:
			candidates.append(["campfire",best_c+Vector3.UP*0.5,-14.5-soften,_bus_close,true])

	# 2) Cave / overhang drip (crisp and close when sheltered/inside, especially in rain/archipelago/fungi)
	if inside or shelter:
		var drip_db=-19.0 if (r.weather in [2,9] or r.zone in [2,6,8]) else -24.5
		candidates.append(["cave_drip",ear+Vector3(0.8,1.1,-0.9),drip_db-soften,_bus_close,false])

	# 3) Active postal zip-line pulley whirr
	if j.cables!=null and j.cables.riding:
		candidates.append(["pulley",ear+Vector3.UP*1.4,-15.0,_bus_close,false])

	# 4) Geothermal vent / steam in lava/cliff/desert zones
	if not _low_mode or candidates.size()<max_locals:
		if r.zone in [9,1,7] and r.get("squalls")!=null and r.squalls is Array and not r.squalls.is_empty():
			var bd=26.0*26.0
			var bp=Vector3.ZERO
			var ok=false
			for sq in r.squalls:
				var d=sq.p.distance_squared_to(p.p)
				if d<bd: bd=d; bp=sq.p; ok=true
			if ok:
				candidates.append(["vent",bp,-16.5-soften,_bus_world,true])

	# 5) Wind-driven postal cable / summit banner
	var wind_mag=absf(r.wind(j.clock))
	if wind_mag>0.55 and j.cables!=null and not j.cables.list.is_empty():
		var bd=24.0*24.0
		var bp=Vector3.ZERO
		var ok=false
		for c in j.cables.list:
			var mid:Vector3=c.a.lerp(c.b,0.5)+Vector3.UP*2.2
			var d=mid.distance_squared_to(p.p)
			if d<bd: bd=d; bp=mid; ok=true
		if ok:
			var wdb=lerpf(-28.0,-16.0,clampf((wind_mag-0.55)/2.2,0.0,1.0))
			candidates.append(["cable_wind",bp,wdb-soften,_bus_world,true])

	_diag_occluded=0
	for i in _local_slots.size():
		if i<mini(max_locals,candidates.size()):
			var item=candidates[i]
			_set_local_slot(i,item[0],item[1],item[2],item[3],dt,r,ear,do_occ and item[4])
			if _local_slots[i].occluded: _diag_occluded+=1
		else:
			_set_local_slot(i,"",Vector3.ZERO,OFF,_bus_world,dt,r,ear,false)

func _fire_event(key:String,pos:Vector3,db:float,pitch:float,r,ear:Vector3,bus_name:String):
	var max_ev=2 if _low_mode else 4
	var clip=_get_event_clip(key)
	if clip==null: return
	for i in max_ev:
		var ep:AudioStreamPlayer3D=_event_slots[i]
		if ep.playing: continue
		var occ=false
		if r!=null and ear.distance_squared_to(pos)>16.0:
			occ=r.camera_blocked(ear.lerp(pos,0.5))
		ep.bus=bus_name
		ep.global_position=pos
		ep.stream=clip
		ep.volume_db=db-(8.0 if occ else 0.0)
		ep.pitch_scale=pitch
		ep.play()
		_diag_events_fired+=1
		return

func schedule_thunder(now:float,origin:Vector3,ear:Vector3):
	var dist=origin.distance_to(ear)
	# Physical speed-of-sound delay scaled for mountain distances (0.45s..3.1s)
	var delay=clampf(dist/22.0,0.45,3.1)
	var near=dist<24.0
	var db=lerpf(-13.0,-23.0,clampf(dist/55.0,0.0,1.0))
	_pending_thunder.append({"at":now+delay,"pos":origin,"near":near,"db":db})

func _update_events(dt:float,j,r,p,inside:bool,soften:float):
	var now=j.clock
	var ear=p.p+Vector3.UP*1.3
	# Process distance-delayed thunder
	var i=_pending_thunder.size()-1
	while i>=0:
		if now>=_pending_thunder[i].at:
			var th=_pending_thunder[i]
			_pending_thunder.remove_at(i)
			_fire_event("z10_thunder_near" if th.near else "z10_thunder_far",th.pos,th.db-soften,_rng.randf_range(0.92,1.06),r,ear,_bus_world)
		i-=1

	if now<_next_event: return
	var z=clampi(r.zone,0,ZONE_EVENTS.size()-1)
	var list:Array=ZONE_EVENTS[z]
	# Intentional quiet breathing room: 22% chance to leave a serene calm gap
	if _rng.randf()<0.22:
		_next_event=now+_rng.randf_range(12.0,20.0)
		return
	var pick=list[_rng.randi_range(0,list.size()-1)]
	if now<_ev_cool.get(pick,-1.0):
		_next_event=now+2.5
		return
	_ev_cool[pick]=now+_rng.randf_range(9.0,18.0)

	# Random plausible 3D spatial position around player
	var angle=_rng.randf_range(0.0,TAU)
	var dist=_rng.randf_range(9.0,26.0)
	var elev=_rng.randf_range(-1.5,8.0)
	if pick in ["z0_gull","z1_eagle","z5_flock","z10_thunder_far"]:
		elev=_rng.randf_range(8.0,18.0)
		dist=_rng.randf_range(16.0,34.0)
	var pos=ear+Vector3(cos(angle)*dist,elev,sin(angle)*dist)

	# Zone 10 / storm weather uses physical distance-delayed thunder
	if pick in ["z10_thunder_far","z10_thunder_near"]:
		schedule_thunder(now,pos,ear)
	else:
		var base_db=_rng.randf_range(-21.0,-15.5)-soften-(6.0 if inside else 0.0)
		_fire_event(pick,pos,base_db,_rng.randf_range(0.93,1.08),r,ear,_bus_world)

	var lo_gap=8.0 if _low_mode else 4.8
	var hi_gap=18.5 if _low_mode else 12.5
	_next_event=now+_rng.randf_range(lo_gap,hi_gap)

func tick(dt:float,j,sound:bool):
	var active=j.running and not j.aboard and sound
	if not active:
		if _bed_level>OFF or _diag_zone!=-1:
			stop_all()
			_diag_zone=-1
		return
	_low_mode=bool(j.book.prefs.low)
	var r=j.r
	var p=j.me
	var z=clampi(r.zone,0,ZONE_BEDS.size()-1)
	# Replaying the coast may reuse the same bed, but never the last
	# voyage's clock. Discard scheduled thunder and 3D tails at the cut.
	if z!=_bed_zone or j.clock+.075<_seen_clock or _diag_zone<0:
		stop_all()
		_load_zone_bed(z)
		_ev_cool.clear()
		_next_event=j.clock+_rng.randf_range(2.2,5.0)
	_seen_clock=j.clock
	_diag_zone=z

	var inside=r.roof(p.p)<5000.0
	var shelter=r.living!=null and p.under_ledge
	var soften=0.0
	if p.did_finish: soften=8.5
	elif p.lost or p.down>0.0: soften=7.5

	# Smooth low-pass muffling when entering caves / overhangs during rain or wind
	var target_cut=18500.0
	if inside: target_cut=950.0
	elif shelter: target_cut=2900.0
	elif p.climate_cover in [0,1,2,3,4,6]: target_cut=6800.0
	_lp_cutoff=lerpf(_lp_cutoff,target_cut,1.0-exp(-4.5*dt))
	if _lp_effect!=null:
		_lp_effect.cutoff_hz=_lp_cutoff

	# Altitude curve: lowland ambience recedes as player climbs high; summit settles into calm
	var peak=maxf(28.0,float(r.peak))
	var alt_frac=clampf(p.p.y/peak,0.0,1.0)
	var alt_drop=alt_frac*4.5 if z!=5 else 0.0
	var wind_boost=clampf(absf(r.wind(j.clock))*1.1,0.0,3.2)
	var bed_db=-22.5-alt_drop+wind_boost-soften-(5.0 if inside else (2.5 if shelter else 0.0))
	_mix_bed(dt,maxf(OFF,bed_db))
	_update_locals(dt,j,r,p,inside,shelter,soften)
	if not p.did_finish and not p.lost and p.down<=0.0:
		_update_events(dt,j,r,p,inside,soften)

func get_diagnostics()->Dictionary:
	var playing_bed=0
	for p in _bed_players:
		if p.playing: playing_bed+=1
	var playing_loc=0
	for s in _local_slots:
		if s.player.playing: playing_loc+=1
	var playing_ev=0
	for e in _event_slots:
		if e.playing: playing_ev+=1
	return {
		"zone":_bed_zone,
		"bed_path":ZONE_BEDS[_bed_zone] if _bed_zone>=0 and _bed_zone<ZONE_BEDS.size() else "",
		"bed_loaded":_bed_stream!=null,
		"playing_bed":playing_bed,
		"playing_local_3d":playing_loc,
		"playing_event_3d":playing_ev,
		"lp_cutoff_hz":roundi(_lp_cutoff),
		"occluded_locals":_diag_occluded,
		"events_fired":_diag_events_fired,
		"low_mode":_low_mode
	}
