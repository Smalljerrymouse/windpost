extends RefCounted
## Wind-driven mail buoys. Each line pivots on the end cap of a real mast.
## The model is shared by the four stations. No screen projection or depth override.
const Batch=preload("res://alpine_mesh.gd")
const U=Vector3.UP
const X=Vector3.RIGHT
const B=Vector3.BACK
const RED=Color("f04b29")
const INK=Color("174364")
const TEAL=Color("0f8785")
const CREAM=Color("fff4cf")
const COPPER=Color("f3a33a")
const PIN=Vector3(0,12.4,0)
var cloth
var buoys=[]

func _rib(level:int,i:int):
	var r=[.20,.49,1.16,1.52,1.7,1.71,1.61,1.26,.73,.21]
	var h=[-2.03,-1.63,-1.07,-.55,.04,.54,1.07,1.53,1.8,1.91]
	var a=i*TAU/16.
	return PIN+U*h[level]+Vector3(sin(a),0.,cos(a))*r[level]

func _light(point:Vector3,c:Color):
	var n=(point-PIN).normalized()
	return c.lerp(Color("562f65"),.10*maxf(0.,-n.y))*(.86+n.dot(Vector3(-.42,.79,.44))*.195)

func _postmark(m,n):
	# Folded letter on each side. The flap and the corner seams are
	# large enough to read from a nearby ridge, without text or a billboard.
	var right=U.cross(n)
	var p=PIN+U*.19
	for s in [-1.,1.]:
		var a=p+U*.43+n*1.74
		var b=p+U*.43+n*1.53+right*s*.72
		var c=p-U*.43+n*1.48+right*s*.72
		var d=p-U*.43+n*1.67
		var mid=p+n*1.74-U*.21
		m.quad(a,b,c,d,CREAM*.83)
		m.tri(b+n*.015,c+n*.015,mid,CREAM*.9)
		m.tri(a+n*.07,b+n*.049,mid+n*.05,INK)
		m.tri(a+n*.08,b+n*.055,mid+n*.06+U*.11,CREAM)
	m.stone(p+n*1.865-U*.055,Vector3(.115,.123,.105),RED,6)

func _model(w):
	var m=Batch.new()
	for i in 16:
		for j in 9:
			var a=_rib(j,i)
			var b=_rib(j,i+1)
			var c=_rib(j+1,i+1)
			var d=_rib(j+1,i)
			var col:Color=[INK,RED,COPPER,TEAL,TEAL,RED,RED,RED,CREAM][j]
			if i%2:col=col.lerp(CREAM,.07)
			if i%4==2 and j in [1,2,5,6,7]:col=CREAM
			m.wash(a,b,c,_light(a,col),_light(b,col),_light(c,col))
			m.wash(c,d,a,_light(c,col),_light(d,col),_light(a,col))
		m.tri(_rib(9,i),_rib(9,i+1),PIN+U*1.93,COPPER)
		m.tri(_rib(0,i),_rib(0,i+1),PIN-U*2.03,INK)
	for n in [B,X,-B,-X]:_postmark(m,n)
	var bottom=PIN-U*2.72
	m.pole(bottom+U*.29,bottom+U*.73,.13,.21,INK,7)
	m.pole(bottom+U*.53,bottom+U*.63,.22,.24,COPPER,7)
	m.pole(bottom,bottom+U*.4,.125,.15,CREAM,7)
	m.pole(bottom-U*.14,bottom+U*.04,.17,.18,INK,7)
	for i in [2,6,10,14]:
		m.pole(_rib(2,i),bottom+U*.25,.018,.026,CREAM,4,false)
	# A two-colour mooring and two split streamers, all in this same batch.
	var p=Vector3.ZERO
	for j in range(1,7):
		var f=float(j)/6.
		var dest=bottom*f+B*(.34*sin(PI*f))
		m.pole(p,dest,.020,.020,INK if j<4 else COPPER,4,false)
		p=dest
	for s in [-1.,1.]:
		var a=bottom
		for j in range(1,7):
			var b=bottom+Vector3(s*.35*j,-.56*j+.08*j*sin(j*1.12),.28*sin(1.4*j))
			var edge=X*(.168-.008*j)+B*sin(j*1.2)*.062
			m.quad(a-edge,a+edge,b+edge,b-edge,RED if j%3 else CREAM)
			a=b
	return m.emit(w.animations,w.geology_mat,"MailFloat")

func attach(w,hook:Vector3,phase:float):
	var node
	if not cloth:
		node=_model(w)
		cloth=node.mesh
	else:
		node=MeshInstance3D.new()
		node.mesh=cloth
		node.name="MailFloat"
		node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		w.animations.add_child(node)
	node.position=hook
	buoys.append([node,phase])

func fly(t:float,gust:float):
	for part in buoys:
		var u=t*.71+part[1]
		var roll=clampf(-gust*.085,-.164,.164)+.038*sin(u)+.023*sin(1.78*u)
		var nod=.046*cos(u*.85)+.023*sin(1.93*u)
		part[0].basis=Basis(B,roll)*Basis(X,nod)*Basis(U,.28*sin(u*.58)+.13)
