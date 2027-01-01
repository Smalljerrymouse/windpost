extends RefCounted
## Purple Rain Valley. Each trumpet catches a different stream. Its full
## leaf is a real, single-sided moving floor, for feet AND parcels.
const Survey=preload("res://rainway_survey.gd")
const Cast=preload("res://post_cast.gd")
const U=Vector3.UP
const XZ=Vector3(1.,0.,1.)
const R2=Survey.RADIUS*Survey.RADIUS
enum { FILL, RISE, SPILL, DRAIN }
var sites=[]
var _pending=false
var _marks={}
var _buckets={}
var _last_sound=-100.
var wet=.0
var pressure=false
var riding=-1

func setup(j,saved:Dictionary):
	var r=j.r
	if r.zone!=2 or r.living==null:return
	sites=[]
	_buckets.clear()
	wet=1. if r.weather in [2,9] else 0.
	_marks=saved.get("stems",{}) if saved.get("seed")==r.terrain_seed else {}
	if not _marks is Dictionary:_marks={}
	r.set_meta("rainway",self)
	# World.build publishes tree collision after Journey.setup, before the
	# first step. Query it then, also in a headless simulation with no view.
	_pending=true
	if not r.forest.is_empty():prepare(r)

func prepare(r):
	if not _pending:return
	_pending=false
	sites=Survey.plan(r)
	for s in sites:
		s.low=s.p.y+.14
		s.high=s.q.y+.08
		s.y=s.low
		s.mode=FILL
		s.load=.0
		s.hold=.0
		s.goal=s.low
		s.mail=false
		s.cue=.0
		s.primed=false
		s.series=posmod(s.key,169)/169.
		s.load=s.series*.99
		s.wait=3.4+2.5*s.series
		_restore(s,_marks.get(s.id))
		for k in range(floori((s.p.z-Survey.RADIUS)*.125),floori((s.p.z+Survey.RADIUS)*.125)+1):
			if not _buckets.has(k):_buckets[k]=[]
			_buckets[k].append(s)
	_marks={}

func _restore(s,mark):
	if not mark is Array or mark.size()!=6:return
	for v in mark:
		if not (v is int or v is float) or not is_finite(float(v)):return
	if mark[0]<FILL or mark[0]>DRAIN or mark[1]<s.low-.001 or mark[1]>s.high+.001:return
	s.mode=int(mark[0])
	s.y=clampf(mark[1],s.low,s.high)
	s.goal=clampf(mark[2],s.y,s.high)
	s.hold=clampf(mark[3],.0,6.)
	s.load=clampf(mark[4],.0,1.)
	s.mail=mark[5]==1

func snapshot(j)->Dictionary:
	if _pending:return {"seed":j.r.terrain_seed,"stems":_marks}
	var marks={}
	for s in sites:
		marks[s.id]=[s.mode,s.y,s.goal,s.hold,s.load,int(s.mail)]
	return {"seed":j.r.terrain_seed,"stems":marks}

func floor_at(q:Vector3)->float:
	var pool=_buckets.get(floori(q.z*.125))
	if pool!=null:
		for s in pool:
			if q.y>=s.y-.24 and _above(s,q):return s.y
	return -10000.

static func _above(s,q:Vector3)->bool:
	return absf(q.x-s.p.x)<=Survey.RADIUS and ((q-s.p)*XZ).length_squared()<=R2

func _sound(j,s,key:String):
	if j.clock-_last_sound>.45 and j.me.p.distance_squared_to(s.p+U*(s.y-s.p.y))<76.:
		_last_sound=j.clock
		j.sound.emit(key)

func _prime(j,s):
	if s.mail:return
	s.mail=true
	s.cue=1.
	if s.mode!=FILL:s.load=1.
	s.goal=s.high
	if s.mode==FILL or (s.mode==DRAIN and s.y<s.low+.19):
		s.mode=FILL
		s.hold=4.8
	elif s.mode!=RISE:
		s.mode=RISE
	_sound(j,s,"nf_leaf")

func _lift(j,s,dt:float,occupied:bool):
	s.cue=maxf(.0,s.cue-dt*.85)
	match s.mode:
		FILL:
			if s.mail:
				s.load=move_toward(s.load,1.,dt*.98)
				s.hold=move_toward(s.hold,.0,dt)
				if not occupied and s.hold>.0:return
			else:s.load=minf(1.,s.load+dt*lerpf(.58,1.25,wet)/s.wait)
			if s.load>=1.:
				s.goal=s.high if s.mail else s.high-lerpf(2.04,.70,wet)
				s.mode=RISE
				_sound(j,s,"nf_drip")
		RISE:
			s.y=move_toward(s.y,s.goal,dt*(2.17 if s.mail else 1.68))
			if s.y>=s.goal:
				s.mode=SPILL
				s.hold=5.6 if s.mail else 1.97
				_sound(j,s,"nf_leaf")
		SPILL:
			s.hold=move_toward(s.hold,.0,dt)
			s.load=minf(1.,s.hold*.91)
			if s.hold<=.0:s.mode=DRAIN
		DRAIN:
			s.y=move_toward(s.y,s.low,1.21*dt)
			if s.y<=s.low:
				s.mode=FILL
				s.mail=false
				s.load=.0
				s.goal=s.low

static func _bearing(cast,s)->bool:
	return cast.state==Cast.LANDED and cast._bridge and absf(cast.point.y-Cast.RAD-s.y)<.095 and _above(s,cast.point)

func tick(j,dt:float):
	var r=j.r
	if _pending:prepare(r)
	var a=j.me
	var d=j.dispatch
	var cast=d.cast
	pressure=false
	riding=-1
	wet=move_toward(wet,1. if r.weather in [2,9] else .0,dt*.47)
	for s in sites:
		var rider=a.on_bridge and a.ground>=0 and absf(a.p.y-s.y)<.095 and _above(s,a.p)
		var posted=_bearing(cast,s)
		if rider:riding=s.id
		if posted and not s.primed and d.integrity>.0:_prime(j,s)
		s.primed=posted
		_lift(j,s,dt,rider)
		if posted:cast.point.y=s.y+Cast.RAD
		# The postal seal diverts runoff into the pressure tube. A player
		# can send a parcel ahead, walk the now-dry approach, then ride.
		if rider or s.mail or a.p.y>s.q.y or absf(a.p.z-s.sink.z)>6.:continue
		if a.p.y>=s.sink.y-.3 and ((a.p-s.mouth)*XZ).length_squared()<.48:pressure=true
		elif wet>.25 and a.ground>=0 and not a.on_bridge and a.p.y<s.sink.y+.23:
			for point in s.creek:
				if a.p.distance_squared_to(point)<.145:
					pressure=true
					break
	# Exposed wall spray increases strain. The leaf and the powder coat
	# are dry cover. The game already models rain elsewhere.
	if pressure and riding<0 and a.powder<=.0 and not a.goggles:
		r.living.grip*=1.+.21*wet
		r.living.pace*=1.-.17*wet

func after(j,_dt:float):
	# Catch a newly landed parcel before the next automatic pickup.
	# The lift remembers a single physical landing per cycle.
	var d=j.dispatch
	if d.cast.state!=Cast.LANDED or not d.cast._bridge or d.integrity<=.0:return
	for s in sites:
		if not s.primed and _bearing(d.cast,s):
			_prime(j,s)
			s.primed=true
			break
