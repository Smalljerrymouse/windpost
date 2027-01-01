extends RefCounted
## Falling grit belongs to a real lip on this leg. The two public lists are
## read by the scene, never inserted into inventory, terrain or tree indexes.
const Body=preload("res://kinetic_body.gd")
const Paths=preload("res://lan_paths.gd")
const U=Vector3.UP
const FLAT=Vector3(1,0,1)
const GRACE=11.
const COOLDOWN=24.
const PROXY=17 # round, low windage, rolls with the actual local friction
var warnings=[]
var stones=[]
var _leg=[]
var _enabled=false
var _spent={}
var _plans=[]
var _touched={}
var _hit=false
var _wait=0.
var _scan=0.

func setup(j,saved):
	warnings.clear()
	stones.clear()
	_plans.clear()
	_spent.clear()
	_touched.clear()
	_hit=false
	_scan=0.
	_wait=GRACE
	_leg=[j.r.code,j.r.stage,j.r.terrain_seed]
	_enabled=j.r.zone in [1,3,7,9,10]
	if not saved is Dictionary or saved.get("version")!=1 or saved.get("leg")!=_leg:return
	var keys=saved.get("spent")
	if keys is Array and keys.size()<=96:
		for key in keys:
			if key is int and key>=0 and key<=4294967295:_spent[key]=true
	var delay=saved.get("wait")
	if (delay is float or delay is int) and is_finite(delay):
		_wait=clampf(delay,GRACE,COOLDOWN)

func snapshot(_j)->Dictionary:
	# Returning to a save never drops an unwarned stone on the courier.
	# A released lip stays spent, an interrupted warning can start afresh.
	return {"version":1,"leg":_leg.duplicate(),"spent":_spent.keys(),"wait":_wait}

static func _weather(r,t:float)->bool:
	if r.weather==1:return absf(r.wind(t))>.68
	match r.zone:
		1,7:return r.weather==6
		3:return r.weather==5
		9:return r.weather==8 or r.weather==6
		10:return r.weather==9
	return false

static func _camp(r,p:Vector3)->bool:
	for c in r.camps:
		if p.distance_squared_to(c.p)<121.:return true
	return false

static func _walking(j)->bool:
	var p=j.me
	return p.ground>=0 and p.wall<0 and p.rope<0 and not p.sling.active and not j.cables.riding and p.down<=0. and not p.lost and not p.did_finish and not p.carried_by and not p.passenger and p.assist_time<=0. and not p.on_bridge and p.state in ["run","idle"]

static func _clear(r,a:Vector3,b:Vector3)->bool:
	if not Paths.line(r,a,b):return false
	var n=ceili(a.distance_to(b)/.13)
	for i in range(1,n):
		if r.camera_blocked(a.lerp(b,float(i)/n)):return false
	return true

static func _ground(r,p:Vector3)->Vector3:
	p.y=maxf(r.height_at(p.x,p.z),r.upper_floor(p))
	return p

static func _apron(r,p:Vector3)->bool:
	if _camp(r,p) or r.in_waterway(p) or r.living.occupied(p,.23):return false
	var cover=r.shelter_at(p)
	if cover>=0 and cover<=6:return false
	return r.footing(p).y>=.66 and not r.camera_blocked(p+U*.41) and not r.camera_blocked(p+U*1.36)

# The courier can step sideways without jumping. Verify an unbroken strip
# of real ground at foot and shoulder width, including ice braking room.
static func _strip(r,p:Vector3,d:Vector3)->bool:
	var prior=p
	var side=d.cross(U)*.31
	var count=36 if r.zone==3 else 24
	for i in range(1,count+1):
		var m=_ground(r,p+d*(i*.064))
		if absf(m.y-prior.y)>.061 or absf(m.y-p.y)>.44 or r.footing(m).y<.74:return false
		if r.roof(m)<m.y+1.7 or r.push_trees(m).distance_squared_to(m)>.0001 or r.in_waterway(m):return false
		if i%8==4:
			for q in [m-side,m+side]:
				var shoulder=_ground(r,q)
				if absf(shoulder.y-m.y)>.23 or r.roof(shoulder)<shoulder.y+1.67:return false
				if r.push_trees(shoulder).distance_squared_to(shoulder)>.0001:return false
		prior=m
	return true

static func _escape(r,p:Vector3,n:Vector3)->Vector3:
	if r.footing(p).y<.74:return Vector3.INF
	for d in [n.cross(U),U.cross(n),n]:
		if _strip(r,p,d):return _ground(r,p+d*1.28)
	return Vector3.INF

# A fracture ejects stones outward, never towards a moving player. Follow
# the actual underside at the adjacent chip too, or omit that chip.
static func _chip(j,t,q:Vector3,n:Vector3,side:float,span:float)->Dictionary:
	var r=j.r
	if side!=0.:
		q+=n.cross(U)*side
		var ray=r.tors.list[t.tor].span(q)
		if absf(ray.x-t.q.y)>.41:return {}
		q.y=ray.x
	var start=q-U*.253
	if absf(r.roof(start)-q.y)>.03 or not Body.Field.clear(r,start):return {}
	var goal=_ground(r,Vector3(q.x,t.p.y,q.z)+n*(1.06 if side==0. else .86)+n.cross(U)*side*.18)
	if absf(goal.y-t.p.y)>1.05 or not _apron(r,goal):return {}
	if side==0.:
		if not _clear(r,j.me.p+U*1.21,goal+U*.73) or not _escape(r,goal,n).is_finite():return {}
	var drop=start.y-goal.y-Body.HEIGHT
	if drop<1.05:return {}
	var fall=(sqrt(.36*.36+36.*drop)-.36)/18.
	var v=(goal-start)*FLAT/fall-U*.36
	# Windage is weak while the fragment is beneath the roof. Compensate
	# the exposed interval using the same front schedule as the throw body.
	var when=j.clock+span+fall*.64
	var wind=Body.Field.breeze(r,when,Body.Field.climate(r,when))
	v.x-=.066*wind*fall
	var steps=ceili(drop/.32)
	for i in range(1,steps):
		var elapsed=fall*i/steps
		var at=start+v*elapsed-U*9.*elapsed*elapsed
		if not Body.Field.clear(r,at):return {}
	return {"start":start,"v":v,"goal":goal}

func _choose(j,b):
	var r=j.r
	if r.living==null or r.tors==null or not _weather(r,j.clock) or not _walking(j):return
	var p=j.me
	if _camp(r,p.p) or p.invul>0. or p.burst_lock>0.:return
	var ahead=p.p+(p.v*FLAT*1.84).limit_length(8.3)
	var options=[]
	for t in r.living.springs.lips:
		if t.flow or t.gap>16. or _spent.has(t.key):continue
		if t.p.distance_squared_to(p.p)>122. or absf(t.p.y-p.p.y)>3.6:continue
		var n=Vector3(cos(t.a),0,sin(t.a))
		var foot=t.p+n*1.06
		var passing=Geometry3D.get_closest_point_to_segment(foot,p.p,ahead)
		var distance=foot.distance_squared_to(passing)
		if distance>29.:continue
		options.append({"lip":t,"n":n,"score":distance+.075*foot.distance_squared_to(p.p)})
	if options.is_empty():return
	options.sort_custom(func(a,d):return a.score<d.score)
	for row in options:
		var t=row.lip
		var span=1.54+.28*(t.key%13)/12.
		var main=_chip(j,t,t.q,row.n,0.,span)
		if main.is_empty():continue
		_plans=[main]
		for side in [.49,-.49]:
			var other=_chip(j,t,t.q,row.n,side,span)
			if other.is_empty():continue
			_plans.append(other)
			if t.key%3!=0:break
		if j.get("crew")!=null:
			var plans=_plans
			_plans=[]
			j.crew.rocks(j,{"key":t.key,"p":main.goal,"q":t.q,"span":span},plans)
			_wait=1.3
			return
		warnings.append({"key":t.key,"p":main.goal,"q":t.q,"ice":r.zone==3,"left":span,"span":span})
		b.cue(j,"crumble",t.q,"nf_fissure")
		return

func _warn(j,b,dt:float):
	var w=warnings[0]
	if j.get("crew")==null and (w.p.distance_squared_to(j.me.p)>16.*16. or j.me.lost or j.me.did_finish):
		warnings.clear()
		_plans.clear()
		_wait=3.
		return
	var before=w.left
	w.left-=dt
	if before>.49 and w.left<=.49:b.cue(j,"crumble",w.p+U*.09)
	if w.left>0.:return
	_touched.clear()
	_hit=false
	for plan in _plans:
		var body=Body.new()
		body.launch(j,PROXY,plan.start,plan.v)
		if body.lost:continue
		stones.append({"key":w.key,"ice":w.ice,"body":body,"age":0.,"life":4.55,"scale":Body.RAD})
	if not stones.is_empty():
		_spent[w.key]=true
		_wait=COOLDOWN
		b._dirty=true
		b.cue(j,"crumble",w.q,"nf_collapse")
	else:_wait=3.
	warnings.clear()
	_plans.clear()

func _courier(j,b,a:Vector3,z:Vector3,speed:float):
	var p=j.me
	if _hit or speed<2.25 or z.distance_squared_to(p.p)>25.:return
	var near=Geometry3D.get_closest_points_between_segments(a,z,p.p+U*.26,p.p+U*1.34)
	if near[0].distance_squared_to(near[1])>.46*.46 or not _clear(j.r,near[0],near[1]):return
	_hit=true
	if not _walking(j) or _camp(j.r,p.p) or p.invul>0. or p.climate_guard>0. or p.burst_lock>0. or p.shield or p.under_ledge or p.boost>0.:return
	var cover=j.r.shelter_at(p.p)
	if (cover>=0 and cover<=6) or (p.climate_cover>=0 and p.climate_cover<=6):return
	if j.dispatch!=null and j.dispatch.active_kind()==3 and not j.dispatch.cast.away():
		b.cue(j,"crumble",p.p+U,"post_chime")
		return
	var cost=minf(clampf(.23*speed,2.,4.),maxf(0.,p.stam-5.))
	if cost>0.:
		p.spend(cost)
		b._dirty=true
		b.cue(j,"crumble",p.p+U,"post_drop")

func _loose(j,b,a:Vector3,z:Vector3,v:Vector3):
	if v.length_squared()<1. or b.slots.is_empty():return
	for s in b.slots:
		if s.pinned or s.pan>=0 or _touched.has(s.id):continue
		if b.line!=null and (s.id==b.line.anchor or s.id==b.line.hook):continue
		var body=s.body
		if body.lost or not body.grounded or body.wet or body.submerged:continue
		var q=body.point
		var at=Geometry3D.get_closest_point_to_segment(q,a,z)
		if q.distance_squared_to(at)>.4*.4 or _camp(j.r,q) or not _clear(j.r,at,q):continue
		_touched[s.id]=true
		var push=((q-at)*FLAT+(v*FLAT).normalized()*.28).normalized()
		var impulse=clampf(v.length()*.19,.82,2.15)
		body.kick((push+U*.88)*impulse)
		b._dirty=true
		b.cue(j,"crumble",q)

func _move(j,b,dt:float):
	for i in range(stones.size()-1,-1,-1):
		var s=stones[i]
		var body=s.body
		var a=body.point
		var v=body.velocity
		var hits=body.hits
		body.tick(j,dt)
		s.age=body.age
		if body.lost or body.wet or body.point.distance_squared_to(j.me.p)>24.*24. or s.age>=s.life:
			stones.remove_at(i)
			continue
		if body.resting:s.life=minf(s.life,s.age+.76)
		var z=body.contact if body.hits>hits else body.point
		# A successful sidestep stays safe even if the slope sends a chip
		# back. The lighter rolling fragment still nudges loose belongings.
		if hits==0:_courier(j,b,a,z,v.length())
		_loose(j,b,a,z,v)
		if hits==0 and body.hits>0:b.cue(j,"crumble",z)

func tick(j,b,dt:float):
	if not _enabled or dt<=0. or not is_finite(dt) or not j.running or j.aboard:return
	var r=j.r
	if r==null:return
	if r.code!=_leg[0] or r.stage!=_leg[1] or r.terrain_seed!=_leg[2]:return
	dt=minf(dt,.25)
	_wait=maxf(0.,_wait-dt)
	if not stones.is_empty():_move(j,b,dt)
	if not warnings.is_empty():_warn(j,b,dt)
	elif _wait<=0. and stones.is_empty():
		_scan-=dt
		if _scan<=0.:
			_scan=.19
			_choose(j,b)
