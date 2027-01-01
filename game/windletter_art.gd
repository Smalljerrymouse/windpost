extends RefCounted
## Art for a fallen letter. The caller owns wind, attachment, motion and state.
## +Z faces the courier. The rack is measured from the ground, the packet from
## its centre of rotation, and the vane from the swivel eye on the upright.
const Smith=preload("res://silversmith.gd")
const X=Vector3.RIGHT
const Y=Vector3.UP
const Z=Vector3.BACK
const O=Vector3.ZERO
const INK=Color("132e48")
const BLUE=Color("31577d")
const SILVER=Color("a0becf")
const ICE=Color("dcecf1")
const LIGHT=Color("ffebc1")
const BRASS=Color("c88e51")
const PATINA=Color("467578")
const COPPER=Color("945637")
const CREAM=Color("ffedc7")
const BISCUIT=Color("dca96b")
const OAK=Color("9a5231")
const CORD=Color("9c4d29")
const BARK=Color("542c26")
const RUST=Color("86352b")
const CORAL=Color("f74832")
const VERMILION=Color("ce2e29")
const GLAZE=["217e85","d9872c","8354b2","518bba","514b96","c95336","248994","8a7435","b74862","9f3926","385495"]
const STAIN=["135660","904525","5d387d","215581","43326d","1f4e70","184858","77341c","672749","703735","2b3978"]

func _pin(m,p,n,r,c):
	m.tube(p-n*r*.33,p+n*r*.45,r,c,8,r*.8)

# Continuous round cord. Each return bend has a shared section.
func _line(m,points,r,c,facets=5):
	var start=m.verts.size()
	var last=Vector3.ZERO
	for j in points.size():
		var axis=(points[mini(j+1,points.size()-1)]-points[maxi(0,j-1)]).normalized()
		if j==0:last=Y if absf(axis.y)<.82 else X
		var across=axis.cross(last).normalized()
		last=across.cross(axis).normalized()
		for k in facets:
			var n=last*cos(TAU*k/facets)+across*sin(TAU*k/facets)
			m.vertex(points[j]+n*r,n,c)
			if j:
				var a=start+j*facets+k
				var b=start+j*facets+(k+1)%facets
				m.indices.append_array([a-facets,a,b,b,b-facets,a-facets])
	for j in [0,points.size()-1]:
		var a=start+j*facets
		for k in range(1,facets-1):m.indices.append_array([a,a+k,a+k+1])

# Hewn boards with a visible end grain, old nail holes and hand-cut splinters.
func _board(m,p,s,rot):
	var b=Basis(Z,rot)
	m.kind(4)
	m.box(p,s,OAK,Z*rot,.081)
	for sign_ in [-1.,1.]:
		var side=p+Z*sign_*(s.z+.0006)
		var major=b.y if s.y>s.x else b.x
		var minor=b.x if s.y>s.x else b.y
		m.panel(side,major*maxf(s.x,s.y)*.949*sign_,minor*minf(s.x,s.y)*.94,m.WOOD,Color("fdeac8"))
	var axis=b.x if s.y>s.x else b.y
	var along=b.y if s.y>s.x else b.x
	for sign_ in [-1.,1.]:
		var q=p+axis*minf(s.x,s.y)*sign_
		m.panel(q+axis*.0006*sign_,along*maxf(s.x,s.y)*.95,Z*s.z*.85,m.WOOD,Color("e2d3be"))

func _wing(m,p,s:float,n:Vector3,number:int):
	for i in number:
		var start=p+Y*(.034-i*.031)
		var end=start+X*s*(.126-i*.026)+Y*(.047-i*.009)
		var fold=start.lerp(end,.48)-Y*.005+n*.017
		var a=start+Y*.014
		var b=start-Y*.012
		var c=end+Y*.004
		var d=end-Y*.006
		m.tri(a,c,fold,ICE)
		m.tri(c,d,fold,BRASS)
		m.tri(fold,d,b,SILVER)
		m.tri(a,fold,b,BLUE)
		m.quad(a-n*.002,b-n*.002,d-n*.002,c-n*.002,INK)

func _shield(m,zone:int):
	# A broken right wing and a missing tooth echo the snapped board above.
	var p=Vector3(.0,.548,.079)
	m.kind(2)
	m.box(p,Vector3(.193,.088,.019),INK,O,.34)
	m.box(p+Z*.013,Vector3(.188,.08,.011),SILVER,O,.36)
	m.box(p+Z*.021,Vector3(.182,.072,.009),BLUE,O,.37)
	for k in [-1.,1.]:
		_pin(m,p+Vector3(.157*k,-.038,.031),Z,.006,BRASS)
	# Socket for the raised wax medallion, with a narrow worn rim.
	m.tube(p+Z*.026,p+Z*.041,.068,BRASS,16,.069)
	m.loop(p+Z*.041,X*.068,Y*.068,.0025,LIGHT,16,4)
	for s in [-1.,1.]:_wing(m,p+X*.048*s+Z*.03,s,Z,3 if s<0 else 2)
	m.jewel(p+Z*.038,Z,Y,.067,m.SEAL,16,BRASS,.32)
	var q=p-Z*.021
	for k in [-1,1]:
		var v=q+X*k*.142
		_pin(m,v,-Z,.012,COPPER)
	# Retired route tile swings from a real loop below the crest.
	var link=Vector3(.118,.457,.088)
	m.loop(link,X*.019,Y*.029,.0045,BRASS,12,5)
	var token=link-Y*.063
	m.tube(token-Z*.009,token+Z*.009,.049,INK,8,.045)
	m.tube(token-Z*.007,token+Z*.011,.042,Color(GLAZE[zone]),8,.041)
	_track(m,token+Z*.012,Z,zone,.68,CREAM)

func rack(zone:int)->ArrayMesh:
	var m=Smith.new()
	var id=clampi(zone,0,10)
	# Timber foot, short patch plate and split end. No foliage props or decals.
	_board(m,Vector3(-.005,.526,-.016),Vector3(.082,.505,.079),-.027)
	m.kind(2)
	m.lathe(O,[Vector3(.156,0,.128),Vector3(.151,.035,.127),Vector3(.112,.081,.107),Vector3(.11,.114,.104)],[INK,PATINA,BLUE],8)
	m.box(Y*.119-Z*.014,Vector3(.111,.015,.109),BRASS,O,.2)
	m.box(Y*.163-Z*.014,Vector3(.10,.035,.097),INK,O,.21)
	m.panel(Y*.163+Z*.084,X*.073,Y*.023,m.BRAID)
	# The middle shoe defines y=0. The twin braces are driven into the
	# bank so the low end still meets the soil along a cross-slope.
	for side in [-1.,1.]:
		var heel=Vector3(side*.204,0.,-.044)
		var anchor=Vector3(side*.074,.238,-.044)
		var rise=anchor-heel
		_board(m,(anchor+heel)*.5,Vector3(.033,rise.length()*.55,.042),-atan2(rise.x,rise.y))
		m.kind(2)
		m.lathe(heel,[Vector3(.023,-.12,.022),Vector3(.047,-.063,.052),Vector3(.055,.021,.061),Vector3(.052,.042,.059)],[BARK,INK,PATINA],8)
		m.tube(heel+Y*.025,heel+Y*.041,.055,BRASS,8,.056)
		_pin(m,heel+Z*.057+Y*.013,Z,.009,SILVER)
		m.tube(heel+Y*.003-Z*.011,Y*.021-Z*.056+X*.11*side,.021,COPPER,7)
	m.tube(-Y*.103,Y*.027,.094,BARK,8,.121)
	for k in [-1.,1.]:
		m.box(X*k*.083+Y*.245-Z*.017,Vector3(.009,.093,.055),PATINA,Z*(-k*.041),.27)
		for h in [.211,.312]:_pin(m,X*.093*k+Y*h-Z*.017,X*k,.012,BRASS)
	m.kind(4)
	for i in range(3):
		var a=Y*(.269+.017*i)-Z*.015
		m.loop(a,X*.118,Z*.108,.009,CORD if i==1 else BISCUIT,12,5)
	m.egg(Vector3(-.039,.274,.091),Vector3(.018,.023,.015),CORD,8,4,O,1.)
	_line(m,[Vector3(-.039,.276,.095),Vector3(-.043,.244,.112),Vector3(-.024,.221,.115)],.006,BISCUIT)
	for j in range(4):
		var q=Vector3(-.056+.038*j,.354+.017*cos(j),.0635)
		m.tri(q,q+X*.004,q+X*.003+Y*(.067+.033*sin(j)),BARK)
	_shield(m,id)
	# The back brace is triangular in side view and anchored inside the post.
	for s in [-1.,1.]:
		var end=Vector3(.26*s,.887,-.09)
		var root=Vector3(.043*s,.596,-.09)
		var axis=(end-root).normalized()
		_board(m,(root+end)*.5,Vector3(.028,.183,.027),-atan2(axis.x,axis.y))
		_pin(m,end-Y*.022,-Z,.015,BRASS)
	_board(m,Vector3(-.031,.909,.018),Vector3(.327,.092,.064),.032)
	# One clean end with a ferrule, opposite a split into three irregular slivers.
	m.kind(2)
	m.box(Vector3(-.336,.90,.018),Vector3(.031,.095,.07),INK,Z*.032,.104)
	m.box(Vector3(-.315,.901,.018),Vector3(.009,.095,.072),BRASS,Z*.032,.1)
	for k in 3:
		var p=Vector3(.266,.854+.065*k,.017)
		var reach=[.094,.058,.138][k]
		var shear=Z*[.014,-.036,.014][k]
		var tip=p+X*reach+Y*[.008,.021,-.019][k]+shear
		var q=p-X*.012
		var a=q+Y*.031+Z*.061
		var b=q-Y*.032+Z*.061
		var c=q-Y*.032-Z*.061
		var d=q+Y*.031-Z*.061
		m.tri(a,b,tip,OAK)
		m.tri(c,d,tip,BARK)
		m.tri(a,tip,d,BISCUIT)
		m.tri(b,c,tip,COPPER)
	for s in [-1.,1.]:
		var p=Vector3(s*.259,.91,.084)
		m.box(p,Vector3(.03,.09,.009),INK,Z*.043,.15)
		m.panel(p+Z*.0096,X*.02,Y*.073,m.NAVY)
		for y in [-.06,.06]:_pin(m,p+Y*y+Z*.01,Z,.011,BRASS)
	# Empty rack still has an engraved metal clip, hinge and porcelain cap.
	m.kind(2)
	m.box(Vector3(.0,.919,.095),Vector3(.155,.075,.02),BLUE,O,.21)
	m.panel(Vector3(.0,.919,.116),X*.142,Y*.059,m.ACANTHUS)
	m.jewel(Vector3(.0,.918,.118),Z,Y,.054,m.ROSE,12,SILVER,.31)
	m.box(Y*.999+Z*.041,Vector3(.081,.017,.123),INK,O,.183)
	m.tube(Y*.998+Z*.155-X*.087,Y*.998+Z*.155+X*.087,.02,BRASS,10)
	for s in [-1.,1.]:
		var clip=Vector3(.057*s,.976,.166)
		m.box(clip,Vector3(.015,.035,.018),BRASS,X*.025,.21)
		# Bent spring brass, dark pad behind the paper and a porcelain stud.
		m.box(clip+Z*.026,Vector3(.012,.022,.014),CORD,O,.16)
		m.box(clip+Y*.025+Z*.047,Vector3(.013,.009,.049),BRASS,O,.12)
		var jaw=Vector3(.057*s,.975,.267)
		m.box(jaw,Vector3(.013,.027,.007),BRASS,-X*.059,.23)
		_line(m,[clip+Y*.028+Z*.066,clip+Y*.027+Z*.093,jaw+Y*.021,jaw],.008,BRASS,7)
		_pin(m,jaw-Z*.007,Z,.011,CORD)
		_pin(m,jaw+Z*.006,Z,.008,ICE)
	m.tube(Y*1.006,Y*1.038,.066,BRASS,10,.045)
	m.tube(Y*1.036,Y*1.085,.025,BLUE,9,.029)
	m.egg(Y*1.091,Vector3(.031,.023,.031),SILVER,10,6,O,1.)
	# The torn half of an old tether remains on the left cheek of the rack.
	var hook=Vector3(-.329,.825,.019)
	m.loop(hook,X*.028,Y*.035,.007,BRASS,10,5)
	m.kind(4)
	var cord=[hook-Y*.032,Vector3(-.348,.753,.022),Vector3(-.342,.669,.05),Vector3(-.303,.639,.074),Vector3(-.274,.676,.086),Vector3(-.284,.729,.054),Vector3(-.325,.791,.025)]
	_line(m,cord,.009,CORD,6)
	m.egg(hook-Y*.038,Vector3(.019,.02,.016),BISCUIT,8,4,O,1.)
	m.box(Vector3(-.338,.704,.04),Vector3(.024,.033,.013),CORAL,Z*.08,.146)
	m.box(Vector3(-.338,.704,.04),Vector3(.026,.005,.014),LIGHT,Z*.08,.1)
	return m.metalwork()

# Prints use the animal's mode of contact. The same motif appears on the
# swinging rack tile and on the handled letter, including non-pawed animals.
func _dab(m,p,n,s,c,x,y,w,h,a=.0):
	var right=Y.cross(n)
	var pos=p+(right*x+Y*y)*s
	var b=Basis(n,a)
	var axis=b*right*w*s
	var up=b*Y*h*s
	var start=m.verts.size()
	m.vertex(pos+n*.0017,n,c)
	for j in 10:
		var t=TAU*j/10.
		var ray=axis*cos(t)+up*sin(t)
		m.vertex(pos+ray,n,c)
		m.indices.append_array([start,start+j+1,start+1+(j+1)%10])

func _track(m,p,n,id,s,c):
	var d=Y.cross(n)
	match id:
		0: # Pincer and a fan of small toe marks.
			_dab(m,p,n,s,c,-.011,-.006,.023,.022,.35)
			_dab(m,p,n,s,c,-.023,.015,.012,.024,.02)
			_dab(m,p,n,s,c,-.010,.032,.016,.006,-.05)
			_dab(m,p,n,s,c,.009,.010,.008,.022,-1.08)
			for i in 3:_dab(m,p,n,s,c,.032-i*.010,-.010-i*.012,.004,.008,-.8)
		1,4: # Forewings, hind wings, and the striped impression in between.
			for k in [-1.,1.]:
				_dab(m,p,n,s,c,.022*k,.014,.013,.025,-.65*k)
				_dab(m,p,n,s,c,.021*k,-.013,.011,.011 if id==1 else .018,.65*k)
				if id==4:_dab(m,p,n,s,c,.028*k,-.032,.004,.011,.26*k)
			for k in 3:_dab(m,p,n,s,c,0.,.015-k*.013,.007,.005)
		2,7: # Splayed amphibian / gecko toes, with round adhesive pads.
			_dab(m,p,n,s,c,0.,-.015,.016,.014)
			var count=4 if id==2 else 5
			for k in count:
				var t=lerpf(-1.17,1.17,k/float(count-1))
				var x=.042*sin(t)
				var y=.049*cos(t)-.011
				_dab(m,p,n,s,c,x,y,.007,.007)
				_dab(m,p,n,s,c,x*.54,(y-.011)*.5,.0036,.021,-t)
		5: # Three long toes and opposing spur.
			for k in [-1.,0.,1.]:_dab(m,p,n,s,c,.016*k,.009,.005,.029,-.68*k)
			_dab(m,p,n,s,c,.005,-.024,.005,.02,-.21)
		6: # Tapered spiral of suction cups.
			for j in 6:
				var a=j*.845+.3
				var q=p+(d*cos(a)+Y*sin(a))*.029*s
				var radius=(.0105-.00089*j)*s
				m.loop(q,d*radius,Y*radius,.00285*s,c,8,4)
			_dab(m,p,n,s,c,0.,0.,.008,.008)
		8: # Two narrow forepaws and two long hocks.
			for k in [-1.,1.]:
				_dab(m,p,n,s,c,.022*k,.011,.009,.024,-.18*k)
				_dab(m,p,n,s,c,.009*k,-.024+.004*k,.007,.011,-.11*k)
		_:
			var toes=5 if id==10 else 4
			_dab(m,p,n,s,c,0.,-.017,.024,.017)
			for k in toes:
				var t=lerpf(-1.07,1.07,float(k)/(toes-1))
				var x=sin(t)*.034
				var y=.006+cos(t)*.021
				_dab(m,p,n,s,c,x,y,.007,.016 if id==9 else .01,-t*.58)
				if id==9:_dab(m,p,n,s,c,x*1.22,y+.016,.0032,.006,-t*.7)

func _fold(m,a,b,c,shade):
	m._pad()
	var idx=m.verts.size()
	var normal=(b-a).cross(c-a).normalized()
	if normal.z<0:normal=-normal
	for v in [a,b,c]:
		m._uv(v,normal,shade,m.VELLUM,clampf(.5+v.x/.449,.0,1.),clampf(.5+v.y/.302,.0,1.))
	m.indices.append_array([idx,idx+1,idx+2])

func _leather(m,p,n,s,tint):
	var x=Y.cross(n)*s
	# Bent corner protectors have an inner bevel and a lip over the cut edge.
	for sl in [-1.,1.]:
		var v=p+x*.213+Y*.145*sl
		var a=v+Y*.003*sl
		var b=v-x*.044
		var c=v-Y*.05*sl
		m.tri(a,b,c,tint)
		for pair in [[a,b],[b,c],[c,a]]:
			m.quad(pair[0],pair[1],pair[1]-n*.009,pair[0]-n*.009,COPPER)
		m.tri(v-x*.008-Y*.007*sl+n*.001,v-x*.034-Y*.005*sl+n*.001,v-Y*.037*sl-x*.005+n*.001,SILVER)
		_pin(m,v-x*.011-Y*.012*sl+n*.002,n,.0047,BRASS)

func packet(zone:int,mode:int)->ArrayMesh:
	var m=Smith.new()
	var id=clampi(zone,0,10)
	var wet=mode==1
	var paper=Color("81bac2") if wet else Color("fff3d8")
	var edge=Color("668384") if wet else BISCUIT
	var shade=Color("305663") if wet else CORD
	var trim=Color(GLAZE[id])
	m.kind(4)
	# A gusseted, layered paper block with a darker tide mark and rag edges.
	m.box(O,Vector3(.22,.146,.026),edge,O,.092)
	for i in 3:
		var p=Z*(-.022+.021*i)
		m.box(p,Vector3(.223,.15,.008),[paper,edge,paper][i],O,.083)
		for k in [-1.,1.]:
			m.box(p+X*.221*k,Vector3(.004,.137,.0055),edge,O,.15)
	m.panel(-Z*.0306,-X*.213,Y*.144,m.VELLUM,paper)
	m.panel(Z*.0306,X*.213,Y*.144,m.VELLUM,paper)
	if wet:
		# Waterline wicks up the lower hem in uneven scallops, front and back.
		for face in [Z,-Z]:
			for j in 12:
				var x=-.142+j*.0235
				var a=Vector3(x,-.112+.007*sin(j*1.89),0.)+face*.031
				var b=Vector3(x+.0235,-.112+.007*sin((j+1)*1.89),0.)+face*.031
				var c=Vector3(b.x,-.144,b.z)
				var d=Vector3(a.x,-.144,a.z)
				m.quad(a,b,c,d,Color("427985"))
				m.quad(a,b,b-Y*.002,a-Y*.002,Color("60979e"))
	var tip=Vector3(.002,-.049,.036)
	var top=Vector3(0.,.147,.031)
	var left=Vector3(-.212,.133,.0316)
	var right=Vector3(.212,.133,.0316)
	_fold(m,left,top,tip,paper)
	_fold(m,top,right,tip,paper)
	m.kind(4)
	for k in [-1.,1.]:
		var a=Vector3(.212*k,.133,.032)
		var root=Vector3(.211*k,-.14,.0316)
		# A second narrow fold catches light just above the flap seam.
		var stitch=a.lerp(tip,.18)+Y*.012+Z*.001
		var end=tip+X*.026*k+Y*.013+Z*.0004
		m.quad(stitch,stitch+Y*.002,end+Y*.002,end,edge)
		_line(m,[a,tip+X*.016*k],.0029,shade,5)
		_line(m,[root,Vector3(.065*k,.003,.032)],.0021,edge,5)
		# A few traditional airmail slashes on the lower hem.
		for j in 4:
			var b=Vector3((.008+j*.031)*k,-.138,.0316)
			m.quad(b,b+X*.018*k,b+X*.026*k+Y*.009,b+X*.008*k+Y*.009,VERMILION if j%2 else BLUE)
		m.box(X*.156*k,Vector3(.013,.155,.034),INK,O,.14)
		m.panel(X*.156*k+Z*.0346,X*.011,Y*.144,m.NAVY)
		m.panel(X*.156*k-Z*.0346,-X*.011,Y*.144,m.BRAID)
		for h in [-1.,1.]:
			var keeper=X*.156*k+Y*.108*h
			m.box(keeper,Vector3(.017,.012,.036),BRASS,O,.17)
			_pin(m,keeper+Z*.036,Z,.0054,SILVER)
		for n in [Z,-Z]:_leather(m,n*.035,n,k,trim)
	# Saddle cord loops all the way around the letter before it is sealed.
	m.kind(3)
	for k in [-1.,1.]:
		var y=-.041+k*.005
		_line(m,[Vector3(-.225,y-.022,-.031),Vector3(-.229,y-.022,0.),Vector3(-.224,y-.022,.03),Vector3(-.154,y-.013,.038),Vector3(-.034,y,.039),Vector3(.154,y+.013,.038),Vector3(.224,y+.019,.03),Vector3(.229,y+.019,0.),Vector3(.224,y+.019,-.03),Vector3(.152,y+.012,-.037),Vector3(-.152,y-.014,-.037),Vector3(-.225,y-.022,-.031)],.0035,shade if k>0 else COPPER,6)
	for k in [-1.,1.]:
		var a=Vector3(-.021,-.047,.039)
		var b=a+Vector3(.074*k,-.048,.001)
		m.quad(a-X*.016,a+X*.016,b+X*.013,b-X*.013,CORAL if k<0 else VERMILION)
		m.tri(b+X*.013,b,b+Y*(-.017),RUST)
	m.kind(2)
	var seal=Vector3(-.026,-.042,.041)
	m.tube(seal-Z*.009,seal+Z*.002,.045,RUST,14,.047)
	m.jewel(seal,Z,Y,.047,m.SEAL,16,RUST,.24)
	m.loop(seal+Z*.008,X*.042,Y*.042,.0022,CORAL,16,4)
	# Back panel still reads as mail when a thrown parcel turns over.
	var address=Vector3(.011,.043,-.032)
	for i in 3:
		var v=address-X*.076-Y*.019*i
		m.box(v+X*.066,Vector3(.055+.011*i,.002,.0017),INK)
	m.jewel(Vector3(-.083,.086,-.034),-Z,Y,.043,m.ROSE,12,trim,.25)
	m.jewel(Vector3(.076,-.051,-.036),-Z,Y,.033,m.SEAL,11,RUST,.26)
	# Rolled back upper corner exposes the second sheet.
	var p=Vector3(-.218,.089,.034)
	var q=Vector3(-.177,.148,.032)
	var fold=Vector3(-.173,.102,.047)
	m.tri(p,q,fold,edge)
	_line(m,[p,fold,q],.0022,paper)
	if mode==2:
		m.kind(4)
		var hit=Vector3(.065,.067,.0374)
		m.box(hit-Z*.004,Vector3(.060,.057,.0037),BISCUIT,O,.13)
		m.panel(hit-Z*.00015,X*.058,Y*.055,m.VELLUM,CREAM)
		_track(m,hit,Z,id,1.17,Color(STAIN[id]))
		_track(m,Vector3(-.077,-.094,-.0309),-Z,id,.85,Color(STAIN[id]))
	else:
		m.kind(3)
		m.box(Vector3(.096,.091,.034),Vector3(.03,.037,.0036),trim,Z*.12,.08)
		m.jewel(Vector3(.096,.091,.038),Z,Y,.023,m.ROSE,10,SILVER,.23)
	if wet:
		m.kind(0)
		for mark in [[-.099,.094,.017],[.033,.084,.012],[.083,-.063,.013],[-.089,-.089,.009],[-.032,.059,.008],[.027,-.112,.006]]:
			var h=Vector3(mark[0],mark[1],.033)
			var r=mark[2]
			m.egg(h,Vector3(.77*r,r,.38*r),Color("4487ab"),9,5,Z*-.27,1.)
			m.pin(h+Vector3(-.21,.36,.28)*r,r*.19,ICE)
	return m.metalwork()

func _sail(x,v,s):
	var tail=smoothstep(.31,.45,x)
	var t=x-.081*tail*(1.-absf(2.*v-1.))
	return Vector3(t,.015*sin(13.*x)+(.5-v)*(.083+.026*v+.016*sin(10.*x))-.122*x,.006+.063*sin(x*15.)*x+.003*s+v*.016*sin(10.*x))

func ribbon(zone:int)->ArrayMesh:
	var m=Smith.new()
	var trim=Color(GLAZE[clampi(zone,0,10)])
	m.kind(4)
	var cols=[.009,.038,.051,.064,.093,.121,.141,.17,.20,.23,.26,.29,.31,.348,.374,.40,.423,.45]
	var rows=[0.,.074,.29,.5,.71,.926,1.]
	for i in range(1,cols.size()):
		var c=CORAL
		if i in [1,6]:c=INK
		if i in [2,5,14]:c=CREAM
		if i in [3,4]:c=trim
		for j in range(1,rows.size()):
			var sides=[]
			for s in [-1.,1.]:
				var q=[]
				for pair in [[i-1,j-1],[i,j-1],[i,j],[i-1,j]]:
					q.append(_sail(cols[pair[0]],rows[pair[1]],s))
				var cloth=c.lerp(LIGHT,.45 if j==1 or j==6 else .0)
				m.quad(q[0],q[1],q[2],q[3],cloth)
				sides.append(q)
			var a=sides[0]
			var b=sides[1]
			if i==1:m.quad(a[0],a[3],b[3],b[0],BLUE)
			if i==cols.size()-1:m.quad(a[1],a[2],b[2],b[1],RUST)
			if j==1:m.quad(a[0],a[1],b[1],b[0],LIGHT)
			if j==rows.size()-1:m.quad(a[2],a[3],b[3],b[2],RUST)
	m.kind(2)
	m.tube(-Y*.021,Y*.015,.03,BRASS,10,.029)
	m.tube(-Y*.013,Y*.007,.031,INK,10,.031)
	m.tube(X*.014,X*.043,.012,SILVER,6)
	return m.metalwork()
