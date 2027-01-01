extends RefCounted
## Local ground frame for a loose supply. Keep the simulation's marker as
## the foot of the prop. No physics bodies, new random draws or HUD markers.
const Batch=preload("res://alpine_mesh.gd")
const U=Vector3.UP
const X=Vector3.RIGHT
const Z=Vector3.BACK
const INK=Color("32303b")
const IVORY=Color("fff0c8")
const DARK=Color("664032")
const WOOD=Color("a9744c")
const BRASS=Color("df983e")
const LEAF=Color("447839")
const SAGE=Color("95b94e")
const SEA=Color("197c80")
const BERRY=Color("c44937")
enum { SPROUT, PALM, LEDGE, LASHING, NAPKIN, POST, PITON, MAILBAG }
# The local top of each bed in metres. Slightly nest soft or pointed props.
const HEIGHT=[.131,.096,.164,.171,.148,.303,.052,.474]
static var beds={}
static var penumbra:ArrayMesh
static var contact={}

static func style(id:int)->int:
	match id:
		4:return POST
		2:return PITON
		17,33,34,37:return PALM
		1,3,5,8,13,22,26,29,36,38,39,40,41,42,45,47,48:return SPROUT
		6,7,14,19,30,31,32,35,43,44,46,49,50,51,52,53,54,55,56,57:return NAPKIN
		9,10,11,12,15,16,20,23,24,25,58,59,60,61,62,63,64:return LASHING
	return LEDGE

static func _sprout(m,palm:bool,ice:bool):
	var green=Color("3c7676") if ice else LEAF
	var light=Color("93c7ac") if ice else SAGE
	m.stone(U*.021,Vector3(.333,.126,.297),Color("74593e"),8)
	for i in (8 if palm else 6):
		var t=i*2.4
		var d=Vector3(cos(t),0,sin(t))
		var out=d.cross(U)
		var base=U*.081
		var mid=d*(.29 if palm else .216)+U*(.128+.036*(i%3))
		var tip=d*((.56 if palm else .379)+.034*(i%3))+U*(.058 if palm else .14+.083*(i%3))
		var wing=out*(.11 if palm else .134)
		var edge=mid-U*.045
		var c=green.lerp(light,.14*(i%4))
		for side in [-1,1]:
			var e=edge+wing*side
			var h=c if side<0 else c.lightened(.115)
			m.wash(base,mid,e,green*.55,h,h*.81)
			m.wash(e,mid,tip,h*.81,h,light)
			if palm:
				var notch=e.lerp(tip,.44)
				m.tri(mid,notch+wing*side*.21,e,h)
		if i%2==0:m.pole(mid,tip,.012,.001,light,3,false)
	if not palm:
		for i in 3:
			m.stone(Vector3(-.273+i*.067,.052,.13+i*.081),Vector3(.065,.054,.072),Color("827666"),5)

static func _slats(m,cloth:bool):
	# Broken cedar from a parcel. Keep the end grain and two nail heads.
	m.box(U*.033,Vector3(.61,.167,.42),DARK)
	for i in 3:
		var p=U*.108+Z*(i-1)*.167+X*(.021 if i==1 else -.014)
		var half=.344+.024*(i%2)
		m.box(p,Vector3(half*2,.058,.16),WOOD.lightened(i*.059))
		for side in [-1,1]:
			m.box(p+X*side*half,Vector3(.008,.045,.146),DARK.lightened(.12))
			if i!=1:m.disk(p+X*side*.285+U*.031,.014,.014,INK,5)
	if cloth:
		# Frayed folded lunch wrapper with woven checks at the two ends.
		for a in range(-3,3):
			for b in range(-3,3):
				var q=U*.15+X*(a+.5)*.106+Z*(b+.5)*.092
				var tint=IVORY if (a+b)%2 else Color("f6c396")
				m.quad(q-X*.053-Z*.046,q+X*.053-Z*.046,q+X*.053+Z*.046,q-X*.053+Z*.046,tint)
		for s in [-1,1]:
			var p=Z*.276*s+U*.15
			for i in 6:
				var a=p+X*(i-3)*.106
				var b=a+X*.106
				var d=Z*.04*s-U*.097
				m.band(a+d,b+d,b,a,Color("a7462f"),IVORY if i%2 else Color("e67949"))
				m.quad(a+d,b+d,b+d+U*.025,a+d+U*.025,IVORY)
	else:
		for s in [-1,1]:
			var p=X*.242*s
			m.box(p+U*.114,Vector3(.057,.068,.531),Color("594038"))
			m.box(p+U*.157,Vector3(.051,.028,.528),SEA)
			m.box(p+U*.098+Z*.268,Vector3(.071,.053,.009),BRASS)
			m.box(p+U*.099+Z*.274,Vector3(.042,.026,.008),DARK)
		m.box(U*.153,Vector3(.445,.036,.384),Color("396161"))

static func _bed(m,kind:int,ice:bool):
	match kind:
		MAILBAG:
			# A courier's saddlebag. The canvas lid is the support for the
			# loose item and the white envelope can be read from either side.
			m.box(U*.148,Vector3(.93,.478,.674),DARK)
			m.box(U*.249,Vector3(.97,.334,.699),Color("bf5334"))
			m.box(U*.402,Vector3(1.,.132,.742),Color("f18c42"))
			m.box(U*.445,Vector3(.92,.066,.622),SEA)
			for s in [-1,1]:
				m.box(X*s*.337+U*.242,Vector3(.085,.491,.768),INK)
				m.box(X*s*.337+U*.245,Vector3(.052,.497,.777),BRASS)
				var f=Z*s*.378+U*.26
				m.box(f,Vector3(.39,.217,.026),IVORY)
				for k in [-1,1]:
					m.pole(f+Z*s*.019-U*.026,f+Z*s*.019+X*k*.182+U*.087,.012,.012,DARK,4)
					m.box(f+X*k*.337+Z*s*.021,Vector3(.134,.115,.031),DARK)
					m.box(f+X*k*.337+Z*s*.041,Vector3(.094,.069,.026),BRASS)
				m.pole(f+Z*s*.021-U*.026,f+Z*s*.046-U*.026,.045,.043,BERRY,8)
		SPROUT,PALM:_sprout(m,kind==PALM,ice)
		POST:
			m.pole(-U*.14,U*.31,.065,.052,WOOD,6)
			m.pole(-X*.219+U*.262,X*.218+U*.262,.06,.062,DARK,6)
			for s in [-1,1]:
				m.pole(X*.184*s+U*.22,X*.184*s+U*.364,.023,.019,BRASS,5)
				m.stone(X*s*.114,Vector3(.152,.112,.136),Color("776456"),5)
		LASHING,NAPKIN:_slats(m,kind==NAPKIN)
		_:
			var c=Color("708c9b") if ice else Color("8d8174")
			m.stone(U*.007,Vector3(.44,.182,.35),c,8)
			m.pole(U*.065,U*.159,.348,.315,c.lightened(.16),8)
			for i in 5:
				var d=Vector3(cos(i*2.4),0,sin(i*2.4))
				m.stone(d*.33,Vector3(.101,.062+i*.019,.09),c.darkened(.056*i),5)
			if kind==PITON:
				for i in 4:
					var a=Vector3(.107,.176,0)
					var b=Vector3(cos(i*1.57),0,sin(i*1.57))*.193+U*.16
					m.tri(a,b,a+X*.026+Z*.024,INK)

static func _shadow(parent,alpha,rx:float,rz:float):
	var shade:MeshInstance3D
	if not penumbra:
		var m=Batch.new()
		var edge=Color(.098,.067,.086,0.)
		var core=Color(.066,.035,.068,.57)
		for i in 16:
			var a=Vector3(cos(i*PI/8.),0,sin(i*PI/8.))
			var b=Vector3(cos((i+1)*PI/8.),0,sin((i+1)*PI/8.))
			m.tri(Vector3.ZERO,a*.49,b*.49,core)
			m.band(a*.49,b*.49,b,a,core,edge)
		shade=m.emit(parent,alpha,"Contact")
		penumbra=shade.mesh
	else:
		shade=MeshInstance3D.new()
		shade.mesh=penumbra
		shade.name="Contact"
		shade.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		parent.add_child(shade)
	shade.scale=Vector3(rx,1,rz)
	shade.position.y=.017
	shade.visibility_range_end=11.

static func install(node,t,r,mat,alpha,sealed:bool):
	var normal=r.footing(t.p).normalized()
	if normal.y<.22:normal=U
	var slope=Basis(Quaternion(U,normal))
	if sealed:
		node.transform=Transform3D(slope,t.p)
		_shadow(node,alpha,.927,.606)
		return
	var kind=MAILBAG if t.get("kind")=="stranded" else style(t.item)
	var ice=r.biome==3
	# Make the front visible from the direction of approach. A small
	# deterministic turn breaks up the row without spinning in place.
	var turn=sin(float(t.id)*2.38+r.terrain_seed%97)*.51
	if kind==MAILBAG:
		turn+=atan2(t.approach.x-t.p.x,t.approach.z-t.p.z)
		# Keep the silhouette physical at every distance.
		node.model.visibility_range_end=31.
		if node.distant:node.distant.visible=false
	var ground=Transform3D(slope*Basis(U,PI+turn),t.p)
	node.model.rotation=Vector3.ZERO
	if t.item in [7,11,14,24,55]:
		node.model.rotation.x=1.31
	if not contact.has(t.item):
		var bottom=node.model.mesh.get_aabb().position.y
		if node.model.rotation.x!=0.:
			# Just once per tilted item. The rotated box alone would leave
			# long thin skewers and the telescope hanging above the cloth.
			bottom=INF
			for point in node.model.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
				bottom=minf(bottom,(node.model.basis*point).y)
		contact[t.item]=bottom
	if t.get("wash",false) and t.item==36:
		node.transform=Transform3D(Basis(U,PI+turn),t.p+U*(preload("res://wind_pear.gd").FRUIT-contact[t.item]))
		return
	var h=HEIGHT[kind]-contact[t.item]
	node.transform=ground.translated_local(U*h)
	var key=kind+int(ice)*10
	var bed:MeshInstance3D
	if not beds.has(key):
		var m=Batch.new()
		_bed(m,kind,ice)
		bed=m.emit(node,mat,"Bed")
		beds[key]=bed.mesh
	else:
		bed=MeshInstance3D.new()
		bed.mesh=beds[key]
		bed.name="Bed"
		bed.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.add_child(bed)
	bed.position=-U*h
	bed.visibility_range_end=31. if kind==MAILBAG else 16.
	_shadow(bed,alpha,.61,.504)

# Called only after Journey has accepted the claim. Keep the support on
# the ground and give one quick, local arc to the actual item mesh.
static func take(node,toward:Vector3):
	if not node.visible or node.position.distance_squared_to(toward)>7.:
		node.queue_free()
		return
	var model=node.model
	var end=node.to_local(toward)*.58
	var lift=node.basis.inverse()*U*.36
	var anim=node.create_tween()
	anim.tween_property(model,"position",lift,.105).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	anim.tween_property(model,"position",end,.135).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	anim.parallel().tween_property(model,"scale",Vector3.ONE*.035,.135)
	anim.tween_callback(node.queue_free)
