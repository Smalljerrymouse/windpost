extends "res://faunafinish_brush.gd"
## Wildlife companions in a shared, lightweight articulation system.
## Origins are the soles. The neck, two appendages and gift are separate.
enum { BODY, HEAD, ARM_L, ARM_R, OFFER, MOTES, EYES }
const NECK=[
	Vector3(0,.251,.147),Vector3(0,.95,.14),Vector3(0,.33,.075),
	Vector3(0,.438,.069),Vector3(0,1.089,.017),Vector3(0,.606,.083),
	Vector3(0,.402,0.),Vector3(0,.307,.143),Vector3(0,.38,.09),
	Vector3(0,.32,.154),Vector3(0,.67,.12)]
# The anatomical eye midpoint is the blink pivot, never the head origin.
const PUPIL=[
	Vector3(.094,.137,.101),Vector3(.082,.036,.149),Vector3(.119,.096,.104),
	Vector3(.083,.023,.126),Vector3(.073,.019,.114),Vector3(.081,.028,.119),
	Vector3(.099,.006,.166),Vector3(.129,.056,.13),Vector3(.092,-.011,.152),
	Vector3(.089,.03,.126),Vector3(.086,.025,.144)]
const RAD=[.054,.055,.069,.037,.053,.039,.052,.054,.044,.041,.049]
const ARM=[
	Vector3(.117,.16,.17),Vector3(.075,.96,-.021),Vector3(.107,.19,.091),
	Vector3(.079,.28,.127),Vector3(.059,.977,-.024),Vector3(.105,.374,.012),
	Vector3(.085,.15,.081),Vector3(.135,.184,.03),Vector3(.076,.216,.152),
	Vector3(.155,.192,.10),Vector3(.117,.51,.069)]
const HAND=[
	Vector3(-.297,.36,.314),Vector3(0,.72,.212),Vector3(0,.188,.301),
	Vector3(0,.238,.262),Vector3(0,.722,.099),Vector3(0,.416,.344),
	Vector3(.354,.26,.231),Vector3(-.292,.169,.318),Vector3(.013,.168,.294),
	Vector3(.252,.207,.244),Vector3(0,.393,.27)]
const TINT=[Color("7edee5"),Color("ffc041"),Color("b693ff"),Color("d5faff"),
	Color("ffbc49"),Color("fff2d0"),Color("5cd8d4"),Color("edbd69"),
	Color("e198ee"),Color("ff903c"),Color("9de4ff")]
const ORANGE=Color("ec5933")
const TERRA=Color("b9322f")
const AQUA=Color("26b1ac")
const INK=Color("1e4761")

func draw(zone:int,part:int,detailed:bool):
	fine=detailed
	animal=zone
	joint_id=part
	if part==EYES:
		for side in [-1,1]:eye(X*PUPIL[zone].x*side,RAD[zone],CREAM if zone in [1,4,7] else WHITE)
	elif part==MOTES:_motes(zone)
	elif part==OFFER:_gift(zone)
	else:
		match zone:
			1:_bee(part)
			2:_frog(part)
			3:_stoat(part)
			4:_moth(part)
			5:_martin(part)
			6:_octopus(part)
			7:_gecko(part)
			8:_hare(part)
			9:_armadillo(part)
			10:_glider(part)
			_:_crab(part)
	wash()
	return finish()

func _motes(zone:int):
	for i in 9:
		var dir=Z.rotated(U,i*2.4)
		var q=dir*(.22+.13*(i%3))+U*(.055+.15*(i%4))
		peb(q,Vector3(.026,.05,.026),WHITE if i%4==2 else TINT[zone],Vector3((i%3)*.53,i*2.4,0),5)

func _gift(zone:int):
	match zone:
		1:
			for i in 3:
				var p=Vector3((i-1)*.067,.054*(i%2),.006)
				lathe(p,[Vector3(.049,-.032,.049),Vector3(.049,.031,.049),Vector3(.034,.034,.034)],[Color("e68828"),CREAM],6,Basis(X,PI*.5))
				wand(p+Z*.033,p+Z*.038,.032,.03,HONEY,6)
				if fine:
					peb(p+Z*.038,Vector3(.026,.025,.009),Color("ef7d0f"),O,7)
					pearl(p+Vector3(-.011,.008,.047),.007,WHITE,5)
			peb(-U*.051+X*.058+Z*.028,Vector3(.022,.041,.02),HONEY,O,7)
		2,10:
			lathe(O,[Vector3(.036,-.088,.038),Vector3(.086,-.034,.074),Vector3(.079,.026,.069),Vector3(.019,.093,.023),Vector3(.006,.139,.006)],[Color("5f4ccc"),Color("9668ff"),Color("d6b2ff"),Color("fbdbe9")],9)
			for k in (6 if fine else 3):
				var d=Z.rotated(U,k*TAU/6.)
				var p=d*.056-U*.054
				plume(p,p+d*.044+U*.029,p+U*.065+d*.024,.021,d.cross(U),TEAL if zone==2 else INK,AQUA if zone==2 else HONEY,.32,4)
			peb(Vector3(.028,.013,.064),Vector3(.012,.034,.011),WHITE,Vector3(-.31,.17,-.28),7)
		3:
			pearl(O,.103,Color("bedeee"),10)
			if fine:
				for i in 6:
					var d=U.rotated(Z,i*PI/3.)
					wand(Z*.103,Z*.089+d*.056,.006,.003,WHITE,4)
					pearl(Z*.089+d*.056,.009,AQUA,5)
			for i in 9:
				var q=Vector3(.074*cos(i*2.4),.03+.023*(i%3),.058*sin(i*2.4))
				pearl(q,.026,WHITE,6)
		4:
			wand(-U*.079,U*.031,.043,.032,CREAM)
			lathe(O,[Vector3(.129,.006,.12),Vector3(.089,.083,.075),Vector3(.042,.099,.038)],[ROSE,TERRA],8)
			for i in 5:
				var d=Z.rotated(U,i*TAU*.2)
				pearl(d*.069+U*.086,.016,WHITE,6)
				if fine:wand(d*.029+U*.002,d*.116+U*.008,.008,.004,Color("ffad73"),4)
		5:
			for s in [-1,1]:peb(X*.038*s,Vector3(.069,.078,.067),Color("f98a76"),Z*s*.1,9)
			sweep([U*.047,U*.126+Z*.016,U*.169-Z*.006,U*.183-Z*.071],[.014,.013,.013,.007],[Color("855036"),Color("a06e39"),Color("a88146"),MOSS],X,.82,6)
			if fine:
				for k in [-1,1]:peb(Vector3(.057*k,.022,.057),Vector3(.013,.021,.007),Color("ffcf98"),Z*k*-.29,6)
			blade(U*.091,X*.094+U*.13,X*.149+U*.047,.035,U,MOSS,Color("9fc946"))
		6:
			peb(O,Vector3(.092,.115,.087),Color("a5d544"),Z*.28,11)
			wand(U*.083,U*.144,.019,.01,MOSS)
			for k in 5:
				var d=Z.rotated(U,k*TAU*.2)
				plume(U*.105,U*.123+d*.046,U*.077+d*.065,.023,d.cross(U),MOSS,Color("77a626"),.26,4)
			blade(U*.102,X*.099+U*.174,X*.132+U*.112,.049,U,MOSS,Color("d7e86a"))
			peb(Z*.073+X*.04+U*.029,Vector3(.018,.029,.008),CREAM,O,6)
		7:
			peb(O,Vector3(.103,.119,.087),Color("b65c32"),O,9)
			peb(U*.069,Vector3(.117,.064,.093),Color("7c4335"),O,8)
			reed([Vector3(-.033,-.086,.061),Vector3(.021,-.027,.086),Vector3(-.012,.033,.085),Vector3(.023,.091,.084)],[.009,.011,.014,.008],[HONEY],4)
			if fine:
				for i in 8:
					var d=Z.rotated(U,i*TAU/8.)
					peb(d*.098+U*.054,Vector3(.026,.021,.017),Color("c48849"),U*i*TAU/8.,6)
			blade(U*.109,U*.183-X*.064,U*.139-X*.14,.046,U,MOSS,HONEY)
		8:
			lathe(O,[Vector3(.052,-.09,.06),Vector3(.083,-.01,.084),Vector3(.014,.12,.013)],[Color("1e5760"),Color("302b66")],7)
			for i in 5:
				var d=Z.rotated(U,1.256*i)
				plume(-U*.08,-U*.01+d*.138,U*(.041+.014*i)+d*.062,.044,d.cross(U),TEAL,BLUE)
				if fine:pearl(U*(.041+.014*i)+d*.062,.011,CREAM,5)
		9:
			peb(O,Vector3(.081,.126,.076),Color("a44d87"),Z*.39,10)
			dust(Vector3(0,.014,.074),.034,Color("e7ac9f"))
			for k in 5:
				var d=Z.rotated(U,k*TAU/5.)
				plume(d*.069,d*.108+U*.043,U*.076+d*.039-X*.019,.031,d.cross(U),Color("742450"),Color("f49983"),.28,4)
			for k in 3:
				var d=Z.rotated(U,k*2.1)
				blade(U*.071,U*.145+d*.059,U*.147+d*.114,.034,d.cross(U),MOSS,HONEY,false)
		_:_salt()

func _salt():
	for i in 5:
		var base=Vector3(.004,0,.012)+Z.rotated(U,2.4*i)*(.041 if i>0 else 0.)
		var h=.132-.014*i
		var a=Basis.from_euler(Vector3(.29*cos(i*2.4),i*.85,.35*sin(i*2.4)))
		lathe(base,[Vector3(.019,-.017,.021),Vector3(.032,.015,.031),Vector3(.032,h*.68,.031),Vector3(.009,h,.006)],[TEAL,Color("83e6ed"),WHITE],5,a)
		if fine:wand(base+a*Vector3(.018,.015,.024),base+a*Vector3(.018,h*.68,.024),.003,.002,WHITE,4)
	peb(-U*.012,Vector3(.067,.024,.061),Color("53acbf"),O,9)

func _crab(part:int):
	match part:
		BODY:
			# The snail house has a pearly lip, a raised spiral on each side,
			# then hand-set amber spots along the whorl.
			peb(Vector3(0,.153,.043),Vector3(.186,.095,.187),TERRA,O,11)
			var core=Vector3(0,.334,-.078)
			var rad=Vector3(.244,.273,.263)
			# The aperture is a rolled horn rim. Both whorls follow the
			# ellipsoid surface; each turn rises from a shadowed blue seam.
			var start=verts.size()
			egg(core,rad,TEAL,26 if fine else 16,17 if fine else 10,O,1.)
			for i in range(start,verts.size()):
				var d=(verts[i]-core)/rad
				var angle=atan2(d.z,d.y)
				var phase=angle-10.6*(1.-sqrt(d.y*d.y+d.z*d.z))
				var flute=sin(phase*2.+.7)
				var glaze=smoothstep(-.98,.93,d.y)
				var base=Color("154864").lerp(Color("35cbb7"),glaze)
				colors[i]=base.lerp(Color("b9eed1"),.24*pow(.5+.5*cos(14.*angle+5.*d.x),3.)+.11*maxf(0.,flute))
				verts[i]+=normals[i]*.006*flute
			for s in [-1.,1.]:
				var count=46 if fine else 26
				var curl=[]
				var sizes=[]
				var hues=[]
				for i in count+1:
					var t=i/float(count)
					var a=t*TAU*1.69-1.71
					var r=.916-.88*t
					var d=Vector3(s*sqrt(1.-r*r),r*cos(a),r*sin(a))
					var center=core+d*rad
					curl.append(center)
					sizes.append((.042-.030*t)*(.15+.85*smoothstep(.0,.14,t)))
					hues.append(Color("ffedbc") if i%6!=2 else Color("efac59"))
				sweep(curl,sizes,hues,X*s,.78,8)
				if fine:
					for i in range(7,25,4):
						var norm=(curl[i]-core).normalized()
						var q=curl[i]+norm*sizes[i]*.93
						pearl(q,.0105,Color("da672d"),6)
				for i in 3:
					var joint=Vector3(s*(.230+.024*i),.196,.135-.123*i)
					var toe=Vector3(s*(.29+.043*i),.016,.167-.151*i)
					var bend=joint.lerp(toe,.5)+X*s*.032
					var root=Vector3(s*.117,.128,joint.z*.69)
					sweep([root,root.lerp(joint,.71),joint,joint.lerp(bend,.31),bend,bend.lerp(toe,.18),toe],[.031,.042,.034,.037,.02,.022,.006],[TERRA,ORANGE,Color("9f3833"),ORANGE,CREAM,TERRA,Color("762441")],Z,.83,8)
					peb(joint,Vector3(.042,.036,.039),ORANGE,O,7)
					if fine:pearl(joint+Z*.033,.012,Color("ffbd70"),5)
				if fine:
					for k in 9:
						var a=-1.12+.21*k
						var d=Vector3(.264*s,.965*cos(a),.965*sin(a))
						var site=core+d*rad
						peb(site,Vector3(.012,.009,.025),Color("f1d9a2") if k%3 else BLUE,X*(a+.3),6)
			var arch=[]
			for i in 13:
				var a=(i/12.-.5)*3.64
				arch.append(core+Vector3(.208*sin(a),.201*cos(a),.169))
			sweep(arch,[.017,.021,.028,.03,.031,.032,.034,.032,.031,.03,.028,.021,.017],[Color("e69b57"),CREAM,PORCELAIN],Z,.74,7)
			for i in 7:
				var a=.69-i*.28
				var p=core+Vector3(0,.274*cos(a),.261*sin(a))
				peb(p,Vector3(.037,.017,.025),CREAM if i%2 else Color("ffb366"),X*a,8)
				if fine:pearl(p+Vector3(.038,.0,.009),.009,PORCELAIN,5)
		HEAD:
			peb(O,Vector3(.189,.114,.132),ORANGE,O,12)
			peb(Z*.026-U*.033,Vector3(.169,.083,.117),CREAM,O,11)
			for s in [-1,1]:
				var q=Vector3(s*.094,.137,.077)
				wand(Vector3(s*.063,.038,.039),q,.028,.031,ORANGE)
				pearl(q,.064,ORANGE)
				dust(Vector3(s*.092,-.004,.118),.032,Color("e85947"))
				var a=Vector3(s*.117,.034,.069)
				var b=a+Vector3(s*.098,.139,.024)
				reed([a,a+Vector3(s*.055,.119,0),b],[.01,.008,.005],[TERRA,HONEY],5)
				pearl(b,.013,CREAM,5)
			grin(Vector3(0,-.015,.144),.046)
		ARM_L,ARM_R:
			var h=1 if part==ARM_R else -1
			var joint=Vector3(h*.104,.015,.094)
			var tip=Vector3(h*.187,.094,.148)
			wand(O,joint,.035,.033,TERRA)
			pearl(joint,.042,ROSE)
			wand(joint,tip,.039,.047,ORANGE)
			peb(tip,Vector3(.092,.078,.071),ORANGE,Vector3(-.25,.17*h,h*.35),10)
			for s in [-1,1]:
				var heel=tip+Vector3(h*s*.047,.029,0.)
				var p=heel+Vector3(h*s*.013,.057,0.)
				var nail=p+Vector3(-h*s*.033,.048,.018)
				sweep([heel,p-U*.016,p,p.lerp(nail,.34),nail],[.04,.037,.03,.024,.005],[TERRA,ORANGE,Color("f7ac54"),CREAM,PORCELAIN],Z,.83,8)
				if fine:pearl(p+Z*.029,.008,HONEY,5)
			pearl(tip+Z*.069+U*.011,.016,CREAM,6)
			if fine:
				for i in 3:pearl(tip+Vector3(.024*(i-1),-.014-.007*i,.067-.004*i),.008,Color("f9a549"),5)

func _bee(part:int):
	const FUR=Color("572f3c")
	match part:
		BODY:
			# The abdomen is a single striped volume tapering to the sting.
			var a=Basis(X,-PI*.5-.11)
			lathe(Vector3(0,.913,-.063),[Vector3(.096,-.123,.096),Vector3(.194,-.035,.194),Vector3(.206,.042,.198),Vector3(.185,.122,.178),Vector3(.122,.197,.122),Vector3(.041,.243,.037),Vector3(.008,.307,.006)],[FUR,HONEY,FUR,HONEY,FUR,CREAM],16,a)
			for i in 11:
				var q=Vector3(.146*cos(i*TAU/11.),.914+.135*sin(i*TAU/11.),.05)
				pearl(q,.056 if i%2 else .069,Color("fa9b34"),7)
			for side in [-1,1]:
				for k in 3:
					var heel=Vector3(side*(.119+.037*k),.746,.058-.096*k)
					wand(Vector3(side*.111,.864,heel.z),heel,.023,.017,FUR)
					peb(heel,Vector3(.024,.026,.046),FUR,O,6)
				if fine:
					for i in 5:
						var p=Vector3(.156*side,.866+.029*i,.083)
						plume(p,p+X*side*.067,p+Vector3(.054*side,-.059,-.018),.024,U,Color("e77b2d"),CREAM,.55,4)
				var end=Vector3(side*.061,.705,.196)
				wand(Vector3(side*.122,.821,.121),end,.027,.022,FUR)
				pearl(end,.039,HONEY,7)
		HEAD:
			peb(O,Vector3(.203,.19,.177),HONEY,O,13)
			peb(-U*.042+Z*.061,Vector3(.161,.122,.128),CREAM,O,12)
			grin(Vector3(0,-.044,.188),.049)
			for s in [-1,1]:
				var tip=Vector3(s*.16,.276,.038)
				reed([Vector3(s*.07,.136,.03),Vector3(s*.092,.236,.01),tip],[.014,.011,.009],[FUR])
				pearl(tip,.031,Color("e68026"),7)
				dust(Vector3(s*.117,-.027,.149),.035,ORANGE)
			for k in 3:
				var p=U*.161+X*(k-1)*.036
				blade(p,p+U*.056+Z*.088,p+Z*.147-U*.019,.047,X,Color("e49129"),HONEY,false)
		ARM_L,ARM_R:
			var s=1 if part==ARM_R else -1
			for i in 2:
				var dir=Vector3(s*(.444-i*.11),.047,.099-i*.308)
				var side=Vector3(.11*s,0,-.99)
				if i:side=Vector3(.42*s,0,.91)
				plume(O,dir*.68+U*.092,dir,.161-.063*i,side,Color("328aab"),Color("e9fff8"),.19,9)
				var bend=dir*.58+U*.078
				sweep([O,bend,dir],[.014,.008,.004],[TEAL,BLUE,WHITE],U,.63,6)
				for k in 3:
					var t=.25+.22*k
					var a=dir*(t*(1.36-.36*t))+U*(t*(1.-t)*.184)
					var up=U*(1. if i else -1.)
					var h=up*(.03-.011*i)*sin(t*PI)
					wand(a+h,a+side*(.112-.047*i)+h*.29,.006,.002,Color("b2fbf5"),4)

func _frog(part:int):
	const IRIS=Color("7046af")
	const INDIGO=Color("472e79")
	const LILAC=Color("cf97f9")
	match part:
		BODY:
			peb(Vector3(0,.182,-.012),Vector3(.209,.169,.231),IRIS,O,13)
			peb(Vector3(0,.144,.099),Vector3(.158,.144,.128),Color("b1f7da"),O,11)
			for s in [-1,1]:
				var hip=Vector3(.177*s,.126,-.08)
				peb(hip,Vector3(.107,.135,.176),INDIGO,Vector3(.74,.26*s,.16*s),10)
				for k in 3:
					var toe=Vector3(s*(.21+.041*k),.022,.083-.069*k)
					wand(hip,toe,.043,.018,IRIS)
					pearl(toe,.028,BLUE,6)
					pearl(hip+Vector3(s*.09,.041*k,-.068+.04*k),.029,LILAC)
			for i in 4:
				var q=Vector3(0,.288-.019*i,-.121-.036*i)
				peb(q,Vector3(.042,.032,.041),AQUA,X*.37,8)
				if fine:
					for side in [-1,1]:pearl(q+X*side*.061-U*.014,.012,LILAC,5)
		HEAD:
			peb(O,Vector3(.238,.158,.196),IRIS,O,15)
			peb(Vector3(0,-.055,.037),Vector3(.226,.097,.176),Color("a0eed5"),O,12)
			for s in [-1,1]:
				var ear=Vector3(s*.147,.11,.049)
				pearl(ear,.089,IRIS,10)
				plume(ear,ear+Vector3(.104*s,.09,0),ear+Vector3(.072*s,.192,-.016),.047,X,TEAL,BLUE,.55)
				if fine:
					for i in 4:
						var theta=.33+i*.19
						var p=ear+Vector3(.091*s*sin(theta),.089*cos(theta),.006)
						pearl(p,.01,Color("edcbff"),5)
				pearl(Vector3(s*.037,.022,.193),.008,INDIGO,5)
				dust(Vector3(s*.161,-.012,.147),.043,LILAC)
			grin(Vector3(0,-.039,.213),.083)
		ARM_L,ARM_R:
			var s=1 if part==ARM_R else -1
			var palm=Vector3(-s*.04,-.061,.19)
			reed([O,Vector3(s*.075,-.044,.102),palm],[.042,.034,.021],[INDIGO,IRIS])
			for i in 3:
				var p=palm+Vector3((i-1)*.035,.029,.037+.013*(i%2))
				wand(palm,p,.014,.012,BLUE,5)
				pearl(p,.018,Color("88f4cf"),6)

func _stoat(part:int):
	const UNDER=Color("9ab9d5")
	const COAT=Color("ebf7ff")
	const NOSE=Color("28416c")
	match part:
		BODY:
			peb(Vector3(0,.213,-.03),Vector3(.178,.22,.191),UNDER,O,13)
			peb(Vector3(0,.259,.029),Vector3(.151,.207,.171),COAT,-X*.095,12)
			for s in [-1,1]:
				var heel=Vector3(.103*s,.055,-.008)
				peb(heel,Vector3(.092,.063,.123),UNDER,O,9)
				peb(heel+Z*.091,Vector3(.082,.049,.103),COAT,O,10)
				pearl(heel+Z*.188,.016,NOSE,6)
				if fine:
					for i in 3:peb(heel+Z*.161+X*(i-1)*.034,Vector3(.024,.03,.041),COAT,O,7)
			var p0=Vector3(0,.142,-.164)
			var p1=Vector3(-.247,.147,-.183)
			var p2=Vector3(-.313,.32,.023)
			var p3=Vector3(-.238,.464,.139)
			sweep([p0,p0.lerp(p1,.6)-U*.026,p1,p1.lerp(p2,.46)-X*.044,p2,p2.lerp(p3,.44),p3],[.055,.092,.102,.098,.091,.073,.039],[UNDER,UNDER,COAT,COAT,COAT,NOSE,NOSE],U,.91,10)
			pearl(p1,.1,UNDER,8)
			pearl(p2,.092,COAT,9)
			pearl(p3,.047,NOSE,7)
			for i in 9:
				var d=Z.rotated(U,i*TAU/9.)
				plume(U*.368+d*.105,U*.333+d*.23,U*.246+d*.178,.064,d.cross(U),Color("91bfd9"),COAT,.58)
		HEAD:
			peb(O,Vector3(.19,.163,.151),COAT,O,14)
			for s in [-1,1]:
				var base=Vector3(.134*s,.083,-.026)
				pearl(base,.078,UNDER,10)
				pearl(base+Vector3(.014*s,.011,.037),.044,Color("cf8d88"),9)
				dust(Vector3(.089*s,-.028,.125),.028,UNDER)
				if fine:
					for i in 2:
						var p=Vector3(.076*s,-.033-i*.015,.144)
						wand(p,p+Vector3(.163*s,-.041+i*.056,.032),.004,.001,NOSE,4)
			peb(Z*.147-U*.042,Vector3(.092,.068,.065),Color("fff3d9"),O,11)
			peb(Z*.203-U*.022,Vector3(.034,.021,.021),NOSE,O,9)
			grin(Z*.209-U*.059,.029)
		ARM_L,ARM_R:
			var s=1 if part==ARM_R else -1
			wand(O,Vector3(.04*s,-.062,.095),.052,.044,UNDER)
			peb(Vector3(.014*s,-.062,.096),Vector3(.058,.042,.073),COAT,O,9)
			if fine:
				for k in 3:pearl(Vector3(.014*s+.025*(k-1),-.071,.152),.016,COAT,6)

func _moth(part:int):
	const VELVET=Color("372462")
	const SKY=Color("72f6f5")
	match part:
		BODY:
			peb(Vector3(0,.955,.012),Vector3(.092,.219,.108),VELVET,-X*.18,12)
			for k in 3:
				var radius=.079-.013*k
				peb(Vector3(0,.899-.06*k,-.011),Vector3(radius,.037,radius+.014),HONEY if k==0 else AQUA,O,9)
			for s in [-1,1]:
				var p=Vector3(.064*s,.757,.091)
				wand(U*.914,p,.022,.01,HONEY)
				pearl(p,.022,CREAM)
		HEAD:
			peb(O,Vector3(.156,.132,.137),VELVET,O,12)
			for s in [-1,1]:
				var base=Vector3(.048*s,.081,.043)
				var tip=Vector3(.207*s,.274,.022)
				blade(base,base+U*.145,tip,.041,X,AQUA,SKY)
				pearl(tip,.022,HONEY)
				dust(Vector3(.09*s,-.04,.105),.039,HONEY)
			grin(Z*.133-U*.038,.052)
		ARM_L,ARM_R:
			var s=1 if part==ARM_R else -1
			for k in 2:
				var tip=Vector3((.502-.14*k)*s,.42-.663*k,-.062)
				var middle=tip*.51+X*.062*s
				var fold=Vector3(.42*s,-.55+.96*k,0).normalized()
				plume(O,middle-Z*.035,tip,.206-.069*k,fold,VELVET,AQUA,.29,10)
				plume(O+Z*.024,middle+Z*.054,tip*.87+Z*.012,.139-.057*k,fold,AQUA,SKY,.34,8)
				var mark=tip*.445+X*.034*s+Z*.064
				peb(mark,Vector3(.078,.101,.018)*(.95-.24*k),VELVET,Z*.45*s,10)
				pearl(mark+Z*.015,.044-.013*k,HONEY)
				pearl(mark+Z*.046,.022-.008*k,WHITE)
				if fine:
					for j in range(-2,3):
						var p=tip*(.71-.059*abs(j))+X*.022*s+fold*(.041-.012*k)*j+Z*.04
						peb(p,Vector3(.013,.014,.037),CREAM if j%2 else Color("4d62aa"),O,6)
			var start=Vector3(.24*s,-.16,-.057)
			plume(start,start-X*s*.128-U*.213,start+X*s*.026-U*.345,.051,X,AQUA,SKY,.43)
			pearl(start+X*s*.026-U*.345,.023,HONEY)

func _martin(part:int):
	const BACK=Color("25567d")
	const BIB=Color("f17741")
	match part:
		BODY:
			peb(Vector3(0,.384,-.01),Vector3(.179,.218,.202),BACK,-X*.42,14)
			peb(Vector3(0,.352,.056),Vector3(.151,.171,.174),WHITE,-X*.18,12)
			for s in [-1,1]:
				var base=Vector3(.057*s,.337,-.148)
				var end=Vector3(.17*s,.129,-.531)
				plume(base,base-Z*.238,end,.083,X,BACK,BLUE)
				blade(base+U*.018,base-Z*.231+U*.019,end+U*.021,.027,X,BIB,HONEY,false)
				var foot=Vector3(.067*s,.037,.021)
				wand(U*.223+X*s*.076,foot,.024,.017,BIB)
				for k in 3:wand(foot,foot+Vector3(.05*(k-1),-.017,.121),.016,.008,HONEY,5)
		HEAD:
			peb(O,Vector3(.169,.163,.148),BACK,O,13)
			peb(-U*.064+Z*.034,Vector3(.16,.096,.135),BIB,O,12)
			for s in [-1,1]:
				dust(Vector3(s*.11,-.047,.131),.041,WHITE)
				blade(U*.09,U*.251+X*s*.055,U*.202+Vector3(.116*s,0,-.132),.068,X,BACK,BLUE,false)
			wand(Z*.129-U*.023,Z*.255-U*.018,.063,.007,HONEY,6)
			wand(Z*.144-U*.041,Z*.245-U*.023,.035,.005,Color("cb5b26"),5)
		ARM_L,ARM_R:
			var s=1 if part==ARM_R else -1
			for k in 5:
				var tip=Vector3((.26+.04*k)*s,.188-.055*k,-.25+.066*k)
				var start=X*.018*s+U*(.031-.021*k)
				var spread=Vector3(.36*s,-.87,-.26)
				plume(start,tip*.57+U*.07,tip,.071,spread,BACK,BLUE if k%2 else WHITE,.5)
				if fine:
					plume(start+Z*.028,tip*.42+U*.087+Z*.025,tip*.68+U*.048+Z*.044,.053,spread,INK,Color("6bbada"),.41,5)
			peb(Vector3(.081*s,.037,-.049),Vector3(.139,.086,.139),BACK,Z*.55*s,11)

func _octopus(part:int):
	const PEACH=Color("fb9274")
	const FLAME=Color("ce3d54")
	match part:
		BODY:
			peb(U*.178,Vector3(.195,.132,.198),FLAME,O,11)
			# Six resting arms and two moving arms. Alternating rows of
			# suckers follow the outside curl, even in the simplified form.
			for i in 6:
				var d=Z.rotated(U,(i-2.5)*.709+PI)
				var m=U.cross(d)
				var path=[U*.168,d*.184+U*.123,d*.329+U*.05,d*.412+U*.056+m*.094,d*.336+U*.108+m*.157]
				sweep(path,[.081,.074,.051,.031,.012],[FLAME,ORANGE,PEACH,PEACH,CREAM],m,.97,9)
				for k in range(1,path.size()-1):pearl(path[k],[0.,.069,.047,.029][k],PEACH if k>1 else ORANGE,7)
				if fine:
					for k in range(1,4):
						var mid=path[k]+m*[0.,.062,.042,.025][k]
						var axis=(m+U*.55).normalized()
						wand(mid,mid+axis*.016,.011,.021,CREAM,7)
						wand(mid+axis*.015,mid+axis*.018,.011,.012,Color("c34c56"),6)
		HEAD:
			peb(O-U*.018,Vector3(.226,.238,.215),PEACH,O,15)
			peb(U*.074-Z*.074,Vector3(.22,.189,.219),FLAME,O,13)
			for i in 4:
				var q=U*.198+X*.008*(i-1)
				var hi=Vector3(.105*sin(i*1.7),.303+.037*i,-.117+.037*i)
				wand(q,hi,.032,.012,TEAL)
				pearl(hi,.021,HONEY,6)
			for s in [-1,1]:
				var ear=Vector3(.177*s,.068,0)
				blade(ear,ear+Vector3(.156*s,.256,-.031),ear+Vector3(.156*s,.179,-.12),.068,X,FLAME,CREAM)
				dust(Vector3(s*.141,-.055,.16),.038,CREAM)
			wand(-U*.084+Z*.177,-U*.09+Z*.253,.052,.042,FLAME,9)
			wand(-U*.09+Z*.253,-U*.091+Z*.258,.028,.027,INK,9)
		ARM_L,ARM_R:
			var s=1 if part==ARM_R else -1
			var a=Vector3(.137*s,-.063,.159)
			var b=Vector3(.248*s,-.019,.206)
			var c=Vector3(.308*s,.079,.155)
			sweep([O,a,b,c,c+Vector3(-.063*s,.068,.017)],[.072,.059,.043,.029,.014],[FLAME,PEACH,ORANGE,PEACH,CREAM],U,.93,9)
			for p in [a,b,c]:
				pearl(p,.031,PEACH)
				wand(p+Z*.021,p+Z*.052,.019,.025,CREAM,7)
				if fine:wand(p+Z*.052,p+Z*.055,.012,.013,FLAME,6)

func _gecko(part:int):
	const SAGE=Color("458468")
	const SAP=Color("87be5c")
	match part:
		BODY:
			peb(U*.16-Z*.044,Vector3(.168,.152,.245),SAGE,X*.317,12)
			peb(U*.142+Z*.011,Vector3(.146,.121,.22),CREAM,X*.25,11)
			var path=[Vector3(0,.151,-.173),Vector3(.126,.112,-.341),Vector3(.318,.087,-.239),Vector3(.345,.071,-.053),Vector3(.298,.096,.019)]
			sweep([path[0],path[0].lerp(path[1],.67)-X*.032,path[1],path[1].lerp(path[2],.5)-Z*.041,path[2],path[3],path[4]],[.107,.092,.076,.069,.054,.039,.017],[SAGE,SAP,HONEY,SAGE,SAP,HONEY,SAGE],U,1.,9)
			for i in range(1,4):pearl(path[i],.082-.014*i,HONEY,7)
			for s in [-1,1]:
				var p=Vector3(s*.167,.13,-.115)
				var toe=Vector3(s*.186,.032,-.05)
				peb(p,Vector3(.067,.083,.111),SAGE,Z*s*.16,8)
				wand(p,toe,.033,.031,SAP)
				for i in 3:
					var a=toe+Vector3(.089*s,-.011,.041*(i-1))
					wand(toe,a,.019,.009,SAGE,5)
					pearl(a,.016,SAP,6)
		HEAD:
			peb(O,Vector3(.265,.152,.189),SAP,O,13)
			peb(-U*.051+Z*.038,Vector3(.242,.095,.171),CREAM,O,13)
			for s in [-1,1]:
				pearl(Vector3(.147*s,.043,.056),.094,SAP,10)
				for i in 4:
					var dir=Vector3(s*(.055+.039*i),.118-.044*i,-.048)
					var a=Vector3(.172*s,.078-.034*i,-.012)
					plume(a,a+dir*.42+U*.104,a+dir,.054,U,Color("ba472c"),HONEY,.57)
				dust(Vector3(.172*s,-.024,.173),.041,Color("da6a41"))
				pearl(Vector3(.041*s,.012,.19),.01,INK,6)
			grin(Z*.21-U*.04,.068)
			for i in 4:pearl(U*(.143+.01*sin(i))+X*(i-1.5)*.042,.016,HONEY,5)
			if fine:
				for s in [-1.,1.]:
					for i in 6:
						var q=Vector3(s*(.055+.024*(i%3)),.118-.028*(i/3),.084+.033*(i/3))
						peb(q,Vector3(.014,.009,.014),Color("c7d96a"),X*.6,6)
		ARM_L,ARM_R:
			var s=1 if part==ARM_R else -1
			var palm=Vector3(.126*s,-.112,.178)
			var elbow=Vector3(.072*s,-.116,.052)
			reed([O,elbow,palm],[.041,.034,.024],[SAGE,SAP])
			for k in 4:
				var toe=palm+Vector3(s*(k-1.5)*.026,.011,.042+.009*sin(k))
				wand(palm,toe,.013,.009,SAGE,5)
				pearl(toe,.014,SAP,6)

func _hare(part:int):
	const FAWN=Color("b67659")
	const PALE=Color("ffe0bc")
	const CAP=Color("b42e53")
	match part:
		BODY:
			peb(U*.21-Z*.043,Vector3(.168,.211,.197),FAWN,O,13)
			peb(U*.19+Z*.013,Vector3(.14,.156,.166),PALE,O,11)
			var puff=Vector3(-.172,.122,-.163)
			pearl(puff,.091,WHITE,9)
			if fine:
				for i in 6:pearl(puff+U.rotated(X,i*TAU/6.)*.061-X*.026,.039,PALE if i%2 else WHITE,7)
			for s in [-1,1]:
				peb(Vector3(.111*s,.046,.111),Vector3(.082,.054,.123),PALE,O,10)
				for k in 2:pearl(Vector3(.111*s+.032*(k-.5),.057,.224),.014,FAWN,6)
		HEAD:
			peb(O,Vector3(.199,.174,.176),FAWN,O,14)
			peb(-U*.063+Z*.026,Vector3(.179,.106,.166),PALE,O,12)
			for s in [-1,1]:
				var base=Vector3(.133*s,.088,-.071)
				var tip=Vector3(.329*s,.339,-.046)
				peb((base+tip)*.5,Vector3(.073,.236,.066),FAWN,-Z*.643*s,10)
				peb((base+tip)*.5+Z*.036,Vector3(.049,.205,.041),Color("efa37f"),-Z*.643*s,9)
				dust(Vector3(.114*s,-.058,.149),.033,FAWN)
				peb(Vector3(.037*s,-.073,.173),Vector3(.046,.036,.033),Color("ffeac9"),O,8)
				if fine:
					for i in 2:
						var q=Vector3(.069*s,-.055-.013*i,.175)
						wand(q,q+Vector3(.136*s,-.022+.04*i,.026),.003,.001,FAWN,4)
			peb(Vector3(0,-.052,.195),Vector3(.026,.017,.017),CAP,O,9)
			grin(-U*.083+Z*.205,.032)
			lathe(U*.113,[Vector3(.128,-.012,.127),Vector3(.236,.023,.214),Vector3(.201,.087,.187),Vector3(.102,.145,.097),Vector3(.041,.149,.031)],[CREAM,CAP,ROSE,ROSE],14)
			for i in 8:
				var q=Z.rotated(U,i*.786)*.146+U*.226
				pearl(q,.039-.013*(i%2),WHITE,7)
		ARM_L,ARM_R:
			var s=1 if part==ARM_R else -1
			wand(O,Vector3(.007*s,-.063,.094),.046,.033,FAWN)
			peb(Vector3(.001*s,-.057,.119),Vector3(.042,.037,.059),PALE,O,8)
			if fine:
				for i in 3:pearl(Vector3(.021*(i-1),-.063,.166),.013,WHITE,5)

func _armadillo(part:int):
	const LAVA=Color("ef6c37")
	const BASALT=Color("553345")
	const RIM=Color("a84645")
	match part:
		BODY:
			peb(Vector3(0,.244,-.065),Vector3(.262,.254,.302),BASALT,O,14)
			for i in 5:
				var a=.7-.407*i
				var c=Vector3(0,.234+.264*cos(a),-.063+.292*sin(a))
				var w=.203+.046*cos(a)
				peb(c-U*.048,Vector3(w,.115,.091),RIM,X*a,11)
				peb(c,Vector3(w-.022,.092,.083),BASALT,X*a,10)
				for s in [-1,1]:
					var tip=c+Vector3(.119*s,.065*cos(a),.065*sin(a))
					pearl(tip,.018,HONEY,6)
					if fine:
						var ridge=[]
						for k in 6:
							var th=(.09+k*.272)
							ridge.append(c+Vector3(s*(w-.019)*sin(th),.093*cos(a)*cos(th),.082*sin(a)*cos(th)))
						sweep(ridge,[.009,.012,.013,.013,.011,.005],[RIM,LAVA,RIM,LAVA,RIM],Z,.62,6)
			for s in [-1,1]:
				var foot=Vector3(s*.151,.047,-.046)
				peb(foot,Vector3(.095,.066,.117),RIM,O,9)
				for i in 3:wand(foot+Z*.086+X*(i-1)*.025,foot+Z*.129+X*(i-1)*.039-U*.032,.016,.006,CREAM,5)
			var tail=Vector3(-.329,.106,-.25)
			reed([Vector3(0,.211,-.291),tail,tail+U*.107+Z*.14],[.092,.057,.019],[RIM,BASALT])
			pearl(tail,.068,LAVA,7)
		HEAD:
			peb(O,Vector3(.197,.163,.154),RIM,O,13)
			peb(Vector3(0,-.042,.05),Vector3(.16,.106,.127),LAVA,O,11)
			for s in [-1,1]:
				var ear=Vector3(.152*s,.097,-.018)
				peb(ear,Vector3(.058,.099,.049),RIM,-Z*.429*s,10)
				peb(ear+Z*.022,Vector3(.041,.072,.037),LAVA,-Z*.429*s,8)
				dust(Vector3(.12*s,-.043,.136),.044,HONEY)
			wand(-U*.046+Z*.119,-U*.069+Z*.243,.096,.047,CREAM,9)
			peb(-U*.069+Z*.242,Vector3(.053,.035,.039),BASALT,O,9)
		ARM_L,ARM_R:
			var s=1 if part==ARM_R else -1
			var palm=Vector3(s*.101,-.057,.121)
			wand(O,palm,.062,.056,RIM)
			peb(palm,Vector3(.06,.052,.068),LAVA,O,9)
			for k in 3:wand(palm+Z*.044+X*(k-1)*.016,palm+Z*.089+X*(k-1)*.027+U*.011,.014,.006,CREAM,5)

func _glider(part:int):
	const STORM=Color("375488")
	const SKY=Color("77d8ec")
	const PALE=Color("f7e2bf")
	match part:
		BODY:
			peb(U*.407-Z*.038,Vector3(.147,.251,.163),STORM,-X*.25,13)
			peb(U*.404+Z*.032,Vector3(.122,.204,.131),PALE,O,11)
			var path=[Vector3(0,.256,-.126),Vector3(-.189,.293,-.28),Vector3(-.304,.466,-.169),Vector3(-.263,.673,-.068),Vector3(-.395,.776,-.112)]
			sweep(path,[.087,.122,.11,.096,.044],[STORM,SKY,STORM,HONEY,SKY],Z,.93,10)
			if fine:
				for i in range(1,4):
					for k in range(-1,2):
						var p=path[i]
						var d=Vector3(-.105,.109,.061*k)
						plume(p+X*.014,p-X*.131+Z*.075*k,p+d,.047,Z,STORM if i%2 else SKY,CREAM if i==3 else AQUA,.62,5)
			for i in range(1,5):
				pearl(path[i],.134-.014*i,SKY if i%2 else HONEY,8)
			for side in [-1,1]:
				var foot=Vector3(.073*side,.051,.046)
				wand(U*.26+X*.089*side,foot,.058,.033,STORM)
				peb(foot,Vector3(.056,.045,.104),HONEY,O,8)
				wand(U*.448+X*side*.073,Vector3(.063*side,.367,.211),.039,.024,STORM)
				pearl(Vector3(.067*side,.381,.214),.031,PALE,6)
		HEAD:
			peb(O,Vector3(.201,.171,.174),STORM,O,14)
			peb(-U*.045+Z*.027,Vector3(.191,.118,.158),PALE,O,12)
			for s in [-1,1]:
				var ear=Vector3(s*.146,.107,-.014)
				pearl(ear,.096,STORM,10)
				peb(ear+Z*.066,Vector3(.061,.062,.036),SKY,O,9)
				dust(Vector3(s*.119,-.054,.146),.037,Color("b77958"))
				reed([ear,ear+U*.091+X*s*.021,ear+U*.118-X*s*.014,ear+U*.202+X*s*.034],[.014,.016,.012,.004],[HONEY,WHITE,HONEY],5)
			peb(Z*.183-U*.043,Vector3(.032,.019,.02),STORM,O,9)
			grin(Z*.177-U*.072,.036)
		ARM_L,ARM_R:
			var s=1 if part==ARM_R else -1
			var wrist=Vector3(.329*s,.126,.017)
			var corner=Vector3(.259*s,-.142,-.046)
			var ankle=Vector3(.01*s,-.306,-.091)
			var arc=Vector3(.166*s,-.017,.026)
			var nodes=[O,wrist,corner,ankle,O]
			if fine:
				for i in 3:
					var p=wrist.lerp(corner,.22+.21*i)
					plume(p,p+Vector3(.047*s,-.037,.019),p-U*.094+X*.022*s,.026,X,STORM,SKY,.55,4)
			for i in 4:
				var edge=nodes[i].lerp(nodes[i+1],.5)
				var fold=edge.lerp(arc,.55)+Z*.049
				var shade=SKY if i%2 else Color("5d94c9")
				tri(arc,nodes[i],fold,shade)
				tri(nodes[i],nodes[i+1],fold,shade.darkened(.24))
				tri(fold,nodes[i+1],arc,shade.lightened(.12))
				if fine:wand(arc+Z*.005,fold,.009,.004,CREAM,5)
				wand(nodes[i],nodes[i+1],.019,.013,STORM,5)
			reed([O,arc+Z*.021,corner+Z*.017],[.012,.019,.008],[CREAM,HONEY],5)
			pearl(wrist,.037,HONEY,7)
