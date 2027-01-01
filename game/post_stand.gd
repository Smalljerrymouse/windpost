extends Node3D
## Field sorting desks. All geometry lives in the camp's frame. The two slots
## present two original orders. A living parcel can sit on a third, raised shelf.
const Batch=preload("res://alpine_mesh.gd")
const Site=preload("res://parcel_site.gd")
const U=Vector3.UP
const X=Vector3.RIGHT
const Z=Vector3.BACK
const INK=Color("143347")
const SEA=Color("087b88")
const SURF=Color("50d8cd")
const CREAM=Color("fff0c7")
const RED=Color("ff492b")
const BRASS=Color("ec9b3c")
const GOLD=Color("ffd867")
const OAK=Color("a05a36")
const BOOT=Color("542f29")
const MAST=Vector3(.6,0,-.25)
const LAMP=MAST+U*2.02
const SLOT=Vector3(0,.93,.035)
const SIGNAL_HEIGHT=[1.767,1.978,1.868,1.696]
enum { DESK, PLAN, ICE, CHIME, NEST, PENNANT, IDLE, EXPECTING, STAMPED, TORN }

var _stations=[]
var _time=0.
var _meshes={}
# Near and distant desks use identical pivot points and touch targets.
# Keep the detailed set per scene and swap only across the two distances.
const Cabinet=preload("res://letterpress_desk.gd")
var _fine={}
var _paint:StandardMaterial3D
var _flight:Node3D
var roost=preload("res://nest_roost.gd").new()

# Small inlaid postmark on the cabinet, echoed on the signed receipt.
func _letter(m,p:Vector3,n:Vector3,s:float):
	var a=X*.195*s
	var h=U*.12*s
	var z=n*.006*s
	m.quad(p-a-h,p+a-h,p+a+h,p-a+h,CREAM*.91)
	m.tri(p-a+h+z,p+a+h+z,p-h*.5+z,BOOT)
	m.tri(p-a+h+z*2,p+a+h+z*2,p-h*.31+z*2,CREAM)
	m.pole(p+z*2,p+z*4,.045*s,.04*s,RED,8)

# Octagonal edging gives the painted plinth a rolled, worn rim.
func _edge(m,y:float,w:float,d:float,h:float,c:Color):
	var a=Vector3(w-.074,y,d)
	var b=Vector3(w,y,d-.074)
	var ring=[a,b,Vector3(b.x,y,-b.z),Vector3(a.x,y,-a.z)]
	for i in 4:ring.append(ring[i].rotated(U,PI))
	for i in 8:
		var lo=ring[i]
		var hi=ring[(i+1)%8]
		var tint=c*(.865+.126*cos(i*.7854-.55))
		m.band(lo,hi,hi+U*h,lo+U*h,tint*.76,tint)
		m.tri(lo+U*h,hi+U*h,U*(y+h),c*1.05)
		m.tri(hi,lo,U*y,c*.54)

func _desk(m):
	_edge(m,-.085,.538,.296,.174,INK)
	_edge(m,.089,.521,.29,.038,BRASS)
	_edge(m,.127,.482,.264,.579,SEA)
	_edge(m,.706,.517,.287,.046,INK)
	_edge(m,.752,.675,.353,.109,OAK)
	_edge(m,.861,.693,.373,.059,BRASS)
	for side in [-1,1]:
		var n=Z*side
		var mark=U*.406+n*.266
		_letter(m,mark,n,1.)
		for k in [-1,1]:
			for i in 3:
				var p=mark+X*k*.223+U*(.067-i*.058)
				var b=p+X*k*(.134-.026*i)+U*.029
				m.quad(p,b,b+U*.033,p+U*.033,CREAM)
			m.box(U*.415+X*.386*k+n*.265,Vector3(.027,.578,.012),SURF)
		var end=X*side*.484+U*.465
		m.box(end,Vector3(.025,.155,.189),INK)
		m.box(end+X*.034*side,Vector3(.071,.058,.221),BRASS)
		# Separate dark rubber pads under the two consignments.
		var pad=SLOT+X*.295*side-U*.01
		m.box(pad,Vector3(.549,.02,.546),Color("15545a"))
		for k in 8:
			var x=(k-3.5)*.136
			var a=Vector3(x-.084,.756,.354*side)
			var b=a+X*.13
			m.quad(a,b,b+X*.056+U*.099,a+X*.056+U*.099,RED if k%2 else CREAM)
	m.pole(MAST+U*.91,LAMP,.033,.027,INK,8,false)
	for h in [.92,1.0,1.55,1.91]:
		m.pole(MAST+U*h,MAST+U*(h+.045),.049,.049,BRASS,8)
	m.pole(LAMP-U*.062,LAMP,.065,.146,BRASS,8)
	for i in 4:
		var a=LAMP+(X+Z).rotated(U,i*PI*.5)*.081
		m.pole(a,a+U*.211,.014,.014,BOOT,5,false)
	m.pole(LAMP+U*.204,LAMP+U*.234,.156,.149,INK,8,false)
	m.pole(LAMP+U*.234,LAMP+U*.317,.149,.038,BRASS,8)
	m.stone(LAMP+U*.341,Vector3.ONE*.049,GOLD)

func _light(m,mode:int):
	var color=[Color("82a7aa"),Color("a3fff2"),Color("fff47a"),Color("4c5660")][mode-IDLE]
	m.pole(LAMP,LAMP+U*.102,.096,.111,color,8,false)
	m.pole(LAMP+U*.102,LAMP+U*.205,.111,.096,color.lightened(.24),8,false)
	var p=MAST+U*1.369+Z*.043
	if mode==TORN:
		# A failed delivery also closes the order, but earns no seal.
		var lo=p-X*.12
		for i in 5:
			var a=lo+X*(.048*i)
			m.quad(a+U*.071,a+U*.071+X*.048,a+X*.048-U*.027,a-U*.094,Color("bc9065"))
		m.stone(p+U*.057+Z*.012,Vector3.ONE*.021,BOOT,5)
	elif mode==STAMPED:
		# A wax-sealed note stays pinned to the post after delivery.
		for side in [-1.,1.]:
			var b=p+X*.048*side-U*.164
			m.quad(p,p+X*.058*side,b+X*.056*side,b,RED)
		_letter(m,p+Z*.003,Z,.68)
		m.stone(p+U*.064+Z*.019,Vector3.ONE*.02,GOLD,5)

func _pennant(m):
	var prev=Vector3.ZERO
	for i in 5:
		var tip=Vector3(-[.07,.128,.229,.372,.487][i],-.007*i,.046*sin(i*1.76))
		var c=[RED,CREAM,RED,RED,CREAM][i]
		m.band(prev,tip,tip-U*.253,prev-U*.253,c,c*(.92+.055*sin(1.6*i)))
		prev=tip
	var end=prev-X*.214-Z*.056
	m.tri(prev,end,prev-U*.164,RED)
	m.tri(prev-U*.111,end-U*.249,prev-U*.255,RED*.93)

const Registered=preload("res://registered.gd")

func _mesh(kind:int)->ArrayMesh:
	if kind==NEST:return roost.model(0)
	if _meshes.has(kind):return _meshes[kind]
	if kind in [PLAN,ICE,CHIME]:
		_meshes[kind]=Registered.new().model(kind)
		return _meshes[kind]
	var m=Batch.new()
	match kind:
		DESK:_desk(m)
		PENNANT:_pennant(m)
		_:_light(m,kind)
	var data=[]
	data.resize(Mesh.ARRAY_MAX)
	data[Mesh.ARRAY_VERTEX]=m.vertices
	data[Mesh.ARRAY_COLOR]=m.colors
	var model=ArrayMesh.new()
	model.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data)
	model.surface_set_material(0,_paint)
	_meshes[kind]=model
	return model

func _part(holder:Node3D,kind:int,title:String,at:Vector3)->MeshInstance3D:
	var node=MeshInstance3D.new()
	node.name=title
	node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.mesh=_mesh(kind)
	node.position=at
	holder.add_child(node)
	return node

func _make_fine():
	var builder=Cabinet.new()
	_fine[DESK]=builder.desk()
	_fine[PENNANT]=builder.flag()
	for mode in range(IDLE,TORN+1):
		_fine[mode]=builder.lamp(mode-IDLE)

func _dress_desk(station,dist:float,mode:int):
	var detailed=dist<(20.*20. if station.detailed else 16.*16.)
	var changed=detailed!=station.detailed
	if changed:
		station.detailed=detailed
		station.frame.mesh=_fine[DESK] if detailed else _mesh(DESK)
		station.flag.mesh=_fine[PENNANT] if detailed else _mesh(PENNANT)
	if changed or station.mode!=mode:
		station.lamp.mesh=_fine[mode] if detailed else _mesh(mode)
		station.mode=mode

func setup(j):
	var d=j.get("dispatch")
	if not d or d.positions.is_empty():return
	_make_fine()
	_paint=StandardMaterial3D.new()
	_paint.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	_paint.vertex_color_use_as_albedo=true
	_paint.cull_mode=BaseMaterial3D.CULL_DISABLED
	var alpha=_paint.duplicate()
	alpha.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	for i in d.positions.size():
		var frame=_part(self,DESK,"Desk%d"%i,d.positions[i])
		var t=j.r.main[mini(i*j.r.length,j.r.end)]
		# Face both slots towards the centre of the camp. A fixed turn
		# from the trail heading put them one behind the other.
		var approach=t.p-frame.position
		frame.rotation.y=.30 if i==0 and j.r.shore() else atan2(approach.x,approach.z)
		Site._shadow(frame,alpha,.859,.482)
		var lamp=_part(frame,IDLE,"Lantern",Vector3.ZERO)
		var flag=_part(frame,PENNANT,"Pennant",MAST+U*1.872)
		var items=[]
		if i<d.positions.size()-1:
			var kinds=d.offers(i)
			for k in kinds.size():
				if kinds[k]==NEST:
					items.append([roost.make(self,frame),NEST])
					continue
				var node=_part(frame,kinds[k],"Parcel%d"%k,SLOT+X*(k*2-1)*.295)
				node.visibility_range_end=23.
				items.append([node,kinds[k]])
		frame.visible=false
		_stations.append({frame=frame,lamp=lamp,flag=flag,items=items,mode=IDLE,detailed=false})

# Test the projected physical parcels separately. The two pick areas can
# overlap at a distance. Prefer a mesh hit, then the nearer screen centre.
# Only the vacant pad takes a return. A new item needs a new gesture.
func pick(j,cam,pos:Vector2)->String:
	var d=j.dispatch
	if d==null:return ""
	if _toss:
		var loose=_toss.pick(j,cam,pos)
		if not loose.is_empty():return loose
	if _team:
		var other=_team.pick(j,cam,pos)
		if other!="":return other
	if d.cast.away():return ""
	var perch=roost.pick(j,cam,pos)
	if not perch.is_empty():return perch
	var i=d.station(j)
	if i<0 or i>=_stations.size() or d.finished(i):return ""
	var s=_stations[i]
	if not s.frame.is_visible_in_tree():return ""
	var best=INF
	var choice=""
	var eye=cam.project_ray_origin(pos)
	var end=eye+cam.project_ray_normal(pos)*18.
	var px=cam.get_viewport().get_visible_rect().size.y/720.
	for pair in s.items:
		var obj=pair[0]
		var kind=pair[1]
		var empty=d.active_kind()==kind and d.origin==i
		if not empty and not obj.visible:continue
		var bounds=AABB(Vector3(-.267,-.02,-.265),Vector3(.534,.09,.53)) if empty else obj.mesh.get_aabb()
		var point=obj.to_global(bounds.get_center())
		if cam.is_position_behind(point):continue
		var distance=cam.unproject_position(point).distance_to(pos)
		var contact=bounds.intersects_segment(obj.to_local(eye),obj.to_local(end))
		if contact==null and distance>clampf(154./maxf(1.,eye.distance_to(point)),36.,86.)*px:continue
		var score=distance if contact==null else -100.+obj.to_global(contact).distance_to(eye)
		if score>=best:continue
		var steps=ceili(eye.distance_to(point)/.18)
		var hidden=false
		for k in range(1,steps):
			if j.r.camera_blocked(eye.lerp(point,float(k)/steps)):
				hidden=true
				break
		if hidden:continue
		best=score
		choice="post|return|%d|%d"%[i,kind] if empty else ("post|take|%d|%d"%[i,kind] if not d.active_kind() else "")
	return choice

var _toss:Node3D
var _team
func tick(j,cam,dt:float,fp:bool=false):
	var d=j.get("dispatch")
	visible=d!=null
	if not visible:return
	if not _toss and (d.bait.visible() or not d.bait.letter.sites.is_empty()):
		_toss=preload("res://trail_crumbs.gd").new()
		add_child(_toss)
		_toss.setup(_paint)
	if _toss:_toss.tick(j,d.bait,cam,fp)
	if j.get("crew")!=null:
		if not _team:
			_team=preload("res://crew_art.gd").new()
			add_child(_team)
		_team.tick(self,j,cam,dt)
	if not _flight and (d.cast.aiming or d.cast.away()):
		_flight=preload("res://post_flight.gd").new()
		add_child(_flight)
		_flight.setup(self)
	roost.leave()
	if _flight:_flight.tick(self,j,cam,dt,fp)
	_time+=dt
	var carrying=d.active_kind()
	var eye=cam.global_position
	for i in _stations.size():
		var station=_stations[i]
		var dist=eye.distance_squared_to(station.frame.position)
		station.frame.visible=dist<54.*54.
		if not station.frame.visible:continue
		var incoming=carrying>0 and i==d.origin+1
		var receipt=i>0 and d.finished(i-1)
		var mode=EXPECTING if incoming else (STAMPED if receipt else IDLE)
		if mode==STAMPED and d.get("receipts") is Dictionary and d.receipts[i-1][1]<=0:mode=TORN
		_dress_desk(station,dist,mode)
		var flag=station.flag
		flag.position.y=SIGNAL_HEIGHT[mode-IDLE]
		flag.rotation.y=sin(_time*3.1+i)*(.23 if incoming else .1)
		var cleared=not station.items.is_empty() and d.finished(i)
		for item in station.items:
			item[0].visible=not cleared and not incoming and not (d.origin==i and carrying==item[1])
	roost.place(self,j,_stations,cam,_time,dt)
