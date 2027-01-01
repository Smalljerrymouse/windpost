extends "res://silversmith.gd"
## Distinguish each pickup at the normal inventory angle (front = -Z).
## Forage has seeds, cuts and leaf veins. Equipment carries the line's silver.
const LEAF=Color("47782f")
const YOUNG=Color("a2c969")
const HONEY=Color("f8af48")
const PALE=Color("fff2d6")
const UMBER=Color("784139")
const CORAL=Color("f26148")
const JADE=Color("1d9692")
const FRUIT=6
const HERB=7
const CRYSTAL=8
const TOAST=9
const GRILL=10
const CREAM=11
const WICKER=12
const FABRIC=13
const ALLOY=14

func _finish_id(id:int):
	if id in [1,5,8,13,17,29,33,34,36,37,39,40,45,47]:return FRUIT
	if id in [3,22,26,41]:return HERB
	if id in [11,18,19,21,25,27,42,48,49,51,59,64]:return CRYSTAL
	if id in [7,38,43,44,46,52,54,55]:return TOAST
	if id==14:return GRILL
	if id in [4,20,28,30,31,32,35,50,53,56]:return CREAM
	if id==57:return WICKER
	if id in [10,15,16,60,63]:return FABRIC
	return ALLOY

func make(input,id:int):
	var group=_finish_id(id)
	kind(group)
	adopt(input)
	# Preserve pigment differences in a single model. A leaf on a berry should
	# retain its veins, and a metal screw on a fabric pack its polished finish.
	for k in colors.size():
		var c=colors[k]
		var p=verts[k]
		if c.g>c.r+.11 and c.g>c.b+.092 and group in [FRUIT,HERB,TOAST]:
			coordinates[k].x=-HERB
		elif id==29 and c.r>.65:coordinates[k].x=-5.
		elif id==14 and c.g>.51:coordinates[k].x=-TOAST
		elif id in [24,58,61,62] and c.b>c.r+.22:coordinates[k].x=-ALLOY
		elif id in [46,57] and p.y>.12:coordinates[k].x=-TOAST
		elif id in [16,64] and p.y<-.188:coordinates[k].x=-WICKER
		elif id in [18,32,49,53,56] and p.y<-.051:coordinates[k].x=-ALLOY
		elif id==15 and c.b>.78:coordinates[k].x=-CREAM
		elif id==64 and p.y>-.11 and c.b>.87:coordinates[k].x=-3.
		if id in [9,11,12,20,23,24,25,49,51,58,60,61,62] and c.r>.79 and c.g>.46 and c.g<.91 and c.b<.43:
			colors[k]=c.lerp(STEEL,.52)
	kind(ALLOY)
	if id<=32:_provisions(id)
	else:_specials(id)
	return metalwork()

func _belt(y,r,h,pat=ACANTHUS,p=O):
	band(p+U*(y-h*.5),p+U*(y+h*.5),X,Z,r,r,pat,6,6)
func _wire(y,r,rr=.007,metal=STEEL,p=O):
	loop(p+U*y,X*r,Z*r,rr,metal,16,4)
func _pea(q,rad,c,rot=0.):
	egg(q,rad,c,6,4,Z*rot,1.)
func _petals(a,w,c,n=5):
	kind(HERB)
	for i in n:
		var t=TAU*i/n
		_pea(a+Vector3(cos(t),sin(t),0)*w*.66,Vector3(.33,.58,.21)*w,c,t-PI*.5)
	pin(a-Z*w*.16,w*.375,HONEY)
func _sprig(p,size,turn=0.):
	kind(HERB)
	for s in [-1,1]:
		var end=p+Vector3(.13*s,.112-.042*s,-.06).rotated(Z,turn)*size
		leaf(p,end,.043*size,.014*size,YOUNG if s==1 else LEAF)
		tube(p-Z*.009*size,end-Z*.006*size,.005*size,IVORY,4,.002*size)
func _dew(p,r,skin,c,n,shift=0.):
	for i in n:
		var t=TAU*(i+.13)/n
		var q=p+Vector3(cos(t)*r,shift*sin(t*3.),sin(t)*r)
		_pea(q,Vector3(.76,1.24,.75)*skin,c,.48*cos(t))
func _badge(p,r,src=ROSE):
	jewel(p,-Z,U,r,src,16,STEEL,.15)
func _grains(p,w,d,count,c):
	kind(CREAM)
	for i in count:
		var phi=i*2.39996
		var s=sqrt((i+.5)/count)
		var r=(.65+.19*cos(i*5.624))*minf(w,d)/sqrt(count)
		_pea(p+Vector3(cos(phi)*w*s,.003*sin(i),sin(phi)*d*s),Vector3(r*.52,r*.36,r),c.lerp(PALE,.41*sin(i)*sin(i)),phi)
func _pip(p,r,c=PALE):
	_pea(p,Vector3(.6,1.,.55)*r,c,.49)

func _provisions(i):
	match i:
		1:
			for j in 2:_dew(U*(.093-j*.132),.221+.016*j,.012,Color("ebaa74"),12,.024)
			_sprig(U*.211,.59,.62)
		2:
			_belt(.156,.095,.073,BRAID,X*.109)
			for j in 3:_wire(-.032+j*.035,.063+j*.003,.006,STEEL,X*.109)
			_badge(Vector3(-.205,.022,-.119),.044)
		3:
			_wire(-.11,.052,.012,HONEY)
			_petals(Vector3(.084,.033,-.053),.06,IVORY)
			_sprig(Vector3(-.068,.032,-.02),.806)
		4:
			for s in [-1,1]:
				box(Z*s*.087,Vector3(.203,.236,.014),SILK)
				panel(Z*s*.102,X*.202,U*.236,MAP)
				jewel(Z*s*.109,Z*s,U,.145,ROSE,20,STEEL,.16)
				panel(Z*s*.065-U*.258,X*.19,U*.019,BRAID)
		5:
			_sprig(U*.153,.678,.39)
			for s in [-1,1]:
				for j in 3:
					var q=Vector3(s*.149,.04-j*.039,-.065)
					leaf(q,q+Vector3(s*(.17-j*.029),.165-j*.068,.014),.026,.013,PALE)
			_dew(-U*.155,.158,.009,HONEY,11)
		6:
			_belt(.064,.217,.049)
			_wire(.118,.216,.009,STEEL)
			_wire(-.201,.193,.009,INK)
			_sprig(Vector3(-.06,.128,.008),.47,-.63)
		7:
			kind(TOAST)
			for s in [-1,1]:
				loop(Z*.084*s,X*.271,U*.271,.011,Color("d08b3b"),18,5)
				for j in 12:
					var d=X.rotated(Z,j*TAU/12.)
					_pea(d*.223+Z*.118*s,Vector3(.012,.024,.009),IVORY,j*TAU/12.)
		8:
			_dew(U*.061,.283,.013,PALE,17,.018)
			_wire(-.062,.105,.011,IVORY)
			_sprig(Vector3(.028,.199,0),.531)
		9:
			_belt(-.124,.255,.053)
			_wire(.094,.172,.009,SHINE)
			_wire(-.157,.256,.007,SHINE)
			_badge(-Z*.217,.05)
		10:
			_badge(Vector3(0,.047,-.054),.069,SEAL)
			for s in [-1,1]:
				tube(U*.301-Z*.012,X*.259*s+U*.062-Z*.017,.007,IVORY,5)
				tube(-U*.151-Z*.012,X*.259*s+U*.062-Z*.017,.006,BRONZE,5)
		11:
			for s in [-1,1]:
				var p=X*.159*s
				loop(p-Z*.117,X*.131,U*.131,.014,SHINE,20)
				for j in 8:pin(p-Z*.118+X.rotated(Z,j*PI*.25)*.143,.009,INK)
				band(p-Z*.081,p-Z*.038,X,U,.17,.17,BRAID,6,5)
		12:
			_belt(-.258,.089,.071)
			_wire(-.222,.086,.007,INK)
			_wire(-.007,.077,.007,SHINE)
		13:
			_sprig(U*.161,.69)
			_dew(-U*.104,.217,.01,Color("91f5cf"),10,.043)
		14:
			kind(GRILL)
			for j in 3:
				var q=U*(j*.181-.145)
				for s in [-1,1]:
					for k in [-1,0,1]:
						var t=q+Vector3(.052*k,0,s*.113)
						tube(t+Vector3(.019,.054,0),t-Vector3(.019,.054,0),.006,Color("662d21"),4)
			_sprig(U*.29,.57)
		15:
			for s in [-1,1]:
				panel(X*s*.194-Z*.125-U*.036,U*.15,X*.034,NAVY)
				for d in [-1,1]:pin(X*s*.193+U*(d*.129-.036)-Z*.132,.014,SHINE)
				box(Vector3(.26*s,-.036,-.108),Vector3(.029,.151,.012),STEEL)
		16:
			for j in 8:
				var d=X.rotated(U,j*TAU/8.)
				var a=d*.074-U*.128
				for r in [[.14,-.069],[.224,.078],[.23,.163],[.184,.258],[.104,.314],[.02,.337]]:
					var b=d*r[0]+U*r[1]
					tube(a,b,.004,IVORY,4)
					a=b
			_belt(-.118,.098,.034,BRAID)
			_wire(.072,.222,.006,STEEL)
		17:
			_wire(.13,.131,.008,IVORY)
			_petals(Vector3(.134,.118,-.079),.065,Color("ffca72"))
			_sprig(Vector3(.098,.121,-.074),.51)
		18:
			_belt(-.073,.268,.044)
			_wire(-.045,.269,.006,SHINE)
			_dew(-U*.121,.235,.012,OPAL,12)
		19:
			for s in [-1,1]:
				loop(X*s*.195,U*.093,Z*.093,.011,STEEL,12)
				band(X*(s*.128-.016),X*(s*.128+.016),Z,U,.166,.166,BRAID,6,4)
		20:
			_belt(-.186,.226,.041,BRAID)
			_wire(.112,.21,.008,STEEL)
			_grains(U*.172,.123,.106,11,SNOW)
		21:
			_belt(.153,.191,.038)
			jewel(U*.225,U,-Z,.147,WOOD,18,BRONZE,.035)
			_wire(-.211,.229,.006,BRONZE)
		22:
			for j in [-1,1]:
				for k in range(3):
					var b=Vector3(-.045+.031*k,-.113+k*.071,-.055)
					tube(b,b+Vector3(.106*j,.069,.009),.006,IVORY,4,.002)
			_pip(Vector3(.013,.096,-.057),.017,OPAL)
		23:
			_badge(Vector3(-.083,-.038,-.172),.086)
			for j in [-1,1]:box(Vector3(.283,.048,.122*j),Vector3(.039,.062,.008),STEEL)
		24:
			var d=Vector3(.73,.06,-.731).normalized()
			var a=d.cross(U).normalized()
			var b=d.cross(a)
			band(d*.117,d*.219,a,b,.159,.159,ACANTHUS,7,5)
			loop(d*.353,a*.15,b*.15,.009,SHINE,20)
			loop(-d*.261,a*.117,b*.117,.007,SHINE,16)
		25:
			_belt(.21,.125,.052)
			_wire(.161,.093,.008,STEEL)
			_badge(Vector3(.014,.115,-.129),.043,SEAL)
		26:
			_sprig(U*.118,.809,-.34)
			for s in [-1,1]:
				tube(Vector3(.146*s,-.19,0),Vector3(.196*s,-.259,.01),.011,Color("d5a678"),5,.002)
		27:
			_dew(-U*.028,.215,.014,HONEY,10,.061)
			for s in [-1,1]:
				var q=Vector3(.149*s,.071,-.131)
				tube(q,q-X*s*.043-U*.082,.009,CORAL,5,.003)
		28:
			_dew(U*.027,.266,.016,SHINE,15,.043)
			for j in 9:pin(Vector3(.169*cos(j*1.61),.126+.085*sin(j),-.136),.022,SHINE)
		29:
			kind(5)
			_dew(-U*.123,.185,.012,Color("cbff88"),12,.046)
			_sprig(U*.118,.71)
		30:
			_wire(-.24,.049,.008,CORAL)
			_wire(-.27,.045,.009,IVORY)
			_petals(Vector3(.087,-.061,-.145),.052,PALE)
		31:
			for j in range(4):
				for k in [-1,1]:
					var b=Vector3(k*(.146-.018*j),-.057+.044*j,-.077)
					_pea(b,Vector3(.011,.021,.009),Color("dbc298"),.48*k)
					_pea(b+X*k*.041,Vector3(.009,.017,.008),IVORY,-.4*k)
		32:
			_wire(.114,.311,.011,STEEL)
			_belt(.074,.307,.043,BRAID)
			_wire(-.204,.147,.009,BRONZE)
			_sprig(Vector3(.018,.13,-.138),.46)

func _specials(i):
	match i:
		33:
			var tip=Vector3(-.041,.214,.026)
			_sprig(tip,1.03,.63)
			tube(tip,tip+Vector3(.103,.113,-.054),.023,UMBER,6,.012)
			_wire(.241,.027,.009,IVORY,Vector3(-.019,0,.013))
		34:
			var p=Vector3(.089,-.067,-.167)
			for k in 8:
				var d=X.rotated(Z,(k+.48)*TAU/8)
				_pea(p+d*(.099+.024*cos(k*3)),Vector3(.009,.021,.006),PALE,TAU*(k+.48)/8-PI*.5)
			loop(p,X*.19,U*.19,.006,IVORY,24,4)
		35:
			var axis=Vector3(-.127,.38,-1.).normalized()
			var v=axis.cross(X).normalized()
			var u=v.cross(axis)
			for k in 2:
				var q=Vector3((k-.5)*.271,(k-.5)*.171,0)+axis*.22
				for j in 13:
					var a=j*TAU/13.
					_pea(q+(u*cos(a)+v*sin(a))*.127,Vector3(.017,.024,.014),PALE,a)
		36:
			for j in 11:
				var t=TAU*(j+.5)/11.
				var d=Vector3(cos(t),0,sin(t))
				var p=d*.202+U*.079
				for k in [-1,1]:tube(p,p+d*.047+U*.019*k,.009,IVORY,4,.002)
		37:
			for k in 3:
				var a=Vector3((k-1.)*.147,.047-.163*int(k==1),-.128*int(k==1))
				for j in [-1,1]:
					var q=a+Vector3(.04*j,0,-.123)
					tube(q,q+Vector3(.032*(k-1),-.117,.024),.009,Color("e89348"),5,.002)
				_petals(a+U*.167-Z*.058,.042,LEAF)
		38:
			_dew(U*.187,.211,.024,Color("cc8341"),14,.019)
			_wire(.08,.249,.009,UMBER)
			tube(-U*.289,-U*.319,.027,UMBER,6,.003)
		39:
			for j in 10:
				var d=X.rotated(U,TAU*(j+.5)/10)
				tube(d*.092-U*.009,d*.282+U*.028,.014,IVORY,5,.008)
			_wire(-.066,.109,.014,Color("f6bece"))
			_dew(U*.193,.195,.013,SHINE,9,.016)
		40:
			_sprig(Vector3(0,.139,.029),1.31,-.27)
			for j in 6:
				var a=(j-3)*.27
				var q=Vector3(.003,-.041+.184*sin(a),-.186*cos(a))
				tube(q,q+Vector3(0,.045*cos(a),.053*sin(a+.13)),.008,Color("c73b46"),5)
		41:
			_dew(-U*.199,.151,.021,YOUNG,13,.017)
			_wire(-.244,.139,.009,Color("e4edb8"))
		42:
			kind(3)
			_dew(U*.122,.151,.024,SHINE,9,.012)
			_dew(-U*.172,.229,.011,OPAL,12,.027)
		43:
			for j in 2:
				var p=Vector3((j-.5)*.28,(j-.5)*.182,-.069*j)
				for s in range(-2,3):
					var a=s*.197
					tube(p+Vector3(sin(a)*.17,-.093,-cos(a)*.17),p+Vector3(sin(a)*.128,.088,-cos(a)*.128),.008,Color("b66936"),4,.002)
		44:
			_sprig(Vector3(.298,.091,.022),.46,.75)
			for j in 5:_pip(Vector3(-.128+.061*j,-.104+.021*j,-.125-.021*sin(j)),.017,HONEY)
		45:
			for j in 6:
				var d=X.rotated(U,TAU*j/6)
				leaf(Vector3(-.113,.23,0),Vector3(-.09,.156,0)+d*.149,.036,.022,LEAF,d)
			_wire(.237,.047,.009,YOUNG,-X*.113)
		46:
			_wire(.126,.26,.014,IVORY)
			_belt(.112,.258,.032,BRAID)
		47:
			kind(3)
			_dew(-U*.149,.151,.013,SHINE,12,.016)
			_petals(Vector3(.078,.13,-.101),.053,IVORY)
		48:
			kind(5)
			for k in 6:
				var d=X.rotated(U,TAU*(k+.5)/6)
				var q=d*.234-U*.054
				tube(q,d*.192-U*.139,.011,OPAL,4,.002)
				tube(q,d.rotated(U,.107)*.235+U*.032,.011,SHINE,4,.004)
		49:
			_wire(.193,.221,.011,SHINE)
			_belt(-.143,.184,.061)
			_wire(-.228,.17,.008,STEEL)
		50:
			for s in [-1,1]:
				panel(Vector3(0,.004,.247*s),X*.333,U*.038,ACANTHUS)
				_grains(Vector3(.144*s,.229,.052),.109,.084,9,Color("e7c38c"))
		51:
			_wire(.263,.194,.009,STEEL)
			_belt(.221,.198,.046,BRAID)
			_wire(.154,.185,.009,IVORY)
			jewel(U*.287,U,X,.123,SEAL,16,BRONZE,.073)
		52:
			kind(TOAST)
			_dew(U*.047,.312,.024,Color("e2a151"),24,.012)
			_grains(U*.117,.182,.173,15,PALE)
		53:
			_wire(.103,.303,.012,IVORY)
			_belt(.067,.293,.036,BRAID)
			_sprig(Vector3(.053,.13,-.117),.605,.71)
			_grains(U*.126,.211,.219,15,YOUNG)
		54:
			loop(U*.107,X*.305,Z*.25,.012,PALE,22,5)
			_grains(U*.132,.233,.194,23,Color("c46b25"))
			_sprig(Vector3(-.091,.142,-.091),.56,-.62)
		55:
			_grains(U*.115,.185,.203,23,Color("ae632c"))
			for j in 3:
				var p=Vector3(.014*cos(j*2.4),j*.096-.124,.029*sin(j*3.))
				_wire(-.017,.245,.01,Color("b86d38"),p)
		56:
			_wire(-.087,.309,.011,STEEL)
			_wire(-.113,.301,.009,OPAL)
			_dew(U*.147,.163,.011,Color("c85a24"),9,.019)
		57:
			for k in range(-3,4):
				var z=-.199*sqrt(1.-k*k*.071)
				tube(Vector3(k*.071,-.225,z+.008),Vector3(k*.076,.059,1.182*z),.011,Color("eabe88"),6)
			loop(U*.064,X*.346,Z*.238,.013,SILK,20,5)
			_badge(Vector3(0,-.058,-.236),.061,SEAL)
		58:
			_belt(.199,.187,.047)
			_wire(-.221,.228,.008,BRONZE)
			loop(Vector3(0,-.046,-.273),X*.14,U*.14,.009,STEEL,18,5)
		59:
			_belt(.213,.119,.036,BRAID)
			_wire(.236,.083,.009,IVORY)
			jewel(U*.302,U,X,.064,ROSE,12,STEEL,.097)
			_wire(.141,.114,.006,STEEL)
		60:
			panel(Vector3(-.126,.205,-.139),X*.133,U*.033,ACANTHUS)
			for j in 3:
				var a=Vector3(-.047,.106-.059*j,-.154)
				tube(a-X*.093-U*.035,a+X*.072,.009,IVORY,6)
				for s in [-1,1]:pin(a+X*.083*s-U*.012,.012,STEEL)
			for j in 9:
				var q=Vector3(j*.059-.224,-.185,-.16)
				tube(q,q+X*.036,.005,SILK,4)
		61:
			for s in [-1,1]:
				var p=Vector3(-.011,-.109,.031)+Z*.206*s
				jewel(p,Z*s,U,.107,ROSE,16,STEEL,.079)
				loop(p-Z*.018*s,X*.154,U*.154,.008,SHINE,16,5)
		62:
			_belt(-.154,.102,.094)
			_wire(.147,.211,.009,STEEL)
			for k in 5:
				var d=X.rotated(U,TAU*k/5)
				var q=d*.16+U*.237
				tube(d*.198+U*.152,q,.012,STEEL,5)
				tube(q,d*.029+U*.323,.011,STEEL,5)
			pin(U*.328,.025,BRONZE)
		63:
			tube(Vector3(0,.067,-.212),Vector3(0,.067,-.258),.071,BRONZE,12,.068)
			_badge(Vector3(0,.067,-.258),.069)
			for k in 12:
				var d=X.rotated(U,TAU*k/12)
				tube(d*.179+U*.093,d*.345-U*(.249+.061*(k%2)),.006,STEEL,4)
		64:
			_belt(-.243,.126,.076,HIDE)
			_wire(-.191,.135,.009,STEEL)
			_wire(-.279,.124,.008,SILK)
			for s in [-1,1]:
				tube(Vector3(0,-.205,0),Vector3(s*.181,-.05,0),.006,STEEL,5)
