extends RefCounted
## Three-dimensional checks for actions that used to consider only distance.
## Gameplay floor and ceiling queries include the terrain, arch roofs and
## stacked free-standing rocks. The ship keeps its own two-deck rules.

static func inside_map(r,p:Vector3)->bool:
	if not p.is_finite():return false
	var margin=1.5
	return p.x>=r.X0-margin and p.x<=r.X0+r.NX*r.CELL+margin and p.z<=r.Z0+margin and p.z>=r.Z0-r.NZ*r.CELL-margin

static func _open(r,q:Vector3)->bool:
	return q.y>=r.height_at(q.x,q.z)+.04 and q.y>=r.upper_floor(q)+.04 and r.roof(q)>=q.y+.04

static func clear_feet(r,p:Vector3)->bool:
	if not inside_map(r,p):return false
	var ground=maxf(r.height_at(p.x,p.z),r.upper_floor(p))
	return p.y>=ground-.085 and r.roof(p)>=p.y+1.53

static func footing(r,p:Vector3)->bool:
	if not clear_feet(r,p):return false
	var ground=maxf(r.height_at(p.x,p.z),r.upper_floor(p))
	return absf(p.y-ground)<=.20 and r.footing(p).y>=.61

static func line(r,a:Vector3,b:Vector3)->bool:
	var n=maxi(1,ceili(a.distance_to(b)/.15))
	for i in range(n+1):
		if not _open(r,a.lerp(b,float(i)/n)):return false
	return true

# A climbing courier may take a fruit at arm's length. The fruit need
# not lie on a shelf large enough for a second courier to stand on.
static func pickup(r,a:Vector3,b:Vector3)->bool:
	if not inside_map(r,a) or not inside_map(r,b):return false
	if line(r,a+Vector3.UP*1.19,b+Vector3.UP*.52):return true
	if line(r,a+Vector3.UP*.74,b+Vector3.UP*.34):return true
	if b.y<a.y+.52 or b.y>a.y+1.35:return false
	var wrist=Vector3(a.x,b.y+.29,a.z)
	return line(r,a+Vector3.UP*1.19,wrist) and line(r,wrist,b+Vector3.UP*.29)

static func hands(r,a:Vector3,b:Vector3)->bool:
	if not clear_feet(r,a) or not clear_feet(r,b):return false
	# Either hand can reach over a low sill. Also try a lower handoff in
	# a narrow tunnel, without allowing a solid floor between teammates.
	for height in [1.21,.74]:
		var shoulder=Vector3.UP*height
		if line(r,a+shoulder,b+shoulder):return true
	if absf(a.y-b.y)<.65:return false
	# A helper standing above an exposed lip can pull someone up its side.
	# The lower courier needs clear space up to the height of the lip.
	var low=a if a.y<b.y else b
	var high=b if a.y<b.y else a
	var corner=Vector3(low.x,high.y+.79,low.z)
	return line(r,low+Vector3.UP,corner) and line(r,corner,high+Vector3.UP*.79)

static func pull(r,origin:Vector3,dest:Vector3)->bool:
	if not clear_feet(r,origin) or not clear_feet(r,dest):return false
	if origin.distance_squared_to(dest)>6.4*6.4:return false
	# Follow Pilot._rescue at the physics tick rate. A ceiling can cap the
	# arc, but the next frame must never jump from below it to the top.
	var prior=origin
	var length=.62*Engine.physics_ticks_per_second
	for frame in range(1,ceili(length)+1):
		var t=minf(1.,frame/length)
		var q=origin.lerp(dest,smoothstep(.13,1.,t))
		q.y=lerpf(origin.y,dest.y,smoothstep(0.,.70,t))+.77*sin(t*PI)
		var floor_y=maxf(r.height_at(q.x,q.z),maxf(r.upper_floor(q),r.bridge_y(q,r.row_of(q.z))))
		var cap=r.roof(q)-1.54
		if cap<floor_y-.004:return false
		q.y=maxf(floor_y,minf(cap,q.y))
		if absf(q.y-prior.y)>maxf(.52,24./Engine.physics_ticks_per_second):return false
		if not clear_feet(r,q) or not clear_feet(r,q.lerp(prior,.5)):return false
		prior=q
	return prior.distance_squared_to(dest)<.05

static func passenger(r,foot:Vector3,desired:Vector3)->Vector3:
	if clear_feet(r,desired):return desired
	for t in [.58,.28]:
		var q=foot.lerp(desired,t)
		if clear_feet(r,q):return q
	return foot
