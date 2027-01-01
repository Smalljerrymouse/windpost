extends "res://alpine_mesh.gd"
## The same salt-worn mast and wax seal travel through the districts.
## Open carpentry, adapted at the feet to the actual surface. No false steps.
const Layout=preload("res://reply_layout.gd")
const U=Vector3.UP
const X=Vector3.RIGHT
const Z=Vector3.BACK
const INK=Color("123850")
const AQUA=Color("138997")
const FOAM=Color("80dfd1")
const SNOW=Color("fff0cd")
const BRASS=Color("cb8841")
const GOLD=Color("ffd581")
const TIMBER=Color("a56540")
const GRAIN=Color("633631")
const SEAL=Color("bb3231")
const SILVER=Color("b8d4e6")
const ICE_BLUE=Color("66e4f8")
const GLASS=Color("2a9ec2")
const POST=Layout.POST
const HOOK=Vector3(.032,2.708,.023)
const FLASH=Layout.BASE+U*.61
const QUAY=Vector3(-.978,.848,.286)
const SHELF=Vector3(-.968,1.089,.024)
const TRIM=["0b8997","d08837","3e6ab1","2376ab","724987","be4b44",
	"1b779d","b04b39","af426a","218582","545cac"]

static func foot(r,place:Dictionary,off:Vector3)->float:
	var p:Vector3=place.p+off.rotated(U,place.yaw)
	var h=r.height_at(p.x,p.z) if place.camp else Layout.height(r,p)
	return clampf(h-place.p.y,-.78,.68)

func _shaft(r,place,base:Vector3,h:float,paint:Color):
	var ground=foot(r,place,base)
	var a=base+U*ground
	var top=base+U*h
	pole(a-U*.2,top,.095,.074,TIMBER,9)
	pole(a-U*.19,a+U*.094,.185,.138,INK,8)
	pole(a+U*.064,a+U*.114,.156,.127,BRASS,8)
	for k in 3:
		var line=a+U*(.141+k*.029)
		pole(line,line+U*.02,.107,.112,SNOW if k==1 else paint,8,false)
	for offset in [.28,.21,.145]:
		var line=top-U*offset
		pole(line,line+U*.039,.091,.086,BRASS if offset==.21 else paint,9,false)
	pole(top-U*.07,top+U*.01,.121,.112,INK,8)
	pole(top,top+U*.095,.106,.029,GOLD,8)
	for i in 4:
		var dir=X.rotated(U,TAU*(i+.1)/4.)
		pole(a+dir*.096+U*.26,top+dir*.076-U*.39,.009,.003,GRAIN,3,false)

func _edge(a:Vector3,b:Vector3,colour:Color,rad:float=.032):
	pole(a,b,rad,rad,colour,6,false)

func _rope(a:Vector3,b:Vector3,colour:Color,sag:float):
	var prev=a
	for i in range(1,9):
		var t=i/8.
		var d=a.lerp(b,t)-U*(sag*4.*t*(1.-t))
		_edge(prev,d,colour,.012)
		prev=d

func _letter(p:Vector3):
	var width=X*.167
	var hi=U*.094
	quad(p-width-hi,p+width-hi,p+width+hi,p-width+hi,SNOW)
	var mark=p+Z*.008
	tri(mark-width+hi,mark+width+hi,mark-U*.048,BRASS)
	mark+=Z*.003
	tri(mark-width+hi,mark+width+hi,mark-U*.025,SNOW)
	pole(mark+Z*.002-U*.021,mark+Z*.026-U*.021,.035,.032,SEAL,9)
	for side in [-1,1]:
		for i in 3:
			var a=mark+X*side*.193+U*(.032-.039*i)
			var b=a+X*side*(.094-.024*i)+U*.025
			quad(a,b,b+U*.026,a+U*.026,GOLD)

func _shop(k:int,paint:Color):
	var p=SHELF if k==2 else QUAY
	var depth=.223 if k==2 else .256
	for side in [-1,1]:
		var end=p+X*side*.27
		_edge(POST+U*(p.y-.39),end-U*.067,GRAIN,.041)
		_edge(end-Z*depth-U*.064,end+Z*depth-U*.064,BRASS,.035)
	box(p-U*.049,Vector3(.707,.085,depth*2.),INK)
	box(p-U*.008,Vector3(.755,.043,depth*2.+.042),TIMBER)
	box(p+Z*(depth+.024)-U*.008,Vector3(.754,.026,.011),GOLD)
	if k==2:return
	var face=p+Z*(depth-.02)-U*.194
	box(face,Vector3(.653,.228,.052),paint)
	for i in [-1,1]:
		var rim=face+X*.315*i
		pole(rim-U*.126,rim+U*.127,.027,.027,BRASS,5)
		stone(rim+Z*.036,Vector3.ONE*.026,GOLD,5)
	for h in [-.108,.108]:
		_edge(face+X*.315+U*h,face-X*.315+U*h,SNOW,.014)

func _awning_support(r,place,paint:Color):
	var b=POST+X*2.07
	_shaft(r,place,b,2.373,paint)
	for sign_ in [-1.,1.]:
		var stem=POST if sign_<0. else b
		var top=stem+U*2.26
		_edge(top-Z*.977,top+Z*1.23,INK,.054)
		for dz in [-.88,1.]:
			var tip=top+Z*dz
			_edge(top-U*.51,tip,TIMBER,.042)
			_edge(top-U*.473+X*.015,tip+X*.015,GOLD,.013)
			pole(tip-U*.068,tip+U*.06,.058,.064,BRASS,6)
		_edge(top+U*.022,U*2.826+Z*stem.z,TIMBER,.051)
		_edge(top-U*.173,top-X*sign_*.375+U*.171,GRAIN,.047)
		var peak=top+U*.249-X*sign_*.411
		_edge(peak-U*.208,peak,BRASS,.023)
	# The roller is visible while the fabric is opening.
	pole(U*2.84-Z*1.065,U*2.84+Z*1.153,.062,.062,GRAIN,8)
	pole(U*2.84+Z*1.112,U*2.84+Z*1.217,.082,.053,GOLD,8)

func _canopy(x:float,z:float)->Vector3:
	return Vector3(x,2.848-.503*pow(absf(x)*.94,1.57)-.039*sin(PI*z*.5),z)

# A vented sail stretched over bent battens. The eye reads the cream bands
# from below as well as above. Local +Z runs from the roller to the valance.
func canvas(zone:int):
	var trim=Color(TRIM[zone])
	for i in 16:
		var x0=-1.326+.16575*i
		var x1=x0+.16575
		var c=SNOW if i in [1,2,7,8,13,14] else (INK if i in [0,15] else trim)
		for j in 4:
			var a=_canopy(x0,j*.526)
			var b=_canopy(x1,j*.526)
			var l=_canopy(x0,(j+1)*.526)
			var d=_canopy(x1,(j+1)*.526)
			var shade=(.97 if i%2 else .91)+.055*cos(x0*1.31)
			band(a,b,d,l,c*(shade-.075),c*shade)
			if i in [1,3,7,9,13,15]:_edge(a+U*.004,l+U*.004,GOLD,.009)
			if j==0 or j==3:
				var e0=l if j==3 else a
				var e1=d if j==3 else b
				var centre=e0.lerp(e1,.5)-U*(.152+.016*cos(TAU*i*.25))
				_edge(e0-U*.013,e1-U*.013,TIMBER,.023)
				quad(e0,e1,e1-U*.097,e0-U*.097,c*.93)
				tri(e0-U*.096,e1-U*.096,centre,c*.88)
				_edge(e0-U*.092,centre,GOLD,.011)
				_edge(centre,e1-U*.092,GOLD,.011)
		if i%2==0:
			var pin=_canopy(x1,2.104)-U*.055+Z*.01
			pole(pin,pin+Z*.025,.022,.018,BRASS,6)

func _cold(r,place,paint:Color):
	var p=FLASH
	var floor_=foot(r,place,Vector3(p.x,0,p.z))
	var low=p+U*(floor_-p.y)
	pole(low-U*.38,p-U*.096,.289,.228,INK,10)
	pole(p-U*.183,p-U*.11,.27,.306,SILVER,12)
	pole(p-U*.127,p-U*.032,.315,.399,AQUA,14)
	pole(p-U*.056,p-U*.009,.404,.419,BRASS,16,false)
	pole(p-U*.011,p+U*.024,.419,.413,SILVER,16,false)
	pole(p+U*.019,p+U*.03,.415,.383,SNOW,16,false)
	disk(p+U*.011,.400,.4,Color("2580bb"),20)
	disk(p+U*.014,.33,.33,GLASS,16)
	for i in 7:
		var t=TAU*i/7.
		var pos=p+Vector3(cos(t)*.284,.029,sin(t)*.258)
		if i==1 or i==5:continue
		var half=.042+.018*cos(i*1.62)
		stone(pos,Vector3(half,.062+absf(sin(t))*.049,half),ICE_BLUE if i%2 else Color("b0f0fd"),6)
		stone(pos+U*.041,Vector3(half*.61,.058,half*.63),SNOW,5)
	var spout=p+X*.109+U*.319
	var neck=spout-Z*.326
	pole(neck,spout,.041,.046,BRASS,9)
	pole(neck,POST+U*.631,.055,.056,AQUA,8)
	pole(spout+U*.029,spout-U*.035,.061,.072,SILVER,9)
	stone(spout+U*.033,Vector3(.057,.062,.055),AQUA,7)
	for i in 3:
		var a=neck+Z*(.12+i*.041)
		pole(a,a+Z*.02,.053,.053,GOLD,8)
	# Slatted copper bow. The receipt is fixed to its front lip, not
	# lodged behind the local craft displayed on the shelf.
	var top=POST+U*1.945
	_edge(top-X*.51,top+X*.535,INK,.042)
	for side in [-1,1]:
		var edge=top+X*side*.532
		var tip=edge+Z*.432-U*.225
		_edge(edge,tip,BRASS,.029)
		_edge(edge,POST+U*1.565,GRAIN,.041)
	for i in 6:
		var a=top+X*(-.548+i*.183)
		var b=a+X*.183
		var c=Z*.441-U*.216
		band(a,b,b+c,a+c,INK,SNOW if i%3==0 else paint)
		_edge(a+c,b+c,GOLD,.017)
	var rail=top+Z*.45-U*.198
	box(rail,Vector3(.583,.215,.034),INK)
	for sign_ in [-1,1]:
		_edge(rail+X*.29+U*sign_*.104,rail-X*.29+U*sign_*.104,GOLD,.012)

func _moor(r,place,stem:Vector3,zone:int):
	# Stone packing belongs to the ground, following the pole even on a
	# tilted resting site. The open side remains free for approaching feet.
	var stone_tone=Color(["7f9682","b08758","62578d","9bc3cb","76636e","90a7b7",
		"709294","ba6f52","7c604b","5e4a43","7578a2"][zone])
	for i in 4:
		var radius=.217+.041*sin(i*3.9)
		var pt=stem+X.rotated(U,i*1.794+.48)*radius
		pt.y=foot(r,place,pt)
		if absf(pt.y)>.55:continue
		pt.y+=.018
		var scale_=.107+cos(i*2.13)*.041
		stone(pt,Vector3(scale_,scale_*.82,scale_*1.13),stone_tone.lightened(.17*(i&1)),6,i)
		if i==2 or zone in [3,5]:
			stone(pt+U*scale_*.43,Vector3(scale_*.88,scale_*.448,scale_*.79),SNOW if zone in [3,5] else stone_tone.lightened(.16),6,i)
	if zone in [3,5,9]:return
	var sprig=stem+Vector3(.196*signf(stem.x),0.,.106)
	sprig.y=foot(r,place,sprig)
	if absf(sprig.y)>.55:return
	for i in 5:
		var dir=X.rotated(U,1.71*i+.5)
		var p=sprig+dir*.062+U*.116
		var tip=sprig+dir*.162+U*(.23+.088*sin(i*2.41))
		var across=U.cross(dir)*.041
		var c=Color("b1b454") if zone==7 else Color("34865d")
		tri(sprig-U*.027,p+across,tip,c.lightened(.065*(i%3)))
		tri(sprig-U*.027,tip,p-across,c.darkened(.19))

func stream():
	# Water falls under the copper mouth and breaks into white droplets.
	var a=Vector3.ZERO
	for i in 5:
		var t=(i+1)/5.
		var b=U*(-.274*t)+Z*(.028*sin(t*PI*.7))
		pole(a,b,.023-.009*t,.026-.009*t,ICE_BLUE,5,false)
		_edge(a+X*.011+Z*.011,b+X*.011+Z*.011,SNOW,.005)
		a=b
	for i in 5:
		var d=X.rotated(U,TAU*i/5.)
		stone(a+d*.041,Vector3(.018,.043,.021),ICE_BLUE,5)
		stone(a+d*.071+U*.023,Vector3.ONE*.009,SNOW,4)

func ripple():
	for i in 18:
		if i in [3,9,10]:continue
		_edge(X.rotated(U,TAU*i/18.)*.151,X.rotated(U,TAU*(i+1)/18.)*.151,Color("bcf7ff"),.007)

func _listen(paint:Color):
	var stem=POST+U*(HOOK.y+.038)
	_edge(stem-X*.136,HOOK+X*.559+U*.065,GRAIN,.059)
	_edge(stem-X*.11+U*.031,HOOK+X*.52+U*.079,BRASS,.021)
	_edge(POST+U*1.966,stem+X*.556,BRASS,.05)
	_edge(POST+U*2.023,stem+X*.495,INK,.028)
	var crown=POST+U*2.951
	for side in [-1,1]:
		var tip=HOOK+X*(.42*side)+U*.039
		_rope(crown,tip,SNOW,.113)
		_edge(tip+U*.069,tip,paint,.048)
	for i in 6:
		var a=stem+X*(.627+.131*i)+U*.056
		var b=a+X*.131
		var h=U*(.199-.039*absf(i-2.5))
		tri(a,b,a.lerp(b,.5)+h,paint if i%2 else SNOW)
	pole(HOOK+X*.498+U*.061,HOOK+X*.6+U*.061,.095,.065,BRASS,8)

func _crown(zone:int,k:int,paint:Color):
	# Local roof work silhouettes read before the small items on the desk.
	# A two-line hoist, a rain cup, a louvred vent, or a lightning fork
	# shares only a brass sleeve with the other builders.
	var base=U*2.84+Z*1.147 if k==1 else POST+U*(2.03 if k==2 else 3.044)
	var pivot=base+U*.168
	pole(base,pivot,.047,.038,BRASS,7)
	pole(base+U*.075,base+U*.123,.068,.055,INK,7)
	match zone:
		0,5:
			var flag=pivot+U*.314
			pole(pivot,flag,.031,.019,GRAIN,7)
			stone(flag,Vector3.ONE*.045,GOLD,7)
			var a=flag-U*.036
			var b=a+X*.213-U*.064+Z*.058
			var c=b+X*.237+U*.025-Z*.038
			var hem=U*.191
			band(a,b,b-hem,a-hem,paint,SNOW)
			band(b,c,c-hem,b-hem,SEAL,SEAL)
			tri(c,c-hem*.54,c+X*.164+U*.026,SEAL)
			tri(c-hem*.46,c-hem,c+X*.167-hem-U*.015,SEAL)
			_edge(a,b,GOLD,.008)
			_edge(b,c,GOLD,.008)
			if zone==5:
				for sign_ in [-1,1]:
					var wing=pivot+X*sign_*.332
					for i in 3:
						var root_=pivot-U*i*.032
						tri(root_,root_+U*.042,wing-X*sign_*i*.078+U*(.082-i*.066),SNOW)
			elif k==1:
				# Flags on a halyard, fixed to the front of the sail roller.
				for sign_ in [-1,1]:
					var eye=Vector3(sign_*1.035,2.301,1.105)
					_rope(eye,pivot,SNOW,.076)
					for j in 3:
						var t=.211+j*.224
						var q=eye.lerp(pivot,t)-U*(.304*t*(1.-t))
						var edge=X*sign_*.065-U*.047
						tri(q-edge,q+edge,q-U*.144,[SEAL,GOLD,paint][j])
		1:
			for i in range(-1,2):
				var p=pivot+X*.146*i+U*(.074+.083*(i&1))
				pole(p-Z*.067,p+Z*.057,.107,.107,GOLD,6)
				pole(p+Z*.057,p+Z*.076,.077,.064,BRASS if i else INK,6)
				if i!=0:_edge(p,pivot,TIMBER,.026)
		2:
			pole(pivot,pivot+U*.154,.047,.205,paint,10)
			pole(pivot+U*.144,pivot+U*.169,.218,.219,BRASS,10)
			pole(pivot+U*.161,pivot+U*.174,.186,.183,GLASS,10)
			for sign_ in [-1,1]:
				var p=pivot+X*.216*sign_+U*.081
				_edge(pivot+U*.125,p,BRASS,.032)
				_edge(p,p-U*.094,BRASS,.031)
				stone(p-U*.142,Vector3(.033,.069,.031),ICE_BLUE,6)
		3:
			for i in range(-2,3):
				var root_=pivot+X*.081*i-U*.062
				var tip=root_+X*.052*i+U*(.343-.065*absf(i))
				pole(root_,tip,.074,.016,GLASS if i%2 else ICE_BLUE,5)
				pole(root_.lerp(tip,.57),tip+U*.034,.046,.01,SNOW,5)
				if abs(i)==1:_edge(root_-X*.131,root_+X*.131,SILVER)
		4,6:
			pole(pivot-U*.04,pivot+U*.005,.138,.161,INK,8)
			pole(pivot,pivot+U*.211,.098,.106,GOLD,8)
			pole(pivot+U*.207,pivot+U*.343,.179,.029,paint,8)
			for i in 3:
				var line=pivot+U*(.05+.046*i)
				pole(line,line+U*.024,.114,.114,SNOW if zone==6 else SEAL,8)
			for sign_ in [-1,1]:
				var top=pivot+U*.221+X*.115*sign_
				_edge(pivot+X*.102*sign_,top,BRASS,.016)
				if zone==4:
					tri(top,top-U*.128,top+X*.224*sign_+U*.034,SNOW)
					tri(top-U*.06,top-U*.172,top+X*.151*sign_-U*.063,SILVER)
		7:
			var hub=pivot+U*.096
			for i in 10:
				var a=X.rotated(Z,TAU*i/10.)
				var b=X.rotated(Z,TAU*(i+1)/10.)
				_edge(hub,hub+a*.212,BRASS,.014)
				_edge(hub+a*.188,hub+b*.188,GRAIN,.026)
			pole(hub-Z*.041,hub+Z*.047,.058,.058,paint,7)
		8:
			for i in range(-1,2):
				var top=pivot+X*.167*i+U*(.212-.109*absf(i))
				pole(pivot,top,.04,.028,SNOW,7)
				pole(top-U*.006,top+U*.033,.073,.123,SNOW,8)
				pole(top+U*.031,top+U*.122,.128,.037,paint if i else SEAL,8)
				stone(top+U*.081+Z*.078,Vector3.ONE*.023,SNOW,5)
		9:
			pole(pivot-U*.084,pivot+U*.277,.101,.096,INK,8)
			for i in 4:
				var rim=pivot+U*.067*i
				pole(rim,rim+U*.029,.126,.113,BRASS,8)
			pole(pivot+U*.266,pivot+U*.336,.17,.063,paint,8)
		10:
			pole(pivot,pivot+U*.374,.029,.009,GOLD,7)
			for sign_ in [-1,1]:
				var p=pivot+X*.163*sign_+U*.107
				_edge(pivot,p,SILVER,.021)
				pole(p,p+U*.147,.023,.011,BRASS,6)
				stone(p,Vector3.ONE*.045,ICE_BLUE,6)

func build(r,place:Dictionary,k:int):
	var paint=Color(TRIM[r.zone])
	_shaft(r,place,POST,[0.,2.37,2.03,3.044][k],paint)
	_moor(r,place,POST,r.zone)
	_shop(k,paint)
	_crown(r.zone,k,paint)
	match k:
		1:
			_awning_support(r,place,paint)
			_moor(r,place,POST+X*2.07,r.zone)
		2:_cold(r,place,paint)
		3:_listen(paint)
