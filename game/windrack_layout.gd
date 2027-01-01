extends RefCounted
## Survey a finished solo chart. All positions are world metres, including
## clip. No reserved tiles, new colliders, edits to a habitat or random draws.
const Ground=preload("res://island_ground.gd")
const Habitat=preload("res://wildling_layout.gd")
const Path=preload("res://lan_paths.gd")
const Reply=preload("res://reply_layout.gd")
const U=Vector3.UP
const XZ=Vector3(1,0,1)
const HOOK=Vector3(0,.83,.235)
const FEET=[Vector3(-.43,0,-.275),Vector3(.43,0,-.275),Vector3(-.43,0,.275),Vector3(.43,0,.275)]
const PERIOD=[12.3,13.1,12.9,12.1,11.5,10.9,11.8,13.3,13.4,11.6,10.8]
const WEATHER=[.19,.78,.57,.13,.23,.63,.21,.39,.86,1.]

# Include the sweep of the moving equipment, even if a bridge is down or
# a tram is not in sight yet. Use the final animal positions after tree fit.
static func _obstacles(j)->Array:
	var r=j.r
	var marks=[]
	var lines=[]
	for c in r.camps:marks.append([c.p,6.42])
	for t in r.tiles:
		if t.item or t.get("sign",false) or t.kind in ["spring","hazard","crack"]:marks.append([t.p,1.7])
	for h in r.hazards:marks.append([r.tiles[h.id].p,3.15])
	for f in r.refuges+r.squalls:marks.append([f.p,f.radius+1.12])
	for a in r.get_meta("risk_sites",[]):marks.append([a.p,3.24])
	for t in r.get_meta("wind_cut",{}).get("steps",[]):marks.append([t.p,1.46])
	for t in r.get_meta("rising_air",[]):
		marks.append([t.p,2.45])
		marks.append([t.land,1.73])
	for s in j.wildlings.sites:
		marks.append([s.root,1.58])
		marks.append([s.stand,1.28])
		if s.animal:marks.append([s.pet,1.77])
	for a in j.express:marks.append([a.p,2.7])
	for a in j.wild.hazards:
		marks.append([a.root,2.28])
		lines.append([a.a,a.b,a.radius+1.61])
	for cable in j.cables.list:
		marks.append([cable.a,4.23])
		marks.append([cable.b,4.23])
	for bridge in r.bridges:lines.append([bridge.from,bridge.to,2.1])
	if r.living!=null:
		for m in r.living.keepouts:marks.append([m[0],m[1]+.62])
		for a in r.living.sites:
			if a.peer>=0 and (a.peer>a.id or r.living.sites[a.peer].peer!=a.id):
				lines.append([a.p,r.living.sites[a.peer].p,1.18])
	if j.replies!=null:
		for station in j.replies.stations:
			if not station.rest.is_empty():marks.append([station.rest.p,2.43])
	if r.has_meta("windpost"):
		for s in r.get_meta("windpost").routes:lines.append([s.a,s.b,1.92])
	if r.has_meta("icepass"):
		for s in r.get_meta("icepass").spans:lines.append([s.a,s.b,1.95])
	if r.has_meta("rainway"):
		for s in r.get_meta("rainway").sites:lines.append([s.p,s.q,1.88])
	return [marks,lines]

static func _local(r,pet:Vector3,objects:Array)->Array:
	var marks=[]
	var lines=[]
	var trail=[]
	for m in objects[0]:
		if absf(m[0].z-pet.z)<=5.+m[1] and absf(m[0].x-pet.x)<=5.+m[1]:marks.append(m)
	for l in objects[1]:
		if pet.z<minf(l[0].z,l[1].z)-l[2]-5. or pet.z>maxf(l[0].z,l[1].z)+l[2]+5.:continue
		if pet.distance_to(Geometry3D.get_closest_point_to_segment(pet,l[0],l[1]))<l[2]+5.5:lines.append(l)
	var prior:Vector3=r.camps[0].p
	for q:Vector3 in r.safe_line:
		if minf(q.z,prior.z)<=pet.z+10. and maxf(q.z,prior.z)>=pet.z-10.:
			if pet.distance_squared_to(Geometry3D.get_closest_point_to_segment(pet,prior,q))<144.:trail.append([prior,q])
		prior=q
	return [marks,lines,trail]

static func _room(q:Vector3,near:Array,allowance:float)->bool:
	for m in near[0]:
		var radius:float=m[1]-allowance
		var d:Vector3=q-m[0]
		if absf(d.y)<2.29 and d.x*d.x+d.z*d.z<radius*radius:return false
	for l in near[1]:
		var radius:float=l[2]-allowance
		if q.distance_squared_to(Geometry3D.get_closest_point_to_segment(q,l[0],l[1]))<radius*radius:return false
	return true

static func _flat(r,k:int,p:Vector3,s,turn:Basis)->bool:
	for d in FEET:
		var q=Habitat._point(r,k,p+turn*d,s.islet)
		if absf(q.y-p.y)>.115 or r.camera_blocked(q+U*.29) or r.camera_blocked(q+U*1.04):return false
		if s.islet and not Ground.usable(r,k,q):return false
	# A triangulated ridge can cut both feet between the four corners.
	for i in range(-3,4):
		for z in range(-2,3):
			var q=Habitat._point(r,k,p+turn*Vector3(.43*i/3.,0.,.275*z/2.),s.islet)
			if absf(q.y-p.y)>.115 or r.upper_floor(q)>q.y+.02:return false
	return true

# Insist on continuous footing from the post towards the paws. A ramp
# is useful, a shelf over a chasm that only looks close in plan is not.
static func _slope(r,k:int,p:Vector3,s)->bool:
	var prior=p
	var count=maxi(1,ceili(p.distance_to(s.pet)/.42))
	for i in range(1,count):
		var q=Habitat._point(r,k,p.lerp(s.pet,float(i)/count),s.islet)
		if absf(q.y-prior.y)>.275 or r.footing(q).y<.72:return false
		if r.roof(q)<q.y+1.68 or r.camera_blocked(q+U*.29) or r.camera_blocked(q+U*1.08):return false
		if s.islet and not Ground.usable(r,k,q):return false
		prior=q
	return absf(prior.y-s.pet.y)<.275

static func _fit(j,s,k:int,p:Vector3,near:Array,angle:float)->Dictionary:
	var r=j.r
	var turn=Basis(U,angle)
	var front=turn.z
	var stand=Habitat._point(r,k,p+front*2.09,s.islet)
	if absf(stand.y-p.y)>.76 or not _room(stand,near,.50):return {}
	if not Habitat._open(r,k,stand,s.islet,.78,1.86):return {}
	if not _flat(r,k,p,s,turn):return {}
	for d in [turn.x*.34,-turn.x*.34,front*.36,-front*.36]:
		var q=Habitat._point(r,k,stand+d,s.islet)
		if absf(q.y-stand.y)>.24 or r.footing(q).y<.72 or r.camera_blocked(q+U*.46) or r.camera_blocked(q+U*1.35):return {}
		if s.islet and not Ground.usable(r,k,q):return {}
	var clip=p+turn*HOOK
	if not Habitat._clear_aim(j,stand,clip) or not Path.line(r,stand+U*1.16,clip):return {}
	if not _slope(r,k,p,s) or not _slope(r,k,stand,s):return {}
	var towards=((s.pet-clip)*XZ).normalized()
	if towards.dot(front)<.10:return {}
	var speed=clampf(3.24+.39*(p.distance_to(s.pet)-3.65)-.46*(p.y-s.pet.y),2.9,3.6)
	return {"part":k,"slot":s.slot,"p":p,"yaw":angle,"stand":stand,"clip":clip,"launch":towards*speed+U*.52}

# Reply awnings only exist after delivery. Test the exact future layout
# once per section if a post could be close to any of its anchor points.
static func _clear_reply(j,site:Dictionary,cache:Dictionary)->bool:
	var k:int=site.part
	if k==0:return true
	var r=j.r
	if not cache.has(k):
		var z0=minf(site.p.z,site.stand.z)
		var z1=maxf(site.p.z,site.stand.z)
		if -z0<r.segment_z[k]+5.5 or -z1>r.segment_z[k+1]-5.5:return true
		# These bounds enclose every Reply.field offset plus 2.45 m.
		# No need to resurvey distant forests for a detached side ledge.
		var possible=false
		var left=minf(site.p.x,site.stand.x)-7.1
		var right=maxf(site.p.x,site.stand.x)+7.1
		for q:Vector3 in r.safe_line:
			if q.z>z0-3.7 and q.z<z1+3.7 and q.x>=left and q.x<=right:
				possible=true
				break
		if not possible:
			for row in range(k*r.length+1,(k+1)*r.length):
				var q:Vector3=r.main[row].p
				if q.z>z0-3.7 and q.z<z1+3.7 and q.x>=left and q.x<=right:
					possible=true
					break
		if not possible and not Ground.basin(r,k):return true
		cache[k]=Reply.field(j,k)
	var future=cache[k]
	return future.is_empty() or (site.p.distance_squared_to(future.p)>6. and site.stand.distance_squared_to(future.p)>4.45)

static func _window(j,s,eye:Vector3,site:Dictionary)->bool:
	var see=eye-site.clip
	if absf(see.x)>see.z*.9 or Basis(U,site.yaw).z.dot(see.normalized())<.28:return false
	var desk:Vector3=j.dispatch.positions[0]+U*1.17
	if desk.distance_squared_to(Geometry3D.get_closest_point_to_segment(desk,eye,site.clip))<.92*.92:return false
	for target:Vector3 in [s.root_hit,s.pet+U*j.wildlings.HEIGHT[j.r.zone]]:
		if target.distance_squared_to(Geometry3D.get_closest_point_to_segment(target,eye,site.clip))<.48*.48:return false
	return j.wildlings.clear_path(j.r,eye,site.clip)

static func _choose(j,s,objects:Array,cache:Dictionary)->Dictionary:
	var r=j.r
	var k=int(s.slot/3)
	var near=_local(r,s.pet,objects)
	var start:Vector3=r.camps[k].p
	var along=(start-s.pet)*XZ
	var early=k==0 and along.length_squared()<196.
	var choices=[]
	var fallback={}
	var eye=start+U*Habitat.EYES
	if early and r.shore():eye.z+=3.47
	for i in (80 if early else 58):
		var angle=s.phase+2.39996323*i
		var radial=Vector3(sin(angle),0,cos(angle))
		var raw=s.pet+radial*[3.61,4.24,3.19,3.87,4.63][i%5]
		var p=Habitat._point(r,k,raw,s.islet)
		var rise:float=p.y-s.pet.y
		if rise<-.62 or rise>1.19 or -p.z<r.segment_z[k]+.62 or -p.z>r.segment_z[k+1]-.62:continue
		if not _room(p,near,0.) or r.footing(p).y<.926:continue
		var distance=INF
		for l in near[2]:distance=minf(distance,p.distance_to(Geometry3D.get_closest_point_to_segment(p,l[0],l[1])))
		if distance<1.31:continue
		var trail=absf(p.x-r.trail_x(p.z))
		var route=minf(distance,trail)
		var approach=((start-p)*XZ).normalized() if early else Vector3.BACK
		var facing=approach.dot(-radial)
		var cost=absf(route-2.8)*.15+absf(rise-.27)*.9+.27*absf(raw.distance_to(s.pet)-3.57)
		if early:cost+=absf(p.x)*.24+absf(p.z+9.1)*.16+maxf(0.,absf(p.x)+.74*(p.z-eye.z))
		cost-=facing*(1.05 if early else .55)
		choices.append([cost,p,-radial,approach])
	choices.sort_custom(func(a,b):return a[0]<b[0])
	for c in choices:
		var p:Vector3=c[1]
		if not fallback.is_empty() and absf(eye.x-p.x)>(eye.z-p.z)*.9+.36:continue
		if not Habitat._open(r,k,p,s.islet,.926,1.7):continue
		var face:Vector3=(c[2]+c[3]*.52).normalized()
		var angle=atan2(face.x,face.z)
		var attempts=[angle,angle+.58,angle-.58]
		if early:
			var direct=atan2(c[3].x,c[3].z)
			attempts.append_array([direct,direct+.14,direct-.14])
		# A steeper bank can still seat two posts on one contour.
		var downhill=(r.footing(p)*XZ).normalized()
		if absf(downhill.dot(c[2]))>.32:
			if downhill.dot(c[2])<0.:downhill=-downhill
			attempts.append(atan2(downhill.x,downhill.z))
		for yaw in attempts:
			var clear=not early or _window(j,s,eye,{"clip":p+Basis(U,yaw)*HOOK,"yaw":yaw})
			if not clear and not fallback.is_empty():continue
			var site=_fit(j,s,k,p,near,yaw)
			if site.is_empty() or not _clear_reply(j,site,cache):continue
			if clear:return site
			fallback=site
	return fallback

static func plan(j)->Array:
	var result=[]
	if j.wildlings==null or j.aboard:return result
	var objects=_obstacles(j)
	var chosen={}
	var cache={}
	var entries=j.wildlings.sites.duplicate()
	entries.sort_custom(func(a,b):return a.slot<b.slot)
	for s in entries:
		var k=int(s.slot/3)
		if not s.animal or chosen.has(k):continue
		var site=_choose(j,s,objects,cache)
		if not site.is_empty():
			chosen[k]=site
			objects[0].append([site.p,4.5])
	for k in 4:
		if chosen.has(k):result.append(chosen[k])
	return result

# Timing follows one local clock. Changes in the forecast alter force
# and direction, never jump the streamer to a later part of the cycle.
static func pulse(j,site:Dictionary,t:float)->Dictionary:
	var r=j.r
	var k:int=site.part
	var height=clampf((site.p.y-r.camps[k].p.y)/maxf(10.,r.camps[k+1].p.y-r.camps[k].p.y),0.,1.)
	var seed=posmod(r.terrain_seed*83+r.zone*191+site.slot*107,541)
	var period=PERIOD[r.zone]+(seed%29)*.053-.47-.67*height
	var local=fposmod(t+period*seed/541.,period)
	var swell=smoothstep(0.,2.42,local)*(1.-smoothstep(2.85,4.15,local))
	var wind=clampf(r.wind(t)*.35,-1.,1.)
	var weather:float=WEATHER[r.weather]
	# The route changes the weather in one tick. Bleed off the old
	# crosswind and gather the next one without a second false peak.
	if r.front_length>0.:
		var rate:float=r.living.rate if r.living!=null else 1.
		var clock=fposmod(t*rate,r.front_length)
		for i in r.fronts.size():
			var f=r.fronts[i]
			if clock>=f.end:continue
			var distance=2.
			if r.fronts[i-1].kind!=f.kind:distance=clock-f.begin
			if r.fronts[(i+1)%r.fronts.size()].kind!=f.kind:distance=minf(distance,f.end-clock)
			var mix=smoothstep(0.,1.45,distance)
			wind*=mix
			weather=lerpf(.39,weather,mix)
			break
	wind=preload("res://lee_air.gd").flow(r,site.clip,wind)
	var lift=clampf(.5+.7*(site.p.y-site.stand.y),0.,1.)
	var body=clampf(.56*weather+.22*absf(wind)+.11*height+.11*lift,0.,1.)
	var strength=lerpf(.055+.13*body,.921+.079*body,swell)
	var dir=(site.launch*XZ).normalized()
	var gust=(dir+Vector3.RIGHT*wind*.37).normalized()*(2.96+.85*body)*strength
	return {"strength":strength,"velocity":gust+U*(.12+.21*lift)*strength}
