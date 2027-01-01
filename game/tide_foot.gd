extends RefCounted
## A temporary foothold tied to solid rock. The host sends the top centre.
## Never write it into the terrain, safe line, route graph or checkpoint.
const Paths=preload("res://lan_paths.gd")
const RADIUS=1.08
const ROOM=1.63
const UP=Vector3.UP

static func over_pad(pad:Vector3,point:Vector3)->bool:
	var dx=point.x-pad.x
	var dz=point.z-pad.z
	return dx*dx+dz*dz<=RADIUS*RADIUS

static func on_pad(r,p:Vector3)->bool:
	return r.aid_pad.is_finite() and absf(r.aid_pad.y-p.y)<.025 and over_pad(r.aid_pad,p)

static func _floor(r,q:Vector3)->float:
	return maxf(r.height_at(q.x,q.z),r.upper_floor(q))

static func _inside(r,p:Vector3)->bool:
	return absf(p.x)<-r.X0-4.0 and p.z<25. and p.z> -r.DEPTH-25.

static func mooring(r,top:Vector3)->Vector3:
	# The line may drop to a shallow bed or run back to a nearby lip.
	# Clouds, lava, deep water and the ring itself provide no purchase.
	var base=_floor(r,top)
	if top.y>=base+.12 and top.y-base<=1.85:
		return Vector3(top.x,base,top.z)
	for radius in [1.05,1.65,2.3]:
		for i in 12:
			var a=TAU*i/12.
			var q=top+Vector3(cos(a),0,sin(a))*radius
			q.y=_floor(r,q)
			if q.y<top.y-1.6 or q.y>top.y+.24: continue
			if Paths.line(r,top+UP*.06,q+UP*.12): return q
	return Vector3.INF

# Launch and resume must agree about the same patch of solid terrain.
# The far edge of the ring may meet a slope outside this body-width patch.
static func fits(r,q:Vector3)->bool:
	if _floor(r,q)>q.y-.12 or r.roof(q)<q.y+ROOM:return false
	for dir in [Vector3.RIGHT,Vector3.LEFT,Vector3.FORWARD,Vector3.BACK]:
		var step=q+dir*.34
		if _floor(r,step)>q.y+.055 or r.roof(step)<q.y+ROOM:return false
	return true

static func _landing(r,p:Vector3,q:Vector3)->Vector3:
	if not _inside(r,q): return Vector3.INF
	for camp in r.camps:
		if Vector2(q.x-camp.p.x,q.z-camp.p.z).length_squared()<7.*7.: return Vector3.INF
	if r.bridge_here(q,r.row_of(q.z))!=null: return Vector3.INF
	# Stay within a normal jump. A low projection lets the near edge of
	# the ring catch a tired runner without hoisting them up a wall.
	var h=_floor(r,q)
	var long_throw=Vector2(q.x-p.x,q.z-p.z).length_squared()>3.*3.
	q.y=maxf(h+.21,p.y-.58)
	if q.y-h>1.85:
		# A cantilever needs a full throw and a second tie-off beyond the
		# player's feet. Shortening the throw would let the near shore
		# support every direction over a bottomless drop.
		if not long_throw: return Vector3.INF
		q.y=p.y+.12
	if r.biome==0:
		q.y=maxf(q.y,r.sea_level(r.live_time)+.32)
	if r.crossings!=null:
		var w=r.crossings.spot(r,q)
		if w!=null: q.y=maxf(q.y,r.crossings.water_level(w,r.live_time)+.30)
	if q.y>p.y+(.64 if long_throw else .94) or not fits(r,q):return Vector3.INF
	if not Paths.line(r,p+UP*1.12,q+UP*.23): return Vector3.INF
	for k in range(1,9):
		if r.camera_blocked((p+UP*1.12).lerp(q+UP*.23,k*.125)): return Vector3.INF
	if not mooring(r,q).is_finite(): return Vector3.INF
	return q

static func aim(r,p:Vector3,f:float)->Vector3:
	if r==null or r.stage<0 or not p.is_finite() or not is_finite(f): return Vector3.INF
	if r.aid_pad.is_finite() or not _inside(r,p) or not Paths.footing(r,p): return Vector3.INF
	# Match Pilot's ordinary take-off slope, even if the rescue code
	# permits a crouched handoff on a slightly steeper surface.
	if absf(_floor(r,p)-p.y)>.045 or r.footing(p).y<=.724: return Vector3.INF
	# Search in a narrow fan. Prefer straight ahead to avoid surprises on
	# touch controls. Never extend an existing pad or throw from mid-air.
	for reach in [3.28,2.72,2.1]:
		for turn in [0.,-.24,.24]:
			var dir=Vector3(-sin(f+turn),0,-cos(f+turn))
			var dest=_landing(r,p,p+dir*reach)
			if dest.is_finite(): return dest
	return Vector3.INF
