extends RefCounted
## One batch per parcel, using the same atlas and material as registered.gd.
const Loom=preload("res://swift_feather.gd")
const X=Vector3.RIGHT
const U=Vector3.UP
const Z=Vector3.BACK
const O=Vector3.ZERO
const SHADOW=Color("492935")
const WILLOW=Color("b96a39")
const RAFFIA=Color("e2934a")
const HONEY=Color("ffd594")
const TEA=Color("8a4027")
const LINEN=Color("ffe8b9")
const CANAL=Color("213e63")
const SILVER=Color("bddbec")
const BLUE=Color("417ba2")
const MILK=Color("fffcdf")
const FROST=Color("bdf6f1")
const TEAL=Color("158698")
const DEEP=Color("225f7a")
const FIRE=Color("ef5a22")
const CITRUS=Color("ff952d")
var m
var base=[]

func model(phase:int)->ArrayMesh:
	m=Loom.new()
	if base.is_empty():
		_hamper()
		m._pad()
		base=[m.verts.duplicate(),m.normals.duplicate(),m.indices.duplicate(),m.colors.duplicate(),m.coordinates.duplicate()]
	else:
		m.verts=base[0].duplicate()
		m.normals=base[1].duplicate()
		m.indices=base[2].duplicate()
		m.colors=base[3].duplicate()
		m.coordinates=base[4].duplicate()
	match phase:
		1:_peep()
		2:_nestling()
		3:_empty()
		_:_shell(Vector3(0,.30,0),Basis(Z,-.108),0)
	var packed=m.metalwork()
	m=null
	return packed

# Alternating radial offset of warp and weft makes the reeds interlock.
func _wicker():
	m.kind(4)
	m.lathe(O,[Vector3(.144,.0,.119),Vector3(.153,.016,.13),Vector3(.179,.132,.153),Vector3(.178,.156,.152)],[CANAL,TEA,SHADOW],24)
	m.kind(3)
	for j in 6:
		var start=m.verts.size()
		var lo=.016+j*.0188
		var col=[WILLOW,RAFFIA,Color("ce7a40"),Color("ecab66"),RAFFIA,WILLOW][j]
		for k in 3:
			var h=lo+[0.,.011,.01877][k]
			var tint=[.72,1.19,.87][k]
			for i in 64:
				var a=i*TAU/64.
				var weave=cos(a*16.+j*PI)
				var r=.155+.213*h+.0042*weave+[.0001,.005,.0005][k]
				var n=X*sin(a)+Z*cos(a)
				var surface=(n+U*[-.59,.14,.64][k]).normalized()
				var pos=X*r*sin(a)+U*h+Z*(r-.025)*cos(a)
				m.vertex(pos,surface,col*(tint*(.927+.084*weave)))
				if k>0:
					var v=start+k*64+i
					var w=start+k*64+(i+1)%64
					m.indices.append_array([v-64,v,w,w,w-64,v-64])
	for i in 32:
		var a=i*TAU/32.
		var n=X*sin(a)+Z*cos(a)
		var p=n*.161-Z*.025*cos(a)
		var a1=p+U*.018
		var a2=p+n*.024+U*.133
		var side=U.cross(n)*.0052
		m.quad(a1-side,a2-side,a2+n*.005,a1+n*.005,RAFFIA)
		m.quad(a1+n*.005,a2+n*.005,a2+side,a1+side,HONEY)
	m.kind(1)
	m.loop(U*.012,X*.155,Z*.13,.008,CANAL,28,5)
	m.loop(U*.018,X*.159,Z*.134,.0034,SILVER,28,4)

# A folded leather strap crosses a pivot. Rivets face outward on both sides.
func _handles():
	for s in [-1.,1.]:
		var a=X*s
		m.kind(4)
		for side in [-1.,1.]:
			var low=X*s*.092+Z*side*.115+U*.012
			var high=X*s*.109+Z*side*.139+U*.144
			m.sweep([low,low.lerp(high,.34)+Z*.005*side,high],[.014,.014,.016],[.006,.006,.007],Vector3(.84,0.,-.54*s*side),[CANAL,BLUE,CANAL],6)
			for k in [.13,.75]:
				m.pin(low.lerp(high,k)+Z*.009*side,.0054,SILVER)
		var pin=a*.187+U*.139
		m.kind(1)
		m.tube(pin-a*.018,pin+a*.011,.029,CANAL,12)
		m.tube(pin+a*.01,pin+a*.015,.019,SILVER,10)
		m.tube(pin+a*.014,pin+a*.02,.010,BLUE,8)
		m.kind(4)
		# The two loops tuck behind the collar instead of crossing the contents.
		var path=[]
		var widths=[]
		var depths=[]
		var edge=[]
		for i in 13:
			var f=i*PI/12.
			var p=X*.196*cos(f)+U*(.141+.117*sin(f))-Z*(.128+.029*s)*sin(f)
			p.y+=s*.016*sin(f)
			path.append(p)
			widths.append(.009)
			depths.append(.007)
			edge.append(p+Vector3(.006*cos(f),.005*sin(f),-.003*sin(f)))
		m.sweep(path,widths,depths,Z,[CANAL if s>0 else TEA],7)
		for i in widths.size():widths[i]=.0025
		m.sweep(edge,widths,widths,Z,[SILVER if s>0 else RAFFIA],4)

func _livery():
	# Stamped silver wings on a blue enamel letter. No alpha cards.
	m.kind(1)
	var p=U*.083+Z*.16
	m.box(p-Z*.006,Vector3(.058,.043,.012),CANAL,O,.24)
	m.box(p+Z*.005,Vector3(.055,.04,.008),SILVER,O,.26)
	m.box(p+Z*.011,Vector3(.049,.034,.006),BLUE,O,.19)
	for s in [-1.,1.]:
		var a=X*s
		for j in 3:
			var start=p+a*.045+U*(.023-.018*j)-Z*.004
			var end=start+a*(.074-.015*j)-Z*(.029-.009*j)+U*.027
			var mid=start.lerp(end,.57)+Z*.006-U*.005
			m.sweep([start,mid,end],[.01,.009,.0014],[.005,.006,.0013],U,[BLUE,SILVER,Color.WHITE],6)
	m.box(p+Z*.017,Vector3(.04,.023,.003),MILK,O,.08)
	for s in [-1.,1.]:
		m.tube(p+X*.037*s+U*.019+Z*.021,p-U*.005+Z*.021,.0026,DEEP,5)
	m.tube(p-U*.004+Z*.02,p-U*.004+Z*.026,.0094,Color("be3026"),10)
	m.pin(p-U*.002+Z*.026,.0035,HONEY)
	# A clasp at the back remains readable when thrown.
	m.box(U*.081-Z*.156,Vector3(.033,.033,.009),CANAL,O,.32)
	m.jewel(U*.082-Z*.166,-Z,U,.028,m.ROSE,14,SILVER,.22)

func _hamper():
	_wicker()
	_handles()
	m.kind(4)
	m.loop(U*.134,X*.176,Z*.152,.013,CANAL,28,5)
	m.loop(U*.128,X*.182,Z*.16,.0048,SILVER,32,5)
	m.loop(U*.157,X*.175,Z*.148,.021,FIRE,32,6)
	m.loop(U*.16,X*.194,Z*.167,.005,CITRUS,32,4)
	m.loop(U*.174,X*.167,Z*.143,.018,CITRUS,32,5)
	m.dot_at(U*.145,Vector3(.157,.022,.129),TEA,16,4)
	# Scalloped shearling wraps the egg and casts a warm inner shadow.
	m.loop(U*.18,X*.144,Z*.122,.022,HONEY,26,5)
	for i in 22:
		var a=i*TAU/22.
		var p=Vector3(.151*sin(a),.184+.0045*cos(a*5.),.128*cos(a))
		m.dot_at(p,Vector3(.034,.022+.003*sin(i),.026),MILK if i%3 else LINEN,7,4,Vector3(.22,a,.16*cos(i)))
	for i in 26:
		var a=i*TAU/26.
		var n=X*sin(a)+Z*cos(a)
		var side=X*cos(a)-Z*sin(a)
		var p=n*.196-Z*.028*cos(a)+U*.151
		m.quad(p-side*.008-U*.004,p-side*.005-U*.006,p+side*.008+U*.004,p+side*.005+U*.006,LINEN)
	_livery()

# Analytic egg profile. The cap and cup share exactly the same 36 tooth seam.
func _tooth(i:int)->float:
	var t=TAU*posmod(i,36)/36.
	return (.108 if i%2 else -.083)+.048*cos(5.*t)+.041*sin(8.*t)-.073*cos(t)

func _point(a:float,t:float)->Vector3:
	var r=.124*cos(t)*(1.-.144*sin(t))
	return Vector3(r*sin(a),.149*sin(t),r*cos(a))

func _normal(a:float,t:float)->Vector3:
	var n=Vector3(sin(a),0,cos(a))
	return (n*(.149*cos(t))+U*.124*(sin(t)+.144*cos(2.*t))).normalized()

func _spots(p,b,mode):
	# Irregular blue freckles, with satellite specks following the shell curvature.
	var spots=[
		[.39,.71,.021], [.62,.8,.006], [.52,.49,.008], [-.38,.46,.015],[-.6,.39,.009],
		[1.29,.45,.017],[1.54,.67,.008],[-1.17,.72,.025],[-1.75,.86,.007],
		[2.13,1.04,.014],[2.85,.56,.023],[2.75,.79,.006],[-2.03,.4,.015],[-2.61,.87,.009],
		[-.2,1.24,.012],[1.98,.39,.008],
		[.15,-.35,.017],[.45,-.48,.009],[-.67,-.47,.023],[-.94,-.31,.006],
		[1.23,-.42,.019],[1.53,-.38,.007],[2.08,-.54,.017],[-1.65,-.32,.012],[-2.4,-.55,.02],[3.,-.47,.017]]
	if mode==0:spots.append_array([[-.1,.03,.026],[.23,.15,.007],[-.68,-.07,.009],[.93,.05,.015],[2.1,-.1,.018],[-1.64,.06,.015],[-2.9,-.03,.022]])
	for k in spots.size():
		var abc=spots[k]
		var a=abc[0]
		var t=abc[1]
		if mode!=0 and mode*t<0:continue
		var count=10 if abc[2]>.011 else 7
		var start=m.verts.size()
		var col=[DEEP,TEAL,Color("43b8bf"),TEAL][k%4]
		for j in range(-1,count):
			var f=j*TAU/count
			var r=abc[2]*(1.+.08*sin(k+3.*f)) if j>=0 else 0.
			var u=a+cos(f)*r/(.117*cos(t))
			var v=t+sin(f)*r/.16
			var n=_normal(u,v)
			m.vertex(p+b*(_point(u,v)+n*(.00125 if j<0 else .00037)),b*n,col)
			if j>=0:m.indices.append_array([start,start+1+(j+1)%count,start+j+1])

func _shell(p:Vector3,b:Basis,mode:int):
	m.kind(0)
	var n=36
	var steps=16 if mode==0 else 8
	var start=m.verts.size()
	for j in steps+1:
		var f=j/float(steps)
		for i in n:
			var a=i*TAU/n
			var t=lerpf(-PI*.5 if mode!=1 else _tooth(i),PI*.5 if mode!=-1 else _tooth(i),f)
			var normal=_normal(a,t)
			var tone=Color("4eb5b6").lerp(FROST,smoothstep(-1.45,.55,t))
			tone=tone.lerp(MILK,smoothstep(.74,1.58,t)*.47)
			m.vertex(p+b*_point(a,t),b*normal,tone)
			if j>0:
				var u=start+n*j+i
				var v=start+n*j+(i+1)%n
				if j>1 or mode==1:m.indices.append_array([u-n,u,v-n])
				if j<steps or mode==-1:m.indices.append_array([v-n,u,v])
	if mode!=0:
		# The break has a pale edge and a recessed lining for views from above.
		var row=start+(n*steps if mode<0 else 0)
		for i in n:
			var a=m.verts[row+i]
			var q=m.verts[row+(i+1)%n]
			var c=p+(a-p)*.936
			var d=p+(q-p)*.936
			m.quad(a,q,d,c,MILK)
			var u=p+(c-p)*.71+b*U*.076*mode
			var v=p+(d-p)*.71+b*U*.076*mode
			m.quad(c,d,v,u,LINEN)
			m.tri(u,v,p+b*U*.134*mode,Color("cd9677"))
	_spots(p,b,mode)

func _peep():
	_shell(Vector3(0,.265,.006),Basis(X,.11),-1)
	var start=m.verts.size()
	m.head(true)
	for i in range(start,m.verts.size()):
		m.verts[i]=Vector3(.001,.293,.014)+(m.verts[i]-m.PEEP)*1.025
	var tipped=Basis(Z,-.154)*Basis(X,-.307)
	_shell(Vector3(-.004,.334,-.005),tipped.scaled(Vector3(.968,.831,.982)),1)

func _nestling():
	var start=m.verts.size()
	m.bird()
	for i in range(start,m.verts.size()):
		var v=m.verts[i]
		# Fold the long swallow tail into the lining, inside the carrying bail.
		var tuck=smoothstep(.102,.18,-v.z)
		v.z+=.050*tuck
		v.y-=.03*tuck
		m.verts[i]=Vector3(0.,.13,.036)+v*1.21

func _empty():
	_shell(Vector3(.003,.283,.024),(Basis(Z,-.272)*Basis(X,.338)).scaled(Vector3(.965,.925,.91)),-1)
