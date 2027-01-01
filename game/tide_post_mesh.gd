extends "res://courier_mesh.gd"
## Original Windpost props. Metres in the courier's chest frame. +Z faces
## the person looking at the bag. Each accessory uses one shared mesh.
const O=Vector3.ZERO
const X=Vector3.RIGHT
const Y=Vector3.UP
const Z=Vector3.BACK
const INK=Color("183653")
const HARBOR=Color("14506a")
const PINE=Color("076265")
const FOAM=Color("fff7de")
const CREAM=Color("ffd992")
const AQUA=Color("4ce3cc")
const BLUE=Color("2b88ac")
const ORANGE=Color("fa6124")
const GOLD=Color("ffae28")
const RED=Color("eb4226")
const CORD=Color("ba8057")

# Join successive closed profiles. Share the vertices between the rows so
# the paint and normals run around each bend, even on the small carry model.
func _skin(rows:Array,paint:Array,cap_ends:=true):
	var n=rows[0].size()
	var last=rows.size()-1
	for j in rows.size():
		var row=rows[j]
		var tint=paint[j]
		var base=verts.size()
		for k in n:
			var along=rows[mini(last,j+1)][k]-rows[maxi(0,j-1)][k]
			var around=row[(k+1)%n]-row[(k+n-1)%n]
			vertex(row[k],along.cross(around).normalized(),tint if tint is Color else tint[k])
			if j>0:
				var a=base+k
				var b=base+(k+1)%n
				indices.append_array([a-n,b-n,b,a-n,b,a])
	if cap_ends:
		for j in [0,last]:
			var row=rows[j]
			var tint=paint[j]
			var center=Vector3.ZERO
			for p in row:center+=p
			center/=n
			for k in n:
				var a=row[k]
				var b=row[(k+1)%n]
				tri(center,b if j==0 else a,a if j==0 else b,tint if tint is Color else tint[k])

# A single tube from end to end, including the elbows. Transport the
# section across successive joints to avoid seams between short segments.
func _strand(path:Array,radii:Array,paint:Array,sides:=6):
	var rows=[]
	var lateral=Z
	for i in path.size():
		var tangent=(path[mini(path.size()-1,i+1)]-path[maxi(0,i-1)]).normalized()
		if absf(tangent.dot(lateral))>.96:lateral=Y if absf(tangent.y)<.96 else X
		var width=tangent.cross(lateral).normalized()
		lateral=width.cross(tangent)
		var row=PackedVector3Array()
		for k in sides:
			var phi=TAU*k/sides
			row.append(path[i]+(width*cos(phi)+lateral*sin(phi))*radii[i])
		rows.append(row)
	_skin(rows,paint)

func _cord(path:Array,r:float,tint:Color):
	var radii=[]
	var paint=[]
	for i in path.size():
		radii.append(r)
		paint.append(tint)
	_strand(path,radii,paint,5)

# A segmented, closed ring in the XY plane. The four light bands on the
# life buoy and the metal loops of the straps share this geometry.
func _ring(center:Vector3,r:float,w:float,color:Color,bands=false,steps=16,sides=5):
	for i in steps:
		var base=verts.size()
		var c=FOAM if bands and i%(steps/4)<2 else color
		for k in [i,i+1]:
			var a=TAU*k/steps
			var radial=X*cos(a)+Y*sin(a)
			for j in sides:
				var s=TAU*j/sides
				var n=radial*cos(s)+Z*sin(s)
				vertex(center+radial*r+n*w,n,c)
		for j in sides:
			var a=base+j
			var b=base+(j+1)%sides
			indices.append_array([a,b,b+sides,a,b+sides,a+sides])

func harness():
	# Fitted to the existing pear-shaped carrier rather than to the bag.
	# The two top loops stay in place through gliding and rescue poses.
	for side in [-1,1]:
		var p=[]
		for v in [Vector3(.154,.11,-.054),Vector3(.181,.228,-.098),
				Vector3(.192,.339,-.121),Vector3(.196,.404,-.165),
				Vector3(.198,.451,-.221),Vector3(.191,.451,-.322),
				Vector3(.204,.418,-.437),Vector3(.184,.336,-.492),
				Vector3(.183,.276,-.519),Vector3(.178,.223,-.535),
				Vector3(.214,.16,-.528),Vector3(.261,.09,-.516),
				Vector3(.321,.014,-.46),Vector3(.343,-.018,-.347),
				Vector3(.308,-.046,-.197),Vector3(.271,-.075,-.145),
				Vector3(.176,-.121,-.052)]:
			p.append(Vector3(side*v.x,v.y,v.z))
		_cord(p,.022,HARBOR)
		box(p[8]+Vector3(.008*side,0,-.013),Vector3(.032,.037,.01),GOLD,Vector3(0,-side*.43,-side*.18))
		box(p[8]+Vector3(.014*side,0,-.024),Vector3(.019,.014,.006),ORANGE)

func distant():
	box(O,Vector3(.246,.203,.101),ORANGE,O,.36)
	box(Vector3(0,.09,.103),Vector3(.101,.06,.012),FOAM)

# Sections are (width radius, height, depth radius, forward offset).
# A broad belly pinches into the leather welt, then opens into the flap.
func _canvas(profile:Array,paint:Array):
	var rows=[]
	for p in profile:
		var row=PackedVector3Array()
		for i in 16:
			var a=TAU*i/16.
			var x=signf(cos(a))*pow(absf(cos(a)),.48)
			var z=signf(sin(a))*pow(absf(sin(a)),.57)
			row.append(Vector3(p[0]*x,p[1],p[3]+p[2]*z))
		rows.append(row)
	_skin(rows,paint)

func _letter(p:Vector3):
	# Ink under the folds makes the white envelope legible on the move.
	box(p,Vector3(.102,.052,.008),CREAM)
	var q=p+Z*.009
	var right=X*.096
	var top=Y*.046
	var tip=q-Y*.019
	for side in [-1,1]:
		var edge=q+right*side
		tri(edge+top,edge-top,tip,Color("ffefd3"))
		tri(q-top,tip,edge-top,Color("edd3a3"))
		tube(edge+top,tip,.0058,INK,5)
	tri(q-right+top,q+right+top,tip,FOAM)
	var stamp=tip+Z*.005
	tube(stamp,stamp+Z*.009,.024,Color("b82f28"),10)
	tube(stamp+Z*.009,stamp+Z*.013,.019,RED,10)
	var star=stamp+Z*.014
	quad(star+Y*.013,star+X*.006,star-Y*.013,star-X*.006,CREAM)
	star+=Z*.0005
	quad(star+Y*.004,star+X*.012,star-Y*.004,star-X*.012,GOLD)

func pouch(worn:bool,rescue:bool):
	if not worn:
		_cord([Vector3(-.089,.18,-.045),Vector3(-.079,.231,-.056),
			Vector3(-.055,.249,-.058),Vector3(.055,.249,-.058),
			Vector3(.079,.231,-.056),Vector3(.089,.18,-.045)],.015,INK)
		tube(Vector3(-.046,.249,-.058),Vector3(.046,.249,-.058),.018,CORD,8)
	if rescue:
		for side in [-1,1]:
			_cord([Vector3(.147*side,.167,-.062),Vector3(.182*side,.245,-.12),
				Vector3(.211*side,.32,-.2)],.024,HARBOR)
	var russet=Color("983e29")
	var hide=Color("bf4929")
	_canvas([[.198,-.204,.079,.004],[.229,-.188,.095,.006],[.238,-.153,.102,.006],
		[.238,-.142,.102,.006],[.235,-.138,.1,.006],[.242,-.125,.104,.006],
		[.246,-.067,.105,.006],[.241,.019,.1,.006],[.234,.06,.096,.006],
		[.228,.169,.098,0],[.219,.201,.085,0],[.203,.201,.07,0]],
		[russet,hide,hide,Color("e9924d"),russet,Color("e04c1c"),ORANGE,
			Color("ee5119"),hide,ORANGE,Color("ff9b3b"),INK])
	_canvas([[.204,.042,.043,.073],[.231,.054,.047,.075],[.236,.063,.048,.075],
		[.238,.066,.048,.076],[.238,.074,.048,.076],[.238,.077,.048,.076],
		[.246,.15,.054,.075],[.241,.192,.05,.073],[.205,.21,.037,.065]],
		[INK,INK,INK,Color("d4894d"),CREAM,Color("e6651d"),
			Color("ff8428"),Color("ff9c3a"),Color("f46e25")])
	for side in [-1,1]:
		var p=Vector3(.226*side,-.012,.006)
		box(p,Vector3(.026,.108,.062),HARBOR,O,.33)
		box(p+Y*.032,Vector3(.029,.019,.065),FOAM)
		var loop_at=Vector3(.19*side,.041,.12)
		_ring(loop_at,.025,.0065,GOLD,false,10)
		box(loop_at+Y*.058-Z*.004,Vector3(.018,.036,.012),INK)
		tube(loop_at+Y*.075+Z*.007,loop_at+Y*.075+Z*.016,.011,GOLD,7)
		for i in 3:
			var q=Vector3((.119+.018*i)*side,.091,.127-.003*i)
			quad(q-X*.006,q+Y*.005-X*.006,q+Y*.005+X*.006,q+X*.006,CREAM)
	_letter(Vector3(0,.135,.136))

func _wing(side:int,flying:bool):
	var start=Vector3(.048*side,-.003,0)
	var reach=Vector3(.085*side,.075,-.019) if flying else Vector3(.036*side,-.062,.012)
	var crosswise=Vector3(-reach.y,reach.x,0).normalized()*side
	var base=start+reach*.36
	var slate=Color("5e89a5")
	for k in [-1,0,1]:
		var end=start+reach*(1.-.14*abs(k))+crosswise*.016*k
		var a=base+crosswise*.011*k
		_strand([a,a.lerp(end,.48),a.lerp(end,.84),end],[.013,.012,.009,.003],
			[slate,Color("32658a"),INK,Color("16324b")],5)
	_strand([start-Y*.004,base+Z*.004,start+reach*.61+Z*.007,start+reach*.76+Z*.009],
		[.017,.026,.021,.008],[slate,Color("a4c5d5"),Color("90bace"),slate],8)

func _mail_pin():
	# The little leather sling matches the bird's inventory illustration.
	var leather=Color("893e25")
	_cord([Vector3(-.055,.002,.027),Vector3(-.042,-.008,.053),
		Vector3(-.024,-.018,.065),Vector3(.006,-.03,.072)],.0055,leather)
	var p=Vector3(.02,-.041,.072)
	var out=Basis(Z,-.15)
	box(p,Vector3(.031,.022,.006),leather,-Z*.15)
	box(p+Z*.003,Vector3(.029,.019,.006),ORANGE,-Z*.15)
	var q=p+Z*.010
	tri(q+out*Vector3(-.026,.015,0),q+out*Vector3(.026,.015,0),q-Y*.005,FOAM)
	tube(q-Y*.005,q-Y*.005+Z*.004,.005,GOLD,6)

func gull(flying:bool):
	# Keep the cap, bright beak and dark wing tips readable on the pack.
	egg(-Y*.023,Vector3(.068,.073,.058),Color("d7b98d"),10,6,O,1.)
	egg(Vector3(0,-.039,.022),Vector3(.06,.053,.049),Color("fae3ba"),10,5,O,1.)
	var first=verts.size()
	egg(Y*.038,Vector3(.069,.061,.064),Color("fff9e9"),12,7,O,1.)
	for i in range(first,verts.size()):
		var h=verts[i].y
		colors[i]=Color("edceaa").lerp(Color("fff8e9"),smoothstep(-.021,.034,h)).lerp(
			Color("a9b5be"),smoothstep(.055,.089,h))
	for side in [-1,1]:
		var eye=Vector3(side*.033,.046,.055)
		egg(eye,Vector3(.012,.016,.01),INK,8,4,O,1.)
		egg(eye+Vector3(-.002,.005,.008),Vector3.ONE*.004,Color.WHITE,6,3,O,1.)
		egg(Vector3(.044*side,.024,.046),Vector3(.012,.005,.003),Color("f28969"),8,3,Y*.7*side,1.)
		egg(Vector3(side*.033,-.087,.032),Vector3(.029,.014,.036),ORANGE,8,4,Y*.18*side,1.)
		_wing(side,flying)
	_mail_pin()
	egg(Vector3(0,.014,.07),Vector3(.022,.007,.02),ORANGE,8,3,O,1.)
	egg(Vector3(0,.018,.07),Vector3(.023,.002,.022),Color("91352a"),8,3,O,1.)
	egg(Vector3(0,.026,.068),Vector3(.026,.011,.025),Color("ff9825"),9,4,O,1.)
	# Wide visor, raised hatband and a compass pin with two gilt wings.
	egg(Vector3(0,.082,.04),Vector3(.064,.008,.046),INK,10,4,O,1.)
	lathe(Y*.076,[Vector3(.055,0,.051),Vector3(.063,.012,.058),Vector3(.065,.017,.06),
		Vector3(.067,.03,.063),Vector3(.074,.035,.066),Vector3(.073,.04,.065),Vector3(.045,.049,.04)],
		[INK,GOLD,Color("207c99"),HARBOR,Color("42abb5"),BLUE],12,Basis(Z,-.083))
	var badge=Vector3(0,.102,.064)
	for s in [-1,1]:
		tri(badge+X*.006*s-Y*.005,badge+X*.027*s+Y*.007-Z*.004,badge+X*.006*s+Y*.004,GOLD)
	tube(badge-Z*.005,badge+Z*.003,.013,INK,9)
	tube(badge+Z*.003,badge+Z*.005,.010,GOLD,9)
	var pin=badge+Z*.006
	quad(pin+Y*.008,pin+X*.004,pin-Y*.008,pin-X*.004,FOAM)

func shell():
	# The lip grows out of a spoon-shaped hollow. Compress the forward
	# wall inside it, so the throat can recede without clipping the body.
	var axis=Basis(Z,-.48)
	var rows=[]
	var paint=[]
	# Radius, height, rise of the winding seam, depth of the flutes.
	# Work in millimetres to keep the stepped profile easy to tune.
	for p in [[16,-87,0,0,"196766"],[20,-81,0,0,"70d2b4"],[20,-63,1,1,"118477"],
		[41,-43,3,2,"27a393"],[61,-17,6,3,"25b9ac"],[67,4,9,3,"14aeaa"],
		[69,13,10,6,"72e0c4"],[65,19,10,2,"ffefc8"],[61,22,10,1,"fff4d3"],
		[50,29,9,1,"138077"],[45,31,8,0,"0f615f"],[48,38,7,2,"20b5a7"],
		[47,44,7,2,"7de6d3"],[42,48,6,0,"fff4d1"],[31,55,6,0,"137770"],
		[29,61,4,1,"21b5ab"],[27,65,4,1,"9ee6d8"],[22,69,4,0,"ffeecc"],
		[16,74,3,0,"0a7976"],[16,79,2,0,"22b3a0"],[5,95,0,0,"125267"]]:
		var row=PackedVector3Array()
		var tints=PackedColorArray()
		for k in 32:
			var a=TAU*k/32.+p[1]*.0035
			var ridge=1. if k%2 else -.42
			var radius=p[0]+ridge*p[3]
			var x=cos(a)*radius
			var y=p[1]+p[2]*cos(a+.3)+ridge*.3*p[3]
			var z=sin(a)*radius*.81
			if z>0:
				var v=(y+19.)/56.
				var u=(x-23.-12.*v)/(44.+7.*v)
				z*=.39+.61*smoothstep(.43,1.2,u*u+v*v)
			var shade=Color(p[4])
			tints.append(shade.darkened(.09 if k%2==0 and p[3]>0 else 0.))
			row.append(axis*Vector3(x,y,z)*.001)
		rows.append(row)
		paint.append(tints)
	_skin(rows,paint)
	rows.clear()
	paint.clear()
	# Roll the edge into a warm, scalloped ivory lip with a shaded return.
	# The opening narrows towards the foot and curls towards the left.
	for p in [[.56,3,"0b726e"],[.9,36,"31b9ab"],[1.,53,"ffbf77"],
			[.97,64,"ffedbf"],[.89,71,"fff3d7"],[.79,72,"ffd09a"],
			[.70,66,"ec8759"],[.62,59,"207778"],[.5,49,"105462"],[.34,36,"16364a"]]:
		var row=PackedVector3Array()
		for k in 32:
			var a=-TAU*k/32.
			var v=sin(a)*p[0]
			var x=23.+12.*v+cos(a)*(44.+7.*v)*p[0]-7.*(1.-p[0])
			var z=p[1]+(cos(5.*a)*1.6+v*3.-cos(a)*6.)*p[0]
			row.append(axis*Vector3(x,-19.+56.*v,z)*.001)
		rows.append(row)
		paint.append(Color(p[2]))
	_skin(rows,paint)

func life_ring():
	_ring(O,.067,.022,RED,true,32,10)
	_ring(-Z*.002,.094,.005,CREAM,false,16,4)
	for i in 4:
		var t=TAU*(i+.18)/4
		var d=X*cos(t)+Y*sin(t)
		tube(d*.047+Z*.011,d*.098+Z*.011,.005,INK,5)
	_cord([Vector3(.059,-.074,0),Vector3(.083,-.059,.015),Vector3(.095,-.083,.018),
		Vector3(.077,-.095,.024),Vector3(.053,-.067,.029),Vector3(.045,-.099,.03)],.0055,CORD)

func spare_rope():
	for i in 3:
		_ring(Z*i*.005,.073-.018*i,.01,CREAM if i%2==0 else CORD,false,24,7)
	box(Vector3(.051,0,.01),Vector3(.032,.014,.019),HARBOR)
	_cord([Vector3(.051,-.012,.021),Vector3(.031,-.056,.023),Vector3(.043,-.081,.025)],.008,CREAM)

func meal():
	box(Vector3(0,-.029,0),Vector3(.076,.044,.05),Color("532942"),O,.35)
	box(Vector3(0,-.014,0),Vector3(.079,.037,.052),Color("a62151"),O,.32)
	box(Y*.016,Vector3(.085,.018,.057),Color("ffb54d"))
	for side in [-1,1]:
		var rot=Vector3(0,0,.54*side)
		box(Vector3(side*.029,-.019,.053),Vector3(.017,.05,.008),FOAM)
		egg(Vector3(.028*side,.047,0),Vector3(.037,.018,.02),Color("ce2962"),8,4,rot,1.)
	tube(Vector3(0,.038,.009),Vector3(0,.038,.032),.018,Color("fa5487"),8)
	box(Vector3(0,-.029,.058),Vector3(.079,.009,.006),Color("ee4774"))

func steam():
	for side in [-1,1]:
		var p=X*.031*side+Y*(.062 if side>0 else .083)+Z*.033
		_cord([p,p+Vector3(-.012,.019,0),p+Vector3(.006,.046,.003),p+Vector3(0,.071,.002)],.007,FOAM)

func palm():
	# Keep the warm-to-dark gradient and three pads of the courier's grip.
	# The shallow cup supports the toy while the forearm exits the frame.
	var rows=[]
	var paint=[]
	for p in [[.223,-.747,.12,.114,"efd047"],[.174,-.568,.113,.107,"e5ae2c"],
			[.115,-.405,.086,.08,"edc43a"],[.071,-.277,.059,.056,"d99a31"],
			[.037,-.201,.047,.045,"b67f2e"],[.024,-.169,.047,.043,"936737"],
			[.017,-.147,.058,.047,"746143"],[.009,-.124,.069,.055,"554835"],
			[.003,-.106,.064,.054,"403327"],[0.,-.093,.044,.04,"392d21"]]:
		var row=PackedVector3Array()
		for k in 12:
			var angle=TAU*k/12.
			row.append(Vector3(p[0]+cos(angle)*p[2],p[1],.006+sin(angle)*p[3]))
		rows.append(row)
		paint.append(Color(p[4]))
	_skin(rows,paint)
	var shades=[Color("67513a"),Color("534336"),Color("443528"),Color("392d21")]
	_strand([Vector3(.044,-.128,.029),Vector3(.058,-.1,.04),
			Vector3(.047,-.072,.048),Vector3(.039,-.065,.046)],[.024,.021,.016,.008],shades,8)
	for side in [-1,0,1]:
		var q=Vector3(-.038,-.125-.006*abs(side),.031*side+.009)
		_strand([q,q+Vector3(-.021,.023,0),q+Vector3(-.026,.051,0),
			q+Vector3(-.018,.059,0)],[.017,.019,.015,.006],shades,7)

func sounding():
	for side in [-1,1]:
		for i in 2:
			var start=Vector3(.112*side,.012,.042)
			var r=.055+.048*i
			var path=[]
			for j in 7:
				var t=lerpf(-.98,.98,j/6.)
				path.append(start+Vector3(cos(t)*side,sin(t),0)*r)
			var tint=AQUA if i==0 else FOAM
			_strand(path,[.003,.006,.007,.008,.007,.006,.003],
				[tint,tint,tint,tint,tint,tint,tint],5)
