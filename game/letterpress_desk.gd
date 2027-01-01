extends RefCounted
## Near-field companion to the original sorting desk. All coordinates are local.
## One opaque surface per existing node. The caller owns caching and signal timing.
const Tools=preload("res://silversmith.gd")
const O=Vector3.ZERO
const X=Vector3.RIGHT
const U=Vector3.UP
const Z=Vector3.BACK
const MAST=Vector3(.6,0.,-.25)
const LAMP=MAST+U*2.02
const SLOT=Vector3(.295,.93,.035)
const NIGHT=Color("10283d")
const NAVY=Color("1d425d")
const MARINE=Color("205573")
const BOTTLE=Color("07434b")
const TEAL=Color("107378")
const TURQUOISE=Color("299f99")
const SEA=Color("86d7c5")
const SILVER=Color("b5cee1")
const EDGE=Color("eff9f6")
const PEWTER=Color("56758d")
const GOLD=Color("dca565")
const LIGHT=Color("ffe0a3")
const BRONZE=Color("925230")
const CHERRY=Color("803e29")
const CEDAR=Color("bc7140")
const CREAM=Color("fff0cd")
const SCARLET=Color("dc392a")
const WINE=Color("892435")
const ROSE=Color("f76839")
const GLASS=[Color("5c96b3"),Color("20f5b0"),Color("ffad36"),Color("333b5a")]

# Horizontal octagon. Profiles consist of (height, half width, half depth,
# corner inset). Closed ends are optional where two courses meet.
func _case(m,profiles:Array,colors:Array,top=false,bottom=false):
	var prev=[]
	for k in profiles.size():
		var r=profiles[k]
		var w=r[1]
		var d=r[2]
		var b=r[3]
		var p=U*r[0]
		var corners=[p+Vector3(w-b,0,d),p+Vector3(-w+b,0,d),p+Vector3(-w,0,d-b),p+Vector3(-w,0,-d+b),p+Vector3(-w+b,0,-d),p+Vector3(w-b,0,-d),p+Vector3(w,0,-d+b),p+Vector3(w,0,d-b)]
		for i in 8:
			var j=(i+1)%8
			if k:m.quad(prev[i],prev[j],corners[j],corners[i],colors[k-1])
			if not k and bottom:m.tri(p,corners[j],corners[i],colors[0]*.55)
			if k==profiles.size()-1 and top:m.tri(p,corners[i],corners[j],colors[-1])
		prev=corners

# Framed rectangular panels in any face. The mitres reflect the key light.
func _bead(m,p,a,b,t,depth,c):
	var n=a.cross(b).normalized()
	var inner_a=a-a.normalized()*t
	var inner_b=b-b.normalized()*t
	for side in [-1.,1.]:
		var rise=n*depth
		m.quad(p-side*a-b,p-side*a+b,p-side*inner_a+inner_b+rise,p-side*inner_a-inner_b+rise,c*(1.+side*.075))
		m.quad(p-a+side*b,p+a+side*b,p+inner_a+side*inner_b+rise,p-inner_a+side*inner_b+rise,c*(1.-side*.17))

func _rivets(m,p,a,b,n,r,col):
	for x in [-1.,1.]:
		for y in [-1.,1.]:
			var q=p+a*x+b*y
			m.tube(q-n*.002,q+n*r*.46,r,col,6,r*.76)

# Thick cast feather with a distinct root, raised spine and polished tip.
func _quill(m,p,a,n,reach:float,lift:float,w:float,h:float):
	var v=p+a*reach*.49+U*lift*.29
	var tip=p+a*reach+U*lift
	var lo=p-U*w
	var hi=p+U*w
	var mid=v+n*h
	var foot=v-U*w*.91
	var crown=v+U*w*1.06
	m.quad(lo,hi,crown,foot,PEWTER)
	m.tri(crown,foot,tip,PEWTER)
	var edge=p+n*h*.78
	m.quad(lo,edge,mid,foot,PEWTER)
	m.quad(edge,hi,crown,mid,SILVER)
	m.tri(foot,mid,tip,SILVER)
	m.tri(mid,crown,tip,EDGE)
	m.tri(hi,lo,edge,NAVY)

func _letter(m,p,n,s,rich):
	var a=U.cross(n)
	var l=a*.171*s
	var h=U*.105*s
	m.kind(2)
	m.box(p-n*.003*s,Vector3(.192,.124,.016)*s,NIGHT,O,.23)
	m.box(p+n*.01*s,Vector3(.183,.116,.012)*s,GOLD,O,.18)
	var q=p+n*.023*s
	m.panel(q,l,h,m.VELLUM,CREAM)
	m.tri(q-l+h+n*.001*s,q+l+h+n*.001*s,q-h*.29+n*.006*s,BRONZE)
	m.tri(q-l+h+n*.003*s,q+l+h+n*.003*s,q-h*.16+n*.012*s,CREAM)
	for side in [-1.,1.]:
		m.tube(q+side*l-h+n*.001*s,q+side*l*.34+h*.22+n*.003*s,.0035*s,BRONZE,5)
	var seal=q-h*.105+n*.012*s
	if rich:
		m.jewel(seal,n,U,.052*s,m.SEAL,16,WINE,.36)
	else:
		m.tube(seal-n*.006*s,seal+n*.012*s,.049*s,SCARLET,9,.039*s)

func _plate(m,side:float):
	var n=Z*side
	var right=X*side
	var p=U*.418+n*.266
	m.kind(4)
	m.box(p,Vector3(.389,.226,.012),BOTTLE,O,.057)
	m.box(p+n*.008,Vector3(.371,.208,.009),TEAL,O,.067)
	m.kind(2)
	_bead(m,p+n*.017,right*.367,U*.203,.009,.004,GOLD)
	_bead(m,p+n*.0175,right*.351,U*.187,.004,.002,SEA)
	for s in [-1.,1.]:
		for i in 3:
			var q=p+n*.019+right*.173*s+U*(.046-i*.042)
			_quill(m,q,right*s,n,.155-i*.021,.042-i*.008,.019,.014)
	m.panel(p+n*.018+U*.151,right*.162,U*.014,m.BRAID)
	m.panel(p+n*.018-U*.153,right*.162,U*.014,m.BRAID)
	_letter(m,p+n*.029,n,1.,true)
	_rivets(m,p+n*.019,right*.323,U*.16,n,.009,LIGHT)
	# Corner guards stand proud of the enamel rather than sitting in its plane.
	for s in [-1.,1.]:
		var col=p+right*.432*s
		m.box(col,Vector3(.028,.262,.019),NAVY,O,.25)
		m.panel(col+n*.0194,right*.015,U*.238,m.BRAID)
		for k in [-1.,1.]:
			m.box(col+U*.218*k,Vector3(.037,.022,.026),GOLD,O,.14)

func _side(m,s:float):
	var n=X*s
	var a=-Z*s
	var p=n*.482+U*.415
	m.kind(4)
	m.box(p,Vector3(.012,.226,.184),BOTTLE,O,.112)
	m.kind(2)
	_bead(m,p+n*.013,a*.181,U*.221,.012,.005,SILVER)
	m.panel(p+n*.0132,a*.167,U*.207,m.NAVY,Color("99ffc9"))
	m.panel(p+n*.014-U*.136,a*.135,U*.049,m.ACANTHUS)
	m.jewel(p+n*.015-U*.016,n,U,.078,m.ROSE,12,SILVER,.24)
	# A two-socket hinged lifting handle.
	var grip=p+n*.02+U*.135
	for k in [-1.,1.]:
		var v=grip+a*.112*k
		m.tube(v-n*.012,v+n*.036,.028,GOLD,8,.023)
		m.tube(v+n*.025,v+n*.048-U*.047,.013,PEWTER,7)
	m.tube(grip-a*.115+n*.048-U*.047,grip+a*.115+n*.048-U*.047,.014,GOLD,8)
	m.kind(4)
	m.tube(grip-a*.075+n*.048-U*.047,grip+a*.075+n*.048-U*.047,.018,CHERRY,9)

func _cabinet(m):
	m.kind(2)
	_case(m,[[0.,.506,.27,.058],[.016,.538,.296,.074],[.072,.538,.296,.074],[.088,.521,.287,.066],[.096,.519,.283,.065],[.113,.526,.29,.069],[.131,.487,.266,.064]],[PEWTER,NAVY,MARINE,GOLD,BRONZE,LIGHT],true,true)
	m.kind(4)
	_case(m,[[.124,.484,.264,.057],[.156,.484,.264,.057],[.651,.484,.264,.057],[.682,.498,.275,.064]],[BOTTLE,TEAL,BOTTLE])
	for side in [-1.,1.]:
		_plate(m,side)
		_side(m,side)
	m.kind(2)
	_case(m,[[.66,.487,.268,.05],[.682,.507,.283,.058],[.706,.521,.29,.066],[.729,.562,.308,.07],[.76,.567,.318,.072]],[NAVY,TURQUOISE,SILVER,NIGHT],true)

func _worktop(m):
	# Oak apron, inset ivory and scarlet airmail strip, rolled bronze corner rail.
	m.kind(4)
	_case(m,[[.738,.611,.308,.069],[.751,.662,.35,.072],[.769,.675,.353,.074],[.848,.675,.353,.074],[.861,.68,.361,.074]],[NIGHT,BRONZE,CHERRY,CEDAR],false,true)
	for s in [-1.,1.]:
		var n=Z*s
		var a=X*s
		var p=U*.804+n*.354
		m.panel(p,a*.596,U*.04,m.WOOD)
		m.panel(X*.676*s+U*.802,-n*.27,U*.042,m.WOOD)
		# The brass edging and paper strip sit down in the wood lip.
		m.box(p+n*.002,Vector3(.485,.033,.0035),NIGHT,O,.083)
		for i in 14:
			var q=p+n*.0064+a*(i*.065-.471)-U*.021
			var edge=q+U*.042+a*.027
			m.quad(q,q+a*.065,edge+a*.065,edge,[CREAM,SCARLET][i%2])
		for side in [-1.,1.]:
			m.box(p+U*.025*side+n*.006,Vector3(.48,.003,.0025),GOLD)
			var cap=p+a*.543*side+n*.005
			m.box(cap,Vector3(.04,.04,.006),BRONZE,O,.28)
			m.tube(cap+n*.004,cap+n*.011,.018,LIGHT,8,.012)
	m.kind(2)
	_case(m,[[.852,.68,.358,.074],[.864,.693,.373,.074],[.876,.693,.373,.074],[.884,.688,.37,.074],[.905,.688,.37,.074],[.92,.679,.361,.071]],[BRONZE,GOLD,NAVY,CEDAR,GOLD],true)
	for s in [-1.,1.]:
		m.panel(U*.894+Z*.3706*s,X*.61*s,U*.0103,m.BRAID)
		# A thin leather pad is the actual supporting surface, y = 0.93.
		var q=Vector3(SLOT.x*s,SLOT.y,SLOT.z)
		m.kind(4)
		m.box(q-U*.005,Vector3(.2745,.0046,.273),BOTTLE,O,.115)
		m.panel(q,X*.254,-Z*.253,m.NAVY,Color("94f7d0"))
		_bead(m,q-U*.00007,X*.26,-Z*.259,.004,.00007,GOLD)
		for k in [-1.,1.]:
			var mark=q+Z*.243*k+U*.00024
			m.quad(mark-X*.205-Z*.0015,mark-X*.205+Z*.0015,mark+X*.205+Z*.0015,mark+X*.205-Z*.0015,SEA)
		for l in [-1.,1.]:
			for k in [-1.,1.]:
				var end=q+X*.245*l+Z*.245*k+U*.00056
				m.tri(end,end-X*.039*l,end-Z*.039*k,GOLD)
				m.tri(end-X*.021*l-Z*.021*k,end-X*.039*l-Z*.021*k,end-X*.021*l-Z*.039*k,SEA)
	# Three long exposed walnut rails running around the two sorting pads.
	m.panel(U*.92035-Z*.295,X*.595,-Z*.054,m.WOOD)
	m.panel(U*.92035+Z*.331,X*.598,-Z*.021,m.WOOD)
	m.panel(U*.92035,X*.017,-Z*.309,m.WOOD)
	for s in [-1.,1.]:
		m.panel(U*.92035+X*.599*s,X*.027,-Z*.285,m.WOOD)

func _mast(m):
	m.kind(2)
	var stem=MAST
	# Mill a flat into the tray side only. The centreline and the two
	# receiving strut anchors stay on the same vertical as the old post.
	var shaft=m.verts.size()
	m.lathe(stem,[Vector3(.029,.906,.029),Vector3(.028,1.29,.028),Vector3(.028,1.312,.028),
		Vector3(.028,1.438,.028),Vector3(.028,1.46,.028),Vector3(.024,2.044,.024)],
		[NAVY,PEWTER,NAVY,PEWTER,NAVY],10)
	for k in range(shaft,m.verts.size()):
		var p=m.verts[k]
		if p.y>1.30 and p.y<1.45 and p.x>stem.x:
			p.x=stem.x+.455*(p.x-stem.x)
			m.verts[k]=p
	for y in [.928,1.218,1.968]:
		m.tube(stem+U*y,stem+U*(y+.03),.036,BRONZE,10,.034)
		m.tube(stem+U*(y+.025),stem+U*(y+.038),.037,GOLD,10,.032)
	m.tube(stem+U*.913,stem+U*.929,.048,PEWTER,12,.043)
	for side in [-1.,1.]:
		var at=stem+X*.021*side+Z*.016
		m.tube(at+U*.968,at+U*1.207,.0028,LIGHT,5)
	m.tube(LAMP-U*.04,LAMP+U*.028,.041,SILVER,12,.065)

func desk()->ArrayMesh:
	var m=Tools.new()
	_cabinet(m)
	_worktop(m)
	_mast(m)
	return m.metalwork()

# Faceted glass with a white hot core, cooler at the cage. This is opaque
# on purpose: no alpha sorting across the fins, the rack or the parcel.
func _lantern(m,index):
	var glow=GLASS[index]
	var pearl=[Color("dfebef"),Color("adffeb"),Color("fff9b4"),Color("7f8d97")][index]
	m.kind(5)
	var start=m.verts.size()
	var sides=24
	for j in 6:
		var radius=[.095,.11,.118,.118,.112,.096][j]
		var tint=[glow*.39,glow*.81,pearl,pearl.lerp(glow,.55),glow*.79,glow*.42][j]
		for k in sides:
			var a=k*TAU/sides+PI/6.
			var n=X*sin(a)+Z*cos(a)
			var col=tint.lerp(EDGE,.43 if k%4==1 and index!=3 else .0)*(.76 if k%4==0 else 1.)
			m.vertex(LAMP+n*radius+U*[.083,.106,.154,.222,.252,.276][j],n,col)
			if j:
				var q=start+j*sides+k
				var r=start+j*sides+(k+1)%sides
				m.indices.append_array([q-sides,q,r,r,r-sides,q-sides])
	m.kind(2)
	# Turned cup, a vented double lid and the cap's polished crown.
	m.lathe(LAMP,[Vector3(.061,.007,.061),Vector3(.082,.033,.082),Vector3(.137,.063,.137),Vector3(.141,.078,.141),Vector3(.137,.092,.137),Vector3(.109,.104,.109)],[PEWTER,BRONZE,GOLD,NAVY,SILVER],12)
	m.lathe(LAMP,[Vector3(.119,.25,.119),Vector3(.152,.267,.152),Vector3(.152,.281,.152),Vector3(.122,.301,.122),Vector3(.09,.337,.09),Vector3(.06,.354,.06)],[NAVY,GOLD,TURQUOISE,TEAL,BOTTLE],12)
	m.loop(LAMP+U*.254,X*.122,Z*.122,.005,SILVER,12,4)
	m.tube(LAMP+U*.348,LAMP+U*.377,.057,BRONZE,10,.036)
	m.tube(LAMP+U*.373,LAMP+U*.381,.043,LIGHT,10,.04)
	m.egg(LAMP+U*.399,Vector3(.026,.028,.026),GOLD,9,6,O,1.)
	m.loop(LAMP+U*.395,X*.027,Z*.027,.003,NAVY,10,4)
	m.loop(LAMP+U*.335,X*.092,Z*.092,.004,GOLD,12,5)
	m.loop(LAMP+U*.065,X*.139,Z*.139,.004,LIGHT,12,5)
	for i in 6:
		var n=X.rotated(U,TAU*i/6.)
		var root=LAMP+n*.12
		m.tube(root+U*.085,root+U*.267,.009,NAVY,6,.008)
		m.tube(root+n*.006+U*.097,root+n*.006+U*.26,.003,GOLD,4)
		var hip=LAMP+n*.125+U*.304
		var head=LAMP+n*.091+U*.34
		m.tube(root+U*.28+n*.031,hip,.005,GOLD,6,.005)
		m.tube(hip,head,.005,LIGHT,6,.004)
		m.tube(head,LAMP+n*.049+U*.365,.004,GOLD,6,.004)
		m.pin(hip,.006,GOLD)
		m.tube(root+U*.096,root+U*.119,.012,SILVER,7,.009)
	for side in [-1.,1.]:
		var p=LAMP+Z*.12*side
		# A raised diamond suspended over the middle pane.
		for k in [-1.,1.]:
			var v=p+X*.037*k
			m.tube(p+U*.103,v+U*.176,.0038,PEWTER,5)
			m.tube(v+U*.176,p+U*.25,.0038,GOLD,5)
		var center=p+U*.176
		m.jewel(center,Z*side,U,.021,m.ROSE,10,GOLD,.36)
		for axis in [U,-U]:
			m.tube(center+axis*.014,center+axis*.048,.0045,LIGHT,5,.001)

func _receipt(m,torn):
	# Suspended left of the mast, clear of the signed tray on its right.
	var q=MAST+U*1.37-X*.088+Z*.051
	m.kind(2)
	var pivot=MAST+U*1.424+Z*.035
	m.tube(MAST+U*1.424-X*.013,pivot-X*.024,.013,GOLD,8,.010)
	m.tube(pivot-X*.024,pivot-X*.142,.008,NAVY,6)
	for k in [-1.,1.]:
		m.tube(q+X*.033*k+U*.024,pivot-X*(.088-.033*k),.004,GOLD,5)
	if torn:
		m.box(q+U*.012,Vector3(.061,.021,.004),CREAM,O,.09)
		for k in 6:
			var head=q+X*(k*.02-.06)-U*.006
			var foot=head-U*(.034+.016*cos(4.*k))
			m.quad(head,head+X*.02,foot+X*.02-U*.012,foot,Color("d8c6ab") if k%2 else CREAM)
		m.box(q+U*.026+Z*.005,Vector3(.055,.006,.003),WINE)
	else:
		for k in [-1.,1.]:
			var a=q+X*.016*k
			var b=a+X*.019*k-U*.107
			m.quad(a-X*.014,a+X*.014,b+X*.014,b-X*.014,SCARLET)
		_letter(m,q,Z,.335,false)

func lamp(index:int)->ArrayMesh:
	var m=Tools.new()
	_lantern(m,clampi(index,0,3))
	if index in [2,3]:_receipt(m,index==3)
	return m.metalwork()

# The first fold takes the fabric behind the upper shelf. The flag still
# swivels about the old mast origin, with the original four signal heights.
func _cloth(x:float,v:float,side:float):
	var tail=clampf((x-.596)/.165,0.,1.)
	var d=x-.111*tail*(1.-absf(2.*v-1.))
	var billow=sin(12.2*x+.44*v)
	var sag=.013*sin(8.3*x-v*.26)+.016*x
	var z=-.192*smoothstep(.023,.315,x)+.028*billow+.023*x*sin(v*PI*2.)
	return Vector3(-d,-v*(.246+.012*sin(x*7.4))-.005-sag,z+.0045*side)

const COLS=[.026,.058,.087,.122,.16,.194,.251,.31,.377,.427,.461,.489,.551,.596,.663,.731,.761]
const ROWS=[0.,.047,.108,.28,.5,.72,.89,.955,1.]

# Project the silver threads onto the actual triangles instead of the
# continuous billow, so neither face disappears into a coarse fold.
func _thread(x,v,s):
	var i=1
	var j=1
	while COLS[i]<x:i+=1
	while ROWS[j]<v:j+=1
	var u=inverse_lerp(COLS[i-1],COLS[i],x)
	var w=inverse_lerp(ROWS[j-1],ROWS[j],v)
	var a=_cloth(COLS[i-1],ROWS[j-1],s)
	var b=_cloth(COLS[i],ROWS[j],s)
	var c=_cloth(COLS[i],ROWS[j-1],s) if u>w else _cloth(COLS[i-1],ROWS[j],s)
	return a*(1.-maxf(u,w))+b*minf(u,w)+c*absf(u-w)+Z*.002*s

func flag()->ArrayMesh:
	var m=Tools.new()
	m.kind(4)
	var cols=COLS
	var rows=ROWS
	for k in range(1,cols.size()):
		var dye=SCARLET
		if k==1 or k==11:dye=CREAM
		if k==2 or k==10 or k==12:dye=GOLD
		if k in [3,4,5]:dye=WINE
		for j in range(1,rows.size()):
			var pair=[]
			for s in [-1.,1.]:
				var poly=[]
				for ij in [[k-1,j-1],[k,j-1],[k,j],[k-1,j]]:
					poly.append(_cloth(cols[ij[0]],rows[ij[1]],s))
				pair.append(poly)
				var color=dye*(.94+.09*cos(cols[k]*12.2+.26*rows[j]))
				if j==1 or j==rows.size()-1:color=color.lerp(WINE,.46)
				elif j==2 or j==rows.size()-2:color=color.lerp(LIGHT,.47)
				m.quad(poly[0],poly[1],poly[2],poly[3],color)
			var a=pair[0]
			var b=pair[1]
			if j==1:m.quad(a[0],a[1],b[1],b[0],CREAM)
			if j==rows.size()-1:m.quad(a[2],a[3],b[3],b[2],WINE)
			if k==1:m.quad(a[3],a[0],b[0],b[3],BRONZE)
			if k==cols.size()-1:m.quad(a[1],a[2],b[2],b[1],WINE)
	# Attach both sides of the cloth sleeve to the same pair of sliding rings.
	m.kind(2)
	for h in [.026,.228]:
		m.tube(-U*(h+.014),-U*(h-.01),.038,GOLD,9,.038)
		m.tube(-U*h-X*.019,_cloth(.061,h/.25,0.),.012,BRONZE,6)
	# Split silver feather inlaid along each fold of the red bunting.
	for s in [-1.,1.]:
		for row in 3:
			var x0=.209+.019*row
			var x1=.421-.012*row
			var v=.423+row*.143
			for i in 10:
				var a=i*.1
				var b=a+.1
				var l=lerpf(x0,x1,a)
				var r=lerpf(x0,x1,b)
				var y=v-.212*a*a
				var z=v-.212*b*b
				m.quad(_thread(l,y,s),_thread(r,z,s),_thread(r,z+.118-.098*b,s),_thread(l,y+.118-.098*a,s),EDGE if row!=1 else LIGHT)
	return m.metalwork()
