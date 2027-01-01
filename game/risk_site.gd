extends RefCounted
## A loose parcel washed onto a hazardous patch beside the route. These
## markers are appended after the chart, expeditions and twin cases have
## been set up. They never become footing, camps or anchors.
const Layout=preload("res://hazard_layout.gd")
const Ground=preload("res://island_ground.gd")
enum { HEAT, ICE, SPORES }
const TERRAIN={1:HEAT,2:SPORES,3:ICE,7:HEAT,8:SPORES,9:HEAT}
const SUPPLIES=[[49,48,42],[54,27,11],[53,25,41]]
const RADIUS=3.8

static func place(j):
	var r=j.r
	if r.stage<0 or not TERRAIN.has(r.zone) or r.has_meta("risk_sites"):return
	var kind=TERRAIN[r.zone]
	var sites=[]
	for part in 4:
		if Ground.basin(r,part):continue
		var site=_locate(j,part)
		if not site.is_empty():sites.append(site)
		if sites.size()==3:break
	# Some switchbacks are bounded by sheer rock on both sides. In that
	# case, try a detour from an existing chart marker on an open terrace.
	if sites.is_empty():
		for part in 4:
			if Ground.basin(r,part):continue
			var site=_locate(j,part,true)
			if not site.is_empty():
				sites.append(site)
				break
	if sites.is_empty():return
	for i in sites.size():
		var site=sites[i]
		var item=SUPPLIES[kind][i]
		var p=site.p
		var id=r.tiles.size()
		var seed_id=r.terrain_seed+site.part*997
		site.merge({"kind":kind,"radius":RADIUS,"id":id,"item":item,
			"bank":_bank(p,seed_id)})
		r.tiles.append({"id":id,"p":p,"rx":1.5,"rz":1.5,"row":r.row_of(p.z),
			"lane":3,"kind":"stranded","item":item,"phase":0.,"seed":seed_id,"approach":site.approach,
			"sign":false,"bridge":false})
	r.set_meta("risk_sites",sites)
	r._rebuild_cache()

static func _bank(p:Vector3,seed_id:int)->PackedVector2Array:
	var edge=PackedVector2Array()
	for i in 18:
		var a=i*TAU/18.
		var radius=RADIUS*(.9+.06*sin(a*3.+seed_id%23)+.04*cos(a*7.+seed_id%29))
		edge.append(Vector2(p.x,p.z)+Vector2(cos(a),sin(a))*radius)
	return edge

static func _locate(j,part:int,terrace:bool=false)->Dictionary:
	var r=j.r
	var route=[]
	if terrace:
		for row in range(part*r.length+1,(part+1)*r.length):
			route.append(r.main[row].p)
	else:
		for p in r.safe_line:
			if -p.z>=r.segment_z[part]+12. and -p.z<r.segment_z[part+1]-12.:
				route.append(p)
	if route.is_empty():return {}
	# First try the far shoulder of a bend, beyond the line from camp to
	# camp. Only accept a pocket with a walkable return to the same path.
	var side=1 if (r.terrain_seed+part)%2 else -1
	for offset in [Vector2(8,0),Vector2(11,0),Vector2(14,0),Vector2(6.8,0),
			Vector2(8,3.7),Vector2(8,-3.7),Vector2(10,6),Vector2(10,-6)]:
		for i in mini(34,route.size()):
			var f=fposmod(.64+i*.381966,1.)
			var idx=mini(route.size()-1,int(f*route.size()))
			var v=route[idx]
			var dir=route[mini(idx+1,route.size()-1)]-route[maxi(0,idx-1)]
			var cross=Vector3(-dir.z,0.,dir.x).normalized()
			for sign_x in [side,-side]:
				var q=v+cross*offset.x*sign_x+cross.cross(Vector3.UP)*offset.y
				var p=r.point(q.x,q.z)
				if absf(v.y-p.y)>4.5 or r.normal_at(p.x,p.z).y<.87:continue
				if not _walkable(r,v,p) or not _clear(j,p,part):continue
				return {"p":p,"approach":v,"part":part}
	return {}

static func _clear(j,p:Vector3,part:int)->bool:
	var r=j.r
	if not Layout._open(r,p,part,.87):return false
	if absf(p.x-r.trail_x(p.z))<RADIUS+2.5:return false
	if not Layout._avoid(r,j.express,j.wild.hazards,p,RADIUS):return false
	for t in r.tiles:
		if absf(t.p.z-p.z)>RADIUS+2.5:continue
		if t.item>0 or t.get("sign",false) or t.kind in ["spring","crack","hazard"]:
			if p.distance_squared_to(t.p)<pow(RADIUS+2.5,2):return false
	for span in r.bridges:
		if Layout.d2(p,span.from,span.to)<pow(RADIUS+2.,2):return false
	var last=r.camps[0].p
	for stop in r.safe_line:
		if minf(stop.z,last.z)<p.z+7. and maxf(stop.z,last.z)>p.z-7.:
			if Layout.d2(p,last,stop)<pow(RADIUS+2.,2):return false
		last=stop
	for row in range(part*r.length,(part+1)*r.length):
		if Layout.d2(p,r.main[row].p,r.main[row+1].p)<pow(RADIUS+2.,2):return false
	if r.tors!=null:
		for rock in r.tors.nearby(p):
			if Layout.d2(p,rock.center,rock.center)<pow(rock.bound+RADIUS,2):return false
	return true

static func _walkable(r,v:Vector3,p:Vector3)->bool:
	# A visible reward with neither a blind approach nor a forced jump.
	var length=ceili(v.distance_to(p)/.55)
	for i in length:
		var u=i/float(length)
		var q=v.lerp(p,u)
		var ground=r.point(q.x,q.z)
		if ground.y>q.y+1.10 or r.normal_at(q.x,q.z).y<.735:return false
		if r.roof(ground)<9999. or r.upper_floor(ground)>ground.y+.04:return false
		# Use the material span even if it has temporarily fallen on load.
		for span in r.bridges:
			if Layout.d2(q,span.from,span.to)<1.2:return false
	for ring in [1.2,RADIUS]:
		for i in 16:
			var angle=i*PI/8.
			var q=r.point(p.x+ring*cos(angle),p.z+ring*sin(angle))
			if absf(q.y-p.y)>ring*.81 or r.normal_at(q.x,q.z).y<(.73 if ring<2. else .47):return false
			if r.roof(q)<9999. or r.upper_floor(q)>q.y+.04:return false
	return true

static func contact(p,r)->int:
	if p.ground<0 or p.wall>=0 or p.rope>=0 or p.on_bridge or p.carried_by:return -1
	if not r.has_meta("risk_sites"):return -1
	return surface(r,p.p,r.get_meta("risk_sites"))

static func surface(r,pos:Vector3,sites)->int:
	for site in sites:
		if absf(pos.z-site.p.z)>RADIUS or absf(pos.x-site.p.x)>RADIUS:continue
		if absf(pos.y-r.height_at(pos.x,pos.z))>.20:return -1
		if Geometry2D.is_point_in_polygon(Vector2(pos.x,pos.z),site.bank):return site.kind
	return -1
