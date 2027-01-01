extends RefCounted
## Relief and sewing are real geometry, sharing the station's sun, mist and cutaway.
const X=Vector3.RIGHT
const U=Vector3.UP
const Z=Vector3.BACK
const GOLD=Color("dba460")
const SUN=Color("ffe2a2")
const INK=Color("223145")
const RED=Color("c63a2e")
const WAX=Color("a72326")
const HIDE=Color("713e2c")
const OAK=Color("935632")
const BARK=Color("563629")
const IVORY=Color("fff1cc")
const METAL=Color("375768")
const BRASS=Color("a76232")
const DARK=Color("482634")

# Horizontal octagon. Offset alternating edges for radiused lid and leather seams.
static func ring(m,p:Vector3,r:Vector3,b:float,c:Color,detail:bool=true):
	if not detail:
		m.box(p,r,c)
		return
	var x=r.x*.5
	var z=r.z*.5
	var h=U*r.y*.5
	var bevel=minf(b,minf(x,z)*.8)
	var edge=[Vector3(x-bevel,0,z),Vector3(-x+bevel,0,z),Vector3(-x,0,z-bevel),Vector3(-x,0,-z+bevel),Vector3(-x+bevel,0,-z),Vector3(x-bevel,0,-z),Vector3(x,0,-z+bevel),Vector3(x,0,z-bevel)]
	for k in 8:
		var a=p+edge[k]
		var d=p+edge[(k+1)%8]
		var tone=c*[.97,.82,.74,.64,.76,.91,.99,1.12][k]
		m.band(a-h,d-h,d+h,a+h,tone*.79,tone)
		m.tri(p+h,a+h,d+h,c*1.12)
		m.tri(p-h,d-h,a-h,c*.53)

static func stud(m,p:Vector3,n:Vector3,s:float,dye:Color):
	m.pole(p-n*.005,p+n*s*.51,s,s*.74,dye,6)

static func seal(m,c:Vector3,n:Vector3,r:float,level:int):
	m.pole(c-n*r*.14,c+n*r*.3,r,r*.93,WAX,8)
	if level>0:
		m.pole(c+n*r*.26,c+n*r*.49,r*.74,r*.78,Color("f04932"),9)
		var v=c+n*r*.504
		var x=U.cross(n)
		m.tri(v-x*r*.45-U*r*.21,v+U*r*.46,v+x*r*.45-U*r*.21,SUN)
		m.tri(v-x*r*.30-U*r*.21,v,v+x*r*.29-U*r*.21,RED)

static func letter(m,p:Vector3,s:float,n:Vector3,level:int):
	var x=U.cross(n)*s
	var h=U*s
	var f=p+n*.026*s
	m.box(p,Vector3(1.,.563,.049)*s,Color("dfb57a"))
	var lb=f-x*.495-h*.277
	var rb=f+x*.495-h*.277
	var lt=lb+h*.55
	var rt=rb+h*.55
	var tip=f-h*.083+n*s*.035
	m.tri(lb,lt,tip,Color("ebcc98"))
	m.tri(rb,rt,tip,IVORY)
	m.tri(lt,rt,tip,Color("fff7dc"))
	m.tri(lb,rb,tip,Color("f5d59f"))
	for side in [-1,1]:m.pole(f+x*.488*side+h*.26,tip,.014*s,.019*s,BRASS,4,false)
	seal(m,tip+n*.009*s,n,s*.104,level)

static func _roof(m,p:Vector3,zone:int,l:int):
	# A rolled eave with closed end caps, a recessed gable and a snow blanket.
	var slices=[6,10,14,18][l]
	var last=Vector3.ZERO
	var old=Vector3.ZERO
	var prev=1.
	for j in range(slices+1):
		var a=PI*j/slices
		var q=p+Vector3(-.524*cos(a),.214*sin(a),0.)
		var light=.81+.20*sin(a)+.10*cos(a-.79)
		var drift=q+U*(.022+.067*sin(a)+.02*sin(3.*a+.62))
		if j>0:
			var c=Color("42616c")
			var deep=Z*.345
			var tip=deep+Z*.018
			m.band(last-deep,last+deep,q+deep,q-deep,c*prev,c*light)
			for side in [-1,1]:
				var b=Z*.302*side
				m.tri(p+b,last+b,q+b,RED*(.779+.13*sin(a)))
				m.quad(last+b,q+b,q+tip*side,last+tip*side,HIDE)
				m.pole(last+tip*side,q+tip*side,.023,.025,GOLD if zone!=3 else IVORY,5,false)
			if zone==3:
				var d=deep*1.028
				m.band(last+d,old+d,drift+d,q+d,Color("acccde"),Color("d7f3ff"))
				m.band(last-d,old-d,drift-d,q-d,Color("8ab1c7"),Color("d7f3ff"))
				m.band(old-d,old+d,drift+d,drift-d,Color("f2fcff")*prev,Color("f2fcff")*light)
				if j in [1,slices]:
					var e=drift if j==slices else old
					m.band(e-d-U*.057,e+d-U*.057,e+d,e-d,Color("81bad5"),Color("effbff"))
				if l>1 and j%4==1:
					m.pole(q+d, q+d-U*(.049+.027*sin(j)),.018,0.,Color("aeebff"),5)
			elif l>0 and j%3==0:
				m.pole(q-deep,q+deep,.012,.012,Color("70919a"),5,false)
		last=q
		old=drift
		prev=light
	m.box(p-U*.008,Vector3(1.05,.032,.71),BARK)
	for side in [-1,1]:
		var a=p+X*.51*side
		m.pole(a-Z*.354,a+Z*.354,.036,.036,BRASS,6)
		if l>1:stud(m,a+Z*.356,Z,.026,SUN)

static func mailbox(m,p:Vector3,zone:int,l:int):
	var rich=l>=1
	# The post carries the load into a tapered stone shoe.
	ring(m,p+U*.074,Vector3(.405,.176,.384),.079,Color("626577"),rich)
	m.pole(p+U*.134,p+U*.71,.132,.121,OAK,8)
	for side in [-1,1]:
		m.pole(p+U*.36+X*.065*side,p+U*.722+X*.376*side,.054,.064,OAK,5)
	for h in [.19,.35,.64]:
		m.pole(p+U*h,p+U*(h+.046),.146,.149,METAL,8)
		if rich:stud(m,p+U*(h+.022)+Z*.142,Z,.021,GOLD)
	ring(m,p+U*.738,Vector3(1.056,.107,.668),.045,BARK,rich)
	ring(m,p+U*.788,Vector3(1.08,.036,.684),.057,GOLD,rich)
	# Set the body behind the mouth so the letter slot has an actual interior.
	ring(m,p+U*1.164-Z*.054,Vector3(.879,.739,.418),.061,RED,rich)
	m.box(p+U*1.329+Z*.153,Vector3(.771,.175,.035),Color("201b28"))
	ring(m,p+U*1.033+Z*.18,Vector3(.834,.448,.155),.028,Color("d74832"),rich)
	ring(m,p+U*1.455+Z*.176,Vector3(.857,.117,.152),.024,Color("e34530"),rich)
	for side in [-1,1]:
		var a=p+X*.404*side
		m.box(a+Z*.205+U*1.16,Vector3(.074,.704,.136),RED*.91)
		m.box(a+Z*.268+U*1.045,Vector3(.026,.424,.022),BRASS)
		if rich:
			for h in [.846,1.207,1.457]:
				stud(m,a+Z*.269+U*h,Z,.018,SUN)
			for dz in [-1,1]:
				var strip=a+X*.03*side+Z*(.103 if dz>0 else -.222)
				m.box(strip+U*1.157,Vector3(.024,.705,.027),WAX)
			# Side panel with hinged fittings and an enamel wing.
			var b=a+X*.041*side+U*1.134-Z*.064
			m.box(b,Vector3(.021,.432,.282),WAX)
			m.box(b+X*.01*side,Vector3(.025,.397,.254),RED)
			var axis=X*side
			var hub=b+axis*.021
			m.pole(hub,hub+axis*.014,.117,.112,GOLD,12)
			m.pole(hub+axis*.013,hub+axis*.023,.1,.104,METAL,12)
			for k in 3:
				var q=hub+axis*.024+U*(.025-k*.032)+Z*.058
				m.pole(q,q-Z*(.139-k*.019)+U*.034,.015,.006,IVORY,5)
			for sign_ in [-1,1]:
				stud(m,hub+U*.15*sign_,axis,.019,SUN)
			for h in [.897,1.18]:
				m.pole(a+Z*.276+U*h,a+Z*.276+U*(h+.072),.025,.026,GOLD,6)
	# Brass mouth with two different depths and rolled drip guard.
	m.box(p+U*1.26+Z*.224,Vector3(.73,.035,.145),BRASS)
	m.pole(p+U*1.27+Z*.302-X*.365,p+U*1.27+Z*.302+X*.365,.011,.012,SUN,5)
	var edge=p+U*1.386+Z*.343
	m.quad(edge-X*.376,edge+X*.376,edge+X*.376-Z*.128+U*.055,edge-X*.376-Z*.128+U*.055,GOLD)
	m.box(edge-U*.012,Vector3(.772,.031,.031),BRASS)
	m.box(edge+U*.002,Vector3(.751,.011,.035),SUN)
	m.box(p+U*1.515,Vector3(1.01,.103,.654),WAX)
	m.box(p+U*1.548,Vector3(1.04,.026,.671),BRASS)
	_roof(m,p+U*1.572,zone,l)
	letter(m,p+U*1.041+Z*.272,.475,Z,l)
	if rich:
		letter(m,p+U*1.152-Z*.282,.46,-Z,l)
		var centre=p+Z*.319+U*1.665
		stud(m,centre,Z,.071,GOLD)
		for side in [-1,1]:
			for k in 2:
				var q=centre+X*.063*side-U*(.004+k*.036)
				m.pole(q,q+X*side*(.121-.035*k)+U*.033,.015,.008,SUN,5,false)
		for k in 3:
			var step=p+U*(.837+.119*k)+Z*.261-X*.327
			m.box(step,Vector3(.063,.018,.014),RED*.77)
	if l>1:
		for side in [-1,1]:
			for k in 5:
				var edge_wood=p+U*.722+X*(.184+(.053*k))*side+Z*.335
				m.tri(edge_wood,edge_wood+U*.01,edge_wood+U*.005+X*.082,HIDE*1.45)
			m.box(p+U*1.02+X*.325*side+Z*.269,Vector3(.038,.129,.028),BRASS)
			stud(m,p+U*1.037+X*.325*side+Z*.285,Z,.021,INK)
	if zone==3:
		for k in [-1,1]:m.stone(p+X*.142*k+U*.105,Vector3(.132,.128,.194),Color("c6eaff"),6)

# Folded postal cartons keep a flat load-bearing lid for the existing
# presentation in tide_art. Only the satchel beside the tent has a handle.
static func parcel(m,p:Vector3,s:float,card:Color,l:int):
	var cloth=Color("f1d9a4")
	var rich=l>=1
	ring(m,p+U*.208*s,Vector3(.681,.388,.451)*s,.037*s,card,rich)
	ring(m,p+U*.035*s,Vector3(.687,.057,.458)*s,.038*s,card*.74,rich)
	ring(m,p+U*.329*s,Vector3(.696,.034,.468)*s,.042*s,BARK,rich)
	ring(m,p+U*.376*s,Vector3(.708,.094,.478)*s,.045*s,card.lerp(IVORY,.17),rich)
	# The second webbing loop crosses the first atop the lid.
	m.box(p+U*.222*s,Vector3(.058,.429,.488)*s,cloth)
	m.box(p+U*.221*s,Vector3(.718,.438,.043)*s,cloth)
	for side in [1,-1]:
		var lbl=p+Vector3(-.17*side,.223,.234*side)*s
		m.box(lbl,Vector3(.207,.117,.014)*s,IVORY)
		var n=Z*side
		var seal_at=lbl+X*.332*s*side
		if rich:
			for i in 3:m.box(lbl+(U*(.028-.028*i)+n*.009)*s,Vector3(.14-.027*i,.009,.005)*s,BRASS*.72)
			m.box(seal_at,Vector3(.131,.142,.018)*s,Color("e8b372"))
			for k in [-1,1]:
				m.box(p+Vector3(side*.322,.063,k*.209)*s,Vector3(.067,.094,.065)*s,HIDE)
				if l>=2:stud(m,p+Vector3(side*.326,.074,k*.242)*s,Z*k,.015*s,GOLD)
		if side==1 or rich:seal(m,seal_at+n*.013*s,n,.061*s,l)
		var axis=side*X
		var edge=p+axis*s*.344+U*.299*s
		for k in [-1,1]:
			var a=edge+Z*.182*k*s
			var b=edge-U*.168*s
			m.tri(a,b,a-U*.168*s,card*.71)
			if rich:m.pole(a,b,.007*s,.006*s,BRASS,4,false)
	if l>1:
		m.box(p+U*.236*s+Z*.246*s,Vector3(.014,.316,.006)*s,BRASS)
		for k in [-1,1]:
			for j in 4:
				var at=p+Vector3(k*.303,.363+j*.012,.24)*s
				m.tri(at,at-X*.059*s*k,at+U*.006*s,card*.58)

static func satchel(m,p:Vector3,l:int):
	var color=Color("915033")
	var flap=Color("bc673d")
	var seam=Color("ffcc86")
	var rich=l>=1
	ring(m,p+U*.226,Vector3(.42,.44,.632),.064,color,rich)
	ring(m,p+U*.069,Vector3(.437,.096,.656),.072,BARK,rich)
	# Upper roll hinges on the left. The visible side faces the player.
	var samples=4 if l==0 else 9
	var prev=p
	for k in range(samples+1):
		var a=k*PI/samples
		var at=p-X*.225*cos(a)+U*(.438+.113*sin(a))
		if k:
			var d=Z*.297
			m.band(prev-d,prev+d,at+d,at-d,flap*(.85+.17*sin(a-.43)),flap*(.88+.16*sin(a)))
			for side in [1,-1]:
				m.tri(prev+d*side,at+d*side,p+U*.415+d*side,color*.73)
				if rich:m.pole(prev+d*side,at+d*side,.009,.01,GOLD,4,false)
		prev=at
	ring(m,p+X*.212+U*.379,Vector3(.052,.205,.576),.024,flap,rich)
	ring(m,p+X*.212+U*.278,Vector3(.055,.027,.561),.012,HIDE,rich)
	for side in [-1,1]:
		var q=p+Z*.174*side
		m.box(q+X*.239+U*.278,Vector3(.027,.349,.059),BARK)
		m.box(q+X*.254+U*.259,Vector3(.018,.085,.088),GOLD)
		if rich:
			m.box(q+X*.265+U*.259,Vector3(.011,.061,.066),HIDE)
			m.box(q+X*.276+U*.259,Vector3(.016,.046,.019),SUN)
			for k in 4:stud(m,q+X*.255+U*(.128+k*.022),X,.006,INK)
			m.pole(q+U*.438+X*.221,q+U*.562+X*.035,.026,.024,HIDE,5)
			m.pole(q+U*.562+X*.035,q+U*.517-X*.153,.024,.026,HIDE,5)
		m.pole(p+Z*.12*side+U*.538,p+Z*.089*side+U*.638,.026,.023,HIDE,6)
		if rich:stud(m,p+Z*.11*side+U*.549,U,.028,BRASS)
	m.pole(p-Z*.096+U*.64,p+Z*.096+U*.64,.03,.03,BARK,7)
	letter(m,p+Z*.326+U*.251,.282,Z,l)
	stud(m,p+U*.365+X*.239,X,.052,GOLD)
	if l>1:
		for k in 11:
			var q=p+U*.302+X*.241+Z*(-.247+.046*k)
			m.pole(q,q+Z*.025,.004,.004,seam,4,false)
		m.pole(p-X*.095-Z*.115+U*.538,p-X*.096-Z*.323+U*.326,.012,.012,GOLD,5)
		m.box(p-X*.101-Z*.334+U*.261,Vector3(.087,.15,.018),IVORY)

static func mast(m,p:Vector3,h:float,zone:int):
	m.pole(p-U*.03,p+U*.16,.224,.174,Color("53556b"),7)
	m.pole(p+U*.05,p+U*h,.091,.051,OAK,9)
	for bound in [[.115,.358,.129],[.343,.392,.135],[h-1.,h-.941,.081],[h-.22,h-.157,.081],[h-.102,h+.025,.069]]:
		var radius=bound[2]
		var pos=p+U*bound[0]
		m.pole(pos,p+U*bound[1],radius,radius*.98,METAL,8)
		m.pole(pos,pos+U*.019,radius+.005,radius+.004,GOLD,8,false)
	for side in [-1,1]:
		var hook=p+X*.081*side+U*(h-.227)
		m.pole(hook,hook-U*.715,.009,.009,BRASS,5)
	m.stone(p+U*(h+.059),Vector3(.102,.133,.102),GOLD,7)
	m.pole(p+U*(h+.13),p+U*(h+.236),.055,.008,SUN,6)
	if zone==3:m.stone(p+U*.108,Vector3(.267,.146,.238),Color("d3eafd"),7)

static func _cloth(x:float,v:float,s:float)->Vector3:
	var billow=sin(x*4.87-.49+.61*v)
	var span=.709+.027*sin(x*3.17+.65)
	return Vector3(x,-v*span-.042*x+.035*sin(x*4.61-v*.61),s*.013+.147*x*billow+.021*sin(v*6.7)*x)
const CUTS=[.036,.121,.156,.243,.297,.438,.61,.812,.965,1.16,1.36,1.54]
const ROWS=[0.,.065,.27,.5,.73,.935,1.]

# Place the winged seal in the triangles of the cloth, on both faces.
static func _stitch(x:float,v:float,side:int,rise:float=.005)->Vector3:
	var i=1
	var j=1
	while CUTS[i]<x:i+=1
	while ROWS[j]<v:j+=1
	var a=_cloth(CUTS[i-1],ROWS[j-1],side)
	var c=_cloth(CUTS[i],ROWS[j],side)
	var u=inverse_lerp(CUTS[i-1],CUTS[i],x)
	var w=inverse_lerp(ROWS[j-1],ROWS[j],v)
	var b=_cloth(CUTS[i],ROWS[j-1],side) if u>w else _cloth(CUTS[i-1],ROWS[j],side)
	return a*(1.-maxf(u,w))+b*absf(u-w)+c*minf(u,w)+Z*side*rise

static func _wings(m,side:int):
	var x=.686
	for sign_ in [-1,1]:
		for row in 3:
			var a=x+sign_*(.085-row*.015)
			var b=x+sign_*(.373-row*.066)
			var v=.365+row*.124
			for i in 4:
				var l=i*.25
				var r=l+.25
				var u0=lerpf(a,b,l)
				var u1=lerpf(a,b,r)
				var low=v-.157*l*l
				var high=v-.157*r*r
				m.band(_stitch(u0,low,side),_stitch(u1,high,side),_stitch(u1,high+.098-.077*r,side),_stitch(u0,low+.098-.077*l,side),IVORY,SUN)
	var centre=_stitch(x,.51,side,.019)
	for i in 12:
		var a=i*PI/6.
		var b=a+PI/6.
		var p=_stitch(x+cos(a)*.134,.51+sin(a)*.211,side,.011)
		var q=_stitch(x+cos(b)*.134,.51+sin(b)*.211,side,.011)
		var h=_stitch(x+cos(a)*.099,.51+sin(a)*.159,side,.014)
		var j=_stitch(x+cos(b)*.099,.51+sin(b)*.159,side,.014)
		m.quad(p,q,j,h,SUN if i<6 else IVORY)
		m.tri(centre,h,j,WAX if i<6 else RED)
		if i%3==0:
			var prev=_stitch(x+cos(a-.785)*.038,.51+sin(a-.785)*.053,side,.023)
			var peak=_stitch(x+cos(a)*.076,.51+sin(a)*.132,side,.023)
			var nxt=_stitch(x+cos(a+.785)*.038,.51+sin(a+.785)*.053,side,.023)
			m.quad(centre+Z*.006*side,prev,peak,nxt,IVORY)

static func pennant(m,dye:Color):
	# Two closed folds with a swallow-tail notch. The old gust track rotates the pole attachment.
	var cuts=CUTS
	var rows=ROWS
	for k in range(1,cuts.size()):
		var cloth=IVORY if k==3 else (GOLD if k==2 or k==4 else dye)
		for j in range(1,rows.size()):
			var positions=[]
			for side in [-1,1]:
				var points=[]
				for ij in [[k-1,j-1],[k,j-1],[k,j],[k-1,j]]:
					var v=rows[ij[1]]
					var x=cuts[ij[0]]
					if x>.965:x-=.437*(1.-absf(2.*v-1.))*(x-.965)/.575
					points.append(_cloth(x,v,side))
				positions.append(points)
				var shade=cloth*(.79+.17*side*cos(cuts[k]*4.87+.54*rows[j]))
				if j==1 or j==6:shade=shade.lerp(BRASS,.41)
				m.band(points[0],points[1],points[2],points[3],shade*1.112,shade*.938)
			var a=positions[0]
			var b=positions[1]
			if j==1:m.quad(a[0],a[1],b[1],b[0],GOLD)
			if j==6:m.quad(a[2],a[3],b[3],b[2],HIDE)
			if k==1:m.quad(a[3],a[0],b[0],b[3],GOLD)
			if k==cuts.size()-1:m.quad(a[1],a[2],b[2],b[1],HIDE)
	for side in [-1,1]:_wings(m,side)
	for y in [.056,.36,.665]:
		m.pole(-U*(y+.032),-U*y,.076,.073,GOLD,7)
		m.pole(-U*(y+.032),X*.104-U*(y+.032),.024,.022,BRASS,5)
		stud(m,X*.093-U*(y+.027)+Z*.014,Z,.021,SUN)

static func garland(m,a:Vector3,b:Vector3,color:Color,k:int):
	var split=a.lerp(b,.52)-U*.025+X*(.043+.028*sin(k))
	var low=split-U*(.486+.064*cos(1.12*k))+X*(.12+.14*sin(k*2.))
	var left=a.lerp(b,.072)
	var right=a.lerp(b,.928)
	var d=X*.016
	m.wash(left,split,low,color*.77,color*1.09,color*.89)
	m.wash(split,right,low,color*1.09,color*.62,color*.89)
	m.wash(left+d,low+d,split+d,color*.86,color*.68,color)
	m.wash(split+d,low+d,right+d,color,color*.81,color*.71)
	for pair in [[left,split],[split,right],[right,low],[low,left]]:
		m.quad(pair[0],pair[1],pair[1]+d,pair[0]+d,color*.73)
	m.pole(left,low,.009,.006,color*.62,4,false)
	m.pole(right,low,.009,.006,color*.83,4,false)
	m.pole(a,a-U*.068,.023,.026,GOLD,5)
