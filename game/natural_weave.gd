extends RefCounted
## One contour-fitting mesh per living patch. All surface points refer to
## the same ray-hit triangles used by feet, parcels and the climb solver.
const Batch=preload("res://alpine_mesh.gd")
const Sites=preload("res://natural_sites.gd")
const UP=Vector3.UP
const H=Vector3(1.,0.,1.)
const GOLD_ANGLE=2.39996323
var m
var g=RandomNumberGenerator.new()
var r
var s
var zone:int
var pivot=Vector3.ZERO
var height=0.
var mode=0

func weave(route,patch):
	r=route
	s=patch
	m=Batch.new()
	g.seed=s.seed+392487
	zone=r.zone
	mode=s.seed%3
	pivot=Vector3.ZERO
	height=0.
	match zone:
		0:_saltern()
		1:_amber()
		2:_mantle()
		3:_porcelain()
		4:_lanterns()
		5:_plumes()
		6:_pipes()
		7:_roses()
		8:_puffballs()
		9:_glaze()
		10:_conductor()
	var result={"mesh":m,"pivot":pivot,"height":height}
	r=null
	s=null
	m=null
	return result

func roll(a:float,b:float)->float:
	return g.randf_range(a,b)

func d(a:float)->Vector3:
	return Vector3(cos(a),0.,sin(a))

func seat(p:Vector3)->Vector3:
	return Sites.at(r,s,s.p+p)-s.p

func ground(a:float,dist:float)->Vector3:
	return seat(d(a)*s.radius*dist)

func mark(first:int,group:int):
	# Use a spare vertex channel for botanical groups instead of making
	# a material & a scene node per petal, snow fissure or droplet.
	for i in range(first,m.colors.size()):
		var c=m.colors[i]
		c.a=group*.0625
		m.colors[i]=c

func dye(hex:String)->Color:
	return Color(hex)

func grain(p:Vector3,size:float,col:Color,lift=.84):
	m.stone(p,Vector3(size,size*lift,size*roll(.68,1.12)),col,5,roll(-PI,PI),.67)

func lip(a:float)->Vector3:
	var f=fposmod(a,TAU)*s.edge.size()/TAU
	var i=floori(f)
	var w:Vector3=s.edge[i].lerp(s.edge[(i+1)%s.edge.size()],f-i)
	return w-s.p

func lamina(mid:Color,rim:Color,spread=.96,crest=.014,raise=.0):
	var start=m.colors.size()
	# Do not use a horizontal circular decal on cliffs. A triangle fan
	# is re-sampled in three contours including every corner of the lip.
	var n=24
	var x=[[],[],[]]
	var col=[[],[],[]]
	var phase=floorf(s.heading*4.)*.23
	for i in n:
		var a=TAU*i/n
		var radial=lip(a)*spread*roll(.88,1.01)
		var warmth=roll(.0,.16)
		for j in 3:
			var f=[.42,.83,1.][j]
			var h=raise*(1.-f*f)+crest*(1.+.16*sin(5.*a+phase))
			var p=seat(radial*f)
			x[j].append(p+UP*h)
			col[j].append(mid.lerp(rim,clampf([.12,.60,.97][j]+roll(-.1,.09),0.,1.)).darkened(warmth))
	for i in n:
		var nx=(i+1)%n
		m.wash(UP*(raise+crest),x[0][i],x[0][nx],mid,col[0][i],col[0][nx])
		for j in 2:
			var a=x[j][i]
			var b=x[j][nx]
			var c=x[j+1][nx]
			var e=x[j+1][i]
			m.wash(a,b,c,col[j][i],col[j][nx],col[j+1][nx])
			m.wash(c,e,a,col[j+1][nx],col[j+1][i],col[j][i])
		m.band(x[2][i]-UP*.091,x[2][nx]-UP*.091,x[2][nx],x[2][i],rim.darkened(.45),rim.darkened(.14))
	mark(start,6)

func veins(hub:Vector3,a:float,dist:float,wide:float,c:Color,light:Color,lift:float,steps:int,branch=false):
	var old=hub
	for i in steps:
		var t=(i+1.)/steps
		var side=d(a+PI*.5)
		var p=seat(hub+d(a)*dist*t+side*roll(-.091,.091)*dist)+UP*lift
		var dir_=(p-old)*H
		side=dir_.cross(UP).normalized()
		var l=wide*(1.-t*.81)
		var far=c.lerp(light,t*t)
		m.band(old-side*l,old+side*l,p+side*l*.64,p-side*l*.64,c,far)
		m.band(old+side*l,old+side*l*1.34,p+side*l*.84,p+side*l*.62,light,far)
		if branch and i==1:
			veins(p,a+roll(.58,1.42),dist*.33,wide*.53,c,light,lift,3,false)
		old=p

func jewel(p:Vector3,v:Vector3,rad:float,root:Color,edge:Color,n=5,blunt=.65):
	var side=v.cross(Vector3.FORWARD).normalized()
	if side.length_squared()<.5:side=Vector3.RIGHT
	var perp=v.normalized().cross(side)
	var tip=p+v
	var ring=p+v*blunt
	var r1=roll(.69,.96)
	var phase=roll(-PI,PI)
	for i in n:
		var a=i*TAU/n+phase
		var b=a+TAU/n
		var u=(side*cos(a)+perp*sin(a))*rad
		var w=(side*cos(b)+perp*sin(b))*rad
		var q=ring+u*r1
		var z=ring+w*r1
		var f=cos(a+phase*.46)*.12+.13
		var cap=edge.lightened(f*.38)
		m.band(p+u,p+w,z,q,root.darkened(.23),edge.darkened(f))
		m.wash(q,z,tip,cap,edge.darkened(f*.7),edge.lightened(.18))

func plume(p:Vector3,angle:float,span:float,rise:float,bow:float,width:float,start:Color,tip:Color,segments=4,fold=.28):
	var v=d(angle)
	var side=d(angle+PI*.5)
	var last=p
	var left=p-side*width*.09
	var right=p+side*width*.09
	var color=start
	for i in segments:
		var t=(i+1.)/segments
		var w=pow(maxf(.001,sin(t*PI)),.69)*width
		var center=p+v*(span*t)+UP*(rise*t+bow*sin(t*PI))
		var a=center-side*w+UP*fold*w
		var b=center+side*w+UP*fold*w
		var dest=start.lerp(tip,t)
		m.band(last,left,a,center,color,dest)
		m.band(right,last,center,b,color.darkened(.19),dest.darkened(.12))
		last=center
		left=a
		right=b
		color=dest

func spangle(center:Vector3,amount:int,w:float,low:float,high:float,color:Color,group=3):
	var start=m.colors.size()
	for i in amount:
		var p=center+d(i*GOLD_ANGLE)*w*sqrt(g.randf())+UP*roll(low,high)
		var size=roll(.011,.037)
		var dir_=d(i*1.77)*size*.64
		var cross=UP*size*roll(1.34,2.27)
		m.tri(p+dir_,p-dir_,p+cross,color)
		m.tri(p+dir_,p-dir_,p-cross,color.darkened(.13))
		m.tri(p+dir_.cross(UP),p-dir_.cross(UP),p+cross,color.lightened(.25))
	mark(start,group)

func _saltern():
	# Broken pink shell beds surrounded by glasswort and pearly salt fans.
	var jade=dye("377f74")
	var sand=dye("d7ad8b") if s.tide else dye("b89870")
	lamina(dye("97af9d").lerp(sand,.45),dye("e1d5b5"),1.05,.01)
	var base=s.heading
	for i in 16:
		var a=i*GOLD_ANGLE+base
		var q=ground(a,roll(.43,.91))
		var size=roll(.04,.108)
		if i%3!=1:
			grain(q,size,dye("74978c").lerp(sand,g.randf()),.39)
			continue
		for j in 5:
			var angle=a+j*1.27
			plume(q,angle,size*roll(.75,1.6),size*roll(.35,1.1),size*.37,size*.42,jade,dye("9ed463"),3)
	var emit=m.colors.size()
	for i in 3+mode:
		var a=base+i*GOLD_ANGLE
		var q=ground(a,roll(.32,.76))+UP*.018
		var w=roll(.127,.212)*(1.4 if i==0 else 1.)
		var coral=dye("ff986b").lerp(dye("f8c6a1"),g.randf())
		for k in 8:
			var dir_=a+TAU*k/8.
			plume(q,dir_,w,w*roll(.5,.98),-w*.17,w*.28,coral,dye("fffadd"),4,.42)
			if k%2==0:
				var f=d(dir_)*w*.34
				jewel(q+f,(f+UP*w*.8),w*.2,dye("88bcc0"),dye("fff9e6"))
		grain(q+UP*w*.48,w*.48,dye("fff4dc"),1.1)
	for i in 20:
		var q=ground(i*GOLD_ANGLE,roll(.18,.92))
		var h=roll(.032,.123)
		jewel(q-UP*.009,UP*h+d(i)*h*.31,h*.32,dye("95c6c1"),dye("f6fff7"),4)
	mark(emit,1)
	spangle(Vector3.ZERO,12,s.radius*.66,.12,.35,dye("ffefb2"))

func _amber():
	lamina(dye("ed9b33"),dye("ab6f3f"),.98,.02,.026)
	var a=s.heading
	for i in 14:
		var angle=a+i*GOLD_ANGLE
		var q=ground(angle,roll(.44,.91))
		var size=roll(.049,.153)
		grain(q,size,dye("8f4625").lerp(dye("e17a26"),g.randf()),.66)
		if i%2==1:continue
		for j in 3:
			var off=d(angle+j*.83)
			plume(q,angle+j*.83,size*1.37,size*roll(1.4,2.7),size*.6,size*.35,dye("7e3027"),dye("ffbd47"))
	var start=m.colors.size()
	for i in 6:
		var th=i*TAU/6.+a
		var dist=roll(.48,.82)
		veins(UP*.058,th,s.radius*dist,.027,dye("fc8221"),dye("ffdd8c"),.044,6)
	for cluster in 3:
		var th=cluster*2.2+a
		var center=ground(th,roll(.42,.74))
		var w=roll(.08,.136)
		for i in 7:
			var q=seat(center+d(th+i*TAU/6.)*w*(0. if i==6 else 1.63))
			var h=roll(.085,.23)+(.11 if i==6 else .0)
			var v=UP*h+d(th)*h*.38
			jewel(q-UP*.014,v,w*.93,dye("a84c18"),dye("ffd779"),6,.89)
			if i%2==1:grain(q+v,w*.33,dye("fff4c0"),.49)
	mark(start,1)
	spangle(Vector3.ZERO,9,s.radius*.61,.17,.73,dye("ffdd70"))

func _mantle():
	var green=dye("246258")
	var rim=dye("7acc89")
	var phase=s.heading
	for i in 6:
		var p=ground(phase+i*GOLD_ANGLE,roll(.57,.89))
		for k in 3:
			var a=i*GOLD_ANGLE+k*2.1+phase
			plume(p,a,roll(.17,.32),roll(.04,.28),.089,.09,green,rim)
		if i%2==0:grain(p+UP*.1,.041,dye("ed917a"),1.75)
	var axis=d(phase)
	var root=ground(phase,.78)
	var l=root+axis*.07+UP*1.26
	var h=maxf(2.02,root.y+1.98)
	h=minf(h,r.roof(s.p)-s.p.y-.53)
	pivot=axis*s.radius*.29+UP*h
	m.pole(root-UP*.03,l,.079,.044,green,7)
	m.pole(l,pivot,.044,.031,rim.darkened(.21),7)
	for i in 5:
		var q=root.lerp(l,.21+i*.12)
		plume(q,phase+(-.87 if i%2==0 else .87),.32,.39,.12,.093,green,dye("77b26c"))
	for i in 7:
		var v=d(i*.9+phase)
		var q=pivot-UP*.08+v*.08
		m.pole(pivot,q,.026,.013,dye("bf7346"),5)
		grain(q,.055,dye("ffb953"),1.44)
	# Fold around the central joint. All ribs and ochre drop tips move
	# with the same pivot; the shelter is granted only after opening.
	var begin=m.colors.size()
	var span=s.radius*1.11
	var n=18
	var tips=[]
	for i in n:
		var a=i*TAU/n+phase
		var w=span*(.75 if i%2==0 else 1.)*roll(.93,1.07)
		var q=pivot+d(a)*w+UP*(.18+sin(a*3.)*.09+w*.086)
		tips.append(q)
	for i in n:
		var a=tips[i]
		var b=tips[(i+1)%n]
		var rib=pivot.lerp(a,.57)+UP*.13
		var at=pivot.lerp(b,.57)+UP*.13
		var f=green.lightened(roll(.0,.15))
		m.wash(pivot,rib,at,green.darkened(.21),f,f.lightened(.08))
		m.band(rib,at,b,a,f,rim.lerp(dye("a0db62"),g.randf()))
		m.pole(pivot,rib,.021,.013,dye("b5d967"),4,false)
		m.pole(rib,a,.013,.006,dye("d5ee8f"),4,false)
		if i%2==1:grain(a-UP*.029,.037,dye("afedee"),1.43)
	mark(begin,2)
	spangle(pivot,12,span*.84,-.58,-.16,dye("aee4dd"))

func _porcelain():
	lamina(dye("b9e6f2"),dye("e9fafc"),.99,.026,.009)
	for i in 18:
		var a=i*GOLD_ANGLE+s.heading
		var q=ground(a,roll(.71,.89))
		var col=dye("98c9dc").lerp(dye("eefaff"),g.randf())
		grain(q,roll(.042,.14),col,roll(.39,.82))
	var original=m.colors.size()
	var core=UP*.049
	for i in 8:
		var a=s.heading+i*TAU/8.+roll(-.24,.24)
		var p=d(a)*roll(.015,.105)
		veins(seat(p)+core*.95,a,s.radius*roll(.58,.84),roll(.021,.039),dye("215982"),dye("4794b4"),.045,6,true)
		if i<3:
			mark(original,1)
		else:
			mark(original,2)
		original=m.colors.size()
	for i in 8:
		var a=i*GOLD_ANGLE+s.heading
		var q=ground(a,roll(.23,.7))
		jewel(q,UP*roll(.083,.21)+d(a)*.09,.083,dye("2a6288"),dye("dcf6ff"),4)
	mark(original,4)
	spangle(Vector3.ZERO,23,s.radius*.86,.21,.66,dye("ecfcff"))

func _lanterns():
	var root=dye("235665")
	var tip=dye("6cc7bb")
	var bud=dye("7462a3")
	var halo=dye("ffe4ac")
	# Seed pods stay together under a bowing stem; moonlight runs down
	# the ribs of each bell on a chime, followed by the nearby sister.
	for i in 5:
		var a=s.heading+i*GOLD_ANGLE
		var p=ground(a,roll(.45,.78))
		var q=p+UP*roll(.32,.73)+d(a)*.11
		var u=q+UP*.19-d(a)*.15
		m.pole(p-UP*.02,q,.024,.012,root,5)
		m.pole(q,u,.012,.011,tip,5)
		for j in 6:
			var f=a+j*GOLD_ANGLE
			plume(p,f,roll(.11,.25),roll(.1,.33),.11,roll(.037,.068),root,tip,3)
		var start=m.colors.size()
		for j in 6:
			var f=a+j*TAU/6.
			plume(u,f,roll(.112,.143),-.14,-.047,.066,bud,halo,4,.41)
		grain(u-UP*.091,.075,dye("f6ba65"),1.19)
		var heart=u-UP*.116
		for j in 3:
			var v=d(a+j*2.09)
			var q1=heart+v*.045-UP*roll(.064,.12)
			m.pole(heart,q1,.006,.005,halo,4,false)
			grain(q1,.021,halo)
		mark(start,1)
	spangle(Vector3.ZERO,25,s.radius,.25,1.3,halo)

func _plumes():
	# Split awns, a warm seed and a long taper. The whole tuft leans
	# downwind just before its updraft reaches the jumping threshold.
	var phase=s.heading
	var shaft=dye("ad7357")
	var leaf=dye("bd9d5d")
	for k in 4:
		var a=phase+GOLD_ANGLE*k
		var p=ground(a,roll(.62,.81))
		var start=m.colors.size()
		for j in 6:
			plume(p,a+j,roll(.12,.31),roll(.15,.37),.06,.031,shaft,dye("f4bc61"),4)
		for i in 4:
			var f=a+i*1.49
			var h=roll(.35,.97)
			var mid=p+d(f)*h*.153+UP*(h*.61)
			var r0=mid+d(f)*h*.221+UP*h*.39
			m.pole(p-UP*.04,mid,.019,.0093,shaft,4,false)
			m.pole(mid,r0,.0093,.0062,leaf,4,false)
			var out=d(f)*.127+UP*roll(.14,.27)
			m.pole(r0,r0+out,.021,.008,dye("fec07c"),5)
			for j in 5:
				var q=r0+out*j*.19
				var w=f+(.92 if j%2==0 else -.92)
				var off=d(w)*.076+UP*.122
				m.wash(q,q+d(w)*.03-UP*.01,q+off,dye("e3a965"),dye("ebbd71"),dye("fff6cd"))
				m.tri(q,q+off+d(w)*.04,q+UP*.043,dye("fff5c9"))
		mark(start,2)
	spangle(Vector3.ZERO,17,s.radius,.16,1.1,dye("ffecac"))

func _pipes():
	var outer=dye("355968")
	var collar=dye("92887a")
	var pool=dye("428498")
	lamina(pool,outer,1.05,.019)
	for k in 4:
		var a=s.heading+GOLD_ANGLE*k
		var q=ground(a,roll(.47,.81))
		for j in 3:
			var off=d(a+j*1.11)
			var p=seat(q+off*(0. if j==0 else .19))
			var w=roll(.074,.116)*(1.21 if j==0 else .91)
			var z=p+off*w*.61+UP*w*roll(1.17,2.37)
			var start=m.colors.size()
			for x in 7:
				var v=d(x*TAU/7.)*w
				var u=d((x+1)*TAU/7.)*w
				var y=roll(1.12,1.39)
				m.band(p+v*y-UP*w,p+u*y-UP*w,z+u,z+v,outer.darkened(roll(.1,.38)),collar)
				m.band(z+v,z+u,z+u*.63,z+v*.63,dye("bdbaa9"),outer)
				m.tri(z+v*.63,z+u*.63,z-UP*w*.75,outer.darkened(.39))
			mark(start,1)
			spangle(z,6,.065,.008,.18,dye("d4f8ff"))
			var bubbles=m.colors.size()
			for b in 3:
				grain(z+d(b*GOLD_ANGLE)*w*.34,roll(.016,.039),dye("a0d9d5"),.83)
			mark(bubbles,1)
	for i in 8:
		var p=ground(s.heading+i*GOLD_ANGLE,roll(.54,.83))
		plume(p,i,.19,.16,.09,.044,dye("377c63"),dye("97bd68"),3)

func _roses():
	# Gypsum roses live under hot overhangs. A second, turquoise bed is
	# visible in the cool fracture; daylight never changes the hit shape.
	lamina(dye("8b785f"),dye("c38b57"),1.01,.012)
	var start=m.colors.size()
	for i in 6:
		var a=s.heading+i*GOLD_ANGLE
		veins(UP*.037,a,s.radius*roll(.46,.75),.039,dye("74c1b8"),dye("e5dcc2"),.032,4)
	mark(start,1)
	for i in 6:
		var a=s.heading+i*GOLD_ANGLE
		var p=ground(a,roll(.48,.82))
		var size=roll(.07,.19)
		var col=dye("d88960").lerp(dye("ccad84"),g.randf())
		for j in 9:
			var f=j*GOLD_ANGLE+a
			var face=d(f)
			var side=face.cross(UP)
			var w=roll(.85,1.2)*size
			var q=p+face*w*roll(.68,1.2)+UP*w*roll(.5,1.73)
			var l=q+side*w*.38-UP*w*.19
			var h=q-side*w*.38-UP*w*.19
			var top=q+UP*size*.19
			m.wash(p,l,h,col.darkened(.22),col,col.lightened(.1))
			m.wash(l,top,h,col.lightened(.11),dye("fff3c7"),col.lightened(.2))
			m.wash(p,top,h,col.darkened(.17),col.lightened(.24),col)
		start=m.colors.size()
		jewel(p,UP*size*1.47,size*.48,dye("69746d"),dye("d5ffeb"))
		mark(start,1)
	spangle(Vector3.ZERO,11,s.radius*.61,.07,.34,dye("b3eedc"))

func _puffballs():
	var cap=dye("b43640").lerp(dye("de6436"),g.randf())
	var white=dye("ffdf9c")
	var root=dye("6f4341")
	if s.tor<0 or r.tors.tags[s.tor]!="cap":lamina(dye("766352"),dye("969555"),1.,.021)
	for j in 7:
		var start=m.colors.size()
		var a=s.heading+j*GOLD_ANGLE
		var w=s.radius*(.35 if j==0 else roll(.12,.27))
		var q=Vector3.ZERO if j==0 else ground(a,roll(.49,.75))
		var h=minf(.195,w*.61)
		var p=q+UP*h
		m.pole(q-UP*.04,p,w*.42,w*.51,white.darkened(.22),7)
		var c=cap.lightened(roll(.01,.21))
		var n=20 if j==0 else 12
		mark(start,2)
		for i in n:
			start=m.colors.size()
			var v=d(i*TAU/n)*w
			var u=d((i+1)*TAU/n)*w
			var rim=p+v-UP*h*.23
			var b=p+u-UP*h*.23
			var gill=root.lerp(white,.54 if i%2==0 else .82)
			var lip=p+v*.995+UP*h*.036
			var far_lip=p+u*.995+UP*h*.036
			var fold=p+(u+v)*.51-UP*h*.11
			var pale=white.lerp(c,.12)
			m.wash(q,rim,b,root,gill,gill)
			m.wash(rim,b,fold,gill,gill,pale)
			m.wash(rim,fold,lip,gill,pale,white)
			m.wash(fold,b,far_lip,pale,gill,white)
			m.wash(fold,far_lip,lip,white,white,pale)
			mark(start,5)
			start=m.colors.size()
			var edge_color=c.lerp(white,.26)
			m.band(lip,far_lip,p+u*.73+UP*h*.44,p+v*.73+UP*h*.44,c.darkened(.21),c)
			m.wash(p+v*.73+UP*h*.44,p+u*.73+UP*h*.44,p+UP*h*.62,c,c,edge_color)
			mark(start,2)
			if (i+j*3)%3==0 or (j==0 and i%4==2):
				# Star freckles sit on the triangle, including at the far lip.
				var f=.41+.18*sin(i*1.73+j)
				var r0=p+(v+u)*.5*f+UP*(h*(.62-.18*f/.73)+.003)
				var e=(u-v).normalized()*(.026+.03*f)*w
				var t=(v+u)*.039-UP*.017*h
				var peak=r0+UP*h*.034
				start=m.colors.size()
				m.wash(r0-e,r0-t,peak,pale,white,white)
				m.wash(r0-t,r0+e,peak,white,pale,white)
				m.wash(r0+e,r0+t,peak,pale,white,white)
				m.wash(r0+t,r0-e,peak,white,pale,white)
				mark(start,5)
	spangle(Vector3.ZERO,25,s.radius,.23,.64,dye("ffeb98"))

func _glaze():
	var obsidian=dye("302433")
	var stone=dye("63414c")
	lamina(obsidian,stone,.93,.029,.012)
	var start=m.colors.size()
	for i in 7:
		var a=s.heading+i*TAU/7.+roll(-.28,.28)
		veins(UP*.064,a,roll(.56,.84)*s.radius,.062,dye("ffa941"),dye("d94026"),.063,6,true)
	mark(start,1)
	for i in 16:
		var a=s.heading+i*GOLD_ANGLE
		var p=ground(a,roll(.56,.82))
		var w=roll(.058,.181)
		var v=UP*w*roll(.69,1.41)+d(a)*w*.61
		jewel(p-UP*.04,v,w,obsidian,stone,5,.77)
		if i%3==0:
			start=m.colors.size()
			jewel(p+v*.44,v*.83,w*.42,dye("5e3c39"),dye("ffc26d"),5,.87)
			mark(start,1)
	spangle(Vector3.ZERO,19,s.radius*.81,.21,.89,dye("ffca80"))

func _conductor():
	var cobalt=dye("203c63")
	var sky=dye("8ce4ed")
	for i in 6:
		var a=s.heading+i*GOLD_ANGLE
		veins(UP*.024,a,s.radius*roll(.56,.77),.038,cobalt,dye("6b95af"),.015,4,true)
	var root=dye("67405d")
	for j in 4:
		var a=s.heading+j*GOLD_ANGLE
		var p=ground(a,roll(.62,.81))
		for i in 4:
			var q=seat(p+d(a+i*1.37)*roll(.05,.15))
			jewel(q-UP*.03,d(a+i)*.096+UP*roll(.15,.36),roll(.051,.117),root,dye("ada6c4"))
		var corner=p+UP*roll(.36,.63)+d(a)*.12
		var head=corner+UP*roll(.31,.73)-d(a)*.19
		m.pole(p,corner,.087,.051,cobalt,6)
		m.pole(corner,head,.057,.022,cobalt.lightened(.18),5)
		var start=m.colors.size()
		jewel(head-UP*.061,UP*.27,.069,dye("e5b09e"),sky)
		for i in 3:
			var t=a+i*GOLD_ANGLE
			var u=p.lerp(corner,.7+i*.12)
			var w=u+d(t)*roll(.16,.26)+UP*roll(.16,.41)
			var top=w+UP*.11-d(t)*.019
			m.pole(u,w,.037,.016,cobalt.lightened(.19),5)
			jewel(w-UP*.035,top-w+UP*.064,.036,root,sky)
		mark(start,1)
		start=m.colors.size()
		var q=head+UP*.21
		for i in 5:
			var u=q-d(a+roll(-.65,.65))*.153+UP*roll(-.021,.26)
			m.pole(q,u,.012,.011,dye("dff3ff"),4,false)
			q=u
		mark(start,4)
	spangle(Vector3.ZERO,17,s.radius,.28,1.14,dye("c8f6ff"))
