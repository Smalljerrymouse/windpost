extends RefCounted
## Post whales. One articulated mesh family per scene, shared by its
## three actors. Course, passage clearances and animation pivots stay
## with massif_places. This file only makes local-space drawing data.
const Paint=preload("res://depot_whale.gdshader")
const Quality=preload("res://field_quality.gd")
const X=Vector3.RIGHT
const Y=Vector3.UP
const Z=Vector3.BACK
const SEA=Color("549fc9")
const ICE=Color("b6e7f6")
const PEARL=Color("fff4da")
const INK=Color("182b44")
const VERMILION=Color("ed5236")
const WINE=Color("963e32")
const COCOA=Color("653629")
const HONEY=Color("f9bd59")
const CREAM=Color("fff3c8")
const SKIN=Vector2(0,.5)
const FIN=Vector2(1,.41)
const HIDE=Vector2(2,.16)
const GOLD=Vector2(3,.86)
const WATER=Vector2(4,.23)
const PROFILE=[
	Vector4(-8.835,.055,.041,.045),Vector4(-8.76,.99,.79,.56),
	Vector4(-8.39,1.82,1.53,1.21),Vector4(-7.72,2.55,2.04,1.74),
	Vector4(-6.79,3.135,2.55,2.27),Vector4(-5.21,3.51,2.975,2.62),
	Vector4(-3.42,3.555,3.161,2.75),Vector4(-2.02,3.444,3.11,2.67),
	Vector4(-.15,3.02,2.79,2.31),Vector4(1.33,2.59,2.48,1.94),
	Vector4(2.62,2.09,2.056,1.58),Vector4(4.53,1.45,1.474,1.17),
	Vector4(6.74,.89,.895,.73),Vector4(7.85,.645,.642,.505),
	Vector4(8.83,.562,.487,.408),Vector4(9.09,.34,.34,.27)
]
class Pod:
	var art=ShaderMaterial.new()
	var sky:ShaderMaterial
	var levels={}
	var stamp=-1
	var current=-1
	func refresh(q:int):
		var now=Engine.get_process_frames()
		if now==stamp and current==q:return
		stamp=now
		if current!=q:
			current=q
			art.set_shader_parameter("grade",float(q))
		if sky:
			for key in [&"mist",&"daylight",&"haze"]:
				var value=sky.get_shader_parameter(key)
				if value!=null and art.get_shader_parameter(key)!=value:art.set_shader_parameter(key,value)

static func _part(parent:Node3D,label:String,p:Vector3):
	var n=MeshInstance3D.new()
	n.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.name=label
	parent.add_child(n)
	n.position=p
	return n

static func build(host):
	var pod=Pod.new()
	pod.sky=host.back
	pod.art.shader=Paint
	var actor=_part(host.scene,"Meringue",Vector3.ZERO)
	host.whale=actor
	actor.set_meta(&"depot_pod",pod)
	for side in [-1,1]:
		var wing=_part(actor,"Flipper",Vector3(-2.83,-.43,3.13*side))
		host.flippers.append([wing,side])
	host.tail=_part(actor,"Fluke",Vector3(8.76,.98,0.))
	_part(actor,"Mist",Vector3(-4.02,2.78,0.)).visible=false
	tune(actor,Quality.level_from_low(Quality.applied_low()))

static func tune(actor:Node3D,level:int):
	if not actor or not actor.has_meta(&"depot_pod"):return
	var pod:Pod=actor.get_meta(&"depot_pod")
	var q=clampi(level,0,3)
	pod.refresh(q)
	if actor.get_meta(&"depot_grade",-1)==q:return
	if not pod.levels.has(q):
		var maker=new()
		pod.levels[q]=maker._sculpt(q,pod.art)
	var meshes:Array=pod.levels[q]
	actor.mesh=meshes[0]
	for i in 4:actor.get_child(i).mesh=meshes[i+1]
	actor.set_meta(&"depot_grade",q)

var v=PackedVector3Array()
var ns=PackedVector3Array()
var uv=PackedVector2Array()
var cs=PackedColorArray()
var idx=PackedInt32Array()
var grade:int
var rings:int
var sequence=[]
var sides:int
var art:Material

func _point(p:Vector3,n:Vector3,c:Color,mode:Vector2):
	v.push_back(p)
	ns.push_back(n.normalized())
	cs.push_back(c)
	uv.push_back(mode)

func _tri(a:int,b:int,c:int):
	# Winding follows the authored vertex normals (Godot front = clockwise).
	var d=(v[c]-v[a]).cross(v[b]-v[a])
	if d.length_squared()<1.e-16:return
	idx.append(a)
	if d.dot(ns[a]+ns[b]+ns[c])>=0.:
		idx.append(b);idx.append(c)
	else:
		idx.append(c);idx.append(b)

func _link(a:int,b:int,count:int,wrap:bool=true):
	for i in (count if wrap else count-1):
		var j=(i+1)%count
		_tri(a+i,b+i,b+j)
		_tri(a+i,b+j,a+j)

func _cap(a:int,count:int,p:Vector3,n:Vector3,c:Color,style:Vector2):
	var k=v.size()
	_point(p,n,c,style)
	for i in count:_tri(a+i,a+(i+1)%count,k)

func _emit()->ArrayMesh:
	var arrays=[]
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX]=v
	arrays[Mesh.ARRAY_NORMAL]=ns
	arrays[Mesh.ARRAY_COLOR]=cs
	arrays[Mesh.ARRAY_TEX_UV]=uv
	arrays[Mesh.ARRAY_INDEX]=idx
	var mesh=ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	mesh.surface_set_material(0,art)
	v=PackedVector3Array()
	ns=PackedVector3Array()
	cs=PackedColorArray()
	uv=PackedVector2Array()
	idx=PackedInt32Array()
	return mesh

func _gem(p:Vector3,r:Vector3,c:Color,mode:Vector2=GOLD,n:int=0,lat:int=0):
	var k=n if n else sides
	var t=lat if lat else 2+grade/2
	var start=v.size()
	for j in range(1,t+1):
		var angle=PI*j/(t+1.)
		for i in k:
			var a=TAU*i/k
			var d=Vector3(sin(angle)*cos(a),cos(angle),sin(angle)*sin(a))
			_point(p+r*d,d/r,c*(.88+.12*d.y),mode)
		if j>1:_link(v.size()-2*k,v.size()-k,k)
	_cap(start,k,p+Y*r.y,Y,c,mode)
	_cap(v.size()-k-1,k,p-Y*r.y,-Y,c*.79,mode)

# A tube bends along a sequence of centres with a transported radial frame.
func _pipe(points:Array,radius:float,c:Color,k:int=0,mode:Vector2=HIDE,ends:bool=true,finish:float=-1.):
	if k==0:k=4+grade/2
	var a=v.size()
	var tangent:Vector3=(points[1]-points[0]).normalized()
	var u=tangent.cross(Z if absf(tangent.z)<.9 else Y).normalized()
	var first=tangent
	for j in points.size():
		tangent=(points[mini(j+1,points.size()-1)]-points[maxi(j-1,0)]).normalized()
		u=(u-tangent*u.dot(tangent)).normalized()
		var w=tangent.cross(u)
		var rad=radius if finish<0. else lerpf(radius,finish,float(j)/(points.size()-1))
		for i in k:
			var d=u*cos(TAU*i/k)+w*sin(TAU*i/k)
			_point(points[j]+d*rad,d,c,mode)
		if j>0:_link(v.size()-2*k,v.size()-k,k)
	if ends:
		_cap(a,k,points[0],-first,c,mode)
		_cap(a+(points.size()-1)*k,k,points[-1],tangent,c,mode)

# Squared leather cases: broad faces, a rounded perimeter, and a bevel
# that catches the sun even from a distant camera.
func _case(p:Vector3,r:Vector3,c:Color,sign_z:float,bevel:float=.092):
	var k=8 if grade<2 else 16
	var a=v.size()
	var b=minf(bevel,r.z*.75)
	var f=Z*sign_z
	for j in 3:
		for i in k:
			var theta=TAU*(i+.5)/k
			var d=Vector3(cos(theta),sin(theta),0)
			var q=Vector3(signf(d.x)*(r.x-bevel),signf(d.y)*(r.y-bevel),0)+d*(bevel if j!=2 else bevel*.51)
			var z=[-r.z,r.z-b,r.z][j]
			var normal=d if j==1 else (f if j==2 else d-.41*f)
			_point(p+q+f*z,normal,c*[.58,.88,1.][j],HIDE)
		if j:_link(v.size()-2*k,v.size()-k,k)
	_cap(a,k,p-f*r.z,-f,c*.6,HIDE)
	_cap(a+2*k,k,p+f*(r.z+b*.31),f,c*1.05,HIDE)

func _profile(x:float)->Vector4:
	var j=0
	while j<PROFILE.size()-2 and PROFILE[j+1].x<x:j+=1
	var a:Vector4=PROFILE[j]
	var b:Vector4=PROFILE[j+1]
	var before:Vector4=PROFILE[maxi(0,j-1)]
	var after:Vector4=PROFILE[mini(j+2,PROFILE.size()-1)]
	var f=clampf((x-a.x)/(b.x-a.x),0.,1.)
	var m=(b-before)*((b.x-a.x)/(b.x-before.x))
	var n=(after-a)*((b.x-a.x)/(after.x-a.x))
	return a.lerp(b,f*f*(3.-2.*f))+f*(1.-f)*(m*(1.-f)-n*f)

func _pos(x:float,a:float,lift:float=0.)->Vector3:
	var h=_profile(x)
	var spine=maxf(0.,x-2.)*.145
	return Vector3(x,spine+sin(a)*((h.z if sin(a)>=0. else h.w)+lift),cos(a)*(h.y+lift))

func _normal(x:float,a:float)->Vector3:
	var along=_pos(x+.02,a)-_pos(x-.02,a)
	var around=_pos(x,a+.012)-_pos(x,a-.012)
	return along.cross(around).normalized()

func _body():
	var start=v.size()
	sequence.clear()
	for i in PROFILE.size()-1:
		sequence.append(PROFILE[i].x)
		if grade>=1 and PROFILE[i+1].x-PROFILE[i].x>.7:sequence.append((PROFILE[i].x+PROFILE[i+1].x)*.5)
	sequence.append(PROFILE[-1].x)
	for k in sequence.size():
		var x=sequence[k]
		for i in rings:
			var a=i*TAU/rings
			var p=_pos(x,a)
			var up=sin(a)
			var c=Color("fff4df").lerp(Color("c4e9ed"),smoothstep(-.92,-.23,up))
			c=c.lerp(ICE,smoothstep(-.118,.138,up))
			c=c.lerp(Color("9dd6eb"),smoothstep(.03,.92,up))
			c=c.lerp(PEARL,.48*smoothstep(.71,1.,up))
			c=c.lerp(SEA,smoothstep(4.,9.,x)*.55)
			c=c.lerp(Color("fdf3de"),.64*(1.-smoothstep(-8.9,-6.76,x)))
			c=c.lerp(Color("ff957c"),.789*(1.-smoothstep(.1,1.1,Vector2(x+4.46,p.y+.26).length())))
			c*=1.-.23*(1.-smoothstep(.64,1.84,absf(x-1.21)))
			c*=1.-.193*(1.-smoothstep(.12,1.13,Vector2(x+2.37,p.y+.625).length()))
			_point(p,_normal(x,a),c,SKIN)
		if k:_link(v.size()-rings*2,v.size()-rings,rings)
	_cap(start,rings,X*PROFILE[0].x,-X,PEARL,SKIN)
	_cap(start+rings*(sequence.size()-1),rings,X*9.09+Y*1.025,X,ICE,SKIN)

# Place skin details on the rendered tessellation, including low quality.
func _surface(x:float,a:float)->Vector3:
	var k=0
	while k<sequence.size()-2 and sequence[k+1]<x:k+=1
	var u=inverse_lerp(sequence[k],sequence[k+1],x)
	var t=rings*fposmod(a,TAU)/TAU
	var j=floori(t)%rings
	var w=t-floorf(t)
	var p=v[k*rings+j]
	var tip=v[(k+1)*rings+(j+1)%rings]
	if w>u:return p*(1.-w)+tip*u+v[k*rings+(j+1)%rings]*(w-u)
	return p*(1.-u)+tip*w+v[(k+1)*rings+j]*(u-w)

func _spot(x:float,a:float,r:float,hue:Color):
	var p=_surface(x,a)
	var n=_normal(x,a)
	var u=n.cross(X).normalized()
	var w=u.cross(n)
	var begin=v.size()
	var rays=7 if grade>1 else 5
	for i in rays:
		var d=TAU*(i+.1)/rays
		_point(p+u*r*sin(d)+w*(r*1.29)*cos(d)-n*.016,n,hue*.96,FIN)
	_cap(begin,rays,p+n*.043,n,hue,FIN)

func _face():
	for s in [-1.,1.]:
		var side=Z*s
		var cheek=Vector3(-5.49,.24,3.434*s)
		_gem(cheek,Vector3(.475,.504,.156),Color("5087a2"),HIDE,sides+2,5+grade*2)
		_gem(cheek+side*.094,Vector3(.401,.437,.172),INK,GOLD,sides+2,5+grade*2)
		_gem(cheek+side*.175-Y*.029-X*.021,Vector3(.299,.367,.124),Color("102035"),GOLD,sides+2,5+grade*2)
		_gem(cheek-X*.138+Y*.162+side*.281,Vector3(.116,.127,.063),Color("fffdfa"),WATER,7,4)
		if grade>0:
			_gem(cheek+X*.138-Y*.115+side*.277,Vector3(.067,.072,.061),Color("92e4ff"),WATER,5)
			_pipe([cheek-X*.374+Y*.359-side*.082,cheek-X*.198+Y*.521-side*.052,cheek+X*.095+Y*.563-side*.047,cheek+X*.398+Y*.461-side*.074],.033,Color("548ca9"),4,HIDE,true,.02)
		var lip=[Vector3(-8.835,-.001,0.)]
		for i in 15:
			var f=i/14.
			var a=-.024-.213*sin(f*2.33)+.096*pow(f,7.)
			lip.append(_surface(-8.835+2.975*f*f,a if s>0 else PI-a))
		_pipe(lip,.062,Color("31415c"),5,HIDE,true,.039)
		if grade>=1:
			var shadow=[]
			for p in lip:shadow.append(p-Y*.102)
			_pipe(shadow,.041,Color("f1dabe"),4,HIDE,true,.026)
		for k in [2,3,4,5][grade]:
			var line=[]
			for j in range(7+grade*2):
				var f=float(j)/(6+grade*2)
				var a=-.305-.111*k-.1*sin(f*PI)+.076*f
				line.append(_surface(-7.69+.19*k+f*(5.36-.38*k),a if s>0 else PI-a))
			_pipe(line,.029,Color("91b6c5").lerp(Color("d3e0db"),k*.14),3,HIDE,true,.012)
		for k in [3,7,11,17][grade]:
			var x=-1.175+.37*sin(k*15.19)+(-3.42 if k%2 else 1.21)*k/17.
			var a=.28+.595*(.47+.52*sin(k*7.284+.7))
			x=clampf(x,-4.75,-.38)
			a=a if s>0 else PI-a
			var radius=.112+.069*cos(k*4.393)
			_spot(x,a,radius,PEARL)
		if grade>0:
			for j in 4:
				var a=-.022-.045*(j%2)
				_spot(-4.75+j*.28,a if s>0 else PI-a,.061,CREAM)
	var hole=_pos(-4.01,PI*.5,.005)
	_gem(hole,Vector3(.458,.096,.308),Color("85b5ce"),FIN)
	_gem(hole+.056*Y,Vector3(.31,.086,.151),Color("437990"),HIDE)

func _belt(x:float,w:float,lift:float,tint:Color):
	var k=rings+4
	var j=v.size()
	for edge in [-1.,1.]:
		for i in k:
			var a=TAU*i/k
			var gx=x+w*edge+.097*sin(a)
			_point(_pos(gx,a,lift),_normal(gx,a),tint*(.898+.102*sin(a)),HIDE)
	_link(j,j+k,k)

func _harness():
	# A padded blanket drapes over both shoulders. The saddle is bounded
	# by round welt cord, not projected flat onto the flanks.
	var n=10+grade*2
	var edging=[]
	for edge in [-1.,1.]:
		var welt=[]
		edging.append(v.size())
		for i in n+1:
			var a=lerpf(.142,PI-.142,float(i)/n)
			var x=1.19+edge*1.126
			var p=_pos(x,a,.083)
			welt.append(p)
			_point(p,_normal(x,a),Color("215b6e"),HIDE)
		_pipe(welt,.073,Color("8f5135"),4)
	_link(edging[0],edging[1],n+1,false)
	_belt(1.155,.273,.097,COCOA)
	_belt(1.155,.206,.14,Color("b35537"))
	if grade>0:
		for e in [-1.,1.]:
			_belt(1.155+.152*e,.024,.153,HONEY)
	for side in [-1.,1.]:_saddle(side)
	# Raised saddle bridge with warm worn brass caps.
	_pipe([Vector3(.69,2.635,-1.01),Vector3(.69,2.89,-.28),Vector3(.69,2.89,.28),Vector3(.69,2.635,1.01)],.165,COCOA,6)
	for s in [-1.,1.]:
		_gem(Vector3(.69,2.673,.941*s),Vector3(.191,.196,.201),HONEY,GOLD,8,4)
	if grade>0:
		_pipe([Vector3(.69,3.028,-.315),Vector3(.69,3.05,.31)],.067,PEARL,5)
		_gem(Vector3(.688,3.052,.277),Vector3(.102,.058,.144),ICE,FIN,5,1)

func _saddle(s:float):
	var side=Z*s
	var p=Vector3(1.17,.655,2.804*s)
	var front=p+side*.451
	_case(p,Vector3(1.172,.88,.415),Color("71372b"),s,.166)
	_case(p+side*.208,Vector3(1.135,.807,.28),VERMILION,s,.124)
	_case(p+side*.139+Y*.656,Vector3(1.184,.281,.382),Color("dc482b"),s,.124)
	# The letter projects from its leather frame. A raised V fold,
	# red wax button and a pair of brass catches stay legible at distance.
	_case(front+side*.097,Vector3(.864,.553,.052),Color("a92d25"),s,.093)
	_case(front+side*.152,Vector3(.788,.466,.047),CREAM,s,.068)
	var center=front+side*.228
	var fold=[center-X*.779+Y*.407,center-Y*.164,center+X*.779+Y*.407]
	_pipe(fold,.072,WINE,5)
	_pipe(fold,.051,VERMILION,5,GOLD)
	_gem(center-Y*.166+side*.044,Vector3(.167,.163,.082),WINE,HIDE)
	_gem(center-Y*.158+side*.111,Vector3(.125,.121,.044),Color("ff7544"),GOLD,8,4)
	var q=front+side*.229
	var k=v.size()
	for point in [q-X*.751+Y*.459,q+X*.751+Y*.459,q-Y*.097]:
		_point(point,side,Color("fff3d2"),HIDE)
	_tri(k,k+1,k+2)
	if grade>=1:
		var star=center-Y*.154+side*.154
		_pipe([star-X*.064,star+X*.064],.021,CREAM,4,GOLD)
		_pipe([star-Y*.068,star+Y*.068],.021,CREAM,4,GOLD)
	for d in [-1.,1.]:
		var edge=front+side*.078+X*.973*d
		_case(edge+Y*.159,Vector3(.102,.696,.061),WINE,s,.053)
		var catch=edge+side*.074+Y*.22
		_case(catch,Vector3(.15,.122,.037),HONEY,s,.06)
		if grade>0:
			_case(catch+side*.033,Vector3(.095,.057,.045),COCOA,s,.032)
			_gem(edge+side*.085-Y*.332,Vector3(.066,.063,.029),HONEY,GOLD,5,1)
		if grade>1:
			_pipe([center-X*.721*d-Y*.41,center-X*.173*d-Y*.041],.019,Color("dcb987"),4)
			for j in 4:
				var seam=edge+side*.074+X*.055*d+Y*(.364+j*.103)
				_pipe([seam,seam+Y*.069],.013,CREAM,3)
	# Pack straps come over the rails from the saddle, holding the load
	# even when seen from above or from the tail.
	for d in [-1.,1.]:
		var x=1.17+d*.727
		var rail=[_pos(x,PI*.5,.085),_pos(x,PI*.5-s*.392,.086),_pos(x,PI*.5-s*.745,.111),Vector3(x,1.547,2.67*s)]
		_pipe(rail,.107,COCOA,5)
		if grade>0:_pipe([rail[2],rail[2].lerp(rail[3],.234)],.124,HONEY,6,GOLD)
	var crown=front+Y*.929-side*.16
	_pipe([crown-X*.96,crown-X*.76+Y*.052,crown-X*.34+Y*.066,crown+X*.425+Y*.035,crown+X*.944],.084,Color("d8f3ff"),5,FIN,true,.038)
	if grade>0:
		for i in [0,1,2]:
			_gem(crown+X*(-.61+i*.346)+Y*.035,Vector3(.295,.10,.205),Color("ebf9ff"),FIN,6,1)

# Each section is a closed foil. Root rings sit inside the shoulder or
# the caudal peduncle over the entire motion cycle used by _pass.
func _blade(s:float,fluke:bool):
	var slices=[5,7,10,14][grade]
	var k=[6,8,10,12][grade]
	var start=v.size()
	var origin=Vector3.ZERO
	var end=Vector3.ZERO
	for i in slices+1:
		var f=sin(.5*PI*i/slices)
		var taper=sqrt(maxf(.002,1.-f*f))
		var center:Vector3
		var chord:float
		var depth:float
		if fluke:
			center=Vector3(.422+.705*f+1.652*f*f,.031+.217*f+1.324*f*f*f,s*(4.04*f-.061))
			chord=(1.013+.534*sin(PI*f))*taper
			depth=(.372-.21*f)*taper
		else:
			center=Vector3(.68+.858*f+2.228*f*f,-.184-1.341*f-.235*sin(PI*f),s*(4.568*f-.49))
			chord=(1.062+.42*sin(PI*f))*taper
			depth=(.515-.25*f)*taper
		if i==0:origin=center
		if i==slices:end=center
		for j in k:
			var a=TAU*j/k
			var dx=cos(a)*chord
			var point=center+X*dx+Y*(sin(a)*depth+dx*(.134 if fluke else -.103))
			var n=Vector3(cos(a)/chord,sin(a)/depth,0.)
			var speed=-cos(a)*f/maxf(.07,taper)
			n.z=s*(-n.x*(.2+.82*f)-n.y*(.351 if fluke else -.32)+absf(speed)*.52)
			var dye=Color("f9f7ec").lerp(ICE,smoothstep(-.56,.45,sin(a)))
			dye=dye.lerp(Color("3389b4"),.116+.761*smoothstep(.193,.929,f))
			dye*=.782+.218*smoothstep(.0,.24,f)
			if j==k/2:dye=dye.lerp(Color("4f9ac0"),.55)
			if j==0:dye=dye.lerp(Color("f2fffc"),.89)
			_point(point,n,dye,FIN)
		if i>0:_link(v.size()-k*2,v.size()-k,k)
	_cap(start,k,origin,-Z*s,ICE,FIN)
	_cap(start+slices*k,k,end,Z*s,ICE,FIN)

func _dorsal():
	var k=sides
	var start=v.size()
	var top=Vector3.ZERO
	for i in 5:
		var f=i*.25
		var p=Vector3(3.68+.97*f,1.646+1.315*f,0)
		top=p
		for j in k:
			var a=TAU*j/k
			var n=Vector3(cos(a),.34,sin(a))
			_point(p+Vector3(1.42*n.x,0,.394*n.z)*(1.05-f),n,ICE.lerp(SEA,f),FIN)
		if i:_link(v.size()-2*k,v.size()-k,k)
	_cap(start,k,Vector3(3.68,1.64,0),-Y,ICE,FIN)
	_cap(start+4*k,k,top,Y,SEA,FIN)

func _plume():
	for i in 4+grade*2:
		var d=Vector3(cos(i*2.4),0,sin(i*2.4))
		var h=1.58+.373*(i%4)
		var m=d*.306+Y*h*.733
		var tip=d*(1.175-.207*(i%4))+Y*h
		_pipe([-Y*.337,d*.092+Y*h*.38,m,tip.lerp(m,.48)+Y*.126,tip],.117,Color("bbebff"),4,WATER,true,.016)
		_gem(tip+d*.102+Y*.078,Vector3(.135,.162,.135),ICE,WATER,5,2)
		if grade:
			for j in 3:
				var r=.035+.036*(j%2)
				_gem(tip+d*(.307+.146*j)+Y*(.061-.073*j*j),Vector3(r,r*1.34,r),Color("f0fcff"),WATER,4,1)

func _sculpt(q:int,mat:ShaderMaterial):
	grade=q
	sides=[6,8,10,12][q]
	rings=[16,20,28,36][q]
	art=mat
	_body()
	_face()
	_harness()
	_dorsal()
	var meshes=[_emit()]
	for side in [-1.,1.]:
		_blade(side,false)
		meshes.append(_emit())
	for side in [-1.,1.]:_blade(side,true)
	meshes.append(_emit())
	_plume()
	meshes.append(_emit())
	return meshes
