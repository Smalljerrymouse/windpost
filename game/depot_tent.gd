extends RefCounted
## Pitched fly, inner liner, tied curtains and stitched wing seals.
## Authored in station coordinates. The station owns its rotation and light.
const X=Vector3.RIGHT
const U=Vector3.UP
const Z=Vector3.BACK
const BONE=Color("fff1c8")
const GOLD=Color("f6bd5d")
const BRASS=Color("b37636")
const HIDE=Color("874832")
const WOOD=Color("9d5a3b")
const INK=Color("282b40")
const DEEP=Color("422d34")
const ROPE=Color("ffde99")
const RED=Color("d33a2e")
# Fly, lining and woven blanket. Each station keeps its local postal livery.
const DYES=[
	["e66638","ffbb5b","206984"],["248782","eccc6f","973f34"],
	["697ace","efad68","1a706d"],["ed422b","ffad41","176984"],
	["9e3861","ffbd65","187680"],["df463c","ffe5af","314561"],
	["247f9d","ffebc1","2c526b"],["ae4640","ffd487","246b68"],
	["b73757","ffef9d","377a60"],["296277","cae6d3","923b39"],
	["59499e","a4f7ff","844059"]
]

static func build(m,tent:Vector3,zone:int,level:int):
	var tier=clampi(level,0,3)
	var dye=DYES[zone]
	var red=Color(dye[0])
	var trim=Color(dye[1])
	var wool=Color(dye[2])
	var salt=sin(tent.x*.751+tent.z*.643)
	var scuff=.68 if zone in [0,1,6,7,9] else .39
	_rugs(m,tent,wool,trim,tier)
	_ends(m,tent,red,trim,tier)
	for side in [-1.,1.]:
		_fly(m,tent,side,red,trim,tier,salt,scuff)
		_curtain(m,tent,side,red,trim,tier)
		_stays(m,tent,side,tier)
		if side>0 or tier>=1:_insignia(m,tent,side,tier)
		if zone==3:_powder(m,tent,side,tier,salt)
	if zone==3:_skis(m,tent,tier)
	elif zone==8:_shelves(m,tent,tier)

static func _patch(m,a:Vector3,b:Vector3,c:Vector3,d:Vector3,ca:Color,cb:Color,cc:Color,cd:Color):
	m.wash(a,b,c,ca,cb,cc)
	m.wash(c,d,a,cc,cd,ca)

static func _out(s:float)->Vector3:
	return Vector3(.845*s,.535,0)

# u runs up the taut side; w runs from the rear to the porch.
# The same surface places piping, upper snow and the edge of the inner lining.
static func _cloth(s:float,u:float,w:float)->Vector3:
	var arch=sin(PI*u)
	var hem=1.-w*w
	var ripple=sin(8.7*w+1.6*u+s)*.012+cos(17.5*w-2.9*u+s)*.009
	var pull=.018*cos(u*PI*2.+s*.1)*sin(6.3*w)
	return Vector3(s*(.94-.90*u-.055*arch*hem),.047+u*1.531-.092*hem*u,1.034*w-.02)+_out(s)*arch*(ripple+pull)

static func _fly(m,o:Vector3,s:float,red:Color,trim:Color,t:int,salt:float,scuff:float):
	var n=_out(s)
	var lit=1. if s>0 else .824
	var tint=red*lit
	var levels=[[0.,.123,.62,1.],[0.,.106,.185,.62,.92,1.],[0.,.102,.146,.31,.56,.79,.94,1.],[0.,.08,.11,.16,.28,.39,.55,.70,.84,.94,1.]][t]
	var count=[4,6,10,14][t]
	var last=[]
	for i in range(count+1):
		var w=-1.+i*2./count
		var row=[]
		for j in levels.size():
			var u:float=levels[j]
			var p=o+_cloth(s,u,w)
			var k=.852+.21*u-.175*absf(w)*absf(w)
			k+=sin(w*8.7+u*2.2)*.063+sin(w*16.9-u*3.)*.041
			var col=tint*k
			var worn=(.53+.47*sin(w*9.4+salt*1.33+s))*(1.-smoothstep(0.,.42,u))
			col=col.lerp(Color("c6956b")*lit,scuff*worn)
			row.append([p,col])
			if i>0 and j>0:
				var a=last[j-1][0]
				var b=row[j-1][0]
				var c=row[j][0]
				var d=last[j][0]
				if j==1:
					var skirt=INK.lerp(tint,.26)*(.89+.08*sin(w*9.+s))
					m.band(a,b,c,d,skirt*.59,skirt*1.26)
					m.band(a-n*.033,b-n*.033,b,a,INK*.61,skirt)
				else:_patch(m,a,b,c,d,last[j-1][1],row[j-1][1],col,last[j][1])
				if t>=1 and j==2:
					m.band(a+n*.006,b+n*.006,b.lerp(c,.22)+n*.006,a.lerp(d,.22)+n*.006,HIDE,trim*.92)
				if s>0 and j==levels.size()-1:
					m.band(d,c,c-X*s*.08,d-X*s*.08,HIDE*.75,tint)
			if j>0 and (i==0 or i==count):
				var a=row[j-1][0]
				var b=p
				var q=Z*signf(w)*.018
				m.band(a-n*.036,b-n*.036,b+n*.019,a+n*.019,DEEP,HIDE*lit)
				m.band(a+n*.017,b+n*.017,b+n*.018-q*3.7,a+n*.018-q*3.7,BONE*lit,trim*lit)
		last=row
	# Dim inside face, with the dark leather contact patch under the end frames.
	var a=o+_cloth(s,0,-1)-n*.040
	var b=o+_cloth(s,0,1)-n*.040
	var c=o+_cloth(s,1,1)-n*.023
	var d=o+_cloth(s,1,-1)-n*.023
	# Pull the lining taut between the long curves of the rainfly.
	# A flat inner triangle would peek through the bowed, loaded roof.
	var rear_lining=o+_cloth(s,.62,-1)-n*.196
	var r=o+_cloth(s,.62,1)-n*.196
	_patch(m,a,b,r,rear_lining,DEEP*.48,DEEP*.84,trim*.43,DEEP*.66)
	_patch(m,rear_lining,r,c,d,DEEP*.66,trim*.43,trim*.55,DEEP*.76)
	for end in [-1.,1.]:
		var w=.749*end
		var steps=2+t
		var p=o+_cloth(s,0,w)
		for j in steps:
			var u=(j+1.)/steps
			var q=o+_cloth(s,u,w)
			var z=Z*.048
			m.band(p-z+n*.022,q-z+n*.022,q+z+n*.022,p+z+n*.022,BONE*lit*.72,BONE*lit)
			m.band(p-z+n*.022,q-z+n*.022,q-z-n*.029,p-z-n*.029,trim*lit,DEEP)
			m.band(p+z+n*.022,q+z+n*.022,q+z-n*.029,p+z-n*.029,trim*lit,DEEP)
			if t==3:
				for k in 2:
					var delta=n*.027+Z*.026*end
					var l=p.lerp(q,.07+k*.5)+delta
					var h=p.lerp(q,.32+k*.5)+delta
					m.quad(l,h,h-Z*.012-n*.008,l-Z*.012-n*.008,BRASS*lit)
			p=q

static func _ends(m,o:Vector3,red:Color,trim:Color,t:int):
	var rear=o-Z*.975
	var peak=rear+U*1.55
	var left=rear-X*.92
	var right=rear+X*.92
	m.wash(left,right,peak,red*.37,red*.57,trim*.91)
	if t>=1:
		# Folded rain vent on the rear gable.
		var vent=rear-Z*.013+U*.96
		var crown=vent+U*.315
		var tip=vent-Z*.20
		m.tri(vent-X*.245,vent+X*.245,crown,DEEP)
		m.band(vent-X*.245,vent+X*.245,vent+X*.245+Z*.026,vent-X*.245+Z*.026,HIDE,DEEP)
		for side in [-1.,1.]:
			var rim=vent+X*.245*side
			m.wash(crown,rim,tip,red,red*.72,trim)
			m.band(tip,rim,rim-U*.036,tip-U*.036,trim,BRASS)
	var beam=o+U*1.579
	m.pole(beam-Z*1.163,beam+Z*1.19,.059,.063,WOOD,5+t)
	# Ridge sleeves tie the fly to the elevated ridge pole.
	for side in [-1.,1.]:
		var runner=beam+Z*.435*side
		m.band(runner-X*.055-U*.118,runner+X*.055-U*.118,runner+X*.055,runner-X*.055,HIDE,BRASS)
		m.pole(runner-Z*.053,runner+Z*.053,.068,.068,HIDE,5,false)
	for side in [-1.,1.]:
		var x=X*side
		var top=beam+x*.037
		var foot=o+x*.901-U*.043
		for end in [1.,-1.]:
			var at=Z*(end*1.024-.02)
			var q=top+at
			var p=foot+at
			m.pole(p,q,.044,.037,WOOD,4+t,false)
			if t>0:
				m.pole(p,p.lerp(q,.132),.051,.045,INK,5,false)
				m.pole(p.lerp(q,.123),p.lerp(q,.149),.053,.05,BRASS,5,false)
			if t>=2:
				m.pole(q.lerp(p,.02),q.lerp(p,.084),.048,.05,HIDE,6,false)
				m.pole(q.lerp(p,.073),q.lerp(p,.086),.052,.051,GOLD,6,false)
	# Roof seam moulded over a spruce ridge, with brass collars.
	for end in [-1.,1.]:
		var offset=Z*end
		var limit=1.19 if end>0 else 1.163
		if t>0:
			m.pole(beam+offset*(limit+.004),beam+offset*(limit-.099),.068,.069,BRASS,6)
			m.pole(beam+offset*(limit-.022),beam+offset*(limit+.005),.069,.067,GOLD,6)
		if t>=2:
			m.pole(beam+offset*(limit-.045),beam+offset*(limit-.019),.071,.072,GOLD,7,false)
		if t>=3:
			m.pole(beam+offset*(limit+.004),beam+offset*(limit+.017),.033,.025,HIDE,6)
	# Darkened inner threshold.
	var apex=o+U*1.49+Z*.976
	for s in [-1.,1.]:
		var foot=o+X*.865*s+Z*.976
		var fold=o+X*.544*s+Z*.976
		var lintel=apex-U*.312
		m.band(foot,fold,lintel,apex,DEEP*.72,trim*.86)

# Pleats converge at each tie, then open out again to sit on the threshold.
static func _flap(s:float,v:float,a:float)->Vector3:
	var outer=.901-.753*v
	var inner=.461-.176*v-.25*v*v+.104*sin(PI*v)+.055*sin(PI*v*2.)
	var tie=exp(-pow((v-.392)*6.,2.))
	var relief=.035+.042*sin(a*13.4+.46*v+s*.4)
	return Vector3(s*lerpf(inner,outer,a),.054+1.174*v,1.049+relief*(1.-tie*.8)+.023*sin(v*PI))

static func _curtain(m,o:Vector3,s:float,red:Color,trim:Color,t:int):
	var rows=[0.,.39,1.]
	if t>=1:rows=[0.,.16,.39,.72,1.]
	if t>=2:rows=[0.,.133,.34,.39,.47,.69,.84,1.]
	var n=[3,4,6,9][t]
	var prev=[]
	for i in rows.size():
		var row=[]
		var v:float=rows[i]
		for j in range(n+1):
			var a=j/float(n)
			var p=o+_flap(s,v,a)
			var color=trim.lerp(red,.13)*(.84+.18*cos(a*13.4+.46*v+s*.4)+.09*v)
			if j==0:color=BONE*.98
			row.append([p,color])
			if i>0 and j>0:
				_patch(m,prev[j-1][0],prev[j][0],p,row[j-1][0],prev[j-1][1],prev[j][1],color,row[j-1][1])
				if v==1.:
					var q=row[j-1][0]
					var tip=o+Vector3(.024*s,1.476,1.021)
					m.wash(q,p,tip,row[j-1][1],color,red)
			if i>0 and (j==0 or j==n):
				var q=prev[j][0]
				m.band(q,p,p-Z*.1,q-Z*.1,trim*.73,HIDE*.56)
			if j>0 and i==0:
				m.band(row[j-1][0],p,p-Z*.103,row[j-1][0]-Z*.103,HIDE,DEEP)
		prev=row
	var tie=o+_flap(s,.39,0.)+Z*.034
	var rope=o+_flap(s,.39,1.)+Z*.035
	m.band(tie-U*.049,rope-U*.043,rope+U*.042,tie+U*.043,HIDE*.77,BRASS)
	for end in [tie,rope]:
		m.band(end-U*.044,end+U*.042,end+U*.043-Z*.074,end-U*.043-Z*.074,BRASS,HIDE)
	if t>=1:
		var knot=tie.lerp(rope,.56)
		m.pole(knot-Z*.012,knot+Z*.022,.046,.039,GOLD,6)
		m.pole(knot+Z*.013,knot+Z*.028+X*.061*s-U*.164,.029,.012,HIDE,4,false)
	if t>=2:
		var a=o+Vector3(.026*s,1.397,1.105)
		var b=a-U*.119+X*.237*s
		m.pole(a-Z*.085,a,.023,.018,BRASS,4,false)
		m.pole(a,b,.018,.015,ROPE,5,false)
		m.stone(b,Vector3.ONE*.036,GOLD,4)

static func _stays(m,o:Vector3,s:float,t:int):
	for end in [-1.,1.]:
		var stake=o+Vector3(1.091*s,.09,end*.977)
		var root=o+Vector3(.431*s,.911,end*1.024-.02)
		var peg=stake+Vector3(.04*s,.086,.014*end)
		m.pole(stake-U*.13-X*.038*s,peg,.034,.046,WOOD,4)
		m.pole(root,stake,.013,.012,ROPE,3+t,false)
		if t>=1:
			m.pole(stake,peg,.049,.051,BRASS,5)
			m.pole(stake.lerp(root,.16),stake.lerp(root,.25),.026,.022,HIDE,4,true)
		if t>=2:
			m.pole(root,root+Z*end*.045,.045,.035,GOLD,6)
			m.pole(stake+Z*.019,stake.lerp(root,.21)-Z*.02,.011,.011,BONE,4,false)

# Layer a pressed leather frame, corner-folded envelope, hinged flap and wax stud
# over a shoulder of the fly. Keep the lettering clear from the porch stays.
static func _insignia(m,o:Vector3,s:float,t:int):
	var n=_out(s)
	var u=Vector3(-.535*s,.845,0)
	var x=Z*s
	var p=o+Vector3(.509*s,.725,-.041)+n*.012
	var rim=x*.348
	var up=u*.231
	var inset=[-rim-up,rim-up,rim+up,-rim+up]
	var front=p+n*.039
	p-=n*.082
	m.quad(p+inset[0],p+inset[1],p+inset[2],p+inset[3],DEEP)
	for i in 4:
		var a:Vector3=inset[i]
		var b:Vector3=inset[(i+1)%4]
		m.band(p+a,p+b,front+b,front+a,HIDE*.75,HIDE)
		m.band(front+a,front+b,front+b*.901+n*.008,front+a*.901+n*.008,BRASS,GOLD*.93)
	p=front+n*.008
	var tl=p-rim*.903+up*.903
	var tr=p+rim*.903+up*.903
	var bl=p-rim*.903-up*.903
	var br=p+rim*.903-up*.903
	var middle=p+n*.025
	m.wash(tl,bl,middle,BONE,BONE*.76,Color("c58e68"))
	m.wash(tr,br,middle,BONE,BONE*.78,Color("d6a46e"))
	m.wash(br,bl,middle+u*.08,BONE*.93,BONE*.88,BONE)
	var tip=middle-u*.103+n*.024
	m.wash(tl,tr,tip,RED*.8,RED*.89,RED)
	m.wash(tl+n*.005,tr+n*.005,tip+u*.054+n*.005,BONE,BONE*.96,BONE*.90)
	var center=tip+u*.026
	m.pole(center-n*.02,center+n*.024,.069,.065,RED,5+2*t)
	if t>0:
		m.pole(center+n*.023,center+n*.031,.052,.046,Color("a62929"),7)
		var gem=center+n*.038
		var feet=[gem-x*.031,gem+u*.038,gem+x*.031,gem-u*.038]
		for j in 4:
			m.wash(feet[j]-n*.008,feet[(j+1)%4]-n*.008,gem,BONE,BRASS,GOLD)
		for side in [-1.,1.]:
			for j in (3 if t>=2 else 2):
				var a=front+x*side*.345+u*(.093-.073*j)
				var b=a+x*side*(.164-.038*j)+u*(.081-.012*j)
				var c=b-u*.058-x*side*.042
				var d=a-u*.064
				m.band(a,b,c,d,BONE,GOLD*.96)
				m.band(c,d,d-n*.043,c-n*.033,BRASS,HIDE)
				m.tri(b,c,c-n*.033,BRASS)
				if t>=2:m.band(a,b,b-n*.028,a-n*.055,BONE,BRASS)
	if t>=3:
		for side in [-1.,1.]:
			for y in [-1.,1.]:
				var k=front+rim*.943*side+up*.936*y
				m.pole(k,k+n*.019,.016,.01,GOLD,5)

static func _rugs(m,o:Vector3,wool:Color,trim:Color,t:int):
	m.box(o+U*.018,Vector3(1.831,.063,2.024),DEEP*.74)
	var mat=o+U*.055+X*.016+Z*.172
	m.box(mat,Vector3(.798,.044,2.088),INK.lerp(wool,.47))
	var edge=mat+Z*.994+U*.026
	m.band(edge-X*.398,edge+X*.398,edge+X*.398-U*.009,edge-X*.398-U*.009,BONE,HIDE)
	m.band(edge-X*.398,edge+X*.398,edge+X*.398+Z*.045,edge-X*.398+Z*.045,trim*.86,BONE)
	var roll=o+Vector3(-.035,.176,.787)
	var span=X*.331
	var n=4+t*2
	var last=Z*.147
	for i in n:
		var a=(i+1.)*PI/n
		var p=Z*.147*cos(a)+U*.127*sin(a)
		var hue=wool*(.824+.251*sin(a)+.07*cos(a))
		m.band(roll+last-span,roll+last+span,roll+p+span,roll+p-span,hue*.92,hue*1.02)
		for s in [-1.,1.]:
			var q=roll+span*s
			m.wash(q,q+last,q+p,BRASS,trim*.92,trim)
			if t>0:
				var buckle=roll+X*.211*s
				m.band(buckle+last*1.04,buckle+last*1.04+X*.042,buckle+p*1.04+X*.042,buckle+p*1.04,HIDE,ROPE)
				if i==0:m.band(buckle+last*1.04,buckle+last*1.04+X*.042,buckle+last*.91+X*.042,buckle+last*.91,ROPE,HIDE)
		last=p
	m.box(roll-U*.048,Vector3(.656,.128,.288),wool*.89)
	if t>0:
		var quilt=mat+U*.025-Z*.406
		m.box(quilt,Vector3(.685,.108,1.228),wool*.88)
		m.box(quilt+U*.109-Z*.445,Vector3(.52,.121,.298),trim*.81)
		for k in range(-2,4):
			var c=quilt+Z*(.141*k)+U*.054
			m.band(c-X*.329-Z*.061,c+X*.329-Z*.061,c+X*.329+U*.024,c-X*.329+U*.024,wool*.81,wool*1.22)
			m.band(c-X*.329+Z*.066,c+X*.329+Z*.066,c+X*.329+U*.024,c-X*.329+U*.024,wool*.84,wool*1.08)
		if t>=2:
			for i in 10:
				var p=edge+Z*.043+X*(i*.078-.35)
				m.band(p-X*.022,p+X*.022,p+X*.014+Z*.065-U*.027,p-X*.014+Z*.065-U*.027,trim,BONE*.79)
			for s in [-1.,1.]:
				var buckle=roll+X*(.211*s+.021)+Z*.156+U*.027
				m.box(buckle,Vector3(.062,.047,.015),GOLD)
				m.box(buckle+Z*.009,Vector3(.031,.022,.008),HIDE)

# The leeward half of the fly catches more snow. The cornice thins down the slope.
static func _powder(m,o:Vector3,s:float,t:int,salt:float):
	var n=_out(s)
	var count=[5,7,10,14][t]
	var prev=[]
	var blue=Color("98bddb")
	var snow=Color("fffefa")
	for i in range(count+1):
		var w=lerpf(-.986,.967,i/float(count))
		var height=.756+.033*sin(4.7*w+salt)+.045*sin(9.*w+2.*s)-(.084 if s<0 else 0.)
		var thick=.055+.019*sin(5.*w-.5)
		var drift=o+_cloth(s,height,w)
		var rim=drift+n*.052-U*.032
		var shoulder=o+_cloth(s,lerpf(height,1.,.28),w)+n*thick*1.13
		var top=o+_cloth(s,1.,w)+U*(.094+thick+.077*(1.-w*w))
		var crest=top-X*s*.04
		var row=[drift-n*.032,rim,shoulder,top,crest]
		if i>0:
			m.band(prev[0],row[0],row[1],prev[1],blue*.83,blue*1.06)
			m.band(prev[1],row[1],row[2],prev[2],blue,snow)
			m.band(prev[2],row[2],row[3],prev[3],snow*.91,snow)
			m.quad(prev[3],row[3],row[4],prev[4],snow)
			if t>=2 and i%3==1:
				m.stone(rim+U*.031,Vector3(.058,.061,.127),snow,5)
		if i==0 or i==count:
			var core=o+_cloth(s,1.,w)-X*.04*s
			m.band(row[0],core,row[3],row[2],blue*.89,snow*.97)
			m.tri(row[0],row[1],row[2],blue)
			m.tri(core,row[3],row[4],snow*.95)
		prev=row

# Narrow curved runners against a lash-up rack. Front edges turn away from the fly.
static func _skis(m,o:Vector3,t:int):
	var cleat=o+Vector3(-1.048,1.017,.281)
	var leg=cleat-U*1.053
	m.pole(leg,cleat+U*.087,.044,.038,WOOD,5)
	m.pole(cleat-Z*.457,cleat+Z*.457,.045,.043,WOOD,4+t)
	for s in [-1.,1.]:
		var root=o+Vector3(-1.398,-.031,.29+s*.157)
		var tone=Color("eb532c") if s<0 else Color("217397")
		var p=root
		var w=Z*.085
		var n=Vector3(-.029,.008,0)
		for k in 6:
			var h=[.473,.907,1.247,2.075,2.247,2.38][k]
			var q=root+X*(.282*h-[0.,0.,0.,0.,.044,.156][k])+U*h+Z*s*.029*h
			var v=Z*[.077,.068,.073,.101,.095,.052][k]
			var pigment=BONE if k==3 else tone
			m.band(p-w+n,p+w+n,q+v+n,q-v+n,pigment*.81,pigment)
			m.band(p-w-n,p+w-n,q+v-n,q-v-n,pigment*.76,pigment*.92)
			for edge in [-1.,1.]:
				m.band(p+w*edge-n,p+w*edge+n,q+v*edge+n,q+v*edge-n,DEEP,HIDE)
			if k==5:m.quad(q-v-n,q+v-n,q+v+n,q-v+n,BONE)
			if k==3:
				for edge in [-1.,1.]:
					var d=n*1.16*edge
					m.wash(p-w+n*edge,p+w+n*edge,p.lerp(q,.772)+d,tone,tone,tone*1.19)
					m.wash(q-v+n*edge,q+v+n*edge,q.lerp(p,.318)+d,tone,tone,tone*1.17)
			p=q
			w=v
		if t>=1:
			for h in [.735,1.098]:
				var at=root+Vector3(.282*h,h,.029*s*h)
				m.box(at+n*1.65,Vector3(.062,.113,.163),INK)
				m.box(at+n*2.64+U*.009,Vector3(.025,.056,.131),BRASS)
				if t>=2:
					m.pole(at+Z*.072+n*2.67,at-Z*.072+n*2.67,.017,.017,GOLD,5)
	if t>=1:
		m.stone(leg+U*.056,Vector3(.307,.15,.393),Color("deefff"),6)

static func _shelves(m,o:Vector3,t:int):
	for i in [2,3,4,5][t]:
		var at=o+Vector3(-1.156-.131*sin(2.01*i),-.054,-.676+.323*i)
		var h=.381+.139*sin(2.53*i)
		var size=.117+.172*h
		var neck=at+U*h-X*.071
		var cap=neck+U*.149
		var n=5+t
		var orange=Color("ec673b") if i%2 else Color("ed9b35")
		m.pole(at,neck+U*.032,size*.283,size*.204,Color("aff5c1"),n,false)
		var a=X*size
		for k in n:
			var angle=TAU*(k+1.)/n
			var b=Vector3(cos(angle)*size,.012*sin(3.*angle),sin(angle)*size)
			var q=neck+a
			var p=neck+b
			var r=q+U*.05-a*.207
			var s=p+U*.05-b*.207
			m.wash(neck,p,q,Color("64a896"),BONE,trim_color(i+k))
			m.band(q,p,s,r,Color("ffedb6"),orange)
			m.wash(r,s,cap,orange,orange*.89,Color("ffbf58"))
			if t>=2 and k%2==1:
				m.tri(r.lerp(cap,.271),s.lerp(cap,.442),r.lerp(cap,.71)+U*.012,BONE)
			a=b

static func trim_color(i:int)->Color:
	return Color("ffc65f") if i%2 else Color("ffefbc")
