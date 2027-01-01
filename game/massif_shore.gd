extends RefCounted
const Batch=preload("res://alpine_mesh.gd")
const U=Vector3.UP
const X=Vector3.RIGHT
const Z=Vector3.BACK
const CANVAS=Color("fff4d2")
const TIMBER=Color("9d6240")
const ROPE=Color("d4a76b")
const RED=Color("e95133")
const SHADE=Color("40384d")
const SEA=Color("1f6575")
const Strand=preload("res://grove_strand.gd")
const FireCraft=preload("res://campfire_craft.gd")
var r
var island=false
var rng=RandomNumberGenerator.new()
var wood=Batch.new()
var grove=Strand.new()
var close=Batch.new()
var canopy_material:ShaderMaterial
var shoreline_node
var detail_node
var palms=[]
var airborne
const Quality=preload("res://field_quality.gd")
const Stove=preload("res://depot_stove.gd")
const HOB=Vector3(-2.38,0,.12)
var rack
var cargo_set
var fittings=-1

func build(w):
	r=w.route
	island=w.zone==6
	rng.seed=r.terrain_seed+39941
	canopy_material=grove.begin(w)
	_landing(w)
	# The two first palms act as a proscenium. Leave the tidal gully,
	# the stone arch and the surviving mailboat fully accessible.
	for pose in [Vector3(-8.0,5.8,-10.56),Vector3(8.62,6.43,-9.82),Vector3(11.62,4.61,-11.12),Vector3(-12.87,5.23,-16.8),Vector3(14.5,8.4,-24),Vector3(18.15,6.8,-34.1),Vector3(-8.03,8.7,-45.2),Vector3(15.7,6.71,-49.8),Vector3(-39.32,6.9,-13.61),Vector3(30.18,8.63,-6.1),Vector3(-22,8.4,-2.6)]:
		_plant(w,pose.x,pose.z,pose.y)
	for k in 105:
		var x=rng.randf_range(-54,60)
		var z=rng.randf_range(-78,-5.1)
		if absf(x)<9 or (absf(x)<16 and z>-32): continue
		if rng.randf()<0.57 and z>-46: continue
		_plant(w,x,z,rng.randf_range(4.5,10.4))
	_beachcombing(w)
	_dunes(w)
	if island: _coral_gates(w)
	else: _islets(w)
	_flock(w)
	grove.strand(w,self)
	grove.finish(w)
	shoreline_node=wood.emit(w,w.pm,"CoastalGrove")
	detail_node=close.emit(w,w.geology_mat,"WrackLine")
	wood=null
	close=null

func _clear(x:float,z:float,distance:float)->bool:
	if absf(x)<4.8 or absf(x-r.trail_x(z))<3.41: return false
	if x< -31 and z> -1.0: return false
	for a in r.passages:
		if absf(a.x-x)<a.w+2 and absf(a.z-z)<a.l+2: return false
	for t in r.tiles:
		if absf(t.p.z-z)>5.7: continue
		var d=4.08 if t.get("sign",false) else distance
		if Vector2(x-t.p.x,z-t.p.z).length_squared()<d*d: return false
	for b in r.bridges:
		var a=Vector2(b.from.x,b.from.z)
		var q=Vector2(b.to.x,b.to.z)
		var p=Vector2(x,z)
		if p.distance_squared_to(Geometry2D.get_closest_point_to_segment(p,a,q))<10.2: return false
	return true

func _plant(w,x:float,z:float,h:float):
	if not _clear(x,z,2.9) or w.path_near(x,z,2.84): return
	var p=r.point(x,z)
	if p.y< -0.24 or r.normal_at(x,z).y<0.84: return
	for q in palms:
		if q.distance_squared_to(p)<9.24: return
	palms.append(p)
	w.trunks.append({"p":p,"radius":h*0.035+0.05})
	w.shade_requests.append([p,h*0.86,true])
	w.reserved.append([p,1.7])
	var d=Vector3(signf(x)*0.58,0,rng.randf_range(-0.71,0.78)).normalized()
	var end=p+U*h+d*h*rng.randf_range(0.063,0.17)
	# Consume only the pre-existing shore sequence. Art variations live in a
	# separate stream, so changing leaf counts never moves the next tree.
	var phase=rng.randf()*TAU
	var lengths=[]
	for j in range(12):
		var lift=float(j)/11.0
		lengths.append(h*(0.50-0.13*lift)*rng.randf_range(0.81,1.06))
	grove.palm(p,h,end-p-U*h,phase,lengths)
	for j in range(5):
		var a=j*TAU/5
		var q=r.point(x+cos(a)*0.59,z+sin(a)*0.59)
		_leaf_cluster(q,rng.randf_range(0.39,0.78))

func _leaf_cluster(p:Vector3,s:float):
	# Seven original blades, three draws per blade.
	for j in 7:
		rng.randf()
		rng.randf_range(0.36,1.27)
		rng.randf()
	grove.tuft(p,s)

func _landing(w):
	var center=HOB
	w.stoves[r.camps[0].id]=center
	w.shade_requests.append([center,0.96,false])
	# Preserve original 5 rng draws for flame heights so downstream shore RNG never shifts
	for j in range(5):
		rng.randf_range(0.27,0.48)
	FireCraft.hearth_bed(wood,center,Color("7b6656"),Color("a8937e"),TIMBER,Color("a77a55"),r.terrain_seed+17)
	var embers=FireCraft.build_flame(w.animations,center+U*0.13,r.terrain_seed+17,"Embers")
	w.flames.append([embers,0.0])
	# The foliage cutaway erases props close to the camera. The parcels
	# actually support DriftMail, so keep their surfaces solid at arm's reach.
	var luggage=Batch.new()
	var parcel=Vector3(2.71,0,-0.51)
	w._landing_parcel(luggage,parcel,1.16,Color("ad7347"))
	w._landing_parcel(luggage,parcel+U*0.51,0.79,Color("d79860"))
	w.shade_requests.append([parcel,0.85,false])
	_beached_gear(luggage)
	var pole=parcel+X*0.37-Z*0.46
	luggage.pole(pole,pole+U*1.75,0.044,0.033,TIMBER)
	for ring in [1.06,1.09,1.12,1.72]:
		luggage.pole(pole+U*ring,pole+U*(ring+.031),.052,.052,ROPE,8)
	luggage.stone(pole+U*1.776,Vector3.ONE*.069,Color("ffc74a"),7)
	cargo_set=luggage
	fittings=Quality.level_from_low(Quality.applied_low())
	rack=_fitted(fittings).emit(w,w.geology_mat,"LandingRack")
	rack.visibility_range_end=64.
	var token=Batch.new()
	w._token(token,RED)
	var flag=token.emit(w.animations,w.geology_mat,"CastawayFlag")
	flag.visibility_range_end=64.
	flag.position=pole+U*1.72
	flag.scale=Vector3.ONE*0.56
	w.fabric.append([flag,0.0])
	var Emblems=preload("res://emblem_craft.gd")
	for j in range(9):
		var q=Vector3((0.18 if j%2 else -0.18)-j*0.11,0.008,-1.0-j*0.36)
		var yaw=0.22 if j%2 else -0.26
		Emblems.frog_print(wood,q,yaw,Color("b48358"),Color("ebd09e"))

# Keep the stove inside the landing batch, with the same detail levels as
# later camps. Never rebuild the cargo, scatter or tree collision on a switch.
func _fitted(grade:int):
	var m=Batch.new()
	m.vertices=cargo_set.vertices.duplicate()
	m.colors=cargo_set.colors.duplicate()
	Stove.hearth(m,HOB,Color("36afa3"),grade)
	return m

func _stove(grade:int):
	if fittings==grade or not rack:return
	var m=_fitted(grade)
	var buffers=[]
	buffers.resize(Mesh.ARRAY_MAX)
	buffers[Mesh.ARRAY_VERTEX]=m.vertices
	buffers[Mesh.ARRAY_COLOR]=m.colors
	var mesh=ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,buffers)
	mesh.surface_set_material(0,rack.mesh.surface_get_material(0))
	rack.mesh=mesh
	fittings=grade

func _beached_gear(m):
	# One bent mooring line, end tucked under the last turn. Leave sand
	# visible through the centre instead of using a stack of solid discs.
	var hub=Vector3(3.13,.033,.17)
	var prev=hub+X*.257
	for k in range(1,65):
		var a=TAU*k/16.
		var q=hub+Vector3(cos(a),0,sin(a))*(.257-.00087*k)+U*.0036*k
		m.pole(prev,q,.032,.032,ROPE if k%3 else ROPE.darkened(.088),5,false)
		prev=q
	for q in [hub+Vector3(.204,.155,.17),hub+Vector3(.17,.096,.29),hub+Vector3(.041,.011,.394),hub+Vector3(-.174,.0,.42),hub+Vector3(-.27,.0,.526)]:
		m.pole(prev,q,.032,.032,ROPE,5,false)
		prev=q
	m.pole(prev,prev-X*.03+Z*.046,.035,.03,SEA,6)
	# Tapered paddle. A worn tip and the same cream-red stripe as the flag.
	var root=Vector3(2.072,.058,.157)
	var run=Vector3(-.21,0,.978).normalized()
	var across=run.cross(U)
	m.pole(root-run*.69,root+run*.398,.046,.039,TIMBER,7)
	m.pole(root-run*.674-across*.083,root-run*.674+across*.083,.042,.042,TIMBER,6)
	var edge=root+run*.339
	var width=.043
	for spec in [[.497,.14,TIMBER],[.733,.16,Color("cc7c3f")],[.792,.16,CANVAS],[.861,.16,RED],[.925,.151,TIMBER],[.979,.124,Color("734635")]]:
		var next=root+run*spec[0]
		var left=edge-across*width
		var right=edge+across*width
		var a=next-across*spec[1]
		var b=next+across*spec[1]
		m.band(left,right,b,a,spec[2]*.91,spec[2])
		m.quad(left,a,a-U*.046,left-U*.046,TIMBER*.66)
		m.quad(right,b,b-U*.046,right-U*.046,TIMBER*.78)
		edge=next
		width=spec[1]
	m.quad(edge-across*width,edge+across*width,edge+across*width-U*.046,edge-across*width-U*.046,TIMBER*.6)

func _beachcombing(w):
	for i in 315:
		var p=r.point(rng.randf_range(-47,48),rng.randf_range(-55,16))
		if p.y< -2.95 or p.y>4.5 or r.normal_at(p.x,p.z).y<0.87: continue
		if absf(p.x)<2.4 or p.length()<4.1: continue
		var s=rng.randf_range(0.041,0.24)
		var a=rng.randf()*TAU
		if i%10==0:
			# Five-armed sculpted sea stars with raised central boss & curved tapered arms
			var star_c=Color("f27c4f") if i%20==0 else Color("e86846")
			var star_hi=Color("ffba85")
			close.stone(p+U*0.022,Vector3(0.36,0.18,0.36)*s,star_hi,6,a,0.88)
			for k in 5:
				var f=a+k*TAU/5
				var d=Vector3(cos(f),0,sin(f))
				var side=d.cross(U)*s*0.26
				var mid_arm=p+d*s*0.72+U*0.036
				var tip=p+d*s*1.42+U*0.014
				close.band(p-side+U*0.028,p+side+U*0.028,mid_arm+side*0.58,mid_arm-side*0.58,star_c,star_hi)
				close.wash(mid_arm-side*0.58,mid_arm+side*0.58,tip,star_c,star_c,star_c.darkened(0.16))
		elif i%7==0 and p.y> -0.2:
			_leaf_cluster(p,s*1.79)
		else:
			var hue=[Color("f7dfb1"),Color("ad765c"),Color("e8a978"),CANVAS][i%4]
			close.stone(p,Vector3(1.13,0.48,0.68)*s,hue,6,a,0.82)
	for j in range(23):
		var x=rng.randf_range(-57,51)
		var z=rng.randf_range(-45,-3.3)
		if not _clear(x,z,3.14) or w.path_near(x,z,3.62): continue
		var p=r.point(x,z)
		if p.y< -2 or p.y>2.9 or r.normal_at(x,z).y<0.96: continue
		var a=rng.randf()*TAU
		var d=Vector3(cos(a),0,sin(a))
		var length=rng.randf_range(0.59,1.53)
		var q=r.point(x+d.x*length,z+d.z*length)
		if absf(p.y-q.y)>0.33: continue
		grove.drift(p,q)
		w.shade_requests.append([p.lerp(q,0.5),0.61,false])
		if j%3==1: w._parcel(wood,p+X*0.43,1.26,TIMBER)

func _dunes(w):
	# Small windbreaks grow above the salt line on sheltered banks. Do not
	# consume the centre lane, the return trail or the approach to the arch.
	for k in range(77):
		var x=rng.randf_range(-39,39)
		var z=rng.randf_range(-60.0,-6.7)
		if absf(x)<5.3 or w.path_near(x,z,2.23): continue
		if not _clear(x,z,1.81): continue
		var p=r.point(x,z)
		if p.y<0.03 or p.y>15.0 or r.normal_at(x,z).y<0.76: continue
		var size=rng.randf_range(0.38,1.04)
		for j in 3:
			var a=j*2.39
			var q=r.point(x+cos(a)*0.41,z+sin(a)*0.41)
			_leaf_cluster(q,size*(1.07-j*0.15))
		w.shade_requests.append([p,1.2*size,false])
		if k%3==0:grove.bracts(p,size)
	for k in [Vector2(-7.81,-8.0),Vector2(-9.17,-8.5),Vector2(-10.2,-7.9),Vector2(-6.3,-9.72),Vector2(6.29,-7.89),Vector2(7.11,-7.88)]:
		if not _clear(k.x,k.y,1.64) or w.path_near(k.x,k.y,2.39): continue
		var at=r.point(k.x,k.y)
		_leaf_cluster(at,1.05)
		var stone=Color("b5825c").lerp(CANVAS,rng.randf()*0.33)
		close.stone(at-U*0.13,Vector3(0.39,0.34,0.31),stone,5)
		w.shade_requests.append([at,0.89,false])

func _coral_gates(w):
	var a=r.passages[0] if not r.passages.is_empty() else null
	if a==null: return
	for side in [-1,1]:
		# Tiny fan corals and shell spirals stay below the courier's knees.
		for j in range(39):
			var n=6.67+j*0.87
			var x=(6.11+sin(j*4.34)*1.36+float((j*7)%5)*2.52)*side
			var p=r.point(x,-n)
			if p.y< -1.4 or p.y>7.5 or w.path_near(x,-n,2.78): continue
			if absf(x-a.x)<a.w and absf(-n-a.z)<a.l: continue
			if r.normal_at(x,-n).y<0.73: continue
			var height=0.43+0.17*sin(j*3.7)
			var stem=p+U*height*0.57
			var ink=Color("f27358") if j%3 else Color("f3b33d")
			close.pole(p-U*0.063,stem,0.079,0.053,ink,5,false)
			for k in range(-2,3):
				var fork=stem+Vector3(k*0.119,height*0.177,0.087*cos(j+k))
				var high=fork+U*height*(0.51-absf(k)*0.091)
				# Thin forked blades silhouette better than five tiny
				# cylinders at phone resolution. One face from each angle.
				var edge=(X*.029+Z*(.017 if k%2 else -.012))
				close.band(stem-U*.038-edge,stem-U*.038+edge,fork+edge,fork-edge,ink*.68,ink)
				close.band(fork-edge,fork+edge,high+edge,high-edge,ink,ink.lerp(CANVAS,.29))
				close.tri(high-edge*1.16,high+edge*1.16,high+U*.055,CANVAS)
				close.tri(fork-Z*.031,fork+Z*.031,high+U*.017,ink*.83)
			w.shade_requests.append([p,0.72,false])
	# Suspended shell buoys mark the safe end of the tidal tunnel.
	for i in range(7):
		var x=a.x+a.w*((i-3)/4.4)
		var z=a.z+a.l
		var q=Vector3(x,r.ceiling_pos(a,x,z),z)
		var length=0.45+0.24*((i+1)%3)
		var tip=q-U*length+Z*0.22
		wood.pole(q,tip,0.031,0.031,ROPE,4,false)
		wood.stone(tip,Vector3(0.21,0.27,0.24),CANVAS if not i%2 else RED,6)
		wood.pole(tip-U*0.27,tip-U*0.5,0.122,0.046,SEA,6)

func _islets(w):
	var m=Batch.new()
	for k in range(16):
		var a=rng.randf_range(-0.32,3.14)
		var center=Vector3(cos(a)*rng.randf_range(133,207),-3.4,sin(a)*rng.randf_range(106,205))
		var size=rng.randf_range(2.5,13.0)
		for j in range(4):
			var p=center+Vector3(rng.randf_range(-7.1,6.9),-2.3,rng.randf_range(-4,5))
			var v=Vector3(rng.randf_range(0.51,1.15),rng.randf_range(0.48,1.34),0.73)*size
			m.stone(p,v,Color("466775"),7)
			m.stone(p+U*v.y*0.69,Vector3(v.x*0.69,v.y*0.36,v.z*0.71),Color("519667"),6)
	m.emit(w,w.geology_mat,"Reefs")

func _flock(w):
	var m=Batch.new()
	for k in range(9):
		var p=Vector3(rng.randf_range(-8,8),rng.randf_range(-2,2),rng.randf_range(-6,6))
		for j in [-1,1]:
			var joint=p+X*0.53*j+U*rng.randf_range(0.14,0.47)
			m.tri(p-Z*0.11,p+Z*0.19,joint,CANVAS)
			m.tri(joint,p+Z*0.13,p+X*1.11*j+U*0.21,CANVAS)
			m.tri(joint,p+X*1.11*j+U*0.21,p+X*1.32*j+U*0.036,SHADE)
	airborne=m.emit(w.animations,w.geology_mat,"Gulls")

func tick(t:float,p:Vector3,low:bool):
	_stove(Quality.level_from_low(low))
	if detail_node: detail_node.visible=p.z> -94.0
	grove.update_detail(low)
	if shoreline_node: shoreline_node.visible=p.z> (-166 if low else -246)
	canopy_material.set_shader_parameter("phase",t)
	if airborne:
		airborne.visible=not low and p.z> -164
		airborne.position=Vector3(29.8*cos(t*0.146+1.17),13.4+2.71*sin(0.33*t),-47.16+24.6*sin(0.146*t+1.17))
		airborne.rotation.y=-(0.146*t+1.17)
		airborne.rotation.z=0.24*sin(t*0.67)
