extends "res://deck_art.gd"
## Four landmarks on the promenade, drawn in local coordinates.
const AURUM=Color("ffd574")
const DUSK=Color("743f30")
const PEARL=Color("ffedc9")
const DENIM=Color("225075")
const VELVET=Color("b7373b")
const AQUA=Color("66cdca")
const YACHT=Vector3(.142,1.131,.591)
const STAR=Color("ffea91")

func arch(p:Vector3,r:float,base:float,w:float,color:Color,segments:=19):
	for s in [-1,1]:
		var q=p+X*r*s
		pole(q,q+U*base,w,w,color,8,false)
	hoop(p+U*base,X*r,U*r,w,color,segments,0,PI)

func panel(p:Vector3,r:float,base:float,c1:Color,c2:Color):
	band(p-X*r,p+X*r,p+X*r+U*base,p-X*r+U*base,c1,c2)
	var o=p+U*base
	var a=o+X*r
	for i in range(1,21):
		var t=PI*i/20.
		var b=o+Vector3(cos(t),sin(t),0)*r
		wash(o,a,b,c2,c2.lightened(.09*sin(PI*(i-1)/20.)),c2.lightened(.09*sin(t)))
		a=b

func emblem(q:Vector3,r:float,ring:Color,plain:Color):
	pole(q-Z*.046,q,r,r,ring,24)
	pole(q,q+Z*.012,r*.88,r*.88,plain,24)
	rosette(q+Z*.018,X*r*.78,U*r*.78,[STAR,BRASS])

func passport():
	# Enamel check-in counter with a scalloped edge and brass kick plate.
	var o=Vector3.ZERO
	for e in [[.075,3.12,.15,1.07,INK],[.165,3.18,.055,1.08,BRASS],[.532,3.01,.72,.99,LAGOON],[.721,3.04,.062,1.,RIM],[.82,3.04,.03,1.,BRASS],[.922,3.18,.121,1.14,WOOD],[1.009,3.25,.069,1.18,PEARL]]:
		rounded(o+U*e[0],e[1],e[2],e[3],.216,e[4])
	for i in range(-9,10):
		var q=Vector3(.141*i,.204,.498)
		box(q+U*.233,Vector3(.028,.461,.029),JADE)
	var cap=U*.57+Z*.574
	emblem(cap,.373,BRASS,INK)
	var sign_origin=U*1.031-Z*.31
	panel(sign_origin,.938,.738,INK,DENIM)
	arch(sign_origin,.947,.738,.092,BRASS)
	arch(sign_origin+Z*.088,.926,.738,.029,AURUM)
	arch(sign_origin+Z*.013,.811,.738,.018,AQUA)
	for side in [-1,1]:
		var q=sign_origin+X*side*1.238
		pole(q,q+U*.918,.054,.044,INK)
		pole(q+U*.818,q+U*.94,.124,.092,BRASS)
		stone(q+U*1.034,Vector3(.142,.17,.142),STAR,9)
		for j in 3:
			var x=Vector3(side*.37,1.87-j*.137,-.271)
			quad(x,x+Vector3(.367*side,.14,0),x+Vector3(.28*side,.013,0),x-U*.056,RIM)
	var book=Vector3(0,1.827,-.161)
	box(book,Vector3(.765,.984,.108),DUSK)
	box(book+X*.021+U*.018+Z*.054,Vector3(.719,.932,.08),IVORY)
	box(book+Z*.12,Vector3(.767,.98,.056),VELVET)
	pole(book+X*(-.365)-U*.491+Z*.068,book+X*(-.365)+U*.491+Z*.067,.064,.064,ROSE)
	var g=book+Z*.154+U*.07
	orbit(g,X*.232,U*.232,.907,AURUM,28)
	orbit(g,X*.109,U*.219,.843,AURUM,22)
	for j in [-1,1]: box(g+U*j*.066,Vector3(.428,.019,.006),AURUM)
	box(g-U*.389,Vector3(.393,.036,.007),RIM)
	for s in [-1,1]:
		var p=book+X*s*.331
		box(p+Z*.151,Vector3(.016,.897,.008),BRASS)
		box(book+U*.447*s+Z*.151,Vector3(.68,.016,.008),BRASS)
	# A call bell and a pile of stamped envelopes.
	var bell=Vector3(.859,1.05,.197)
	pole(bell,bell+U*.053,.208,.213,INK,14)
	pole(bell+U*.053,bell+U*.139,.188,.163,BRASS,14)
	pole(bell+U*.139,bell+U*.193,.163,.081,RIM,14)
	pole(bell+U*.194,bell+U*.246,.031,.031,WOOD,7)
	pole(bell+U*.237,bell+U*.269,.054,.05,BRASS,8)
	for i in 5:
		var q=Vector3(-.789,1.054+.022*i,.146)
		var c=[ROSE,IVORY,GLASS,PEARL,IVORY][i]
		box(q,Vector3(.522,.024,.371),c,0.125*sin(i))
	var letter=Vector3(-.789,1.167,.146)
	tri(letter-X*.244-Z*.139,letter+X*.234-Z*.191,letter+Z*.058,Color("ffbe85"))
	disk(letter+Z*.058+U*.003,.059,.057,VELVET,10)

func luggage():
	for s in [-1,1]:
		var p=Vector3(s*.36,0,0)
		var h=.694 if s==-1 else .907
		var c=Color("28888d") if s==-1 else Color("c26942")
		rounded(p+U*(h+.085)*.5,.717,h,.525,.082,c)
		for j in [-1,1]:
			var a=p+X*.226*j
			rounded(a+U*(h+.085)*.5,.074,h+.014,.546,.029,INK)
			box(a+U*.148+Z*.283,Vector3(.112,.096,.027),RIM)
			box(a+U*(h-.077)+Z*.283,Vector3(.112,.096,.027),BRASS)
			pole(p+X*.117*j+U*(h+.014),p+X*.117*j+U*(h+.177),.026,.026,BRASS)
		pole(p-X*.127+U*(h+.171),p+X*.127+U*(h+.171),.039,.039,INK)
		emblem(p+Z*.289+U*h*.61,.096,PEARL,ROSE)
	var size=Vector3(.854,.275,.619)
	for i in 2:
		var q=Vector3(-.335,.993+i*.289,-.024)
		rounded(q,size.x,size.y,size.z,.084,VELVET if i else DENIM)
		for j in [-1,1]:
			rounded(q+X*j*.29,.065,size.y+.015,size.z+.018,.03,BRASS)
		box(q+Z*.313,Vector3(.208,.056,.039),RIM)

func wardrobe():
	for data in [[.061,2.37,.115,.898,INK],[.146,2.26,.061,.842,BRASS],[.212,2.19,.082,.815,PEARL]]:
		rounded(U*data[0],data[1],data[2],data[3],.264,data[4])
	var o=U*.229
	panel(o-Z*.064,.931,1.642,INK,LAGOON)
	arch(o,.968,1.642,.117,WOOD)
	arch(o+Z*.082,1.004,1.642,.043,BRASS)
	arch(o+Z*.052,.846,1.642,.033,RIM)
	arch(o+Z*.011,.812,1.642,.024,PEARL)
	# Tinted silver glass with a soft horizon, also visible when the virtual
	# reflected camera is disabled.
	panel(o+Z*.036,.801,1.642,Color("69a7ad"),Color("afeee9"))
	var w=o+Z*.042
	quad(w-X*.801+U*.281,w-X*.801+U*.659,w+X*.601+U*2.134,w+X*.725+U*1.96,Color("d1f8f3"))
	quad(w-X*.801+U*.76,w-X*.801+U*.852,w+X*.432+U*2.285,w+X*.502+U*2.206,Color("fff7e6"))
	quad(w-X*.197,w-X*.078,w+X*.801+U*.964,w+X*.801+U*1.083,Color("9ededf"))
	for s in [-1,1]:
		for i in 5:
			var q=o+Vector3(s*.934,.128+i*.29,.117)
			stone(q,Vector3(.074,.077,.058),STAR,8)
		var b=o+X*s*1.076
		pole(b+U*.041,b+U*1.258,.078,.054,LAGOON,8)
		pole(b+U*1.212,b+U*1.387,.101,.099,BRASS,8)
		octa(b+U*1.558,Vector3(.123,.189,.118),JADE)
	for i in 10:
		var t=PI*i/9.
		var q=o+Vector3(.934*cos(t),1.642+.934*sin(t),.117)
		stone(q,Vector3(.074,.077,.058),STAR,8)
	for s in [-1,1]:
		var p=o+U*2.569+Z*.16
		quad(p,p+X*s*.291+U*.194,p+X*s*.389+U*.064,p+X*s*.321-U*.131,ROSE)
		tri(p,p+X*s*.397+U*.064,p+X*s*.316-U*.154,VELVET)
		quad(p,p+X*s*.235-U*.211,p+X*s*.159-U*.286,p+X*s*.052-U*.173,VELVET)
	octa(o+U*2.57+Z*.171,Vector3(.119,.124,.092),AURUM)
	for spec in [[.576,1.32,.155],[-.542,1.911,.108],[-.408,1.682,.056]]:
		rosette(o+Vector3(spec[0],spec[1],.053),X*spec[2],U*spec[2]*1.5,[IVORY,PEARL],4)

func clothes():
	for s in [-1,1]:
		var q=X*s*.737
		rounded(q+U*.043,.22,.086,.66,.1,INK)
		pole(q,q+U*1.932,.041,.041,BRASS)
		octa(q+U*1.96,Vector3.ONE*.091,STAR)
	pole(U*1.852-X*.738,U*1.852+X*.738,.046,.046,INK)
	for i in 5:
		var p=Vector3((i-2)*.249,1.782,0)
		var c=[ROSE,AQUA,IVORY,Color("fa9d32"),LAGOON][i]
		var a=X*.176+Z*.176
		hoop(p,X*.066,U*.101,.013,RIM,9,0,PI)
		for s in [-1,1]: pole(p,p+a*s-U*.21,.019,.019,WOOD)
		var b=p-U*.19
		var swatch=U*(.859-.167*sin(i*3.43))
		band(b-a*1.18-swatch,b+a*1.18-swatch,b+a,b-a,c*.71,c)
		pole(b+a,b+a*1.18-swatch,.044,.064,c,5)
		pole(b-a,b-a*1.18-swatch,.044,.064,c,5)
		quad(b-a*1.14-swatch*.81+Z*.005,b+a*1.14-swatch*.81+Z*.005,b+a*1.15-swatch*.87+Z*.005,b-a*1.15-swatch*.87+Z*.005,PEARL)

func chart():
	# Polished timber plinth, brass gimbal, blue relief chart and model yacht.
	for data in [[0.,.11,1.076,1.163,INK],[.11,.208,1.164,1.06,BRASS],[.207,.36,.99,.837,DUSK],[.36,.71,.837,.761,LAGOON],[.71,.769,.762,.961,RIM],[.769,.946,.951,1.326,WOOD],[.941,1.04,1.327,1.423,BRASS],[1.039,1.11,1.427,1.402,DUSK]]:
		pole(U*data[0],U*data[1],data[2],data[3],data[4],32)
	for i in 18:
		var a=TAU*i/18
		var v=Vector3(cos(a),0,sin(a))
		pole(v*.93+U*.283,v*.88+U*.767,.052,.039,RIM,5,false)
	var o=U*1.119
	disk(o,1.369,1.369,INK,48)
	disk(o+U*.002,1.183,1.183,Color("1d839b"),48)
	for scale in [1.393,1.193,1.15]:
		orbit(o+U*.006,X*scale,Z*scale,.981,AURUM,48)
	for i in 48:
		var a=i*TAU/48.
		var v=Vector3(sin(a),.0,cos(a))
		var s=.128 if i%4==0 else .052
		pavement(o+U*.008+v*(1.362-s),o+U*.008+v*1.362,.026 if i%4 else .053,PEARL if i%4 else STAR)
	for spec in [[-.63,.29,.267,.203],[-.548,.039,.341,.314],[-.186,-.114,.35,.341],[.024,-.268,.223,.59],[.269,-.532,.279,.35],[.557,-.479,.216,.219],[.743,.289,.162,.211]]:
		var p=o+Vector3(spec[0],.014,spec[1])
		var r=spec[2]
		var h=spec[3]
		disk(p,r*1.17,r*1.22,PEARL,9)
		stone(p+U*h*.23,Vector3(r,h*.67,r*.94),Color("64bb67") if h<.36 else Color("589585"),7)
		if h>.29: stone(p+U*h*.776,Vector3(r*.368,h*.25,r*.397),HULL,6)
		if h>.4:
			pole(p,p+U*1.012,.021,.012,BRASS,7)
			tri(p+U*1.012,p+U*.813,p+U*.946+X*.331,ROSE)
	var course=[Vector3(-.836,0,-.374),Vector3(-.511,0,-.634),Vector3(-.119,0,-.748),Vector3(.319,0,-.691),Vector3(.878,0,-.291),Vector3(.562,0,.261),Vector3(.207,0,.517)]
	for i in range(1,course.size()):
		var a=o+U*.026+course[i-1]
		var b=o+U*.026+course[i]
		for j in 5:
			var t=float(j)/5
			pavement(a.lerp(b,t),a.lerp(b,t+.097),.025,PEARL)
		disk(a,.054,.054,AURUM,8)
	# Velvet pads for the two loose objects. The top is at DECK.y.
	for s in [-1,1]:
		var pad=o+Vector3(.816*s,.009,.90)
		disk(pad,.219,.186,Color("815735"),18)
		disk(pad+U*.001,.205,.174,Color("103549"),18)
		disk(pad+U*.002,.168,.142,Color("102838"),18)
	_yacht(YACHT)

static func hits_yacht(cam:Camera3D,pos:Vector2,chart:Vector3)->bool:
	var local=cam.project_ray_origin(pos)-chart-YACHT
	var ray=cam.project_ray_normal(pos)
	var hull=AABB(Vector3(-.294,-.016,-.135),Vector3(.64,.199,.27))
	var sail=AABB(Vector3(-.231,.15,-.046),Vector3(.5,.478,.143))
	return hull.intersects_segment(local,local+ray*10.)!=null or sail.intersects_segment(local,local+ray*10.)!=null

func _yacht(q:Vector3):
	# Keel and gunwales taper to a bow. Keep the little ship in the same
	# deck batch and leave the touch area of the conch clear on its right.
	disk(q,.308,.129,Color("14687c"),16)
	for s in [-1,1]:
		var side=Z*s
		var prev=q-X*.281+side*.063
		for pt in [Vector2(-.105,.123),Vector2(.102,.126),Vector2(.269,.053),Vector2(.331,0.)]:
			var next=q+X*pt.x+side*pt.y
			var a=prev+U*.109
			var b=next+U*.109
			band(prev.lerp(q,.26),next.lerp(q,.26),b,a,Color("a53032"),ROSE)
			band(a,b,b+U*.043,a+U*.043,PEARL,IVORY)
			tri(a+U*.043,b+U*.043,q+U*.043+U*.109,PLANK)
			pole(a+U*.044,b+U*.044,.009,.009,BRASS,4,false)
			prev=next
		for j in 3:
			var p=q+X*(j-1)*.078+U*.079+side*.119
			pole(p,p+side*.006,.018,.018,BRASS,8)
			pole(p+side*.006,p+side*.008,.012,.012,INK,8)
	var stern=q-X*.281
	quad(stern*.74+q*.26-Z*.047,stern*.74+q*.26+Z*.047,stern+U*.152+Z*.063,stern+U*.152-Z*.063,ROSE)
	pole(q+U*.152,q+U*.63,.014,.009,WOOD,6)
	for s in [-1,1]:
		var heel=q+U*.193
		var height=.36 if s==1 else .264
		var clew=heel+X*s*(.263 if s==1 else .218)+U*.018
		var peak=heel+U*height
		var belly=heel.lerp(clew,.39)+U*height*.291+Z*.057
		var cloth=IVORY if s==1 else Color("ffbc3e")
		tri(heel,belly,peak,cloth)
		tri(heel,clew,belly,cloth*.91)
		tri(belly,clew,peak,cloth*1.04)
		pole(peak+U*.018,clew+X*s*.027-U*.033,.003,.003,DUSK,3,false)
		pole(heel,clew,.006,.004,WOOD,4,false)
	tri(q+U*.625,q+U*.558,q+U*.599+X*.137,ROSE)

func bell_house():
	for d in [[.055,2.45,.102,.963,INK],[.158,2.36,.106,.907,RIM],[.257,2.14,.097,.865,WOOD]]:
		rounded(U*d[0],d[1],d[2],d[3],.169,d[4])
	for s in [-1,1]:
		var q=X*s*.917
		pole(q+U*.26,q+U*.57,.263,.216,INK,10)
		pole(q+U*.521,q+U*.652,.23,.199,BRASS,10)
		pole(q+U*.639,q+U*2.717,.16,.144,PEARL,10)
		pole(q+U*2.5,q+U*2.66,.221,.182,BRASS,10)
		pole(q+U*2.652,q+U*2.86,.182,.231,INK,10)
		for d in [-1,1]:
			pole(q+U*.652+Z*.156*d,q+U*2.561+Z*.147*d,.024,.019,RIM,5)
	arch(U*2.862,.916,.006,.169,INK)
	arch(U*2.862+Z*.143,.916,.006,.056,BRASS)
	box(U*2.858,Vector3(2.56,.257,.381),WOOD)
	box(U*2.923,Vector3(2.64,.056,.429),BRASS)
	box(U*3.339,Vector3(.174,.91,.185),BRASS)
	for s in [-1,1]:
		for k in 3:
			var q=X*s*.19+U*(3.614-.121*k)+Z*.076
			quad(q,q-U*.084,q+X*s*(.715-.107*k)+U*.111,q+X*s*(.894-.125*k)+U*.267,IVORY if k%2==0 else AURUM)
	emblem(U*3.588+Z*.181,.333,BRASS,DENIM)
	for s in [-1,1]:
		var q=X*s*.53+U*2.582
		tri(q+Z*.1,q+U*.201+X*s*.29+Z*.081,q-U*.33+X*s*.29+Z*.122,ROSE)
		tri(q+Z*.097,q-U*.551+X*s*.207+Z*.122,q-U*.143+X*s*.048+Z*.115,VELVET)

func bell():
	# Lathed flare, contrasting internal shadow, clapper and braided lanyard.
	hoop(-U*.091,X*.129,U*.129,.047,BRASS,14)
	for spec in [[.128,.252,.106,.326,RIM],[.252,.411,.326,.382,BRASS],[.411,.79,.382,.427,AURUM],[.79,1.03,.427,.51,BRASS],[1.03,1.183,.51,.633,RIM],[1.182,1.257,.653,.661,BRASS],[1.254,1.301,.661,.609,AURUM]]:
		pole(-U*spec[0],-U*spec[1],spec[2],spec[3],spec[4],28,false)
	pole(-U*1.202,-U*1.303,.471,.591,DUSK,28)
	pole(-U*.497,-U*.551,.412,.419,DUSK,24)
	pole(-U*.54,-U*.573,.416,.417,STAR,24)
	emblem(-U*.815+Z*.454,.179,BRASS,INK)
	pole(-U*1.266,-U*1.534,.043,.045,DUSK,9)
	stone(-U*1.513,Vector3(.165,.18,.165),BRASS,12)
	pole(-U*1.621,-U*1.898,.042,.038,ROSE,8)
	hoop(-U*2.023,X*.086,U*.143,.031,ROSE,16)
	pole(-U*1.796,-U*1.893,.066,.071,RIM,8)
