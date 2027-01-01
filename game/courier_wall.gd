extends RefCounted
## Short range geometry for posing a courier across the seam of two facets.
## When projection onto the current plane misses an edge, the closest point
## can be on the edge itself, or on a neighbouring triangle.
var normal=Vector3.UP
var hit=Vector3.ZERO
var best:float
var delta=Vector3.ZERO

func _triangle(q:Vector3,a:Vector3,b:Vector3,c:Vector3):
	var plane=(b-a).cross(c-a).normalized()
	var d=plane.dot(q-a)
	if d*d>=best:return
	var x=q-plane*d
	# The XZ grid diagonals have the same winding on both triangles.
	if (b-a).cross(x-a).dot(plane)<0. or (c-b).cross(x-b).dot(plane)<0. or (a-c).cross(x-c).dot(plane)<0.:
		x=Geometry3D.get_closest_point_to_segment(q,a,b)
		var other=Geometry3D.get_closest_point_to_segment(q,b,c)
		if q.distance_squared_to(other)<q.distance_squared_to(x):x=other
		other=Geometry3D.get_closest_point_to_segment(q,c,a)
		if q.distance_squared_to(other)<q.distance_squared_to(x):x=other
	var error=q.distance_squared_to(x)
	if error<best:
		normal=plane
		hit=x
		best=error

func nearest(r,q:Vector3)->float:
	var fx=(q.x-r.X0)/r.CELL
	var fz=(r.Z0-q.z)/r.CELL
	# Search a hand span in every direction. Farther faces are unreachable.
	best=INF
	for iz in range(maxi(0,floori(fz-.48)),mini(r.NZ,floori(fz+.48)+1)):
		for ix in range(maxi(0,floori(fx-.48)),mini(r.NX,floori(fx+.48)+1)):
			var x=r.X0+ix*r.CELL
			var z=r.Z0-iz*r.CELL
			var k=iz*r.STRIDE+ix
			var a=Vector3(x,r.values[k],z)
			var b=Vector3(x+r.CELL,r.values[k+1],z)
			var c=Vector3(x,r.values[k+r.STRIDE],z-r.CELL)
			var e=Vector3(x+r.CELL,r.values[k+r.STRIDE+1],z-r.CELL)
			_triangle(q,a,b,c)
			_triangle(q,b,e,c)
	if not is_finite(best):
		hit=r.point(q.x,q.z)
		normal=r.normal_at(q.x,q.z)
		best=q.distance_squared_to(hit)
	var distance=sqrt(best)
	if q.y<r.height_at(q.x,q.z):distance=-distance
	if absf(distance)>.00001:
		var outward=(q-hit)/distance
		if outward.y>0.:normal=outward
	return distance

# Vertical projection can miss the nearest facet of a sloping cap. Only
# pay for a full search when both inexpensive arm placements failed.
func nearest_cap(block,q:Vector3):
	best=INF
	var crown=block.top
	var index=block.tri
	for k in range(0,index.size(),3):
		_triangle(q,crown[index[k]],crown[index[k+1]],crown[index[k+2]])
	var rim=block.edge
	for i in rim.size():
		var a=rim[i-1]
		var b=rim[i]
		_triangle(q,crown[a],block.bottom[a],crown[b])
		_triangle(q,block.bottom[a],block.bottom[b],crown[b])
	var band:Vector2=block.span(q)
	if best>.00001 and q.y>=band.y:
		var outward=(q-hit).normalized()
		if outward.y>=0.:normal=outward

func settle_cap(block,frame:Transform3D,actor)->Vector3:
	var shift=Vector3.ZERO
	for leg in actor.legs:
		var q:Vector3=frame*leg.position+shift
		var band:Vector2=block.span(q)
		if band.y< -9000.:continue
		var d=(q.y-band.y)*block.normal.y
		if d<.126:shift+=block.normal*(.126-d)
	return shift.limit_length(.28)

func _allow(r,q:Vector3,lo:float,hi:float):
	var point=q+delta
	var n:Vector3=r.normal_at(point.x,point.z)
	var dy=point.y-r.height_at(point.x,point.z)
	var depth=dy*n.y
	if depth>=lo and depth<=hi:
		# A plane can extend over open air. Verify a projected witness
		# before trusting its distance at an outside corner.
		var witness=point-n*depth
		if absf(witness.y-r.height_at(witness.x,witness.z))<.045:return
	var d=nearest(r,point)
	delta+=normal*(clampf(d,lo,hi)-d)

# Move the whole torso together. In a narrow cleft prioritize keeping
# shoulders clear of the stone, even if one foot has to trail for a beat.
func settle(r,frame:Transform3D,actor)->Vector3:
	var chest=frame*actor.chest.transform
	delta=Vector3.ZERO
	for pass_id in 2:
		var old=delta
		for j in 2:_allow(r,frame*actor.legs[j].position,.162,.415)
		for j in 2:_allow(r,chest*actor.arms[j].position,.132,.485)
		if delta.distance_squared_to(old)<.0004:break
	return delta.limit_length(.43)
