extends Node

# All clips are the game's imported recordings. Two readers overlap the
# ends of each environmental bed. The weather, route and spot effects can
# change while the recording is in the middle of its own cross-fade.
const RAIN=preload("res://canopy.ogg")
const SNOW=preload("res://snowfall.ogg")
const CREEK=preload("res://springwater.ogg")
const STEAM=preload("res://thermal.ogg")
const THUNDER=preload("res://stormfall.ogg")
const ENDING=preload("res://final_delivery.ogg")
const OFF=-58.0

class Bed:
	var readers:Array=[]
	var current=0
	var level=-58.0
	var length=0.
	var overlap=1.
	func _init(owner_node:Node,clip:AudioStream,width:float):
		length=clip.get_length()
		overlap=width
		for i in 2:
			var player=AudioStreamPlayer.new()
			player.stream=clip
			player.volume_db=-80.
			owner_node.add_child(player)
			readers.append(player)
	func stop():
		for voice in readers: voice.stop()
		level=-58.
		current=0
	func mix(dt:float,target:float):
		if level<=-58. and target<=-58.:return
		level=move_toward(level,target,(18. if target>level else 22.)*dt)
		if level<=-58.:
			stop()
			return
		var head=readers[current]
		var tail=readers[1-current]
		if not head.playing:
			head.volume_db=-70.
			head.play()
		# End the outgoing reader just before the Ogg boundary, even if
		# the last PCM sample isn't at zero. Never change the shared resource.
		if not tail.playing and length-head.get_playback_position()<overlap+0.08:
			current=1-current
			tail=head
			head=readers[current]
			head.volume_db=-80.
			head.play()
		if not tail.playing:
			head.volume_db=level
			return
		var ratio=clampf((length-tail.get_playback_position()-0.08)/overlap,0.,1.)
		head.volume_db=level+linear_to_db(maxf(0.0001,cos(ratio*PI*0.5)))
		tail.volume_db=level+linear_to_db(maxf(0.0001,sin(ratio*PI*0.5)))
		if ratio<=0.:tail.stop()

var nature=preload("res://nature_foley.gd").new()
var env_audio=preload("res://env_audio.gd").new()
var rain:Bed
var snow:Bed
var creek:Bed
var steam:Bed
var thunder:AudioStreamPlayer
var alert:AudioStreamPlayer
var finale:AudioStreamPlayer
var air_drop=0.
var _region=0
var _next_thunder=0.
var _next_alert=0.
var _last_thunder=-100.
var _seen={}
var _rng=RandomNumberGenerator.new()
var _arrival=false
var _summit=0
var _resume=-1.
var _muted=false

func _voice(clip:AudioStream)->AudioStreamPlayer:
	var player=AudioStreamPlayer.new()
	player.stream=clip
	add_child(player)
	return player

func _init():
	add_child(nature)
	add_child(env_audio)
	rain=Bed.new(self,RAIN,1.05)
	snow=Bed.new(self,SNOW,1.42)
	creek=Bed.new(self,CREEK,0.83)
	steam=Bed.new(self,STEAM,1.04)
	for bed in [rain,snow,steam]:
		for rd in bed.readers: rd.bus=env_audio._bus_world
	for rd in creek.readers: rd.bus=env_audio._bus_close
	thunder=_voice(THUNDER)
	thunder.bus=env_audio._bus_world
	alert=_voice(STEAM)
	alert.bus=env_audio._bus_world
	finale=_voice(ENDING)

# Journey sends this only at a new summit, never on a restored result page.
# The next tick checks the actual route before starting a non-looping score.
func arrival():
	_arrival=true

func _hold_score():
	if not finale.playing:return
	var progress=finale.get_playback_position()
	if _summit!=0 and progress<ENDING.get_length()-0.15:_resume=progress
	finale.stop()

func _mix_score(dt:float,arrived:bool,music:bool):
	if not arrived:
		_summit=0
		_resume=-1.
	elif _arrival and _summit!=_region:
		_summit=_region
		_resume=0.
	_arrival=false
	if not music:
		_hold_score()
		return
	if _resume>=0. and _summit==_region:
		finale.volume_db=-42.
		finale.play(_resume)
		_resume=-1.
	if not finale.playing:return
	if _summit!=0 and _summit==_region:
		# This recording is about 4 dB hotter than the menu waltz.
		finale.volume_db=move_toward(finale.volume_db,-20.8,dt*28.)
	else:
		finale.volume_db-=dt*31.
		if finale.volume_db<=-54.:finale.stop()

func _stop_world():
	nature.silence()
	env_audio.stop_all()
	for bed in [rain,snow,creek,steam]:bed.stop()
	thunder.stop()
	alert.stop()
	_muted=true

func stop_all():
	_hold_score()
	_stop_world()

func _change_region(key:int,j):
	thunder.stop()
	alert.stop()
	_region=key
	_seen.clear()
	_next_alert=0.
	_last_thunder=-100.
	if key!=0:
		_rng.seed=j.r.terrain_seed*83+j.r.stage*17
		_next_thunder=j.r.live_time+_rng.randf_range(10.,19.)

func _rumble(time:float,db:float,offset:float):
	thunder.volume_db=db
	thunder.play(offset)
	_last_thunder=time
	_next_thunder=time+_rng.randf_range(25.,43.)

func _warn(r,p):
	if p.rope>=0 or p.climate_cover in [0,1,2,3,4,5,6] or p.climate_guard>0.:return
	var now=r.live_time
	var nearest=INF
	var kind=-1
	var seconds=0.
	for i in r.squalls.size():
		var cell=r.squalls[i]
		var delta=p.p-cell.p
		if absf(delta.z)>7.5 or absf(delta.y)>4.5:continue
		var reach=cell.radius+4.6
		var d=delta.x*delta.x+delta.z*delta.z
		if d>reach*reach:continue
		var phase=r.storm_phase(cell)
		if phase<0.755 or phase>=0.96:continue
		var cycle=floori(now/9.+cell.phase)
		if _seen.get(i,-999)==cycle:continue
		_seen[i]=cycle
		if d>=nearest:continue
		nearest=d
		kind=cell.kind
		seconds=maxf(0.,(0.82-phase)*9.)
	if kind<0 or now<_next_alert:return
	# The strike is about half a second into the recording. For other
	# cells use the short bubble burst near the end of the thermal clip.
	_next_alert=now+4.4
	var away=clampf((sqrt(nearest)-1.)/5.8,0.,1.)
	if kind==2 and now-_last_thunder>=20. and not thunder.playing:
		_rumble(now,lerpf(-19.,-25.,away),maxf(0.,0.47-seconds))
	else:
		alert.volume_db=lerpf(-17.,-23.,away)
		alert.play(11.84-maxf(0.12,seconds))

func _spots(dt:float,r,p,quiet:bool):
	if alert.playing and STEAM.get_length()-alert.get_playback_position()<0.17:
		alert.volume_db-=dt*200.
	if quiet or r==null:
		for player in [thunder,alert]:
			if player.playing:
				player.volume_db-=dt*34.
				if player.volume_db< -52.:player.stop()
		return
	_warn(r,p)
	if r.weather!=9 or thunder.playing or r.live_time<_next_thunder:return
	if r.live_time<_next_alert or p.climate_cover in [4,5,6]:return
	_rumble(r.live_time,_rng.randf_range(-27.,-23.),0.)

func tick(dt:float,j,music:bool,sound:bool):
	dt=clampf(dt,0.,0.12)
	var active=j.running and not j.aboard
	var r=j.r if active else null
	var p=j.me if active else null
	var key=r.get_instance_id() if active else 0
	if key!=_region:_change_region(key,j)
	_mix_score(dt,active and r.biome==5 and p.did_finish and j.earned_leg,music)
	air_drop=0.
	if not sound:
		if not _muted:_stop_world()
		return
	_muted=false
	nature.tick(j)
	env_audio.tick(dt,j,sound)
	var rain_db=OFF
	var snow_db=OFF
	var creek_db=OFF
	var steam_db=OFF
	var soften=0.
	var quiet=true
	var pool_db=OFF
	if active:
		var inside=r.roof(p.p)<5000.
		var rescue=p.lost or p.down>0.
		quiet=inside or rescue or p.did_finish or p.carried_by!=0 or p.assist_time>0.
		if p.did_finish:soften=9.
		elif rescue:soften=8.
		elif p.state in ["reach","pulled","carry","sit"]:soften=4.
		var solo=r.living!=null
		var shelter=solo and p.under_ledge
		var storm=solo and r.living.mood==3 and r.weather in [1,2,5,8,9]
		var wind_cut=9.8 if shelter else (6.8 if inside else 0.)
		if p.climate_cover in [0,1,2,3,4,6]:wind_cut=maxf(2.4,wind_cut)
		air_drop=soften+wind_cut-(1.4 if storm else 0.)
		pool_db=nature.water_db-soften
		var climate=r.weather
		var zone=r.zone
		if climate==2:rain_db=-20.5
		elif climate==9:rain_db=-22.5
		if climate==5:snow_db=-28.5
		elif zone==3:snow_db=-35.5
		if p.climate_cover in [2,3]:creek_db=-19.5
		elif zone in [2,8]:
			creek_db=-23.5 if climate in [2,7,9] else -19.
			if solo and p.water<.02 and p.basin_time<.02:creek_db-=10.
		elif not solo and zone in [0,6] and p.p.y>13.:creek_db=-26.
		if zone==9:steam_db=-19. if climate==8 else -22.5
		elif p.climate_cover==2:steam_db=-23.
		elif zone in [1,7] and climate==6:steam_db=-27.5
		if storm:
			if rain_db>OFF:rain_db+=1.65
			if snow_db>OFF:snow_db+=1.45
		if inside:soften+=10.5 if shelter else 9.
		elif shelter:soften+=6.5
		elif p.climate_cover in [0,1,2,3,4,6]:soften+=3.
		if p.climate_cover==1:rain_db-=4.6
		if maxf(maxf(rain_db,snow_db),maxf(creek_db,steam_db))>OFF:air_drop+=2.
	rain.mix(dt,maxf(OFF,rain_db-soften))
	snow.mix(dt,maxf(OFF,snow_db-soften))
	# A drip in this alcove stays close even when outside rain is muffled.
	creek.mix(dt,maxf(OFF,maxf(pool_db,creek_db-soften)))
	steam.mix(dt,maxf(OFF,steam_db-soften))
	_spots(dt,r,p,quiet)
