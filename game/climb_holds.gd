extends RefCounted
## Two shoulder-height probes in metres. The simulation queries actual terrain
## triangles, never the camera, route markers or decorative rock meshes.
const REACH=.54
const RISE=1.12
const HALF=.274
const STANDOFF=.338

static func clear(a):
	a.grip_points[0]=Vector3.INF
	a.grip_points[1]=Vector3.INF
	a.grip_count=0

static func _contact(a,i:int,shoulder:Vector3,point:Vector3):
	if shoulder.distance_squared_to(point)<=REACH*REACH:
		a.grip_points[i]=point
		a.grip_count+=1

static func _project(r,cap,search:Vector3)->Vector3:
	# Across a diagonal the first projection can hit the next triangle.
	# Re-sample there. A missing cap or a deep fissure leaves this hand free.
	for j in 4:
		var y:float
		var n:Vector3
		if cap==null:
			y=r.height_at(search.x,search.z)
			n=r.normal_at(search.x,search.z)
		else:
			y=cap.span(search).y
			if y< -9000.:return Vector3.INF
			n=cap.normal
		if absf(search.y-y)<.008 or j==3:
			search.y=y
			return search
		search-=n*((search.y-y)*n.y)
	return Vector3.INF

static func _palm(r,cap,q:Vector3)->Vector3:
	if cap==null:return r.point(q.x,q.z)
	# A cap and the hillside below it may be many metres apart. The hands
	# must stay on this same block, and outside any crossing rock's belly.
	q.y=cap.span(q).y
	if q.y< -9000. or r.height_at(q.x,q.z)>q.y+.012:return Vector3.INF
	if r.upper_floor(q)>q.y+.019 or r.roof(q)<q.y+.076:return Vector3.INF
	return q

static func _brace(a,r,foot:Vector3,across:Vector3,cap=null):
	# The far side of a sharp ridge can already slope away below the
	# shoulders. Plant at the local high line and fold the elbows to mantle.
	var forward=Vector3.UP.cross(across)
	var rim=foot
	for distance in [.074,.16,.28,.46,.69,.92]:
		var q=foot+forward*distance
		var point=_palm(r,cap,q)
		if not point.is_finite() or point.y>foot.y+1.15 or point.y<rim.y-.07:break
		if point.y>rim.y:rim=point
	# At the very last centimetres of the crest both palms can straddle
	# the lip even when the first uphill sample is already descending.
	for i in 2:
		var right=across*(i*2-1)
		var shoulder=rim+Vector3.UP*.297-forward*.14+right*HALF
		for d in [.274,.116]:
			var q=rim+right*d
			var point=_palm(r,cap,q)
			if not point.is_finite():continue
			if point.distance_squared_to(shoulder)>REACH*REACH or r.roof(point)<point.y+.06:continue
			_contact(a,i,shoulder,point)
			break

static func slope(a,r,foot:Vector3,cap)->bool:
	clear(a)
	var y:float=r.height_at(foot.x,foot.z)
	var n:Vector3=r.normal_at(foot.x,foot.z)
	if cap!=null:
		var band:Vector2=cap.span(foot)
		if band.y>y:
			y=band.y
			n=cap.normal
		else:cap=null
	if absf(foot.y-y)>.14 or r.roof(foot)<foot.y+1.55:return false
	var across=Vector3.UP.cross(n).normalized()
	if across.is_zero_approx():return false
	var up=n.cross(across)
	var center=foot+up*RISE
	# Use the chord over a convex lip. The chest leans over the edge with
	# the avatar, instead of continuing to reach into the air above it.
	var surface=_project(r,cap,center)
	if cap==null and (surface.distance_squared_to(foot)<1.09 or (surface-foot).dot(up)<.63):
		var forward=Vector3.UP.cross(across)
		var low=0.
		var high=RISE
		for j in 7:
			var t=(low+high)*.5
			var probe=foot+forward*t
			var next:Vector3=r.point(probe.x,probe.z)
			if next.distance_squared_to(foot)>RISE*RISE:high=t
			else:
				low=t
				surface=next
	if surface.is_finite() and surface.distance_squared_to(center)>.04:
		var tangent=surface-foot
		if tangent.length_squared()>.42 and tangent.dot(up)>.42:
			up=tangent.normalized()
			n=across.cross(up).normalized()
			center=foot+up*RISE
	for i in 2:
		var right=across*(i*2-1)
		var shoulder=center+n*STANDOFF+right*HALF
		for reach in [Vector2(.331,.112),Vector2(.158,-.064)]:
			var contact=_project(r,cap,center+right*reach.x+up*reach.y)
			if not contact.is_finite() or contact.distance_squared_to(shoulder)>REACH*REACH:continue
			if r.roof(contact)<contact.y+.06:continue
			_contact(a,i,shoulder,contact)
			break
	if a.grip_count==0 and (cap==null or a.get("solo_footwork")==true):
		_brace(a,r,foot,across,cap)
	return a.grip_count>0

static func edge(a,r,stone,foot:Vector3)->bool:
	clear(a)
	var rim:Vector3=stone.rim(foot)
	var out:Vector3=stone.outward
	var axis=Vector3.UP.cross(out)
	if absf((rim-foot).dot(out))>.14 or foot.y>rim.y+.085 or foot.y+1.48<stone.sill:return false
	var center=Vector3(rim.x,minf(foot.y+RISE,rim.y),rim.z)
	for i in 2:
		var right=axis*(i*2-1)
		var shoulder=center+out*STANDOFF+right*HALF
		for side in [.318,.142]:
			var lip:Vector3=stone.rim(center+right*side)
			lip.y=clampf(center.y+.1,stone.sill,lip.y)
			if lip.distance_squared_to(shoulder)>REACH*REACH:continue
			var outside=lip+stone.outward*.046
			if r.height_at(outside.x,outside.z)>outside.y+.06 or r.roof(outside)<outside.y+.05:continue
			_contact(a,i,shoulder,lip)
			break
	stone.rim(foot)
	return a.grip_count>0
