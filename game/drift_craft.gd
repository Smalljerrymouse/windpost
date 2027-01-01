extends "res://silversmith.gd"
## +Z faces the carrier. Build the large fittings in the owner object's
## local space so the lid, the mail gull and the rescue sling still pose.
func _base(m,mat,case=false):
	kind(mat)
	adopt(m)
	for k in colors.size():
		var c=colors[k]
		if c.r>.82 and c.g>.606 and c.g<.8 and c.b<.49:
			colors[k]=c.lerp(STEEL,.71)
			coordinates[k].x=-2.
		elif case and c.b<.3 and c.r>.75 and c.g<.55:
			colors[k]=c.lerp(Color("bb4c26"),.31)
		elif c.b>c.r+.2 and c.b>c.g:coordinates[k].x=-4.

func _rim(p,d,r,w,col):
	loop(p,X*r,d*r,w,col,20,5)

func _bag():
	for k in colors.size():
		var p=verts[k]
		var c=colors[k]
		if c.r>.51 and c.g<.73 and c.b<.34 and c.g>c.b and absf(p.x)<.248:
			if p.y>.034 and p.y<.213 and p.z>.022 and p.z<.132:
				colors[k]=TWILL.lerp(RIM,c.g*.41)
			else:
				colors[k]=c.lerp(Color("ae4320"),.33)
	kind(2)
	for s in [-1,1]:
		var x=.19*s
		tube(Vector3(.101*s,.159,.131),Vector3(.215*s,.159,.127),.003,SILK,5)
		panel(Vector3(.139*s,.116,.131),X*.032,U*.017,ACANTHUS)
		box(Vector3(x,.014,.114),Vector3(.014,.041,.006),Color("683238"))
		pin(Vector3(x,-.016,.122),.008,STEEL)
		_rim(Vector3(x,.041,.122),U,.024,.0038,STEEL)
		tube(Vector3(.167*s,-.162,.100),Vector3(.216*s,-.16,.09),.008,STEEL,6)
		for j in 8:
			var q=Vector3(s*(.011+.021*j),-.173,.103)
			tube(q,q+X*s*.014,.0019,SILK,4)
	# Framed, folded linen tag, with a cast winged seal.
	for s in [-1,1]:
		tube(Vector3(s*.102,.083,.144),Vector3(s*.102,.187,.144),.004,STEEL,6)
		tube(Vector3(-.102,.135+s*.052,.144),Vector3(.102,.135+s*.052,.144),.004,STEEL,6)
	jewel(Vector3(0,.116,.164),Z,U,.033,SEAL,20,STEEL,.19)
	panel(Vector3(0,.054,.125),X*.169,U*.009,BRAID)

func _conch():
	var a=Basis(Z,-.48)
	kind(3)
	# Stitch pearls into the actual whorl rising around the body, leaving
	# the foreshortened side of the throat empty.
	for j in range(16):
		var t=1.745+j*.282
		var e=Vector3(cos(t),0,.81*sin(t))
		var p=e*.067+U*(.014+.01*cos(t+.3))
		var q=e.rotated(U,.084)*.059+U*(-.016+.006*cos(t+.3))
		tube(a*q,a*p,.00156,Color("92e7d1"),5,.0026)
		pin(a*p,.0033,IVORY)
	kind(2)
	for y in [-.074,-.066]:
		loop(a*U*y,a*X*.020,a*Z*.0167,.0017,STEEL,18,5)
	# The old throat returns inward. Follow its scalloped lip.
	for j in 21:
		var t=TAU*j/21.
		var v=sin(t)*.84
		var x=23.+12.*v+cos(t)*(44.+7.*v)*.84-1.12
		var z=71.+(cos(5.*t)*1.6+v*3.-cos(t)*6.)*.84
		pin(a*Vector3(x,-19.+56.*v,z)*.001,.0024,IVORY if j%3 else STEEL)

func _bird():
	kind(2)
	jewel(Vector3(0,.102,.0703),Z,U,.0135,ROSE,16,STEEL,.16)
	jewel(Vector3(.02,-.046,.086),Z,U,.008,SEAL,12,BRONZE,.13)
	var angle=Basis(Z,-.083)
	loop(U*.076+angle*U*.016,angle*X*.065,Z*.060,.0019,STEEL,20,4)
	for s in [-1,1]:
		var p=Vector3(s*.013,.103,.064)
		for j in 3:
			var q=Vector3((.033-.004*j)*s,.112-.005*j,.058)
			leaf(p-U*.002*j,q,.0029,.0018,SHINE,Z)

func _life():
	kind(2)
	_rim(Z*.014,U,.083,.0015,IVORY)
	_rim(Z*.015,U,.051,.0016,STEEL)
	for i in 4:
		var a=TAU*(i+.18)/4
		var d=X*cos(a)+U*sin(a)
		var v=Z.cross(d)
		var p=d*.067
		for s in [-1,1]:
			var start=p+v*.010*s
			loop(start,d*.022,Z*.022,.0016,STEEL,12,4)
		tube(p+Z*.023-d*.02,p+Z*.023+d*.02,.0035,INK,6)
		if i==3:jewel(p+Z*.025,Z,U,.014,ROSE,16,STEEL,.13)
		else:pin(p+Z*.025,.004,SHINE)

func _line():
	kind(2)
	for j in 3:
		var r=.073-.018*j
		for k in 18:
			var d=X.rotated(Z,k*TAU/18)
			var p=d*r+Z*(.0075+j*.005)
			tube(p-d*.006+Z*.0003,p+d*.006+Z.cross(d)*.007,.002,SILK,4)
	panel(Vector3(.052,0,.0296),X*.03,U*.012,ACANTHUS)

func _snack():
	kind(2)
	for s in [-1,1]:
		panel(Vector3(0,.016,s*.058),X*.078,U*.014,ACANTHUS)
		panel(Vector3(s*.0855,.016,0),Z*.05,U*.014,ACANTHUS)
	jewel(Vector3(0,-.029,.064),Z,U,.019,SEAL,16,STEEL,.15)
	loop(Vector3(0,.038,.032),X*.017,U*.017,.0017,STEEL,14,5)

# The existing projection code derives the touch centre from the real
# AABB. Retain the original extremes of each affected gift and carry pose.
const LIMITS={
	"shell":[Vector3(-0.06679279357,-0.08454969525,-0.06024497375),Vector3(0.07493498176,0.08657309413,0.0780223161)],
	"pouch":[Vector3(-0.2549999952,-0.2039999962,-0.09899999946),Vector3(0.2549999952,0.265629828,0.1644999981)],
	"worn":[Vector3(-0.2549999952,-0.2039999962,-0.09899999946),Vector3(0.2549999952,0.2100000381,0.1644999981)],
	"front":[Vector3(-0.2549999952,-0.2039999962,-0.2163411379),Vector3(0.2549999952,0.3375735283,0.1644999981)],
	"float":[Vector3(-0.09899999946,-0.1001202539,-0.02144841291),Vector3(0.1003758386,0.09899999946,0.03543555737)],
	"rope":[Vector3(-0.08299999684,-0.0844374001,-0.009510565549),Vector3(0.08300001174,0.08091901243,0.0326843299)],
	"meal":[Vector3(-0.08500000089,-0.07299999893,-0.05700000003),Vector3(0.08500000089,0.07136815786,0.06399999559)],
}

func toy(m,key):
	if key in ["palm","steam","waves","far"]:return m.finish()
	_base(m,8 if key=="shell" else (12 if key=="rope" else 13))
	match key:
		"pouch","worn","front":_bag()
		"harness":
			kind(2)
			for s in [-1,1]:
				jewel(Vector3(.197*s,.276,-.549),-Z,U,.017,ROSE,12,STEEL)
		"shell":_conch()
		"flap","gull":_bird()
		"float":_life()
		"rope":_line()
		"meal":_snack()
	if key in LIMITS:fitted(LIMITS[key][0],LIMITS[key][1])
	return metalwork()

func _lid(p,side):
	var strap=p+X*.168*side
	kind(2)
	for n in [Z,-Z]:
		var sign_x=n.z
		panel(p+n*.323+U*.03,X*.17,U*.021,ACANTHUS)
		panel(strap+n*.3305+U*.031,X*.027*sign_x,U*.029,NAVY)
		tube(strap+n*.329+U*.03,strap+n*.334+U*.03,.009,STEEL,7,.007)
	panel(strap+U*.16,Z*.148,X*.025,ACANTHUS)
	if side>0:
		# Only the mystery lid carries the wax seal. The other stays
		# clear for the actual reward sprite and its punched twine.
		var seal=p-X*.026+U*.167
		jewel(seal,U,-Z,.089,SEAL,24,BRONZE,.19)
		for s in [-1,1]:
			tube(p+X*.106*s+U*.145-Z*.182,p+X*.106*s+U*.145+Z*.182,.0038,SILK,4)

func trunk(m,key,open_side):
	if key in ["far","confetti"]:return m.finish()
	_base(m,4,true)
	if key=="cover":
		_lid(Vector3(.292*open_side,0,.333),open_side)
	else:
		kind(2)
		for side in [-1,1]:
			if open_side!=side:_lid(Vector3(.292*side,.492,0),side)
			for n in [Z,-Z]:
				var p=X*.258*side+n*.311+U*.294
				var strap=X*.46*side+n*.323
				panel(strap+U*.284,X*.021,U*.096,ACANTHUS)
				panel(X*.252*side+n*.325+U*.075,X*.221,U*.025,ACANTHUS)
				if side<0:
					jewel(p-U*.023+n*.042,n,U,.048,SEAL,16,STEEL,.17)
				else:
					jewel(p+n*.028,n,U,.096,SEAL,20,BRONZE,.175)
				for j in 4:
					pin(strap+U*(.175+j*.064)+X*.027,.005,SHINE)
				if n==Z:jewel(strap+U*.432+n*.027,n,U,.036,ROSE,12,STEEL,.19)
			band(Vector3(.594*side,.279,-.078),Vector3(.594*side,.279,.078),X,U,.0238,.0238,NAVY,16)
		band(U*.731-Z*.066,U*.731+Z*.066,X,U,.0367,.0367,ACANTHUS,20,4)
	return metalwork()
