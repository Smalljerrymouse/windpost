extends RefCounted
## Hanging gardens and springs form along exposed rock lips. Test the real
## underside, the first floor below, and a small annulus around both ends.
## Renderer and gameplay share these columns; graphical LOD cannot dry a drip.
const Region=preload("res://natural_region.gd")
const U=Vector3.UP
const H=Vector3(1.,0.,1.)
const WET=[0,1,2,6,7,8]
const PER=[3,1,5,0,0,0,4,1,3,0,0]
const PLAN=1
const ICE=2
const DRIFT=.26
var lips=[]
var springs=[]
var fault=preload("res://natural_flank.gd").new()
var zone:int
var wet=false
var mail_wet=false
var seed_id:int

func gather(r,x):
	zone=r.zone
	seed_id=Region.field_seed(r,613)
	if r.tors==null:return
	fault.seed_faces(r,x)
	var g=RandomNumberGenerator.new()
	var picks=[[],[],[],[]]
	for t in r.tors.list:
		if t.bound<1.41 or t.edge.size()<3 or t.center.z> -6. or absf(t.center.x)>117.:continue
		if r.tors.tags[t.idx] in ["trunk","spire","cap","sail"]:continue
		g.seed=seed_id+t.idx*4231
		var i0=g.randi_range(0,t.edge.size()-1)
		var count=clampi(ceili(t.bound*.55),3,7)
		for trial in count:
			var i=(i0+trial*5)%t.edge.size()
			var a=t.bottom[t.edge[i]]
			var b=t.bottom[t.edge[(i+1)%t.edge.size()]]
			var p0=a.lerp(b,g.randf_range(.21,.79))
			var out=((p0-t.center)*H).normalized()
			var q=p0-out*minf(.39,t.bound*.115)
			var ray=_column(r,t,q)
			if ray.x<0. or ray.x>28. or ray.x<2.15:continue
			var root=Vector3(q.x,ray.y,q.z)
			var base=root-U*ray.x
			if absf(base.y-r.camps[r._area(-base.z)].p.y)>136.:continue
			if r.in_waterway(base):continue
			var length=clampf(t.bound*.22,.51,2.54)*g.randf_range(.74,1.36)
			var heading=atan2(out.z,out.x)
			var gap=ray.x
			var hydric=zone in WET and gap>3.12 and gap<19.5 and r.footing(base).y>.72
			var span=minf(length,1.96)
			if hydric:
				hydric=not x.occupied(base,1.4) and _firm(r,t,base,root)
			var z=r._area(-base.z)
			var near=r.camps[z].p
			var far=r.camps[z+1].p
			if hydric:
				if base.distance_squared_to(near)<77. or base.distance_squared_to(far)<77.:hydric=false
				if not r.voyage_live and r.shore() and base.y<.42:hydric=false
			var score=clampf(gap*.049,.0,.52)+out.z*.51+g.randf()*.69
			var offset=absf(base.x-lerpf(near.x,far.x,clampf(inverse_lerp(near.z,far.z,base.z),0.,1.)))
			score-=.028*offset
			var v={"tor":t.idx,"q":root,"p":base,"width":span,"gap":gap,
				"a":heading,"key":g.randi(),"flow":false,"water":hydric,"part":z,"score":score}
			picks[z].append(v)
			if hydric or trial>=2:break
	for k in 4:
		var offers=picks[k]
		offers.sort_custom(func(a,b):return a.score>b.score)
		var amount=PER[zone]
		if amount>0 and x.mood in [0,3]:amount+=1
		var quota=24 if zone in [2,3,4,8] else 18
		for v in offers:
			if amount==0:break
			if not v.water or not _space(v,12.1):continue
			v.flow=true
			springs.append(v)
			lips.append(v)
			x.keepouts.append([v.p,1.14])
			amount-=1
			quota-=1
		for v in offers:
			if quota<=0:break
			if v.flow or not _space(v,4.7):continue
			lips.append(v)
			quota-=1

func _column(r,t,q:Vector3)->Vector2:
	var h=t.span(q).x
	if h>=9000.:return Vector2(-1.,0.)
	q.y=h-.56
	var bed=maxf(r.height_at(q.x,q.z),r.upper_floor(q))
	if bed>q.y or absf(r.roof(q)-h)>.025:return Vector2(-1.,0.)
	if r.camera_blocked(q):return Vector2(-1.,0.)
	return Vector2(h-bed,h)

func _firm(r,t,base:Vector3,root:Vector3)->bool:
	if r.camera_blocked(base+U*1.37) or r.roof(base)<root.y-.035:return false
	for i in 6:
		var a=i*TAU/6.
		var q=base+Vector3(cos(a),0,sin(a))*.46
		var h=maxf(r.height_at(q.x,q.z),r.upper_floor(q))
		if absf(h-base.y)>.37 or r.camera_blocked(q+U*1.2):return false
	if r.shore() and base.y<.17:return false
	return t.span(root).x<9000.

func _space(v,dist:float)->bool:
	for q in lips:
		if q.tor==v.tor or v.q.distance_squared_to(q.q)<dist*dist:return false
		if v.water and q.flow and v.p.distance_squared_to(q.p)<dist*dist:return false
	return true

static func flux(zone_:int,weather:int)->float:
	if weather in [2,9]:return 1.
	if zone_ in [1,7]:return .49
	return .68 if zone_==2 else .58

func contains(p:Vector3,h:float,extra:float)->bool:
	if not fault.falls.is_empty() and fault.touch(p,h,extra):return true
	for site in springs:
		if absf(p.z-site.p.z)>extra+.46 or absf(p.x-site.p.x)>extra+.46:continue
		if p.y+h<site.p.y-.08 or p.y>site.q.y-.035:continue
		var spray=.428 if p.y<site.p.y+.41 else .25
		if ((p-site.p)*H).length_squared()<(spray+extra)*(spray+extra):return true
	return false

func clear():
	wet=false
	mail_wet=false

func step(j,dt:float):
	var was=wet
	clear()
	if springs.is_empty() and fault.falls.is_empty():return
	var a=j.me
	var d=j.dispatch
	wet=contains(a.p,1.37,.237)
	if d.cast.away():
		mail_wet=d.cast.state!=d.cast.RETURNING and contains(d.cast.point,.2,.15)
	else:mail_wet=wet
	if not wet and not mail_wet:return
	var amount=flux(zone,j.r.weather)
	if wet:
		if not was and a.ground>=0:j.sound.emit("nf_drip")
		a.heat=maxf(0.,a.heat-dt*amount*8.9)
		if zone in [2,8]:a.bloom=maxf(0.,a.bloom-dt*amount*6.2)
	if not mail_wet or d.integrity<=0.:return
	# Salted or sealed blueprints are protected by Dispatch._wear. Brief
	# crossings cost very little, while leaving paper in the pool adds up.
	if d.active_kind()==PLAN and (d.cast.away() or a.climate_guard<=.0):
		var seal=1.
		if not d.cast.away():seal=.22 if a.powder>0. else (.62 if a.goggles else 1.)
		d._wear(j,dt*amount*2.87*seal)
