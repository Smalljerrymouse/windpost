extends "res://deck_gallery.gd"
## Recessed illuminated cases. Each chapter has a colour and its own enamel
## motif. Geometry for all 64 medals is combined only when the ledger changes.
const TONES=[Color("1e859c"),Color("279870"),Color("e48336"),Color("d34c5a"),Color("9255b3"),Color("1d719b"),Color("c75932"),Color("259aab")]
const DARK=Color("213949")
const QUIET=Color("426375")
const PALE=Color("77959e")
const LIGHT=Color("fff9d3")
const SEAL=Color("b46926")
const ZERO=Vector3.ZERO

func _place(from:int,p:Vector3,f:int):
	for i in range(from,vertices.size()):
		var v=vertices[i]
		vertices[i]=p+Vector3(v.x*f,v.y,v.z*f)

func cabinet(c:Dictionary):
	var begin=vertices.size()
	var color=TONES[c.id]
	var back=Vector3(0,1.941,-.129)
	rounded(back,5.311,3.546,.629,.27,MOCHA,4)
	box(back+Z*.247,Vector3(5.055,3.219,.226),NIGHT)
	box(back+Z*.354-U*.106,Vector3(4.766,2.238,.072),color*.467)
	for d in [[.088,5.618,.167,1.14,INK],[.223,5.574,.115,1.071,BRASS],[.364,5.433,.211,.93,AO],[.492,5.598,.059,1.087,RIM],[.567,5.462,.091,.889,WOOD],[3.545,5.462,.105,.876,BRASS],[3.677,5.527,.158,.951,color],[3.806,5.631,.092,1.108,TONIC]]:
		rounded(U*d[0],d[1],d[2],d[3],.133,d[4],2)
	for s in [-1,1]:
		var p=X*s*2.491+Z*.247
		pole(p+U*.507,p+U*3.458,.159,.154,IVORY,9)
		pole(p+U*.503,p+U*.746,.211,.178,BRASS,9)
		pole(p+U*3.307,p+U*3.558,.171,.227,BRASS,9)
		for k in [-1,1]:
			box(p+U*2.076+X*k*.096+Z*.122,Vector3(.029,2.612,.035),RIM)
		var wing=Vector3(s*1.61,3.219,.429)
		for k in range(3):
			var q=wing-U*.093*k
			quad(q,q+X*s*(.572-.128*k)+U*.021,q+X*s*(.734-.119*k)+U*.092,q+U*.058,TONIC)
	for i in range(-2,3):
		box(Vector3(i*1.149,1.774,.322),Vector3(.026,2.264,.046),BRASS)
	for y in [.648,1.783,2.911]:
		box(Vector3(0,y,.337),Vector3(4.658,.039,.068),BRASS)
		box(Vector3(0,y+.039,.351),Vector3(4.596,.019,.051),LAMP)
	var nameplate=Vector3(0,3.232,.322)
	rounded(nameplate,3.199,.641,.272,.121,BRASS)
	rounded(nameplate+Z*.044,3.118,.571,.261,.117,NIGHT)
	for k in 8:
		var p=_socket(k)
		pole(p-Z*.064,p,.502,.495,DARK,12)
		orbit(p+Z*.003,X*.484,U*.484,.968,color,16)
	_place(begin,c.p,c.face)

func _socket(k:int)->Vector3:
	return Vector3((k%4-1.5)*1.149,2.362 if k<4 else 1.232,.389)

func medals(c:Dictionary,lit:Array):
	var begin=vertices.size()
	var id=int(c.id)
	for k in 8:
		var p=_socket(k)+Z*.039
		var ix=8*id+k
		var active=ix<lit.size() and lit[ix]
		var tone=TONES[id].lightened(.045*(k%3))
		var edge=SEAL if active else QUIET
		var rim=RIM if active else Color("517283")
		var top=LIGHT if active else PALE
		var base=tone if active else DARK
		var radius=.434 if active else .403
		var sides=16 if k%3==0 else (10 if k%3==1 else 8)
		pole(p-Z*.042,p,radius*.946,radius,edge,sides)
		orbit(p+Z*.005,X*radius,U*radius,.837,rim,sides)
		var center=p+Z*.012
		_disc(center,radius*.844,base,sides)
		orbit(center+Z*.003,X*.319,U*.319,.968,edge if active else QUIET,16)
		var q=center+Z*.009
		var motif=TONIC if active else Color("7292a0")
		var contrast=IVORY if active else QUIET
		var ink=INK if active else DARK
		_glyph(ix,q,motif,contrast,ink)
		if active:
			var crest=q+U*.323+Z*.034
			rosette(crest,X*.091,U*.096,[LIGHT,RIM],4)
			for sign_x in [-1,1]:
				var x=q+X*sign_x*.348-U*.031
				_disc(x,.027,top,5)
			for j in range(1+k%4):
				var t=(j-.5*(k%4))*.263
				_disc(q+U*(-cos(t)*.382)+X*sin(t)*.382,.029,top,5)
		else:
			# A small padlock remains legible at the scale of a phone.
			var lock=q-U*.297+Z*.026
			orbit(lock+U*.033,X*.053,U*.053,.524,top,9,.0,PI)
			_rect(lock,.131,.091,top)
			_rect(lock+Z*.003,.022,.043,DARK)
	_place(begin,c.p,c.face)

func _disc(p:Vector3,r:float,c:Color,n:=12):
	var old=p+X*r
	for j in range(1,n+1):
		var t=j*TAU/n
		var v=p+X*r*cos(t)+U*r*sin(t)
		tri(p,old,v,c)
		old=v

func _rect(p:Vector3,w:float,h:float,c:Color):
	var x=X*w*.5
	var y=U*h*.5
	quad(p-x-y,p+x-y,p+x+y,p-x+y,c)

func _line(a:Vector3,b:Vector3,width:float,c:Color):
	var v=(b-a).cross(Z).normalized()*width*.5
	quad(a-v,a+v,b+v,b-v,c)

func _peaks(q,k,a,b,c):
	var s=-1 if k%2 else 1
	var x=X*s
	_disc(q+x*.148+U*.123,.071,a,9)
	var p=q-x*.043+U*(.218-.018*(k%3))+Z*.003
	var left=q-x*.262-U*.163
	var right=q+x*.154-U*.163
	tri(p,left,right,b)
	tri(p,p-U*.307,right,a)
	tri(p-U*.083,p.lerp(left,.344),p.lerp(right,.344),c)
	var top=q+x*.134+U*(.061+.017*(k%4))+Z*.009
	tri(top,q+x*.023-U*.164+Z*.009,q+x*.269-U*.164+Z*.009,a)
	if k>3:
		_rect(q-U*.202+Z*.011,.224,.021,a)

func _shore(q,k,a,b,c):
	var o=q+U*.038
	orbit(o,X*.213,U*.189,.561,a,12,0.,PI)
	_rect(o-X*.166-U*.043,.093,.094,a)
	_rect(o+X*.166-U*.043,.093,.094,a)
	_disc(o+X*(k%3-1)*.039,.049,b,8)
	for j in range(2):
		var p=q-U*(.096+.079*j)
		var last=p-X*.209
		for t in range(1,7):
			var nx=p+X*(t-3)*.071+U*.021*sin((t+k)*1.613)
			_line(last,nx,.029,b if not j else a)
			last=nx

func _tools(q,k,a,b,c):
	var s=1 if k%2 else -1
	var d=X*.153*s+U*.174
	var z=X*.106*s-U*.092
	if k%3==2:
		for x in [-1,1]:
			_rect(q+X*x*.19,.032,.377,a)
		for j in range(6):
			var t=(j-2.5)*.066
			_rect(q+X*t-U*(.062-.03*absf(j-2.5)),.034,.121,b)
		_line(q-X*.207+U*.144,q+U*.065,.029,b)
		_line(q+U*.065,q+X*.207+U*.144,.029,b)
		return
	_line(q-d,q+d,.047,a)
	_line(q+d*.73-z,q+d*.73+z,.053,b)
	tri(q+d*.73+z,q+d*.73+z+U*.065,q+d*.455+z*1.261,b)
	orbit(q-d*.67+Z*.008,X*.105,U*.112,.655,b,12)

func _link(q,k,a,b,c):
	var s=1 if k%2 else -1
	if k%3!=1:
		for x in [-1,1]:
			var p=q+X*x*.101+U*.065
			_disc(p,.112,a if x==s else b,11)
			tri(p+X*x*.111,p-X*x*.105,q-U*.199,a if x==s else b)
	else:
		for x in [-1,1]:
			_disc(q+X*x*.113+U*.121,.071,a if s==x else b,9)
			_rect(q+X*x*.113-U*.067,.076,.193,a if s==x else b)
			_line(q+X*x*.15+U*.011,q+U*.089,.042,b)

func _timer(q,k,a,b,c):
	var center=q-U*.016
	orbit(center,X*.202,U*.202,.794,b,16)
	_rect(q+U*.213,.133,.059,a)
	var t=TAU*k/8
	_line(center,center+Vector3(sin(t),cos(t),0)*.157,.034,a)
	_line(center,center+Vector3(cos(t),-sin(t),0)*.108,.041,a)
	_disc(center+Z*.004,.044,b,8)
	for s in [-1,1]:
		_line(q+X*s*.144+U*.133,q+X*s*.184+U*.183,.037,a)

func _mail(q,k,a,b,c):
	if k%2==0:
		_rect(q,.481,.298,b)
		for s in [-1,1]:
			_line(q+X*s*.221+U*.119+Z*.006,q-U*.029+Z*.006,.037,c)
		_disc(q-U*.034+Z*.012,.061,a,10)
	else:
		_rect(q,.31,.383,a)
		for s in [-1,1]:
			for j in 4:
				_rect(q+X*s*.16+U*(j-1.5)*.093,.044,.046,a)
		_rect(q+Z*.004,.248,.301,c)
		tri(q-X*.111-U*.112+Z*.008,q+U*.073+Z*.008,q+X*.111-U*.112+Z*.008,b)
		_disc(q+X*.069+U*.091+Z*.008,.036,a,8)

func _camp(q,k,a,b,c):
	var p=q-U*.057
	orbit(p+X*.164,X*.089,U*.085,.548,b,9,-PI*.5,PI*.5)
	quad(p-X*.193+U*.091,p+X*.174+U*.091,p+X*.142-U*.122,p-X*.152-U*.122,a)
	_rect(p+U*.093+Z*.004,.395,.038,b)
	rosette(p+Z*.006,X*.093,U*.096,[c,b],4)
	for x in [-1,1]:
		var q0=q+X*x*.068+U*.084
		_line(q0,q0+X*x*.039+U*.055,.036,b)
		_line(q0+X*x*.039+U*.055,q0+U*(.112+.019*(k%2)),.035,b)

func _course(q,k,a,b,c):
	orbit(q,X*.226,U*.226,.858,b,16)
	var t=k*PI*.118
	var v=Vector3(sin(t),cos(t),0)
	var z=v.cross(Z)
	tri(q+v*.271,q-z*.094,q+z*.094,a)
	tri(q-v*.271,q-z*.094,q+z*.094,b)
	_disc(q+Z*.004,.048,c,8)


func _rays(p:Vector3,r:float,tone:Color,steps:=8):
	for i in steps:
		var t=i*TAU/steps
		var v=X*cos(t)+U*sin(t)
		_line(p+v*(.61*r),p+v*r,.021,tone)

func _arrow(p:Vector3,d:Vector3,h:float,tint:Color):
	var tip=p+d*h
	var wing=d.cross(Z)*.071
	_line(p,tip-d*.074,.047,tint)
	tri(tip,tip-d*.096+wing,tip-d*.096-wing,tint)

func _glyph(ix:int,p:Vector3,a:Color,b:Color,c:Color):
	# One motif for every badge, in Book.badges order.
	var k=ix%8
	var q=p+Z*.012
	var r=q+Z*.012
	var v=Vector3(.695,.72,0)
	match ix:
		0:
			_disc(p-X*.114+U*.132,.073,a,9)
			tri(q+U*.213,q+X*.173,q+X*.014,b)
			tri(q-U*.031-X*.232,q-U*.031+X*.226,q-U*.149,a)
			_line(p-X*.18-U*.173,p+X*.18-U*.173,.026,b)
		1:
			quad(p+U*.252,p+X*.177,p-U*.236,p-X*.177,a)
			tri(q+U*.211,q-U*.159,q-X*.13,b)
			_line(r+X*.062+U*.052,r+X*.108-U*.007,.018,c)
		2:
			_disc(p-U*.057,.154,b,13)
			tri(q-X*.142,q+X*.142,q+U*.25,b)
			rosette(r-U*.027,X*.086,U*.117,[a,c],4)
		3:
			for i in 6:
				var t=i*TAU/6.
				var d=X*cos(t)+U*sin(t)
				var side=d.cross(Z)
				_line(p,p+d*.23,.037,b)
				for n in [-1,1]: _line(p+d*.121,p+d*.178+side*n*.047,.021,b)
			_disc(q,.066,a,7)
		4:
			orbit(p+U*.13,X*.078,U*.105,.682,a,9,0,PI)
			_rect(p,.276,.244,b)
			_rect(q,.189,.211,c)
			rosette(r,X*.092,U*.137,[a,b],4)
			_rect(q-U*.156,.357,.051,a)
		5:
			_disc(p,.128,b)
			_rays(p,.247,a,11)
		6:
			orbit(p,X*.214,U*.209,.76,a,18,.53,TAU)
			tri(q+X*.251-U*.051,q+X*.129-U*.051,q+X*.193+U*.065,b)
			rosette(q,X*.112,U*.129,[a,b],4)
		7:
			quad(p-X*.18+U*.138,p+X*.179+U*.138,p+X*.097-U*.077,p-X*.104-U*.077,b)
			for n in [-1,1]: orbit(q+X*n*.154+U*.065,X*.074,U*.076,.625,a,8)
			_rect(p-U*.113,.046,.103,a)
			_rect(p-U*.166,.216,.045,a)
			rosette(q+U*.061,X*.081,U*.077,[a,c],4)
		8:
			for j in range(3):
				var prev=p-X*.214+U*(j-1)*.102
				for i in range(1,7):
					var next=p+X*(i-3)*.069+U*((j-1)*.102+.034*sin(i*1.62))
					_line(prev,next,.046,a if j==1 else b)
					prev=next
		9: _shore(p,k,a,b,c)
		10: _peaks(p,k,a,b,c)
		11:
			_peaks(p,k,a,b,c)
			_arrow(r-X*.067-U*.094,U,.331,c)
		12:
			_rect(p-U*.161,.379,.044,b)
			_arrow(p-U*.097,U,.319,a)
		13:
			_disc(p-X*.041+U*.129,.079,b)
			_line(p-X*.034+U*.094,p-X*.057-U*.067,.09,a)
			for t in [-1,1]:
				_line(p-X*.04,p+X*.194*t+U*.097,.043,b)
				_line(p-X*.056-U*.053,p+X*.159*t-U*.194,.051,a)
		14:
			_rect(p+X*.144,.132,.42,b)
			_arrow(p-X*.214-U*.194,v,.368,a)
			_line(q+X*.126+U*.124,q+X*.193+U*.066,.021,c)
		15,24:
			_disc(p-U*.065,.133,a,12)
			for j in 4:
				var x=(j-1.5)*.071
				if ix==15: _rect(p+X*x+U*.074,.05,.246-.059*absf(j-1.3),b)
				else: _disc(p+X*x*1.485+U*(.169-.03*absf(j-1.5)),.048,b,7)
			if ix==15: _line(p-X*.084,p-X*.194+U*.063,.054,b)
		16:
			_rect(p-U*.174,.371,.061,b)
			for j in 3:
				var h=p-U*(.118-.078*j)
				_line(h-X*.109,h+X*.109+U*.068,.039,a)
			_rect(p+U*.127,.302,.058,b)
		17:
			for j in 2: _arrow(p+X*(j-.5)*.199-U*.204,U,.416,a if j else b)
		18:
			for n in [-1,1]:
				orbit(p+U*.093*n,X*.132,U*.131,.657,a if n==1 else b,14)
		19: _tools(p,1,a,b,c)
		20:
			for n in [-1,1]:
				tri(p-U*.13,p+X*n*.272+U*.103,p+U*.181,a if n==1 else b)
				_line(p-U*.158,p+X*.083*n-U*.051,.03,b)
		21: _tools(p,2,a,b,c)
		22:
			tri(p-X*.241-U*.159,p+X*.214-U*.159,p+U*.214,b)
			tri(q-X*.084-U*.161,q+X*.081-U*.161,q+U*.047,c)
			_line(p+U*.164-X*.094,p+X*.077+U*.227,.021,a)
		23:
			_arrow(p+U*.17,-U,.316,b)
			for n in [-1,1]: _line(p+X*n*.143-U*.106,p+X*n*.216-U*.064,.027,a)
			_rect(p-U*.192,.307,.027,a)
		25,51:
			if ix==51:
				_rect(p-U*.021,.421,.317,a)
				_rect(p+U*.134,.168,.116,a)
				_rect(q-U*.016,.245,.061,c)
				_rect(q-U*.016,.063,.223,c)
			else:
				orbit(p,X*.228,U*.228,.826,a,16)
				_rect(p,.249,.071,b)
				_rect(p,.073,.246,b)
		26: _link(p,0,a,b,c)
		27:
			_rect(p-U*.059,.372,.261,a)
			_rect(p+U*.087,.438,.085,b)
			_rect(q-U*.036,.061,.311,c)
			for n in [-1,1]: orbit(q+U*.142+X*n*.056,X*.065,U*.063,.53,b,9)
		28,30:
			for n in [-1,1]:
				var j=p+X*n*.109+U*(.071 if ix==28 and n>0 else -.01)
				_disc(j+U*.093,.066,a if n>0 else b,9)
				_rect(j-U*.086,.084,.191,a if n>0 else b)
			if ix==30: _line(q-X*.14,q+X*.141,.037,b)
			else: _line(q-X*.124-U*.056,q+X*.144+U*.062,.038,a)
		29:
			_disc(p+U*.06,.166,a,13)
			tri(p-X*.14,p-U*.239,p+X*.141,a)
			_disc(q+U*.069,.073,c,10)
		31:
			_arrow(p+U*.075-X*.206,X,.426,a)
			_arrow(p-U*.073+X*.206,-X,.426,b)
		32:
			_disc(p+U*.113,.081,b,10)
			_rect(p-U*.083,.152,.192,a)
			_rect(p+X*.112-U*.084,.044,.178,b)
			_line(q+U*.012-X*.061,q-U*.123+X*.071,.037,c)
		33:
			_rect(p,.374,.334,b)
			_rect(q-U*.046,.304,.19,c)
			for n in [-1,1]: _rect(q+X*.102*n+U*.144,.044,.118,a)
			_rect(r-U*.023,.033,.117,a)
		34,35:
			for i in 3:
				_disc(p+X*(i-1)*.102+U*(.061+.048*(i%2)),.106,b,10)
			if ix==34:
				for i in 3: _line(p+X*(i-1)*.108-U*.076,p+X*((i-1)*.108-.042)-U*.179,.026,a)
			else: _arrow(p-U*.122-X*.194,X,.389,a)
		36:
			_line(p-X*.204,p-X*.064-U*.131,.071,b)
			_line(p-X*.069-U*.134,p+X*.207+U*.168,.069,a)
		37:
			_disc(p+U*.137,.076,b,10)
			for n in [-1,1]:
				_line(p,p+X*.223*n+U*.041,.053,b)
				_line(p,p+X*.128*n-U*.184,.047,a)
			_rect(p-U*.043,.1,.163,a)
		38: _timer(p,1,a,b,c)
		39:
			orbit(p,X*.221,U*.221,.829,a,12)
			rosette(q,X*.181,U*.177,[a,b],6)
		40: _mail(p,0,a,b,c)
		41: _mail(p,1,a,b,c)
		42:
			_rect(p-X*.049+U*.033,.272,.338,b)
			_rect(q+X*.071-U*.043,.263,.324,a)
			rosette(r+X*.071-U*.041,X*.083,U*.096,[c,b],4)
		43:
			for n in [-1,1]:
				_rect(p+X*n*.119,.2,.342,a if n<0 else b)
				for j in range(3): _rect(q+X*n*.114+U*(j-1)*.067,.123,.019,c)
		44:
			orbit(p,X*.213,U*.213,.824,b,20)
			rosette(q,X*.149,U*.157,[a,b],8)
			for i in 3: _line(r+X*.045+U*(i-1)*.053,r+X*.244+U*(i-1)*.053,.021,a)
		45:
			tri(p-X*.246+U*.097,p+X*.246+U*.097,p+U*.211,b)
			for j in 3: _rect(p+X*(j-1)*.136-U*.028,.063,.21,a)
			_rect(p-U*.159,.413,.048,b)
		46:
			for s in [-1,1]:
				for t in [-1,1]: _disc(p+X*.094*s+U*.094*t,.071,b if s==t else a,6)
		47: _course(p,2,a,b,c)

		48:
			orbit(p+U*.021,X*.208,U*.19,.001,b,14,PI,TAU)
			_rect(p+U*.031,.471,.049,a)
			for i in 3:
				var t=p+X*(i-1)*.095+U*.093
				_line(t,t+X*.037+U*.059,.031,b)
		49:
			for i in 3: _disc(p+X*(i-1)*.101+U*(.071+.031*(i%2)),.111,b,11)
			_rect(p-U*.075,.252,.176,b)
			_rect(q-U*.11,.252,.043,a)
		50:
			_disc(p-X*.098+U*.117,.078,a,10)
			_rect(p-X*.098-U*.051,.05,.261,a)
			_rect(p+X*.094-U*.029,.043,.321,b)
			for s in [-1,1]: _rect(p+X*(.094+s*.05)+U*.102,.028,.152,b)
			_rect(q+X*.097+U*.035,.127,.03,b)
		52:
			_disc(p+U*.052,.149,a,12)
			quad(p-X*.146+U*.059,p+X*.143+U*.059,p+X*.182-U*.086,p-X*.176-U*.086,a)
			_rect(p-U*.097,.413,.043,b)
			_disc(p-U*.165,.066,b,9)
		53:
			_disc(p+U*.076,.16,b,14)
			orbit(q+U*.076,X*.081,U*.157,.721,c,14)
			_rect(p-U*.171,.126,.092,a)
		54:
			_line(p-X*.178-U*.171,p+X*.192+U*.182,.034,b)
			for j in 4:
				var t=p+v*(j-1.8)*.089
				_line(t,t+X*.174,.058,a)
				_line(t,t+U*.146,.046,b)
		55: _camp(p,k,a,b,c)
		56:
			_disc(p,.217,b,10)
			for j in 6:
				var t=TAU*j/6.
				_disc(q+X*cos(t)*.119+U*sin(t)*.119,.041,c,6)
			_disc(q,.049,a,6)
		57:
			orbit(p-U*.016,X*.219,U*.208,.001,b,12,0.,PI)
			_rect(p-U*.104,.141,.163,a)
			for n in [-1,1]: _disc(q+X*.098*n+U*.067,.036,c,8)
		58:
			quad(p+U*.237,p+X*.195+U*.063,p-U*.171,p-X*.194+U*.066,b)
			tri(q+U*.23,q+X*.186+U*.064,q+U*.066,a)
			_line(q-U*.145,q+X*.063-U*.227,.029,a)
		59:
			for n in [-1,1]:
				var o=p+X*n*.124
				orbit(o,X*.121,U*.121,.677,b,13)
				_line(o-X*.03-U*.051,o+X*.045+U*.043,.023,a)
			_rect(q,.062,.052,a)
		60:
			_rays(p,.255,b,10)
			rosette(q,X*.125,U*.133,[a,b],5)
		61:
			_disc(p-U*.035,.171,a,12)
			for j in range(4):
				var t=TAU*j/4.
				_disc(q+X*cos(t)*.093+U*(sin(t)*.091-.03),.035,c,7)
			for n in [-1,1]: _line(p+U*.109,p+U*.213+X*.121*n,.061,b)
		62:
			_rect(p+U*.077,.347,.176,b)
			for n in [-1,1]:
				_line(q+U*.137+X*n*.145,q+U*.046,.031,c)
				_line(p+X*.201*n-U*.087,p+X*.107*n-U*.144,.027,a)
				_line(p+X*.107*n-U*.144,p-U*.081,.031,a)
		63:
			orbit(p+U*.109,X*.101,U*.117,.697,a,9,0,PI)
			_rect(p-U*.039,.316,.323,b)
			_rect(q-U*.108,.223,.087,c)
			for n in [-1,1]: _rect(q+X*.089*n+U*.046,.045,.141,a)
