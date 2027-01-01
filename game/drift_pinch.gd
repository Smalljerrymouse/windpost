extends RefCounted
## A low vault is useful until it plugs the only way out of a steep
## crevice. Check the *outside* of its downhill edge before insertion.
const H=Vector3(1.,0.,1.)
const U=Vector3.UP

# Can a sliding body pass out along this tangent or find a lower foot?
static func _step(r,t,p:Vector3,d:Vector3)->bool:
	var previous=p
	for run in [.43,1.1,1.87]:
		var next=p+d*run
		var top=r.height_at(next.x,next.z)
		if top>previous.y+.31:return false
		next.y=previous.y+.032
		var lid=t.span(next)
		if lid.x<next.y+1.58 and lid.y>next.y+.25:return false
		if r.roof(next)<next.y+1.56:return false
		var floor=maxf(top,maxf(r.upper_floor(next),lid.y))
		if floor>previous.y+.31:return false
		if floor<previous.y-2.6:return true # a drop, not a closed cleft
		next.y=floor
		if r.roof(next)<floor+1.57 or (lid.x<floor+1.57 and lid.y>floor+.01):return false
		if run>=1. and r.footing(next).y>.743 and floor<=p.y+.27:return true
		previous=next
	return previous.y<=p.y+.18

# Two rims meeting directly over a steep slope can leave a head-sized
# V. Walking through the tall end is possible, but gravity pulls you
# under its low end and either hand hits the other slab. Test the exact
# changes of ownership, including ones near an endpoint of a long face.
static func _throat(r,t,b,q:Vector3,out:Vector3)->bool:
	var floor_y=r.height_at(q.x,q.z)
	var h=q.y-floor_y
	if h<.42 or h>2.33:return false
	var cap=b.rim(q)
	var h2=b.sill-floor_y
	if h2<.42 or h2>2.33 or cap.y<floor_y+2.09:return false
	if t.rim(q).y<floor_y+2.09:return false
	if out.dot(b.outward)>.64:return false
	var n=r.normal_at(q.x,q.z)
	if n.y>.773:return false
	# The common open sector must rise away from the lip. On flat
	# ground or a downhill exit even a low crossing is a useful cavern.
	return n.dot((out+b.outward).normalized())<-.19

static func _crosses(r,t,b,x:Vector3,y:Vector3,out:Vector3)->bool:
	var start=Vector2(x.x,x.z)-b._origin
	var end=Vector2(y.x,y.z)-b._origin
	var span=end-start
	if (start+span*clampf(-start.dot(span)/maxf(.000001,span.length_squared()),0.,1.)).length_squared()>b.bound*b.bound+.005:return false
	var enter=-1.
	var leave=2.
	for axis in b._plane:
		var a=start.dot(axis)-1.
		var z=end.dot(axis)-1.
		if a>0.:
			if z>0.:return false
			enter=maxf(enter,a/(a-z))
		elif z>0.:
			leave=minf(leave,a/(a-z))
		if leave<enter:return false
	if enter>=0. and _throat(r,t,b,x.lerp(y,enter),out):return true
	return leave<=1. and _throat(r,t,b,x.lerp(y,leave),out)

static func _junctions(r,t)->bool:
	# Visit each existing solid at most once. Do not rely on the order
	# of the hash table, or on the two centres being in the same cell.
	var used={}
	var lo=t.center-Vector3(t.bound,0.,t.bound)
	var hi=t.center+Vector3(t.bound,0.,t.bound)
	var cell=r.tors.CELL
	for ix in range(floori(lo.x/cell),floori(hi.x/cell)+1):
		for iz in range(floori(lo.z/cell),floori(hi.z/cell)+1):
			for b in r.tors.nearby(Vector3((ix+.5)*cell,0.,(iz+.5)*cell)):
				if used.has(b.idx):continue
				used[b.idx]=true
				var sum_r=t.bound+b.bound
				if t._origin.distance_squared_to(b._origin)>sum_r*sum_r:continue
				for i in t.edge.size():
					var x=t.bottom[t.edge[i-1]]
					var y=t.bottom[t.edge[i]]
					var out=Vector3(x.z-y.z,0.,y.x-x.x).normalized()
					if out.dot(x-t.center)<0.:out=-out
					if _crosses(r,t,b,x,y,out):return true
	return false

static func plugs(r,t)->bool:
	if _junctions(r,t):return true
	# A wall with a flat apron does not pinch. The lower rim of a
	# leaning slab can leave a dead pocket in a downhill chute.
	for i in t.edge.size():
		var a=t.edge[i-1]
		var b=t.edge[i]
		var x=t.bottom[a]
		var y=t.bottom[b]
		var edge=((y-x)*H).normalized()
		var out=edge.cross(U)
		if out.dot(x-t.center)<0.:out=-out
		var q=x.lerp(y,.53)
		var p=q+out*.097
		p.y=r.height_at(p.x,p.z)
		if p.y<q.y-1.43 or p.y>lerpf(t.top[a].y,t.top[b].y,.53)-.42:continue
		var n=r.normal_at(p.x,p.z)
		if n.y>.717 or n.dot(out)>-.11:continue
		if r.roof(p)<p.y+1.55 or r.upper_floor(p)>p.y+.05:continue
		if _step(r,t,p,edge) or _step(r,t,p,-edge):continue
		if _step(r,t,p,(edge+out*.51).normalized()) or _step(r,t,p,(out*.51-edge).normalized()):continue
		# Check for a second solid closing the slot. A lone wall on an
		# open incline can still be climbed or traversed.
		for along in [-1.,1.]:
			var probe=p+edge*along*.8+out*.27
			if r.roof(probe)<p.y+1.54:return true
		var above=p+out*.92
		if r.roof(above)<p.y+1.82:return true
	return false
