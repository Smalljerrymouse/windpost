extends RefCounted
## Generate on the host only. A saved array stores the exact game-space
## positions so local floating-point noise cannot move a teammate's target.
const Ground=preload("res://island_ground.gd")
const RADII=[1.60,.85,2.65,2.,2.8,1.25,1.05,2.4,.75,1.65,3.1]
const HALVES=[0.,2.2,0.,0.,0.,2.5,2.25,0.,2.25,0.,0.]
const MIN_NORMAL=[.73,.50,.63,.61,.69,.64,.65,.78,.46,.76,.71]
const ROOT_RANGE=2.6

static func d2(p:Vector3,a:Vector3,b:Vector3) -> float:
	var x=b.x-a.x
	var z=b.z-a.z
	var dx=p.x-a.x
	var dz=p.z-a.z
	var u=clampf((dx*x+dz*z)/maxf(.00001,x*x+z*z),0.,1.)
	dx-=u*x
	dz-=u*z
	return dx*dx+dz*dz

static func shape(r,id:int,part:int,lane:int,p:Vector3,a:Vector3,b:Vector3,root:Vector3)->Dictionary:
	var seed_number=posmod(r.terrain_seed*179+25*r.zone+id*8363,100000007)
	return {"id":id,"kind":r.zone,"p":p,"a":a,"b":b,"root":root,"part":part,"lane":lane,
		"radius":RADII[r.zone],"seed":seed_number,"face":Ground.normal(r,part,p),"ceiling":5.6,
		"phase":0,"left":0.,"span":0.,"hit_time":-100.,"solved":false,
		"serial":0,"start":-100.,"victims":{}}

static func _open(r,p:Vector3,part:int,normal:float)->bool:
	if p.x<r.X0+16. or p.x>r.X0+r.NX*r.CELL-16.:return false
	if p.y<r.camps[part].p.y-16. or p.y>r.camps[part+1].p.y+24.:return false
	if -p.z<r.segment_z[part]+8.5 or -p.z>r.segment_z[part+1]-8.5:return false
	if r.biome==0 and p.y<.25:return false
	if not Ground.usable(r,part,p) or not Ground.clear_of_station(r,part,p,.0):return false
	if Ground.normal(r,part,p).y<normal or r.roof(p)<9999. or r.upper_floor(p)>p.y+.04 or r.bridge_here(p,r.row_of(p.z))!=null:return false
	return true

static func _avoid(r,mail:Array,other:Array,p:Vector3,pad:float)->bool:
	if not Ground.clear_of_station(r,r._area(-p.z),p,pad):return false
	for c in r.camps:
		if p.distance_squared_to(c.p)<pow(10.+pad,2):return false
	for t in mail:
		if p.distance_squared_to(t.p)<pow(4.0+pad,2):return false
	for a in r.refuges:
		if p.distance_squared_to(a.p)<pow(a.radius+1.3+pad,2):return false
	for a in r.squalls:
		if p.distance_squared_to(a.p)<pow(a.radius+1.4+pad,2):return false
	for t in r.hazards:
		if p.distance_squared_to(r.tiles[t.id].p)<pow(3.6+pad,2):return false
	for h in other:
		if p.distance_squared_to(h.p)<pow(5.0+h.radius+pad,2) or p.distance_squared_to(h.root)<pow(3.7+pad,2):return false
	return true

static func _clear_props(r,p:Vector3,rad:float)->bool:
	var row=r.row_of(p.z)
	for i in range(maxi(0,row-2),mini(r.end,row+2)+1):
		for t in r.rows[i]:
			if (t.item>0 or t.kind in ["camp","spring"] or t.get("sign",false)) and p.distance_squared_to(t.p)<rad*rad:return false
	return true

static func _root(r,mail:Array,other:Array,part:int,p:Vector3,a:Vector3,b:Vector3,back:Vector3):
	var radius=RADII[r.zone]
	var start=atan2(back.z,back.x)
	# Look first towards the approaching player, then around the ends.
	for j in 24:
		var side=-1 if j%2 else 1
		var angle=start+side*((j+1)/2)*PI/6.
		var dx=cos(angle)
		var dz=sin(angle)
		var extra=absf((b.x-a.x)*dx+(b.z-a.z)*dz)*.5
		var d=radius+extra+(2.12 if j<12 else 3.2)
		var q=Ground.point(r,part,p.x+dx*d,p.z+dz*d)
		if absf(q.y-p.y)>3.8 or not _open(r,q,part,.80):continue
		if Ground.basin(r,part) and Ground.island(r,part,q)!=Ground.island(r,part,p):continue
		if d2(q,a,b)<pow(radius+1.4,2):continue
		if not _avoid(r,mail,other,q,1.0) or not _clear_props(r,q,1.55):continue
		var ok=true
		for axis in [Vector3.RIGHT,Vector3.LEFT,Vector3.FORWARD,Vector3.BACK]:
			var t=q+axis*.44
			t.y=Ground.height(r,part,t.x,t.z)
			if absf(t.y-q.y)>.48 or r.roof(t)<9999. or r.upper_floor(t)>t.y+.04:
				ok=false
				break
		if ok:return q
	return Vector3.INF

static func _fits_surface(r,p:Vector3,a:Vector3,b:Vector3,radius:float)->bool:
	var part=r._area(-p.z)
	var bay=Ground.basin(r,part)
	var owner=Ground.island(r,part,p) if bay else -1
	# Sample the perimeter before authorising a site. The emergency tap
	# and the visual mesh must live on one side of a cliff, not bridge a
	# deep gorge just because its centre happens to be a good foothold.
	var spread=[1.8,5.9,4.3,4.3,4.3,4.3,4.3,1.8,5.9,1.8,4.3][r.zone]
	var axis=b-a
	axis.y=0.
	var line=axis.length_squared()>.1
	axis=axis.normalized() if line else Vector3.RIGHT
	var side=Vector3(-axis.z,0.,axis.x)
	var low=minf(p.y,minf(a.y,b.y))
	var high=maxf(p.y,maxf(a.y,b.y))
	for i in range(0,64 if line else 48):
		var v:Vector3
		if i<48:
			var angle=TAU*i/48.
			var way=cos(angle)
			v=(b if way>=0. else a)+(axis*way+side*sin(angle))*radius
		else:
			var f=(i-48)%8
			v=a.lerp(b,(f+.5)/8.)+side*radius*(1. if i<56 else -1.)
		v.y=Ground.height(r,part,v.x,v.z)
		if bay and (Ground.island(r,part,v)!=owner or r.footing(v).y<.51):return false
		low=minf(low,v.y)
		high=maxf(high,v.y)
		if high-low>spread:return false
		if r.roof(v)<9999. or r.upper_floor(v)>v.y+.04:return false
	return true

static func _candidate(r,mail:Array,other:Array,points:Array,idx:int,part:int,lane:int,width:float,side:int,steep:bool):
	var v=points[idx]
	var dir=points[mini(idx+1,points.size()-1)]-points[maxi(idx-1,0)]
	dir.y=0.
	dir=dir.normalized() if dir.length_squared()>.01 else Vector3.FORWARD
	var cross=Vector3(-dir.z,0,dir.x)*side
	var t=v+cross*width
	var p=Ground.point(r,part,t.x,t.z)
	var z=r.zone
	var half=HALVES[z]
	var radius=RADII[z]
	if absf(p.y-v.y)>(5.6 if lane==0 else 11.):return {}
	if not _open(r,p,part,MIN_NORMAL[z]):return {}
	var n=Ground.normal(r,part,p)
	if steep and n.y>.76:return {}
	if not _avoid(r,mail,other,p,radius+half*.55):return {}
	if not _clear_props(r,p,minf(2.2,radius+.7)):return {}
	var a=p
	var b=p
	if half>0.:
		var axis=Vector3(-n.z,0,n.x)
		axis=axis.normalized() if axis.length_squared()>.014 else cross
		if Ground.basin(r,part):axis=dir
		if axis.dot(cross)<0:axis=-axis
		a=Ground.point(r,part,p.x-half*axis.x,p.z-half*axis.z)
		b=Ground.point(r,part,p.x+half*axis.x,p.z+half*axis.z)
		for end in [a,b]:
			if absf(end.y-p.y)>2.5 or not _open(r,end,part,.32):return {}
			if not _avoid(r,mail,other,end,radius) or not _clear_props(r,end,1.12):return {}
	# The reference route must have a passable side, even with no gear.
	if lane==0 or z in [1,3,5,6,8,10]:
		for q in points:
			if absf(q.z-p.z)>7. or absf(q.y-p.y)>7.:continue
			if d2(q,a,b)<pow(radius+(.38 if z not in [0,9] else .05),2):return {}
	if not _fits_surface(r,p,a,b,radius):return {}
	var root=_root(r,mail,other,part,p,a,b,v-p-dir*2.4)
	if not root.is_finite():return {}
	return shape(r,other.size(),part,lane,p,a,b,root)

static func _bay(r,mail:Array,other:Array,part:int,lane:int,seed_num:int)->Dictionary:
	var w=r.walls[part]
	var islands=[]
	for item in w.islands:
		if item.role>1 or minf(item.rx,item.rz)<4.15 or item.get("hot",false):continue
		if not Ground.usable(r,part,item.p):continue
		var score=minf(item.rx,item.rz)+(20. if item.role==lane else 0.)
		score+=posmod(item.id*231+seed_num,37)*.023
		islands.append([score,item])
	islands.sort_custom(func(a,b):return a[0]>b[0] if a[0]!=b[0] else a[1].id<b[1].id)
	var clearance=RADII[r.zone]+(.58 if r.zone!=9 else .39)
	# Keep a passer's landing footprint open. On a shelf, vines run along
	# the platform rim instead of dangling past its unsupported edge.
	for candidate in islands:
		var island=candidate[1]
		var center=island.p
		if not Ground.clear_of_station(r,part,center,2.):continue
		var best=maxf(clearance,2.12)
		for radius in [best+.45,best,best+1.15]:
			if radius+RADII[r.zone]>maxf(island.rx,island.rz)*1.07:continue
			for turn in 16:
				var angle=TAU*float((turn*7+seed_num)%16)/16.
				var tangent=Vector3(cos(angle),0.,sin(angle))
				var points=[center-tangent*.4,center,center+tangent*.4]
				var h=_candidate(r,mail,other,points,1,part,lane,radius,1,false)
				if h.is_empty():continue
				if Ground.island(r,part,h.p)!=island.tor:continue
				return h
	return {}

static func _find(r,mail:Array,other:Array,points:Array,part:int,lane:int,seed_num:int):
	if Ground.basin(r,part):return _bay(r,mail,other,part,lane,seed_num)
	if points.size()<3:return {}
	var n=points.size()
	var index=posmod(seed_num,n)
	var side=-1 if (seed_num/5)%2 else 1
	var offset=RADII[r.zone]+HALVES[r.zone]
	var widths=[offset+.87,offset+1.8,offset+3.] if lane==0 else [8.7,12.1,15.5,6.8]
	var steep=lane==1 and r.zone in [1,8]
	for k in widths.size():
		var wanted=steep and k<1
		for i in n:
			var at=(index+i)%n
			for direction in [side,-side]:
				var h=_candidate(r,mail,other,points,at,part,lane,widths[k],direction,wanted)
				if not h.is_empty():return h
	return {}

static func plan(r,mail:Array)->Array:
	var result=[]
	var groups=[[],[],[],[]]
	for v in r.safe_line:
		var part=r._area(-v.z)
		if -v.z-r.segment_z[part]>=8. and r.segment_z[part+1]+v.z>=8.:
			groups[part].append(v)
	var base=r.terrain_seed*713+r.zone*8123+1039
	for part in 4:
		for lane in 2:
			var h=_find(r,mail,result,groups[part],part,lane,base+part*471+lane*3947)
			if not h.is_empty():result.append(h)
	# Very narrow passes can lose a shoulder beside a cave. Place this
	# optional encounter in a different stretch, never inside a camp.
	if result.size()<8:
		for part in 4:
			if result.size()>=8:break
			var h=_find(r,mail,result,groups[part],part,0,base+part*577+73)
			if not h.is_empty():result.append(h)
	return result
