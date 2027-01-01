extends RefCounted
## The footprint, bearing, scale and count of each botanical record belong
## to massif_green. Only indexed local shapes are described here.
const M=preload("res://grove_mesh.gd")
const U=Vector3.UP
const X=Vector3.RIGHT
const Z=Vector3.BACK
const G=2.39996323
const HEART=[
	["4b3a2c","176550","97ca50","fff2bc"], # sheltered coastal thickets
	["6b3730","a83820","ffb02d","ffd369"], # burnt orange maple
	["322546","144a67","52aeae","c0f0fa"], # rain and amethyst
	["483d57","10475b","447986","ecfbff"], # glacial firs
	["312949","204269","4a99a4","ffcd73"], # lamp trees
	["5d3e4a","9b3955","f58268","ffdebf"], # first light
	["824c43","10646c","65c18d","ff9b70"], # coral isles
	["814d33","255b4b","92b960","f45454"], # cactus and yucca
	["50342c","175749","85bf58","71efe2"], # mushroom forest
	["482833","5d2831","cf4727","ffb044"], # scorched wood
	["372f56","284070","7193c0","70ebf0"]] # windswept summits
var zone:int
var bark:Color
var cool:Color
var sun:Color
var accent:Color
var m
var rank:int
var kind:int
var painted=false

func setup(id:int):
	zone=id
	bark=Color(HEART[id][0])
	cool=Color(HEART[id][1])
	sun=Color(HEART[id][2])
	accent=Color(HEART[id][3])

func make(which:int,tier:int,mat:ShaderMaterial)->ArrayMesh:
	painted=false
	_form(which,tier)
	var model=m.mesh(mat)
	m=null
	return model

# Camps share an existing, vertex-painted draw call with the tents.
# Translate the same local branching skeleton to solid leaflets there.
func emblem(which:int)->Array:
	painted=true
	_form(which,0)
	var v=PackedVector3Array()
	var ink=PackedColorArray()
	var key=Vector3(.447,.77,-.431)
	for i in m.ix:
		v.append(m.v[i])
		var c=m.c[i]*(.924+.213*m.n[i].dot(key))
		ink.append(Color(c.r,c.g,c.b))
	m=null
	return [v,ink]

func _form(which:int,tier:int):
	m=M.new()
	rank=tier
	kind=which
	if which<=1:
		match zone:
			0:
				if which==0:_cedar()
				else:_crown()
			1:_crown()
			2,3,5,10:
				if which==0:_cedar()
				else:_crown()
			4:_lantern()
			6:
				if which==0:_antler()
				else:_pandanus()
			7:
				if which==0:_cactus()
				else:_yucca()
			8:_toadstool()
			9:_firewood()
	elif which==3:_shrub()
	elif which==4:_mat()
	elif which==5:_meadow()

func _sprig(a:Vector3,b:Vector3,wide:Vector3,id:int,c:Color,strength:float=.5,wind:float=.7,base:float=.34,fold:float=.26):
	if painted:
		var delta=b-a
		m.leaf(a,delta,U*delta.length()*.118,wide*.56,-1,c,.0,0.,2,.274)
		var mid=a.lerp(b,.371)+U*delta.length()*.109
		for side in [-1.,1.]:
			var tip=a.lerp(b,.758)+wide*side*.811-U*.026
			m.tri(mid-wide*.214,mid+wide*.214+U*.025,tip,c*.82,0.,1.27)
	else:
		m.spray(a,b,wide,id,c,strength,wind,fold,base,rank==0)

# Narrow seed cones, hanging flowers and frosted berries.
func _bud(q:Vector3,height:Vector3,span:float,c:Color,w:float):
	var j=m.v.size()
	var dir=height.normalized()
	var ax=dir.cross(Z if absf(dir.z)<.75 else X).normalized()
	var az=dir.cross(ax)
	m.pt(q,dir,c*1.18,w)
	m.pt(q-height,-dir,c*.62,w)
	for i in 4:
		var d=ax*cos(i*PI*.5)+az*sin(i*PI*.5)
		m.pt(q-height*.61+d*span,d,c,w)
	for i in 4:
		var a=j+2+i
		var b=j+2+(i+1)%4
		m.face(j,a,b)
		m.face(j+1,b,a)

func _root(skirt:float,wood:Color,tile:int=M.BARK):
	if rank<2:return
	for j in 4:
		var d=M.axis(j*1.571+.444)
		m.stem(d*skirt-U*.112,d*.023+U*.138,.024,.018,wood*.86,tile,4,false,.31)

# Off-axis layered firs. Boughs arch outwards, the ends drop under snow
# or turn into the prevailing wind. Every level sits on a common trunk.
func _cedar():
	var snow=zone==3
	var storm=zone==10
	var slope=Vector3(.135,0,-.03) if storm else Vector3(.041,0,.021)
	var heel=U*.482
	var tip=U*.959+slope
	var high=Color("e4f4fa") if snow else sun
	var low=Color("245167") if snow else cool
	var tile=M.FROST if snow else M.PINE
	var strength=.754 if snow else (.67 if zone==0 else .063)
	var radius=.046
	var sides=7 if rank else 5
	m.stem(-U*.101,heel,radius*1.105,.025,bark,M.BARK,sides,false,.44)
	m.stem(heel,tip,.026,.006,bark*1.2,M.BARK,sides,false,.38,0.,.58)
	_root(.109,bark)
	var count=18 if storm else 22
	for j in count:
		var f=j/float(count)
		var a=G*j+.35*sin(3.19*j+.66)
		var d=M.axis(a)
		var w=d.cross(U)
		var stem=.277+.611*f
		var q=U*stem+slope*clampf((stem-.482)/.477,0.,1.)
		var broad=1.162 if zone==0 else (1.15 if storm else 1.096)
		var branch=lerpf(.305,.101,f)*broad*(1.+.17*sin(2.48*j+.71))
		var pull=lerpf(-.481,.281,f) if snow else lerpf(-.254,.427,f)
		var stretch=d+U*pull
		if storm:stretch+=X*.493
		var reach=q+branch*stretch
		var edge=w*branch*(.504+.123*sin(2.7*j+.31))
		var color=low.lerp(high,.123+.826*f)*(.929+.114*cos(.9*j))
		var base=f*.43
		var hinge=q+branch*(stretch*.54+U*.169)
		var movement=.42+f*.48
		if rank and j%2==0:
			m.stem(q,hinge,.0137-.006*f,.0043,bark*1.24,M.BARK,3,false,.29,base,movement*.67)
		_sprig(q,reach+U*.029,edge+U*(.023*cos(j)),tile,color,strength,movement,base,.52)
		if rank or j%2==1:
			var side=w*(.47 if j%2 else -.47)
			var hang=hinge+branch*(stretch*.57+side-U*(.391-.25*f))
			var width=(w-d*side.dot(w))*.31*branch
			_sprig(q.lerp(hinge,.68),hang,width+U*.016,tile,color*.87,strength,movement*1.03,movement*.48,.43)
		if rank>=2 and j%3==0:
			var end=hinge+branch*(d*.76+U*.366+w*.206)
			_sprig(hinge,end,edge*.48,tile,color*1.13,strength,movement,movement*.69)
			if j<10 and zone!=10:
				_bud(hinge-U*.017,-U*.05,.016,Color("8f6351") if not snow else Color("b4d2df"),movement*.65)
		if storm and rank and j%4==0:
			m.tri(hinge,reach+U*.012,reach+X*.065,accent,.74,1.21)
	for i in 4:
		var d=M.axis(i*1.58)
		_sprig(tip-U*.145-slope*.31,tip+d*.052+U*(.083-.025*i),d.cross(U)*.084,tile,high,strength,.98,.42,.28)
	if rank:
		# Short, dark inner boughs break up the gaps between whorls. Each
		# card runs up the trunk as well as out from it.
		for j in 9:
			var t=(j+.211)/9.
			var h=.276+t*.547
			var q=U*h+slope*clampf((h-.482)/.477,0.,1.)
			var d=M.axis(1.11+j*G)
			var end=q+d*(.192-.108*t)+U*(.077+.13*t)
			_sprig(q,end,d.cross(U)*(.131-.04*t),M.PINE,low.lerp(high,t*.411),.55 if snow else strength,.426+.28*t,t*.364,.341)
	if snow and rank:
		for j in 7:
			var d=M.axis(j*G+.62)
			var top=heel+U*(.063*j)+slope*.132*j
			_sprig(top,top+d*(.164-.013*j)+U*.048,d.cross(U)*.105,M.FROST,Color("bbdae4"),.89,.76,.32,.27)

# Broadleaf boughs turn twice, ending in overlapping, folded sprays.
func _crown():
	var autumn=zone==1
	var high=zone==5
	var wet=zone==2
	var storm=zone==10
	var snow=zone==3
	var low=cool
	var bright=sun
	var tile=M.ALDER
	var strength=.58
	var shift=X*.064-Z*.032
	if autumn or high:
		tile=M.MAPLE
		strength=.71 if autumn else .16
		if kind==1 or high:
			bright=Color("f4bf46") if autumn else Color("ffa876")
			low=Color("bb4618") if autumn else Color("823052")
			shift=-Z*.092
	elif wet or storm:
		tile=M.WILLOW
		strength=.033
		if wet:low=Color("42418c");bright=Color("a887d8")
		shift=X*(.12 if wet else .197)
	elif snow:
		tile=M.FROST
		strength=.84
		low=Color("538293")
		bright=Color("ecfdff")
	var shoulder=U*(.387 if kind==0 else .447)
	var axis=shoulder+U*.296+shift
	var width=.052 if kind==1 else .046
	var size=1.11 if kind==1 else .944
	var sides=7 if rank else 5
	m.stem(-U*.118,shoulder,width*1.08,width*.674,bark,M.BARK,sides,false,.35)
	m.stem(shoulder,axis,width*.701,.015,bark*1.19,M.BARK,sides,false,.37,0.,.23)
	_root(width*2.1,bark)
	var count=7 if kind==1 else 6
	for j in count:
		var t=(j+.3)/count
		var d=M.axis(j*G+kind*.767)
		var w=d.cross(U)
		var start=shoulder.lerp(axis,t*.922)
		var height=.196+.073*t+.05*sin(j*3.97)
		var limb=(.262-.103*t)*size*(1.+.19*cos(j*1.29))
		var end=start+d*limb+U*height+shift*(.15+.266*t)
		var hinge=start.lerp(end,.72)-U*.042
		var a=t*.17
		if rank:
			m.stem(start,hinge,.028-.009*t,.017,bark,M.BARK,4,false,.28,a,.31)
			m.stem(hinge,end,.017,.007,bark*1.24,M.BARK,3,false,.39,.31,.45)
		else:
			m.stem(start,end,.03-.012*t,.006,bark,M.BARK,3,false,.29,a,.45)
			hinge=start.lerp(end,.64)
		var dye=low.lerp(bright,.12+.739*t)
		var shade=(.872+.092*cos(j*4.3))
		var span=(.176-.026*t)*size
		var top=.137+.046*t
		_sprig(start.lerp(hinge,.53),end+d*.082+U*top,w*span,tile,dye*1.08,strength,.805,.22,.44)
		_sprig(hinge,end+w*.147+U*top*.74,d*span+U*.043,tile,dye,strength,.72,.3)
		_sprig(hinge,end-w*.103+d*.108+U*.065,(d*.56+w*.74)*span,tile,dye*.95,strength,.84,.3)
		_sprig(hinge,end+d*.124-U*.063,w*span+U*.109,tile,dye*shade,strength,.66,.3)
		if rank:
			_sprig(end,end-w*.14+U*top-d*.054,(d*.41+w*.49)*span,tile,dye*1.13,strength,.98,.45)
			_sprig(end,end+w*.074+d*.19-U*.084,(w+U*.48)*span*.81,tile,dye*.98,strength,.85,.45)
		if rank>1:
			m.stem(hinge,hinge+w*.095+U*.025,.012,.005,bark*1.174,M.BARK,3,false,.23,.31,.41)
			_sprig(hinge+w*.095+U*.025,end+w*.111+d*.081-U*.096,(w*.72-d*.62)*span,tile,dye*.83,strength,.84,.41)
		if wet or storm:
			var long=.208+.118*sin(j*2.43+.55)
			_sprig(end,end-U*long+shift*.66+d*.149,w*.103,M.WILLOW,dye,.03,.92,.45,.25)
		elif rank and j%3==0 and not snow:
			_sprig(start,hinge+U*.122,w*.106,M.LAUREL if zone==0 else tile,dye*.78,strength*.72,.62,a)

func _lantern():
	var head=U*.66+Vector3(.073,.031,.01)
	m.stem(-U*.09,U*.407,.053,.029,bark,M.BARK,6,false,.177)
	m.stem(U*.403,head,.031,.017,bark*1.44,M.BARK,5,false,.27,0.,.31)
	_root(.091,bark)
	var n=6 if kind==0 else 8
	for j in n:
		var t=j/float(n)
		var d=M.axis(j*G)
		var side=d.cross(U)
		var a=U*.405+(head-U*.405)*t
		var b=a+d*(.139+.063*cos(6.31*t+.83))+U*(.096+.095*t)
		var end=b+d*(.091+.024*sin(j*8.))+U*.041
		var dye=cool.lerp(sun,.17+.623*t)
		m.stem(a,b,.026-.011*t,.009,bark*1.35,M.BARK,4,false,.18,t*.31,.45)
		var leaf=M.WILLOW if kind else M.LAUREL
		_sprig(a,b+U*.117,side*.137,leaf,dye,.047,.82,t*.31)
		_sprig(b,end+side*.08+U*.119,d*.117,leaf,dye*1.24,.056,.82,.45)
		_sprig(b,end-side*.114+U*.063,(side*.76+d*.52)*.131,leaf,dye,.05,.77,.45)
		if rank:
			_sprig(b,end-U*(.136+.047*cos(j)),side*.096,M.WILLOW,dye*.9,.062,.74,.45)
			_sprig(b,b+U*.139-side*.135,d*.102,leaf,dye*1.08,.059,.78,.45)
		if j%2==0 or rank:
			var wick=b-U*(.108+.076*cos(.069+j*4.51))
			m.stem(b,wick,.0058,.0035,Color("879a80"),-1,3,false,0.,.45,.59)
			var ink=accent if j%3 else Color("78e2e2")
			_bud(wick,-U*.073,.03,ink,.59)
			if rank==2:
				_bud(wick-U*.057,-U*.046,.014,Color("ffe6af"),.59)
				for s in [-1.,1.]:
					m.tri(wick+side*.024*s-U*.037,wick+side*.055*s-U*.064,wick+side*.021*s-U*.07,ink*.81,.59)
	_sprig(head,head+U*.282+X*.032,Z*.144,M.LAUREL,sun,.067,.96,.31)

# Branching staghorn corals keep the island colour language. Small forked
# tips and growth rims replace the straight bundle of cut cylinders.
func _antler():
	var trunk=Color("9e4146")
	var pink=Color("f37b6d")
	var bone=Color("ffd9a0")
	var crown=U*.472
	m.stem(-U*.139,crown,.058,.044,trunk,M.BARK,6,false,.17)
	_root(.095,trunk,M.CAP)
	m.stem(crown-U*.047,U*.918+X*.041,.056,.027,pink,M.CAP,5,true,.21)
	for i in 5:
		var d=M.axis(i*G+.21)
		var w=d.cross(U)
		var q=crown+U*(i*.042)
		var elbow=q+d*(.143+.051*sin(1.45*i))+U*(.084+.069*sin(i*2.51))
		var tip=elbow+U*(.166+.041*cos(i*1.71))+d*.069+w*.026
		var tint=trunk.lerp(pink,i*.15+.11)
		var sides=5 if rank else 4
		m.stem(q,elbow,.038,.035,tint,M.CAP,sides,false,.17)
		m.stem(elbow,tip,.036,.027,pink,M.CAP,sides,true,.127)
		if rank or i%2:
			var fork=elbow.lerp(tip,.57)
			var end=fork+w*(.099 if i%2 else -.093)+d*.036+U*.071
			m.stem(fork,end,.019,.014,accent,-1,4,true)
			if rank==2:
				m.stem(end,end+U*.039,.013,.012,bone,M.CAP,4,true,.057)
		if rank:
			m.stem(tip,tip+U*.031+d*.011,.027,.019,bone,M.CAP,5,true,.13)
			if rank==2:
				_sprig(elbow,elbow+d*.144-U*.121,w*.078,M.FERN,Color("ca6354"),.01,.24,0.)
				var horn=elbow.lerp(tip,.36)
				m.stem(horn,horn-w*.044+U*.068,.021,.019,tint*1.18,M.CAP,4,false,.14)
				m.stem(horn-w*.044+U*.068,horn-w*.104+U*.138,.019,.008,Color("ffc797"),M.CAP,4,true,.081)
	m.stem(U*.918+X*.041,U*.971+X*.039,.029,.016,bone,M.CAP,5,true,.06)

func _pandanus():
	var h=U*.684+X*.041
	m.stem(-U*.08,U*.421,.056,.042,bark,M.PALM,6,false,.43)
	m.stem(U*.421,h,.042,.032,bark*1.27,M.PALM,6,false,.52,0.,.23)
	if rank:
		for j in 5:
			var d=M.axis(j*G)
			m.stem(U*(.229+.067*(j%2)),d*.116-U*.042,.022,.01,bark,M.PALM,4)
	for j in 16:
		var t=j/16.
		var d=M.axis(j*G+.17*sin(j*6.11))
		var ink=cool.lerp(sun,t)
		var v=d*(.286+.114*sin(PI*t)-t*t*.149)+U*(.511*t-.173)+X*.056
		var side=d.cross(U)
		m.leaf(h,v,U*(.163-.091*t),side*(.059+.019*sin(t*8.66)),M.RIB,ink,.23,.82,3 if rank else 2,.42,.11,.23)
		if rank==2 and j%2:
			m.leaf(h,v*.8+side*.038,U*.06,side*.021,M.BLADE,ink*.97,.18,.75,3,.35,.26,.23)
	if rank:_bud(h-U*.101,-U*.057,.046,accent,.16)

func _yucca():
	var start=U*.406
	m.stem(-U*.11,start,.063,.033,bark,M.PALM,5,false,.35)
	_root(.113,bark,M.PALM)
	for j in 3:
		var d=M.axis(j*2.094+.1)
		var c=start+U*(.132+.115*j)+d*(.109+.024*j)
		m.stem(start-U*.046,c,.029,.018,bark*1.21,M.PALM,5)
		for k in 11:
			var dir=M.axis(k*G+j*.71)
			var t=k/11.
			var v=dir*(.186-.084*t)+U*(.332*t-.089)
			var color=cool.lerp(sun,.19+.79*t)
			if k==0:color=Color("b18242")
			if rank and (k%3==0 or rank==2 and k%2):
				m.leaf(c,v,U*.043,dir.cross(U)*.025,M.BLADE,color,.21,.54,2,.46)
			else:
				var side=dir.cross(U)*.027
				m.tri(c-side,c+side,c+v,color,.24,1.31)
		if rank and j>0:
			var tip=c+U*.224
			m.stem(c,tip,.007,.004,sun,-1,3,false,.0,0.,.36)
			_bud(tip,U*.081,.03,Color("ffe9ad"),.36)

func _cactus():
	# Recessed ribs run continuously around each grooved shaft.
	var centre=U*.853+X*.013
	_flute(-U*.096,centre,.061,.053)
	for i in 2:
		var d=M.axis(.279+3.21*i)
		var origin=U*(.301+.147*i)
		var elbow=origin+d*(.122+.044*i)+U*.039
		var knee=elbow+d*.028+U*.056
		var top=knee+U*(.38-.224*i)+d*.018
		m.stem(origin,elbow,.046,.041,cool*1.24,M.BLADE,5,false,.28)
		m.stem(elbow,knee,.041,.044,cool*1.39,M.BLADE,5,false,.27)
		_flute(knee,top,.044,.037)
		_bud(top+U*.034,U*.049,.026,accent,.02)
		if rank:
			for j in 4:
				var angle=M.axis(j*1.575)
				m.tri(top-angle*.015+U*.023,top+U*.053+angle*.033,top+angle*.03+U*.03,Color("ff8862"))
	if rank:
		for j in 10:
			var d=M.axis(j*G)
			var pos=U*(.11+.07*j)+d*.056+X*.009
			var side=d.cross(U)
			m.tri(pos-side*.007,pos+side*.007,pos+d*.016+U*.009,Color("fff4b8"))

func _flute(a:Vector3,b:Vector3,w:float,u:float):
	var count=14 if rank==2 else (10 if rank else 7)
	var color=cool.lerp(sun,.37)
	var style=Vector2(0,.282)
	for k in count+1:
		var t=k/float(count)
		var i=m.v.size()
		var d=M.axis(t*TAU)
		var wide=.896 if k%2 and k<count else 1.
		var tint=(color*.81 if wide<1. else color*1.15)
		m.pt(a+d*w*wide,d,tint*.79,0.,M.uv(M.BLADE,t,0.),style)
		m.pt(b+d*u*wide,d,tint,0.,M.uv(M.BLADE,t,1.),style)
		m.pt(b+U*u*.76+d*u*wide*.646,(d+U).normalized(),tint*1.21,0.,M.uv(M.BLADE,t,.97),style)
		if k:
			m.quad(i-3,i,i+1,i-2)
			m.quad(i-2,i+1,i+2,i-1)
		if k>1 and k<count:m.face(i+2,i-1,i+2-3*k)

# The umbrella is one closed mesh. Alternating gill ridges run right up
# under the wavy lip and the ochre pigment is mapped on the convex surface.
func _toadstool():
	var mid=Vector3(.023,.418,-.013)
	var q=Vector3(-.017,.766,.032)
	var stem=Color("bbc7a3")
	var cream=Color("ffe7ac")
	var tint=Color("cf4d3b") if kind==0 else Color("195578")
	var edge=Color("ffb054") if kind==0 else Color("56e2c2")
	var size=.302 if kind==0 else .386
	var n=16 if rank==2 else (12 if rank else 9)
	m.stem(-U*.118,mid,.063,.039,stem,M.WOOD,6,false,.24)
	m.stem(mid,q,.04,.063,cream,M.WOOD,6,false,.27,0.,.12)
	if rank:m.stem(mid+U*.146,mid+U*.09,.039,.084,stem,M.WOOD,8,false,.17,.055,.038)
	var root=m.v.size()
	m.pt(q-U*.071,-U,cream,.12,M.uv(M.WOOD,.5,.5),Vector2(0,.048))
	m.pt(q+U*.221,U,tint.lerp(edge,.39),.12,M.uv(M.CAP,.5,.5),Vector2(0,.49 if kind==0 else .039))
	var cap=Vector2(0,.48 if kind==0 else .023)
	for i in n+1:
		var a=TAU*i/n
		var d=M.axis(a)
		var k=m.v.size()
		var warp=1.+sin(a*3.+.37)*.074+sin(a*5.+.3)*.052
		var diff=cos(a*3.+.73)*.041+sin(a*2.)*.015
		var off=d*warp*size
		var val=(.85+.14*sin(a*1.14))
		var u=.5+d.x*.449
		var z=.5+d.z*.449
		var gill=q+off*.634-U*(.06+.019*(i%n%2)-diff*.45)
		var skirt=q+off+U*(diff-.017)
		var lip=q+off*1.02+U*(diff+.027)
		var middle=q+off*.716+U*(.155+diff*.444)
		var strain=cream if kind==0 else Color("b6fff1")
		m.pt(gill,(d*.32-U).normalized(),strain*(.85 if i%n%2 else .578),.12,M.uv(M.WOOD,u,z),Vector2(0,.097))
		m.pt(skirt,d,edge,.12,M.uv(M.WOOD,u,z),Vector2(0,.097))
		m.pt(lip,d,strain,.12,M.uv(M.WOOD,u,z),Vector2(0,.097))
		m.pt(lip,d,tint*.73,.12,M.uv(M.CAP,u,z),cap)
		m.pt(middle,(U+d*.74).normalized(),tint*(val+.17),.12,M.uv(M.CAP,.5+d.x*.32,.5+d.z*.32),cap)
		if i:
			m.face(root,k-5,k)
			m.quad(k-5,k,k+1,k-4)
			m.quad(k-4,k+1,k+2,k-3)
			m.quad(k-2,k+3,k+4,k-1)
			m.face(k-1,k+4,root+1)
	if rank>=1:
		for j in (7 if rank==2 else 4):
			var f=.29+.53*fposmod(j*.423,1.)
			var k=(j*7+1)%n
			var a=m.v[root+6+5*k]
			var b=m.v[root+11+5*k]
			var c=m.v[root+1]
			var d=M.axis(j*G)
			var center=c.lerp(a.lerp(b,.46),f)
			var w=.029+.011*sin(8.5*j+1.4)
			if rank==2:
				m.seed(center,Vector3(w,.011,w*.81),cream,M.CAP,4,Vector3.ZERO,.12,.066)
			else:
				m.tri(center+U*.006,center+d.cross(U)*w-U*.008,center+d*w-U*.012,cream,.12)

func _firewood():
	# Split tops, a charred shoulder and an occasional pioneer spray.
	var a=U*.341
	var b=a+Vector3(-.053,.217,.059)
	var end=b+Vector3(.131,.378,-.054)
	var shade=Color("352434")
	m.stem(-U*.117,a,.071,.048,shade,M.BARK,6,false,.17)
	m.stem(a,b,.049,.039,shade*1.34,M.BARK,6,false,.23)
	m.stem(b,end,.041,.022,bark,M.BARK,6,true,.16)
	_root(.126,shade)
	for j in (3 if kind==0 else 5):
		var d=M.axis(j*G)
		var p=a.lerp(b,j*.223)
		var q=p+d*(.173-.017*j)+U*(.085+.048*cos(j*3.54))
		var tip=q+d*.084+U*(.139+.091*sin(j*1.73))
		m.stem(p,q,.031,.022,bark,M.BARK,4,false,.18)
		m.stem(q,tip,.024,.007,shade*1.14,M.BARK,4,true,.21)
		if j%2==0 or rank:
			var shoot=q-d.cross(U)*.095+U*.059
			m.stem(q,shoot,.015,.004,bark,M.BARK,4,true,.14)
			if kind==1 or j==0:
				_sprig(q,shoot+U*.089,d*.102,M.MAPLE,sun,.38,.33,.04)
			elif rank:_sprig(q,tip+d*.021,d.cross(U)*.047,M.REED,bark*1.61,.12,.34,0.)
	for j in 4:
		var d=M.axis(j*1.57)
		m.tri(end-d*.017,end+d*.021,end+d*.049+U*(.013+.013*j),sun*.83)
		if rank:
			var q=b+d*.04
			m.tri(q,q+d.cross(U)*.011,q-U*.183-X*.031,accent*.78)
	if kind==1:
		_sprig(end-U*.047,end+U*.12+X*.107,Z*.102,M.MAPLE,sun,.46,.52,.04)
		_sprig(end-U*.036,end+U*.042-Z*.152,X*.11,M.MAPLE,sun*.86,.34,.46,.04)

# On a hillside all vectors are local to its actual ground normal. Tufts
# start below that plane, avoiding a cut stem when the camera is lower.
func _shrub():
	var base=-U*.097
	var form=[M.LAUREL,M.MAPLE,M.FERN,M.FROST,M.WILLOW,M.MAPLE,M.LAUREL,M.REED,M.FERN,M.MAPLE,M.PINE][zone]
	var amount=[.53,.67,.072,.77,.04,.15,.21,.39,.55,.22,.044][zone]
	var tint=cool.lerp(sun,.42)
	if zone==7:
		for i in 9:
			var d=M.axis(i*G)
			var v=d*(.617-i*.041)+U*(.24+.073*i)
			var col=cool.lerp(sun,.078*i)
			if i==0:col=Color("a66a31")
			if rank:
				m.leaf(base,v,U*.11,d.cross(U)*.108,M.BLADE,col,.217,.55,2,.312)
			else:
				m.tri(base-d.cross(U)*.093,base+d.cross(U)*.093,base+v,col,.39)
		_sprig(base,U*.58+X*.094,Z*.339,M.REED,sun,.28,.68,0.)
		return
	elif zone==8:
		for k in 3:
			var d=M.axis(G*k)
			var p=base+d*.283
			var q=p+U*(.482+k*.139)
			m.stem(p,q,.047,.031,Color("add6aa"),M.WOOD,4,false,.23,0.,.341)
			var ink=Color("e49550") if k%2 else Color("379e8b")
			_bud(q+U*.139,U*.173,.195,ink,.341)
	elif zone==3:
		tint=Color("61939c")
	elif zone==9:
		tint=Color("893022")
	for i in (7 if rank else 5):
		var d=M.axis(i*G+.09*i)
		var s=.392+.082*cos(4.73*i)
		var p=base+d*(.1+.06*sin(i))
		var q=p+d*s+U*(.523+.189*cos(i*5.74))
		var hue=tint.lerp(sun,.21+.281*cos(i*2.04))
		if zone==8:q-=U*.211
		if zone==3:hue=Color("89b5bd")
		if zone==2:hue=hue.lerp(Color("b588e0"),.1*i)
		_sprig(p,q,d.cross(U)*(s*.717),form,hue,amount,.41,0.,.39)
	if rank and zone in [0,1,4,6]:
		var bright=.67 if zone==0 else .23
		_sprig(base,U*.65+Vector3(.22,0,.16),Z*.315,M.BLOOM,sun,bright,.62,.0)
	if rank>1 and zone in [2,4,5,10]:
		for i in 3:
			var d=M.axis(i*G)
			var q=base+d*.31+U*(.59+.083*i)
			m.stem(base,q,.014,.009,cool,-1,3,false,.0,.0,.51)
			_bud(q,U*.149,.029,accent,.51)

func _mat():
	var form=[M.FERN,M.REED,M.FERN,M.PINE,M.WILLOW,M.REED,M.FERN,M.REED,M.FERN,M.REED,M.REED][zone]
	var dye=cool.lerp(sun,.54)
	var tone=Color("9dd667") if zone==0 else sun
	var amt=[.51,.44,.103,.081,.052,.171,.163,.42,.58,.19,.067][zone]
	if zone==3:
		dye=Color("7497a6")
		tone=Color("ddeef5")
	if zone==7:dye=Color("bf8b3f");tone=Color("edbe65")
	var count=7 if rank else 4
	for j in count:
		var d=M.axis(j*G)
		var start=d*(.10+.19*fposmod(j*.47,1.))-U*.064
		var h=.44+.15*cos(j*3.93+.021)
		if zone in [3,9]:h*=.72
		var q=start+U*h+d*(.19 if zone!=4 else .29)
		var ink=dye.lerp(tone,j/float(count))
		if zone==3:form=M.REED if j%2 else M.PINE
		m.spray(start,q,d.cross(U)*(.44*h+.044),form,ink,amt,.44,.04,0.,true)
		# Curved arching accent grass blades for richer silhouette up close
		if rank:
			var bd=M.axis(j*G+1.15)
			var bh=h*(.76+.28*sin(j*2.1))
			m.leaf(start,bd*(.28*bh)+U*bh,U*(.18*bh),bd.cross(U)*(.046*bh+.018),M.BLADE,ink.lerp(tone,.35),.24,.48,3,.26)

func _meadow():
	var bud=accent
	var vein=cool.lerp(sun,.49)
	var foot=-U*.076
	var id=M.FERN
	var amount=.3
	if zone in [1,5,7,9,10]:id=M.REED
	if zone==3:id=M.FROST;amount=.713;vein=Color("91b5cc")
	if zone==4 or zone==2:amount=.053
	if zone==5:bud=Color("ffdaa1")
	for i in (6 if rank else 3):
		var d=M.axis(i*G)
		var q=foot+d*.25
		m.spray(q,q+d*.18+U*(.34+.11*sin(i*2.8)),d.cross(U)*.18,id,vein,amount,.427,.14,0.,true)
		if rank and i%2==0:
			var bd=M.axis(i*G+.95)
			m.leaf(q,bd*.24+U*.32,U*.11,bd.cross(U)*.038,M.BLADE,vein.lerp(sun,.3),.20,.42,3,.24)
	for j in (5 if rank else 3):
		var d=M.axis(j*G+.78)
		var root=foot+d*.28
		var mid_s=root+d*.048+U*(.28+.06*cos(j*2.31))
		var head=root+d*.115+U*(.54+.12*cos(j*2.31))
		# Gracefully curved 2-segment stem instead of straight flat rectangle
		m.stem(root,mid_s,.016,.012,vein.darkened(.14),-1,4,false,0.,0.,.24)
		m.stem(mid_s,head,.012,.009,sun*.92,-1,4,false,0.,.24,.461)
		var hue=bud if j%2==0 or zone in [2,4,8,10] else sun
		if zone in [2,4,8,10]:
			_bud(head,U*.105,.052,hue,.461)
			if rank:
				for k in 4:
					var ray=M.axis(k*1.57+j)
					var sep=head-U*.02+ray*.065
					m.tri(head-U*.01,sep-ray.cross(U)*.024,sep+ray.cross(U)*.024,vein,.44)
		else:
			var n_pet=5 if rank else 4
			for k in n_pet:
				var ray=M.axis(k*(TAU/n_pet)+j*.4)
				var side=ray.cross(U)
				var p_mid=head+ray*.056+U*.026
				var p_tip=head+ray*.108+U*.021
				# Cupped 2-segment diamond petal instead of flat single triangle
				m.tri(head,p_mid-side*.038,p_mid+side*.038,hue*.9,.461,1.08)
				m.tri(p_mid-side*.038,p_mid+side*.038,p_tip,hue.lerp(Color("fff8dc"),.22),.461,1.16)
				if rank>1:
					var iray=M.axis(k*(TAU/n_pet)+j*.4+PI/n_pet)
					var itip=head+iray*.068+U*.052
					m.tri(head,itip-iray.cross(U)*.024,itip+iray.cross(U)*.024,hue.lerp(Color("fff9e6"),.35),.461,1.18)
			_bud(head+U*.024,U*.042,.031,Color("ffd471"),.461)
