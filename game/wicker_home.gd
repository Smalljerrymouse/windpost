extends RefCounted
## Wildling shelter, built in three passes. The upper twigs and the lining
## follow the same irregular bed. Ground is y=0, away from the centre seat.
const U=Vector3.UP
const X=Vector3.RIGHT
const Z=Vector3.BACK
const O=Vector3.ZERO
const RED=Color("ed4231")
const EDGE=Color("ff9a64")
const SHADE=Color("932a35")
const PAPER=Color("fff1ce")
# Local sources: timber, dry fibres, soft lining, gathered leaf, tips, keepsake.
const HARVEST=[
	["89503a","ddad66","ffebbb","277c66","9dd260","ffb597"],
	["8b4428","e6aa52","ffe29c","b95a23","efc450","ffdd79"],
	["593651","b77762","c8e3ca","1d866e","97db94","cb93fb"],
	["645258","c6a486","e0f2ff","346b70","8cb3b1","f4f6ff"],
	["654253","d09b73","eed6ed","406080","70baa3","ffb958"],
	["915037","e7b160","ffefc9","8a833f","e8bf51","fc8367"],
	["6a4539","cd9e69","f9e2b2","24655e","5dc2ae","eeb3a0"],
	["8e4428","e09951","ffdda6","82722e","f7cd64","f27d37"],
	["70394a","c78359","ffeac9","457454","9cb950","ff7988"],
	["5e3840","b77456","f7ccb0","8a4436","ff9b48","ffc078"],
	["53405d","ba926d","d9e3fc","416889","8fbabe","dbcafa"]]
var points=PackedVector3Array()
var normals=PackedVector3Array()
var paint=PackedColorArray()
var faces=PackedInt32Array()
var wood:Color
var straw:Color
var down:Color
var leaf:Color
var green:Color
var local:Color
var zone:int
static var cloth:StandardMaterial3D

func _begin(z):
	zone=clampi(z,0,10)
	var palette=HARVEST[zone]
	wood=Color(palette[0])
	straw=Color(palette[1])
	down=Color(palette[2])
	leaf=Color(palette[3])
	green=Color(palette[4])
	local=Color(palette[5])
	points.clear()
	normals.clear()
	paint.clear()
	faces.clear()

func _finish()->ArrayMesh:
	if not cloth:
		cloth=StandardMaterial3D.new()
		cloth.vertex_color_use_as_albedo=true
		cloth.vertex_color_is_srgb=true
		cloth.cull_mode=BaseMaterial3D.CULL_DISABLED
		cloth.specular_mode=BaseMaterial3D.SPECULAR_DISABLED
		cloth.roughness=.92
	var d=[]
	d.resize(Mesh.ARRAY_MAX)
	d[Mesh.ARRAY_VERTEX]=points
	d[Mesh.ARRAY_NORMAL]=normals
	d[Mesh.ARRAY_COLOR]=paint
	d[Mesh.ARRAY_INDEX]=faces
	var mesh=ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,d)
	mesh.surface_set_material(0,cloth)
	return mesh

func _v(p,n,c):
	var light=clampf(.79+.19*n.y+.10*n.dot(Vector3(-.62,.51,.54)),.52,.96)
	points.append(p)
	normals.append(n)
	paint.append(Color(c.r*light,c.g*light,c.b*light,1.))

func _tri(a,b,c,tint):
	var n=(c-a).cross(b-a).normalized()
	var idx=points.size()
	for p in [a,b,c]:_v(p,n,tint)
	faces.append_array([idx,idx+1,idx+2])

# Section sweeps. The closed paths wrap the final ring into the first.
func _join(a,b,n):
	for j in n:
		var k=(j+1)%n
		faces.append_array([a+j,a+k,b+k,a+j,b+k,b+j])

func _twig(path,rad,ink,n=5,axis=U,loop=false,ratio=1.):
	var ref=axis
	var start=points.size()
	var count=path.size()
	for i in count:
		var d=(path[(i+1)%count if loop else mini(count-1,i+1)]-path[posmod(i-1,count) if loop else maxi(0,i-1)]).normalized()
		var w=ref.cross(d).normalized()
		ref=d.cross(w).normalized()
		var r=rad[mini(i,rad.size()-1)]
		var c=ink[mini(i,ink.size()-1)]
		var idx=points.size()
		for j in n:
			var ang=TAU*j/n
			var side=ref*cos(ang)+w*sin(ang)*ratio
			_v(path[i]+side*r,side.normalized(),c)
		if i:_join(idx-n,idx,n)
		if not loop and (i==0 or i==count-1):
			for j in range(1,n-1):
				if i:faces.append_array([idx,idx+j,idx+j+1])
				else:faces.append_array([idx,idx+j+1,idx+j])
	if loop:_join(points.size()-n,start,n)

func _sprig(a,b,width,side,c,t):
	var mid=a.lerp(b,.48)
	var fold=(b-a).cross(side).normalized()*width*.38
	if fold.y<0:fold=-fold
	var p=mid+side*width
	var q=mid-side*width
	var ridge=mid+fold
	var under=mid-fold*.6
	_tri(a,ridge,p,c)
	_tri(a,q,ridge,c.lerp(t,.48))
	_tri(ridge,b,p,t)
	_tri(ridge,q,b,c.lerp(t,.71))
	_tri(a,p,under,c)
	_tri(a,under,q,c)
	_tri(under,p,b,t)
	_tri(under,b,q,c)

func _shell(p,d,size):
	var side=U.cross(d)
	var root=p-d*size*.55
	var under=root-U*size*.31
	var prev
	for k in 7:
		var a=(k-3.)*.373
		var q=p+size*(side*sin(a)+d*cos(a)+U*(.36+.17*(k%2)))
		if k:
			_tri(root,q,prev,PAPER if k%2 else local)
			_tri(under,prev,q,local)
		if k==0:_tri(root,under,q,local)
		if k==6:_tri(root,q,under,local)
		prev=q

func _gather(p,d,side,r):
	if zone in [0,6]:
		_shell(p,d,r)
	elif zone in [2,4,8]:
		for k in 5:
			var petal=d.rotated(U,TAU*k/5.)
			var tip=p+petal*r+U*.011
			var corner=p+petal*r*.68+U*.015
			var across=U.cross(petal)*r*.38
			_tri(p,corner-across,tip,local)
			_tri(p,tip,corner+across,local.lerp(PAPER,.53))
		_twig([p,p+U*.013],[r*.34,r*.18],[straw,PAPER],5,side)
	elif zone in [3,10]:
		_sprig(p-d*r*.57,p+d*r*1.26+U*.016,r*.41,side,green,down)
		_sprig(p-d*r*.34,p+d*r*.79+side*r*.82+U*.013,r*.29,side,local,PAPER)
	else:
		for i in [-1.,0.,1.]:
			_sprig(p,p+(d+side*i*.41)*r*1.31+U*(.02-.005*absf(i)),r*.23,side,wood,local if i==0. else straw)

func _bank(t):
	return .326+.007*sin(3.*t+zone*.71)+.005*cos(5.*t+.35*zone)

func _crest(t):
	return .074+.009*sin(3.*t-zone)+.006*sin(7.*t+.47*zone)

func _rim(half,liner):
	var n=20
	var count=11 if half else n
	var start=points.size()
	var m=4 if liner else 6
	for i in count:
		var t=PI*.5+TAU*i/n
		var d=Z.rotated(U,t)
		var h=_crest(t)
		var radius=_bank(t)
		var idx=points.size()
		var pale=straw.lerp(down,.45)
		var sway=sin(5.63*i+zone)
		if liner:
			var limit=h+.031+.013*cos(10.*t)
			var c=down.lerp(straw,.41*(i%2))
			_v(d*(.274+.006*sway)+U*(h-.059),-d,wood.lerp(straw,.37))
			_v(d*(.266+.004*sway)+U*(limit-.022),(U-d).normalized(),pale)
			_v(d*(.288+.009*sway)+U*limit,U,c)
			_v(d*(radius+.004)+U*(h-.01),d,straw)
		else:
			_v(d*(radius-.029)-U*.024,-U,wood.darkened(.27))
			_v(d*(radius+.021)-U*.032,-U,wood.darkened(.14))
			_v(d*(radius+.043+.008*sway)+U*.012,d,wood.lerp(straw,.47))
			_v(d*(radius+.024)+U*(h-.033),d,wood.darkened(.16))
			_v(d*radius+U*(h-.011+.012*sway),U,straw.darkened(.16))
			_v(d*(radius-.039)+U*(.024+.013*sway),-d,wood.lerp(straw,.33))
		if i:
			if liner:_join(idx,idx-m,m)
			else:_join(idx-m,idx,m)
		if half and (i==0 or i==count-1):
			for k in range(1,m-1):
				if i==0:faces.append_array([idx,idx+k,idx+k+1])
				else:faces.append_array([idx,idx+k+1,idx+k])
	if not half:
		if liner:_join(start,points.size()-m,m)
		else:_join(points.size()-m,start,m)

func _rushes(half,liner):
	for j in (9 if half else 18):
		var t=PI*.5+(j+.51)*TAU/18.
		var d=Z.rotated(U,t)
		var e=U.cross(d)
		var h=_crest(t)
		var r=_bank(t)
		if liner:
			var a=d*.289-e*.061+U*(h+.012)
			var b=d*(.283+.008*sin(j*4.))+e*.078+U*(h+.038+.006*sin(j))
			var f=d*.292+U*(h+.052+.007*cos(4.26*j))
			_tri(a,f,f+d*.026-U*.017,straw.lerp(down,.66))
			_tri(a,f-d*.029-U*.027,f,down)
			_tri(f,f-d*.029-U*.027,b,down.lerp(PAPER,.45))
			_tri(f,b,f+d*.026-U*.017,down.lerp(straw,.27))
		else:
			var dir=1 if j%2 else -1
			var a=d*(r-.024*dir)-e*.099+U*(h-.028)
			var b=d*(r+.012*dir)+e*.106+U*(h+.007+.016*cos(t*11.))
			var p=d*(r+.007*sin(j*2.))+U*(h+.014)
			var c=wood.lerp(straw,.2 if j%3 else .7)
			_tri(a,p+U*.012,p+d*.017-U*.009,c)
			_tri(a,p-d*.017-U*.009,p+U*.012,c.lerp(straw,.69))
			_tri(p+U*.012,b,p+d*.017-U*.009,straw)
			_tri(p+U*.012,p-d*.017-U*.009,b,wood.lerp(straw,.72))

func _strand(half,offset):
	var path=[]
	var tone=[]
	var size=[]
	for i in (13 if half else 24):
		var t=PI*.5+TAU*i/24.
		if half and i in [0,12]:t-=(.046 if offset==0 else -.023)
		var d=Z.rotated(U,t)
		var a=TAU*i*.25+offset*PI
		var h=_crest(t)-.026+.029*sin(a)
		var r=_bank(t)+.041+.012*cos(a)
		path.append(d*r+U*h)
		size.append(.019+.003*cos(3.*t+offset))
		tone.append((straw if offset==0 else wood.lerp(straw,.32)).lerp(down,.18*maxf(.0,sin(3.*t+zone))))
	_twig(path,size,tone,3,U,not half,1.12)

func _knot(t):
	var d=Z.rotated(U,t)
	var e=U.cross(d)
	var r=_bank(t)
	var h=_crest(t)
	var arc=[d*(r+.051)-U*.005-e*.012,d*(r+.063)+U*.041,d*(r+.051)+U*(h+.018)+e*.009,d*(r-.004)+U*(h+.038)+e*.014,d*(r-.044)+U*.02]
	_twig(arc,[.008],[straw,straw,down,down,straw,wood],3,e,false,.71)

func _bow():
	# A salvaged strip folded over the lip. The two torn tails hang outside.
	var t=.32
	var d=Z.rotated(U,t)
	var e=U.cross(d)
	var r=_bank(t)
	var h=_crest(t)
	var p=d*(r+.04)+U*(h+.032)
	_twig([d*.274+U*(h+.012),d*.30+U*(h+.057),d*.344+U*(h+.05),p,d*(r+.061)+U*.06,d*(r+.065)+U*.018],[.036],[SHADE,RED,EDGE,RED,RED,SHADE],4,e,false,.19)
	for side in [-1.,1.]:
		var x=e*side
		var a=p+x*.034+U*.022-d*.008
		var b=p+x*.077+U*.026-d*.003
		var k=p+x*.068-U*.009+d*.014
		_twig([p,a,b,k,p],[.01,.016,.015,.015,.009],[SHADE,RED,EDGE,RED,SHADE],3,d,false,.52)
		var mid=p+x*.031-U*.041+d*.022
		var end=p+x*.067-U*(.075+.009*side)+d*.029
		_twig([p,mid,end],[.012,.017,.016],[RED,EDGE,RED],3,e,false,.28)
	_twig([p-U*.015,p,p+U*.016],[.015,.022,.016],[SHADE,RED,EDGE],5,d)

func nest(zone:int,phase:int)->ArrayMesh:
	_begin(zone)
	var half=phase<=0
	_rim(half,false)
	_rushes(half,false)
	_strand(half,0)
	_strand(half,1)
	for i in (3 if half else 6):
		var t=PI*.5+.26+i*TAU/6.+.085*sin(zone+2.*i)
		var d=Z.rotated(U,t)
		var side=U.cross(d)
		var p=d*_bank(t)+U*_crest(t)
		_knot(t)
		# Short crooked ends; chosen to fit below the carry clearance.
		var tip=p+side*.138+U*(.029+.016*cos(4.*t))
		_twig([p-side*.114-U*.016,p+U*.019,tip],[.012,.01,.004],[wood,straw,wood],3)
		_sprig(p+side*.012+U*.006,p+side*.115+d*.029+U*.042,.029,d,leaf,green)
		if i%2==0:
			var center=p+side*.039+d*.028+U*.024
			_gather(center,(side-d*.41).normalized(),d,.038)
	if phase>=2:
		_rim(false,true)
		_rushes(false,true)
		_bow()
	return _finish()

func twig(zone:int)->ArrayMesh:
	_begin(zone)
	for i in [-1.,0.,1.]:
		var a=Vector3(-.117+.007*i,.014*i,.008*i)
		var b=Vector3(.117-.006*i,.006*i,.011*i)
		_twig([a,a*.51+Z*.008,O+U*.009*i,b*.55-Z*.003,b],[.007,.009,.008,.006,.004],[wood,wood.lerp(straw,.38),straw,wood,straw],5)
		if i!=0:
			_twig([a*.57,a*.77+Z*.016*i,a*.88+Z*.017*i],[.006,.004,.002],[wood,straw,down],4)
	for x in [-.027,.019]:
		var ring=[]
		for i in 7:
			var t=TAU*i/7.
			ring.append(Vector3(x+.004*sin(t),.02*cos(t),.018*sin(t)))
		_twig(ring,[.005],[straw,down,straw],4,X,true)
	_sprig(-X*.021+U*.008,-X*.107+Z*.011+U*.021,.018,Z,leaf,green)
	_sprig(X*.022,X*.102-Z*.012+U*.022,.017,Z,leaf,green)
	_gather(X*.046+U*.012,X,Z,.025)
	return _finish()
