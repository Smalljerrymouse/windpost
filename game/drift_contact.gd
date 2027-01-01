extends RefCounted
## Contacts are resolved after motion. A latch on a hot lid is the only
## kinematic holder. Everything else continues sliding under the same rules.
const U=Vector3.UP
const FLAT=Vector3(1,0,1)
const FIELDS={20:"powder",22:"wind",25:"dew",27:"hearth"}
const LIFE={"powder":19.,"hearth":21.,"wind":8.,"dew":12.}
const RADII={"powder":1.63,"hearth":2.06,"wind":1.85,"dew":1.55}
const ROLL={"powder":"chalk","wind":"kite_snap","dew":"pour","hearth":"ember"}
# A key is independent of the order the two ingredients touched down.
# Values -1 and +1 describe cold vs hot preparations already in the book.
var _formulas={}
func _init():
	var kitchen=preload("res://drift_kitchen.gd")
	for row in kitchen.R.RECIPES:
		var items=row.cost.keys()
		if items.is_empty() or items.size()>2:continue
		var a=items.front()
		var d=items.back()
		if kitchen.mix(a,d,"ember"):_formulas[_key(a,d)]=1
		if kitchen.mix(a,d,"snow"):_formulas[_key(a,d)]=-1
	for pair in kitchen.STEEP:_formulas[_key(pair[0],pair[1])]=2 if pair[3] else 1

static func _key(a:int,d:int)->int:
	return mini(a,d)*256+maxi(a,d)


func _reaction(j,b,a,c,source:String,pan:int=-1,core:Vector3=Vector3.INF)->bool:
	if b.line!=null and (a.id==b.line.hook or c.id==b.line.hook):return false
	var id=b.mix(a.body.item,c.body.item,source)
	if id==0:return false
	var loc=a.body.point
	var v=Vector3.ZERO if pan>=0 else (a.body.velocity+c.body.velocity).limit_length(2.)*.5+U*1.3
	if core.is_finite() and ((loc-core)*FLAT).length_squared()<.53*.53:
		v=_serve(j,b,a,c,id,loc,core)
	var cooked=b.Body.new()
	cooked.launch(j,id,loc,v)
	if cooked.lost:return false
	b._remove(c)
	var s=b._empty(b._uid(),cooked)
	s.pan=pan
	s.bruised=true
	b.slots[b.slots.find(a)]=s
	j.book.mark("cook")
	b.cue(j,"cook" if source=="ember" else "frost",loc,"sizzle" if source=="ember" else "pour",6 if pan>=0 else -1)
	return true

func lid(j,b,s,from:Vector3)->bool:
	var x=s.body
	if x.item==0 or x.item in b.Kitchen.GEAR or x.wet or s.woken or x.age>4.2 or x.velocity.y>1.4:return false
	var pan=b.kitchen.hearth(x.point,.61)
	if pan<0:return false
	var center=b.kitchen.fires[pan]+U*.94
	var near=Geometry3D.get_closest_point_to_segment(center,from,x.point)
	var d=near-center
	if (d*FLAT).length_squared()>.504*.504 or d.y<-.32 or d.y>.36:return false
	for held in b.reserved.values():
		if held.pan==pan:
			s.woken=true
			x.kick(U*2.3-x.velocity*1.26)
			b.cue(j,"bump",near,"lid_tap")
			return false
	for c in b.slots:
		if c.pan==pan:
			if _reaction(j,b,c,s,"ember",pan):return true
			s.woken=true
			x.kick(Vector3(0,2.3,0)-x.velocity*1.26)
			b.cue(j,"bump",near,"post_drop",7)
			return false
	var fresh=b.Body.new()
	fresh.launch(j,x.item,center+U*.307,Vector3.ZERO)
	if fresh.lost:return false
	s.body=fresh
	s.pan=pan
	s.held=0.
	b.cue(j,"lid",center+U*.24,"lid_tap")
	b._dirty=true
	return true

func _paint(j,b,kind:String,q:Vector3,n:Vector3):
	# A fresh coat refreshes one patch, never multiplies its strength.
	for a in b.colour_zones:
		if a.type==kind and a.p.distance_squared_to(q)<.85*.85:
			b.colour_zones.erase(a)
			break
	if b.colour_zones.size()>=4:b.colour_zones.pop_front()
	b.colour_zones.append({"type":kind,"p":q,"n":n,"left":LIFE[kind]})
	b.cue(j,kind,q,ROLL[kind])

func _ready(s)->bool:
	return s.pan<0 and not s.pinned and not s.bruised and FIELDS.has(s.body.item) and (s.body.hits>0 or s.body.wet)

func tool(j,b,s)->bool:
	var x=s.body
	if not FIELDS.has(x.item) or s.bruised:return false
	var kind=FIELDS[x.item]
	if x.wet and x.item in [20,27]:
		b.cue(j,"steam",x.point,"sizzle")
	elif j.get("crew")!=null:
		j.crew.paint(j,kind,x.point,x.normal)
	else:
		_paint(j,b,kind,x.point,x.normal)
		if kind=="wind":gust(j,b,x.point,x.normal)
	b._remove(s)
	return true

func gust(j,b,q:Vector3,n:Vector3):
	var breeze=preload("res://lee_air.gd").flow(j.r,q,j.r.wind(j.clock))
	var jet=Vector3(breeze,3.4,0.)+n*2.8
	var mail=j.dispatch.cast
	if mail.state==mail.LANDED and mail.point.distance_squared_to(q)<6.25 and b.unobstructed(j.r,q,mail.point):
		mail.nudge(j,j.dispatch,jet)
	for c in b.slots:
		if c.pan>=0 or c.pinned or _ready(c) or c.body.lava or c.body.point.distance_squared_to(q)>6.25:continue
		if b.unobstructed(j.r,q,c.body.point):c.body.kick(jet)

func _reach(b,j,f,q:Vector3)->bool:
	var v:Vector3=q-f.p
	var r=RADII[f.type]
	if v.length_squared()>r*r or v.dot(f.n)<-.45:return false
	return b.unobstructed(j.r,f.p+f.n*.035,q)

func near(b,j,kind:String,q:Vector3)->bool:
	for f in b.colour_zones:
		if f.type==kind and _reach(b,j,f,q):return true
	return false

func patches(j,b,dt:float):
	var p=j.me
	for i in range(b.colour_zones.size()-1,-1,-1):
		var f=b.colour_zones[i]
		var rain=j.r.weather in [2,9] and j.r.roof(f.p)>f.p.y+80.
		f.left-=dt*(3.1 if rain and f.type in ["hearth","powder"] else 1.)
		if f.left<=0.:
			b.colour_zones.remove_at(i)
			continue
		if p.down>0. or p.lost or p.did_finish or not _reach(b,j,f,p.p+U*.52):continue
		match f.type:
			"powder":
				p.powder=maxf(p.powder,3.4)
			"hearth":
				p.warm=maxf(p.warm,2.6)
				p.chill=maxf(0.,p.chill-6.*dt)
			"wind":
				p.feather=maxf(p.feather,1.25)
			"dew":
				p.heat=maxf(0.,p.heat-6.*dt)
				p.bloom=maxf(0.,p.bloom-1.5*dt)
		if p.stam>p.max_stam():p.stam=p.max_stam()

func _condition(j,b,x,recipe:int)->bool:
	var ground=b.kitchen.climate(j,x)
	if recipe>0:return ground=="ember" or near(b,j,"hearth",x.point)
	return ground in ["snow","spray"] or near(b,j,"dew",x.point)

# A landed snow-cellar parcel is a cold work surface. A nearby courier's
# live parcel is just as useful, but only the ingredients' owner may cook.
# No item moves between inventories and nobody else can damage the mail.
static func _touches_ice(j,b,q:Vector3,core:Vector3)->bool:
	if q.distance_squared_to(core)>.94*.94 or absf(q.y-core.y)>.39:return false
	return b.unobstructed(j.r,q+U*.08,core+U*.08)

func _ice_at(j,b,x)->Vector3:
	if not x.grounded or x.wet or x.lava or x.lost:return Vector3.INF
	var d=j.dispatch
	if d.active_kind()==d.ICE and d.integrity>0. and d.cast.state==d.cast.LANDED:
		if _touches_ice(j,b,x.point,d.cast.point):return d.cast.point
	var team=j.get("crew")
	if team==null:return Vector3.INF
	for who in team.others:
		if not j.players.has(who):continue
		var actor=j.players[who]
		if actor.lost or actor.done or actor.down:continue
		var entry=team.others[who]
		if not team.fresh(entry):continue
		var pic=entry.view
		if pic[0]==d.ICE and pic[1]==d.cast.LANDED and pic[3]>0. and _touches_ice(j,b,x.point,pic[2]):return pic[2]
	return Vector3.INF

# Only the ingredient owner serves the dish. Try a small sideways hop
# with the actual throw solver, then launch from the contact (never warp).
# A narrow ledge with no dry stop keeps its dish at the point of contact.
func _serve(j,b,a,c,id:int,loc:Vector3,core:Vector3)->Vector3:
	var face:Vector3=((j.me.p-core)*FLAT).normalized()
	if face.is_zero_approx():face=Vector3.BACK
	var side=face.cross(U)
	var off=(loc-core)*FLAT
	if side.dot(off)<0.:side=-side
	var probe=b.Body.new()
	for axis in [side,-side]:
		var path:Vector3=axis*.62+face*clampf(off.dot(face),-.16,.16)-off
		var launch=path.limit_length(.71)*4.2+U*2.1
		probe.launch(j,id,loc,launch)
		for step in 10:
			probe.tick(j,.05)
			if probe.lost or probe.wet or probe.lava or probe.resting or absf(probe.point.y-loc.y)>.22:break
		if not probe.resting or probe.lost or probe.wet or probe.lava:continue
		var q:Vector3=probe.point
		if absf(q.y-loc.y)>.15 or (q-core).dot(axis)<.49 or q.distance_squared_to(core)>.9*.9:continue
		if not _touches_ice(j,b,q,core) or b.kitchen.hearth(q,.68)>=0:continue
		var clear=true
		for part in b.slots:
			if part.id!=a.id and part.id!=c.id and part.body.point.distance_squared_to(q)<.45*.45:
				clear=false
				break
		if clear:return launch
	return Vector3.ZERO

func process_pair(j,b,s,c)->bool:
	if s.pan>=0 or c.pan>=0 or s.pinned or c.pinned:return false
	var tethered=false
	if b.line!=null:
		var pin=b.line.anchor==s.id or b.line.anchor==c.id
		var hook=b.line.hook==s.id or b.line.hook==c.id
		if pin and hook:return false
		tethered=pin or hook
	var a=s.body
	var d=c.body
	var delta:Vector3=a.point-d.point
	var dist=delta.length_squared()
	if dist>1.03:return false
	# Compare both ingredients to the same recipe on the same tick. When
	# water and hot rock meet, only a compatible preparation goes through.
	var recipe=0 if tethered else _formulas.get(_key(a.item,d.item),0)
	var ready=recipe!=0 and (a.grounded or a.wet or d.grounded or d.wet)
	if not ready and (a.resting and d.resting or dist>.48 and s.from.distance_squared_to(c.from)>.48):return false
	if not b.unobstructed(j.r,a.point+U*.04,d.point+U*.04):return false
	if ready:
		# A wet landing outranks residual heat when both treatments exist.
		var can_chill=recipe!=1
		if recipe==2:recipe=-1 if _condition(j,b,a,-1) or _condition(j,b,d,-1) else 1
		var from_a=_condition(j,b,a,recipe)
		var from_d=_condition(j,b,d,recipe)
		# Existing rain, snow and hearth results take precedence. The
		# optional ice surface works only on an otherwise unprepared pair.
		var core_a=Vector3.INF
		var core_d=Vector3.INF
		if can_chill and not from_a and not from_d and not a.lava and not d.lava:
			recipe=-1
			core_a=_ice_at(j,b,a)
			core_d=_ice_at(j,b,d)
			from_a=core_a.is_finite()
			from_d=core_d.is_finite()
		if from_a or from_d:
			var first=from_a and (not from_d or a.point<d.point or a.point==d.point and a.item<d.item)
			if _reaction(j,b,s if first else c,c if first else s,"ember" if recipe>0 else "spray",-1,core_a if first else core_d):return true
	if s.pair>0. and s.peer==c.id or c.pair>0. and c.peer==s.id:return false
	# Solve entry in relative coordinates. The hook and its catch are
	# one pair, but a third object can still deflect either of them.
	var start:Vector3=s.from-c.from
	var path=delta-start
	var length=path.length_squared()
	var t=0.
	if start.length_squared()>.4*.4:
		if length<1.e-10:return false
		var along=start.dot(path)
		var root=along*along-length*(start.length_squared()-.16)
		if along>=0. or root<0.:return false
		t=(-along-sqrt(root))/length
		if t<0. or t>1.:return false
	var n=(start+path*t).normalized()
	if n.is_zero_approx():n=(d.velocity-a.velocity).normalized()
	var speed=(d.velocity-a.velocity).dot(n)
	if speed<=.25:return false
	# Don't retract a body through a ledge it has just landed on.
	if t>.001 and t<1.:
		for part in [s,c]:
			var x=part.body
			if not x.grounded and not x.wet:
				var q=part.from.lerp(x.point,t)
				if b.Body.Field.clear(j.r,q):x.point=q
	# A coconut can punt a berry. A light envelope barely disturbs it.
	var m1=.16 if a.item==0 else (1.9 if a.item in [17,27,44,57] else 1.)
	var m2=.16 if d.item==0 else (1.9 if d.item in [17,27,44,57] else 1.)
	var push=n*minf(40.,speed*1.37)/(m1+m2)
	a.kick(push*m2)
	d.kick(-push*m1)
	c.peer=s.id
	s.peer=c.id
	c.pair=.039
	s.pair=.039
	if speed>1.2:b.cue(j,"bump",a.point,"lid_tap")
	return false

func contacts(j,b,dt:float):
	if b.slots.is_empty():return
	if b.slots.size()>1:
		var combined=false
		for i in b.slots.size():
			for k in range(i+1,b.slots.size()):
				if process_pair(j,b,b.slots[i],b.slots[k]):
					combined=true
					break
			if combined:break
	# Resolve every simultaneous activation before the next input or
	# integration step. A gust cannot rescue or displace a spent tool.
	for i in range(b.slots.size()-1,-1,-1):
		var s=b.slots[i]
		s.pair=maxf(0.,s.pair-dt)
		if s.body.item==38 and not s.body.wet and (s.pan>=0 or s.body.grounded) and (b.line==null or b.line.hook!=s.id):
			# A whole nut needs time to split. Dates can go in first.
			var before=s.heated
			if s.pan>=0:s.heated+=dt
			elif not b.colour_zones.is_empty() and near(b,j,"hearth",s.body.point):s.heated+=dt*.69
			else:s.heated=maxf(0.,s.heated-dt*1.5)
			if before<1.1 and s.heated>=1.1:b.cue(j,"steam",s.body.point,"sizzle")
			if s.heated>=4.5:
				s.body._profile(43)
				s.heated=0.
				s.held=0.
				s.bruised=true
				s.id=b._uid()
				j.book.mark("cook")
				b.cue(j,"cook",s.body.point,"crack")
				b._dirty=true
		if s.pan>=0:
			s.held+=dt
			if s.held>58.:
				# A forgotten plate leaves the stove clear for the next cook.
				s.body.kick(Vector3(.63,1.15,1.54))
				s.pan=-1
				s.woken=true
				b._dirty=true
			continue
		if s.body.item==0 or s.pinned:continue
		if s.body.lava:
			b.cue(j,"steam",s.body.point,"sizzle")
			b._remove(s)
			continue
		if _ready(s):tool(j,b,s)
