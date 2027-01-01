extends "res://courier_mesh.gd"
## Interchangeable accessories, all positioned relative to the same head and
## shoulder marks as the original character. No extra skeleton or texture set.
const X=Vector3.RIGHT
const U=Vector3.UP
const Z=Vector3.BACK
const O=Vector3.ZERO
const GOLD=Color("ffbb3f")
const LEMON=Color("ffdf7a")
const PORCELAIN=Color("fff8e7")
const NAVY=Color("1c4260")
const SKY=Color("4fccdf")
const CORAL=Color("f35044")
const CARMINE=Color("a42a3c")
const MINT=Color("43d8ae")
const TEAL=Color("11697a")
const BLACK=Color("182533")
const COCOA=Color("613529")

func ring(p:Vector3,a:Vector3,b:Vector3,width:float,color:Color,n:=22):
	var old=[]
	for i in range(n+1):
		var t=i*TAU/n
		var v=a*cos(t)+b*sin(t)
		var w=v.normalized()
		var nrm=a.cross(b).normalized()
		var q=[]
		for j in 6:
			var s=j*TAU/6
			q.append(p+v+width*(w*cos(s)+nrm*sin(s)))
		if i>0:
			for j in 6: quad(old[j],q[j],q[j-1],old[j-1],color)
		old=q

func star(p:Vector3,r:float,c:Color):
	for i in 10:
		var a=i*TAU/10
		var b=(i+1)*TAU/10
		var v=Vector3(sin(a),cos(a),0)*(r if i%2==0 else .48*r)
		var w=Vector3(sin(b),cos(b),0)*(r if i%2 else .48*r)
		tri(p-Z*.23*r,p+v,p+w,c if i%2==0 else c.lightened(.19))
		tri(p+Z*.12*r,p+w,p+v,c.darkened(.11))

func anchor(p:Vector3):
	tube(p-U*.026,p+U*.013,.004,GOLD,6)
	ring(p+U*.022,X*.009,U*.009,.003,GOLD,10)
	tube(p-U*.004-X*.018,p-U*.004+X*.018,.0038,GOLD,5)
	for s in [-1,1]:
		var tip=p+X*s*.024-U*.014
		tube(p-U*.026,tip,.004,GOLD,5)
		tri(tip-X*.008*s,tip+X*.004*s+U*.011,tip+X*.007*s-U*.006,LEMON)

func hat(style:int):
	match style:
		1:
			lathe(O,[Vector3(.152,-.009,.154),Vector3(.153,.027,.155),Vector3(.188,.076,.184),Vector3(.177,.104,.176),Vector3(.127,.116,.127)],[NAVY,PORCELAIN,PORCELAIN,Color("f8efdf")],24)
			lathe(O,[Vector3(.156,.002,.156),Vector3(.157,.009,.157)],[GOLD],24)
			egg(U*.121,Vector3(.032,.022,.032),CORAL,10,5)
			var q=Vector3(0,.051,-.178)
			tube(q+Z*.012,q-Z*.007,.043,NAVY,14)
			anchor(q-Z*.009)
			for s in [-1,1]:
				var a=Vector3(0,.013,.145)
				var b=Vector3(.068*s,-.102,.202)
				quad(a-X*.025,a+X*.025,b+X*.027,b-X*.027,NAVY)
				quad(b-X*.027,b+X*.027,b+X*.026+U*.017,b-X*.026+U*.017,GOLD)
		2:
			ring(O,X*.133,Z*.135,.012,TEAL,20)
			for i in 11:
				var t=i*TAU/11.
				egg(Vector3(sin(t),.028,cos(t))*.143,Vector3.ONE*.018,PORCELAIN,7,5)
			var p=Vector3(.079,.069,-.118)
			for j in 3:
				var end=p+Vector3(.138-.026*j,.084-.057*j,.057)
				leaf(p,end,.024,.012,MINT if j!=1 else TEAL)
			for j in 7:
				var t=j*TAU/7.
				var dir=Vector3(cos(t),sin(t),0)
				egg(p+dir*.064,Vector3(.054,.03,.018),Color("ff8a82") if j%2 else CORAL,9,5,Vector3(0,.08,t))
				leaf(p-Z*.018,p+dir*.081-Z*.017,.008,.004,PORCELAIN)
			egg(p-Z*.027,Vector3(.037,.037,.026),GOLD,12,6)
			# Fluted pearl shell, peeking up above the coral petals.
			var q=Vector3(-.057,.009,-.018)
			for j in 7:
				var t=-.94+j*.282
				var d=Vector3(sin(t),cos(t),.214)*(.106+.02*cos(t))
				egg(q+d*.49,Vector3(.023,.061,.014),PORCELAIN if j%2 else Color("ffd7b6"),8,6,Vector3(.17,.037,-t))
		3:
			lathe(O,[Vector3(.151,-.008,.152),Vector3(.151,.034,.153),Vector3(.192,.079,.193),Vector3(.185,.099,.186),Vector3(.124,.113,.124)],[NAVY,Color("185373"),GOLD,Color("246485")],24)
			egg(Vector3(0,.003,-.127),Vector3(.145,.017,.101),BLACK,20,5,Vector3(.036,0,0))
			lathe(O,[Vector3(.156,.011,.157),Vector3(.156,.023,.158)],[CORAL],26)
			var p=Vector3(0,.061,-.183)
			box(p,Vector3(.048,.031,.009),GOLD)
			box(p-Z*.007,Vector3(.041,.024,.005),PORCELAIN)
			for s in [-1,1]:
				tube(p+Vector3(s*.041,.019,-.014),p+Vector3(0,-.011,-.014),.004,CARMINE,5)
				egg(Vector3(.149*s,.015,-.034),Vector3.ONE*.018,GOLD)
				for k in 2:
					var a=p+Vector3(s*.042,-.012*k,.006)
					leaf(a,a+Vector3(s*(.061-.016*k),.029-k*.006,.039),.009,.004,LEMON)
		4:
			egg(U*.011,Vector3(.153,.091,.154),SKY,18,7)
			lathe(O,[Vector3(.155,-.009,.157),Vector3(.155,.021,.157)],[NAVY],24)
			for i in 6:
				var t=i*PI/3.
				var d=Vector3(cos(t),0,sin(t))
				tube(d*.152+U*.02,d*.112+U*.076,.007,PORCELAIN,5)
				tube(d*.112+U*.076,U*.105,.007,PORCELAIN,5)
			egg(U*.101,Vector3(.043,.027,.043),GOLD,12,6)
			tube(U*.113,U*.161,.013,CORAL)
			star(-Z*.159+U*.013,.043,GOLD)
		5:
			lathe(O,[Vector3(.152,-.012,.154),Vector3(.156,.021,.157),Vector3(.157,.029,.16)],[GOLD,LEMON],24)
			for i in 7:
				var t=i*TAU/7.
				var d=Vector3(sin(t),0,-cos(t))
				var side=Vector3(cos(t),0,sin(t))
				var p=d*.147+U*.018
				var tip=p+d*.034+U*(.146 if i==0 else .112)
				tri(p-side*.071,p+side*.071,tip,GOLD)
				tri(p-side*.062,p+side*.062,tip-d*.008,LEMON)
				egg(tip,Vector3.ONE*.019,MINT,8,5)
				if i!=0:
					for j in range(-1,2):
						egg(p+d*.009+side*j*.037-U*(.009 if j else 0.),Vector3.ONE*(.041 if not j else .027),PORCELAIN,8,5)
			egg(Vector3(0,.032,-.164),Vector3(.046,.039,.02),TEAL,10,5)
			star(Vector3(0,.027,-.187),.031,PORCELAIN)
		6:
			# 船长帽: 晴海号船长礼帽 (royal navy & ivory peaked cap + gold bullion visor + anchor crest)
			lathe(O,[Vector3(.154,-.010,.156),Vector3(.154,.036,.157),Vector3(.208,.088,.205),Vector3(.201,.114,.198),Vector3(.136,.126,.136)],[NAVY,PORCELAIN,PORCELAIN,Color("f7edd9")],26)
			lathe(O,[Vector3(.158,.006,.159),Vector3(.159,.022,.160)],[GOLD],26)
			lathe(O,[Vector3(.157,.022,.158),Vector3(.157,.032,.159)],[CARMINE],26)
			# Glossy obsidian visor with twin gold laurel leaf trims
			egg(Vector3(0,.001,-.136),Vector3(.158,.017,.114),BLACK,22,5,Vector3(.048,0,0))
			for s in [-1,1]:
				leaf(Vector3(s*.032,.011,-.215),Vector3(s*.115,.011,-.172),.018,.007,GOLD)
				egg(Vector3(.155*s,.016,-.036),Vector3.ONE*.019,GOLD,8,4)
			# Golden cord across front visor + winged anchor emblem
			tube(Vector3(-.148,.016,-.042),Vector3(-.076,.024,-.162),.009,GOLD,6)
			tube(Vector3(-.076,.024,-.162),Vector3(.076,.024,-.162),.009,GOLD,6)
			tube(Vector3(.076,.024,-.162),Vector3(.148,.016,-.042),.009,GOLD,6)
			var crest=Vector3(0,.068,-.195)
			tube(crest+Z*.014,crest-Z*.008,.046,NAVY,14)
			ring(crest-Z*.008,X*.046,U*.046,.006,GOLD,16)
			anchor(crest-Z*.010)
		7:
			# 蘑菇帽: 巨菌密林斑点大菌帽 (plump scalloped crimson toadstool cap + cream gills + ivory spots)
			lathe(O,[Vector3(.148,-.014,.148),Vector3(.215,-.004,.212),Vector3(.252,.032,.248),Vector3(.244,.074,.240),Vector3(.202,.132,.198),Vector3(.126,.176,.124),Vector3(.036,.192,.036)],[PORCELAIN,Color("f5dec0"),CORAL,Color("d93a32"),Color("c9322c"),Color("e04a3b")],24)
			# Creamy pleated gill ribs underneath rim
			for i in 12:
				var t=i*TAU/12.
				var d=Vector3(cos(t),0,sin(t))
				tube(d*.145-U*.008,d*.232+U*.012,.009,Color("eed5b0"),5)
			# Raised porcelain mushroom spots across the plump red dome
			for sp in [[Vector3(0,.186,-.032),.034],[Vector3(.112,.145,-.128),.032],[Vector3(-.122,.138,-.112),.030],[Vector3(.174,.082,-.042),.028],[Vector3(-.178,.088,.026),.029],[Vector3(.082,.146,.128),.031],[Vector3(-.092,.142,.122),.027],[Vector3(0,.096,-.198),.030],[Vector3(.142,.088,.116),.025],[Vector3(-.146,.082,-.116),.024]]:
				egg(sp[0],Vector3(sp[1],sp[1]*.62,sp[1]),PORCELAIN,9,5)
			# Tiny companion mini-mushroom sprouting jauntily on the right shoulder of the cap
			var mb=Vector3(.158,.118,-.068)
			tube(mb,mb+Vector3(.038,.062,-.012),.015,PORCELAIN,7,.011)
			egg(mb+Vector3(.044,.074,-.014),Vector3(.044,.026,.044),Color("ff7354"),10,5,Vector3(0,0,-.35))
			egg(mb+Vector3(.052,.094,-.016),Vector3(.012,.008,.012),PORCELAIN,6,4)
		8:
			# 小皇冠: 黄金宝石小皇冠 (playful royal gold crown + crimson velvet cushion + faceted gems)
			var cr_base=Vector3(0,.004,-.006)
			lathe(cr_base,[Vector3(.126,-.010,.128),Vector3(.136,.024,.138),Vector3(.148,.056,.150)],[GOLD,LEMON],24)
			# Plump crimson velvet cushion inside crown
			egg(cr_base+U*.058,Vector3(.112,.064,.112),CARMINE,16,6)
			egg(cr_base+U*.124,Vector3(.024,.024,.024),GOLD,10,5)
			# Six golden crown spires topped with pearls & alternating gems
			var gems=[CORAL,MINT,SKY,CORAL,MINT,SKY]
			for i in 6:
				var t=i*TAU/6.
				var d=Vector3(sin(t),0,-cos(t))
				var side=Vector3(cos(t),0,sin(t))
				var p=cr_base+d*.136+U*.042
				var tip=p+d*.028+U*(.096 if i==0 else .078)
				tri(p-side*.066,p+side*.066,tip,GOLD)
				tri(p-side*.052,p+side*.052,tip-d*.008,LEMON)
				egg(tip+U*.010,Vector3.ONE*(.021 if i==0 else .017),PORCELAIN,8,5)
				egg(cr_base+d*.146+U*.024,Vector3(.024,.024,.014),gems[i],8,5,Vector3(0,-t,0))
		9:
			# 探险盔: 琥珀断崖探险软木盔 (khaki pith explorer helmet + leather band + brass compass + desert leaves)
			var khaki=Color("d9b984")
			var sand=Color("e8cfa0")
			lathe(O,[Vector3(.150,-.016,.152),Vector3(.218,-.008,.230),Vector3(.212,.010,.224),Vector3(.156,.024,.162),Vector3(.146,.076,.150),Vector3(.104,.118,.108),Vector3(.034,.136,.036)],[khaki.darkened(.14),sand,khaki,sand,khaki,sand],24)
			# Top vent button
			egg(U*.140,Vector3(.026,.014,.026),COCOA,10,5)
			# Braided leather band + golden buckle + compass emblem
			lathe(O,[Vector3(.159,.016,.165),Vector3(.159,.036,.165)],[COCOA],24)
			var badge=Vector3(0,.058,-.160)
			tube(badge+Z*.012,badge-Z*.008,.034,GOLD,12)
			star(badge-Z*.011,.028,PORCELAIN)
			# Two fresh emerald desert leaves tucked on the right brim
			var lp=Vector3(.154,.034,-.032)
			leaf(lp,lp+Vector3(.084,.082,.042),.028,.010,MINT)
			leaf(lp,lp+Vector3(.092,.038,.076),.024,.009,TEAL)
		10:
			# 雪绒帽: 白鲸冰脊绒球毛线帽 (glacier-blue & snow-white knit alpine beanie + fluffy pom-pom + ear ties)
			var ice=Color("3a86b5")
			var frost=Color("7bc7e6")
			lathe(O,[Vector3(.158,-.014,.160),Vector3(.168,.012,.170),Vector3(.165,.040,.167)],[PORCELAIN,Color("e6f4fa")],24)
			lathe(O,[Vector3(.155,.038,.157),Vector3(.150,.084,.152),Vector3(.112,.122,.114),Vector3(.042,.140,.042)],[ice,frost,ice],24)
			# Knit diamond accents around cuff
			for i in 10:
				var t=i*TAU/10.
				var p=Vector3(sin(t)*.169,.016,-cos(t)*.171)
				egg(p,Vector3(.014,.014,.009),GOLD if i%2==0 else CORAL,6,4)
			# Oversized fluffy cream pom-pom cluster on top
			var pt=U*.158
			egg(pt,Vector3(.056,.052,.056),PORCELAIN,12,6)
			for i in 6:
				var t=i*TAU/6.
				egg(pt+Vector3(cos(t)*.032,sin(i*1.7)*.016,sin(t)*.032),Vector3.ONE*.028,Color("f7fbff"),8,4)
			# Twin braided winter ear cords with sky-blue pompoms
			for s in [-1,1]:
				var e0=Vector3(.157*s,.007,.027)
				var e1=Vector3(.218*s,-.076,.045)
				tube(e0,e1,.012,PORCELAIN,6,.010)
				egg(e1-U*.014,Vector3.ONE*.026,frost,8,5)
		11:
			# 夜灯笠: 夜灯天阶竹编星灯斗笠 (wide conical woven bamboo hat + indigo rim + dangling golden star-lantern)
			var bamboo=Color("cfa05b")
			var weave=Color("b38142")
			lathe(O,[Vector3(.152,-.012,.152),Vector3(.305,-.028,.305),Vector3(.296,-.014,.296),Vector3(.214,.062,.214),Vector3(.112,.132,.112),Vector3(.026,.176,.026)],[NAVY,weave,bamboo,weave,bamboo],26)
			# Indigo lacquered outer rim + crimson braided crown wrap
			ring(U*-.022,X*.300,Z*.300,.011,NAVY,26)
			lathe(O,[Vector3(.052,.158,.052),Vector3(.036,.182,.036)],[CARMINE],14)
			egg(U*.188,Vector3(.024,.024,.024),GOLD,10,5)
			# Delicate brass cord & glowing mini paper star-lantern hanging from the right brim
			var hook=Vector3(.276,-.022,-.042)
			var lan=hook-U*.092
			tube(hook,lan+U*.024,.005,GOLD,5)
			lathe(lan,[Vector3(.028,.024,.028),Vector3(.038,0,.038),Vector3(.028,-.024,.028)],[GOLD,LEMON],10)
			egg(lan,Vector3(.032,.024,.032),Color("fff7b2"),10,5)
			tube(lan-U*.024,lan-U*.068,.006,CORAL,5,.011)

func propeller():
	for i in 4:
		var t=i*PI/2.
		var v=Vector3(cos(t),0,sin(t))
		var p=v*.105
		egg(p,Vector3(.106,.012,.042),[CORAL,PORCELAIN,GOLD,MINT][i],10,5,Vector3(.42,-t,0))
		tube(p-v*.08,p+v*.033,.005,PORCELAIN,5)
	egg(O,Vector3(.034,.031,.034),CORAL,12,6)

# cut 1 leaves room for an expedition bag. Cut 2 folds loose fabric
# and wings close when a passenger or the glider occupies the back.
func gear(style:int,cut:int=0):
	if style==2:
		# A pleated silk bow in front of the collar.
		for s in [-1,1]:
			var end=Vector3(s*.126,.009,0)
			leaf(O,end+X*s*.063+U*.067,.043,.031,CORAL)
			leaf(O,end+X*s*.051-U*.079,.041,.031,CARMINE)
			egg(end,Vector3(.071,.089,.039),CORAL,10,6,Vector3(.0,s*.23,s*.112))
			leaf(O,end*.96-Z*.039,.012,.008,CARMINE)
		egg(-Z*.023,Vector3(.054,.056,.045),CARMINE)
		star(-Z*.073,.036,LEMON)
	elif style==4:
		for s in [-1,1]:
			var end=Vector3(.149*s,.076,.098)
			var start=Vector3(0,-.023,0)
			var mid=start.lerp(end,.5)-Z*.028
			quad(start-X*.026,start+X*.026,mid+X*.026,mid-X*.026,NAVY)
			quad(mid-X*.026,mid+X*.026,end+X*.026,end-X*.026,NAVY)
			tube(start-Z*.005,mid-Z*.005,.006,LEMON,5)
			tube(mid-Z*.005,end-Z*.005,.006,LEMON,5)
			var points=[end,Vector3(.211*s,.073,.19),Vector3(.176*s,.061,.296),Vector3(.127*s,.067,.373),Vector3(0,.058,.41)]
			for j in range(1,points.size()):
				var a=points[j-1]
				var b=points[j]
				var w=Vector3(0,.022,0)
				if j==1: quad(a+X*.026,a-X*.026,b+w,b-w,NAVY)
				else: quad(a-w,a+w,b+w,b-w,NAVY)
				tube(a,b,.009,GOLD,5)
		var p=Vector3(0,-.105,-.015)
		tube(p+Z*.012,p-Z*.018,.082,TEAL,16)
		ring(p-Z*.019,X*.082,U*.082,.009,GOLD)
		star(p-Z*.023,.124,GOLD)
		star(p-Z*.049,.057,PORCELAIN)
	elif style==6:
		# 小墨镜: 酷盖星形金框墨镜 (glossy obsidian shades + thick gold frames + cyan sheen slash)
		for s in [-1,1]:
			var p=Vector3(.092*s,-.002,-.058)
			var rot=Vector3(0,-.24*s,.08*s)
			# Solid dark glossy lens + thick gilded outer frame
			box(p,Vector3(.064,.044,.010),BLACK,rot,.34)
			box(p+Z*.003,Vector3(.073,.053,.008),GOLD,rot,.34)
			# Crisp diagonal reflection slash on lens
			var gl=p+Vector3(-.016*s,.010,-.012)
			tube(gl-Vector3(.020,.022,0),gl+Vector3(.020,.022,0),.005,Color("8cf0ff"),5)
			# Sleek gold ear temple arms
			var junc=Vector3(.156*s,.004,-.036)
			var temp=Vector3(.166*s,.002,.042)
			tube(junc,temp,.007,GOLD,6)
			tube(temp,Vector3(.156*s,-.024,.132),.007,GOLD,6)
			star(junc-Z*.008,.018,LEMON)
		tube(Vector3(-.034,.014,-.074),Vector3(.034,.014,-.074),.009,GOLD,7)
	elif style==7:
		# 小邮包: 晴海斜挎邮差皮包 (anchored at neck center; leather cross-body strap + side mailbag w/ red wax seal!)
		var leather=Color("9e542e")
		var tan=Color("c97b42")
		# Cross-body strap from left shoulder cleanly over plump belly & back to right hip bag
		var front_pts=[Vector3(-.215,.038,-.065),Vector3(-.165,-.062,-.275),Vector3(-.025,-.175,-.345),Vector3(.155,-.275,-.345),Vector3(.335,-.335,-.105)]
		var back_pts=[Vector3(-.215,.038,-.065),Vector3(-.215,.038,.115),Vector3(-.125,-.075,.285),Vector3(.065,-.195,.325),Vector3(.255,-.285,.215),Vector3(.335,-.335,-.105)]
		if cut==1:
			back_pts=[back_pts[0],back_pts[1],Vector3(-.130,-.044,.272),Vector3(.121,-.072,.270),Vector3(.298,-.158,.165),back_pts[-1]]
		elif cut==2:
			front_pts=[Vector3(.186,.014,-.134),Vector3(.292,-.153,-.135),front_pts[-1]]
			back_pts=[front_pts[0],Vector3(.273,-.123,.162),Vector3(.284,-.254,.134),front_pts[-1]]
		for chain in [front_pts,back_pts]:
			for i in range(1,chain.size()):
				tube(chain[i-1],chain[i],.020,leather,7)
		# Brass buckle on front chest strap
		if cut!=2:box(Vector3(-.095,-.115,-.342),Vector3(.030,.026,.014),GOLD,Vector3(.18,-.22,-.52))
		# Handcrafted saddle-leather postal satchel at right hip
		var bag=Vector3(.365,-.365,-.055)
		var brot=Vector3(.06,.24,.16)
		box(bag,Vector3(.068,.112,.128),leather,brot,.22)
		box(bag+Vector3(.026,.024,0),Vector3(.052,.072,.132),tan,brot,.20)
		# Cream airmail envelope peeking out + crimson wax seal + twin brass strap buckles
		box(bag+Vector3(.004,.095,-.012),Vector3(.018,.048,.092),PORCELAIN,brot,.12)
		egg(bag+Vector3(.078,.012,0),Vector3(.016,.024,.024),CORAL,9,5)
		for sz in [-.068,.068]:
			box(bag+Vector3(.068,-.042,sz),Vector3(.012,.054,.016),COCOA,brot)
			box(bag+Vector3(.076,-.052,sz),Vector3(.010,.016,.020),GOLD,brot)
	elif style==8:
		# 绒围巾: 暖冬红白条纹绒围巾 (anchored at neck center; plush striped wrap + twin front tasseled tails!)
		lathe(O,[Vector3(.306,-.058,.274),Vector3(.318,-.018,.288),Vector3(.298,.024,.270),Vector3(.256,.056,.234)],[CORAL,PORCELAIN,CORAL],26)
		lathe(O,[Vector3(.314,-.034,.284),Vector3(.316,-.014,.286)],[PORCELAIN],26)
		# Front knot + twin asymmetrical striped tails draped down 奶蛙's white belly
		egg(Vector3(-.096,-.042,-.268),Vector3(.062,.052,.054),CORAL,10,6)
		var tails=[
			[Vector3(-.108,-.062,-.278),Vector3(-.138,-.165,-.326),Vector3(-.156,-.275,-.346),Vector3(-.162,-.345,-.338)],
			[Vector3(-.062,-.068,-.274),Vector3(-.022,-.155,-.318),Vector3(.008,-.238,-.332)]
		]
		for t_idx in tails.size():
			var pts=tails[t_idx]
			if cut==2:pts=[pts[0],pts[0]+Vector3(-.017,-.035,-.017)]
			for i in range(1,pts.size()):
				var col=CORAL if (i+t_idx)%2==1 else PORCELAIN
				var w=Vector3(.048,0,0)
				quad(pts[i-1]-w,pts[i-1]+w,pts[i]+w,pts[i]-w,col)
				tube(pts[i-1],pts[i],.022,col,7)
			var tip=pts[-1]
			for f_i in range(-1,2):
				tube(tip+X*(f_i*.026),tip+X*(f_i*.032)-U*.058,.008,LEMON,5)
	elif style==9:
		# 云翅包: 小云燕双翼背饰 (anchored at neck center; sculpted layered porcelain & sky-teal swift wings on back!)
		# Shoulder harness straps + golden star clasp at front
		for s in [-1,1]:
			var pts=[Vector3(0,-.085,-.265),Vector3(.175*s,-.015,-.195),Vector3(.225*s,.025,.025),Vector3(.165*s,-.075,.215),Vector3(0,-.155,.268)]
			for i in range(1,pts.size()):
				tube(pts[i-1],pts[i],.014,TEAL,6)
		star(Vector3(0,-.085,-.278),.042,GOLD)
		# Back medallion hub
		var hub=Vector3(0,-.039,.260) if cut else Vector3(0,-.155,.274)
		egg(hub,Vector3(.068,.068,.028),GOLD,12,5)
		# Layered porcelain-white & sky-teal cloud-swift mini-wings
		for s in [-1,1]:
			var root=Vector3(.058*s,hub.y+.010,hub.z+.004)
			var feathers=[
				[Vector3(.38*s,.14,.14),.058,PORCELAIN],
				[Vector3(.42*s,.05,.16),.056,PORCELAIN],
				[Vector3(.37*s,-.04,.15),.050,Color("d9f6ff")],
				[Vector3(.29*s,-.12,.13),.044,SKY],
				[Vector3(.21*s,-.18,.11),.036,TEAL],
				[Vector3(.25*s,.07,.10),.044,SKY],
				[Vector3(.22*s,-.02,.09),.038,MINT]
			]
			for fe in feathers:
				var reach=fe[0]
				if cut==1:reach.y=reach.y*.58+.018
				if cut==2:reach=Vector3(reach.x*.67,reach.y*.44+.036,reach.z*.16)
				leaf(root,root+reach,fe[1]*(.72 if cut else 1.),.018,fe[2])
	elif style==10:
		# 花环领: 晴潮鸡蛋花贝壳花环 (anchored at neck center; lush tropical plumeria & leaf lei garland!)
		ring(U*-.022,X*.292,Z*.262,.015,MINT.darkened(.22),24)
		for i in 12:
			var t=i*TAU/12.
			var d=Vector3(sin(t),0,-cos(t))
			var p=Vector3(sin(t)*.298,-.024+.012*cos(t*2.),-cos(t)*.268)
			var side=Vector3(cos(t),0,sin(t))
			# Tiny green leaves flanking each blossom
			leaf(p,p+side*.062+d*.028+U*.022,.018,.007,MINT if i%2 else TEAL)
			var petal_c=PORCELAIN if i%3==0 else (Color("ff9285") if i%3==1 else Color("ffdf7a"))
			for k in 5:
				var a=k*TAU/5.
				var pd=(side*cos(a)+U*sin(a))*.036
				egg(p+d*.018+pd,Vector3(.022,.022,.013),petal_c,7,4)
			egg(p+d*.030,Vector3.ONE*.016,GOLD if i%3!=2 else CORAL,7,4)
	elif style==11:
		# 小披风: 云脊皇家邮差小披风 (anchored at neck center; regal royal-navy & crimson-lined cape w/ gold brooches!)
		# Front gilded clasp chain & twin winged postal brooches
		for s in [-1,1]:
			var bp=Vector3(.125*s,-.042,-.248)
			egg(bp,Vector3(.036,.036,.016),GOLD,10,5)
			egg(bp-Z*.014,Vector3(.018,.018,.010),CORAL,8,4)
		tube(Vector3(-.125,-.042,-.258),Vector3(0,-.074,-.276),.009,GOLD,6)
		tube(Vector3(0,-.074,-.276),Vector3(.125,-.042,-.258),.009,GOLD,6)
		if cut!=0:
			_folded_cape(cut==2)
			return
		# Draped 5-row multi-panel adventurer cape sweeping down 奶蛙's back w/ sleek gold hem & star crest
		var rows=[
			[0.015, 0.295, 0.255],
			[-0.135, 0.348, 0.330],
			[-0.295, 0.405, 0.390],
			[-0.425, 0.452, 0.432],
			[-0.475, 0.468, 0.448]
		]
		var segs=12
		var prev_out=[]
		var prev_in=[]
		for r_i in rows.size():
			var row=rows[r_i]
			var cur_out=[]
			var cur_in=[]
			for k in segs+1:
				var u=float(k)/segs
				var ang=lerpf(-PI*0.64, PI*0.64, u)
				var ripple=sin(u*PI*5.)*.018*float(r_i)
				var vx=sin(ang)*(row[1]+ripple)
				var vz=cos(ang)*(row[2]+ripple)
				var vy=row[0]-.025*cos(ang)
				cur_out.append(Vector3(vx,vy,vz))
				cur_in.append(Vector3(vx*.94,vy,vz*.94-.014))
			if r_i>0:
				for k in segs:
					var c_out=GOLD if r_i==4 else NAVY
					var c_in=GOLD if r_i==4 else CARMINE
					quad(prev_out[k],prev_out[k+1],cur_out[k+1],cur_out[k],c_out)
					quad(prev_in[k+1],prev_in[k],cur_in[k],cur_in[k+1],c_in)
			prev_out=cur_out
			prev_in=cur_in
		# Embroidered golden royal star emblem on center back of cape
		star(Vector3(0,-.22,.398),.078,GOLD)
		star(Vector3(0,-.22,.406),.036,PORCELAIN)
	else:
		var light=style==1
		var water=style==3
		var rim=BLACK if light else (MINT if water else GOLD)
		var strap=NAVY if light else (TEAL if water else COCOA)
		var radius=.059 if light else (.075 if water else .066)
		for s in [-1,1]:
			var axis=Vector3(.961,0,.273*s)
			var p=Vector3(.092*s,-.003,-.051)
			if light: p.z+=.005
			var d=Vector3(.273*s,0,-.961)
			if not light:
				ring(p-d*.007,axis*radius,U*.062,.017,strap,22)
			ring(p+d*.009,axis*radius,U*(.058 if light else .062),.0065 if light else .0095,rim,22)
			if not light:
				ring(p+d*.012,axis*(radius-.012),U*.051,.004,SKY if water else PORCELAIN,22)
			var junction=p+axis*radius*s
			var temple=Vector3(.166*s,0,.037)
			if light:
				tube(junction,temple,.006,BLACK,6)
				tube(temple,Vector3(.158*s,-.022,.129),.007,BLACK,6)
				egg(junction,Vector3.ONE*.013,GOLD,7,4)
			else:
				var chain=[junction,temple,Vector3(.151*s,-.006,.159),Vector3(.112*s,-.009,.238),Vector3(.053*s,-.011,.295),Vector3(0,-.011,.302)]
				for i in range(1,chain.size()):
					var a=chain[i-1]
					var b=chain[i]
					quad(a-U*.022,a+U*.022,b+U*.022,b-U*.022,strap)
					tube(a+U*.02,b+U*.02,.006,strap,5)
					tube(a-U*.02,b-U*.02,.006,strap,5)
				box(temple,Vector3(.013,.037,.033),rim)
				box(temple+X*s*.006,Vector3(.013,.016,.016),strap)
		var a=Vector3(.041,.008,-.074 if light else -.081)
		tube(a,Vector3(-a.x,a.y,a.z),.007 if light else .013,GOLD if light else rim,8)
		if water:
			var a1=Vector3(-.181,-.085,.038)
			var a2=Vector3(-.35,.092,.141)
			var a3=Vector3(-.345,.155,.217)
			var bend=Vector3(-.336,-.018,.078)
			tube(Vector3(-.166,0,.037),a1,.012,TEAL,8)
			tube(a1,bend,.019,CORAL,9)
			tube(bend,a2,.019,CORAL,9)
			tube(a2,a3,.019,CORAL,9)
			tube(a3-U*.026,a3+U*.031,.027,GOLD,9)
			egg(a1,Vector3(.023,.023,.023),TEAL)

# The cape parts over the bag. Gold stays on the hem and the small
# back crest stays above the opening, even with both hands occupied.
func _folded_cape(short:bool):
	var rows=[
		[.016,.047,.246,.285,.021],
		[-.057,.162,.274,.309,.038],
		[-.119,.279,.248,.348,.052],
		[-.258,.289,.307,.372,.067],
		[-.409,.308,.357,.394,.114],
		[-.435,.310,.364,.402,.122]]
	for side in [-1,1]:
		var previous=[]
		for i in rows.size():
			var row=rows[i]
			var panel=[]
			for k in 6:
				var f=k/5.
				var z=lerpf(row[2],row[4],f*f)+sin(f*PI*3.)*(.004+.002*i)
				var y=row[0]+.024*f
				if short:
					y=.018+(y-.018)*.36
					z-=.056*float(i)/5.
				var v=Vector3(side*lerpf(row[1],row[3],f),y,z)
				panel.append(v)
				if i==0 or k==0:continue
				var paint=GOLD if i==5 else NAVY
				quad(previous[k-1],previous[k],v,panel[k-1],paint)
				if k==5:tube(previous[k],v,.005,CARMINE,5)
			if i>0:tube(previous[0],panel[0],.006,GOLD,5)
			previous=panel
	egg(Vector3(0,-.012,.257),Vector3(.114,.062,.033),NAVY,12,5)
	star(Vector3(0,-.013,.291),.051,GOLD)
