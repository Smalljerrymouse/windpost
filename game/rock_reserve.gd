extends "res://drift_field.gd"
## Fixed physical clearances shared by buttresses, joint clusters and bridges.
## Reuse the original parcel/bridge/encounter survey, but never run the
## scatter loop again. Include the new local finds and existing air lanes.

const Footing=preload("res://lan_paths.gd")

func _strand(a:Vector3,b:Vector3,radius:float,head:float=3.2):
	var n=maxi(1,ceili(a.distance_to(b)/maxf(1.,radius)))
	for i in n+1:_reserve(a.lerp(b,float(i)/n),radius,head)

func collect(j):
	r=j.r
	_keep(j)
	for c in r.camps:_reserve(c.p,8.5 if c.row==0 and not r.shore() else 10.,38.)
	for t in r.tiles:
		if t.item or t.get("sign",false):_reserve(t.p,2.42,4.32)
	for t in r.tors.detours:
		_strand(t.start,t.rest,1.5)
		_strand(t.rest,t.exit,1.5)
		_strand(t.exit,t.summit,1.5)
	for step in r.get_meta("wind_veins",[]):_reserve(step.p,1.75,2.5)
	for ledges in r.get_meta("wind_seams",{}).values():
		for ledge in ledges:_reserve(ledge.p,ledge.half+.78,2.6)
	for lift in r.get_meta("rising_air",[]):
		_reserve(lift.p,2.7,lift.height+4.)
		_strand(lift.p+U*lift.height,lift.land,1.4,3.)
	for line in j.cables.list:_strand(line.a,line.b,2.2,4.6)
	for h in j.wild.hazards:_strand(h.a,h.b,h.radius+1.,4.3)
	var prev=r.camps[0].p
	for point in r.safe_line:
		_strand(prev,point,2.1,3.5)
		prev=point
	# A temporary float can be tied to one of the new rocks. Never
	# reserve its saved position before reconstructing those rocks.

func district(p:Vector3,extent:float)->bool:
	if -p.z-extent<(68. if r.shore() else 3.) or -p.z+extent>r.DEPTH-3.:return false
	if absf(p.x)+extent> -r.X0-2.6:return false
	for i in r.walls.size():
		if not r.walls[i].has("basin_kind"):continue
		if -p.z+extent>=r.segment_z[i]-1. and -p.z-extent<=r.segment_z[i+1]+1.:return false
	for a in r.passages:
		if absf(p.x-a.x)<a.w+extent+1.2 and absf(p.z-a.z)<a.l+extent+1.2:return false
	return true

# Expand each supporting half-plane of the true hull by the protected
# radius. The conservative test also catches thin slivers between probes.
func clear(t)->bool:
	if not district(t.center,t.bound):return false
	var foot=INF
	var head=-INF
	for v in t.bottom:foot=minf(foot,v.y)
	for v in t.top:head=maxf(head,v.y)
	var extent=Vector3(t.bound+17.,0.,t.bound+17.)
	var near=_grid(t.center-extent)
	var far=_grid(t.center+extent)
	for x in range(near.x,far.x+1):
		for z in range(near.y,far.y+1):
			for note in reserved.get(Vector2i(x,z),empty):
				var p:Vector3=note[0]
				if p.y>head+.78 or p.y+note[2]<foot:continue
				var rr:float=note[1]+.08
				var offset=Vector2(p.x,p.z)-t._origin
				if offset.length_squared()>(t.bound+rr)**2:continue
				var outside=false
				for plane in t._plane:
					if plane.dot(offset)>1.+rr*plane.length():
						outside=true
						break
				if not outside and _intersects(t,p,rr):return false
	return true

# A cheap estimate used to favour the open side of an overhang before
# building its irregular polygon. The full prism check still follows.
func room(q:Vector3,foot:float,head:float,radius:float)->float:
	var c=_grid(q)
	for x in range(c.x-1,c.x+2):
		for z in range(c.y-1,c.y+2):
			for note in reserved.get(Vector2i(x,z),empty):
				var p:Vector3=note[0]
				if p.y>head+.78 or p.y+note[2]<foot:continue
				var delta=Vector2(p.x-q.x,p.z-q.z)
				if delta.length_squared()>(radius+note[1])**2:continue
				radius=minf(radius,delta.length()-note[1]-.11)
				if radius<.95:return radius
	return radius

# A protected circle close to an acute corner can still miss the body.
# Narrow-phase check the finite edges before discarding that attachment.
func _intersects(t,p:Vector3,radius:float)->bool:
	if t.span(p).y> -9000.:return true
	var center=Vector2(p.x,p.z)
	var last=t.top[t.edge[-1]]
	var a=Vector2(last.x,last.z)
	for id in t.edge:
		var q=t.top[id]
		var b=Vector2(q.x,q.z)
		if Geometry2D.get_closest_point_to_segment(center,a,b).distance_squared_to(center)<=radius*radius:return true
		a=b
	return false

# A saved rope is meaningful only when it had a valid seat on the
# original geometry. A rope on a new outcrop must keep its own rock.
func prior_seats(saved:Variant)->PackedVector3Array:
	var seats=PackedVector3Array()
	if not saved is Dictionary:return seats
	for key in saved:
		if not key is int or key<=0 or key>160:continue
		var link=saved[key]
		if not link is Dictionary:continue
		var p=link.get("p")
		var length=link.get("length")
		if not p is Vector3 or not p.is_finite() or p.length_squared()>=3240000.:continue
		if not (length is float or length is int) or not is_finite(length):continue
		if length>=1. and length<=13. and Footing.footing(r,p):seats.append(p)
	return seats

func covered_seats(seats:PackedVector3Array,prefix:int)->Dictionary:
	var skip={}
	for p in seats:
		if Footing.footing(r,p):continue
		for stone in r.tors.nearby(p):
			if stone.idx<prefix:continue
			var span=stone.span(p)
			if span.x<=p.y+1.54 and span.y>=p.y-.21:skip[stone.idx]=true
	return skip
