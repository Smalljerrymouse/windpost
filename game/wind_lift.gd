extends RefCounted
## Air escaping through notches between the apron and the high cap.
## Only useful with an open wing. This never supplies horizontal steering,
## alters the floor, recovers stamina, or creates an invisible landing.
const U=Vector3.UP
const H=Vector3(1,0,1)
const RADIUS=2.26
const TOP=12.85
var rng=RandomNumberGenerator.new()

static func _stand(r,p:Vector3,margin:float)->Vector3:
	var q=p
	q.y=maxf(r.height_at(p.x,p.z),r.upper_floor(p))
	if q.y>p.y+.424 or r.footing(q).y<margin:return Vector3.INF
	return q

func _site(r,stone,i:int,candidates:Array):
	var a=stone.edge[i]
	var b=stone.edge[(i+1)%stone.edge.size()]
	var left=stone.top[a]
	var right=stone.top[b]
	var axis=(right-left)*H
	var width=axis.length()
	if width<2.25:return
	var outward=Vector3(-axis.z,0.,axis.x)/width
	if outward.z<-.43:return
	var u=rng.randf_range(.375,.625)
	var rim=left.lerp(right,u)
	if absf(rim.x)>103. or rim.y<r.camps[r.citadel].p.y+8. or rim.y>r.camps[r.citadel+1].p.y+7.:return
	var sill=lerpf(stone.bottom[a].y,stone.bottom[b].y,u)
	var land=rim-outward*.93
	var face=stone.span(land)
	if face.y<rim.y-.6 or face.y>rim.y+1.48:return
	land.y=face.y
	if r.roof(land)<land.y+2.4 or r.height_at(land.x,land.z)>land.y+.08 or r.footing(land).y<.754:return
	if absf(r.upper_floor(land)-land.y)>.16:return
	# A clear landing and a column with real ground at the bottom, not just
	# a promising silhouette. Tests also include nearby overhangs/bridges.
	for offset in [rng.randf_range(3.61,4.59),rng.randf_range(4.85,6.73),rng.randf_range(7.02,8.14)]:
		var p=_stand(r,rim+outward*offset-U*6.85,.84)
		if not p.is_finite():continue
		var rise=rim.y-p.y
		if rise<6.9 or rise>19.1 or p.y<r.camps[r.citadel].p.y-5.8:continue
		if -p.z<r.segment_z[r.citadel]+14. or -p.z>r.segment_z[r.citadel+1]-16.:continue
		if not r.bridge_cells.is_empty() and r.bridge_here(p,r.row_of(p.z))!=null:continue
		var height=minf(TOP,rise+rng.randf_range(.85,2.12))
		if sill>p.y+height+.43 or r.roof(p)<p.y+height+4.4:continue
		var valid=true
		for k in 8:
			var d=Vector3.RIGHT.rotated(U,k*PI*.25)
			var s=_stand(r,p+d*.87+U*.61,.743)
			if not s.is_finite() or absf(s.y-p.y)>.61 or r.roof(s)<p.y+height+3.74:
				valid=false
				break
			var m=p+d*1.8
			if r.height_at(m.x,m.z)>p.y+2. or r.roof(m+U*1.7)<p.y+height+3.36:
				valid=false
				break
		if not valid:continue
		# Do not lead directly into the underside of a second rock.
		var at=p+U*(height+.35)
		for k in range(1,ceili(offset/.48)):
			var q=at-outward*(.48*k)
			if r.roof(q)<q.y+2.32 or r.height_at(q.x,q.z)>q.y+.22:
				valid=false
				break
		if not valid:continue
		for t in r.tiles:
			if (t.kind=="camp" or t.item or t.get("sign",false) or t.kind=="spring") and p.distance_squared_to(t.p)<11.:
				valid=false
				break
		if not valid:continue
		var rank=rng.randf_range(.0,2.1)-absf(rise-12.)*.18+outward.z*.93-absf(p.x)*.022
		if sill-p.y>3.3:rank+=.92
		if rise>14.2:rank+=.33
		candidates.append({"p":p,"height":height,"rank":rank,"face":outward,"rim":rim,"land":land,"phase":rng.randf_range(.0,TAU)})
		return

func raise_wind(j):
	var r=j.r
	if r.tors==null or r.citadel<0 or r.walls[r.citadel].has("basin_kind") or r.has_meta("rising_air"):return
	rng.seed=r.terrain_seed*50123+69517
	var offers=[]
	for stone in r.tors.list:
		if r._area(-stone.center.z)!=r.citadel:continue
		for i in stone.edge.size():_site(r,stone,i,offers)
	offers.sort_custom(func(a,b):return a.rank>b.rank)
	var pockets=[]
	for d in offers:
		if pockets.size()>=6:break
		var ok=true
		for q in pockets:
			if ((q.p-d.p)*H).length_squared()<18.5**2 or q.land.distance_squared_to(d.p)<81. or q.p.distance_squared_to(d.land)<81.:
				ok=false
				break
		if not ok:continue
		for h in j.wild.hazards:
			if h.p.distance_squared_to(d.p)<14.:ok=false
		if ok:pockets.append(d)
	if not pockets.is_empty():r.set_meta("rising_air",pockets)

static func engage(a,r,held:bool)->float:
	if a.ground>=0:
		a.thermal_used=false
		a.thermal_id=-1
		return 0.
	if a.wall>=0 or a.rope>=0 or a.exhausted or a.stam<=.25 or a.balloon>0. or a.gust_time>0. or not held or a.p.y<a.fog_floor:
		a.thermal_id=-1
		return 0.
	if not r.has_meta("rising_air"):return 0.
	var pockets=r.get_meta("rising_air")
	if a.thermal_id<0:
		if a.thermal_used or a.v.y>1.12 or a.v.y< -6.45:return 0.
		for i in pockets.size():
			var diff=a.p-pockets[i].p
			if diff.y<.33 or diff.y>3.15 or (diff*H).length_squared()>(RADIUS-.33)**2:continue
			a.thermal_used=true
			a.thermal_id=i
			a.action.emit("spring",0)
			break
	if a.thermal_id<0:return 0.
	var q=pockets[a.thermal_id]
	var d=a.p-q.p
	var side=(d*H).length()
	var light=a.feather>0.
	var limit=q.height+(1.04 if light else 0.)
	if side>RADIUS+.17 or d.y>=limit or d.y<.0 or r.roof(a.p)<a.p.y+1.83:
		a.thermal_id=-1
		return 0.
	# The outer edge is weak. A loaded pack takes longer to clear the lip.
	var power=1.-.39*smoothstep(1.07,RADIUS,side)
	var strength=6.42 if light else 5.90-.042*a.load_cost()
	return strength*power
