extends "res://deck_gallery.gd"
## Models on the six plinths are separate from the medal cases. A visitor can
## circle them and see the reverse, including the miniature ship's port lights.
const PACIFIC=Color("1887ae")
const TIDE=Color("46c4ce")
const DARK_WOOD=Color("623733")
const SNOW=Color("fcf8ef")
const SUNRISE=Color("ffc847")
const BEECH=Color("e9aa67")
const TWILIGHT_BLUE=Color("283d68")
const ROCK=Color("4e7184")
const GOLDEN=Color("ed9a3b")
const ZERO=Vector3.ZERO
const TONES=[PACIFIC,CLARET,LAGOON,ROSE,PACIFIC,CLARET]

func stand(data,index):
	var p=data.p
	var r=data.r
	var color=TONES[index]
	var h=.792 if index==0 else .931
	var n=32 if index==0 else 16
	for spec in [[0.,.095,.972,1.,NIGHT],[.095,.171,1.,.931,BRASS],[.171,.258,.943,.861,DARK_WOOD],[.258,.673,.864,.794,color],[.672,.741,.794,.87,GOLDEN],[.742,.85,.892,1.,MOCHA],[.85,.937,1.,1.,TONIC],[.937,1.,1.,.936,INK]]:
		pole(p+U*h*spec[0],p+U*h*spec[1],r*spec[2],r*spec[3],spec[4],n,false,.726)
	disk(p+U*h,r*.936,r*.936,GLAZE,n)
	orbit(p+U*(h+.005),X*r*.916,Z*r*.916,.958,BRASS,n)
	for i in n:
		var d=Vector3(cos(i*TAU/n),0,sin(i*TAU/n))
		pole(p+d*.861*r+U*.257*h,p+d*.797*r+U*.682*h,.042,.036,RIM,5,false)
	var dir=-signf(p.x)
	if index<2:
		for s in [-1,1]:
			var q=p+Z*s*(.845*r+.021)+U*(.471*h)
			box(q,Vector3(1.339,.347,.108),BRASS)
			box(q+Z*s*.051,Vector3(1.292,.303,.066),NIGHT)
	else:
		var q=p+X*dir*(.845*r+.021)+U*(.471*h)
		box(q,Vector3(.108,.347,1.212),BRASS)
		box(q+X*dir*.052,Vector3(.066,.303,1.155),NIGHT)

func summit():
	# A relief map from a low sandy strand to a snowy mountain. The route
	# spirals up three ridges, over a little suspended bridge to the summit.
	var sea=U*.796
	disk(sea,2.147,2.147,PACIFIC,36)
	disk(sea+U*.008,1.814,1.738,TIDE,21)
	pole(sea+U*.012,sea+U*.143,1.746,1.606,BEECH,15)
	pole(sea+U*.139,sea+U*.217,1.607,1.534,Color("70af66"),15)
	var high=sea+U*.167
	for i in range(7):
		var a=i*TAU/7+.641
		var d=X*cos(a)+Z*sin(a)
		var q=high+d*(1.099+.113*cos(11*i))
		var sz=Vector3(.357,.287+.207*absf(sin(i)),.36)
		stone(q,sz,Color("509979") if i%2 else Color("487561"),7,a)
		for j in 3:
			var b=a+(j-1.0)*.245+.094
			var f=Vector3(cos(b),0,sin(b))
			var p=sea+f*1.416+U*.221
			var h=.372+.217*absf(cos(j*8.57+a))
			pole(p,p+U*h*.637,.043,.027,WOOD,5,false)
			pole(p+U*h*.269,p+U*h*.886,h*.268,.013,Color("19795f"),6)
			pole(p+U*h*.557,p+U*h*1.142,h*.212,.011,Color("81b669"),6)
	for spec in [[-.634,-.234,.787,1.172],[.718,.089,.674,1.22],[.034,.717,.592,.933],[-.025,-.078,.948,1.882]]:
		var q=high+X*spec[0]+Z*spec[1]
		_peak(q,spec[2],spec[3])
	var summit_tip=high+U*1.867+Vector3(-.102,0,-.078)
	pole(summit_tip-U*.175,summit_tip+U*.429,.026,.019,INK,6)
	quad(summit_tip+U*.436,summit_tip+U*.217,summit_tip+U*.161+X*.188+Z*.105,summit_tip+U*.379+X*.188+Z*.105,ROSE)
	tri(summit_tip+U*.161+X*.188+Z*.105,summit_tip+U*.379+X*.188+Z*.105,summit_tip+U*.221+X*.491+Z*.023,CLARET)
	octa(summit_tip+U*.447,Vector3.ONE*.045,RIM)
	for i in 25:
		var t=float(i)/24
		var a=TAU*(t*1.428+.052)
		var d=Vector3(cos(a),0,sin(a))
		var p=high+U*(.133+t*1.442)+d*(1.387-t*1.079)
		octa(p,Vector3.ONE*(.038 if i%4 else .079),RIM if i%4 else ROSE)
	var origin=high+Vector3(-1.124,.641,-.787)
	for i in 12:
		var t=float(i)/11.
		var p=origin+X*t*1.971-U*(.858*t*(1.-t))
		box(p,Vector3(.159,.039,.331),BEECH)
		if i%2==0 or i==11:
			for s in [-1,1]:
				var q=p+Z*s*.157
				pole(q,q+U*.267,.016,.016,WOOD,5)
		if i>0:
			var u=(i-1.)/11.
			var last=origin+X*u*1.971-U*(.858*u*(1.-u))
			for s in [-1,1]:
				pole(last+Z*s*.157+U*.267,p+Z*s*.157+U*.267,.013,.013,MOCHA,4,false)
	for j in 17:
		var t=TAU*j/17
		var d=Vector3(cos(t),0,sin(t))
		var p=sea+d*(1.88+.134*sin(j*3.83))+U*.015
		surface(p,.173+.274*absf(sin(j*1.726)),.037,SNOW,t*-1.+PI/2.)
	for s in [-1,1]:
		var q=sea+Vector3(s*.654,.104,s*1.412)
		for j in [-1,1]:
			var roof=U*.419
			var side=X*.295*j
			quad(q+roof-Z*.207,q+side-Z*.207,q+side+Z*.207,q+roof+Z*.207,ROSE if j<0 else SUNRISE)
			tri(q+roof+Z*.207*j,q-X*.295+Z*.207*j,q+X*.295+Z*.207*j,CLARET)

func _peak(q:Vector3,r:float,h:float):
	var top=q+Vector3(-.111*r,h,-.031)
	var prev=q+X*r
	var last=q+X*r*.533+U*h*.57
	var snow=last.lerp(top,.298)
	for i in range(1,10):
		var t=i*TAU/9.
		var d=X*cos(t)+Z*sin(t)
		var a=q+d*r
		var b=q+d*r*.533+U*h*.57
		var ice=b.lerp(top,.298+.204*sin(t*4))
		var c=[Color("496272"),Color("668192"),Color("526c80")][i%3]
		band(prev,a,b,last,ROCK*.697,c)
		band(last,b,ice,snow,c,c.lightened(.161))
		tri(snow,ice,top,SNOW if i%2 else Color("c4ebfd"))
		prev=a
		last=b
		snow=ice

func cup():
	var p=U*.927
	for d in [[.0,.106,.602,.527,MOCHA],[.106,.216,.527,.446,INK],[.216,.266,.463,.431,RIM],[.267,.346,.428,.229,GOLDEN],[.345,.508,.184,.115,BRASS],[.508,.752,.115,.149,RIM],[.759,.934,.188,.41,GOLDEN],[.933,1.226,.41,.614,Color("ffc048")],[1.224,1.674,.614,.688,RIM],[1.676,1.746,.693,.718,GOLDEN],[1.745,1.828,.732,.711,TONIC]]:
		pole(p+U*d[0],p+U*d[1],d[2],d[3],d[4],24,false,.776)
	pole(p+U*.708,p+U*.779,.233,.226,BRASS,18)
	pole(p+U*1.822,p+U*1.834,.611,.606,MOCHA,24)
	pole(p+U*1.061,p+U*1.124,.544,.581,BRASS,24)
	var crest=p+U*1.413
	for side in [-1,1]:
		var q=crest+Z*.651*side
		pole(q-Z*.035*side,q+Z*.069*side,.28,.256,BRASS,16)
		pole(q+Z*.068*side,q+Z*.085*side,.222,.213,CLARET,16)
		rosette(q+Z*.087*side,X*.191,U*.187,[RIM,IVORY])
		var a=p+X*side*.631+U*1.472
		hoop(a,X*.381*side,U*.427,.082,GOLDEN,15,-PI*.667,PI*.57)
		hoop(a+Z*.053,X*.382*side,U*.417,.021,TONIC,12,-PI*.65,PI*.53)
		quad(a+U*.159+X*side*.291,a+X*side*.426,a+X*side*.482-U*.486,a+X*side*.343-U*.362,ROSE)
		tri(a+X*side*.33,a+X*side*.208-U*.462,a+X*side*.347-U*.326,CLARET)
	for i in range(6):
		var t=TAU*i/6.
		var dir=Vector3(cos(t),0,sin(t))
		octa(p+dir*.428+U*.226,Vector3(.066,.074,.061),RIM)
	var apex=p+U*2.19
	for j in range(10):
		var t=j*TAU/10
		var u=(j+1)*TAU/10
		var a=apex+(X*sin(t)+U*cos(t))*(.399 if j%2==0 else .195)
		var b=apex+(X*sin(u)+U*cos(u))*(.399 if j%2 else .195)
		tri(apex+Z*.142,a,b,TONIC if j%2 else RIM)
		tri(apex-Z*.142,b,a,RIM if j%2 else GOLDEN)
	pole(apex-U*.384,apex,.041,.038,BRASS)

func knot():
	var p=U*1.857
	var bronze=Color("d8752c")
	pole(U*.937,U*1.036,.473,.381,BRASS,12)
	pole(U*1.037+Z*.161,U*2.361+Z*.161,.041,.033,BRASS,8)
	var lead=ZERO
	var tail=ZERO
	# A real overhand trefoil with alternating over- and under-crossings.
	for j in range(67):
		var t=TAU*j/66.
		var q=p+Vector3(.232*(sin(t)+2.*sin(2.*t)),.239*(cos(t)-2.*cos(2.*t)),.18*sin(3.*t))
		if j>0:
			var hue=PEARL if j%11==0 else (RIM if j%2 else bronze)
			pole(lead,q,.097,.097,hue,8,false)
			var dz=(q-lead).normalized().cross(Z)
			pole(lead+dz*.055-Z*.071,q+dz*.055-Z*.071,.018,.018,PEARL,4,false)
		else: tail=q
		lead=q
	var ring=p+Vector3(.317,.381,.109)
	hoop(ring,X*.235,U*.337,.074,ROSE,22)
	pole(ring-X*.229-U*.168,ring-X*.229+U*.168,.094,.088,IVORY,10)
	hoop(ring,X*.173,U*.271,.018,BRASS,16)
	for s in [-1,1]:
		var q=tail+X*s*.224-U*.023
		var end=q+X*s*.509-U*.522
		pole(tail,q,.084,.084,bronze,8)
		pole(q,end,.084,.077,RIM,8)
		pole(q.lerp(end,.736),q.lerp(end,.878),.096,.096,PEARL,8)
		pole(q.lerp(end,.893),end,.091,.084,ROSE,8)

func postmark():
	var p=U*1.31
	rounded(p-U*.228,1.492,.186,1.194,.126,CLARET)
	rounded(p-U*.117,1.452,.137,1.161,.119,PEARL)
	rounded(p-U*.026,1.519,.074,1.219,.131,ROSE)
	for s in [-1,1]:
		box(p+X*s*.513,Vector3(.096,.053,1.199),BRASS)
	var seal=p+Vector3(-.373,.086,-.184)
	pole(seal,seal+U*.101,.398,.386,MOCHA,16)
	pole(seal+U*.101,seal+U*.18,.409,.419,BRASS,16)
	pole(seal+U*.181,seal+U*.329,.38,.205,WOOD,16)
	pole(seal+U*.325,seal+U*.572,.171,.121,CLARET,16)
	pole(seal+U*.509,seal+U*.589,.156,.161,RIM,14)
	stone(seal+U*.771,Vector3(.27,.249,.255),ROSE,10)
	pole(seal+U*.956,seal+U*1.003,.157,.117,BRASS,12)
	var card=p+Vector3(.373,.64,.23)
	box(card,Vector3(.831,1.186,.106),RIM)
	for j in range(7):
		for s in [-1,1]:
			if j<5: box(card+X*(j-2)*.177+U*s*.594,Vector3(.096,.086,.094),RIM)
			box(card+U*(j-3)*.164+X*s*.416,Vector3(.086,.093,.094),RIM)
	for s in [-1,1]:
		var q=card+Z*s*.066
		box(q,Vector3(.739,1.079,.031),PEARL)
		box(q+U*.048+Z*.027*s,Vector3(.668,.889,.02),TIDE)
		var print_p=q+Z*.046*s
		pole(print_p+X*.134+U*.289,print_p+X*.134+U*.289+Z*.016*s,.132,.132,SUNRISE,16)
		tri(print_p-X*.306-U*.278,print_p-X*.108+U*.237,print_p+X*.26-U*.278,IVORY)
		tri(print_p-X*.306-U*.278+Z*.009*s,print_p-X*.084+U*.05+Z*.009*s,print_p+X*.24-U*.278+Z*.009*s,GLAZE)
		var circle=print_p-U*.169-X*.176+Z*.052*s
		orbit(circle,X*.242,U*.242,.906,CLARET,22)
		orbit(circle,X*.188,U*.188,.922,CLARET,22)
		rosette(circle+Z*.007*s,X*.162,U*.142,[ROSE,CLARET])
		for j in range(3): box(circle+X*.246+U*(j-1)*.087,Vector3(.487,.026,.018),CLARET)

func craft():
	var sea=U*.949
	disk(sea,1.096,1.096,PACIFIC,22)
	var p=sea+U*.19
	for h in [[-.09,1.62,.208,.589,INK],[.046,1.822,.073,.617,ROSE],[.135,1.819,.118,.633,IVORY],[.218,1.573,.065,.597,GLAZE],[.288,1.564,.095,.631,PEARL],[.369,1.36,.076,.577,GLAZE],[.442,1.314,.07,.589,PEARL],[.529,.967,.089,.449,SNOW],[.601,.921,.079,.44,GLAZE],[.674,.856,.069,.454,IVORY]]:
		rounded(p+U*h[0],h[1],h[2],h[3],minf(h[3]*.406,.211),h[4],3)
	for s in [-1,1]:
		var top=p+U*.67+X*s*.168
		var axis=U+X*.157
		pole(top,top+axis*.477,.131,.116,ROSE,10)
		pole(top+axis*.297,top+axis*.367,.133,.126,SNOW,10)
		pole(top+axis*.441,top+axis*.541,.127,.134,NIGHT,10)
		var mast=p+U*.267+X*s*.749
		pole(mast,mast+U*.786,.026,.011,WOOD,6)
		cord(mast+U*.702,top+axis*.283,.109,5,false)
		tri(mast+U*.787,mast+U*.637,mast+X*.241+U*.703,ROSE)
		for i in range(8):
			var q=p+X*(i-3.5)*.165+Z*s*.291-U*.066
			pole(q,q+Z*s*.016,.038,.033,RIM,7)
			box(q+U*.441,Vector3(.028,.083,.031),IVORY)
	for i in 9:
		var a=TAU*i/9
		var q=sea+Vector3(cos(a),.021,sin(a))
		surface(q,.23,.042,IVORY,PI*.5-a)

func kite():
	var p=U*2.197
	var o=p-U*.094-Z*.086
	var hi=p+U*.73
	var tail=p-U*.866
	pole(U*.946+Z*.237,o+Z*.237,.031,.031,RIM,6)
	pole(hi,tail,.038,.037,MOCHA,8)
	for s in [-1,1]:
		var side=p+X*s*.982+U*.053+Z*.032
		tri(hi,side,o,ROSE if s>0 else RIM)
		tri(o,side,tail,IVORY if s>0 else TIDE)
		pole(hi,side,.028,.023,BRASS,6)
		pole(side,tail,.023,.025,BRASS,6)
		pole(side,o,.027,.028,WOOD,6)
		var ribbon=side+X*s*.077-U*.417
		quad(side,ribbon,ribbon-X*s*.138,side-X*s*.061,CLARET)
		tri(ribbon+U*.088,ribbon-U*.229-X*s*.073,ribbon-X*s*.138,ROSE)
	rosette(o-Z*.026,X*.291,U*.362,[TONIC,LAMP])
	octa(o-Z*.071,Vector3.ONE*.098,ROSE)
	var q=tail+Vector3(-.148,-.15,.017)
	pole(tail,q,.026,.021,BRASS,5)
	pole(q,q-U*.136+X*.214,.021,.019,WOOD,5)
	for s in [-1,1]:
		tri(q,q+X*s*.156+U*.092,q+X*s*.176-U*.102,ROSE)

func pictures():
	for side in [-1,1]:
		for k in 2:
			var begin=vertices.size()
			var i=k if side<0 else k+2
			var p=Vector3(side*(R+.245),F+2.153,lerpf(A,B,.242+.497*k))
			var top=[Color("269cd9"),Color("6a4ab5"),Color("355ca0"),Color("e8526a")][i]
			var horizon=[Color("fee998"),Color("df99dd"),Color("c7faff"),Color("ffdb7f")][i]
			var low=[Color("176590"),Color("21618a"),Color("8dbdc2"),Color("784850")][i]
			box(Z*.041,Vector3(3.965,2.367,.16),MOCHA)
			box(Z*.116,Vector3(3.853,2.261,.102),RIM)
			box(Z*.171,Vector3(3.722,2.144,.057),IVORY)
			var q=Z*.205
			band(q-X*1.77-U*.989,q+X*1.77-U*.989,q+X*1.77+U*.989,q-X*1.77+U*.989,horizon,top)
			band(q-X*1.77-U*.989+Z*.006,q+X*1.77-U*.989+Z*.006,q+X*1.77-U*.221+Z*.006,q-X*1.77-U*.221+Z*.006,low,low.lightened(.431))
			var sun=q+Vector3((1 if i%2 else -1)*.612,.347,.013)
			pole(sun,sun+Z*.008,.34,.333,LAMP,25)
			for j in 6:
				var left=q+X*(-1.743+j*.476)+Z*(.035+j*.006)-U*.29
				var right=left+X*1.116
				var tip=left.lerp(right,.431)+U*(.646+.381*sin(i*2.073+j*1.914))
				tri(left,right,tip,low.darkened(.247))
				tri(left+Z*.002,left.lerp(right,.594)+Z*.002,tip+Z*.002,low)
				if i==2 or j%3==0: tri(tip.lerp(left,.373)+Z*.003,tip.lerp(right,.373)+Z*.003,tip+Z*.003,SNOW)
			for j in range(7):
				var water=q+X*1.065*sin(j*5.91)+Z*.087-U*(.371+.079*j)
				box(water,Vector3(.429+.193*cos(j),.032,.009),SNOW)
			if i==0:
				var boat=q+Z*.119+X*.66-U*.589
				quad(boat-X*.421,boat+X*.39,boat+X*.248-U*.144,boat-X*.181-U*.144,MOCHA)
				tri(boat+U*.045,boat+U*.747,boat-X*.338+U*.121,ROSE)
				tri(boat+X*.038+U*.054,boat+X*.037+U*.912,boat+X*.411+U*.167,IVORY)
			elif i==1:
				for j in 4:
					var v=q+X*(-1.286+.69*j)+Z*.062+U*.727
					rosette(v,X*.111,U*.142,[LAMP,PEARL],4)
			else:
				for j in 5:
					var v=q+X*(-1.437+.743*j)-U*.914+Z*.119
					tri(v-X*.293,v+X*.237,v+U*(.579+.214*sin(j*3.731)),GLAZE if i==2 else AO)
			# Picture light and a narrow gold ledge.
			for t in [-1,1]:
				pole(U*1.213+X*t*.821,U*1.314+X*t*.821+Z*.341,.041,.037,BRASS)
			pole(U*1.319+Z*.34-X*1.19,U*1.319+Z*.34+X*1.19,.097,.094,BRASS)
			pole(U*1.246+Z*.364-X*1.122,U*1.246+Z*.364+X*1.122,.043,.041,LAMP)
			for j in range(begin,vertices.size()):
				var v=vertices[j]
				vertices[j]=p+Vector3(v.z*side,v.y,-v.x*side)
