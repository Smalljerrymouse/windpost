extends RefCounted
## The rim and its underside come from one undulating profile. A second
## whorl of sepals stands up with water pressure. All meshes are shared.
const Meshwork=preload("res://alpine_mesh.gd")
const U=Vector3.UP
const X=Vector3.RIGHT
const Z=Vector3.BACK
var m
var mat:Material
var spray:Material

func _init():
	mat=StandardMaterial3D.new()
	mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.vertex_color_use_as_albedo=true
	mat.cull_mode=BaseMaterial3D.CULL_DISABLED
	spray=mat.duplicate()
	spray.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA

func bake(k:String,low:bool)->ArrayMesh:
	m=Meshwork.new()
	match k:
		"leaf":_leaf(low)
		"sepals":_sepals(low)
		"stem":_stem(low)
		"root":_roots(low)
		"seal":_seal()
		"rill":_rill()
		"pearls":_pearls()
		"foam":_foam(low)
		"stream":_inlet()
	var data=[]
	data.resize(Mesh.ARRAY_MAX)
	data[Mesh.ARRAY_VERTEX]=m.vertices
	data[Mesh.ARRAY_COLOR]=m.colors
	var mesh=ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data)
	mesh.surface_set_material(0,spray if k in ["rill","stream"] else mat)
	m=null
	return mesh

func _ray(a:float)->Vector3:
	return Vector3(cos(a),0.,sin(a))

func _rim(a:float)->Vector3:
	var ripple=cos(8.*a)
	return _ray(a)*(1.097+.031*ripple+.023*sin(3.*a))+U*(.035+.024*ripple+.026*cos(3.*a))

func _leaf(low:bool):
	var n=24 if low else 48
	var centre=Color("527348")
	var emerald=Color("258b77")
	var pale=Color("bce598")
	var root=-U*.27
	for i in n:
		var a=TAU*i/n
		var b=TAU*(i+1)/n
		var mid_a=_ray(a)*.64-U*.018
		var mid_b=_ray(b)*.64-U*.018
		var p=_rim(a)
		var q=_rim(b)
		var shade=.81+.137*sin(a+.45)+.07*cos(8.*a)
		var c=emerald.lerp(Color("86d178"),.35+cos(8.*a)*.23)*shade
		m.wash(-U*.014,mid_a,mid_b,centre,c,c)
		m.band(mid_a,mid_b,q,p,c,emerald*shade)
		var s=p*.981+U*.039
		var t=q*.981+U*.039
		m.band(p,q,t,s,Color("197168")*shade,pale*shade)
		m.band(s,t,q*.945,p*.945,pale,Color("429874"))
		var lo=Color("263e4a")
		var under=Color("356e66")*(.73+.21*sin(6.*a))
		m.wash(root,p-U*.041,q-U*.041,lo,under,under)
		m.band(p-U*.041,q-U*.041,q,p,under,Color("87bc8b")*shade)
	for i in 8:
		var a=TAU*i/8.
		var b=_ray(a)
		var side=U.cross(b)
		m.wash(b*.12+side*.023,b*.12-side*.023,_rim(a)*.925+U*.012,pale,pale,Color("79bd94"))
		if low:continue
		for sign_ in [-1.,1.]:
			for k in 2:
				var x=b*(.38+k*.23)-U*.004
				var tip=_ray(a+.22*sign_)*(.62+.27*k)+U*(.001+.036*k)
				m.tri(x-side*.015,x+side*.015,tip,Color("7db981"))
		var e=_ray(a+.21)*(.73+.12*sin(a*3.4))
		m.stone(e+U*.004,Vector3(.052,.027,.041),Color("9be3cd"),5,a)
		m.stone(e+U*.021+side*.016,Vector3(.018,.018,.014),Color("feffdc"),4)
	# Small recessed pollen disk. True flat top is the contact surface.
	m.pole(-U*.018,U*.008,.288,.23,Color("dba75f"),12)
	m.disk(U*.011,.157,.157,Color("8f5448"),9)

func _petal(start:Vector3,end:Vector3,side:Vector3,h:float,base:Color,lip:Color):
	var p=start.lerp(end,.64)
	var left=p+side
	var right=p-side
	var ridge=p+U*h
	m.wash(start,left,ridge,base,lip,lip.lightened(.16))
	m.wash(start,ridge,right,base,lip,lip.darkened(.22))
	m.wash(left,end,ridge,lip,lip.lightened(.28),lip.darkened(.1))
	m.wash(right,ridge,end,lip.darkened(.16),lip,lip.lightened(.28))

func _sepals(low:bool):
	for i in 8:
		var a=TAU*i/8.+PI/8.
		var n=_ray(a)
		var edge=.36+.165*cos(a*3.)
		_petal(n*.87,n*1.24+U*edge,n.cross(U)*.168,.09,Color("8f5167"),Color("ffa174"))
		if low:continue
		m.pole(n*1.014+U*.03,n*1.104+U*edge,.021,.014,Color("ecb353"),4)
		m.stone(n*1.104+U*edge,Vector3(.053,.074,.053),Color("ffedaa"),5)

func _seal():
	# A postal wax-red bud unfolds below, not over, a real parcel.
	for i in 8:
		var n=_ray(TAU*i/8.)
		var p=n*.26+U*.016
		_petal(p,n*.52+U*.042,n.cross(U)*.12,.021,Color("9c3941"),Color("ff8361"))
		m.stone(n*.235+U*.019,Vector3(.047,.047,.047),Color("fff0a3"),4)

func _stem(low:bool):
	m.pole(Vector3.ZERO,U,.175,.118,Color("42806a"),7,false)
	for side in [0.,PI]:
		var n=5 if low else 12
		for i in n:
			var f=float(i)/n
			var end=float(i+1)/n
			var a=_ray(side+f*TAU*1.23)*(.165-.04*f)
			var b=_ray(side+end*TAU*1.23)*(.165-.04*end)
			m.pole(a+U*f,b+U*end,.042,.041,Color("91c562") if side==.0 else Color("537e52"),4,false)
			if i%3==0 and not low:
				_petal(a+U*f,a*2.02+U*(f+.056),a.cross(U)*.66,.007,Color("41603c"),Color("78aa69"))
	for i in 6:
		var n=_ray(TAU*i/6.)
		m.wash(n*.158+U*.9,n*.73+U,n*.126+U,Color("78ad80"),Color("33605e"),Color("396e64"))

func _roots(low:bool):
	for i in 9:
		var angle=TAU*i/9.
		var n=_ray(angle)
		var b=n*(.43+.13*sin(i*2.))+U*(.34+.11*cos(i*3.))
		_petal(-U*.04,b,n.cross(U)*.18,.063,Color("244757"),Color("528f77"))
		if not low:
			m.pole(n*.12,n*.68-U*.22,.105,.019,Color("675a46"),5,false)
	m.stone(-U*.057,Vector3(.38,.22,.38),Color("4c7360"),7)

func _rill():
	for i in 3:
		var a=TAU*i/3.
		var p=_ray(a)*.125
		var q=_ray(a+TAU/3.)*.125
		m.band(p,q,q*.48+U,p*.48+U,Color("c4e8ee9a"),Color("8adae4ad"))

func _pearls():
	for i in 9:
		var p=_ray(i*2.32)*(.11+.08*cos(i*3.))+U*(i*.147)
		m.stone(p,Vector3(.036,.129+.055*sin(i),.037),Color("e9ffff"),4)

func _foam(low:bool):
	var n=5 if low else 10
	for i in n:
		var p=_ray(i*TAU/n)*(.19+.11*sin(i*3.))
		m.stone(p+U*.024,Vector3(.117,.058,.131),Color("b3dce4").lerp(Color("f8fff4"),.5+sin(i)*.5),5)

func rivulet(points:PackedVector3Array,parent:Node3D):
	if points.size()<2:return null
	m=Meshwork.new()
	var left=Vector3.ZERO
	var right=Vector3.ZERO
	for i in points.size():
		var step=points[mini(i+1,points.size()-1)]-points[maxi(0,i-1)]
		var radius=(.135+.045*cos(i*2.14))*minf(1.,(points.size()-i)*.42)
		var across=step.cross(U).normalized()*radius
		var centre=points[i]+U*.037
		if i>0:
			m.band(left,right,centre+across,centre-across,Color("83cedbad"),Color("98dce6aa"))
			m.band(left,left.lerp(right,.15),centre-across*.82,centre-across,Color("c7f2eaa9"),Color("e4ffff8a"))
			if i%3==1:m.stone(centre+across*.49,Vector3(.048,.031,.04),Color("f7fcf4b5"),4)
		left=centre-across
		right=centre+across
	return m.emit(parent,spray,"Overflow")

func _inlet():
	# Hugs the edge. Narrows into a jet outside the rock.
	m.band(-X*.15+Z*.03,X*.15+Z*.03,X*.07+Z*.22-U*.06,-X*.07+Z*.22-U*.06,Color("cae7e7ac"),Color("f1fffee0"))
