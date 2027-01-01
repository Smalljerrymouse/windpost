extends "res://silversmith.gd"
## Each recipient builds with the consignment. An open working sample and a
## wax seal belong to the structure, not to the player's pickup hit targets.
const TEAL=Color("14777c")
const LAGOON=Color("298da3")
const GOLD=Color("e2aa55")
const AMBER=Color("b5682c")
const CEDAR=Color("8b4f31")
const MAHOGANY=Color("492a28")
const HONEY=Color("ffca53")
const SEA=Color("1e829c")
const GLACIER=Color("5ec5df")
const JADE=Color("24857c")
const BERRY=Color("b42e43")

func _mast(p:Vector3,h:float):
	kind(0)
	tube(p,p+U*h,.021,CEDAR,7,.014)
	kind(2)
	tube(p+U*(h-.051),p+U*h,.023,GOLD,7,.031)
	tube(p+U*h,p+U*(h+.037),.031,GOLD,7,.009)
	kind(4)
	var a=p+U*(h-.019)
	tri(a,a-U*.097,a+X*.202-U*.03,BERRY)
	tri(a-U*.092,a-U*.047+X*.071,a+X*.172-U*.126,RED)

func _hull(t:float,f:float,sign_:int)->Vector3:
	var flare=1.-.86*t*t
	return Vector3(.491*t+.039*t*f,.115+.143*t*t+.202*f,.156*sign_*flare*(.27+.73*sqrt(f)))

func _dory(k:int):
	# A jig with sprung cedar ribs, a short hull and a lap-straked bow.
	kind(0)
	for side in [-1,1]:
		var a=X*side*.226
		box(a+U*.041,Vector3(.046,.041,.169),MAHOGANY)
		for front in [-1,1]:
			var p=a+Z*front*.125
			tube(p,p+U*.16-Z*front*.048,.026,CEDAR,5)
		var edge=a+Z*.176
		kind(2)
		tube(edge+U*.025,edge+U*.058,.01,GOLD,6)
		kind(0)
	box(U*.089,Vector3(.294,.034,.05),CEDAR)
	for side in [-1,1]:
		for i in 10:
			var s=-1.+i*.2
			for f in range(4):
				var a=_hull(s,f*.25,side)
				var b=_hull(s+.2,f*.25,side)
				var c=_hull(s+.2,(f+1)*.25,side)
				var d=_hull(s,(f+1)*.25,side)
				var colour=[MAHOGANY,RED,IVORY,SEA][f]
				if i%2:colour=colour.lightened(.028)
				quad(a,b,c,d,colour)
			var l=_hull(s,1.,side)
			var q=_hull(s+.2,1.,side)
			tube(l,q,.012,GOLD,5)
			if i in [2,4,6,8]:
				tube(_hull(s,0.,side),l+U*.044,.011,AMBER,5)
				kind(2)
				tube(l+U*.031,l+U*.054,.014,SILK,5)
				kind(0)
			if i in [1,3,7,9]:
				var o=_hull(s,.629,side)
				tube(o-Z*side*.008,o+Z*side*.016,.025,BLUE,8,.022)
		var bow=X*side*.527
		tube(bow+U*.243-X*side*.034,bow+U*.508+X*side*.02,.027,BRONZE,6)
	for i in 5:
		var t=i*.32-.64
		tube(_hull(t,1.,1),_hull(t,1.,-1),.013,AMBER,5)
	for side in [-1,1]:
		var q=X*.131*side
		box(q+U*.215,Vector3(.048,.014,.115),CEDAR)
	if k==2:
		# The catch is cradled in translucent-blue ice under a short pennant.
		kind(15)
		for i in 4:
			egg(X*(-.22+i*.128)+U*.318,Vector3(.079,.066,.072),GLACIER,6,3)
		var fish=-X*.048+U*.373+Z*.086
		kind(2)
		egg(fish,Vector3(.162,.059,.049),STEEL,9,5,Z*.132)
		egg(fish+U*.018+Z*.003,Vector3(.151,.045,.047),SEA,9,4,Z*.132)
		tri(fish-X*.121,fish-X*.208+U*.047,fish-X*.234-U*.095,OPAL)
		tri(fish+U*.025,fish-X*.081+U*.094,fish-X*.124+U*.028,SEA)
		egg(fish+X*.102+U*.019+Z*.041,Vector3.ONE*.018,INK,7,4)
		egg(fish+X*.103+U*.024+Z*.054,Vector3.ONE*.006,SHINE,5,3)
		kind(0)
		_mast(X*.236+U*.321,.21)
		return
	var stem=-X*.06+U*.289
	_mast(stem,.51)
	var b=stem+U*.074
	kind(4)
	# Curved lateen sail with an ivory stripe, fastened at the masthead.
	for side in [1,-1]:
		var peak=stem+X*side*.027+U*(.476 if side==1 else .389)
		var heel=b+X*side*.031
		var tip=b+X*side*(.421 if side==1 else .337)+U*.034
		for i in 6:
			var a=heel.lerp(tip,i/6.)+Z*(.047*sin(i*PI/6.))
			var c=heel.lerp(tip,(i+1)/6.)+Z*(.047*sin((i+1)*PI/6.))
			var ink=TWILL if i==1 else (SNOW if side==1 else LAGOON)
			var mid=a.lerp(peak,.68)+Z*.043
			var end=c.lerp(peak,.68)+Z*.043
			quad(a,c,end,mid,ink)
			tri(mid,end,peak,ink.lightened(.05))
		tube(heel,tip,.009,BRONZE,4)
		tube(peak,tip,.005,SILK,4)
	kind(2)
	var o=U*.244+Z*.176-X*.114
	loop(o,X*.073,U*.073,.014,SNOW,16,5)
	for i in 4:
		var t=TAU*i/4.
		var d=X.rotated(Z,t)
		tube(o+d*.073+U.rotated(Z,t)*.02,o+d*.073-U.rotated(Z,t)*.02,.017,RED,6)
	jewel(U*.397+X*.079+Z*.082,Z,U,.037,ROSE,12,STEEL)

func _hive(k:int):
	if k==2:
		# The apiary leaves the new candles unlit while the wax cools.
		for i in 5:
			var h=.296+.184*absf(sin((i+.43)*1.61))
			var a=X*(i-2)*.139+Z*(.024+.058*(i%2))
			var b=a+U*h
			tube(a,a+U*.047,.08,BRONZE,10,.066)
			tube(a+U*.045,b,.053,HONEY if i%2 else IVORY,11)
			tube(b-U*.005,b+U*.031-X*.012,.008,INK,5)
			for q in [a+U*.14,a+U*.163]:
				tube(q,q+U*.013,.058,AMBER,9)
			egg(b+Z*.052-U*.032,Vector3(.013,.044,.007),GOLD,6,4)
		jewel(U*.151+Z*.155,Z,U,.062,SEAL,12,BRONZE)
		return
	var d=-X*.038
	for i in 4:
		var p=d+U*(.064+i*.101)
		box(p,Vector3(.267,.053,.149),CEDAR if i%2 else AMBER)
		box(p+U*.039,Vector3(.283,.012,.166),GOLD)
	box(d+U*.058+Z*.155,Vector3(.31,.019,.081),MAHOGANY)
	box(d+U*.113+Z*.151,Vector3(.117,.023,.013),INK)
	for side in [-1,1]:
		var p=d+U*.546+X*.166*side
		box(p,Vector3(.213,.033,.213),JADE,Z*(-.536*side))
		box(p+Z*.218,Vector3(.219,.022,.018),SNOW,Z*(-.536*side))
		tri(d+U*.402+X*.31*side+Z*.149,d+U*.654+Z*.149,d+U*.42+Z*.149,GOLD)
	var eye=d+U*.296+Z*.161
	kind(2)
	tube(eye,eye+Z*.02,.121,BRONZE,6,.122)
	tube(eye+Z*.02,eye+Z*.029,.101,TWILL,6)
	for i in 7:
		var q=eye+Z*.032+(X.rotated(Z,TAU*i/6.)*.054 if i<6 else O)
		tube(q,q+Z*.008,.026,HONEY if i%3 else AMBER,6)
	for side in [-1,1]:
		var b=eye+X*.214*side+U*.024*side
		egg(b,Vector3(.056,.031,.038),TWILL,7,4)
		tube(b-X*.028,b-X*.009,.034,HONEY,7)
		tube(b+X*.007,b+X*.021,.034,HONEY,7)
		egg(b+U*.037,Vector3(.024,.035,.018),SNOW,7,4,Z*.62)
		egg(b+U*.041+X*.019,Vector3(.024,.04,.022),SILK,7,4,-Z*.56)

func _rains(k:int):
	# A frozen rain sample has a wax stopper and a captive silver bubble.
	if k==2:
		for i in 3:
			var p=X*(i-1)*.213
			var h=.401 if i==1 else .307
			kind(15)
			lathe(p,[Vector3(.086,.0,.086),Vector3(.095,.03,.095),Vector3(.092,h-.076,.092),
				Vector3(.045,h-.021,.045),Vector3(.046,h,.046)],[SEA,GLACIER,SNOW,GLACIER],10)
			kind(2)
			tube(p+U*h,p+U*(h+.051),.045,AMBER,9,.053)
			tube(p+U*(h-.036),p+U*h,.061,BERRY,11)
			loop(p+U*.127,X*.095,Z*.095,.008,GOLD,10,4)
			egg(p+U*(h-.13)+Z*.09,Vector3.ONE*.021,SNOW,6,4)
			egg(p+U*(h-.18)+Z*.087+X*.036,Vector3.ONE*.012,SHINE,6,4)
		kind(0)
		for side in [-1,1]:
			box(U*.049+Z*.099*side,Vector3(.361,.047,.015),CEDAR)
		return
	for x in [-.352,-.039,.311]:
		var p=X*x
		var h=.594 if x<0. else .362
		tube(p,p+U*h,.027,CEDAR,6)
		tube(p+U*(h-.069),p+U*(h+.043),.031,GOLD,7)
	for i in 2:
		var a=Vector3(-.423+i*.258,.649-.262*i,.048)
		var b=a+Vector3(.531,-.104,.023)
		for side in [-1,1]:
			quad(a-Z*.011,b-Z*.011,b+Z*side*.096+U*.045,a+Z*side*.096+U*.045,TEAL)
			tube(a+Z*side*.096+U*.046,b+Z*side*.096+U*.046,.016,GOLD,7)
		quad(a+U*.036+Z*.066,b+U*.036+Z*.066,b+U*.036-Z*.066,a+U*.036-Z*.066,OPAL)
		for t in [0.,.044,.135]:
			var q=b+U*(.021-t)
			egg(q,Vector3(.018,.039,.018),GLACIER,6,4)
	var bowl=Vector3(.29,0.,.057)
	tube(bowl,bowl+U*.157,.08,BLUE,11,.147)
	tube(bowl+U*.132,bowl+U*.168,.141,GOLD,11,.156)
	tube(bowl+U*.164,bowl+U*.171,.139,OPAL,11)
	for i in range(5):
		var t=TAU*i/5.
		var p=-X*.275+U*.022
		leaf(p,p+U*(.183+.067*cos(t))+X*.145*sin(t)+Z*.103*cos(t),.039,.018,JADE,Z)

func _whales(k:int):
	if k==2:
		# A tiny ice cellar, its round entrance cut under a double arch.
		lathe(O,[Vector3(.283,0.,.165),Vector3(.282,.106,.165),Vector3(.257,.19,.151),
			Vector3(.203,.27,.124),Vector3(.121,.331,.074),Vector3(.039,.342,.038)],
			[STEEL,SNOW,SHINE,STEEL.lightened(.43),SHINE],14)
		for d in [Vector3(.281,.106,.164),Vector3(.257,.19,.15),Vector3(.203,.27,.12)]:
			loop(U*d.y,X*d.x,Z*d.z,.009,STEEL,14,4)
		tube(U*.061+Z*.07,U*.061+Z*.214,.095,DARK,12)
		for side in [-1,1]:
			box(U*.034+Z*.182+X*.111*side,Vector3(.025,.041,.052),SHINE)
		for i in 9:
			var a=(i+.5)*PI/9.
			var p=U*.056+Z*.185+X.rotated(Z,a)*.112
			box(p,Vector3(.034,.022,.053),STEEL if i%2 else GLACIER,Z*a)
		return
	var pivot=Vector3(-.068,.443,.032)
	for i in 3:
		var base=X.rotated(U,TAU*i/3.)*Vector3(.318,0.,.163)+Z*.037
		tube(base,pivot,.026,CEDAR,6,.031)
		tube(base,base.lerp(pivot,.147),.033,GOLD,6)
	loop(pivot-U*.269,X*.198,Z*.103,.01,BRONZE,12,4)
	var o=pivot+U*.066
	var axis=Vector3(.908,.376,.141).normalized()
	var rim=o+axis*.39
	kind(2)
	tube(o-axis*.331,o-axis*.21,.041,DARK,10,.064)
	tube(o-axis*.239,o+axis*.096,.067,GOLD,10,.089)
	tube(o+axis*.081,rim,.092,TWILL,12,.124)
	tube(rim-axis*.051,rim,.131,GOLD,12)
	kind(15)
	tube(rim,rim+axis*.016,.109,OPAL,12,.081)
	kind(2)
	egg(rim+axis*.016+U*.037,Vector3.ONE*.016,SHINE,6,4)
	tube(pivot-Z*.08,pivot+Z*.086,.066,BRONZE,12)
	jewel(pivot+Z*.091,Z,U,.048,ROSE,12,STEEL)
	for i in 4:
		var b=o-axis*(.25-i*.086)
		tube(b,b+axis*.02,.081 if i<=1 else .093,BRONZE,9)
	# Carved whale flukes frame the brass eyepiece.
	var tail=X*.234+U*.089+Z*.127
	tube(tail-U*.084,tail,.033,SEA,8,.048)
	for side in [-1,1]:
		leaf(tail,tail+X*.119*side+U*.068,.034,.017,SEA,Z)

func _lamps(k:int):
	if k==2:
		box(U*.136,Vector3(.278,.123,.135),TWILL)
		box(U*.259,Vector3(.292,.039,.147),BERRY)
		panel(U*.144+Z*.136,X*.219,U*.085,HIDE)
		for side in [-1,1]:
			box(U*.134+X*.196*side+Z*.144,Vector3(.023,.134,.012),BRONZE)
			box(U*.201+X*.196*side+Z*.157,Vector3(.032,.035,.008),GOLD)
		loop(U*.346,X*.084,U*.069,.017,STEEL,12,5)
		egg(U*.139+Z*.148,Vector3(.085,.085,.014),IVORY)
		for i in 2:
			box(U*.139+Z*(.161+i*.004),Vector3(.016,.058,.006),TEAL,Z*PI*.5*i)
		return
	var d=U*.325
	kind(2)
	lathe(O,[Vector3(.171,.0,.144),Vector3(.211,.05,.184),Vector3(.165,.094,.128),
		Vector3(.187,.149,.151)],[TWILL,BRONZE,BLUE],8)
	lathe(O,[Vector3(.246,.489,.164),Vector3(.189,.55,.122),Vector3(.073,.612,.059),
		Vector3(.036,.658,.03)],[BRONZE,BLUE,TWILL],8)
	loop(U*.685,X*.061,U*.076,.011,GOLD,12,5)
	kind(15)
	lathe(O,[Vector3(.156,.15,.141),Vector3(.18,.396,.151),Vector3(.162,.51,.14)],[HONEY,IVORY],8)
	kind(2)
	for i in 8:
		var dir=X.rotated(U,TAU*i/8.)*Vector3(1.,1.,.86)
		tube(dir*.156+U*.134,dir*.183+U*.508,.009,BRONZE,5)
	for side in [-1,1]:
		var root_=d+X*.134*side+Z*.08
		for i in 4:
			var end=d+X*(.51-i*.052)*side+Z*.04+U*(.158-i*.109)
			leaf(root_-U*.018*i,end,.05,.014,SHINE if i%2 else STEEL,Z)
		tube(root_,d+X*.429*side+U*.102+Z*.07,.013,GOLD,6)
	jewel(d+Z*.165,Z,U,.064,ROSE,12,STEEL)

func _summit(k:int):
	if k==2:
		# A hand-shaped snow frog. The same low belly, wide-set eyes and
		# slung satchel as the courier climbing toward this post office.
		kind(0)
		egg(U*.19,Vector3(.186,.187,.144),SNOW,10,7)
		egg(U*.339,Vector3(.131,.131,.12),SNOW,9,6)
		egg(U*.178+Z*.058,Vector3(.145,.133,.092),IVORY,10,6)
		for side in [-1,1]:
			egg(U*.381+Z*.097+X*.067*side,Vector3(.041,.039,.022),JADE,8,5)
			egg(U*.379+Z*.115+X*.065*side,Vector3.ONE*.02,INK,8,4)
			egg(U*.033+X*.116*side+Z*.067,Vector3(.079,.041,.091),STEEL,8,4)
			egg(U*.184+X*.183*side,Vector3(.048,.1,.052),SNOW,8,5,Z*.326*side)
		var grin=U*.317+Z*.116
		for side in [-1,1]:tube(grin,grin+X*.04*side+U*.005,.005,INK,5)
		var prev=U*.111+X*.164
		for i in 8:
			var t=(i+1)*PI/8.
			var q=U*(.12+.178*(i+1)/8.)+X*cos(t)*.173+Z*sin(t)*.152
			tube(prev,q,.017,BERRY,5)
			prev=q
		box(U*.148+X*.172+Z*.07,Vector3(.051,.065,.064),BERRY)
		jewel(U*.148+X*.177+Z*.134,Z,U,.029,SEAL,8,BRONZE)
		return
	kind(2)
	lathe(O,[Vector3(.171,.004,.141),Vector3(.203,.073,.181),Vector3(.151,.101,.142),
		Vector3(.151,.511,.142),Vector3(.176,.556,.155),Vector3(.202,.609,.179),
		Vector3(.095,.681,.081),Vector3(.03,.701,.026)],[TWILL,BRONZE,BERRY,RED,GOLD,BERRY,BRONZE],12)
	band(U*.106,U*.153,X,Z*.937,.152,.153,BRAID,5,4)
	box(U*.466+Z*.144,Vector3(.136,.05,.025),BRONZE)
	box(U*.463+Z*.171,Vector3(.11,.022,.011),INK)
	panel(U*.312+Z*.144,X*.089,U*.062,VELLUM)
	var m=U*.486+Z*.192
	panel(m,X*.084,U*.038,VELLUM)
	tri(m-X*.084+U*.038+Z*.002,m+X*.084+U*.038+Z*.002,m-U*.015+Z*.003,GOLD)
	jewel(U*.31+Z*.148,Z,U,.043,SEAL,12,STEEL)
	for side in [-1,1]:
		var a=U*.362+X*.137*side
		for i in 3:
			leaf(a-U*(i*.026),a+X*side*(.203-.031*i)+U*(.131-.074*i),.043,.017,SHINE,Z)
	egg(U*.742,Vector3(.045,.059,.045),GOLD,8,4)

func _fresnel(k:int):
	if k==2:
		for side in [-1,1]:
			var a=X*.142*side
			lathe(a,[Vector3(.079,.014,.071),Vector3(.147,.132,.123),
				Vector3(.125,.213,.099),Vector3(.083,.26,.073)],[JADE,Color("8fa748"),IVORY],9)
			tube(a+U*.259,a+U*.269,.061,STEEL,9)
			var b=a+U*.367+X*.021*side
			tube(a+U*.258,b,.011,BERRY,6)
			tube(b,b+X*.056*side+U*.034,.012,BERRY,6)
			for i in 3:
				leaf(a+U*.24,a+X*(.202-.035*i)*side+U*(.282+i*.047),.03,.009,JADE,Z)
		kind(15)
		for i in 4:
			box(X*(i-1.53)*.101+U*.043+Z*.129,Vector3.ONE*.04,GLACIER,Vector3(.05*i,.46*i,.23*i))
		return
	lathe(O,[Vector3(.19,.0,.17),Vector3(.185,.05,.16),Vector3(.157,.157,.14),
		Vector3(.142,.211,.126),Vector3(.126,.331,.119),Vector3(.108,.414,.103),
		Vector3(.207,.426,.158),Vector3(.209,.46,.159)],[TWILL,IVORY,RED,SNOW,RED,TWILL,BRONZE],10)
	box(U*.086+Z*.166,Vector3(.037,.066,.019),BLUE)
	kind(2)
	for i in 8:
		var a=X.rotated(U,TAU*i/8.)*Vector3(.197,0.,.146)
		tube(a+U*.452,a+U*.563,.007,STEEL,5)
	loop(U*.555,X*.199,Z*.153,.009,SNOW,12,4)
	tube(U*.46,U*.645,.093,HONEY,10)
	for i in 6:
		var a=U*(.472+i*.029)
		tube(a,a+U*.018,.123,IVORY if i%2 else HONEY,11,.096)
	lathe(O,[Vector3(.149,.642,.131),Vector3(.159,.672,.144),
		Vector3(.032,.741,.032)],[TWILL,RED],11)
	tube(U*.737,U*.801,.018,GOLD,7,.009)
	for side in [-1,1]:
		var a=U*.214+X*.121*side
		tube(a,a+Z*.088,.033,BRONZE,8)
		tube(a+Z*.087,a+Z*.094,.021,INK,8)
		var gull=X*.29*side+U*(.248+.045*side)
		tube(X*.119*side+U*.131,gull,.009,BRONZE,4)
		for sign_ in [-1,1]:
			leaf(gull,gull+X*.124*sign_+U*(.071+.026*side*sign_),.025,.006,SNOW,Z)

func _well(k:int):
	if k==2:
		lathe(O,[Vector3(.092,.011,.083),Vector3(.147,.096,.134),Vector3(.171,.229,.143),
			Vector3(.124,.317,.102),Vector3(.074,.347,.071),Vector3(.075,.418,.072),
			Vector3(.101,.431,.099)],[AMBER,Color("b35132"),CEDAR,AMBER,IVORY,TEAL],12)
		tube(U*.431,U*.436,.079,OPAL,12)
		kind(2)
		band(U*.155,U*.205,X,Z*.85,.166,.172,ACANTHUS,5,4)
		for side in [-1,1]:
			loop(U*.307+X*.164*side,X*.079,U*.092,.023,AMBER,12,6)
		for i in 2:
			var p=X*(.256 if i==0 else -.209)+Z*.079
			tube(p,p+U*.093,.052,BLUE,9,.077)
			tube(p+U*.09,p+U*.104,.078,IVORY,9)
			tube(p+U*.104,p+U*.107,.064,OPAL,9)
		return
	var p=U*.519
	for side in [-1,1]:
		var a=X*.245*side
		tube(a,a+U*.688,.033,CEDAR,7)
		tube(a+U*.623,a+U*.669,.043,GOLD,7)
		box(p+U*.14+X*.169*side,Vector3(.211,.024,.164),AMBER,-Z*.335*side)
	for i in 2:
		for b in 11:
			var t=TAU*(b+i*.5)/11.
			box(X.rotated(U,t)*Vector3(.187,0.,.156)+U*(.051+i*.093),Vector3(.052,.047,.053),SILK if b%3 else BRONZE,U*t)
	tube(U*.133,U*.151,.139,OPAL,11)
	tube(p-X*.347,p+X*.33,.033,CEDAR,8)
	tube(p-X*.113,p+X*.084,.052,MAHOGANY,9)
	for i in 7:
		var a=p-X*.098+X*i*.026
		tube(a,a+X*.017,.058,GOLD if i%2 else SILK,8)
	tube(p+X*.34,p+X*.357-U*.116,.016,BRONZE,6)
	tube(p+X*.347-U*.116,p+X*.439-U*.116,.028,TWILL,6)
	var q=U*.274+Z*.054
	tube(p+Z*.056,q+U*.061,.009,GOLD,6)
	tube(q-U*.07,q+U*.042,.057,CEDAR,8,.083)
	tube(q+U*.027,q+U*.045,.086,STEEL,8)
	tube(q+U*.045,q+U*.051,.067,OPAL,8)
	loop(q+U*.045,X*.084,U*.055,.008,STEEL,12,4)

func _nursery(k:int):
	box(U*.047,Vector3(.334,.04,.17),CEDAR)
	for side in [-1,1]:
		box(U*.073+Z*.163*side,Vector3(.369,.061,.022),TEAL)
		for sign_ in [-1,1]:
			tube(X*.333*side+Z*.153*sign_,X*.333*side+Z*.153*sign_+U*.143,.022,BRONZE,6)
	if k==2:
		for i in 3:
			var d=Vector3(.211*(i-1),.089,0.)
			kind(15)
			tube(d,d+U*.171,.091,GLACIER,10,.088)
			tube(d+U*.17,d+U*.215,.089,OPAL,10,.064)
			kind(0)
			tube(d+U*.212,d+U*.255,.071,AMBER,9)
			for a in 6:
				egg(d+X*.041*cos(a*2.42)+Z*.085+U*(.066+.014*a),Vector3.ONE*.015,HONEY if a%2 else IVORY,5,3)
		return
	for i in 3:
		var h=.43 if i==1 else .263+.057*i
		var p=X*.194*(i-1)+U*.071+Z*(.112-.174*(i%2))
		var q=p+U*h
		egg(p-Z*.04,Vector3(.139,.086,.078),JADE,7,4)
		tube(p+U*.039,q,.056,SILK,8,.028)
		var width=.182 if i==1 else .12
		tube(q-U*.064,q-U*.047,.057,IVORY,8,.023)
		lathe(q,[Vector3(.062,-.029,.063),Vector3(width,.018,width*.93),Vector3(width*.901,.042,width*.78),
			Vector3(width*.636,.097,width*.62),Vector3(width*.251,.119,width*.283)],
			[IVORY,BERRY,RED if i!=2 else HONEY,AMBER],9)
		for b in 6:
			var a=TAU*b/6.+.113
			var spot=q+X.rotated(U,a)*Vector3(width*.753,.0,width*.708)+U*.072
			egg(spot,Vector3(.025,.019,.023),IVORY,6,3)
	for side in [-1,1]:
		var p=X*.321*side+U*.129
		for i in 3:
			leaf(p,p+X*side*(.166-.069*i)+U*(.063+.064*i),.029,.012,JADE,Z)

func _kiln(k:int):
	if k==2:
		tube(O,U*.075,.197,TWILL,12,.226)
		kind(2)
		tube(U*.051,U*.089,.224,BRONZE,11)
		kind(15)
		var b=U*.081
		lathe(b,[Vector3(.106,.001,.106),Vector3(.171,.079,.153),
			Vector3(.138,.293,.137),Vector3(.026,.432,.03)],[SEA,GLACIER,SHINE],6)
		for side in [-1,1]:
			var base=X*.138*side+U*.063
			var end=base+X*.084*side+U*.186
			tube(base,end,.071,OPAL,5,.062)
			tube(end,end+X*.039*side+U*.069,.062,SHINE,5,.006)
		kind(2)
		band(U*.06,U*.082,X,Z,.227,.227,BRAID,5,4)
		jewel(U*.073+Z*.228,Z,U,.036,ROSE,12,STEEL)
		return
	lathe(O,[Vector3(.271,.014,.171),Vector3(.283,.115,.167),Vector3(.244,.327,.153),
		Vector3(.191,.418,.134),Vector3(.12,.482,.103)],[MAHOGANY,CEDAR,AMBER,CEDAR],11)
	kind(2)
	for i in range(3):
		var h=.079+i*.131
		loop(U*h,X*(.285-.021*i),Z*(.173-.009*i),.012,BRONZE,12,4)
	var door=U*.153+Z*.171
	tube(door,door+Z*.024,.134,BRONZE,10)
	tube(door+Z*.023,door+Z*.034,.11,INK,10)
	for i in 5:
		var a=door+X*(i-2)*.035+Z*.039
		var span=.068-.014*absf(i-2)
		tube(a-U*span,a+U*span,.011,HONEY if i%2 else BERRY,6)
	for side in [-1,1]:
		var a=U*.354+X*.131*side
		var b=a+X*.093*side+U*.133
		var c=b+U*(.151+.086*side)
		tube(a,b,.063,TWILL,8)
		tube(b,c,.064,BLUE,8)
		egg(b,Vector3.ONE*.073,BRONZE,8,5)
		tube(c-U*.039,c,.078,GOLD,8)
		tube(c,c+U*.005,.057,INK,8)
	tube(U*.481,U*.561,.086,BERRY,10,.042)
	egg(U*.551,Vector3(.076,.022,.074),GOLD,10,4)

func _clouds(k:int):
	if k==2:
		tube(O,U*.063,.181,BLUE,12,.198)
		tube(U*.059,U*.08,.199,GOLD,12)
		kind(15)
		for i in 6:
			var d=X*(i-2.5)*.093+U*(.238-.019*pow(i-2.5,2.))+Z*(.036*(i%2))
			var w=.153-.026*absf(i-3)
			egg(d,Vector3(w*1.185,w,w*.974),SHINE if i%2 else GLACIER,8,6)
		for i in range(-2,3):
			var q=X*i*.081+Z*.088+U*.136
			tube(q,q-U*(.073+.035*(i%2)),.027,OPAL,5,.003)
		return
	tube(O,U*.064,.192,TWILL,10,.149)
	tube(U*.062,U*.143,.142,BRONZE,10,.026)
	tube(U*.126,U*.722,.019,STEEL,7)
	kind(2)
	loop(U*.271,X*.263,Z*.163,.011,GOLD,12,5)
	for side in [-1,1]:
		var a=U*.273+X*.263*side
		tube(a,a-X*.263*side,.011,STEEL,6)
		egg(a,Vector3(.034,.054,.038),BERRY if side>0 else OPAL,7,4)
	var axis=U*.512
	tube(axis-X*.353,axis+X*.336,.014,BRONZE,6)
	tube(axis+X*.245,axis+X*.426,.076,GOLD,4,.003)
	for side in [-1,1]:
		for i in 3:
			var a=axis-X*(.113+i*.074)
			var b=a-X*.107+U*side*.116
			quad(a-X*.071,b-X*.071,b,a,TEAL if i%2 else BERRY)
	tube(axis-U*.094,axis+U*.112,.031,TWILL,8)
	egg(U*.717,Vector3(.041,.058,.041),GOLD,8,5)
	for side in [-1,1]:
		leaf(axis,axis+X*.132*side+U*.149,.045,.017,SHINE,Z)

func emblem(zone:int,k:int)->ArrayMesh:
	kind(0)
	match zone:
		0:_dory(k)
		1:_hive(k)
		2:_rains(k)
		3:_whales(k)
		4:_lamps(k)
		5:_summit(k)
		6:_fresnel(k)
		7:_well(k)
		8:_nursery(k)
		9:_kiln(k)
		10:_clouds(k)
	return metalwork()

func glass()->ArrayMesh:
	# The bell array hangs from this pivot. Each fluted skirt hides the
	# dark mouth and a separate brass clapper on a length of red silken line.
	kind(2)
	tube(O,-U*.051,.024,BRONZE,8)
	loop(-U*.068,X*.039,U*.051,.008,GOLD,12,4)
	var y=-U*.112
	lathe(y,[Vector3(.223,-.111,.151),Vector3(.234,-.072,.155),
		Vector3(.214,-.07,.142),Vector3(.123,-.016,.084),Vector3(.031,.014,.025)],[RIM,STEEL,RED,GOLD],16)
	band(y-U*.112,y-U*.077,X,Z*.67,.226,.236,ACANTHUS,6,4)
	for i in 8:
		var t=TAU*i/8.
		var d=X*cos(t)+Z*.67*sin(t)
		tube(y+d*.043+U*.014,y+d*.223-U*.068,.008,STEEL,5)
	var origin=y-U*.099
	for i in range(-2,3):
		var a=origin+X*i*.077+Z*(.067-.014*i*i)
		var b=a-U*(.166+.042*(i%2))
		var q=b-U*(.309-.041*absf(i))
		tube(a,b,.006,BERRY,5)
		tube(b+U*.015,b-U*.034,.015,STEEL,8,.028)
		kind(15)
		var dye=GLACIER if (i&1)==0 else Color("6698df")
		lathe(q,[Vector3(.037,.014,.037),Vector3(.032,.046,.032),
			Vector3(.026,b.y-q.y-.047,.026),Vector3(.026,b.y-q.y-.02,.026)],
			[dye.darkened(.29),dye,dye.lightened(.23)],9)
		kind(2)
		loop(q+U*.049,X*.033,Z*.033,.003,SHINE,9,3)
		loop(b-U*.027,X*.028,Z*.028,.003,STEEL,9,3)
		tube(q-U*.004,q+U*.022,.037,GOLD,10,.037)
		tube(q-U*.007,q,.032,INK,9)
		tube(q-U*.035,q,.004,SHINE,5)
		egg(q-U*.033,Vector3.ONE*.01,GOLD,6,4)
		for off in [-1,1]:
			tube(q+U*.057+Z*.029+X*.009*off,b-U*.055+Z*.026+X*.009*off,.002,SHINE,3)
		if i==0:
			tube(q-U*.032,q-U*.135,.006,RED,5)
			jewel(q-U*.128+Z*.007,Z,U,.044,ROSE,12,STEEL,.2)
			var end=q-U*.15
			kind(4)
			quad(end-X*.036,end+X*.027,end+X*.013-U*.061,end-X*.043-U*.097,RED)
			kind(2)
	jewel(y-U*.081+Z*.169,Z,U,.039,SEAL,12,STEEL)
	return metalwork()
