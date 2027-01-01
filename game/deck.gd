extends "res://massif.gd"
## The promenade uses the same query API as the mountains, but its collision
## geometry is shared with the liner meshes. -Z goes forward, +X is starboard.
const GALLERY_Y=-4.55
const STAIR_HEAD=5.05
const STAIR_FOOT=14.75
const STAIR_X=2.80
const GALLERY_X=12.45
const GALLERY_MIN=-11.6
const GALLERY_MAX=20.35
const LIMIT=14.8
const FORE=-52.0
const AFT=23.0
const RISE=2.24
const POOL_Z=-19.0
const HULL=[[23.0,10.8],[19.0,14.1],[14.0,14.8],[-31.0,14.8],[-39.0,11.8],[-47.0,6.4],[-52.0,1.72]]
var spots=[]
var cabinets=[]
var exhibits=[]
var interior=[]
var practice=[]
var solids=[]
var sunbeds=[]
var plants=[]
var stanchions=[]
var sofas=[]
var shades=[]
var lightposts=[]

func build(s:int,level:int,difficulty:int):
	code=s
	stage=-1
	mode=difficulty
	title="晴海号"
	biome=0
	weather=0
	end=9
	length=9
	wind_phase=0.0
	peak=RISE
	drift=0
	stamps=0
	terrain_seed=s
	rng.seed=7134
	for group in [main,rows,tiles,hazards,bridges,camps,practice,solids,sunbeds,plants,stanchions,sofas,shades,lightposts,cabinets,exhibits,interior]:
		group.clear()
	spots=[
		{"id":0,"key":"passport","name":"登船护照","p":Vector3(-4.5,0,-3.8)},
		{"id":1,"key":"wardrobe","name":"换装镜","p":Vector3(4.5,0,-3.8)},
		{"id":2,"key":"chart","name":"航海桌","p":Vector3(0,0,-8.8)},
		{"id":3,"key":"bell","name":"启航钟","p":Vector3(0,RISE,-40.0)},
		{"id":4,"key":"museum","name":"荣誉展厅","p":Vector3(0,0,STAIR_HEAD)}
	]
	_gallery()
	_box(-4.5,-3.8,3.18,1.12,2.87)
	_ring(0,-48.35,.16,9.12)
	_box(4.5,-3.8,2.23,0.94,2.86)
	_ring(0,-8.8,1.41,1.57)
	_box(0,-40,2.18,0.88,4.12)
	_box(0,16.8,7.0,5.6,14.5)
	_box(6.95,-4.2,1.66,0.74,2.0)
	_box(-6.95,-4.2,1.66,0.74,2.0)
	for side in [-1,1]:
		_ring(side*9.0,-34.5,.136,4.)
		_box((STAIR_X+.101)*side,(STAIR_HEAD+STAIR_FOOT)*.5,.202,STAIR_FOOT-STAIR_HEAD,1.06)
		_ring((STAIR_X+.108)*side,STAIR_HEAD,.272,3.92)
		for z in [10.8,-30.4]:
			for w in [3.41,10.08]:
				if w==3.41 and z>0: continue
				_box(w*side,z,.092,5.64,.969)
		for z in [6.0,2.0,-2.0,-6.0]:
			stanchions.append(Vector3(9.4*side,0,z))
			_ring(9.4*side,z,0.36,7.0)
		for z in [5.0,-5.9]:
			plants.append(Vector3(7.6*side,0,z))
		for z in [-11.25,-26.5]:
			plants.append(Vector3(6.25*side,0,z))
		for z in [-41.8,-35.25]:
			plants.append(Vector3(7.2*side,RISE,z))
		for z in [2.45,-0.36]:
			sofas.append(Vector3(7.87*side,0,z))
			_box(7.87*side,z,1.04,2.62,1.21)
		for z in [-15.7,-22.8]:
			shades.append(Vector3(7.72*side,0,z))
			_ring(7.72*side,z,0.23,2.81)
			for k in [-1,1]:
				sunbeds.append(Vector3(7.62*side,0,z+1.02*k))
				_box(7.62*side,z+1.02*k,2.12,0.83,0.87)
		for z in [6.5,-9.5,-19.0,-26.3,-34.5,-43.4,15.0]:
			var x=(width_at(z)-0.97)*side
			lightposts.append(Vector3(x,_level(0,z),z))
			_ring(x,z,0.15,3.15)
		for z in [16.05,19.67]:
			plants.append(Vector3(5.33*side,RISE,z))
	for p in plants: _ring(p.x,p.z,0.61,2.65)
	# Training crates. Short, then tall, then a gap and a high stopping point.
	_platform(-11.56,-12.12,2.2,2.32,0.67)
	_platform(-11.58,-15.18,2.45,2.6,1.72)
	_platform(-11.68,-18.96,2.4,2.58,2.97)
	_platform(-11.48,-23.12,2.71,2.81,4.91)
	_platform(8.31,15.5,2.07,2.27,RISE+0.81)
	_platform(10.52,18.55,2.0,2.39,RISE+2.55)
	for i in range(end+1):
		rows.append([])
		var p=point(0,-i*5.0)
		var t=add_tile(p,4.0,3.0,i,0,"camp",0)
		t["sign"]=false
		main.append(t)
		camps.append(t)

func _gallery():
	for i in 8:
		var sign_z=-1 if i<4 else 1
		var x=(1.5-(i%4))*5.878*(-sign_z)
		var z=GALLERY_MAX-.626 if i<4 else GALLERY_MIN+.626
		var p=Vector3(x,GALLERY_Y,z)
		cabinets.append({"id":i,"p":p,"face":sign_z})
		interior.append({"c":Vector2(p.x,p.z),"r":Vector2(2.728,.471),"round":false,"h":3.82})
	for d in [["summit",0.,-3.41,2.42,3.193],["cup",0.,3.19,1.12,3.72],["knot",-8.45,8.97,1.19,2.711],["postmark",8.45,8.97,1.19,2.611],["craft",-8.45,-2.115,1.231,2.482],["kite",8.45,-2.115,1.231,3.064]]:
		var p=Vector3(d[1],GALLERY_Y,d[2])
		exhibits.append({"key":d[0],"p":p,"r":d[3]})
		interior.append({"c":Vector2(p.x,p.z),"r":Vector2(d[3],d[3]),"round":true,"h":d[4]})

func stair_height(z:float)->float:
	return GALLERY_Y*clampf(inverse_lerp(STAIR_HEAD,STAIR_FOOT,z),0.,1.)

func on_stairs(p:Vector3)->bool:
	if absf(p.x)>STAIR_X or p.z<STAIR_HEAD or p.z>STAIR_FOOT: return false
	var h=stair_height(p.z)
	return p.y>=h-.46 and p.y<=h+2.81

func in_museum(p:Vector3)->bool:
	if on_stairs(p): return p.z>STAIR_HEAD+3.14
	return p.y< -1.27 and p.z>GALLERY_MIN-.34

func floor_at(p:Vector3)->float:
	if on_stairs(p): return stair_height(p.z)
	if in_museum(p): return GALLERY_Y
	return height_at(p.x,p.z)

func near_cabinet(p:Vector3,radius:=3.15)->int:
	if not in_museum(p) or on_stairs(p): return -1
	var best=radius*radius
	var which=-1
	for a in cabinets:
		var d=p.distance_squared_to(a.p)
		if d<=best:
			which=a.id
			best=d
	return which

func _inside(p:Vector3)->Vector3:
	var q=Vector2(clampf(p.x,-GALLERY_X+.5,GALLERY_X-.5),clampf(p.z,GALLERY_MIN+1.405,GALLERY_MAX-1.405))
	var opening=absf(q.x)<STAIR_X-.25 and q.y>=STAIR_FOOT
	if not opening:
		var stair={"c":Vector2(0,(STAIR_HEAD+STAIR_FOOT)*.5),"r":Vector2(STAIR_X+.221,(STAIR_FOOT-STAIR_HEAD)*.5),"round":false}
		q=_push(q,stair,.305)
	for obj in interior: q=_push(q,obj,.312)
	return Vector3(q.x,p.y,q.y)

func _box(x:float,z:float,w:float,d:float,h:float):
	solids.append({"c":Vector2(x,z),"r":Vector2(w*0.5,d*0.5),"round":false,"h":h})

func _ring(x:float,z:float,radius:float,h:float):
	solids.append({"c":Vector2(x,z),"r":Vector2(radius,radius),"round":true,"h":h})

func _platform(x:float,z:float,w:float,d:float,h:float):
	practice.append({"p":Vector3(x,h,z),"rx":w*0.5,"rz":d*0.5,"base":_level(x,z)})

func width_at(z:float)->float:
	for i in range(1,HULL.size()):
		if z>=HULL[i][0]:
			return lerpf(HULL[i-1][1],HULL[i][1],clampf(inverse_lerp(HULL[i-1][0],HULL[i][0],z),0,1))
	return 1.72

func _level(_x:float,z:float)->float:
	# Both staircases are continuous colliders with 14 cm visual treads.
	return RISE*clampf(maxf((z-8.0)/5.6,(-z-27.6)/5.6),0,1)

func pool_edge(x:float,z:float)->float:
	var q=Vector2(absf(x)-2.7,absf(z-POOL_Z)-4.6)
	return maxf(0,q.x)*maxf(0,q.x)+maxf(0,q.y)*maxf(0,q.y)

func in_pool(p:Vector3)->bool:
	return pool_edge(p.x,p.z)<1.44

func height_at(x:float,z:float)->float:
	if z<FORE or z>AFT or absf(x)>width_at(z): return -10.0
	if absf(z-POOL_Z)<5.8 and absf(x)<3.9:
		var edge=sqrt(pool_edge(x,z))
		if edge<1.2: return -0.54*clampf((1.2-edge)/0.99,0,1)
	for t in practice:
		if absf(x-t.p.x)<=t.rx and absf(z-t.p.z)<=t.rz: return t.p.y
	return _level(x,z)

func normal_at(x:float,z:float)->Vector3:
	const T=0.07
	return Vector3(height_at(x-T,z)-height_at(x+T,z),2.0*T,height_at(x,z-T)-height_at(x,z+T)).normalized()

func row_of(z:float)->int:
	return clampi(roundi(-z/5),0,end)

func get_tile(p:Vector3,close:=0.0)->int:
	return row_of(p.z)

func trail_x(z:float)->float:
	return 0.0

func wind(clock:float)->float: return 0.0
func fog_line(clock:float,cp:int)->float: return -9999.0

func near_spot(pos:Vector3,radius:=3.0)->int:
	var best=radius*radius
	var which=-1
	for a in spots:
		var d=pos.distance_squared_to(a.p)
		if d<=best:
			which=a.id
			best=d
	return which

func _push(p:Vector2,solid:Dictionary,margin:float)->Vector2:
	var diff:Vector2=p-solid.c
	var r:Vector2=solid.r+Vector2.ONE*margin
	if absf(diff.x)>=r.x or absf(diff.y)>=r.y: return p
	if solid.round:
		if diff.length_squared()>=r.x*r.x: return p
		if diff.is_zero_approx(): diff=Vector2.RIGHT
		return solid.c+diff.normalized()*r.x
	if r.x-absf(diff.x)<r.y-absf(diff.y):
		p.x=solid.c.x+(-r.x if diff.x<0 else r.x)
	else:
		p.y=solid.c.y+(-r.y if diff.y<0 else r.y)
	return p

func clamp_deck(p:Vector3)->Vector3:
	if on_stairs(p):
		var limit=STAIR_X-(.444 if p.z<STAIR_HEAD+.42 else .321)
		return Vector3(clampf(p.x,-limit,limit),p.y,p.z)
	if in_museum(p): return _inside(p)
	var xz=Vector2(p.x,clampf(p.z,FORE+0.47,AFT-0.47))
	var width=width_at(xz.y)-0.5
	xz.x=clampf(xz.x,-width,width)
	for obj in solids:
		if absf(xz.y-obj.c.y)>obj.r.y+0.31 or absf(xz.x-obj.c.x)>obj.r.x+0.31: continue
		xz=_push(xz,obj,0.3)
	xz.y=clampf(xz.y,FORE+0.47,AFT-0.47)
	width=width_at(xz.y)-0.5
	return Vector3(clampf(xz.x,-width,width),p.y,xz.y)

func push_trees(pos:Vector3)->Vector3: return clamp_deck(pos)

func camera_blocked(p:Vector3,focus:Vector3=Vector3.INF)->bool:
	# From the lower landing the view can run parallel to the handrail.
	# A single ray misses the end post by centimetres while the near plane
	# still fills with its side. Taper the clearance on both sides, including
	# the open stairwell, without obstructing an actual descent.
	if focus.is_finite() and focus.y< -1.27 and focus.z>=STAIR_FOOT and p.z<STAIR_FOOT+.32 and p.z>STAIR_HEAD:
		var gap=maxf(0.0,absf(absf(p.x)-(STAIR_X+.09))-.94)
		if p.z<STAIR_FOOT+.31-gap*.64: return true
	# The three wooden columns project past the two long side panels.
	if p.y<-.42 and absf(p.x)>STAIR_X-.21 and absf(p.x)<STAIR_X+.46 and p.z>STAIR_HEAD-.29 and p.z<STAIR_FOOT+.29:
		return true
	var slot=absf(p.x)<STAIR_X-.105 and p.z>=STAIR_HEAD and p.z<STAIR_FOOT
	if slot:
		if p.y<stair_height(p.z)+.16: return true
		if p.z<STAIR_HEAD+.51 and p.y>2.751: return true
		if p.z>13.62 and p.y>-.429: return true
		return false
	var interior_view=(p.y<-.126 and absf(p.x)<GALLERY_X+.64 and p.z>GALLERY_MIN-.5)
	if focus.is_finite() and in_museum(focus) and not on_stairs(focus): interior_view=true
	if interior_view:
		if p.y<GALLERY_Y+.19 or p.y>-.516: return true
		if absf(p.x)>GALLERY_X-.242 or p.z<GALLERY_MIN+.25 or p.z>GALLERY_MAX-.25: return true
		if absf(p.x)<STAIR_X+.29 and p.z>STAIR_HEAD-.18 and p.z<STAIR_FOOT+.18:
			if p.z<STAIR_FOOT or absf(p.x)>STAIR_X-.104: return true
		for obj in interior:
			if p.y>GALLERY_Y+obj.h+.12: continue
			var d=Vector2(p.x,p.z)-obj.c
			if absf(d.x)>obj.r.x+.168 or absf(d.y)>obj.r.y+.168: continue
			if not obj.round or d.length()<obj.r.x+.168: return true
		return false
	if p.y<height_at(p.x,p.z)+0.18: return true
	if p.y>1.973 and p.y<3.166:
		for center in shades:
			if Vector2(p.x-center.x,p.z-center.z).length_squared()<3.98: return true
	for center in plants:
		if absf(p.y-center.y-2.45)<.61 and Vector2(p.x-center.x,p.z-center.z).length_squared()<1.31: return true
	for obj in solids:
		if absf(p.z-obj.c.y)>obj.r.y+0.16 or absf(p.x-obj.c.x)>obj.r.x+0.16: continue
		if p.y<=_level(p.x,p.z)+obj.h+0.1:
			if obj.round and Vector2(p.x,p.z).distance_to(obj.c)>obj.r.x+0.15: continue
			return true
	return false
