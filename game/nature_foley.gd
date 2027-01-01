extends Node

# Three bounded one-shot lanes. No musical clock, global RNG, extra physics
# rays per frame, saved state or changes to gameplay. All times are seconds
# on the local route clock, which stops in a solo menu.
const Bank=preload("res://nature_foley_bank.gd")
const Field=preload("res://wildling_field.gd")
const CALLS=["crab","bee","frog","stoat","moth","swift","squid","lizard","rabbit","armadillo","squirrel"]
const CONTACT={
	"nf_wax":["wax",-19.,.54], "nf_leaf":["leaf",-20.,.76],
	"nf_fissure":["fissure",-14.6,.38], "nf_collapse":["collapse",-10.7,.5],
	"nf_brine":["brine",-18.,1.13], "nf_cap":["cap",-17.4,.56],
	"nf_quench":["quench",-16.1,.88], "nf_spark":["spark",-17.,3.5],
	"nf_drip":["drip",-18.4,.78]
}
const SURFACE=0
const LOCAL=1
const LIFT=2
const SPRAY=.65
const SWAY=.54
var players=[]
var water_db=-58.
var _streams={}
var _foot=0
var _rng=RandomNumberGenerator.new()
var _route=0
var _checked=-1.
var _poll=-1.
var _fresh=true
var _cool={}
var _heard=0
var _picked=0
var _rising=-1
var _obstructed_until=-1.
var _whisper_at=-1.

func _init():
	for i in 3:
		var reader=AudioStreamPlayer.new()
		add_child(reader)
		players.append(reader)

func _clip(key:String)->AudioStreamWAV:
	if _streams.has(key):return _streams[key]
	var span:Vector2i=Bank.SPANS[key]
	# Uncompressed mono import is intentional. Trim, normalise and lossy
	# compression must remain off so the byte spans keep their meaning.
	var source=Bank.WAV
	var pcm=source.data
	if source.format!=AudioStreamWAV.FORMAT_16_BITS or source.stereo or pcm.size()<span.y:return null
	var clip=AudioStreamWAV.new()
	clip.resource_name=key
	clip.format=source.format
	clip.mix_rate=source.mix_rate
	clip.data=pcm.slice(span.x,span.y)
	_streams[key]=clip
	return clip

func silence():
	for voice in players:voice.stop()
	water_db=-58.
	_poll=-1.
	_fresh=true
	_rising=-1
	_obstructed_until=-1.

func _enter(j)->bool:
	var active=j.running and not j.aboard and j.r.living!=null
	var key=j.r.living.get_instance_id() if active else 0
	if key!=_route or (active and j.clock+.05<_checked):
		silence()
		_route=key
		_foot=0
		for voice in players:voice.stream=null
		_streams.clear()
		_cool.clear()
		_heard=0
		_picked=0
		if active:
			_rng.seed=j.r.terrain_seed*65023+j.r.zone*1489
			_whisper_at=maxf(6.44,j.clock+2.31)
	if not active:return false
	_checked=j.clock
	return true

func _start(lane:int,key:String,t:float,level:float,gap:float,pitch=1.,offset=0.,priority=false)->bool:
	if t<_cool.get(key,-1.):return false
	var voice=players[lane]
	if voice.playing and not priority:
		# Foreground reactions can briefly interrupt the distant wash.
		var prior=voice.stream.resource_name
		if not ((lane==LOCAL and key!="wash" and prior=="wash") or (key=="jet" and prior=="ebb")):return false
	var clip=_clip(key)
	if clip==null:return false
	_cool[key]=t+gap
	voice.stream=clip
	voice.volume_db=level
	voice.pitch_scale=pitch
	voice.play(offset)
	return true

func contact(j,name_:String):
	if not _enter(j):return
	if name_=="nf_jet":
		var x=j.r.living
		if x.standing<0 or x.zone!=6 or x.standing==_rising:return
		var s=x.sites[x.standing]
		if x.rise(j.r,s,j.clock)>.53 and _can_lift(j,s):
			# Arriving mid-surge should only give the spray, never the
			# lead-in that would otherwise tell a climber to wait.
			_start(LIFT,"jet",j.clock,-17.5,.94,1.,SPRAY-.04)
		return
	if not CONTACT.has(name_):return
	var row=CONTACT[name_]
	if j.clock<_cool.get(row[0],-1.):return
	_start(SURFACE,row[0],j.clock,row[1],row[2],_rng.randf_range(.965,1.042),0.,name_=="nf_collapse")

# Only replace a step the original locomotion clock already requested.
# Raised props, bridges and cabin floors keep their ordinary contact.
func footstep(j)->AudioStreamWAV:
	if not j.running or j.aboard or j.r.living==null:return null
	var p=j.me
	if p.ground<0 or p.wall>=0 or p.on_bridge or p.rope>=0 or p.state not in ["run","carry"]:return null
	var r=j.r
	var water=r.living.get("springs")
	var surface=""
	if p.water>.016 or (water!=null and water.wet):
		surface="wet"
	elif r.zone==3 and (r.living.standing>=0 or p.climate_cover!=5):
		surface="snow"
	elif r.biome==0 and p.p.z> -51. and p.p.y<3.8 and absf(p.p.y-r.height_at(p.p.x,p.p.z))<.18:
		surface="sand"
	else:return null
	_foot=1-_foot
	return _clip("heel_"+surface+str(_foot))

func _water(r,x,p,weather:int):
	water_db=-58.
	var water=x.get("springs")
	if water==null:return
	var faces=water.get("fault")
	if water.springs.is_empty() and (faces==null or faces.falls.is_empty()):return
	var ear=p.p+Vector3.UP*1.25
	var range_=7.2
	var nearest=range_*range_
	var drop=ear
	var curtain=false
	for v in water.springs:
		if absf(v.p.z-ear.z)>7.2:continue
		# The source is the hanging column, not a map-wide creek. The
		# splash at the foot of a fall carries farther than falling drops.
		var source=v.p
		source.y=clampf(ear.y,v.p.y,v.q.y)
		var distance=source.distance_squared_to(ear)+.39*maxf(0.,source.y-v.p.y-1.)
		if distance<nearest:
			nearest=distance
			drop=source
	# A sheet of water radiates across its whole width. Use the measured
	# upper/lower edge of the closest lane, just like a parcel crossing.
	if faces!=null:
		for sheet in faces.falls:
			if absf(sheet.p.z-ear.z)>14.:continue
			var side=clampf((ear-sheet.p).dot(sheet.t),-sheet.half,sheet.half)
			var u=clampf(side/sheet.half*2.+2.,.0,3.9999)
			var i=floori(u)
			var low=lerpf(sheet.h[i][1],sheet.h[i+1][1],u-i)
			var high=lerpf(sheet.h[i][0],sheet.h[i+1][0],u-i)
			var source=sheet.p+sheet.t*side
			source.y=clampf(ear.y,low,high)
			var radius=10.2+sheet.half
			var d=source.distance_squared_to(ear)+.16*maxf(0.,source.y-low-1.)
			if d*range_*range_>=nearest*radius*radius:continue
			range_=radius
			nearest=d
			drop=source
			curtain=true
	if nearest>=range_*range_:return
	var strength=water.flux(x.zone,weather)
	var here=lerpf(-20.5,-16.3,strength)+(1.8 if curtain else .0)
	if nearest>2.56 and (r.camera_blocked(ear.lerp(drop,.38)) or r.camera_blocked(ear.lerp(drop,.68))):
		here-=10.5
	water_db=lerpf(here,-58.,smoothstep(.5,range_,sqrt(nearest)))

func _companions(j,t:float):
	var field=j.wildlings
	if field==null:return
	var changed=0 if _fresh else (field.mask&~_picked)
	_picked=field.mask
	var p=j.me
	for s in field.sites:
		var bit=1<<s.slot
		if changed&(1<<(s.slot*2)) and s.gather>0. and p.p.distance_squared_to(s.root)<9.:
			_start(LOCAL,"pluck",t,-20.4,.44,_rng.randf_range(.93,1.08))
		if not s.animal or _heard&bit:continue
		var distance=p.p.distance_squared_to(s.at)
		if distance>3.38*3.38:continue
		var startled=bool(changed&(2<<(s.slot*2))) and s.startle and s.response>0.
		if not startled and (s.calm<.92 or not field.available(s,true)):continue
		# A shell click, wing beat or breath is local to the animal's
		# response. No idle call loop and no hints through the cliff.
		if not _fresh and not Field.clear_path(j.r,p.p+Vector3.UP*1.07,s.pet_hit):continue
		if _fresh:
			_heard|=bit
			continue
		var db=(-15.8 if startled else -18.2)-4.*smoothstep(.93,3.38,sqrt(distance))
		var pitch=_rng.randf_range(.951,1.047)*(1.13 if startled else .99)
		if _start(LOCAL,CALLS[field.zone],t,db,1.55,pitch,0.,startled):
			_heard|=bit

func _can_lift(j,s)->bool:
	# Centre and edge can have different ceilings. At the rim consult the
	# actual takeoff point. Elsewhere reject signals from behind rock.
	var point=j.me.p
	if j.r.living.standing==s.id:return j.r.roof(point)>=point.y+4.45
	if j.clock<_obstructed_until:return false
	if j.r.roof(s.p)>=s.p.y+4.45 and Field.clear_path(j.r,point+Vector3.UP*1.07,s.p+Vector3.UP*.81):return true
	_obstructed_until=j.clock+.28
	return false

func _lift(j,x,t:float):
	var p=j.me
	var r=j.r
	if p.rope>=0 or p.on_bridge or j.cables.riding:
		_rising=-1
		return
	var closest=5.55*5.55
	var near=null
	if x.standing>=0:
		near=x.sites[x.standing]
		closest=near.p.distance_squared_to(p.p)
	else:
		for s in x.sites:
			if absf(s.p.z-p.p.z)>5.55 or absf(s.p.y-p.p.y)>2.15:continue
			var d=s.p.distance_squared_to(p.p)
			if d>=closest:continue
			closest=d
			near=s
	if near==null:
		_rising=-1
		return
	var pipe=x.zone==6
	var line_=.53 if pipe else .66
	var name_="jet" if pipe else "sway"
	var lead=SPRAY if pipe else SWAY
	var db=-14.6-10.2*smoothstep(1.45,5.55,sqrt(closest))
	var active=x.rise(r,near,t)>line_ or (not pipe and near.pulse>t)
	if active:
		if _rising!=near.id:
			if not _can_lift(j,near):return
			_start(LIFT,name_,t,db-2.5,.94,1.,lead-.032)
		_rising=near.id
		return
	# Storm waves can turn around again in under a second. Reserve
	# that gap for the incoming jet rather than playing across it.
	if pipe and _rising==near.id and x.rise(r,near,t+1.44)<=line_ and _can_lift(j,near):
		_start(LIFT,"ebb",t,db-4.4,1.68)
	_rising=-1
	if t<_cool.get(name_,-1.) or x.rise(r,near,t+lead)<=line_ or not _can_lift(j,near):return
	# Predict this exact site's threshold from the same function used by
	# jump(). If the player arrived late, skip ahead to the right sample.
	var low=0.
	var high=lead
	for i in 5:
		var mid=(low+high)*.5
		if x.rise(r,near,t+mid)>line_:high=mid
		else:low=mid
	_start(LIFT,name_,t,db,1.48,1.,lead-high)

func _shore(j,x,t:float):
	if t<_whisper_at or j.me.p.z< -55. or j.me.p.y>10.5:return
	if j.me.under_ledge or j.me.climate_cover==5:return
	var swell=j.r.sea_level(t)
	var gain=-26.2+1.35*(swell+1.67)-3.8*smoothstep(1.15,10.5,j.me.p.y)
	if x.mood==3:gain+=1.3
	_start(LOCAL,"wash",t,gain,3.7,_rng.randf_range(.91,1.06))
	_whisper_at=t+_rng.randf_range(5.9,10.7)

func tick(j):
	if not _enter(j):return
	var t=j.clock
	if t<_poll:return
	_poll=t+(.107 if j.book.prefs.low else .074)
	var p=j.me
	var x=j.r.living
	_water(j.r,x,p,j.r.weather)
	if p.lost or p.down>0. or p.did_finish or p.carried_by or p.assist_time>0.:
		if not _fresh:silence()
		return
	_companions(j,t)
	if x.zone in [5,6]:_lift(j,x,t)
	if x.zone in [0,6]:_shore(j,x,t)
	_fresh=false
