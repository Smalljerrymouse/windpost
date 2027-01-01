extends Node3D
## A working lifebuoy, with a taut mail sling across its centre. The deck
## never bobs separately from the collision surface. Two small draw calls.
const Kit=preload("res://hazard_shapes.gd")
const Foot=preload("res://tide_foot.gd")
const U=Vector3.UP
const X=Vector3.RIGHT
const Z=Vector3.BACK
const ORANGE=Color("ff6d2e")
const LINEN=Color("fff3d0")
const CANVAS=Color("167873")
const NAVY=Color("1d3847")
const ROPE=Color("ffb952")
const BRASS=Color("bd6c2a")
var sim
var mat:Material
var _ring:MeshInstance3D
var _warning:MeshInstance3D
var _anchor=Vector3.INF
var _route

func build(session,material:Material=null):
	sim=session
	mat=material
	if mat==null:
		mat=StandardMaterial3D.new()
		mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.vertex_color_use_as_albedo=true
		mat.cull_mode=BaseMaterial3D.CULL_DISABLED
	visible=false
	_anchor=Vector3.INF
	if _warning!=null: _warning.free()
	var m=Kit.new()
	for i in 8:
		var a=TAU*i/8.
		var out=Vector3(cos(a),0,sin(a))
		var side=out.cross(U)
		var tip=out*.96
		for j in 2:
			var p=tip+U*(j*.105)
			var c=LINEN if j else ROPE
			m.quad(p-side*.17,p+U*.075,p+U*.02,p-side*.17-U*.055,c)
			m.quad(p+side*.17,p+U*.075,p+U*.02,p+side*.17-U*.055,c)
	_warning=m.emit(self,mat,"ReelIn")
	_warning.visible=false

func _inflate():
	var m=Kit.new()
	# Folded canvas, sand-coloured stitching and a wax-sealed envelope.
	m.pole(-U*.115,-U*.047,.76,.76,CANVAS,32)
	m.hoop(-U*.044,X,Z,.64,.026,ROPE,32)
	for i in 24:
		var a=TAU*i/24.
		var out=Vector3(cos(a),0,sin(a))
		var side=out.cross(U)*.035
		var p=out*.57-U*.042
		m.quad(p-side,p+side,p+side+out*.016,p-side+out*.016,LINEN)
	var center=-U*.037
	var left=center-X*.33-Z*.21
	var right=center+X*.33-Z*.21
	m.quad(left,right,right+Z*.42,left+Z*.42,LINEN)
	var fold=center+Z*.062+U*.004
	m.tri(left+U*.002,right+U*.002,fold,Color("ffdb87"))
	for corner in [left,right]:
		m.pole(corner,fold,.014,.014,BRASS,4,false)
	m.pole(fold,fold+U*.017,.064,.062,Color("ae2c36"),16)
	# Emboss the same winged letter on the deployed float. Everything in
	# the walkable centre stays below the air chamber's contact plane.
	var seal=fold+U*.018
	var ice=Color("c4deeb")
	m.hoop(seal,X,Z,.052,.005,Color("fd5745"),16)
	for s in [-1,1]:
		var wing=seal+X*.075*s
		for i in 3:
			var feather=wing+Z*(i-1)*.019
			var tip=feather+X*(.123-i*.028)*s-Z*.039
			m.tri(feather,tip,feather+Z*.016,ice if i==1 else Color("79a3bf"))
		var side=seal+X*.028*s-Z*.016
		m.tri(side,seal+Z*.009,side+Z*.037,LINEN)
		m.tri(seal+Z*.01,seal+Z*.021,side+Z*.037,ice)
	m.tri(seal-X*.028-Z*.017,seal+X*.028-Z*.017,seal+Z*.005,LINEN)
	m.hoop(-U*.038,X,Z,.461,.006,ice,32)
	m.hoop(-U*.038,X,Z,.48,.005,Color("477398"),32)
	for i in 8:
		var direction=X.rotated(U,i*TAU/8)
		var wing=Z.rotated(U,i*TAU/8)*.034
		var nose=direction*.546-U*.032
		m.tri(nose+wing,nose-wing,nose+direction*.055,ice)
		var base=direction*.931-U*.0111
		m.pole(base-U*.012,base+U*.008,.04,.033,NAVY,10)
		m.pole(base+U*.008,base+U*.009,.024,.021,ice,8)
		m.pole(base+U*.009,base+U*.011,.013,.011,Color("7091a9"),6)
	for i in 32:
		var a=X.rotated(U,i*TAU/32)
		var b=X.rotated(U,(i+1)*TAU/32)
		for radius in [.778,.795]:
			var d=-U*.006 if radius>.78 else -U*.0064
			m.quad(a*radius+d,b*radius+d,b*(radius+.008)+d,a*(radius+.008)+d,ice if radius>.78 else NAVY)
	# Chamfer the air chambers. Every second white band has a brass hitch.
	var radius=Foot.RADIUS
	for i in 32:
		var a=TAU*i/32.
		var b=TAU*(i+1)/32.
		var x=Vector3(cos(a),0,sin(a))
		var y=Vector3(cos(b),0,sin(b))
		var strip=(i+2)%8
		var paint=LINEN if strip<4 else ORANGE
		var col=paint*(.93+.13*x.dot(Kit.SUN))
		m.band(x*.67-U*.14,y*.67-U*.14,y*.75-U*.008,x*.75-U*.008,col*.65,col*.88)
		m.band(x*.75-U*.008,y*.75-U*.008,y*.97,x*.97,col*.98,col*1.08)
		m.band(x*.97,y*.97,y*radius-U*.104,x*radius-U*.104,col,col*.84)
		m.band(x*radius-U*.104,y*radius-U*.104,y*radius-U*.20,x*radius-U*.20,col*.86,col*.72)
		m.band(x*radius-U*.20,y*radius-U*.20,y*.962-U*.30,x*.962-U*.30,col*.69,col*.48)
		m.band(x*.962-U*.30,y*.962-U*.30,y*.67-U*.14,x*.67-U*.14,col*.44,col*.56)
		var r=radius+.075
		var loop=x*r-U*(.125+.075*sin(PI*(i%4)*.25))
		var next=y*r-U*(.125+.075*sin(PI*((i+1)%4)*.25))
		m.pole(loop,next,.024,.024,ROPE,5,false)
		if i%4==0:
			m.pole(loop-x*.124,loop+x*.05,.055,.046,NAVY,6)
			m.pole(loop-x*.015,loop+x*.012,.06,.06,ROPE,6)
	# A short visible mooring connects the raft to the seabed or ledge.
	var mount=Foot.mooring(_route,_anchor)
	if mount.is_finite():
		var end=mount-_anchor
		var dir=Vector3(end.x,0,end.z).normalized()
		var start=dir*.98-U*.14
		var pin=end+U*.085
		if pin.distance_squared_to(start)>.04:
			m.pole(start,pin,.032,.032,ROPE,6,false)
			m.pole(end-U*.065,pin,.057,.063,NAVY,6)
			m.pole(pin,pin+U*.043,.098,.086,ROPE,6)
	if _ring!=null: _ring.free()
	_ring=m.emit(self,mat,"PostBuoy")

func tick(_dt:float,ref_pos:Vector3,low:bool):
	if sim==null or sim.r==null or sim.r.stage<0 or not sim.r.aid_pad.is_finite():
		visible=false
		return
	var top=sim.r.aid_pad
	if top.distance_squared_to(ref_pos)>(46.*46. if low else 82.*82.):
		visible=false
		return
	if _route!=sim.r or _anchor!=top:
		_route=sim.r
		_anchor=top
		position=top
		_inflate()
	visible=true
	var left=sim.pouch.until_pad-sim.clock
	_warning.visible=left<=5.
	if _warning.visible:
		_warning.position.y=.115+.15*fposmod(-left*1.8,1.)
