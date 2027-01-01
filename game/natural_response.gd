extends RefCounted
## Local contact rules. Deliberately small state: no inventory reward to farm,
## no extra button or bar. A parcel must actually touch a shelf before it acts.
const Sites=preload("res://natural_sites.gd")
const Region=preload("res://natural_region.gd")
const Cast=preload("res://post_cast.gd")
const Basin=preload("res://basin.gd")
const PLAN=1
const ICE=2
const CHIME=3
const H=Vector3(1.,0.,1.)
const NAMES=["盐花浅滩","蜜蜡岩","承雨叶","空心雪壳","回声兰","信风穗","潮汐石管","背阴盐窟","对生菌","黑釉口","引电石"]
var sites=[]
var keepouts=[]
var springs=preload("res://natural_drip.gd").new()
var zone=-1
var mood=0
var rate=1.
var standing=-1
var posted=-1
var post_base=Vector3.ZERO
var loaded=0
var grip=1.
var pace=1.
var last_stand=-1
var entered_at=0.
var sticky_until=-1.
var breeze_until=-1.
var lit_until=-1.
var breeze_top=0.
var billowing=false
var last_wind=-1.
var leaf_jump=0.
var sound_at=-1.

func setup(j,saved:Variant,other:Array=[]):
	var r=j.r
	zone=r.zone
	mood=Region.variant(r)
	sites=Sites.new().plan(j,other)
	keepouts=other.duplicate()
	for s in sites:keepouts.append([s.p,s.radius+.54])
	springs.gather(r,self)
	var unlocked=r.voyage_live and r.get_meta("solo_field",false)
	rate=[.93,1.,1.06,1.21][mood] if unlocked else 1.
	if saved is Dictionary and saved.get("zone")==zone and saved.get("key")==r.terrain_seed:
		var marks=saved.get("stones",{})
		if marks is Dictionary:
			for s in sites:
				var rest=marks.get(s.seed,null)
				if rest is float or rest is int:
					if is_finite(float(rest)):s.until=j.clock+clampf(rest,0.,52.)
		# A spring's recharge time and its useful open window are independent.
		# Match by site seed; neighbouring leaves need not share a cooldown.
		var active=saved.get("active")
		if active is Dictionary:
			for s in sites:
				var act=active.get(s.seed)
				if not act is Array or act.size()!=3:continue
				if not j._number(act[0]) or not j._number(act[1]) or not j._number(act[2]):continue
				if act[0]>0.:s.pulse=j.clock+minf(13.,act[0])
				s.change=clampf(act[1],0.,1.)
				s.stress=clampf(act[2],0.,1.)
	r.living=self
	r.update_climate(j.clock)

func snapshot(j)->Dictionary:
	var marks={}
	var active={}
	for s in sites:
		if s.until>j.clock:marks[s.seed]=s.until-j.clock
		if s.pulse>j.clock or s.change>0. or s.stress>0.:
			active[s.seed]=[maxf(0.,s.pulse-j.clock),s.change,s.stress]
	var data={"zone":zone,"key":j.r.terrain_seed,"stones":marks}
	if not active.is_empty():data.active=active
	return data

func tide(t:float,phase:float)->float:
	# Tidal shelves under the landing never change. The *water* changes.
	match mood:
		0:return -1.84+1.19*sin(phase)-.18*pow(maxf(-sin(phase),0.),2.)
		1:return -1.83+1.065*sin(phase)+.091*sin(t*.31+phase)
		2:return -1.73+1.04*sin(phase-.16)
		_:return -1.81+1.109*sin(phase)+.118*sin(t*.83+phase*2.)

func _find(r,p:Vector3,off:float)->int:
	for s in sites:
		if absf(s.p.z-p.z)>2.78 or absf(s.p.y-p.y)>1.48:continue
		if Sites.contains(r,s,p,off):return s.id
	return -1

func occupied(p:Vector3,extra=.0)->bool:
	for pair in keepouts:
		var reach=pair[1]+extra
		if absf(pair[0].x-p.x)>reach or absf(pair[0].z-p.z)>reach:continue
		if absf(pair[0].y-p.y)>2.28:continue
		if ((pair[0]-p)*H).length_squared()<reach*reach:return true
	return false

func _cue(j,key:String):
	if sound_at<=j.clock:
		j.sound.emit(key)
		sound_at=j.clock+.26

func _rested(s,t:float)->bool:
	return s.until<=t

func _wake(s,t:float,duration:float):
	s.wake=t
	s.until=t+duration

func _charge(s,t:float,period:float):
	s.pulse=maxf(s.pulse,t+period)
	if s.peer>=0:sites[s.peer].pulse=maxf(sites[s.peer].pulse,t+period)

func _remote(j,s,d,t:float,dt:float):
	if d.integrity<=0. or d.active_kind()==0:return
	var kind=d.active_kind()
	match zone:
		0:
			if kind==PLAN and dry(j.r,s,t) and _rested(s,t):
				_wake(s,t,34.)
				d.wrap=maxf(d.wrap,24.)
				_cue(j,"stamp")
		2:
			# A parcel holds the rain leaf open while its owner crosses.
			if s.change<.01:_cue(j,"nf_leaf")
			s.change=1.
			s.pulse=t+3.5
		3:
			if _rested(s,t) and s.stress<.37:s.stress=minf(.37,s.stress+.36*dt)
		4:
			if kind==CHIME and _rested(s,t):
				_wake(s,t,14.)
				_charge(s,t,11.)
				_cue(j,"post_chime")
		5:
			if kind==CHIME:_charge(s,t,5.5)
		8:
			if _rested(s,t):
				_wake(s,t,11.)
				_charge(s,t,7.5)
				_cue(j,"spring")
		9:
			if kind==ICE and _rested(s,t):
				_wake(s,t,19.)
				s.pulse=t+11.
				_cue(j,"nf_quench")
		10:
			if kind==CHIME and _rested(s,t):
				_wake(s,t,12.)
				s.pulse=t+8.5
				_cue(j,"post_chime")

func dry(r,s,t:float)->bool:
	return not s.tide or r.sea_level(t)<s.p.y-.115

func rise(r,s,t:float)->float:
	if zone==6:
		# The breathing stone pipes sing as an incoming wave reaches them.
		var height=r.sea_level(t)
		var advancing=r.sea_level(t+.26)>height
		return smoothstep(-2.1,-1.24,height)*(1. if advancing else .22)
	if zone==5:
		var f=fposmod(t*.124+float(s.seed%103)*.01,1.)
		return smoothstep(.21,.38,f)*(1.-smoothstep(.68,.93,f))
	if zone==9:
		if s.pulse>t:return 0.
		var wall=r.walls[s.part]
		if wall.has("basin_kind"):
			return smoothstep(.29,2.04,Basin.surge(wall,t))
		return smoothstep(.13,.81,sin(t*.55+s.heading))
	if zone==10:
		return smoothstep(.15,.84,sin(t*.69+s.heading))
	return 0.

func _step(j,p,s,d,dt:float,t:float,first:bool):
	var carried=d.active_kind() if not d.cast.away() and d.integrity>0. else 0
	var quiet=p.v.length_squared()<.36 and t-entered_at>.52
	match zone:
		0:
			if not dry(j.r,s,t):return
			if quiet and _rested(s,t) and carried!=0 and d.wrap<4.:
				_wake(s,t,34.)
				d.wrap=maxf(d.wrap,17. if carried==PLAN else 9.)
				_cue(j,"stamp")
		1:
			# Cool wax holds the fingers, molten resin slows the feet.
			var hot=j.r.weather in [6,8] and carried!=ICE
			if first:_cue(j,"nf_wax")
			if hot and p.powder<=0.:pace=.75
			if quiet or not hot:sticky_until=t+(9. if carried==ICE else 6.1)
			s.change=1. if hot else .2
		2:
			if first:_cue(j,"nf_leaf")
			s.change=move_toward(s.change,1.,dt*1.65)
			s.pulse=t+1.3
		3:
			# The same snow skin remembers a short sequence of steps. Toss a
			# heavy load to the far bank, move on, or wait for fresh frost.
			if not _rested(s,t):return
			var before=s.stress
			var load_=p.load_cost()
			var pressure=(.272+.031*minf(25.,load_))*(.61 if p.goggles else 1.)
			if first and load_>0.:s.stress+=.009*minf(20.,load_)
			s.stress=minf(1.,s.stress+dt*pressure)
			if before<.45 and s.stress>=.45:_cue(j,"nf_fissure")
			if s.stress>=1.:
				_wake(s,t,17.)
				_cue(j,"nf_collapse")
				if p.warm<=0. and p.climate_guard<=0.:p.chill=minf(100.,p.chill+15.)
				p.spend(11. if load_>5. else 7.)
		4:
			if first and (p.lamp>.1 or carried==CHIME):
				_charge(s,t,10.)
				_cue(j,"post_chime")
			if s.pulse>t:
				lit_until=maxf(lit_until,t+5.2)
		5:
			if first and carried==CHIME:_charge(s,t,4.)
		6:
			if first and rise(j.r,s,t)>.45:_cue(j,"nf_jet")
		7:
			# Cooling is real shade. Open vents work only while their
			# mineral skin is cool; a parcel left on the hot side still melts.
			if p.under_ledge or p.climate_cover>=0 or j.r.weather not in [6,8]:
				s.change=move_toward(s.change,1.,dt*1.8)
				p.heat=maxf(0.,p.heat-10.*dt)
				if quiet and carried==ICE and _rested(s,t) and d.wrap<=1.:
					d.wrap=13.
					_wake(s,t,25.)
					_cue(j,"nf_brine")
			else:s.change=move_toward(s.change,0.,dt)
		8:
			if first and _rested(s,t):
				# A foot on one cap wakes its neighbour. Throwing a parcel
				# onto a cap wakes both. Keep natural trampolines intact.
				if s.peer>=0:sites[s.peer].pulse=t+7.3
				_wake(s,t,8.)
				_cue(j,"nf_cap")
			if s.pulse>t:p.bloom=maxf(0.,p.bloom-dt*8.)
		9:
			if first and carried==ICE and _rested(s,t):
				s.pulse=t+6.4
				_wake(s,t,19.)
				_cue(j,"nf_quench")
			var hot=rise(j.r,s,t)
			if hot>.55:
				if p.climate_guard<=0.:p.heat=minf(100.,p.heat+dt*4.2*hot)
			else:p.heat=maxf(0.,p.heat-dt*9.)
		10:
			var charged=s.pulse>t or rise(j.r,s,t)>.5
			if quiet and charged:
				breeze_until=t+2.3
				breeze_top=s.p.y+4.1
				if last_wind+.95<t:
					_cue(j,"nf_spark")
					last_wind=t
				s.change=1.

func jump(p,r)->float:
	if p.ground<0 or p.on_bridge or p.wall>=0:return 0.
	var boost=leaf_jump if r.roof(p.p)>p.p.y+4.56 else 0.
	if standing<0:return boost
	var s=sites[standing]
	if not Sites.contains(r,s,p.p) or r.roof(p.p)<p.p.y+4.45:return boost
	var t=r.live_time
	match zone:
		5:
			if s.pulse>t or rise(r,s,t)>.66:
				return maxf(boost,10.9 if loaded==0 else 10.3)
		6:
			if rise(r,s,t)>.53:return maxf(boost,11.4)
		8:
			if s.pulse>t:return 12.7
	return boost

func shade(pos:Vector3,t:float)->int:
	if zone!=2:return -1
	for s in sites:
		if s.change<.73 or s.pulse<=t:continue
		if absf(pos.y-s.p.y)<1.45 and ((pos-s.p)*H).length_squared()<s.radius*s.radius*1.35:return 1
	return -1

func in_shadow(r,p:Vector3)->bool:
	# An occluding ledge need not sit directly overhead. Follow the actual
	# light direction of both desert scenes. The CPU test also runs with
	# sun shadows disabled, so rendering presets cannot change survival.
	if r.tors==null:return false
	for n in [.78,1.52,2.4,3.3,4.3,5.6,7.,8.6,10.2,12.3,14.5,17.2]:
		if r.tors.blocks(p+Vector3(.64*n,1.17+.93*n,-.77*n)):return true
	return false

func updraft(p,t:float,held:bool)->float:
	if zone!=10 or not held or t>=breeze_until or p.ground>=0 or p.wall>=0 or p.rope>=0 or p.stam<=0.:
		billowing=false
		return 0.
	if p.p.y>=breeze_top or p.p.y<breeze_top-7.6:
		breeze_until=-1.
		billowing=false
		return 0.
	if p.v.y<=.86:billowing=true
	return 4.3 if billowing else 0.

func tick(j,dt:float):
	var a=j.me
	var t=j.clock
	var r=j.r
	var d=j.dispatch
	pace=1.
	leaf_jump=0.
	grip=1.
	last_stand=standing
	standing=-1
	posted=-1
	if a.down>0 or a.lost or a.did_finish or a.carried_by or d==null or j.cables.riding:
		springs.clear()
		sticky_until=-1.
		breeze_until=-1.
		lit_until=-1.
		return
	if a.ground>=0 and a.wall<0 and a.rope<0 and not a.on_bridge:
		if d.bait.fieldwork.near(d.bait,j,"wind",a.p+Vector3.UP*.51):
			leaf_jump=(11.36 if a.parcel_weight==0 else 10.51)+.29*minf(2.,absf(r.wind(t)))
		standing=_find(r,a.p,0.)
	if d.cast.state==Cast.LANDED:
		posted=_find(r,d.cast.point,Cast.RAD)
		if posted>=0:post_base=d.cast.point-Vector3.UP*Cast.RAD
	if standing!=last_stand:entered_at=t
	loaded=a.parcel_weight
	for s in sites:
		if s.id!=standing:
			if s.id!=posted and s.stress>0.:s.stress=maxf(0.,s.stress-dt*.54)
			if s.pulse<t and s.change>0.:s.change=maxf(0.,s.change-dt*1.52)
		if s.until<t and s.until>0.:
			s.stress=0.
			s.until=-1.
	if posted>=0:_remote(j,sites[posted],d,t,dt)
	if standing>=0:_step(j,a,sites[standing],d,dt,t,standing!=last_stand)
	springs.step(j,dt)
	if sticky_until>t and a.powder<=0.:grip=.74
	if lit_until>t:a.lamp=maxf(a.lamp,.12)
