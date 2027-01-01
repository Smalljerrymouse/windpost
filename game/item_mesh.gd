extends "res://courier_mesh.gd"
## Small, individually modelled supplies shared by the 3D terrain and the
## orthographic inventory atlas. One cached mesh, one material, one draw.
const O=Vector3.ZERO
const X=Vector3.RIGHT
const Y=Vector3.UP
const Z=Vector3.BACK
const WHITE=Color("fffada")
const VANILLA=Color("ffdf96")
const HONEY=Color("ffb32f")
const SUN=Color("ffda23")
const TOAST=Color("c57323")
const BARK=Color("7e3929")
const RUST=Color("d7492e")
const RED=Color("ed223d")
const CORAL=Color("ff6950")
const ROSE=Color("eb3a7b")
const BLUSH=Color("ff97ab")
const LIME=Color("b5df39")
const PALM=Color("48ba58")
const JADE=Color("148468")
const BLUE=Color("205ec0")
const SKY=Color("44cdff")
const MINT=Color("38e3c1")
const SNOW=Color("f4fdff")
const PALE=Color("ace2ff")
const INK=Color("153657")
const OCEAN=Color("196584")
const VIOLET=Color("6331bc")
const IRIS=Color("aa76fc")
const TEA=Color("d36727")

func draw_item(id:int):
	match id:
		33: _grapes()
		34: _citrus()
		35: _maki()
		36: _cactus()
		37: _dates()
		38: _acorn()
		39: _cap()
		40: _peach()
		41: _shoot()
		42: _frost()
		43: _chestnut()
		44: _yam()
		45: _pepper()
		46: _popcorn()
		47: _cloud()
		48: _storm()
		49: _drink()
		50: _bento()
		51: _jar()
		52: _tart()
		53: _soup()
		54: _gratin()
		55: _wafer()
		56: _pudding()
		57: _picnic()
		58: _heater()
		59: _bottle()
		60: _boot()
		61: _hook()
		62: _torch()
		63: _cloak()
		64: _sail()

func _pot(p:Vector3,rings:Array,colors:Array,segments:=12):
	var path=[]
	for a in rings: path.append(Vector3(a[0],a[1],a[0] if a.size()<3 else a[2]))
	lathe(p,path,colors,segments)

func _gem(p:Vector3,r:float,c:Color):
	for s in [-1.,1.]:
		for d in [-1.,1.]:
			var middle=p+Vector3(s*r*.186,d*r*.221,-.009)
			tri(p,p+X*r*.71*s,middle,c)
			tri(p,middle,p+Y*r*d,c)

func _strand(pts:Array,r:float,c:Color,n:=5):
	for i in range(1,pts.size()):
		tube(pts[i-1],pts[i],r,c,n)

func _loop(p:Vector3,w:float,h:float,r:float,c:Color,a:=0.,b:=TAU,n:=12):
	var points=[]
	for i in n+1:
		var t=lerpf(a,b,float(i)/n)
		points.append(p+X*w*cos(t)+Y*h*sin(t))
	_strand(points,r,c)

func _sprig(p:Vector3,w:=1.):
	var top=p+Vector3(.031,.117,.028)*w
	tube(p,top,.026*w,BARK,6,.018*w)
	leaf(top-Y*.033*w,top+Vector3(-.206,.067,-.024)*w,.061*w,.023*w,PALM)
	leaf(top-Y*.062*w,top+Vector3(.16,.026,-.009)*w,.049*w,.022*w,LIME)

func _grapes():
	var v=Vector3(-.041,.214,.026)
	_sprig(v,1.18)
	for i in 4:
		var n=[6,5,3,1][i]
		for j in n:
			var t=TAU*j/n+.51*i
			var radius=[.15,.12,.067,0.][i]
			var p=Vector3(radius*cos(t),.144-.131*i,radius*sin(t))
			egg(p,Vector3.ONE*.101,[MINT,Color("8fdf50"),Color("42da89")][(j+i)%3],7,4,O,1.)
	_gem(Vector3(.122,.168,-.227),.053,WHITE)
	_gem(Vector3(-.17,.001,-.152),.035,WHITE)

func _slice(p:Vector3,r:float):
	tube(p+Z*.028,p-Z*.017,r,PALM,14)
	tube(p-Z*.018,p-Z*.027,r*.892,WHITE,14)
	for i in 8:
		var a=i*TAU/8.+.043
		var b=(i+1)*TAU/8.-.043
		var q=p-Z*.031
		var x=X*cos(a)+Y*sin(a)
		var y=X*cos(b)+Y*sin(b)
		quad(q+x*r*.089,q+x*r*.81,q+y*r*.81,q+y*r*.089,LIME if i%2 else SUN)

func _citrus():
	egg(Vector3(-.043,.004,.039),Vector3(.247,.219,.218),Color("87cb2f"),12,7)
	_sprig(Vector3(-.072,.149,.035))
	_slice(Vector3(.089,-.067,-.134),.219)
	_gem(Vector3(-.19,.111,-.143),.043,WHITE)

func _maki():
	for i in 2:
		var p=Vector3((i-.5)*.271,(i-.5)*.171,0)
		var axis=Vector3(-.127,.38,-1.).normalized()
		var q=p+axis*.203
		tube(p-axis*.184,q,.168,Color("104838") if i else INK,12)
		tube(p-axis*.014,p+axis*.052,.175,JADE,12)
		tube(q,q+axis*.016,.15,WHITE,12)
		for k in 3:
			var t=TAU*k/3.
			var b=q+X*cos(t)*.056+Y*sin(t)*.051
			tube(b,b+axis*.052,.053,[CORAL,LIME,HONEY][k],6)
		for k in 3:
			var b=q-X*.112+Y*(k-1)*.047
			egg(b+axis*.017,Vector3(.018,.027,.013),VANILLA,5,3)

func _cactus():
	var p=Vector3(0,-.024,0)
	_pot(p,[[.093,-.231],[.202,-.171],[.236,.051],[.153,.202],[.119,.219]],[ROSE,RED,CORAL,RED],11)
	for i in 12:
		var a=i*TAU/12.
		var d=X*cos(a)+Z*sin(a)
		var q=p+d*(.21 if i%2 else .186)+Y*(.056 if i%2 else -.121)
		tube(q,q+d*.085+Y*.052,.027,VANILLA,5,.004)
	for i in 6:
		var t=TAU*i/6.
		leaf(p+Y*.19,p+Vector3(.144*cos(t),.272,.144*sin(t)),.049,.029,HONEY)
	egg(p+Y*.236,Vector3(.061,.067,.061),SUN,8,4)
	_gem(p-X*.119+Y*.077-Z*.183,.061,BLUSH)

func _dates():
	for i in 3:
		var a=Vector3((i-1.)*.147,.047-.163*int(i==1),-.128*int(i==1))
		egg(a,Vector3(.137,.202,.137),[BARK,RUST,Color("a94b18")][i],10,6,Vector3(.0,.2,(i-1.)*.334))
		egg(a+Vector3(-.048,.042,-.121),Vector3(.023,.074,.015),Color("ffb575"),6,4)
		tube(a+Y*.146,Y*.287,.024,TOAST,5)
	leaf(Y*.252,Y*.316+X*.211,.058,.029,JADE)
	leaf(Y*.241,Y*.284-X*.19,.056,.029,LIME)

func _acorn():
	_pot(O,[[.029,-.304],[.152,-.232],[.231,-.044],[.218,.092],[.195,.113]],[BARK,TOAST,HONEY,HONEY],12)
	_pot(O,[[.213,.051],[.258,.088],[.241,.166],[.163,.242],[.047,.255]],[BARK,Color("85462e"),Color("aa6235"),BARK],12)
	for j in 9:
		var t=j*TAU/9.
		egg(Vector3(.216*cos(t),.145,.216*sin(t)),Vector3(.041,.056,.039),TOAST,6,4)
	_sprig(Y*.223,.88)
	_strand([Vector3(-.048,-.221,-.146),Vector3(.017,-.109,-.225),Vector3(-.041,-.061,-.23),Vector3(.014,.059,-.222)],.015,WHITE)

func _cap():
	_pot(O,[[.154,-.243],[.119,-.134],[.086,.052],[.167,.086]],[VANILLA,WHITE,BLUSH],10)
	_pot(Y*.068,[[.281,-.056],[.325,-.016],[.259,.087],[.132,.182],[.028,.21]],[IRIS,VIOLET,Color("8548cf"),IRIS],14)
	for i in 10:
		var a=i*TAU/10.
		var d=X*cos(a)+Z*sin(a)
		tube(d*.081-Y*.016,d*.282+Y*.023,.021,BLUSH,4,.009)
		egg(d*.251+Y*.139,Vector3(.042,.028,.038),MINT,6,4)
	_gem(Vector3(.018,.161,-.249),.071,SNOW)

func _peach():
	for s in [-1.,1.]:
		var p=X*s*.072-Y*.046
		egg(p,Vector3(.192,.217,.206),BLUSH if s>0 else CORAL,12,7,Vector3(-.064,.0,.291*s),.94)
		leaf(p+Vector3(.013,.018,-.214),p+Vector3(.071,.119,-.193),.027,.013,WHITE)
	egg(Vector3(0,-.178,.014),Vector3(.147,.118,.156),Color("ff8282"),10,5)
	_sprig(Y*.103,1.29)
	leaf(Y*.126,Y*.039+X*.251-Z*.134,.072,.041,JADE)

func _shoot():
	_pot(O,[[.133,-.264],[.178,-.116],[.134,.117],[.012,.307]],[Color("4753a9"),VIOLET,MINT],9)
	for j in range(3):
		for i in 5:
			var a=TAU*i/5.+j*.651
			var d=X*cos(a)+Z*sin(a)
			var p=d*(.121-.022*j)+Y*(-.241+.127*j)
			leaf(p,p+d*(.092-.019*j)+Y*.239,.101-.018*j,.042,[OCEAN,JADE,MINT][j],d)
	tube(-Y*.254,-Y*.19,.159,VANILLA,9)
	_gem(Y*.293-Z*.037,.067,SNOW)

func _frost():
	_pot(O,[[.102,-.289],[.225,-.208],[.247,-.072],[.201,.062],[.116,.151],[.073,.226]],[BLUE,SKY,PALE,Color("c0f6f2"),SNOW],10)
	_sprig(Y*.182,.914)
	for i in 6:
		var a=TAU*i/6.
		var d=X*cos(a)+Y*sin(a)
		var q=Vector3(0,-.077,-.232)
		tube(q,q+d*.148,.016,SNOW,4)
		for s in [-1.,1.]: tube(q+d*.076,q+d*.109+d.cross(Z)*.029*s,.012,SNOW,4)
	_gem(Vector3(.18,.122,-.164),.066,WHITE)

func _chestnut():
	for i in 2:
		var p=Vector3((i-.5)*.28,(i-.5)*.182,-.069*i)
		_pot(p,[[.11,-.161],[.167,-.106],[.173,-.024],[.124,.103],[.014,.178]],[VANILLA,Color("ac4423"),BARK,TOAST],10)
		egg(p-Z*.157,Vector3(.087,.083,.036),HONEY,8,5)
		for s in [-1.,1.]:
			tube(p-Z*.193+Vector3(.066*s,.082,.017),p-Z*.198-Vector3(.066*s,.056,.0),.011,WHITE,4)
	leaf(Vector3(-.067,.021,.12),Vector3(-.279,.231,.042),.102,.034,PALM)

func _yam():
	egg(Vector3(.034,-.04,.021),Vector3(.301,.147,.167),Color("a82c6d"),12,7,Vector3(.13,.047,.356))
	var tip=Vector3(.289,.063,.023)
	tube(tip,tip+Vector3(.085,.095,.02),.078,VIOLET,7,.009)
	var a=Vector3(-.109,-.041,-.119)
	var d=Vector3(-.341,.687,-.801).normalized()
	tube(a-d*.137,a+d*.104,.191,Color("943477"),11,.169)
	tube(a+d*.106,a+d*.116,.153,HONEY,11)
	egg(a+d*.096,Vector3(.104,.084,.066),SUN,9,5)
	for j in range(4):
		var p=Vector3(.024+.047*j,-.086+.026*j,-.135)
		tube(p,p+Vector3(.029,.037,.0),.013,BLUSH,5)

func _pepper():
	var path=[Vector3(-.113,.226,.0),Vector3(-.091,.132,.0),Vector3(-.059,-.022,.0),Vector3(.018,-.157,.0),Vector3(.152,-.251,.039),Vector3(.283,-.24,.023)]
	var sizes=[.061,.152,.143,.112,.073,.009]
	for i in range(1,path.size()):
		tube(path[i-1],path[i],sizes[i-1],RED if i<4 else CORAL,9,sizes[i])
		if i<5: egg(path[i],Vector3.ONE*sizes[i],RED,8,4)
	tube(path[0]-Y*.051,path[0]+Y*.044,.153,PALM,8,.041)
	tube(path[0]+Y*.027,path[0]+Y*.129-X*.096,.044,JADE,6,.029)
	egg(Vector3(-.128,.043,-.126),Vector3(.029,.107,.022),VANILLA,6,4,Vector3(.0,.0,.16))
	_gem(Vector3(.122,.172,-.026),.079,HONEY)

func _popcorn():
	for i in 12:
		var a=TAU*i/12.
		var b=TAU*(i+1)/12.
		var u=X*cos(a)+Z*sin(a)
		var v=X*cos(b)+Z*sin(b)
		quad(u*.162-Y*.277,v*.162-Y*.277,v*.248+Y*.117,u*.248+Y*.117,RED if i%2==1 else WHITE)
	tube(-Y*.28,-Y*.25,.173,RED,12)
	tube(Y*.101,Y*.151,.259,HONEY,12)
	for i in 10:
		var t=i*TAU/10.
		egg(Vector3(.171*cos(t),.174+.046*sin(i*4.),.171*sin(t)),Vector3(.103,.096,.098),VANILLA if i%3 else WHITE,7,4)
	egg(Y*.211,Vector3(.143,.115,.145),WHITE,9,4)
	tube(-Z*.214-Y*.063,-Z*.233-Y*.063,.111,BLUE,10)
	_gem(Vector3(.0,-.059,-.243),.103,SUN)

func _cloud():
	egg(O-Y*.039,Vector3(.179,.207,.17),Color("51a9ec"),11,6)
	_sprig(Y*.126)
	for i in 8:
		var t=i*TAU/8.
		egg(Vector3(.194*cos(t),-.043+.026*cos(i*4.3),.164*sin(t)),Vector3(.106,.092,.097),SNOW if i%2 else PALE,8,4)
	_gem(Vector3(-.03,-.041,-.257),.111,HONEY)
	for s in [-1.,1.]:
		var q=Vector3(.178*s,.127,.011)
		for j in 3:
			leaf(q-Y*.049*j,q+X*s*(.173-.038*j)+Y*(.137-.103*j),.036,.026,SNOW)

func _bolt(p:Vector3,size:float,c:Color):
	var a=p+Vector3(-.054,.178,0)*size
	var b=p+Vector3(.108,.18,0)*size
	var d=p+Vector3(.027,.051,0)*size
	var q=p+Vector3(-.138,-.031,0)*size
	var e=p+Vector3(.143,.051,0)*size
	var f=p+Vector3(-.027,-.031,0)*size
	quad(q,a,b,d,c)
	quad(q,d,e,f,c)
	tri(e,f,p+Vector3(-.113,-.204,0)*size,c)

func _storm():
	_pot(O,[[.049,-.261],[.157,-.203],[.244,-.043],[.216,.116],[.119,.203],[.077,.219]],[VIOLET,BLUE,Color("6364e0"),IRIS,Color("6346f7")],9)
	for i in 6:
		var a=i*TAU/6.
		leaf(Y*.167,Vector3(.208*cos(a),.32-.092*(i%2),.208*sin(a)),.056,.025,IRIS if i%2 else SKY)
	_bolt(Vector3(.023,-.017,-.247),.987,SUN)
	_gem(Vector3(.218,.139,-.108),.068,SNOW)
	_gem(Vector3(-.232,-.115,-.043),.051,SKY)

func _drink():
	_pot(O,[[.122,-.296],[.17,-.235],[.193,.063],[.214,.184],[.204,.203]],[OCEAN,SKY,MINT,PALE],12)
	tube(Y*.166,Y*.189,.223,SNOW,12)
	for i in 5:
		var a=i*TAU/5.
		box(Vector3(.109*cos(a),.217,.104*sin(a)),Vector3(.059,.041,.063),SNOW if i%2 else PALE,Vector3(.227,a,.181))
	_slice(Vector3(-.16,.157,-.108),.119)
	_strand([Vector3(.038,.187,.037),Vector3(.081,.347,.0),Vector3(.177,.382,.0)],.025,RED,7)
	for j in 4: _gem(Vector3(-.097+.072*j,-.17+.117*(j%2),-.19),.04,SNOW)

func _bento():
	box(-Y*.123,Vector3(.347,.143,.226),RUST)
	box(Y*.003,Vector3(.364,.047,.245),INK)
	box(-Y*.189,Vector3(.354,.022,.232),HONEY)
	for i in 2:
		var p=Vector3((i-.5)*.288,.125,.0)
		egg(p,Vector3(.156,.123,.189),WHITE,10,5)
		box(p+Y*.023,Vector3(.059,.102,.184),Color("145242"))
		egg(p+Y*.123-Z*.047,Vector3(.071,.044,.084),RED if not i else HONEY,8,4)
	leaf(X*.121+Z*.054,Vector3(.337,.268,.126),.091,.041,PALM)
	_gem(Vector3(0,-.121,-.236),.078,VANILLA)

func _jar():
	_pot(O,[[.147,-.272],[.208,-.192],[.217,.101],[.158,.159],[.163,.208]],[BARK,Color("f19d26"),HONEY,TEA],12)
	tube(Y*.148,Y*.194,.189,WHITE,12)
	tube(Y*.191,Y*.268,.196,RED,12)
	tube(Y*.263,Y*.287,.181,VANILLA,12)
	for i in range(7):
		var a=TAU*i/7.
		var p=Vector3(cos(a),0,sin(a))
		egg(p*.196-Y*.09,Vector3(.066,.086,.052),RUST if i%2 else CORAL,6,4)
		egg(p*.199+Y*.017,Vector3(.073,.072,.058),VANILLA if i%2 else HONEY,6,4)
	tube(Vector3(0,-.059,-.2),Vector3(0,-.059,-.254),.138,WHITE,10)
	_gem(Vector3(0,-.059,-.261),.113,ROSE)

func _tart():
	_pot(-Y*.049,[[.214,-.082],[.299,-.036],[.323,.099],[.294,.146]],[BARK,TOAST,HONEY],14)
	tube(Y*.063,Y*.106,.286,RUST,14)
	for i in 12:
		var t=TAU*i/12.
		egg(Vector3(.283*cos(t),.094,.283*sin(t)),Vector3(.061,.053,.059),HONEY,6,3)
	for j in range(-2,3):
		var x=j*.104
		var q=sqrt(.079-x*x)
		tube(Vector3(x,.133,-q),Vector3(x,.133,q),.022,VANILLA,5)
		tube(Vector3(-q,.139,x),Vector3(q,.139,x),.023,HONEY,5)
	egg(Y*.175,Vector3(.073,.078,.074),RED,7,4)
	leaf(Y*.211,Y*.301-X*.135,.046,.027,JADE)

func _steam(p:Vector3):
	for i in 2:
		var a=p+X*.136*(i-.5)
		_strand([a,a+Y*.052+X*.039,a+Y*.113-X*.031,a+Y*.167],.014,WHITE,4)

func _soup():
	_pot(-Y*.064,[[.124,-.173],[.182,-.129],[.27,.008],[.291,.144],[.305,.173]],[INK,Color("6e33bb"),IRIS,VANILLA],12)
	tube(Y*.086,Y*.123,.269,Color("d98a42"),12)
	for i in 3:
		var t=TAU*i/3.
		var p=Vector3(.129*cos(t),.147,.123*sin(t))
		egg(p,Vector3(.084,.063,.075),BARK if i else CORAL,7,4)
		tube(p-Y*.052,p-Y*.017,.04,WHITE,7)
		leaf(p-X*.028,p+Vector3(.044,.089,.052),.025,.014,LIME)
	var h=Vector3(.296,.312,.011)
	tube(Vector3(.079,.088,.087),h,.019,TOAST,7,.026)
	egg(h,Vector3(.044,.064,.035),VANILLA,6,4)
	_steam(Vector3(-.084,.212,.057))
	_gem(Vector3(0,-.053,-.288),.107,SUN)

func _gratin():
	_pot(O,[[.188,-.21,.116],[.281,-.117,.216],[.303,.067,.241],[.302,.112,.251]],[RED,RUST,VANILLA],14)
	for s in [-1.,1.]: _loop(X*s*.292,.082,.056,.023,CORAL,0.,TAU,8)
	tube(Y*.116,Y*.127,.251,HONEY,12)
	for j in 5:
		var t=j*TAU/5.
		var p=Vector3(.154*cos(t),.147,.128*sin(t))
		box(p,Vector3(.071,.078,.071),Color("ac2966"),Vector3(.14,t,.121))
		egg(p+Y*.059,Vector3(.077,.035,.089),SUN if j%2 else VANILLA,7,4)
		egg(p+Y*.089,Vector3(.031,.019,.039),RED,6,4)
	_steam(Vector3(.001,.241,.104))
	for i in range(-1,2):
		var p=Vector3(.069*i,-.04,-.235+.013*absf(i))
		leaf(p-Y*.049,p+Y*(.081-.04*absf(i)),.029,.015,HONEY)

func _wafer():
	for j in 3:
		var p=Vector3(.014*cos(j*2.4),j*.096-.124,.029*sin(j*3.))
		_pot(p,[[.197,-.05],[.248,-.021],[.251,.013],[.227,.046]],[BARK if j%2 else TOAST,TEA,VANILLA],10)
	for i in 8:
		var a=i*TAU/8.
		var p=Vector3(.154*cos(a),.123,.157*sin(a))
		egg(p,Vector3(.036,.021,.039),BARK,6,4)
	_pot(Y*.123,[[.062,.0],[.084,.041],[.029,.119],[.013,.122]],[TOAST,BARK,HONEY],8)
	box(Vector3(.0,-.014,.0),Vector3(.051,.169,.265),CORAL)
	_gem(Vector3(.0,-.021,-.274),.067,WHITE)

func _pudding():
	_pot(O,[[.151,-.236],[.272,-.186],[.307,-.105],[.309,-.086]],[BLUE,SKY,PALE],14)
	_pot(O,[[.211,-.077],[.173,.126],[.16,.159],[.147,.176]],[Color("f9c44c"),VANILLA,TEA],13)
	for i in 7:
		var a=TAU*i/7.
		egg(Vector3(.227*cos(a),-.057,.225*sin(a)),Vector3(.071,.055,.066),SNOW,7,4)
	egg(Y*.181,Vector3(.145,.063,.136),WHITE,8,5)
	egg(Y*.25,Vector3(.081,.082,.084),ROSE,8,5)
	leaf(Y*.264,Y*.341+X*.129,.055,.021,PALM)
	_gem(Vector3(.152,.17,-.092),.052,PALE)

func _picnic():
	_pot(O,[[.234,-.29,.16],[.297,-.228,.194],[.332,.028,.232],[.347,.071,.239]],[BARK,TOAST,HONEY],12)
	for j in 3:
		var y=j*.063-.221
		_pot(O,[[.315+.009*j,y,.217+.009*j],[.316+.009*j,y+.026,.217+.009*j]],[HONEY],12)
	for i in range(-3,4):
		var p=Vector3(.081*i,0.,-.227+.009*i*i)
		tube(p-Y*.228,p+Y*.034,.014,BARK,5)
	_loop(Y*.059,.277,.297,.028,BARK,0.,PI,12)
	box(Y*.067,Vector3(.344,.04,.259),RED)
	for j in range(-3,4):
		box(Vector3(j*.089,.068,-.26),Vector3(.03,.034,.008),WHITE if j%2==0 else BLUSH)
	egg(Vector3(-.103,.149,-.04),Vector3(.091,.107,.093),RED,8,5)
	_sprig(Vector3(-.119,.18,-.04),.632)
	box(Vector3(.092,.153,.013),Vector3(.063,.125,.058),VANILLA,Vector3(.219,-.099,-.197))
	tube(Vector3(0,-.101,-.239),Vector3(0,-.101,-.252),.081,WHITE,9)
	_gem(Vector3(0,-.101,-.261),.065,RED)

func _heater():
	_pot(O,[[.154,-.294],[.219,-.247],[.257,-.071],[.236,.071],[.194,.173],[.136,.217]],[INK,RUST,RED,CORAL,RUST],12)
	_loop(Y*.136,.159,.191,.02,BARK,0.,PI,10)
	tube(Y*.173,Y*.223,.183,VANILLA,12)
	tube(Y*.223,Y*.247,.141,TOAST,12)
	for i in 6:
		var a=i*TAU/6.
		tube(Vector3(.084*cos(a),.239,.078*sin(a)),Vector3(.084*cos(a),.254,.078*sin(a)),.023,INK,5)
	tube(Vector3(0,-.046,-.232),Vector3(0,-.046,-.261),.159,HONEY,10)
	tube(Vector3(0,-.046,-.26),Vector3(0,-.046,-.273),.131,BARK,10)
	leaf(Vector3(0,-.151,-.276),Vector3(-.043,.081,-.28),.075,.018,HONEY)
	leaf(Vector3(.029,-.147,-.298),Vector3(.079,.037,-.298),.048,.017,WHITE)

func _bottle():
	_pot(O,[[.124,-.291],[.203,-.214],[.241,-.063],[.201,.063],[.091,.153],[.087,.263]],[JADE,MINT,Color("3bb2e9"),PALE,SNOW],11)
	tube(Y*.193,Y*.231,.116,HONEY,10)
	tube(Y*.231,Y*.302,.068,BARK,8,.078)
	for i in 6:
		var t=TAU*i/6.
		var p=Vector3(.101*cos(t),.248,.102*sin(t))
		egg(p,Vector3(.066,.044,.073),BLUSH if i%2 else ROSE,6,4)
	egg(Y*.312,Vector3(.078,.053,.078),SUN,8,5)
	var tip=Vector3(0,-.083,-.228)
	tube(tip,tip-Z*.026,.146,SNOW,11)
	box(tip-Z*.029,Vector3(.036,.105,.011),RED)
	box(tip-Z*.03,Vector3(.107,.035,.012),RED)
	_gem(Vector3(-.234,.084,.031),.058,WHITE)

func _boot():
	box(Vector3(.011,-.194,0),Vector3(.296,.067,.159),INK)
	box(Vector3(-.126,.014,.013),Vector3(.132,.221,.133),OCEAN)
	box(Vector3(.039,-.087,.0),Vector3(.24,.089,.151),BLUE)
	egg(Vector3(.208,-.079,0),Vector3(.124,.096,.146),SKY,9,5)
	box(Vector3(-.126,.206,.014),Vector3(.152,.042,.15),HONEY)
	for i in 3:
		var a=Vector3(-.047,.106-.059*i,-.131)
		tube(a-X*.093,a+X*.072-Y*.033,.014,HONEY,6)
	for j in range(3):
		var p=Vector3(-.183,.008-.051*j,-.161)
		leaf(p,p+Vector3(-.171+.024*j,.205-.051*j,-.014),.04,.017,SNOW)
	for i in 4:
		var x=i*.133-.19
		box(Vector3(x,-.261,0),Vector3(.033,.028,.128),MINT)
	_gem(Vector3(-.165,-.018,-.175),.071,SUN)

func _hook():
	var p=Vector3(-.011,-.109,.031)
	tube(p-Z*.119,p+Z*.126,.195,BARK,11)
	for i in range(5):
		tube(p-Z*(.106-i*.051),p-Z*(.068-i*.051),.207,HONEY if i%2 else TOAST,11)
	for s in [-1.,1.]:
		var q=p+Z*.132*s
		tube(q,q+Z*.03*s,.216,INK,12)
		tube(q+Z*.034*s,q+Z*.054*s,.168,SKY,11)
		tube(q+Z*.055*s,q+Z*.072*s,.073,HONEY,9)
	_strand([p+X*.201,p+Vector3(.229,.183,.0),p+Vector3(.064,.316,.0)],.031,HONEY,6)
	var q=Vector3(.032,.197,-.03)
	_loop(q,.122,.134,.048,PALE,.0,PI*1.636,11)
	var end=q+Vector3(.056,-.124,.0)
	tube(end,end+Vector3(.071,.056,-.03),.04,INK,6,.009)
	tube(q+X*.123,q+X*.123-Y*.094,.046,BLUE,7)

func _torch():
	_pot(O,[[.079,-.34],[.098,-.311],[.099,-.074],[.122,-.031],[.188,.011],[.206,.106],[.196,.156]],[INK,TEA,HONEY,INK,JADE,MINT],11)
	tube(Y*.143,Y*.167,.211,HONEY,12)
	egg(Y*.178,Vector3(.172,.149,.171),SNOW,10,5)
	for i in 4:
		var y=-.279+.057*i
		tube(Y*y,Y*(y+.027),.106,INK,9)
	for s in [-1.,1.]:
		var p=Vector3(.18*s,.227,.0)
		tube(p+X*.043*s,p+X*.117*s+Y*.064,.019,SUN,5)
	_gem(Vector3(-.183,.302,-.063),.071,WHITE)
	_gem(Vector3(.151,.244,-.112),.055,HONEY)
	var p=Vector3(.0,.061,-.203)
	tube(p,p-Z*.013,.053,RED,8)

func _cloak():
	var top=Vector3(0,.139,.018)
	egg(top,Vector3(.177,.198,.152),VIOLET,10,6)
	egg(top-Z*.106-Y*.004,Vector3(.141,.138,.081),INK,10,5)
	for i in 12:
		var t=TAU*i/12.
		var a=Vector3(cos(t),0,sin(t))
		var b=Vector3(cos(t+TAU/12.),0,sin(t+TAU/12.))
		var p=a*.176+Y*.097
		var q=b*.176+Y*.097
		var u=a*.342-Y*(.249+.061*(i%2))
		var v=b*.342-Y*(.249+.061*((i+1)%2))
		quad(p,q,v,u,[IRIS,VIOLET,BLUE,OCEAN][i%4])
		quad(u,v,v-Y*.026,u-Y*.026,MINT)
	egg(Vector3(0,.063,-.184),Vector3(.074,.082,.047),HONEY,8,5)
	_gem(Vector3(.0,.069,-.234),.067,SNOW)
	for s in [-1.,1.]:
		var q=Vector3(.068*s,.199,-.117)
		leaf(q,q+Vector3(.184*s,.089,.01),.05,.024,MINT)

func _sail():
	var p=Y*.087
	# Struts and nacelle stay opaque so the capsule costs only one draw.
	egg(p,Vector3(.227,.228,.205),SKY,12,6)
	_loop(p,.246,.243,.022,MINT)
	_loop(p,.249,.102,.018,WHITE,.0,TAU,12)
	_loop(p,.079,.24,.017,PALE,.0,TAU,10)
	for s in [-1.,1.]:
		tube(p+X*.182*s-Y*.167,Vector3(.083*s,-.257,-.007),.016,INK,5)
		for j in 3:
			var q=Vector3(.235*s,.084-.046*j,.009)
			leaf(q,q+X*s*(.129-.026*j)+Y*(.081-.04*j),.033,.018,WHITE)
	_pot(O,[[.082,-.333],[.122,-.291],[.122,-.199]],[BARK,CORAL],10)
	tube(-Y*.211,-Y*.184,.135,HONEY,10)
	_gem(p-Z*.209,.127,SNOW)
	_gem(p-Z*.186+Vector3(-.126,.092,0),.049,VANILLA)
