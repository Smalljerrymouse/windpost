extends RefCounted
## Solely samples an already finished chart. Never consumes its RNG or writes
## tiles, weather tables, pickups or the terrain digest. The footprint must
## fit a real open shelf, including in tidal basins and on freestanding tors.
const Arrival=preload("res://tide_arrival.gd")
const Ground=preload("res://island_ground.gd")
const Layout=preload("res://hazard_layout.gd")
const U=Vector3.UP
const X=Vector3.RIGHT
const Z=Vector3.BACK
const POST=Vector3(-1.035,0.,-.127)
const BASE=Vector3(-.711,0.,.224)
# Check the exact two feet and the fountain first. A ledge can end in
# the 13 centimetres behind an otherwise level cross-section.
const STEPS=[POST,POST+X*2.07,BASE,Vector3(0,0,.85),Vector3(0,0,-.85),
	Vector3(-.79,0,.61),Vector3(-.79,0,-.61),Vector3(.79,0,.61),Vector3(.79,0,-.61),
	Vector3(-1.292,0,-.127),Vector3(1.292,0,-.127),Vector3(-1.035,0,-.411),Vector3(1.035,0,-.411),
	Vector3(-1.035,0,.151),Vector3(1.035,0,.151),Vector3(-.711,0,.523),Vector3(-.417,0,.224)]

static func camp(r,part:int)->Dictionary:
	var t=r.main[part*r.length]
	var yaw=Arrival.station_yaw(r,t)
	var turn=Basis(U,yaw)
	# The uphill gap between the tent stays and the clamp on the mail mast.
	# The counter is on the left. The onward lane and the desk remain open.
	var p=t.p+turn*Vector3(-.12,0,-2.6)
	p.y=r.height_at(p.x,p.z)
	return {"p":p,"yaw":yaw,"camp":true,"part":part,"radius":1.1}

static func height(r,p:Vector3)->float:
	var h=r.height_at(p.x,p.z)
	if r.tors!=null:h=maxf(h,r.tors.highest(p.x,p.z))
	return h

static func _reserved(j,part:int)->Dictionary:
	var r=j.r
	var a=[]
	var near=-r.segment_z[part]+5.
	var far=-r.segment_z[part+1]-5.
	for t in r.tiles:
		if t.p.z>near or t.p.z<far:continue
		if t.item or t.kind in ["spring","hazard","crack"] or t.get("sign",false):a.append([t.p,2.45])
	for h in r.hazards:a.append([r.tiles[h.id].p,3.4])
	for f in r.refuges+r.squalls:a.append([f.p,f.radius+1.72])
	for c in r.camps:a.append([c.p,8.6])
	for note in j.express:a.append([note.p,3.5])
	for h in j.wild.hazards:
		a.append([h.root,3.35])
		for q in [h.a,h.p,h.b]:a.append([q,h.radius+2.65])
	for site in r.get_meta("risk_sites",[]):a.append([site.p,5.8])
	# Fixed root positions, regardless of whether a living shelter has
	# opened yet. Never ask the current weather when choosing the site.
	var living=r.get("living")
	if living!=null:
		# A shelf reserves its radius + .54. The remaining 1.58 m
		# fits the entire frame and also protects fruit, animals,
		# approach points and water curtains from a new delivery.
		for footprint in living.keepouts:
			a.append([footprint[0],footprint[1]+1.58])
	for line in j.cables.list:
		a.append([line.a,5.4])
		a.append([line.b,5.4])
	for group in r.forest.values():
		for tree in group:
			if tree.p.z<near+6. and tree.p.z>far-6.:a.append([tree.p,tree.radius+1.32])
	# A narrow band contains the nearby trunks, loot and hazards. Index
	# it once rather than rechecking the whole chapter at every probe.
	var bands={}
	for entry in a:
		var q:Vector3=entry[0]
		var radius:float=entry[1]
		if q.z+radius<far or q.z-radius>near:continue
		for band in range(floori((q.z-radius)/6.),floori((q.z+radius)/6.)+1):
			if not bands.has(band):bands[band]=[]
			bands[band].append(entry)
	return bands

static func _clear(r,p:Vector3,reserved:Dictionary)->bool:
	for item in reserved.get(floori(p.z/6.),[]):
		var a:Vector3=item[0]
		var d:float=item[1]
		if absf(a.z-p.z)<d and p.distance_squared_to(a)<d*d:return false
	for b in r.bridges:
		if p.z<minf(b.from.z,b.to.z)-2.8 or p.z>maxf(b.from.z,b.to.z)+2.8:continue
		if Layout.d2(p,b.from,b.to)<7.84:return false
	return true

static func _flat(r,part:int,p:Vector3,yaw:float,island:bool,limit:float)->float:
	var hi=0.
	var turn=Basis(U,yaw)
	if r.footing(p).y<.76 or r.roof(p)<9999.:return INF
	if island and not Ground.usable(r,part,p):return INF
	for off in STEPS:
		var test=p+turn*off
		test.y=height(r,test)
		hi=maxf(hi,absf(test.y-p.y))
		if hi>limit or r.roof(test)<test.y+4.27:return INF
		if island and Ground.island(r,part,test)<0:return INF
	return hi

static func _walk(r,v:Vector3,p:Vector3)->bool:
	var n=ceili(v.distance_to(p)/.56)
	for k in range(1,n):
		var q=v.lerp(p,float(k)/n)
		if absf(height(r,q)-q.y)>.79 or r.camera_blocked(q+U*1.13):return false
	return true

# Look for a short side pocket near the middle of the *following* stretch.
# No help is placed over a hazard, on a destructible bridge or in the air.
# A narrow chart can legitimately lack a second open site.
static func field(j,part:int)->Dictionary:
	var r=j.r
	if part>=4:return {}
	var island=Ground.basin(r,part)
	var marks=[]
	var low=r.segment_z[part]
	var high=r.segment_z[part+1]
	var span=high-low
	for p in r.safe_line:
		if -p.z>low+8.5 and -p.z<high-8.5:marks.append(p)
	for row in range(part*r.length+1,(part+1)*r.length):
		var p=r.main[row].p
		if -p.z>low+8.5 and -p.z<high-8.5:marks.append(p)
	if island:
		for rock in r.walls[part].islands:
			if rock.role<2:marks.append(rock.p)
	var target=low+span*(.405+.194*float(posmod(r.terrain_seed*53+part*157,257))/256.)
	marks.sort_custom(func(a:Vector3,b:Vector3):
		var da=absf(a.z+target)
		var db=absf(b.z+target)
		return da<db if da!=db else a<b)
	var reserved=_reserved(j,part)
	var side=1 if (r.terrain_seed+part)%2 else -1
	var best={}
	var score=INF
	var seen={}
	for i in mini(100,marks.size()):
		var v:Vector3=marks[i]
		if (absf(v.z+target)-1.22)*2.5>=score*span:break
		var key=Vector2i(roundi(v.x),roundi(v.z))
		if seen.has(key):continue
		seen[key]=true
		v.y=height(r,v)
		if v.y<r.camps[part].p.y-12. or v.y>r.camps[part+1].p.y+12.:continue
		for diff in [Vector2(2.75*side,0.),Vector2(-2.75*side,0.),Vector2(4.6*side,1.),Vector2(-4.6*side,-1.),
				Vector2(1.43*side,1.22),Vector2(-1.43*side,-1.22),Vector2.ZERO]:
			var p=v+Vector3(diff.x,0,diff.y)
			var distance=absf(p.z+target)/span
			var cost=distance*2.5+(.25 if diff==Vector2.ZERO else 0.)
			if score<=cost or -p.z<low+8. or -p.z>high-8.:continue
			p.y=height(r,p)
			if absf(p.y-v.y)>2.2 or (r.shore() and p.y<.5):continue
			if not _clear(r,p,reserved):continue
			var yaw=atan2(v.x-p.x,maxf(v.z-p.z,1.1))
			var relief=_flat(r,part,p,yaw,island,minf(.475,score-cost))
			cost+=relief
			if cost>=score or not _walk(r,v,p):continue
			score=cost
			best={"p":p,"yaw":yaw,"camp":false,"part":part,"radius":1.02}
			if score<.23:return best
	return best
