extends Node3D
## Postal hoists. One baked mesh per pier, a single catenary, two revolving
## sheaves and a folding saddle. No dynamic mesh or extra network messages.
const MeshKit=preload("res://hazard_shapes.gd")
const Railway=preload("res://mail_cables.gd")
const X=Vector3.RIGHT
const U=Vector3.UP
const Z=Vector3.BACK
const ORIGIN=Vector3.ZERO
const INK=Color("223945")
const IRON=Color("355669")
const PINE=Color("1b746f")
const TEAL=Color("2eb8a1")
const CELADON=Color("78f5c4")
const WOOD=Color("975935")
const COPPER=Color("c07a3e")
const GOLD=Color("ffbb43")
const SHINE=Color("ffeb91")
const PAPER=Color("fff4d9")
const CARMINE=Color("b63630")
const RED=Color("f6603c")
var sim
var rigs=[]
var mat:Material
var _terrain

func build(session,material:Material=null):
	sim=session
	mat=material
	if mat==null:
		mat=StandardMaterial3D.new()
		mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.vertex_color_use_as_albedo=true
		mat.cull_mode=BaseMaterial3D.CULL_DISABLED
	_rebuild()

func _rebuild():
	for obj in rigs:
		if is_instance_valid(obj.base):obj.base.free()
	rigs.clear()
	_terrain=sim.r if sim!=null else null
	if sim==null or sim.cables==null:return
	for line in sim.cables.list:
		var base=_joint(self,"PostRoad",ORIGIN)
		var across=line.b-line.a
		var yaw=atan2(-across.x,-across.z)
		var piers=[]
		for side in 2:
			var post=_joint(base,"Return" if side else "Departure",line.b if side else line.a)
			post.rotation.y=yaw+PI*side
			piers.append(_station(post,side))
		var cable=_strand(base,line)
		var truck=_cart(base)
		rigs.append({"base":base,"posts":piers,"wire":cable,"cart":truck,"yaw":yaw,
			"mid":line.a.lerp(line.b,.5),"length":Vector2(across.x,across.z).length()})
		base.visible=false

func _joint(parent:Node3D,title:String,at:Vector3)->Node3D:
	var obj=Node3D.new()
	obj.name=title
	parent.add_child(obj)
	obj.position=at
	return obj

static func _ring(m,center:Vector3,x:Vector3,y:Vector3,r:float,thick:float,col:Color,n:int=12):
	# A beveled brass rim, visible even from the side.
	var prev=center+x*r
	for i in range(1,n+1):
		var t=TAU*i/n
		var q=center+(x*cos(t)+y*sin(t))*r
		m.pole(prev,q,thick,thick,col if i%3 else col.lightened(.14),5,false)
		prev=q

static func _letter(m,p:Vector3,x:Vector3,y:Vector3,z:Vector3,s:float):
	var a=p-x*s-y*s*.6
	var b=p+x*s-y*s*.6
	var c=p+x*s+y*s*.6
	var d=p-x*s+y*s*.6
	m.quad(a,b,c,d,PAPER)
	var fold=p-y*s*.18+z*.018
	m.tri(c+z*.004,d+z*.004,fold,SHINE)
	m.pole(c,fold,.014,.013,COPPER,4,false)
	m.pole(d,fold,.014,.013,COPPER,4,false)
	m.pole(fold,fold+z*.03,s*.17,s*.17,CARMINE,7)

func _station(post:Node3D,side:int)->Dictionary:
	var b=MeshKit.new()
	var gate=MeshKit.new()
	var beacon=MeshKit.new()
	# Keep the central 1.4 m opening free of heavy props.
	for sign in [-1.,1.]:
		var foot=X*.88*sign
		b.pole(foot-U*.23,foot+U*.22,.295,.236,INK,8)
		b.pole(foot+U*.17,foot+U*.245,.246,.235,COPPER,8)
		b.pole(foot+U*.245,foot+U*3.43,.164,.123,PINE,8)
		b.pole(foot+U*.33,foot+U*1.14,.17,.167,IRON,8)
		for h in [.43,1.06,1.19,2.85,3.18,3.38]:
			b.pole(foot+U*h,foot+U*(h+.065),.18,.18,GOLD if h>1.1 else PAPER,8)
		for z in [-1.,1.]:
			b.pole(foot+Z*z*.53-U*.14,foot+U*.75,.077,.059,WOOD,5)
		var elbow=foot+U*2.84
		b.pole(elbow,foot+U*3.5-X*sign*.42,.073,.076,COPPER,6)
		b.box(foot+U*3.469,Vector3(.36,.158,.35),INK)
		b.pole(foot+U*3.533,foot+U*3.601,.192,.146,GOLD,8)
		b.pole(foot+U*2.45+Z*.13,foot+U*2.45+Z*.25,.14,.118,INK,8)
		gate.pole(foot+U*2.45+Z*.23,foot+U*2.45+Z*.266,.095,.075,RED,8)
		beacon.pole(foot+U*2.45+Z*.23,foot+U*2.45+Z*.266,.095,.075,CELADON,8)
		b.hoop(foot+U*.021,X,Z,.44,.052,GOLD,12)
	# Beam sits above the wheel crowns. The brass seal marks the hand crank.
	b.box(U*3.514,Vector3(1.91,.115,.217),IRON)
	b.box(U*3.588,Vector3(1.62,.028,.221),GOLD)
	for s in [-1.,1.]:
		b.box(U*3.513+X*.527*s,Vector3(.071,.145,.231),GOLD)
		b.box(U*2.003+X*.88+Z*.18*s,Vector3(.68,.5,.11),INK)
		b.box(U*2.003+X*.88+Z*.237*s,Vector3(.602,.416,.025),CARMINE if side else PINE)
		_letter(b,U*2.003+X*.88+Z*.26*s,X*s,U,Z*s,.238)
	var winch=-X*.88+U*1.396+Z*.18
	b.pole(winch-Z*.072,winch+Z*.083,.241,.254,INK,12)
	b.pole(winch+Z*.09,winch+Z*.12,.219,.193,COPPER,12)
	b.spiral(winch-Z*.21-U*.065,.184,.184,.23,3.4,.0,.041,SHINE,34)
	var bolt=winch+Z*.143
	b.pole(bolt-Z*.04,bolt+Z*.063,.091,.091,INK,7)
	b.pole(bolt+Z*.065,bolt+Z*.139,.067,.061,SHINE,7)
	_ring(b,bolt+Z*.093,X,U,.277,.036,GOLD,12)
	gate.pole(bolt+Z*.075,bolt+Z*.075+U*.252,.041,.052,RED,6)
	gate.pole(bolt+Z*.066+U*.252,bolt+Z*.232+U*.252,.067,.066,CARMINE,7)
	beacon.pole(bolt+Z*.075,bolt+Z*.075+X*.264,.041,.052,TEAL,6)
	beacon.pole(bolt+Z*.066+X*.264,bolt+Z*.232+X*.264,.067,.066,CELADON,7)
	# The locked end displays a U-shaped golden padlock. The other end
	# displays a return chevron when the cable is in service.
	var key=U*2.832+X*.886+Z*.246
	if side:
		_ring(gate,key+U*.08,X,U,.135,.032,SHINE,10)
		gate.box(key-U*.093,Vector3(.35,.255,.144),GOLD)
		gate.pole(key-U*.075+Z*.063,key-U*.075+Z*.093,.052,.045,INK,7)
		gate.box(key-U*.128+Z*.08,Vector3(.04,.082,.022),INK)
	else:
		for s in [-1.,1.]:
			gate.pole(key-X*.119+U*.113*s,key+X*.119-U*.113*s,.041,.041,RED,6)
	beacon.pole(key-X*.154,key-X*.035-U*.12,.034,.035,CELADON,6)
	beacon.pole(key-X*.035-U*.12,key+X*.156+U*.133,.034,.034,CELADON,6)
	b.hoop(U*.035,X,Z,.628,.041,GOLD,24)
	for s in [-1.,1.]:
		b.tri(U*.038+X*.134*s+Z*.447,U*.038+X*.244*s+Z*.537,U*.038+X*.223*s+Z*.33,PAPER)
	b.emit(post,mat,"BrassWinch")
	var locked=gate.emit(post,mat,"Seal")
	var opened=beacon.emit(post,mat,"Unlocked")
	var glow=MeshKit.new()
	glow.spark(ORIGIN,.211,SHINE)
	var light=glow.emit(post,mat,"Glint")
	light.position=key+U*.366
	return {"sealed":locked,"open":opened,"star":light,"station":post}

func _strand(base:Node3D,h:Dictionary)->MeshInstance3D:
	var b=MeshKit.new()
	var center=h.a.lerp(h.b,.5)
	var points=clampi(ceili(h.distance/1.2),14,34)
	var p=Railway.wire(h,0.)-center
	for i in range(1,points+1):
		var q=Railway.wire(h,float(i)/points)-center
		b.pole(p,q,.044,.044,GOLD if i%2 else COPPER,6,false,.96)
		b.pole(p-U*.037,q-U*.037,.024,.024,INK,4,false)
		if i%3==0 and i!=points:
			b.pole(q.lerp(p,.14),q,.057,.057,IRON,6,false)
			b.pole(q.lerp(p,.095),q.lerp(p,.045),.06,.06,SHINE,6,false)
		p=q
	var beam=b.emit(base,mat,"TensionedWire")
	beam.position=center
	return beam

func _cart(base:Node3D)->Dictionary:
	var carrier=_joint(base,"PostalCarrier",ORIGIN)
	var pivot=_joint(carrier,"Tandem",ORIGIN)
	var body=MeshKit.new()
	var wheels=[]
	var wheel=MeshKit.new()
	for s in [-1.,1.]:
		wheel.pole(X*.057*s,X*.078*s,.158,.158,INK,14)
		wheel.hoop(X*.082*s,U,Z,.154,.031,GOLD,16)
		for j in 5:
			var angle=TAU*j/5.
			var end=U*cos(angle)+Z*sin(angle)
			wheel.pole(X*.085*s+end*.043,X*.085*s+end*.128,.01,.017,SHINE,4,false)
		wheel.pole(X*.078*s,X*.137*s,.056,.043,COPPER,9)
		wheel.pole(X*.13*s,X*.147*s,.034,.034,SHINE,7)
	for s in [-1.,1.]:
		var disc=wheel.emit(pivot,mat,"Wheel") if s<0. else wheels[0].duplicate()
		if s>0.:pivot.add_child(disc)
		disc.position=Z*s*.226+U*.137
		wheels.append(disc)
		for t in [-1.,1.]:
			var a=disc.position+X*.107*t
			body.pole(a,X*.107*t-Z*.03*s-U*.114,.034,.047,RED,6)
	body.box(-U*.103,Vector3(.306,.123,.303),PINE)
	body.box(-U*.151,Vector3(.308,.037,.316),GOLD)
	body.pole(-U*.138,-U*.267,.053,.071,IRON,8)
	_ring(body,-U*.263,X,U,.118,.026,SHINE,12)
	body.emit(pivot,mat,"Carriage")
	var belts=MeshKit.new()
	for s in [-1.,1.]:
		belts.pole(-U*.324,X*.479*s-U*.467,.023,.028,GOLD,6)
		for t in [-1.,1.]:
			var low=X*.454*s-U*1.992+Z*.158*t
			belts.pole(X*.478*s-U*.464,low,.02,.032,WOOD,5)
			belts.pole(low+U*.264,low+U*.317,.036,.036,GOLD,5)
		belts.pole(X*.454*s-U*1.778+Z*.162,X*.454*s-U*1.778-Z*.162,.045,.045,PINE,6)
		_ring(belts,X*.479*s-U*.511,Z,U,.082,.016,GOLD,9)
	var sling=belts.emit(carrier,mat,"Suspension")
	var saddle=MeshKit.new()
	saddle.box(ORIGIN,Vector3(.968,.124,.502),INK)
	saddle.box(U*.055,Vector3(.932,.086,.475),RED)
	saddle.box(-U*.054,Vector3(.881,.043,.484),GOLD)
	for s in [-1.,1.]:
		saddle.box(X*s*.434+U*.073,Vector3(.075,.178,.519),TEAL)
		saddle.box(Z*s*.245,Vector3(.393,.229,.073),PINE)
		_letter(saddle,Z*s*.29,X*s,U,Z*s,.132)
	var chair=saddle.emit(carrier,mat,"Seat")
	return {"base":carrier,"pivot":pivot,"wheels":wheels,"sling":sling,"seat":chair}

func tick(_dt:float,ref_pos:Vector3,low:bool):
	if sim==null:return
	if _terrain!=sim.r or rigs.size()!=sim.cables.list.size():_rebuild()
	for i in rigs.size():
		var rig=rigs[i]
		var h=sim.cables.list[i]
		var d=ref_pos.distance_squared_to(rig.mid)
		rig.base.visible=d<(61.*61. if low else 109.*109.) or h.rider==sim.id
		if not rig.base.visible:continue
		for k in 2:
			var post=rig.posts[k]
			post.sealed.visible=not h.open
			post.open.visible=h.open
			post.star.visible=not h.open and k==1 and d<42.*42.
			if post.star.visible:
				post.star.rotation.y=sim.clock*1.72
				post.star.scale=Vector3.ONE*(.78+.21*sin(sim.clock*4.3))
		rig.wire.visible=h.open
		var cart=rig.cart
		cart.base.visible=d<(39.*39. if low else 75.*75.) or h.rider==sim.id
		if not cart.base.visible:continue
		var t=Railway.position_on(h)
		cart.base.position=Railway.wire(h,t)
		cart.base.rotation.y=rig.yaw
		var dy=h.b.y-h.a.y-4.*h.sag*(1.-2.*t)
		cart.pivot.rotation.x=atan2(dy,rig.length)
		for wheel in cart.wheels:wheel.rotation.x=-t*h.distance/.137
		# The seat folds up out of the way while idle, and tracks the
		# boarding lift instead of flowing through a rider's torso.
		var live=h.rider!=0 and h.age>=h.wait
		var drop=1.22
		if live:drop=cart.base.position.y-Railway.rider_pos(h).y-.018
		elif h.rider:
			drop=lerpf(1.22,3.182,smoothstep(h.wait-.35,h.wait,h.age))
		cart.seat.position=-U*drop
		cart.sling.scale.y=drop/2.078
