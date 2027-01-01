extends RefCounted
## A patch is grown from a real triangle and checked around the whole lip.
## No path is stamped, no supplied solution or navigation graph is read.
const Region=preload("res://natural_region.gd")
const Cast=preload("res://post_cast.gd")
const RIM=12
const H=Vector3(1.,0.,1.)
const CAP=[1.29,1.45,1.68,1.57,1.34,1.47,1.51,1.66,1.47,1.44,1.62]
const SALT=3717
var g=RandomNumberGenerator.new()
var r
var masts=[]
var placed=[]
var seed_id=0
var style=0
var reefs=false

func plan(j,other:Array=[])->Array:
	r=j.r
	placed=[]
	style=Region.variant(r)
	seed_id=Region.field_seed(r,SALT)
	masts=other.duplicate()
	for c in r.camps:masts.append([c.p,6.85])
	for t in r.tiles:
		if t.item or t.get("sign",false) or t.kind in ["camp","spring","crack","hazard"]:
			masts.append([t.p,1.31])
	for site in r.refuges:masts.append([site.p,site.radius+.52])
	for site in r.squalls:masts.append([site.p,site.radius+.7])
	if r.has_meta("risk_sites"):
		for s in r.get_meta("risk_sites"):masts.append([s.p,3.5])
	for site in j.express:masts.append([site.p,2.91])
	for h in j.wild.hazards:
		masts.append([h.p,h.radius+2.32])
		masts.append([h.root,1.58])
	for h in r.hazards:masts.append([r.tiles[h.id].p,2.97])
	for b in r.bridges:
		var span=ceili(b.from.distance_to(b.to)/2.)
		for i in range(0,span+1):
			masts.append([b.from.lerp(b.to,i/float(maxi(1,span))),1.96])
	# Brine accumulates only where both the rise and the fall can reach it.
	if r.shore():
		g.seed=seed_id+6461
		var tidal=[]
		for i in 438:
			var p=r.point(g.randf_range(-49.,49.),g.randf_range(-50.,19.))
			if p.y< -1.97 or p.y>-.86 or r.normal_at(p.x,p.z).y<.88:continue
			if p.z>0. and absf(p.x)<4.:continue
			tidal.append([p,-1,-absf(p.x)*.08-absf(p.z+19.)*.064+g.randf()])
		_take(tidal,0,4 if style==0 else 3,true)
	var surfaces=[[],[],[],[]]
	if r.tors!=null:
		for t in r.tors.list:
			if t.bound<1.32 or t.center.z> -7. or t.center.z< -r.DEPTH+5.:continue
			if r.tors.tags[t.idx] in ["trunk","spire"]:continue
			var p:Vector3=t.top[0]
			var k=r._area(-p.z)
			if p.y<r.height_at(p.x,p.z)+.03:continue
			if absf(p.x)>122. or p.y<r.camps[k].p.y-21.:continue
			surfaces[k].append([p,t.idx])
	for k in 4:
		g.seed=seed_id+9811*k+19
		var offers=[]
		var left=r.camps[k].p
		var right=r.camps[k+1].p
		for a in surfaces[k]:
			var p=a[0]
			var axis=Geometry2D.get_closest_point_to_segment(Vector2(p.x,p.z),Vector2(left.x,left.z),Vector2(right.x,right.z))
			var gap=axis.distance_to(Vector2(p.x,p.z))
			var rating=1.6+g.randf()*1.21-.026*gap
			if r.zone in [8,9,10] and r.walls[k].has("basin_kind"):
				var h=p.y-r.walls[k].water
				if h<.4:continue
				if r.zone==9 and h<4.8:rating+=1.44
				if r.zone==8 and r.tors.tags[a[1]]=="cap":rating+=1.1
			offers.append([p,a[1],rating])
		var floor_samples=113 if r.zone!=7 else 164
		for _j in floor_samples:
			var f=g.randf_range(.057,.95)
			var z=lerpf(left.z,right.z,f)
			var x=lerpf(left.x,right.x,f)+g.randf_range(-58.,58.)
			var p:Vector3=r.point(x,z)
			if p.y<left.y-15. or p.y>right.y+25. or r.normal_at(x,z).y<.78:continue
			if r.in_waterway(p):continue
			if r.shore() and p.y<.26:continue
			var rating=.68+g.randf()*1.36-absf(x-lerpf(left.x,right.x,f))*.019
			if r.zone==7:
				var above=r.roof(p)-p.y
				if above>3.3 and above<13.:rating+=2.07
			offers.append([p,-1,rating])
		var before=placed.size()
		# A few specimens on the approach show their behaviour from below.
		# Do not create a row or relocate anything if the flats are occupied.
		var on_soil=offers.filter(func(v):return v[1]<0)
		if not r.walls[k].has("basin_kind"):
			_take(on_soil,k,2 if r.zone!=7 else 3,false)
		_take(offers,k,(7 if style in [1,2] else 6)-(placed.size()-before),false)
	_link()
	return placed

func _take(offers:Array,part:int,count:int,sea:bool):
	offers.sort_custom(func(a,b):return a[2]>b[2])
	for a in offers:
		if count<=0:break
		var p:Vector3=a[0]
		var idx=a[1]
		var rad=CAP[r.zone]*g.randf_range(.93,1.27)
		if sea:rad*=.91
		if idx>=0:rad=minf(rad,r.tors.list[idx].bound*.63)
		if rad<.87 or not _clear(p,rad,sea):continue
		var q=_fit(p,idx,rad)
		if q.is_empty():q=_fit(p,idx,rad*.74)
		if q.is_empty():continue
		var chosen=placed.size()
		q.merge({"part":part,"id":chosen,"tor":idx,"tide":sea,"seed":g.randi(),"peer":-1,
			"heading":g.randf_range(-PI,PI),"pulse":0.,"wake":-100.,"until":-1.,"change":0.,"stress":0.,"hush":0.})
		placed.append(q)
		count-=1

func _clear(p:Vector3,rad:float,sea:bool,mate=-1,slot=-1)->bool:
	for s in placed:
		if s.id==mate or s.id==slot:continue
		if s.p.distance_squared_to(p)<(43. if sea else (77. if r.zone==8 else 234.)):return false
	var gap=r.roof(p)-p.y
	if gap<2.56 or (r.zone in [5,6,8,10] and gap<5.1):return false
	if r.upper_floor(p)>p.y+.084:return false
	for entry in masts:
		if absf(entry[0].z-p.z)>rad+entry[1]:continue
		if p.distance_squared_to(entry[0])<pow(rad+entry[1],2):return false
	return true

func _fit(p:Vector3,idx:int,rad:float)->Dictionary:
	if rad<.77:return {}
	if r.zone==8 and r.crossings!=null and r.crossings.bloom(p):return {}
	var normal=r.normal_at(p.x,p.z)
	var t
	if idx>=0:
		t=r.tors.list[idx]
		t.span(p)
		normal=t.normal
	if normal.y<.735:return {}
	var edge=PackedVector3Array()
	var path=PackedVector2Array()
	for i in RIM:
		var a=TAU*i/RIM
		var dist=rad*g.randf_range(.89,1.13)
		var q=p+Vector3(cos(a),0.,sin(a))*dist
		var h=r.height_at(q.x,q.z)
		if idx>=0:
			var y=t.span(q).y
			if y<h+.006 or t.normal.y<.56:return {}
			q.y=y
		else:
			q.y=h
			if r.normal_at(q.x,q.z).y<.58:return {}
		if absf(q.y-p.y)>minf(.65,rad*.38):return {}
		if r.upper_floor(q)>q.y+.068 or r.roof(q)<q.y+1.92:return {}
		# The outer rim can miss a thin lip hidden inside the patch.
		for f in [.46,.78]:
			var mid=p.lerp(q,f)
			mid.y=t.span(mid).y if idx>=0 else r.height_at(mid.x,mid.z)
			if r.roof(mid)<mid.y+1.92 or r.upper_floor(mid)>mid.y+.068:return {}
		edge.append(q)
		path.append(Vector2(q.x,q.z))
	return {"p":p,"n":normal,"edge":edge,"path":path,"radius":rad}

# A visible relay must have a usable interval. At an unladen walk of
# 4.44 m/s, four seconds of wind overlap cannot cross a 47 metre gully.
# Check a short chord locally. A single small break is a jump, not a path.
func _visible(a:Vector3,b:Vector3)->bool:
	var steps=ceili(a.distance_to(b)/.28)
	for i in range(1,steps):
		var ratio=float(i)/steps
		var p=a.lerp(b,ratio)
		var low=p+Vector3.UP*lerpf(.65,1.42,minf(ratio,1.-ratio))
		var high=p+Vector3.UP*lerpf(.65,1.42,maxf(ratio,1.-ratio))
		if r.height_at(p.x,p.z)>low.y-.07 or r.tors.blocks(low) or r.tors.blocks(high):return false
	return true

func _relay(a:Vector3,b:Vector3)->bool:
	var flat=((b-a)*H).length()
	var reach=12.1 if r.zone==5 else (16.8 if r.zone==8 else 21.4)
	if flat>reach or flat<3.3 or absf(b.y-a.y)>2.25:return false
	var steps=ceili(flat/.49)
	var last=a.y
	var loose=0
	var broken=false
	for i in range(1,steps+1):
		var q=a.lerp(b,float(i)/steps)
		var y=maxf(r.height_at(q.x,q.z),r.upper_floor(q+Vector3.UP*.38))
		if y>q.y+.44 or r.tors.blocks(q+Vector3.UP*.73):return false
		if y<q.y-.68:
			if broken:return false
			loose+=1
			if loose>3:return false
			continue
		if absf(y-last)>(.57 if loose else .32):return false
		if loose:broken=true
		loose=0
		q.y=y
		if r.roof(q)<q.y+(2.91 if broken else 2.14):return false
		if r.push_trees(q).distance_squared_to(q)>.002:return false
		last=y
	return loose==0 and _visible(a,b)

func _join(a,b,slot,idx:int):
	var twin=slot.id
	b.merge({"part":a.part,"id":twin,"tor":idx,"tide":false,"seed":g.randi(),"peer":a.id,
		"heading":g.randf_range(-PI,PI),"pulse":0.,"wake":-100.,"until":-1.,"change":0.,"stress":0.,"hush":0.})
	slot.clear()
	slot.merge(b)
	a.peer=twin

# One secondary pairing may face a different shelf. Only consider it if
# the postal chime clears the existing lip in both directions. Crosswind,
# aim and the player's landing still matter.
func _arc(a:Vector3,b:Vector3)->bool:
	var width=((b-a)*H).length()
	if width<4.2 or width>11.35 or absf(b.y-a.y)>2.07:return false
	var speed=Cast.SPEED[Cast.CHIME]
	var g0=Cast.GRAVITY
	var height=b.y+Cast.RAD-a.y-1.16
	var vv=speed*speed
	var disc=vv*vv-g0*(g0*width*width+2.*height*vv)
	if disc<.0:return false
	var slope=(vv-sqrt(disc))/(g0*width)
	var rise=slope*width-height
	var steps=ceili(width/.48)
	for i in range(1,steps):
		var t=float(i)/steps
		var v=a.lerp(b,t)
		if r.tors.blocks(v+Vector3.UP*.7) or r.height_at(v.x,v.z)>v.y+.51:return false
		v.y+=lerpf(1.16,Cast.RAD,t)+rise*t*(1.-t)
		if r.tors.blocks(v) or r.height_at(v.x,v.z)>v.y-Cast.RAD:return false
	return true

func _buddy(a,slot,across:bool)->bool:
	var dir_=g.randf_range(.0,TAU)
	for i in 18:
		var angle=dir_+i*2.399963
		var reach=g.randf_range(5.2,11.8 if r.zone!=5 else 10.1) if i<12 else g.randf_range(3.83,5.2)
		var p=a.p+Vector3(cos(angle),0.,sin(angle))*reach
		if p.z> -6. or p.z< -r.DEPTH+6. or absf(p.x)>121.:continue
		if r._area(-p.z)!=a.part:continue
		var y=r.height_at(p.x,p.z)
		var idx=-1
		for t in r.tors.nearby(p):
			var h=t.span(p).y
			if h<=y or h>a.p.y+2.25:continue
			y=h
			idx=t.idx
		p.y=y
		if absf(p.y-a.p.y)>1.95:continue
		if across and a.tor==idx:continue
		if idx<0 and r.in_waterway(p):continue
		if idx>=0 and r.tors.tags[idx] in ["trunk","spire"]:continue
		if r.walls[a.part].has("basin_kind") and p.y<r.walls[a.part].water+.42:continue
		var rad=g.randf_range(1.02,1.31)
		if reach<a.radius+rad+1.13:continue
		if across:
			if not _arc(a.p,p) or not _arc(p,a.p) or not _visible(a.p,p):continue
		elif not _relay(a.p,p):continue
		if not _clear(p,rad,false,a.id,slot.id):continue
		var b=_fit(p,idx,rad)
		if b.is_empty():b=_fit(p,idx,.86)
		if b.is_empty():continue
		_join(a,b,slot,idx)
		return true
	return false

# A broad colony on one physical mushroom may occupy opposite lobes,
# provided the whole of both discs is exposed and clear of gold pollen.
func _lobes(a,slot)->bool:
	if a.tor<0:return false
	var t=r.tors.list[a.tor]
	if t.bound<2.82:return false
	for i in 11:
		var angle=i*1.19998+a.heading
		var reach=g.randf_range(1.71,2.02) if i<5 else 1.686
		var radius=.92 if i<5 else .823
		var offset=Vector3(cos(angle),0.,sin(angle))*reach
		var p=a.p+offset
		var q=a.p-offset
		p.y=t.span(p).y
		q.y=t.span(q).y
		if p.y< -8000. or q.y< -8000.:continue
		if r._area(-p.z)!=a.part or r._area(-q.z)!=a.part or not _relay(p,q):continue
		if not _clear(p,radius,false,a.id,slot.id) or not _clear(q,radius,false,a.id,slot.id):continue
		var left=_fit(p,a.tor,radius)
		if left.is_empty():continue
		var right=_fit(q,a.tor,radius)
		if right.is_empty():continue
		a.merge(left,true)
		_join(a,right,slot,a.tor)
		return true
	return false

func _neighbours():
	# Work after the ordinary distribution, with disjoint randomness.
	# Retain organic matches before searching the same exposed surface
	# for a small twin. No floor, hazard, hold or parcel is moved.
	for part in 4:
		g.seed=seed_id+479827+11753*part
		var group=[]
		var links=[]
		for s in placed:
			if s.part!=part:continue
			for a in group:
				if _relay(a.p,s.p):links.append([a,s,a.p.distance_squared_to(s.p)])
			group.append(s)
		links.sort_custom(func(a,b):return a[2]<b[2])
		var twins=0
		for link in links:
			if link[0].peer>=0 or link[1].peer>=0:continue
			link[0].peer=link[1].id
			link[1].peer=link[0].id
			twins+=1
		for link in links:
			if link[0].peer<0:link[0].peer=link[1].id
			if link[1].peer<0:link[1].peer=link[0].id
		if group.size()<2:continue
		var target=mini(3,group.size()/2) if r.zone==8 else (2 if g.randf()<(.56 if style==1 else .34) else 1)
		var turn=g.randi_range(0,group.size()-1)
		var order=group.slice(turn)+group.slice(0,turn)
		# Repurpose the lowest-rated unpaired slot, keeping the original
		# count, IDs and budget. The first pair favours a foot crossing.
		for pass_ in 4:
			if twins>=target:break
			if pass_==0 and twins>0:continue
			if pass_==1 and twins==0:continue
			if pass_==3 and r.zone!=8:break
			for a in order:
				if a.peer>=0:continue
				var slot=null
				for i in range(group.size()-1,-1,-1):
					var s=group[i]
					if s.id!=a.id and s.peer<0:
						slot=s
						break
				if slot==null:break
				var made=_lobes(a,slot) if pass_==3 else _buddy(a,slot,pass_==1)
				if made:
					twins+=1
					if pass_<2 or twins>=target:break

func _link():
	if r.zone in [4,5,8]:
		if r.tors==null:return
		_neighbours()
		# Use the existing seed heads and drifting pollen. A live patch
		# quietly leans towards the other one, without showing a marker.
		for s in placed:
			if s.peer<0:continue
			var d=placed[s.peer].p-s.p
			s.heading=atan2(d.z,d.x)+.137*sin(s.heading)
		return
	for s in placed:
		var d2=INF
		for near in placed:
			if s.id==near.id or s.part!=near.part:continue
			if s.p.distance_squared_to(near.p)<d2:
				s.peer=near.id
				d2=s.p.distance_squared_to(near.p)
		# Deposits in neighbouring gullies do not create a remote lever.
		if d2>47.*47.:s.peer=-1

static func contains(r,s,p:Vector3,offset=0.)->bool:
	var rad=s.radius*1.14
	if absf(p.y-s.p.y-offset)>.9 or absf(p.x-s.p.x)>rad or absf(p.z-s.p.z)>rad:return false
	if not Geometry2D.is_point_in_polygon(Vector2(p.x,p.z),s.path):return false
	var h:float=r.height_at(p.x,p.z) if s.tor<0 else r.tors.list[s.tor].span(p).y
	return absf(p.y-offset-h)<.184

static func at(r,s,q:Vector3)->Vector3:
	if s.tor<0:return r.point(q.x,q.z)
	var hit=r.tors.list[s.tor].span(q)
	if hit.y< -9000.:return s.p
	return Vector3(q.x,hit.y,q.z)
