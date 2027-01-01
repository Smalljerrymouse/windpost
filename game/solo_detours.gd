extends RefCounted
## A few joints on existing buttresses split into walkable shoulders. Cross
## the nose on foot to catch the next, differently oriented face. All
## coordinates are taken from the two solid meshes, including the low lip.
const Tor=preload("res://tor.gd")
const Holds=preload("res://climb_holds.gd")
const Grip=preload("res://tor_motion.gd")
const HORIZONTAL=Vector3(1,0,1)
const UP=Vector3.UP
const RADIUS=4.35
var random=RandomNumberGenerator.new()
var grip_points=[Vector3.INF,Vector3.INF]
var grip_count=0

func fit(r,mail:Array,encounters:Array):
	var field=r.tors
	field._protect(r)
	for t in r.tiles:field._guard(t.p,1.55 if t.get("sign",false) or t.kind!="rock" else .42)
	for t in r.refuges+r.squalls:field._guard(t.p,t.radius+.65)
	# Only fixed positions matter. A delivered letter or a disarmed hazard
	# must leave the exact same rock in place when a checkpoint is loaded.
	for letter in mail:field._guard(letter.p,3.)
	for h in encounters:
		field._guard(h.root,2.4)
		for v in [h.a,h.p,h.b]:field._guard(v,h.radius+1.5)
	var sites=[[],[],[],[]]
	for block in field.list:
		if field.tags[block.idx]=="rock" and block.bound>3.:
			_corners(r,block,sites)
	for k in sites.size():
		var group=sites[k]
		group.sort_custom(func(a,b):return a.score>b.score)
		var remaining=4 if k==r.citadel else 1
		for i in mini(group.size(),90):
			var site=group[i]
			if not _open(r,site.center):continue
			random.seed=site.seed_id
			var side=1 if random.randi()%2 else -1
			if _place(r,site,side) or _place(r,site,-side):
				field._guard(site.center,16.)
				remaining-=1
				if remaining<=0:break
	field.occupied.clear()

func _corners(r,stone,sites):
	var e=stone.edge
	for i in e.size():
		var corner:Vector3=stone.top[e[i]]
		var k:int=r._area(-corner.z)
		if r.walls[k].has("basin_kind") or -corner.z<r.segment_z[k]+12. or -corner.z>r.segment_z[k+1]-12.:continue
		if r.shore() and -corner.z<68.:continue
		var left:Vector3=(stone.top[e[i-1]]-corner)*HORIZONTAL
		var right:Vector3=(stone.top[e[(i+1)%e.size()]]-corner)*HORIZONTAL
		if minf(left.length(),right.length())<1.85:continue
		left=left.normalized()
		right=right.normalized()
		var turn=-left.dot(right)
		if turn>.964 or turn<.42:continue
		var normal=(right-left).normalized().cross(UP)
		if normal.z<-.37:continue
		var front=corner+normal*2.4
		var rise=corner.y-_floor(r,front)
		if rise<3. or rise>15.:continue
		var lateral=absf(corner.x-r.trail_x(corner.z))
		var score=normal.z*6.-absf(rise-9.)-lateral*.63-.046*(-corner.z-r.segment_z[k])
		sites[k].append({"center":corner+normal*.49,"normal":normal,"corner":corner,
			"left":left,"right":right,"stone":stone,"score":score,
			"seed_id":r.terrain_seed*1973+stone.idx*137+i*7})

func _open(r,p:Vector3)->bool:
	# Use horizontal clearances even on tall faces. A ledge above a course,
	# bridge or pickup could otherwise block the camera or a return swing.
	var field=r.tors
	var cell=Vector2i(floori(p.x/field.SPAN),floori(p.z/field.SPAN))
	for i in range(-1,2):
		for j in range(-1,2):
			for spot in field.occupied.get(cell+Vector2i(i,j),field._empty):
				if Vector2(spot.x-p.x,spot.z-p.z).length_squared()<(spot.w+RADIUS)**2:return false
	for a in r.passages:
		if absf(p.x-a.x)<a.w+RADIUS and absf(p.z-a.z)<a.l+RADIUS:return false
	for a in r.grottes.roofs:
		if Vector2(a.p.x-p.x,a.p.z-p.z).length_squared()<(a.radius+RADIUS)**2:return false
	return true

func _floor(r,p:Vector3)->float:
	return maxf(r.height_at(p.x,p.z),r.tors.highest(p.x,p.z))

func _place(r,site,side:int)->bool:
	var stone=site.stone
	var turn:Vector3=site.right if side>0 else site.left
	var top:Vector3=stone.rim(site.corner+turn*1.02)
	var out:Vector3=stone.outward
	var sill:float=stone.sill
	var n:Vector3=site.normal
	var w=random.randf_range(2.65,3.17)
	var d=random.randf_range(1.62,1.98)
	var yaw=atan2(n.x,n.z)
	var stamp=random.randi()
	var axis=UP.cross(n)*side
	var approach=site.center-axis*1.66+n*(d+.54)
	var low=_floor(r,approach)
	var rise=top.y-low
	if rise<4.5 or rise>12.6:return false
	var y=maxf(sill+.24,low+rise*random.randf_range(.43,.59))
	if top.y-y<1.95 or y-low>6.85:return false
	if r.footing(approach*HORIZONTAL+UP*low).y<.57:return false
	var shoulder=Tor.new()
	var p:Vector3=site.center
	p.y=y-.62
	shoulder.build(p,w,d,.62,yaw,stamp,low-.33,"shoulder")
	var edge:Vector3=shoulder.rim(approach)
	var facing:Vector3=shoulder.outward
	var start=edge+facing*.56
	start.y=_floor(r,start)
	if start.y+1.09<shoulder.sill or y-start.y<1.8 or y-start.y>7.05:return false
	if r.footing(start).y<.75 or start.y<r.camps[r._area(-p.z)].p.y-18.:return false
	if r.shore() and start.y<1.5:return false
	if facing.dot(out)>.80 or facing.z<-.58:return false
	for step in [.36,.19,.047]:
		var q=edge+facing*step
		q.y=_floor(r,q)
		if absf(q.y-start.y)>.33 or r.footing(q).y<.736:return false
	# At 30 Hz the last walking frame can start almost 15 cm from the
	# edge. Its height must still let the courier hang without clipping.
	var grip=edge+facing*Grip.OUT
	for offset in [.003,.15]:
		grip.y=_floor(r,edge+facing*offset)
		if not Grip.clear(r,grip) or not Holds.edge(self,r,shoulder,grip):return false
	var rest=p+n*.32
	rest.y=shoulder.span(rest).y
	var landing=edge-facing*.13
	var exit=top+out*.23
	exit.y=shoulder.span(exit).y
	if exit.y<sill-.91 or exit.y>top.y-1.71 or y-exit.y>.08:return false
	# Check the interior of both walks, including the point against the
	# second wall. A sliver of exposed grass is not enough room to recover.
	if not _walkable(r,shoulder,landing,rest) or not _walkable(r,shoulder,rest,exit):return false
	var anchor=top-out*.28
	var band:Vector2=stone.span(anchor)
	if minf(shoulder.span(anchor).y,band.y)<maxf(shoulder.span(anchor).x,band.x)+.12:return false
	# A grip starts 48 mm outside the face. Abruptly sloping away from that
	# line can bury the feet during the transition from walking to hanging.
	for shift in [-.14,0.,.14]:
		var q=top+turn*shift
		var hold=q+out*Grip.OUT
		if not _room(r,shoulder,hold):return false
		var floor_y=shoulder.span(hold).y
		if floor_y>minf(shoulder.span(q).y,shoulder.span(q+out*.14).y)+.01:return false
	for i in 8:
		var angle=TAU*i/8.
		var q=rest+Vector3(cos(angle),0,sin(angle))*.54
		if not _room(r,shoulder,q):return false
	var summit=_summit(r,stone,top,out,exit.y)
	if not summit.is_finite():return false
	for shift in [-.14,.14]:
		var lip:Vector3=stone.rim(top+turn*shift)
		if not _summit(r,stone,lip,out,exit.y).is_finite():return false
	r.tors.append(shoulder,"shoulder")
	r.tors.detours.append({"start":start,"rest":rest,"exit":exit,"summit":summit,
		"first":shoulder.idx,"second":stone.idx,"enter":-facing,"leave":-out})
	return true

func _walkable(r,shoulder,a:Vector3,b:Vector3)->bool:
	for i in 9:
		if not _room(r,shoulder,a.lerp(b,i/8.)):return false
	return true

func _room(r,shoulder,q:Vector3)->bool:
	var y=shoulder.span(q).y
	return y> -9000. and shoulder.normal.y>.75 and _floor(r,q)<y-.13

func _summit(r,stone,top:Vector3,out:Vector3,foot:float)->Vector3:
	# Leave the original upper face intact. Follow it inward through the
	# sloped rim, stopping only where a courier can actually stand again.
	var previous=UP
	const CHECK=.085
	for i in 42:
		var q=top-out*(.055+i*CHECK)
		q.y=stone.span(q).y
		if q.y<top.y-.45 or q.y>foot+8.1:return Vector3.INF
		if i==0 and q.y>top.y+.65:return Vector3.INF
		var face:Vector3=stone.normal
		if _floor(r,q)>q.y+.01:return Vector3.INF
		if previous.y<=.724 and previous!=face:
			# On some convex brows just one centimetre beside a seam is
			# beyond both palms. Check both facets of each steep joint.
			var low=q+out*CHECK
			var high=q
			for j in 6:
				var mid=low.lerp(high,.5)
				mid.y=stone.span(mid).y
				if stone.normal==previous:low=mid
				else:high=mid
			low.y=stone.span(low).y
			if not Holds.slope(self,r,low,stone):return Vector3.INF
			if face.y<=.724 and not Holds.slope(self,r,high,stone):return Vector3.INF
		if face.y<=.724 and not Holds.slope(self,r,q,stone):return Vector3.INF
		if face.y>.79 and i>=9:return q
		previous=face
	return Vector3.INF

