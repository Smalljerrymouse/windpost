extends "res://silversmith.gd"
## Contents travel in the same case on the desk, in hand and in flight.
## Existing pick boxes are the measured asymmetric extents of the three originals.
const BOUNDS=[
	[],
	[Vector3(-.250999987,0,-.169692978),Vector3(.255999982,.307999998,.200999990)],
	[Vector3(-.173999995,0,-.173999995),Vector3(.173999995,.460000008,.173999995)],
	[Vector3(-.171190187,0,-.180000007),Vector3(.171190187,.489999980,.180000007)]
]
const EDGE=Color("abbfd7")
const MOSS=Color("136487")
const BERRY=Color("a72032")

func model(id:int):
	match id:
		1:_folio()
		2:_flask()
		3:_peal()
	fitted(BOUNDS[id][0],BOUNDS[id][1])
	return metalwork()

func _rim(y,r,d,c=STEEL,n=20):
	loop(U*y,X*r,Z*r,d,c,n,5)

func _folio():
	# Stepped corners and a soft ivory wallet for the cyanotype folios.
	kind(4)
	box(U*.078,Vector3(.232,.078,.151),INK,O,.133)
	box(U*.084,Vector3(.233,.064,.152),IVORY,O,.142)
	for k in [-1,1]:
		var f=Z*k
		panel(U*.082+f*.153,X*k*.218,U*.054,VELLUM)
		panel(U*.082+X*k*.234,Z*.137,U*.052,NAVY)
		for y in [.026,.135]:
			box(U*y+f*.154,Vector3(.218,.006,.004),BLUE)
			panel(U*y+f*.1585,X*.213,U*.0045,BRAID)
			panel(U*y+X*k*.2344,Z*.14,U*.005,BRAID)
		for d in [-1,1]:
			# Cast protectors hug the two perpendicular faces.
			var pivot=X*d*.215+f*.138
			box(pivot+U*.082,Vector3(.023,.067,.022),STEEL,O,.28)
			panel(U*.083+X*d*.215+f*.161,U*.058,X*d*.019,ACANTHUS)
			panel(U*.083+X*d*.239+f*.137,U*.058,Z*.019,ACANTHUS)
			for y in [.036,.131]:
				pin(U*y+X*d*.214+f*.16,.006,SHINE)
			var q=X*.16*d+U*.117+f*.157
			tri(q,q+U*.02+X*.038*d,q+X*.038*d-U*.022,STEEL)
			tri(q,q+X*.038*d-U*.022,q+X*.038*d-U*.051,RIM)
		# Correspondence on both faces flanks the strap.
		for d in [-1,1]:
			var q=f*.155+U*.077+X*.117*d
			panel(q,X*.059,U*.035,MAP,Color("f4e9d5"))
			panel(q+U*.018+f*.001,X*.058,U*.0025,BRAID)
		box(f*.161+U*.093,Vector3(.042,.088,.007),TWILL)
		panel(f*.169+U*.094,X*.04,U*.088,NAVY)
		for i in [-1,1]:
			panel(f*.17+U*.094+X*i*.034,U*.082,X*.0026,BRAID)
	# Rolled chart and tracing paper. Open spirals are visible from either end.
	for j in 2:
		var mid=U*.22+Z*(.081 if j else -.08)
		var half=.238 if j else .221
		var r=.079 if j else .078
		band(mid-X*half,mid+X*half,Z,U,r,r,MAP if j else VELLUM,24,1,Color.WHITE if j else Color("b1e0ff"),-2.14)
		for d in [-1,1]:
			var cap=mid+X*d*half
			tube(cap,cap+X*d*.002,r,IVORY,24)
			loop(cap+X*d*.003,Z*.057,U*.057,.003,Color("b69064"),16)
			loop(cap+X*d*.004,Z*.033,U*.033,.003,Color("cda577"),14)
			tube(cap+X*d*.002,cap+X*d*.005,.017,DARK,12)
			var collar=mid+X*d*(half-.022)
			band(collar-X*.016,collar+X*.016,Z,U,r+.002,r+.002,ACANTHUS,8,5)
			for sign_ in [-1,1]:
				loop(collar+X*.016*sign_,U*(r+.002),Z*(r+.002),.003,STEEL,16)
		band(mid-X*.043,mid+X*.043,Z,U,.083,.083,NAVY,20)
		for d in [-1,1]:loop(mid+X*d*.036,U*.083,Z*.083,.0025,SHINE,20)
	# Broad crossed ribbon, silver sealing bezel and irregular hand-stamped wax.
	var clasp=Vector3(0,.204,.165)
	tube(clasp-Z*.017,clasp+Z*.012,.068,INK,28,.064)
	loop(clasp+Z*.012,X*.063,U*.063,.005,SHINE,28,6)
	tube(clasp+Z*.009,clasp+Z*.019,.058,BERRY,28)
	jewel(clasp+Z*.019,Z,U,.057,SEAL,32,RED,.17,Color(1.29,1.09,1.08))
	for s in [-1,1]:
		var q=clasp+X*.066*s
		leaf(q,q+X*s*.051+U*.022,.012,.007,SHINE)
		leaf(q-U*.007,q+X*s*.039-U*.009,.009,.006,STEEL)
		pin(q+Z*.012,.009,OPAL)
		var u=clasp-U*.059+X*s*.011
		quad(u,u+X*s*.016,u+X*s*.032-U*.036,u+X*s*.009-U*.025,BERRY)
	kind(0)

func _flask():
	# A prismatic core inside an open four-rib cage.
	kind(2)
	lathe(O,[Vector3(.147,0,.147),Vector3(.17,.021,.17),Vector3(.17,.055,.17),Vector3(.151,.088,.151),Vector3(.119,.092,.119)],[RIM,INK,STEEL,SHINE],20)
	lathe(O,[Vector3(.143,.364,.143),Vector3(.17,.382,.17),Vector3(.17,.41,.17),Vector3(.108,.443,.108),Vector3(.082,.449,.082)],[STEEL,INK,BLUE,RIM],20)
	for y in [.038,.395]:
		band(U*(y-.018),U*(y+.018),X,Z,.171,.171,ACANTHUS,5,8)
		for d in [-1,1]:_rim(y+d*.018,.17,.0042,SHINE)
	for k in [[.086,.148],[.369,.151],[.431,.131]]:_rim(k[0],k[1],.005)
	jewel(U*.448,U,-Z,.09,ROSE,24,STEEL,.134)
	kind(3)
	var rings=[[.09,.064],[.127,.103],[.139,.163],[.128,.314],[.089,.368],[.038,.38]]
	for i in range(1,rings.size()):
		var a=rings[i-1]
		var b=rings[i]
		var t=Rect2(9,848+393*(.38-b[1])/.316,395,393*(b[1]-a[1])/.316)
		band(U*a[1],U*b[1],X,Z,a[0],b[0],t,5,3,Color(.65,1.,1.),-.31)
	for i in 4:
		var d=(X+Z).normalized().rotated(U,PI*.5*i)
		var a=U*.071+d*.147
		var b=U*.376+d*.148
		tube(a,b,.015,BLUE,8)
		tube(a+d*.014,b+d*.014,.005,STEEL,6)
		for k in [0.,.87]:
			tube(a.lerp(b,k),a.lerp(b,k+.134),.023,SHINE,8,.02)
		for k in [.153,.834]:pin(a.lerp(b,k)+d*.011,.012,OPAL)
	# Six individually forged arms on a dark setting.
	for s in [-1,1]:
		var o=U*.226+Z*.141*s
		for i in 6:
			var ray=U.rotated(Z,TAU*i/6.)
			var end=o+ray*.091
			tube(o,end,.008,INK,5,.005)
			tube(o+Z*.006*s,end+Z*.006*s,.007,SHINE,5,.004)
			for k in [-1,1]:
				var tip=ray.rotated(Z,k*.83)
				tube(o+ray*.044+Z*.006*s,o+ray*.044+tip*.031+Z*.006*s,.006,SHINE,5,.003)
		jewel(o+Z*.011*s,Z*s,U,.031,ROSE,14,STEEL,.17)

func _peal():
	# Five hollow, graduated glass tubes, independent metal mouths and a striker.
	kind(2)
	lathe(O,[Vector3(.144,0,.144),Vector3(.163,.017,.163),Vector3(.161,.054,.161),Vector3(.134,.073,.134)],[DARK,BLUE,RED],20)
	band(U*.015,U*.055,X,Z,.164,.164,ACANTHUS,6,7)
	_rim(.016,.165,.004)
	_rim(.056,.16,.005)
	_rim(.063,.151,.0045)
	jewel(U*.073,U,-Z,.069,ROSE,20,STEEL,.12)
	for i in 12:
		var spoke=X.rotated(U,TAU*i/12.)
		var q=U*.0734+spoke*.067
		var w=spoke.cross(U)*.009
		var shoulder=q+spoke*.019
		var peak=shoulder+U*.002
		var tip=q+spoke*.055
		tri(q,shoulder-w,peak,RIM)
		tri(tip,peak,shoulder-w,RIM)
		tri(q,peak,shoulder+w,SHINE)
		tri(tip,shoulder+w,peak,SHINE)
	for i in [-1,1]:
		var d=X*.067*i-Z*.109
		tube(d+U*.06,d+U*.357,.012,INK,8)
		tube(d+U*.063,d+U*.123,.019,STEEL,8,.012)
		tube(d+U*.29,d+U*.34,.012,STEEL,8,.018)
	for i in range(-2,3):
		var p=U*.337+X*.058*i+Z*(.103-.014*i*i)
		var q=p-U*(.218-.025*absf(i))
		var a=p-U*(.044+.006*(i&1))
		tube(p,a,.005,BERRY,6)
		tube(a+U*.005,a-U*.012,.011,STEEL,10,.024)
		# Graduated glass with a silver fillet and a darker inner throat.
		kind(15)
		var dye=Color("42cadd") if i%2 else Color("549ded")
		lathe(q,[Vector3(.026,.022,.026),Vector3(.023,.052,.023),
			Vector3(.021,a.y-q.y-.038,.021),Vector3(.022,a.y-q.y-.012,.022)],
			[dye.darkened(.32),dye,dye.lightened(.45)],10)
		kind(2)
		loop(a-U*.019,X*.022,Z*.022,.002,STEEL,10,3)
		loop(q+U*.036,X*.025,Z*.025,.002,STEEL,10,3)
		for k in [-1,1]:
			tube(q+Z*.025+U*.022+X*k*.008,a-U*.014+Z*.02+X*k*.006,.002,SHINE,4)
		tube(q+U*.016,q+U*.03,.03,BRONZE,12,.026)
		band(q,q+U*.018,X,Z,.032,.027,BRAID,6,3)
		loop(q,X*.029,Z*.029,.0035,SHINE,12,4)
		tube(q+U*.007,q+U*.015,.028,DARK,9)
		tube(q+U*.009,q-U*.009,.004,STEEL,6)
		pin(q-U*.009,.009,BRONZE)
		if i==0:
			tube(q-U*.008,q-U*.022,.004,RED,6)
			egg(q-U*.022,Vector3(.011,.014,.011),BERRY,8,5)
	var f=Z*.031
	tube(f+U*.334,f+U*.117,.003,BERRY,5)
	egg(f+U*.144,Vector3(.03,.048,.03),BRONZE,8,6)
	lathe(O,[Vector3(.168,.33,.168),Vector3(.175,.346,.175),Vector3(.168,.366,.168),Vector3(.12,.406,.12),Vector3(.059,.427,.059),Vector3(.029,.437,.029)],[RIM,BLUE,BERRY,RED,STEEL],24)
	band(U*.331,U*.363,X,Z,.178,.175,ACANTHUS,6,8)
	_rim(.333,.176,.004,SHINE)
	_rim(.365,.17,.005,SHINE)
	for k in 12:
		var d=X.rotated(U,TAU*k/12.)
		tube(d*.033+U*.436,d*.119+U*.406,.003,STEEL,4)
		tube(d*.119+U*.406,d*.169+U*.367,.003,STEEL,4)
		tube(d*.168+U*.335,d*.177+U*.335,.008,SHINE,6,.004)
	_rim(.415,.096,.004,STEEL)
	tube(U*.418,U*.45,.042,STEEL,12,.03)
	loop(U*.46,X*.027,U*.027,.006,BRONZE,14)
	jewel(U*.369+Z*.169,Z,U,.038,ROSE,16,STEEL,.13)
