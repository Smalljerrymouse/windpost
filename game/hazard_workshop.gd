extends RefCounted
## Each habitat has its own mechanism, wind-up and damaged silhouette.
## Mesh construction happens only when the room is loaded.
const M=preload("res://hazard_shapes.gd")
const Oldpost=preload("res://oldpost_hazards.gd")
const Ground=preload("res://island_ground.gd")
const U=Vector3.UP
const X=Vector3.RIGHT
const Z=Vector3.BACK
const O=Vector3.ZERO
const PAPER=Color("fff3bf")
const INK=Color("283749")
const COLD=Color("8ef7ec")
const TEAL=Color("178477")
const GOLD=Color("ffbb34")
const FIRE=Color("fd542c")
const CORAL=Color("ff7760")
const VIOLET=Color("8d55a8")
const DARK=Color("462c3c")
const PINK=Color("ff7d9f")
const LIME=Color("bfec55")
const BLUE=Color("498bd9")
const SKY=Color("86e8ff")
const COPPER=Color("c57439")
const LEAF=Color("69ac48")
const WHITE=Color("fffff5")
var model
var route
var a:Vector3
var b:Vector3
var center:Vector3
var root:Vector3
var radius:float
var axis:Vector3
var side:Vector3
var angle:float
var kind:int
var ceiling:float
var rng=RandomNumberGenerator.new()
var base=M.new()
var moving=[M.new(),M.new(),M.new(),M.new()]
var pulse=M.new()
var warning=M.new()
var arrest=M.new()
var seal=M.new()
var done=M.new()
var wake=M.new()
var offsets=[]
var turns=[]

func make(d,r):
	model=d
	route=r
	center=d.p
	a=d.a-center
	b=d.b-center
	root=d.root-center
	radius=d.radius
	kind=d.kind
	ceiling=clampf(float(d.get("ceiling",5.6)),2.2,16.)
	axis=(b-a)*Vector3(1,0,1)
	axis=X if axis.length_squared()<.001 else axis.normalized()
	side=Vector3(-axis.z,0.,axis.x)
	rng.seed=d.seed
	angle=rng.randf_range(-.43,.43)
	_handle()
	_boundary()
	_impact()
	match kind:
		0: _tide_shells()
		1: _fault()
		2: _toadstool()
		3: _ice()
		4: _swarm()
		5: _wind()
		6: _tide()
		7: _sands()
		8: _brambles()
		9: _geyser()
		10: _rod()
	Oldpost.dress(self,d,r)

static func dir(a_:float)->Vector3: return Vector3(cos(a_),0.,sin(a_))
func land(p:Vector3,dy:=0.)->Vector3:
	var q=p+center
	q.y=Ground.height(route,model.part,q.x,q.z)
	# Keep an ornamental chip near the lip of an island from stretching
	# down to the floor of the basin if its sample lands just off the rim.
	if q.y< -9000.:q.y=center.y
	return Vector3(p.x,q.y-center.y+dy,p.z)

func _handle():
	# A golden rope loop and two coral tags make the pull handle legible
	# from either side. The released handle folds to show a jade knot.
	var at=root
	var shape=Color("456056")
	var hub=at+U*.54
	base.stone(at+U*.066,Vector3(.44,.289,.37),shape,7)
	base.stone(land(at+X*.32+Z*.21),Vector3(.22,.16,.27),INK,5)
	base.pole(at+U*.13,hub,.165,.136,COPPER,8)
	base.pole(hub-U*.18,hub-U*.088,.184,.184,INK,8)
	base.pole(hub-U*.066,hub,.187,.187,GOLD,8)
	var prev=O
	for i in 13:
		var t=TAU*i/12
		var pt=Vector3(.286*cos(t),.314+.325*sin(t),.062*cos(t))
		if i>0: seal.pole(prev,pt,.059,.059,PAPER if i%3==2 else GOLD,5,false)
		prev=pt
	seal.egg(U*.084,Vector3(.143,.122,.12),FIRE,6)
	seal.leaf(U*.59,Vector3(.48,.59,.07),U*.111,Z*.055,CORAL)
	seal.leaf(U*.59,Vector3(.38,.42,.01),U*.078,Z*.034,FIRE)
	seal.pole(-U*.025,U*.094,.095,.07,INK,6)
	done.pole(-U*.025,U*.081,.178,.15,TEAL,7)
	done.egg(U*.171,Vector3(.143,.17,.143),COLD,6)
	for sign_ in [-1,1]:
		done.leaf(U*.124,Vector3(.36*sign_,.4,0),Z*.11,U*.075,LIME)
	for i in 12:
		var t=TAU*i/12.
		var d=dir(t)
		var high=.42+sin(t*4.)*.23
		wake.spark(d*.56+U*high,.104,LIME if i%2 else COLD)
	# Tangled guide twine runs towards the threatened side without
	# crossing the entire path or visually indicating a tripwire.
	var towards=Vector3(-at.x,0.,-at.z).normalized()
	base.pole(at+U*.31,land(at+towards*.43,.11),.032,.03,GOLD,4,false)
	for i in range(1,4):
		var u=at+towards*(.37*i+.14)
		var tangent=U.cross(towards)
		var head=land(u+towards*.19,.076)
		for sign_ in [-1,1]:
			base.pole(land(u+tangent*(.13*sign_),.07),head,.022,.024,PAPER,4,false)

func _warning_line(from:Vector3,to:Vector3,index:int):
	var delta=to-from
	var n=Vector3(-delta.z,0.,delta.x).normalized()
	var mid=(from+to)*.5
	var start=land(from.lerp(to,.055),.065)
	var finish=land(to.lerp(from,.055),.065)
	var across=land(mid-n*.13,.057)
	var high=land(mid,.23 if index%3==0 else .129)
	var danger=land(mid,.152)
	warning.wash(start,finish,high,FIRE,FIRE,GOLD)
	warning.wash(start,finish,across,GOLD,GOLD,PAPER)
	arrest.band(start,finish,finish+U*.135,start+U*.135,Color("e33629"),Color("ff9761"))
	arrest.tri(start,finish,across,Color("ffdc90"))
	if index%3==0:
		warning.tri(high,start,across,PAPER)
		arrest.tri(start,finish,danger+U*.205,GOLD)
	if index%4==0:
		base.stone(land(mid),Vector3(.078,.077,.09),[CORAL,GOLD,LIME,SKY,PINK,COLD,SKY,GOLD,LEAF,FIRE,BLUE][kind],4)

func _boundary():
	var path=PackedVector3Array()
	if a.distance_squared_to(b)<.01:
		for i in 36: path.append(dir(TAU*i/36.)*radius)
	else:
		for i in 12: path.append(a.lerp(b,i/12.)-side*radius)
		for i in 10:
			var t=PI*i/10.
			path.append(b+(axis*sin(t)-side*cos(t))*radius)
		for i in 12: path.append(b.lerp(a,i/12.)+side*radius)
		for i in 10:
			var t=PI*i/10.
			path.append(a+(-axis*sin(t)+side*cos(t))*radius)
	for i in path.size(): _warning_line(path[i],path[(i+1)%path.size()],i)

func _impact():
	for i in 15:
		var theta=TAU*i/15.
		var q=dir(theta)
		var p=q*rng.randf_range(.29,.56)+U*rng.randf_range(.18,.66)
		var tint=[GOLD,FIRE,LIME,SKY,PINK,WHITE,COLD,GOLD,PINK,FIRE,SKY][kind]
		pulse.blade(p,p+(q+.68*U)*.58,U.cross(q)*.074,tint if i%3 else PAPER)
		if i%3==0: pulse.spark(p+U*.23,.163,PAPER)

func _tide_shells():
	for i in 3:
		var size=[1.,.71,.66][i]
		var yaw=[angle,angle-.88,angle+.73][i]
		var p=land([Vector3(0,0,-.46),Vector3(-.76,0,.18),Vector3(.82,0,.16)][i],.115)
		var basis=Basis(U,yaw)
		var forward=basis*(Z*.39*size)
		p=land(p+forward,.118)-forward
		var lid=moving[i]
		offsets.append(p)
		turns.append(yaw)
		var hue=[Color("e66857"),Color("e7943f"),Color("b66391")][i]
		base.egg(p+basis*(Z*.39*size),Vector3(.55,.17,.53)*size,hue,9)
		base.egg(p+U*.141*size+basis*(Z*.395*size),Vector3(.47,.093,.45)*size,Color("ffb691"),8)
		base.egg(p+U*.249*size+basis*(Z*.43*size),Vector3.ONE*.12*size,WHITE,7)
		var prev=O
		var lip=O
		for j in 15:
			var t=-1.29+j*.1843
			var d=Vector3(sin(t)*.62,.102,cos(t))
			var edge=d*(.96 if j%2==0 else 1.02)*size
			var knuckle=(d*.73+U*(.24 if j%2==0 else .193))*size
			if j>0:
				var shade=hue*(.78 if j%2 else 1.09)
				lid.wash(O,lip,knuckle,shade*.59,shade,shade)
				lid.band(lip,knuckle,edge,prev,shade,PAPER)
				lid.wash(U*.02*size,edge,prev,CORAL,PAPER,PAPER)
				if j%2:
					lid.pole(knuckle*.27,knuckle,.012*size,.025*size,PAPER,4,false)
					lid.crystal(edge,edge-U*.124*size,.035*size,PAPER,4)
			prev=edge
			lip=knuckle
		for sign_ in [-1,1]:
			var eye=Vector3(.16*sign_,.27,.61)*size
			lid.egg(eye,Vector3(.059,.069,.059)*size,DARK,5)
			lid.egg(eye+Vector3(.009,.035,.042)*size,Vector3.ONE*.021*size,WHITE,4)
	for i in 9:
		var p=land(dir(i*2.4)*1.16)
		var bend=dir(i*.9)
		base.leaf(p,p+U*.294+bend*.19,X*.08,Z*.04,TEAL if i%2 else LEAF)

func _fault():
	var q=a
	for i in 12:
		var t=(i+1)/12.
		var end=land(a.lerp(b,t)+side*(.148*sin(1.75*i)))
		var p=land(q,.085)
		var w=end+U*.085
		for sign_ in [-1,1]:
			var offset=side*sign_
			var one=land(q+offset*.35,.03)
			var two=land(end+offset*.35,.03)
			base.band(one,two,w,p,INK,Color("601f2d"))
			var lip=land((one+two)*.5+offset*.025,.064)
			base.stone(lip,Vector3(.281,.173+.13*sin(i*2.13),.225),Color("54333d") if i%2 else Color("754039"),5,.8*i)
			moving[0].band(p,w,land(end+offset*.195,.091),land(q+offset*.195,.091),PAPER,FIRE)
		var h=rng.randf_range(.73,1.96)
		var pivot=land((p+w)*.5,.09)
		for k in 2:
			var d=dir(1.45*i+k)
			var arm=side*(.13+k*.017)
			var jet=moving[1+(i%2)]
			var bend=pivot+d*.155+U*h*.5
			jet.band(pivot-arm,pivot+arm,bend+arm*.65,bend-arm*.65,GOLD,FIRE)
			jet.wash(bend+arm*.65,bend-arm*.65,pivot+U*h+d*.25,FIRE,FIRE,GOLD)
			moving[3].crystal(pivot+d*.18+U*h,pivot+d*.079+U*(h+.21),.052,GOLD,4)
		q=end

func _toadstool():
	for i in 14:
		var d=dir(i*2.399)
		var p=land(d*rng.randf_range(.66,1.76))
		var h=rng.randf_range(.13,.52)
		base.pole(p-U*.08,p+U*h,.083,.058,Color("6b437a"),5)
		base.egg(p+U*h,Vector3(.17,.137,.18),VIOLET if i%2 else Color("733483"),6)
		base.egg(p+U*(h+.11),Vector3(.092,.055,.092),LIME,5)
		if i%2: base.leaf(p,p+d*.43+U*.4,U.cross(d)*.164,U*.13,TEAL)
	for j in 8:
		var d=dir(j*.785)
		base.leaf(O,d*.85+U*(.37+.184*sin(3.*j)),U.cross(d)*.25,U*.14,Color("37626c"))
	var sack=moving[0]
	sack.pole(O,U*.53,.248,.37,Color("61405a"),7)
	sack.egg(U*.759,Vector3(.67,.717,.67),Color("983b97"),10)
	sack.hoop(U*1.38,X,Z,.27,.089,LIME,9)
	sack.disk(U*1.369,.183,.183,DARK,9)
	for i in 13:
		var d=dir(TAU*i/13.)
		var p=d*.635+U*(.859+.196*sin(i*1.47))
		sack.egg(p,Vector3.ONE*(.098 if i%2 else .071),LIME,5)
		if i%2:
			sack.leaf(d*.38+U*1.27,d*.54+U*1.55,U.cross(d)*.118,U*.094,PINK)
	for k in 2:
		var cloud=moving[1+k]
		for i in 15:
			var p=dir(2.399*i)*rng.randf_range(.52,2.25)+U*rng.randf_range(.16,1.29)
			var c=LIME if i%2 else Color("b486df")
			var size=rng.randf_range(.047,.155)
			cloud.stone(p,Vector3.ONE*size,c,5)
		cloud.spiral(O+U*.17,.55,2.29,1.08,.84,PI*k,.146,LIME if k else VIOLET)

func _ice():
	# A frozen, branching fin grows from the uphill margin of the lane.
	var slope=Vector3(-model.face.x,0.,-model.face.z)
	var rear=slope.normalized() if slope.length_squared()>.018 else Vector3.FORWARD
	var ledge=land(rear*1.9)
	var tip=U*ceiling
	var joint=tip+rear*1.42-U*.51
	if ledge.y<joint.y+.5:
		var shelf=U.cross(rear)
		base.crystal(ledge-U*.3,joint+U*.94,.568,Color("6389bd"),7)
		base.crystal(ledge-U*.32-shelf*.44,joint-shelf*.42,.407,BLUE,6)
		base.crystal(ledge-U*.3+shelf*.47,joint*.81+shelf*.612,.34,Color("6ab2ce"),6)
		for k in 6:
			var foot=land(rear*1.976+dir(2.4*k)*.74)
			var end=foot+U*(.675+1.37*sin(1.871*k)**2.)+dir(2.4*k)*.225
			base.crystal(foot-U*.23,end,.334,SKY if k%2 else Color("6393d4"),5)
			base.stone(foot,Vector3(.44,.281,.415),WHITE,6,.315*k)
		base.pole(joint-U*.56,tip,.481,.337,Color("81c3e1"),6)
		base.stone(joint+U*.112,Vector3(.782,.487,.774),Color("a2d4ec"),7)
		base.stone(joint+U*.477,Vector3(.677,.284,.751),WHITE,7)
	base.stone(tip,Vector3(1.12,.389,.885),Color("9dcef3"),8)
	base.stone(tip+U*.26,Vector3(1.01,.244,.85),WHITE,8)
	for i in 10:
		var d=dir(TAU*i/10.+.4)
		var p=d*.75
		base.crystal(tip+p,tip+p*1.07-U*rng.randf_range(.49,1.23),.152,SKY,5)
		var rock=land(d*1.357)
		base.crystal(rock-U*.092,rock+U*rng.randf_range(.163,.58)+d*.21,.15,SKY,4)
		moving[1].crystal(p*.59+U*.91,p*.81-U*.41,.071,WHITE,4)
	moving[0].crystal(O,-U*2.16,.467,Color("58d5f4"),7)
	moving[0].crystal(X*.37,-U*1.49+X*.48,.272,WHITE,5)
	moving[0].crystal(-Z*.24,-U*1.74-Z*.35,.284,BLUE,6)
	for i in 14:
		var d=dir(2.399*i)
		var p=land(d*rng.randf_range(.14,.85))
		moving[2].crystal(p-U*.16,p+U*rng.randf_range(.24,1.29)+d*.43,.148,SKY if i%3 else WHITE,5)

func _swarm():
	for i in 12:
		var d=dir(2.399*i)
		var p=land(d*rng.randf_range(.15,1.54))
		var bud=p+U*rng.randf_range(.32,.74)+d*.23
		base.pole(p-U*.079,bud,.048,.026,TEAL,5)
		base.leaf(p,bud-U*.19+X*.27,Z*.102,U*.084,LEAF)
		for j in 5:
			var s=dir(j*1.256)
			base.leaf(bud,bud+s*.24+U*.164,U.cross(s)*.091,U*.042,Color("bba7ff"))
		base.egg(bud+U*.056,Vector3(.093,.108,.092),GOLD,5)
	for k in 3:
		var swarm=moving[k]
		for i in 5:
			var d=dir(TAU*i/5.+k*.77)
			var across=d.cross(U)
			var pos=d*rng.randf_range(.82,2.64)+U*rng.randf_range(.32,1.72)
			var size=rng.randf_range(.75,1.29)
			swarm.pole(pos-d*.126*size,pos+d*.114*size,.051*size,.036*size,PAPER,5)
			for sign_ in [-1,1]:
				var side_=across*sign_*size
				var upper=pos+side_*.276+d*.146*size+U*.147
				var lower=pos+side_*.202-d*.17*size+U*.071
				swarm.leaf(pos,upper,d*.117*size,U*.074,PINK if k==1 else COLD)
				swarm.leaf(pos,lower,d*.079*size,U*.031,Color("ae87ff"))
				swarm.egg(pos.lerp(upper,.62)+U*.043,Vector3.ONE*.041,WHITE,4)
			swarm.spark(pos-d*.208,.07,PAPER)

func _wind():
	for j in [a,b]:
		for i in 6:
			var p=land(j+dir(2.399*i)*rng.randf_range(.17,.46))
			var size=rng.randf_range(.189,.54)
			base.stone(p+U*.083,Vector3(.33,size,.33),Color("706292"),5)
			base.leaf(p+U*.05,p+axis*.237+U*(size+.331),side*.121,axis*.081,Color("abceab"))
	var main=a
	var mast=main+U*1.85
	base.pole(main-U*.12,mast,.079,.052,COPPER,6)
	base.egg(mast,Vector3.ONE*.118,GOLD,6)
	base.pole(b,b+U*.9,.063,.041,COPPER,6)
	base.egg(b+U*.903,Vector3.ONE*.094,GOLD,5)
	for k in 7:
		var lo=X*.225*k
		var hi=X*.225*(k+1)
		for i in 8:
			var t=TAU*i/8.
			var u=TAU*(i+1)/8.
			var d=Vector3(0.,cos(t),sin(t))
			var e=Vector3(0.,cos(u),sin(u))
			var r=.29-k*.025
			var tint=CORAL if k%2==0 else PAPER
			moving[0].band(lo+d*r,lo+e*r,hi+e*(r-.025),hi+d*(r-.025),tint*(.78+d.y*.16),tint)
	for j in 3:
		var gust=moving[j+1]
		for i in 4:
			var height=.21+i*.452
			var offset=side*(sin(i+2.4*j)*.851)+U*height
			var prev=O
			for k in 9:
				var u=k/8.
				var p=axis*(u*1.71-.79)+offset+U*.11*sin(PI*(u*2.+i))
				if k>0: gust.band(prev,p,p+U*.069*sin(PI*u),prev+U*.07,COLD,WHITE)
				prev=p
			gust.blade(prev-axis*.13,prev+axis*.261,U*.136,WHITE)
		turns.append((j+.5)/3.)

func _tide():
	# A narrow sea spring, cut into the slope. Sample the two banks
	# separately so the water never turns into a floating rectangle.
	var facing=side if side.z>=0. else -side
	var shift=Z*.8+facing*.2
	shift.y=clampf(land(shift*.5).y-land(-shift*.5).y,-1.,1.)
	turns.append(shift)
	var foam=Color("58e6de")
	var edge=Color("80ede4")
	var depth=Color("155584")
	var inlet=Color("1db8c6")
	var prior=[]
	var crest=O
	var curl=O
	var toe=O
	var root_=O
	for j in 23:
		var u=j/22.
		var p=a.lerp(b,u)
		var wiggly=.082*sin(u*17.31)+.044*cos(u*33.)
		var taper=.32+.68*sqrt(maxf(.0,sin(PI*u)))
		var width=(.633+.118*sin(21.*u)+.078*cos(41.*u))*taper
		var lip=land(p+facing*wiggly,.096)
		var row=[]
		for k in range(-3,4):
			var w=k/3.
			row.append(land(lip+facing*w*width,.103-.034*absf(w)))
			if j and k>-3:
				var t=k+3
				var c=[edge,inlet,depth,depth,inlet,edge,Color("dcffff")]
				base.band(prior[t-1],row[t-1],row[t],prior[t],c[t-1],c[t])
		for k in [-1,1]:
			var end=row[0 if k<0 else 6]
			var tint=Color("587884") if (j+k)%4 else INK
			var mark=land(end+facing*k*.074,.028)
			var h=.11+.083*sin(10.*u+k*.76)**2.
			base.stone(mark,Vector3(.154,h,.184),tint,5,j*.6)
			if (j+k)%3==0:
				base.stone(end+U*.04,Vector3(.136,.067,.118),WHITE,4)
			if (j+k)%7==0 or (j in [0,22] and k==1):
				for l in 5:
					base.blade(mark+U*(h+.087),mark+dir(l*1.257)*.238+U*(h+.048),dir(l*1.257+1.57)*.066,CORAL)
			if (j+k)%4==1:
				var bend=land(lip+facing*.251*k,.138)
				base.blade(bend-axis*.22,bend+axis*.16,facing*.031,SKY)
		var w=lip+U*((1.+.204*sin(14.*u))*taper)+facing*.05
		var q=w+facing*.237-U*.102
		var front=lip+facing*.315-U*1.28
		var back=lip-facing*.519-U*1.28
		if j:
			moving[0].band(root_,back,w,crest,BLUE,foam)
			moving[0].band(toe,front,q,curl,Color("1086b4"),COLD)
			moving[0].band(crest,w,q,curl,WHITE,SKY)
		if j in [0,22]:moving[0].band(back,front,q,w,BLUE,foam)
		moving[0].stone(w+facing*.174,Vector3(.16,.098,.151),WHITE,5)
		moving[1].stone(q+facing*.251+U*rng.randf_range(.0,.62),Vector3(.068,.09,.071),WHITE,5)
		prior=row
		crest=w
		curl=q
		toe=front
		root_=back
	for p in [a,b]:
		base.pole(p-U*.161,p+U*.59,.118,.118,COPPER,6)
		base.pole(p+U*.47,p+U*.578,.134,.133,PAPER,6)
		moving[2].egg(p+U*.638,Vector3.ONE*.146,CORAL,6)
		# Coral-red gates turn green when the pressure is released.
		for d in [-1,1]:
			var q=land(p+facing*d*.66,.212)
			moving[2].pole(p+U*.327,q,.063,.054,GOLD,6)
			moving[2].pole(q-U*.23,q+U*.081,.073,.073,COPPER,5)

func _sands():
	for i in 26:
		var d=dir(TAU*i/26.)
		var p=land(d*radius*.87)
		var size=rng.randf_range(.16,.36)
		base.stone(p,Vector3(size*1.5,size*.64,size),Color("dc8e44") if i%3==1 else Color("eda956"),5)
		for j in 4:
			var e=dir(TAU*(i+1)/26.)
			var r0=j*radius*.24
			var r1=(j+1)*radius*.24
			var tone=[Color("95532d"),Color("ae6130"),Color("d38738"),Color("f5b953")][j]
			if j==0:
				base.wash(U*.062,land(e*r1,.066),land(d*r1,.066),tone*.64,tone,tone)
			else:
				base.band(land(d*r0,.062),land(e*r0,.062),land(e*r1,.066),land(d*r1,.066),tone*.82,tone)
	var pot=moving[0]
	pot.pole(-U*.32,U*.192,.203,.414,Color("a4442a"),8)
	pot.pole(U*.192,U*.4,.414,.247,Color("e08238"),8)
	pot.pole(U*.22,U*.28,.404,.359,COLD,8)
	pot.pole(U*.38,U*.6,.193,.25,COPPER,8)
	pot.hoop(U*.61,X,Z,.261,.06,GOLD,9)
	pot.disk(U*.612,.19,.19,DARK,9)
	for i in 4:
		var s=moving[1+i%2]
		s.spiral(U*(.11+i*.02),.18,2.17,.059,.67,i*PI*.5,.074,GOLD if i%2 else PAPER,18)
		for j in 7:
			var d=dir(j*2.39+i)
			s.stone(d*rng.randf_range(.43,2.)+U*rng.randf_range(.1,.34),Vector3(.079,.06,.064),COPPER if j%2 else GOLD,4)

func _brambles():
	for j in 21:
		var u=j/21.
		var p=land(a.lerp(b,u)+side*.18*cos(u*16.),.134)
		var q=land(a.lerp(b,u+1./21.)+side*.18*cos((u+1./21.)*16.),.134)
		var d=side*(1. if j%2==0 else -1.)
		base.pole(p,q,.078,.084,Color("457448"),5)
		base.leaf(p,p+d*.42+U*.29,axis*.14,U*.12,LEAF)
		base.crystal(p,p+U*.165-d*.065,.069,Color("db5985"),4)
		if j%4==1: base.egg(p+U*.21,Vector3(.167,.214,.168),VIOLET,5)
	for k in 4:
		var sign_=1 if k%2==0 else -1
		var d=side*sign_
		var pod=moving[k]
		var p=O
		offsets.append(land(a.lerp(b,(k+.52)/4.),.118))
		for i in 12:
			var t=i/12.*PI*1.36
			var q=U*(.89+.475*sin(t-.92))-d*.38*cos(t-.91)+axis*.142*cos(t*1.31)
			var r=.092-.0048*i
			pod.pole(p,q,r,r-.0048,TEAL if k%2==0 else Color("557040"),6)
			if i%2==0: pod.crystal(p,p+d*.14-U*.114,.066,Color("cd3a83"),4)
			if i==3 or i==7: pod.leaf(p,p+axis*.356+U*.173,d*.13,U*.07,LIME)
			p=q
		pod.crystal(p,p-U*.322-d*.13,.107,PINK,5)
		pod.egg(p+U*.026,Vector3.ONE*.108,GOLD,5)

func _geyser():
	for i in 12:
		var d=dir(TAU*i/12.)
		var p=land(d*.706)
		var h=rng.randf_range(.19,.49)
		base.stone(p,Vector3(.396,h,.36),Color("6e4851") if i%2 else Color("51364b"),6,.182*i)
		base.crystal(p+d*.37,p+d*.52+U*h,.138,Color("ff943c"),5)
		moving[0].pole(d*.58+U*.117,d*.29+U*.015,.064,.097,GOLD if i%2 else FIRE,5,false)
	base.disk(U*.018,.56,.56,INK,12)
	moving[0].disk(U*.081,.39,.39,FIRE,11)
	moving[0].hoop(U*.088,X,Z,.39,.095,GOLD,11)
	for i in 3:
		var cloud=moving[i+1]
		for j in 6:
			var d=dir(j*2.399+i)
			var p=d*(.17+.087*j)+U*(.213+j*.34)
			var r=.21+j*.037
			var tint=[GOLD,PAPER,WHITE,Color("fedeb7")][mini(j,3)]
			cloud.stone(p,Vector3(r,r*1.29,r),tint,6)
		cloud.spiral(O,.22,.71,2.16,1.15,i*2.09,.17,WHITE,15)

func _rod():
	var high=U*2.74
	var violet=Color("825dee")
	for i in 8:
		var d=dir(i*.7854)
		var p=land(.48*d)
		base.stone(p,Vector3(.277,.296,.324),INK,5)
		base.crystal(p+U*.158,p+U*.39+.11*d,.106,violet if i%2 else BLUE)
	base.pole(-U*.13,U*.56,.296,.207,COPPER,8)
	base.pole(U*.55,high,.142,.09,INK,8)
	for i in 5:
		var h=U*(.67+i*.147)
		base.pole(h,h+U*.084,.22,.18,COLD if i%2 else BLUE,8)
	base.pole(U*1.52,U*1.71,.152,.152,GOLD,8)
	for sign_ in [-1,1]:
		var arm=Vector3(.46*sign_,2.19,.04)
		base.pole(U*1.82,arm,.082,.069,COPPER,6)
		base.pole(arm,arm+U*.52,.073,.055,GOLD,6)
		base.egg(arm+U*.54,Vector3.ONE*.126,SKY,6)
	base.pole(high-U*.232,high,.195,.23,COPPER,8)
	base.egg(high,Vector3.ONE*.184,GOLD,8)
	moving[0].crystal(-U*.27,U*.35,.203,SKY,6)
	moving[0].hoop(O,X,U,.48,.056,PAPER,10)
	moving[0].hoop(O,Z,U,.48,.047,SKY,10)
	for i in 9:
		var d=dir(i*TAU/9.)
		var spoke=moving[1+i%2]
		var p=U*2.74
		for j in 5:
			var f=(j+1)/5.
			var end=land(d*radius*f,.12)
			var q=end.lerp(p,.35 if j<4 else .0)+U*(sin(f*PI)*.45)
			q+=U.cross(d)*rng.randf_range(-.184,.184)
			spoke.pole(p,q,.036,.042,SKY,4,false)
			spoke.pole(p+U*.021,q+U*.021,.019,.026,WHITE,4,false)
			p=q
		spoke.spark(p,.196,SKY)
	var p=U*2.997
	for i in 9:
		var q=U*(4.33+1.237*i)+X*rng.randf_range(-.54,.54)+Z*rng.randf_range(-.33,.33)
		moving[3].pole(p,q,.11,.068,Color("bb9cff"),5,false)
		moving[3].pole(p+Z*.078,q+Z*.078,.054,.069,WHITE,5,false)
		p=q

func after_solution():
	var m=M.new()
	match kind:
		0:
			for i in offsets.size():
				var p=offsets[i]+Basis(U,turns[i])*(Z*.371)+U*.432
				for u in [-1,1]:
					m.pole(p+X*.152*u,p+U*.139,.042,.034,COLD,5,false)
		1:
			for i in 12:
				var p=land(a.lerp(b,(i+.37)/12.),.091)
				m.stone(p,Vector3(.24,.153,.212),Color("42aabf") if i%3 else COLD,6)
		2:
			m.hoop(U*.434,X,Z,.346,.091,GOLD,10)
			m.hoop(U*.48,X,Z,.234,.072,PAPER,9)
			m.egg(U*.493+X*.19,Vector3.ONE*.08,CORAL,6)
		3:
			for i in 8:
				var p=land(dir(i*2.399)*1.174,.03)
				m.stone(p,Vector3(.129,.102,.147),COLD,5)
		4:
			var p=root+U*1.161
			m.pole(root+U*.7,p,.034,.033,GOLD,5)
			m.egg(p,Vector3(.262,.34,.26),GOLD,8)
			m.hoop(p,X,Z,.281,.057,PAPER,9)
			m.pole(p+U*.261,p+U*.443,.223,.023,COPPER,6)
			m.spark(p+U*.51,.138,WHITE)
		5:
			for j in 3: m.spiral(a.lerp(b,(j+.5)/3.),.49,.24,1.085,.731,1.22*j,.121,COLD)
		6:
			for p in [a,b]:
				m.egg(p+U*.681,Vector3.ONE*.161,COLD,6)
				m.hoop(p+U*.632,X,Z,.227,.042,PAPER,8)
		7:
			# Lay the planks towards the rope handle across the whole pit.
			var along=Vector3(root.x,0.,root.z).normalized()
			var across=U.cross(along)
			for j in range(-6,7):
				var p=along*(j*.36)
				var shift=along*.159
				var tone=Color("cd8748") if j%2 else Color("dc9b59")
				var prev=land(p-across*.89-shift,.145)
				var back=land(p-across*.89+shift,.145)
				for k in 5:
					var end=p+across*(.89*(.4*k-.6))
					var next=land(end-shift,.145)
					var far=land(end+shift,.145)
					m.band(prev,next,far,back,tone*.79,tone)
					m.band(prev-U*.124,next-U*.124,next,prev,tone*.39,tone*.68)
					prev=next
					back=far
				for t in [-.675,.675]:
					var spot=land(p+across*t,.137)
					m.pole(spot,spot+U*.066,.055,.045,INK,5)
		8:
			for p in offsets:
				m.hoop(p+U*.112,axis,side,.217,.061,GOLD,7)
				m.egg(p+U*.12,Vector3(.14,.12,.15),TEAL,5)
		9:
			for i in 3: m.spiral(U*.082,.292,.562,1.37,.754,2.094*i,.12,COLD)
		10:
			var prev=U*1.44
			for i in range(1,9):
				var u=i/8.
				var q=land(root*u,.076+1.35*pow(1.-u,6.))
				m.pole(prev,q,.031,.034,COLD if i%2 else GOLD,5,false)
				prev=q
			m.hoop(U*1.46,X,Z,.226,.076,COLD,8)
	return m
