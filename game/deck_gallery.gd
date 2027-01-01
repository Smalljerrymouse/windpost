extends "res://deck_fittings.gd"
## Brass gallery below the promenade. Local functions use world coordinates to
## share an origin with the ocean, the descending steps and the collision map.
const Deck=preload("res://deck.gd")
const A=Deck.STAIR_HEAD
const B=Deck.STAIR_FOOT
const R=Deck.STAIR_X
const F=Deck.GALLERY_Y
const J=Deck.GALLERY_MIN
const K=Deck.GALLERY_MAX
const W=Deck.GALLERY_X
const NIGHT=Color("0c2b43")
const DEEP=Color("183e51")
const GLAZE=Color("22616c")
const MINT=Color("63e5d2")
const TONIC=Color("ffe295")
const AO=Color("5e3529")
const CLARET=Color("ac393c")
const RUG=Color("be523f")
const STONE=Color("f2dfba")
const LAMP=Color("fff2bd")

func entering(r):
	# Sweep the central carpet down, while two flights climb the side decks.
	var n=26
	for i in n:
		var z=lerpf(A,B,float(i)/n)
		var z1=lerpf(A,B,float(i+1)/n)
		var y=r.stair_height((z+z1)*.5)
		var p=Vector3(0,y,(z+z1)*.5)
		var step=z1-z
		surface(p,2.*R,step+.003,Color("dec595"))
		surface(p+U*.008,3.673,step+.003,RUG)
		var front=Vector3(0,y,z)
		band(front-X*R,front+X*R,front+X*R+U*.181,front-X*R+U*.181,Color("8d522f"),STONE)
		band(front-X*1.836+Z*.008,front+X*1.836+Z*.008,front+X*1.836+Z*.008+U*.178,front-X*1.836+Z*.008+U*.178,Color("6f2431"),CLARET)
		var edge=p+Z*(step*.5-.028)+U*.012
		surface(edge,2.*R,.054,BRASS)
		for side in [-1,1]:
			surface(p+X*side*1.697+U*.013,.083,step+.003,TONIC)
			surface(p+X*side*1.558+U*.013,.025,step+.003,PEARL)
			if i%3==0: surface(p+X*side*2.364+U*.017,.356,.063,LAMP)
	# The landing bulkhead spans the space between the upper cabin and the
	# lower ceiling. It carries the same compass as the other entrance.
	var lintel=Vector3(0,.877,13.702)
	box(lintel,Vector3(5.98,2.747,.174),DEEP)
	for h in [-.34,.015,1.805,2.218]:
		box(Vector3(0,h,13.586),Vector3(5.89,.136,.128),BRASS)
	var clockface=Vector3(0,.949,13.572)
	pole(clockface,clockface-Z*.166,.838,.768,BRASS,22)
	pole(clockface-Z*.161,clockface-Z*.174,.681,.679,NIGHT,22)
	rosette(clockface-Z*.19,X*.582,U*.582,[RIM,IVORY])
	for s in [-1,1]:
		for k in 3:
			var v=clockface+X*s*.991-U*(.203*k)-Z*.114
			quad(v,v+U*.126,v+X*s*(1.572-.298*k)+U*.365,v+X*s*(1.298-.284*k)+U*.164,PEARL)
	var origin=Vector3(0,0,A)
	var dest=Vector3(0,F,B)
	for side in [-1,1]:
		var x=side*R
		var base=origin+X*x
		var tail=dest+X*x
		var limits=[A,8.0,13.6,B]
		for i in range(1,limits.size()):
			var a=limits[i-1]
			var b=limits[i]
			var lo=Vector3(x,r.stair_height(a)-.181,a)
			var low=Vector3(x,r.stair_height(b)-.181,b)
			var h=Vector3(x,r._level(0,a)+.036,a)
			var high=Vector3(x,r._level(0,b)+.036,b)
			band(lo,low,high,h,DEEP,GLAZE)
			quad(h,high,high+X*side*.236,h+X*side*.236,STONE)
			pole(h,high,.063,.061,BRASS,6,false)
			if i!=3: rail(h+X*side*.14,high+X*side*.14,true,1.033)
		for y in [.09,.613,.975]:
			var off=U*y-X*side*.102
			pole(base+off,tail+off,.037 if y<.9 else .071,.037 if y<.9 else .071,BRASS if y<.9 else RIM,7)
		for j in range(1,8):
			var p=base.lerp(tail,j/7.)-X*side*.113
			pole(p-U*.093,p+U*.942,.054,.046,PEARL,7,false)
			pole(p+U*.711,p+U*.861,.062,.062,BRASS,7)
			if j%2==0:
				octa(p+U*1.167,Vector3(.124,.193,.131),LAMP)
				pole(p+U*1.027,p+U*1.094,.135,.106,BRASS,7)
		# Pilasters and a lit sign at the upper mouth.
		var q=base+X*side*.136
		pole(q,q+U*.31,.334,.311,INK,10)
		pole(q+U*.292,q+U*.441,.32,.276,BRASS,10)
		pole(q+U*.431,q+U*2.761,.233,.202,IVORY,12)
		pole(q+U*2.672,q+U*2.832,.279,.297,BRASS,12)
		pole(q+U*2.826,q+U*3.315,.241,.253,INK,10)
		pole(q+U*3.271,q+U*3.438,.341,.236,BRASS,10)
		stone(q+U*3.659,Vector3(.245,.277,.242),LAMP,9)
		for a in [-1,1]:
			var j=q+Z*.233*a
			pole(j+U*.531,j+U*2.593,.023,.021,RIM,6)
		var target=q-X*side*1.037+U*2.971
		for k in 3:
			var v=target-U*.088*k
			quad(v,v-X*side*.601+U*.089,v-X*side*.608+U*.161,v+U*.059,TONIC)
	box(origin+U*2.968,Vector3(6.08,.171,.513),BRASS)
	box(origin+U*3.161,Vector3(5.915,.411,.418),INK)
	box(origin+U*3.39,Vector3(6.02,.091,.467),RIM)
	var arch=origin+U*3.38
	hoop(arch,X*2.932,U*.851,.095,BRASS,20,0.,PI)
	for j in range(1,10):
		var t=PI*j/10.
		var p=arch+Vector3(2.932*cos(t),.851*sin(t),0)
		pole(p,Vector3(p.x,3.391,A),.026,.023,BRASS,5,false)
	var title=origin+U*3.13-Z*.227
	rounded(title,3.533,.731,.139,.062,BRASS)
	rounded(title-Z*.041,3.443,.647,.134,.061,NIGHT)
	for s in [-1,1]:
		var q=title+X*s*1.421-Z*.136
		rosette(q,X*.184,U*.184,[TONIC,RIM],4)
		pole(q+Z*.287,q+Z*.318,.157,.146,LAGOON,10)
	var crest=origin+U*3.879-Z*.096
	pole(crest+Z*.111,crest-Z*.061,.569,.534,BRASS,24)
	pole(crest-Z*.06,crest-Z*.087,.469,.456,NIGHT,24)
	icon_cup(crest-Z*.098,-1.,.68)
	# Compass-rose wayfinding. Two brass emblems are visible from spawn.
	for sign_x in [-1,1]:
		var p=Vector3(2.586*sign_x,.028,-.198)
		disk(p,.472,.461,NIGHT,28)
		orbit(p+U*.003,X*.472,Z*.461,.919,BRASS,28)
		var q=p+U*.007
		var prev=vertices.size()
		icon_cup(Vector3.ZERO,1,.479)
		for j in range(prev,vertices.size()):
			var v=vertices[j]
			vertices[j]=q+Vector3(v.x,v.z,-v.y)
		for j in range(3):
			var tip=q+Z*(.806+j*.261)
			for s in [-1,1]:
				quad(tip,tip-Z*.12,tip-Z*.32+X*.284*s,tip-Z*.203+X*.284*s,TONIC)
	for j in range(3):
		var p=Vector3(0,.031,4.127+.316*j)
		for s in [-1,1]:
			quad(p,p-Z*.108,p-Z*.337+X*.339*s,p-Z*.226+X*.339*s,IVORY)

func icon_cup(p:Vector3,f:float,size:float):
	var d=X*size
	var v=U*size
	var a=p+Z*f*.009
	quad(p-d*.202+v*.224,p+d*.202+v*.224,p+d*.111-v*.085,p-d*.111-v*.085,TONIC)
	quad(a-d*.231+v*.247,a+d*.231+v*.247,a+d*.227+v*.204,a-d*.227+v*.204,BRASS)
	for s in [-1,1]:
		var b=p+d*s*.196+v*.099
		orbit(b,d*.123,v*.101,.673,RIM,12)
	quad(p-d*.041,p+d*.041,p+d*.041-v*.236,p-d*.041-v*.236,RIM)
	quad(p-d*.111-v*.196,p+d*.111-v*.196,p+d*.179-v*.264,p-d*.179-v*.264,TONIC)
	rosette(a+v*.086,d*.099,v*.103,[BRASS,CLARET],4)

func pool_letter():
	# Sealed floating invitation. The book unlock happens when anyone wades in.
	var p=Vector3.ZERO
	rounded(p,.834,.087,.553,.072,Color("fcbb59"),3)
	rounded(p+U*.043,.801,.042,.527,.044,IVORY,3)
	var cap=p+U*.066
	tri(cap-X*.384-Z*.236,cap+X*.384-Z*.236,cap+Z*.109,Color("f3c587"))
	tri(cap-X*.382-Z*.24+U*.002,cap+X*.381-Z*.24+U*.002,cap+Z*.065+U*.002,Color("fff6d8"))
	for s in [-1,1]:
		pole(cap+X*.381*s-Z*.219,cap+Z*.074,.011,.01,WOOD,5,false)
		pole(cap+X*.381*s+Z*.232,cap+X*.097*s+Z*.014,.007,.006,Color("d5a565"),4,false)
		pole(X*.372*s-U*.008-Z*.26,X*.372*s-U*.008+Z*.26,.035,.035,ROSE,5,false)
	pole(cap+Z*.052,cap+Z*.052+U*.043,.113,.101,ROSE,12)
	rosette(cap+Z*.052+U*.046,X*.074,Z*.074,[RIM,IVORY],4)

func salon_floor():
	var center=Vector3(0,F,(J+K)*.5)
	var depth=K-J
	surface(center,2.*W,depth,Color("ac664b"))
	var counts=14
	for k in range(counts):
		for i in 12:
			var q=Vector3(-W+W/6.*(i+.5),F+.004,J+depth/counts*(k+.5))
			var hue=Color("ce9163") if (i+k)%2==0 else Color("d59768")
			surface(q,W/6.-.024,depth/counts-.024,hue)
	var o=Vector3(0,F+.022,-3.41)
	var rug=Color("267d80")
	medallion(o,4.621,rug,TONIC)
	for s in [-1,1]:
		var aisle=Vector3(5.826*s,F+.012,4.25)
		surface(aisle,3.347,24.118,INK)
		surface(aisle+U*.001,3.169,24.116,rug)
		for j in [-1,1]:
			surface(aisle+X*1.473*j+U*.003,.072,24.118,TONIC)
			surface(aisle+X*1.369*j+U*.003,.037,24.119,IVORY)
		for i in 13:
			var k=aisle+Z*(i-6)*1.734+U*.004
			rosette(k,X*.24,Z*.459,[GLAZE,LAGOON],4)
		for a in [-1,1]:
			var q=Vector3(s*8.45,F+.014,8.97 if a>0 else -2.115)
			disk(q,2.214,2.214,MOCHA,36)
			orbit(q+U*.002,X*2.108,Z*2.108,.965,BRASS,36)
			orbit(q+U*.003,X*1.879,Z*1.879,.978,RIM,36)
		var chase=Vector3(0,F+.017,16.945 if s>0 else -8.195)
		surface(chase,23.864,3.478,INK)
		surface(chase+U*.002,23.658,3.274,Color("a93d37"))
		for k in [-1,1]:
			surface(chase+Z*1.491*k+U*.005,23.714,.074,TONIC)
			surface(chase+Z*1.379*k+U*.005,23.616,.024,IVORY)
		for j in 4:
			var p=chase+X*(j-1.5)*5.878+U*.007
			orbit(p,X*.898,Z*.898,.93,BRASS,24)
			rosette(p+U*.003,X*.821,Z*.821,[BRASS,TONIC])
	var wall=Vector3(0,F,3.327)
	disk(wall+U*.018,2.021,2.021,INK,36)
	orbit(wall+U*.019,X*1.977,Z*1.977,.962,RIM,36)
	orbit(wall+U*.022,X*1.729,Z*1.729,.979,BRASS,36)

func architecture(glass):
	# Open centre under the stairwell and a standing-height landing.
	var h=4.22
	var top=F+h
	var depth=K-J
	var center=Vector3(0,F,(J+K)*.5)
	for d in [[J,A],[B,K]]:
		var p=Vector3(0,top,(d[0]+d[1])*.5)
		surface(p,W*2.,d[1]-d[0],DEEP)
	for s in [-1,1]:
		var q=Vector3((R+W)*.5*s,top,(A+B)*.5)
		surface(q,W-R,B-A,DEEP)
		# Timber enclosure around the stair. Large panels face each side aisle.
		var a=Vector3((R+.111)*s,F+.5*h,(A+B)*.5)
		box(a,Vector3(.218,h,B-A),DEEP)
		for k in [0.118,.779,3.487,4.016]:
			box(a+U*(k-.5*h),Vector3(.299,.115,B-A+.071),BRASS if k<4. else STONE)
		for k in [0.,.49,1.]:
			var pt=Vector3(s*(R+.126),F,lerpf(A,B,k))
			pole(pt,pt+U*h,.234,.234,MOCHA,10)
			pole(pt,pt+U*.328,.282,.271,RIM,10)
			pole(pt+U*3.664,pt+U*3.932,.255,.317,BRASS,10)
		var back=Vector3(0,F,A+.115)
		if s==-1:
			box(back+U*(h*.5),Vector3(2.*R+.25,h,.229),Color("164b60"))
			for j in range(-4,5):
				box(back+X*.636*j+U*2.116-Z*.141,Vector3(.034,4.125,.047),BRASS)
		var wall=Vector3(0,F,J if s<0 else K)
		box(wall+U*(h*.5),Vector3(2.*W,h,.345),DEEP)
		for y in [.151,.494,3.779,4.113]:
			box(wall+U*y,Vector3(2.*W,.137,.47),BRASS if y<4. else IVORY)
		# Side windows are actual openings to the water beyond the hull.
		var p=center+X*W*s
		box(p+U*.403,Vector3(.35,.806,depth),MOCHA)
		box(p+U*.867,Vector3(.536,.14,depth),BRASS)
		box(p+U*.974,Vector3(.616,.087,depth),PEARL)
		box(p+U*3.84,Vector3(.34,.781,depth),GLAZE)
		box(p+U*3.448,Vector3(.482,.111,depth),BRASS)
		box(p+U*4.141,Vector3(.832,.197,depth),RIM)
		box(p+X*s*1.12+U*.859,Vector3(2.48,.169,depth),PEARL)
		box(p+X*s*1.12+U*3.567,Vector3(2.48,.169,depth),STONE)
		var panel=depth/8.
		for i in 9:
			var t=J+panel*i
			var o=Vector3(s*W,F,t)
			pole(o,o+U*4.019,.228,.216,STONE,9)
			pole(o+U*.972,o+U*1.164,.232,.242,BRASS,9)
			pole(o+U*3.193,o+U*3.458,.229,.277,BRASS,9)
			if i==8: continue
			var a0=o+U*.972
			var a1=a0+Z*panel
			glass.band(a0,a1,a1+U*2.528,a0+U*2.528,Color(.28,.56,.72,.19),Color(.62,.86,.92,.084))
			for k in [.741,.882]:
				var q0=a0+Z*panel*k
				var q1=q0+U*2.502-Z*1.448
				glass.quad(q0,q0+Z*.223,q1+Z*.223,q1,Color(.81,.94,.99,.122))
			hoop(o+Z*panel*.5+U*2.911,Z*panel*.471,U*.525,.039,TONIC,11,0.,PI)
			pole(a0+U*1.959,a1+U*1.959,.031,.035,MOCHA,6,false)
		# Continuous cove lights and deep rebates prevent flat ceilings.
		var axis=Vector3(s*6.72,top-.083,(J+K)*.5)
		for k in [-1,1]:
			box(axis+X*k*2.783,Vector3(.176,.229,depth),MOCHA)
			box(axis+X*k*2.612,Vector3(.094,.162,depth),LAMP)
		for k in range(8):
			var beam=axis+Z*(k-3.5)*panel
			var over_stairs=beam.z>A and beam.z<B
			var centre=beam+X*s*.952 if over_stairs else beam
			box(centre,Vector3(8.282 if over_stairs else 10.186,.172,.139),BRASS)
			if s==1 and not over_stairs: box(beam-X*6.72,Vector3(3.256,.172,.139),BRASS)
			var lamp=beam-U*.176
			pole(lamp+U*.16,lamp,.493,.448,BRASS,10)
			pole(lamp,lamp-U*.087,.418,.357,LAMP,10)
	var plate=Vector3(0.,F+3.735,B+.089)
	box(plate,Vector3(5.731,.639,.234),BRASS)
	box(plate+Z*.061,Vector3(5.579,.521,.163),NIGHT)
	for s in [-1,1]:
		var q=plate+X*s*1.927+Z*.149
		for t in [-1,1]:
			var side=X*t
			quad(q+U*.164,q+U*.032,q+side*.277-U*.162,q+side*.277-U*.028,TONIC)
	for z in [-9.7,1.64,16.37]:
		var p=Vector3(0,top-.011,z)
		pole(p,p-U*.092,1.066,1.176,BRASS,24)
		pole(p-U*.094,p-U*.151,1.056,.956,STONE,24)
		pole(p-U*.153,p-U*.226,.839,.739,LAMP,24)
