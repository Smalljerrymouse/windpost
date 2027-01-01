extends Node3D
## 64 individual supply models. Centres hover around the local origin.
## Each model is a single draw; repeated items reuse one ArrayMesh.
const Art=preload("res://turnings.gd")
const Finish=preload("res://provision_art.gd")
const CREAM=Color("ffedbd")
const PAPER=Color("fffae4")
const BRASS=Color("ad5b24")
const GOLD=Color("ffc034")
const RED=Color("ea303d")
const PINK=Color("ff5b63")
const TEAL=Color("1b5166")
const DEEP=Color("29394b")
const SKY=Color("46e6eb")
const LIME=Color("a0ec35")
const GREEN=Color("37b451")
const MINT=Color("3edbb1")
const LEATHER=Color("8a4031")
const SILVER=Color("bfd1d5")
const BROWN=Color("563334")
const ORANGE=Color("ff8133")

static var library={}
var model:MeshInstance3D
var distant:Sprite3D
var _vehicle:int=0
static var atlas:Texture2D
const NEAR_METRES=15.
# Keep the visibility origins identical even for asymmetric items.
const MODEL_BOUNDS=AABB(Vector3(-.60,-.60,-.60),Vector3(1.2,1.2,1.2))

# Called by the live flight renderer. A bubble sail and a balloon share
# the lift timer, but keep distinct silhouettes until the glide begins.
func ride(bubble:bool):
	var kind=64 if bubble else 16
	if _vehicle==kind and is_instance_valid(model): return
	build(kind)
	_vehicle=kind
	model.rotation.z=0.
	model.visibility_range_end=0.
	if distant: distant.visible=false

func build(kind:int):
	_vehicle=0
	if kind<1 or kind>64:
		if model: model.visible=false
		if distant: distant.visible=false
		return
	if not library.has(kind):
		var m=Art.new()
		match kind:
			1: _berry(m)
			2: _piton(m)
			3: _herbs(m)
			4: _stamp(m)
			5: _featherfruit(m)
			6: _tea(m)
			7: _honey(m)
			8: _mushroom(m)
			9: _bell(m)
			10: _kite(m)
			11: _goggles(m)
			12: _flare(m)
			13: _speckle(m)
			14: _skewer(m)
			15: _aid(m)
			16: _balloon(m)
			17: _coconut(m)
			18: _salt(m)
			19: _coral(m)
			20: _chalk(m)
			21: _amber(m)
			22: _windleaf(m)
			23: _whistle(m)
			24: _telescope(m)
			25: _elixir(m)
			26: _mintroot(m)
			27: _heatstone(m)
			28: _snowball(m)
			29: _lanternfruit(m)
			30: _cloudcandy(m)
			31: _rice(m)
			32: _sunrise(m)
			_: m.draw_item(kind)
		library[kind]=Finish.new().make(m,kind)
	if not is_instance_valid(model):
		model=MeshInstance3D.new()
		model.custom_aabb=MODEL_BOUNDS
		model.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(model)
	model.visible=true
	model.mesh=library[kind]
	model.rotation.z=[0,0.16,-0.42,0.12,-0.22,0,-0.1,0.28,-0.17,0.12,-0.24,0.15,-0.37,0.17,-0.74,0.14,0.0,
		-.04,.066,-.314,.176,.038,-.331,.237,.82,-.17,-.191,.033,.183,-.093,.24,-.069,.041,
		.089,-.184,.184,-.175,.16,-.248,.184,-.219,.114,-.194,.17,.251,.184,-.136,.088,-.192,
		.134,-.046,.139,.141,-.035,.109,-.137,.154,-.111,.152,-.112,-.31,.293,.32,-.136,.069][kind]

	_distance_art(kind)

func _distance_art(kind:int):
	# The rendered thumbnail comes from this item's own mesh. Keep the
	# rideable balloon three-dimensional at every range, including take-off.
	if not atlas and ResourceLoader.exists("res://loot.png"):
		atlas=load("res://loot.png")
	if kind==16 or not atlas or atlas.get_width()!=512 or atlas.get_height()<128*(1+(kind-1)/4):
		if distant: distant.visible=false
		model.visibility_range_end=0.
		return
	if not distant:
		distant=Sprite3D.new()
		distant.name="DistantSupply"
		distant.custom_aabb=MODEL_BOUNDS
		distant.texture=atlas
		distant.region_enabled=true
		distant.billboard=BaseMaterial3D.BILLBOARD_ENABLED
		distant.alpha_cut=SpriteBase3D.ALPHA_CUT_DISCARD
		distant.alpha_scissor_threshold=.318
		distant.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		distant.visibility_range_begin=NEAR_METRES
		add_child(distant)
	var slot=kind-1
	distant.region_rect=Rect2((slot%4)*128,(slot/4)*128,128,128)
	distant.pixel_size=.00625
	distant.visible=true
	model.visibility_range_end=NEAR_METRES

func _loop(m,p:Vector3,r:Vector2,radius:float,color:Color,n:=12,lo:=0.0,hi:=TAU):
	for i in n:
		var a=lerpf(lo,hi,float(i)/n)
		var b=lerpf(lo,hi,float(i+1)/n)
		m.tube(p+Vector3(cos(a)*r.x,sin(a)*r.y,0),p+Vector3(cos(b)*r.x,sin(b)*r.y,0),radius,color,6)

func _berry(m):
	for tier in 3:
		var count=[3,6,6][tier]
		for i in count:
			var ang=TAU*i/count+tier*0.53
			var col=[Color("bd223f"),RED,PINK][tier]
			var p=Vector3(cos(ang),0,sin(ang))*[0.076,0.137,0.123][tier]+Vector3(0,-0.166+0.132*tier,0)
			m.egg(p,Vector3.ONE*0.104,col,8,5,Vector3.ZERO,1.0)
			m.egg(p+Vector3(0.075*cos(ang),0.057,0.075*sin(ang)),Vector3.ONE*0.019,Color("ffb883"),6,3)
	for i in 5:
		var a=TAU*i/5
		m.leaf(Vector3(0,0.224,0),Vector3(0.257*cos(a),0.108,0.257*sin(a)),0.07,0.045,GREEN if i%2 else LIME)
	m.tube(Vector3(0,0.128,0),Vector3(0.066,0.291,0),0.031,Color("5d8c26"),7,0.023)

func _piton(m):
	m.tube(Vector3(0.109,-0.361,0),Vector3(0.109,0.17,0),0.008,SILVER,6,0.073)
	m.tube(Vector3(0.109,-0.053,0),Vector3(0.109,0.16,0),0.059,TEAL,8,0.077)
	m.tube(Vector3(0.109,0.114,0),Vector3(0.109,0.206,0),0.093,GOLD)
	_loop(m,Vector3(0.108,0.228,0),Vector2(0.086,0.092),0.029,TEAL)
	for i in 3: _loop(m,Vector3(-0.05,0.011,(i-1)*0.061),Vector2(0.156,0.203),0.039,ORANGE if i!=1 else CREAM)
	m.box(Vector3(-0.205,0.018,0),Vector3(0.061,0.066,0.115),TEAL)
	m.box(Vector3(-0.205,0.007,0),Vector3(0.064,0.018,0.118),GOLD)
	m.tube(Vector3(-0.169,-0.097,0.078),Vector3(-0.105,-0.256,0.134),0.033,ORANGE,7)

func _herbs(m):
	for s in [-1,1]:
		m.tube(Vector3(-s*0.064,-0.293,0),Vector3(s*0.14,0.19,0),0.023,GREEN,6)
		m.leaf(Vector3(s*0.027,-0.085,0),Vector3(s*0.305,0.227,0.047),0.116,0.057,GREEN)
		m.leaf(Vector3(s*0.043,-0.105,-0.019),Vector3(s*0.258,0.06,-0.182),0.092,0.055,MINT)
	m.leaf(Vector3(0,-0.035,0),Vector3(0.03,0.35,0),0.101,0.071,LIME)
	m.tube(Vector3(0,-0.171,0),Vector3(0,-0.103,0),0.083,RED)
	m.tube(Vector3(0,-0.144,0),Vector3(0,-0.126,0),0.087,GOLD)
	for i in 5:
		var a=TAU*i/5
		m.egg(Vector3(0.051*cos(a),-0.069+0.051*sin(a),-0.131),Vector3.ONE*0.039,PAPER,7,4)
	m.egg(Vector3(0,-0.069,-0.167),Vector3.ONE*0.036,GOLD,7,4)

func _stamp(m):
	m.box(Vector3.ZERO,Vector3(0.252,0.314,0.048),GOLD)
	for s in [-1,1]:
		for i in 6: m.box(Vector3(s*0.253,(i-2.5)*0.104,0),Vector3(0.035,0.034,0.039),GOLD)
		for i in 5: m.box(Vector3((i-2)*0.096,s*0.317,0),Vector3(0.032,0.03,0.039),GOLD)
		m.box(Vector3(0,0,s*0.045),Vector3(0.228,0.29,0.015),CREAM)
		m.box(Vector3(0,0.022,s*0.059),Vector3(0.2,0.231,0.012),Color("199ea9"))
		m.tube(Vector3(0.073,0.119,0.07*s),Vector3(0.073,0.119,0.085*s),0.087,GOLD,12)
		m.tri(Vector3(-0.193,-0.19,0.084*s),Vector3(-0.047,0.142,0.084*s),Vector3(0.162,-0.19,0.084*s),PAPER)
		m.tri(Vector3(-0.168,-0.191,0.091*s),Vector3(-0.047,0.026,0.091*s),Vector3(0.148,-0.191,0.091*s),TEAL)
		m.tri(Vector3(-0.018,-0.19,0.097*s),Vector3(0.118,0.029,0.097*s),Vector3(0.193,-0.19,0.097*s),MINT)
		for i in 3: m.box(Vector3((i-1)*0.089,-0.237,0.059*s),Vector3(0.033,0.009,0.004),ORANGE)

func _featherfruit(m):
	m.egg(Vector3(0,-0.065,0),Vector3(0.183,0.207,0.175),ORANGE,12,8)
	m.egg(Vector3(-0.034,0.013,-0.105),Vector3(0.105,0.124,0.061),GOLD,10,6)
	m.tube(Vector3(0,0.082,0),Vector3(0.048,0.284,0),0.031,LEATHER,7)
	m.leaf(Vector3(0,0.15,0),Vector3(-0.137,0.273,0),0.067,0.036,LIME)
	for s in [-1,1]:
		for i in 3:
			var base=Vector3(s*(0.107-0.012*i),0.04-0.073*i,-0.022)
			m.leaf(base,Vector3(s*(0.388-0.039*i),0.226-0.152*i,0.023),0.067,0.043,[PAPER,CREAM,PAPER][i])
		m.tube(Vector3(0.117*s,-0.038,-0.057),Vector3(0.131*s,-0.038,0.061),0.056,GOLD)

func _tea(m):
	m.lathe(Vector3.ZERO,[Vector3(0.157,-0.247,0.157),Vector3(0.19,-0.2,0.19),Vector3(0.212,0.073,0.212),Vector3(0.219,0.119,0.219)],[TEAL,Color("2fa197"),CREAM],12)
	m.tube(Vector3(0,0.117,0),Vector3(0,0.122,0),0.186,Color("af5024"),12)
	_loop(m,Vector3(0.194,-0.022,0),Vector2(0.12,0.103),0.036,TEAL,9,-1.59,1.59)
	for s in [-1,1]:
		var a=Vector3(0.063*s,0.128,0.043*s)
		for i in 5:
			var b=Vector3(0.058*s+0.036*sin(i*1.6),0.164+0.041*i,0.041*s)
			m.tube(a,b,0.018-i*0.002,CREAM,6)
			a=b
		m.tube(Vector3(0,-0.059,0.18*s),Vector3(0,-0.059,0.205*s),0.091,GOLD,10)
		m.leaf(Vector3(-0.038,-0.113,0.206*s),Vector3(0.04,0.007,0.206*s),0.034,0.017,GREEN)

func _honey(m):
	var facing=Basis(Vector3.RIGHT,PI*0.5)
	m.lathe(Vector3.ZERO,[Vector3(0.239,-0.12,0.239),Vector3(0.295,-0.083,0.295),Vector3(0.293,-0.032,0.293),Vector3(0.273,-0.029,0.273),Vector3(0.273,0.029,0.273),Vector3(0.293,0.032,0.293),Vector3(0.295,0.083,0.295),Vector3(0.239,0.12,0.239)],[GOLD,BRASS,CREAM,CREAM,CREAM,BRASS,GOLD],8,facing)
	for s in [-1,1]:
		for i in 7:
			var a=TAU*i/6.0
			var q=Vector3(0,0,0.12*s)
			if i!=6: q+=Vector3(cos(a),sin(a),0)*0.136
			m.tube(q,q+Vector3(0,0,0.024*s),0.069,ORANGE if i==6 else Color("d47721"),6)
		m.egg(Vector3(0.078,-0.21,0.131*s),Vector3(0.05,0.121,0.041),GOLD,7,5)

func _mushroom(m):
	m.lathe(Vector3.ZERO,[Vector3(0.093,-0.262,0.093),Vector3(0.129,-0.231,0.129),Vector3(0.099,-0.107,0.099),Vector3(0.11,0.024,0.11)],[CREAM,PAPER,CREAM],10)
	m.lathe(Vector3.ZERO,[Vector3(0.083,-0.041,0.083),Vector3(0.277,-0.016,0.277),Vector3(0.292,0.047,0.292),Vector3(0.224,0.188,0.224),Vector3(0.11,0.261,0.11),Vector3(0.037,0.278,0.037)],[CREAM,Color("bf2039"),RED,PINK,PINK],12)
	for i in 6:
		var a=TAU*i/6
		m.egg(Vector3(0.242*cos(a),0.12,0.242*sin(a)),Vector3.ONE*0.068,PAPER,8,5)
	m.egg(Vector3(0,0.253,0),Vector3(0.086,0.047,0.086),PAPER,8,5)
	for s in [-1,1]:
		m.egg(Vector3(0.048*s,-0.144,-0.102),Vector3(0.019,0.032,0.015),DEEP,7,4)

func _bell(m):
	_loop(m,Vector3(0,0.223,0),Vector2(0.073,0.077),0.025,BRASS,10)
	m.lathe(Vector3.ZERO,[Vector3(0.253,-0.154,0.253),Vector3(0.247,-0.094,0.247),Vector3(0.193,-0.044,0.193),Vector3(0.162,0.103,0.162),Vector3(0.115,0.186,0.115),Vector3(0.051,0.219,0.051)],[BRASS,GOLD,Color("ffc23f"),GOLD,Color("ffe571")],12)
	m.tube(Vector3(0,0.051,0),Vector3(0,0.093,0),0.179,TEAL,12)
	m.egg(Vector3(0,-0.166,0),Vector3.ONE*0.078,BRASS,8,5)
	m.tube(Vector3(0,-0.211,0),Vector3(0,-0.319,0),0.032,MINT,8,0.067)
	for s in [-1,1]:
		m.leaf(Vector3(0,0.19,0),Vector3(s*0.182,0.229,0.014),0.062,0.041,SKY)
		m.egg(Vector3(0,-0.005,0.18*s),Vector3.ONE*0.047,SKY,8,4)

func _kite(m):
	var top=Vector3(0,0.319,0)
	var bottom=Vector3(0,-0.167,0.005)
	m.tube(top,bottom,0.021,DEEP,6)
	for s in [-1,1]:
		var tip=Vector3(s*0.32,0.108,0)
		var mid=Vector3(0,0.108,0.041*s)
		m.tri(tip,top,mid,RED if s==-1 else GOLD)
		m.tri(tip,mid,bottom,CREAM if s==-1 else SKY)
		m.tube(tip,mid,0.014,DEEP,6)
		m.tube(tip,bottom,0.012,TEAL,6)
		m.tube(tip,top,0.012,TEAL,6)
		m.leaf(Vector3(0.02,-0.243,0.009),Vector3(0.126*s,-0.216,0.012),0.038,0.027,RED)
	m.tube(bottom,Vector3(0.037,-0.261,0.011),0.015,BRASS,6)
	m.tube(Vector3(0.037,-0.261,0.011),Vector3(-0.067,-0.352,0),0.015,RED,6)
	m.egg(Vector3(0,0.108,0),Vector3.ONE*0.061,GOLD,8,5)

func _goggles(m):
	m.box(Vector3(0,0,0.092),Vector3(0.314,0.058,0.032),TEAL)
	m.box(Vector3.ZERO,Vector3(0.107,0.048,0.061),GOLD)
	for s in [-1,1]:
		var ctr=Vector3(s*0.159,0,0)
		m.tube(ctr+Vector3(0,0,-0.082),ctr+Vector3(0,0,0.091),0.167,DEEP,12)
		for side in [-1,1]:
			var off=Vector3(0,0,side)
			m.tube(ctr+off*0.073,ctr+off*0.102,0.154,GOLD,12,0.141)
			m.tube(ctr+off*0.102,ctr+off*0.121,0.122,Color("139fcb"),12)
			m.egg(ctr+off*0.125+Vector3(0.013,0.038,0),Vector3(0.081,0.022,0.009),SKY,8,5,Vector3(0,0,0.58))
			m.egg(ctr+off*0.125+Vector3(0.047,-0.025,0),Vector3(0.031,0.012,0.009),PAPER,7,4,Vector3(0,0,0.58))
		m.box(Vector3(0.327*s,0,0),Vector3(0.034,0.068,0.054),ORANGE)

func _flare(m):
	m.lathe(Vector3.ZERO,[Vector3(0.085,-0.312,0.085),Vector3(0.086,-0.236,0.086),Vector3(0.068,-0.234,0.068),Vector3(0.068,0.017,0.068),Vector3(0.102,0.034,0.102),Vector3(0.103,0.116,0.103),Vector3(0.088,0.131,0.088)],[DEEP,GOLD,RED,SILVER,TEAL,SILVER],9)
	for i in 3: m.tube(Vector3(0,-0.186+0.058*i,0),Vector3(0,-0.157+0.058*i,0),0.072,CREAM,9)
	for i in 4:
		var a=TAU*i/4
		m.leaf(Vector3(0,0.097,0),Vector3(0.135*cos(a),0.279,0.135*sin(a)),0.076,0.067,ORANGE)
	m.leaf(Vector3(0,0.123,0),Vector3(-0.049,0.391,0),0.108,0.095,GOLD)
	m.leaf(Vector3(0,0.128,-0.055),Vector3(-0.046,0.323,-0.068),0.06,0.058,PAPER)

func _speckle(m):
	m.egg(Vector3(0,-0.045,0),Vector3(0.226,0.234,0.222),Color("1ebfa6"),12,8)
	for i in 12:
		var a=TAU*i/12
		var p=Vector3(0.182*cos(a),0.044 if i%2==0 else -0.135,0.182*sin(a))
		m.egg(p,Vector3.ONE*0.064,Color("254bd2") if i%3>0 else Color("1a71d4"),8,5)
	m.tube(Vector3(0,0.11,0),Vector3(0.063,0.298,0),0.024,TEAL,7)
	for s in [-1,1]:
		m.leaf(Vector3(0,0.154,0),Vector3(0.181*s,0.274,0.035*s),0.081,0.045,MINT if s>0 else GREEN)

func _skewer(m):
	m.tube(Vector3(0,-0.441,0),Vector3(0,0.331,0),0.023,BRASS,7,0.016)
	m.tube(Vector3(0,0.331,0),Vector3(0,0.397,0),0.019,CREAM,7,0.002)
	for i in 3:
		var q=Vector3(0,i*0.181-0.145,0)
		m.box(q,Vector3(0.123,0.081,0.109),[LEATHER,ORANGE,Color("c45428")][i],Vector3(0,i*1.2,0),0.36)
		for s in [-1,1]:
			var p=q+Vector3(0.041*s,0,0.102)
			m.tube(p-Vector3(0.018,0.044,0),p+Vector3(0.018,0.044,0),0.009,BROWN,5)
		if i!=2: m.tube(q+Vector3(0,0.066,0),q+Vector3(0,0.114,0),0.126,GREEN if i==0 else GOLD,9)

func _aid(m):
	m.box(Vector3(0,-0.035,0),Vector3(0.286,0.203,0.121),RED,Vector3.ZERO,0.25)
	m.box(Vector3(0,0.246,0),Vector3(0.121,0.025,0.033),DEEP)
	for s in [-1,1]:
		m.box(Vector3(0.092*s,0.181,0),Vector3(0.028,0.068,0.031),DEEP)
		m.box(Vector3(0.197*s,0.158,0),Vector3(0.029,0.035,0.081),SILVER)
		m.box(Vector3(0,-0.032,0.122*s),Vector3(0.126,0.04,0.012),PAPER)
		m.box(Vector3(0,-0.032,0.123*s),Vector3(0.041,0.123,0.012),PAPER)

func _balloon(m):
	var rings=[Vector3(0.071,-0.136,0.071),Vector3(0.138,-0.069,0.138),Vector3(0.223,0.078,0.223),Vector3(0.228,0.163,0.228),Vector3(0.183,0.257,0.183),Vector3(0.103,0.313,0.103),Vector3(0.021,0.332,0.021)]
	for i in 12:
		var a=TAU*i/12
		var b=TAU*(i+1)/12
		var col=[PINK,CREAM,RED,GOLD][i%4]
		for j in range(1,rings.size()):
			var r1:Vector3=rings[j-1]
			var r2:Vector3=rings[j]
			m.quad(Vector3(cos(a),1,sin(a))*r1,Vector3(cos(b),1,sin(b))*r1,Vector3(cos(b),1,sin(b))*r2,Vector3(cos(a),1,sin(a))*r2,col)
	m.tube(Vector3(0,0.321,0),Vector3(0,0.334,0),0.047,GOLD,10)
	m.tube(Vector3(0,-0.137,0),Vector3(0,-0.105,0),0.093,TEAL,10)
	m.box(Vector3(0,-0.277,0),Vector3(0.08,0.064,0.079),BRASS)
	m.box(Vector3(0,-0.221,0),Vector3(0.084,0.022,0.084),GOLD)
	for s in [-1,1]:
		for t in [-1,1]:
			m.tube(Vector3(0.061*s,-0.229,0.061*t),Vector3(0.055*s,-0.11,0.055*t),0.009,TEAL,5)



# The island, wind, cave, snow and summit provisions share the same mesh
# library as the original collection. Each model is also its own icon source.
const U=Vector3.UP
const X=Vector3.RIGHT
const Z=Vector3.BACK
const O=Vector3.ZERO
const SNOW=Color("f1feff")
const ICE=Color("9edcfe")
const AZURE=Color("227ad7")
const JADE=Color("13846b")
const MANGO=Color("ffad33")
const BARK=Color("573028")
const LILAC=Color("d89eff")
const VIOLET=Color("7740df")

func _twinkle(m,p:Vector3,rx:float,ry:float,c:Color):
	for s in [-1,1]:
		for t in [-1,1]:
			m.quad(p-Z*.007,p+X*s*rx,p+X*s*rx*.27+U*t*ry*.24,p+U*t*ry,c)

func _strand(m,knots:Array,r:float,c:Color):
	for i in range(1,knots.size()):
		m.tube(knots[i-1],knots[i],r,c,6)

func _coconut(m):
	m.lathe(O,[Vector3(.102,-.302,.102),Vector3(.20,-.237,.20),Vector3(.246,-.089,.246),Vector3(.198,.057,.198),Vector3(.155,.131,.155),Vector3(.139,.154,.139)],[JADE,GREEN,Color("79d537"),LIME,PAPER],11)
	m.tube(U*.147,U*.158,.093,Color("c07b37"),11)
	m.tube(U*.157,U*.161,.075,Color("bcebd2"),11)
	for i in 6:
		var a=i*TAU/6
		var v=Vector3(cos(a),0,sin(a))
		var q=v*.237-U*.082
		m.leaf(q-U*.109-v*.039,q+U*.124-v*.035,.021,.018,Color("91e846"),-v)
	var a=Vector3(-.046,.121,-.028)
	var b=Vector3(-.122,.344,-.039)
	m.tube(a,b,.022,RED,8)
	m.tube(b,b-X*.118-U*.022,.022,RED,8)
	for j in 2: m.tube(a.lerp(b,.355+j*.306),a.lerp(b,.489+j*.306),.023,PAPER,8)
	var knot=Vector3(.118,.27,.072)
	m.tube(Vector3(.021,.131,.013),knot+U*.03,.014,BRASS,6)
	for i in 10:
		var axis=Basis(Z,-.361)
		var t=i*TAU/10.
		var u=(i+1)*TAU/10.
		var p=knot+axis*Vector3(.185*cos(t),-.072,.185*sin(t))
		var q=knot+axis*Vector3(.185*cos(u),-.072,.185*sin(u))
		m.tri(knot,p,q,ORANGE if i%2 else CREAM)
	m.egg(knot+U*.012,Vector3.ONE*.026,RED,7,4)
	_twinkle(m,Vector3(-.115,.016,-.204),.041,.063,PAPER)

func _salt(m):
	var low=Color("3476b4")
	var pale=Color("cbedff")
	m.lathe(O,[Vector3(.119,-.242,.119),Vector3(.244,-.113,.244),Vector3(.262,-.06,.262),Vector3(.269,-.045,.269)],[TEAL,low,GOLD],12)
	for spec in [[-.123,.065,.01,.264,.088,.56],[.0,.091,.048,.393,.108,.133],[.143,.019,.071,.292,.091,-.563],[.117,-.026,-.096,.226,.076,-.393],[-.058,-.076,-.143,.218,.092,.418]]:
		var q=Vector3(spec[0],-.108,spec[2])
		var h=spec[3]
		var r=spec[4]
		var up=Basis(Z,spec[5])*U
		m.tube(q,q+up*h*.776,r*.86,ICE if q.x>0 else pale,5,r)
		m.tube(q+up*h*.773,q+up*h,r,SNOW,5,.008)
	_twinkle(m,Vector3(.246,.228,-.02),.043,.076,PAPER)
	_twinkle(m,Vector3(-.087,.181,-.123),.048,.084,SNOW)
	for i in 6:
		var p=Vector3((i-2.5)*.056,-.14+.017*sin(i*2.),-.219+.028*absf(i-2.5))
		m.egg(p,Vector3(.035,.022,.018),SKY,6,4)

func _coral(m):
	var basis=Basis(Z,PI*.5)
	m.lathe(O,[Vector3(.083,-.225,.083),Vector3(.157,-.166,.157),Vector3(.184,-.127,.184),Vector3(.197,-.063,.197),Vector3(.197,.064,.197),Vector3(.184,.127,.184),Vector3(.157,.166,.157),Vector3(.083,.225,.083)],[RED,PINK,PAPER,Color("fc4986"),PAPER,PINK,RED],14,basis)
	for s in [-1,1]:
		m.tube(X*.187*s,X*.24*s,.101,GOLD,8,.059)
		for i in 10:
			var t=TAU*i/10.
			var u=TAU*(i+1)/10.
			var p=Vector3(0,cos(t),sin(t))
			var q=Vector3(0,cos(u),sin(u))
			var r=X*.229*s
			var a=p*.158+X*s*(.356+.034*(i%2))
			var b=q*.158+X*s*(.356+.034*((i+1)%2))
			m.quad(r+p*.045,r+q*.045,b,a,PINK if i%3 else Color("ffa8b2"))
			m.tri(X*s*.265,a,b,RED if i%2 else PINK)
		_twinkle(m,Z*.203*s,.058,.115,PAPER)
		_twinkle(m,Z*.165*s+X*.114+U*.076,.033,.047,CREAM)

func _chalk(m):
	var clay=Color("dd7037")
	m.lathe(O,[Vector3(.153,-.272,.153),Vector3(.223,-.213,.223),Vector3(.232,.007,.232),Vector3(.177,.092,.177),Vector3(.235,.174,.235),Vector3(.232,.231,.232)],[TEAL,clay,ORANGE,TEAL,DEEP],12)
	m.tube(U*.087,U*.132,.209,GOLD,12)
	m.tube(U*.207,U*.223,.203,SNOW,12)
	for i in 6:
		var t=TAU*i/6.
		m.egg(Vector3(cos(t)*.098,.22,sin(t)*.091),Vector3(.104,.065,.103),SNOW if i%2 else ICE,7,4)
	m.egg(U*.26,Vector3(.143,.081,.144),SNOW,8,5)
	for s in [-1,1]:
		var ctr=Vector3(0,-.078,.23*s)
		m.egg(ctr-U*.034,Vector3(.076,.059,.015),PAPER,10,5)
		for j in 4:
			var x=(j-1.5)*.037
			m.egg(ctr+Vector3(x,.037-.014*absf(j-1.4),0),Vector3(.017,.051,.013),PAPER,6,4,Vector3(0,0,-x*2.))
		m.egg(ctr-X*.075,Vector3(.022,.052,.014),PAPER,6,4,Vector3(0,0,.731))
	_strand(m,[Vector3(.165,.109,-.076),Vector3(.282,.047,-.082),Vector3(.292,-.074,-.065)],.016,DEEP)
	m.egg(Vector3(.292,-.091,-.065),Vector3(.031,.056,.038),MINT,8,5)

func _amber(m):
	m.lathe(O,[Vector3(.162,-.268,.162),Vector3(.223,-.221,.223),Vector3(.244,-.062,.244),Vector3(.202,.063,.202),Vector3(.156,.102,.156)],[BRASS,Color("f2871a"),MANGO,Color("ffc232")],12)
	m.tube(U*.083,U*.133,.214,RED,12,.168)
	m.tube(U*.13,U*.169,.184,GOLD,12)
	m.tube(U*.166,U*.221,.188,Color("ad5a2c"),12,.184)
	for i in 9:
		var a=TAU*i/9.
		var q=Vector3(cos(a)*.197,.088,sin(a)*.197)
		m.egg(q,Vector3(.058,.066,.057),CREAM if i%2 else PINK,7,4)
	for s in [-1,1]:
		var p=Vector3(0,-.091,.228*s)
		m.tube(p,p+Z*.019*s,.13,BARK,6)
		m.tube(p+Z*.019*s,p+Z*.024*s,.108,CREAM,6)
		m.egg(p+Z*.026*s-U*.023,Vector3(.063,.06,.019),ORANGE,8,5)
		m.tri(p+Z*.037*s-X*.058,p+Z*.037*s+X*.058,p+Z*.037*s+U*.077,ORANGE)
	var q=Vector3(.137,-.067,-.063)
	var end=Vector3(.31,.261,-.049)
	m.tube(q,end,.024,BARK,7)
	for j in 4: m.tube(q.lerp(end,.713+.089*j),q.lerp(end,.774+.089*j),.076,BRASS if j%2 else MANGO,9)
	m.egg(Vector3(.31,.111,-.064),Vector3(.026,.054,.027),GOLD,8,4)

func _windleaf(m):
	var knots=[Vector3(-.087,-.324,0),Vector3(-.101,-.214,0),Vector3(-.044,-.083,-.01),Vector3(.007,.062,-.008),Vector3(.018,.193,.013),Vector3(-.034,.342,.044)]
	var radii=[.008,.106,.179,.161,.117,.007]
	for s in [-1,1]:
		for i in range(1,knots.size()):
			var p=knots[i-1]
			var q=knots[i]
			var a=p+Vector3(radii[i-1]*s,.027,.034)
			var b=q+Vector3(radii[i]*s,.027,.034)
			var side=a.lerp(b,.655)+Vector3(.031*s,.061,.024)
			var c=[JADE,Color("2acb99"),MINT,Color("83f9b1"),LIME][i-1] if s>0 else [JADE,JADE,Color("10bda1"),MINT,Color("88e9a1")][i-1]
			m.quad(p,q,b,a,c)
			m.tri(a,b,side,c.lightened(.122))
			if i>1 and i<5: m.tube(p-Z*.018,b-Z*.013,.009,CREAM,5,.004)
	_strand(m,knots,.018,GOLD)
	for j in 2:
		var points=[]
		for k in 14:
			var a=PI*(.59+1.437*k/13.)
			var d=.269+.077*(1.-k/13.)
			points.append(Vector3(cos(a)*d,sin(a)*d*.276+.158*k/13.-.138+j*.119,sin(a)*d*.534))
		for i in range(1,points.size()):
			m.tube(points[i-1],points[i],.006+.011*sin(i*.229),SKY if j else PAPER,5)
	_twinkle(m,Vector3(.207,.231,.0),.043,.064,PAPER)

func _whistle(m):
	# Barrel, wind slot, bite grip and a short loop of braided rescue cord.
	var p=Vector3(-.083,-.038,0)
	m.tube(p-Z*.137,p+Z*.137,.18,ORANGE,14)
	m.box(Vector3(.118,.064,0),Vector3(.21,.075,.125),MANGO)
	m.box(Vector3(.271,.048,0),Vector3(.087,.076,.121),ORANGE)
	m.box(Vector3(.349,.048,0),Vector3(.009,.029,.084),DEEP)
	m.box(Vector3(.009,.133,0),Vector3(.056,.012,.079),BROWN)
	for s in [-1,1]:
		var q=p+Z*.136*s
		m.tube(q,q+Z*.013*s,.139,BRASS,12)
		m.tube(q+Z*.011*s,q+Z*.023*s,.108,Color("ffd342"),12)
		m.tube(q+Z*.019*s,q+Z*.028*s,.056,CORAL_RED,10)
		m.box(q+X*.275+U*.116-Z*.017*s,Vector3(.073,.019,.011),CREAM)
	var r=Vector3(-.204,.12,0)
	_loop(m,r,Vector2(.079,.079),.022,TEAL,10)
	_strand(m,[r-X*.051+U*.044,r-X*.107+U*.152,r+X*.06+U*.194,r+X*.185+U*.135,r+U*.066],.027,SKY)
	m.tube(r+U*.079,r+U*.137,.037,DEEP,7)

const CORAL_RED=Color("d94228")

func _telescope(m):
	var eyepiece=Vector3(.73,.06,-.731).normalized()
	var p=eyepiece*(-.332)
	var q=eyepiece*.357
	for d in [[0.,.113,.107,DEEP],[.104,.161,.109,GOLD],[.154,.328,.073,Color("b05e34")],[.316,.368,.092,GOLD],[.359,.579,.107,TEAL],[.572,.657,.138,BRASS],[.632,.873,.157,NAVY],[.811,.931,.18,GOLD],[.929,.993,.16,TEAL]]:
		m.tube(p.lerp(q,d[0]),p.lerp(q,d[1]),d[2],d[3],14)
	m.tube(q-eyepiece*.018,q+eyepiece*.018,.143,Color("1d7cc4"),16,.128)
	m.tube(p,p-eyepiece*.019,.076,AZURE,12)
	m.egg(q+U*.043+eyepiece*.021,Vector3(.089,.026,.012),SKY,9,5,Vector3(.0,-.786,-.358))
	_twinkle(m,q+eyepiece*.056-X*.041-Z*.041+U*.038,.051,.067,SNOW)
	for i in 3:
		m.tube(p.lerp(q,.399+i*.046),p.lerp(q,.412+i*.046),.114,CREAM,12)

const NAVY=Color("22385a")

func _elixir(m):
	m.lathe(O,[Vector3(.093,-.321,.093),Vector3(.196,-.215,.196),Vector3(.247,-.048,.247),Vector3(.201,.056,.201),Vector3(.084,.148,.084)],[Color("5534aa"),VIOLET,Color("ba61ed"),LILAC],8)
	m.tube(U*.13,U*.217,.091,Color("7861cf"),10)
	m.tube(U*.181,U*.241,.124,GOLD,10,.117)
	m.tube(U*.235,U*.276,.071,TEAL,9,.087)
	m.lathe(O,[Vector3(.041,.26,.041),Vector3(.112,.325,.112),Vector3(.085,.374,.085),Vector3(.014,.395,.014)],[VIOLET,LILAC,Color("fde4ff")],6)
	for s in [-1,1]:
		var q=Vector3(0,-.055,.229*s)
		_twinkle(m,q,.102,.169,PAPER)
		_twinkle(m,q+X*.111+U*.071-Z*.058*s,.051,.082,Color("ffeaff"))
		_twinkle(m,q-X*.115-U*.086-Z*.057*s,.028,.049,SKY)
		m.leaf(U*.137,U*.055+X*s*.206+Z*s*.034,.061,.037,MINT)
		m.egg(Vector3(.17*s,-.073,.111*s),Vector3.ONE*.031,PINK,8,5)

func _mintroot(m):
	var ivory=Color("fff0c9")
	var tan=Color("dca159")
	m.lathe(O,[Vector3(.042,-.225,.042),Vector3(.097,-.123,.097),Vector3(.154,.011,.154),Vector3(.141,.097,.141),Vector3(.077,.124,.077)],[tan,ivory,CREAM,Color("baf48d")],10)
	m.tube(-U*.193,Vector3(.074,-.316,.011),.056,ivory,7,.026)
	m.tube(Vector3(.074,-.309,.011),Vector3(.068,-.388,.038),.028,tan,7,.008)
	for s in [-1,1]:
		var root=Vector3(.111*s,-.085,.0)
		m.tube(root-X*s*.073,root+X*s*.051-U*.138,.042,ivory,7,.019)
		m.tube(root+X*s*.051-U*.134,root+X*s*.016-U*.217,.022,tan,7,.005)
		for j in 2:
			var start=Vector3(.019*s,.111,.014)
			var end=Vector3((.116+j*.145)*s,.372-.117*j,.062*s-.11*j)
			m.leaf(start,end,.082,.042,JADE if j==0 else MINT)
			m.tube(start-Z*.047,end-Z*.021,.012,Color("b1fabc"),6,.004)
	for j in 3:
		m.egg(Vector3(.031*(-1 if j%2 else 1),-.04*j+.038,-.148+.016*j),Vector3(.052,.011,.006),tan,7,4)

func _heatstone(m):
	var obsidian=Color("40334a")
	var dark=Color("74343c")
	m.lathe(O,[Vector3(.118,-.269,.115),Vector3(.243,-.191,.182),Vector3(.282,-.034,.205),Vector3(.211,.154,.157),Vector3(.098,.237,.097)],[dark,obsidian,Color("563549"),dark],8)
	m.tube(U*.079,U*.105,.239,CORAL_RED,8,.233)
	for s in [-1,1]:
		var q=Vector3(0,-.052,s*.196)
		m.egg(q,Vector3(.139,.14,.038),Color("fb4d1c"),11,6)
		m.leaf(q-X*.03-U*.079,q+X*.057+U*.231,.109,.063,ORANGE)
		m.leaf(q-X*.057-U*.091,q-X*.143+U*.108,.071,.06,ORANGE)
		m.egg(q+Z*s*.039-U*.032,Vector3(.091,.086,.042),GOLD,9,5)
		m.leaf(q+Z*s*.052-U*.044,q+Z*s*.051+X*.029+U*.109,.061,.028,CREAM)
		var a=Vector3(s*.181,-.146,-.164)
		_strand(m,[a,a-X*s*.014+U*.051,a+X*s*.052+U*.086,a+X*s*.034+U*.131],.014,ORANGE)
		m.egg(Vector3(.168*s,.243,.071*s),Vector3(.028,.051,.021),GOLD,7,4,Vector3(0,0,-s*.411))
	m.egg(Vector3(.07,.31,-.042),Vector3(.025,.038,.024),ORANGE,7,4)

func _snowball(m):
	m.egg(O,Vector3(.274,.259,.268),Color("d4ecff"),12,8,O,.545)
	m.egg(Vector3(.025,.073,.0),Vector3(.244,.212,.24),SNOW,11,7,O,.55)
	for s in [-1,1]:
		var center=Z*.264*s
		for i in 6:
			var t=i*PI/3.
			var d=Vector3(sin(t),cos(t),0)
			var v=Vector3(cos(t),-sin(t),0)
			var c=AZURE if i%2 else Color("43b4e6")
			var p=center+d*.112
			m.tube(center,p,.019,c,5)
			m.tube(p,p+d*.072-Z*s*.015,.016,c,5,.012)
			for k in [-1,1]:
				m.tube(p,p+d*.032+v*k*.045,.015,c,5,.009)
		m.tube(center,center+Z*s*.026,.043,SKY,6)
	for q in [Vector3(-.227,.186,-.061),Vector3(-.174,.231,-.047),Vector3(.139,-.207,-.067)]:
		m.egg(q,Vector3(.056,.049,.057),SNOW,7,5)
	_twinkle(m,Vector3(.189,.229,-.062),.054,.083,ICE)
	_twinkle(m,Vector3(-.265,-.149,-.059),.053,.072,SKY)

func _lanternfruit(m):
	var orchard=Color("304886")
	m.egg(-U*.065,Vector3(.192,.203,.192),Color("d9ff75"),11,7)
	m.tube(U*.079,Vector3(-.069,.278,0),.027,JADE,7)
	for i in 6:
		var t=TAU*i/6.
		var d=Vector3(sin(t),0,cos(t))
		var a=Vector3(cos(t),0,-sin(t))
		var tip=Vector3(0,.116,0)
		var p=d*.162+U*.014
		var q=d*.217-U*.106
		var b=d*.114-U*.233
		m.tri(tip,p-a*.086,p+a*.086,TEAL)
		m.quad(p-a*.086,p+a*.086,q+a*.047,q-a*.047,orchard)
		m.tri(b,q-a*.047,q+a*.047,Color("2b7a9e"))
		m.egg(p+U*.024-d*.016,Vector3.ONE*.033,SKY,7,4)
	for s in [-1,1]:
		m.leaf(U*.152,Vector3(s*.204,.327,s*.042),.073,.038,SKY if s>0 else MINT)
		_twinkle(m,Vector3(s*.234,.122,-.079),.064,.086,GOLD)
		_twinkle(m,Vector3(.099*s,-.107,-.188),.035,.066,SNOW)
	m.egg(-U*.264,Vector3(.053,.079,.051),Color("ffda42"),8,5)

func _cloudcandy(m):
	m.tube(U*.112,-U*.362,.059,PINK,9,.026)
	for j in 4:
		m.tube(-U*(.107+j*.062),-U*(.14+j*.062),.049-.004*j,PAPER,8)
	var purple=Color("c793f7")
	for spec in [[-.193,.072,.138,ICE],[.145,.132,.169,PINK],[.07,.231,.141,Color("ffacdb")],[-.086,.19,.172,purple],[-.104,.028,.145,Color("8ee8ff")],[.056,.049,.176,Color("ff9adc")],[.22,.067,.114,Color("f6baff")]]:
		m.egg(Vector3(spec[0],spec[1],.03*sin(spec[0]*6)),Vector3.ONE*spec[2],spec[3],9,6,O,.87)
	for s in [-1,1]:
		_twinkle(m,Vector3(.077,.117,s*.192),.063,.101,PAPER)
		_twinkle(m,Vector3(-.108,.23,s*.141),.041,.062,GOLD)
		m.egg(Vector3(-.177,.043,.143*s),Vector3.ONE*.028,SNOW,7,4)
		m.leaf(Vector3(0,-.121,.0),Vector3(.158*s,-.172,.0),.047,.029,VIOLET)

func _rice(m):
	# The rice ball has a rounded triangular profile, nori, grains and ume.
	var pts=[Vector2(-.262,-.204),Vector2(-.313,-.153),Vector2(-.308,-.062),Vector2(-.121,.226),Vector2(-.068,.257),Vector2(.051,.259),Vector2(.118,.224),Vector2(.316,-.061),Vector2(.319,-.136),Vector2(.271,-.201)]
	for s in [-1,1]:
		for i in pts.size():
			var a=Vector3(pts[i].x,pts[i].y,0)
			var b=Vector3(pts[i-1].x,pts[i-1].y,0)
			var c=a+Z*.076*s
			var d=b+Z*.076*s
			var e=a*.873+Z*.152*s
			var f=b*.873+Z*.152*s
			m.quad(a,b,d,c,CREAM)
			m.quad(c,d,f,e,Color("ffeacf"))
			m.tri(e,f,Z*.181*s,PAPER)
		var q=Vector3(0,.093,.175*s)
		m.egg(q,Vector3(.072,.071,.037),RED,10,6)
		m.egg(q+Vector3(-.028,.027,s*.029),Vector3(.016,.011,.009),PINK,7,4)
		for j in 7:
			var t=TAU*j/7.
			m.egg(q+Vector3(.11*cos(t),.09*sin(t),-.008*s),Vector3(.024,.014,.009),CREAM,6,4,Vector3(0,0,t*.52))
	m.box(-U*.122,Vector3(.118,.109,.183),Color("163e42"),O,.123)
	for i in 3:
		m.box(Vector3((i-1)*.051,-.122,0),Vector3(.012,.096,.184),Color("245449"),O,.129)

func _sunrise(m):
	m.lathe(O,[Vector3(.144,-.238,.144),Vector3(.14,-.188,.14),Vector3(.195,-.154,.195),Vector3(.274,-.046,.274),Vector3(.308,.084,.308),Vector3(.311,.116,.311)],[TEAL,Color("952339"),Color("cb2535"),RED,GOLD],14)
	m.tube(U*.114,U*.123,.288,Color("f67928"),14)
	m.tube(U*.121,U*.125,.228,MANGO,14)
	var spoon=Vector3(-.335,.306,.066)
	m.tube(Vector3(-.106,.063,.068),spoon,.028,BARK,8,.041)
	m.egg(spoon,Vector3(.049,.045,.041),BRASS,8,5)
	for s in [-1,1]:
		var q=Vector3(0,-.015,s*.296)
		m.tube(q,q+Z*.019*s,.087,CREAM,10)
		m.tube(q,q+Z*.023*s,.064,GOLD,10)
		m.tube(q+Z*.024*s,q+Z*.028*s,.041,ORANGE,10)
		m.leaf(U*.122+X*s*.088,Vector3(.163*s,.207,.102),.071,.046,GREEN if s<0 else MINT)
	var egg=Vector3(.061,.151,-.067)
	m.egg(egg,Vector3(.136,.085,.104),PAPER,11,7)
	m.egg(egg+U*.05-Z*.039,Vector3(.079,.061,.066),ORANGE,9,6)
	var steam=Vector3(.001,.251,.025)
	_strand(m,[steam,steam-X*.043+U*.041,steam+X*.006+U*.076,steam-X*.014+U*.114],.014,CREAM)
