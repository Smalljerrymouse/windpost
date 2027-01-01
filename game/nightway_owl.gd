extends "res://wildling_brush.gd"
## 吞灯鸮. Two articulated wings, a scalloped tail, a folded facial disk
## and two pale, open ears. Local +Z is the direction of flight.
const OIL=Color("312952")
const WINE=Color("9f5168")
const COPPER=Color("dc7446")
const DUSK=Color("5b426e")
const CLOUD=Color("f2cc93")

func carve(side:int)->ArrayMesh:
	fine=false
	if side==0:_breast()
	else:_pinions(side)
	var piece=finish()
	# The painted lighter tips should remain readable against a dark cliff.
	var paint=piece.surface_get_material(0).duplicate()
	paint.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	piece.surface_set_material(0,paint)
	return piece

func _breast():
	peb(O,Vector3(.235,.206,.365),OIL,X*.29,13)
	peb(Vector3(0,-.048,.123),Vector3(.197,.18,.241),WINE,X*.32,10)
	for i in range(-2,3):
		var x=i*.078
		blade(-Z*.175,Vector3(x*.7,-.135,-.428),Vector3(x,-.112,-.635+.053*absf(i)),.075,X,OIL,COPPER,false)
	for row in 2:
		for i in range(-1,2):
			var tip=Vector3(.078*i,-.229+.029*absf(i),.126-row*.099)
			blade(tip+U*.07+Z*.132,tip+U*.002+Z*.08,tip,.047,X,COPPER,CLOUD,false)
	var head=Vector3(0,.118,.221)
	peb(head,Vector3(.272,.226,.216),DUSK,O,14)
	for sign_ in [-1,1]:
		var ear=head+Vector3(.163*sign_,.11,.015)
		var side=X*sign_
		blade(ear-U*.132,ear+side*.143,ear+side*.158+U*.211,.086,X,OIL,COPPER,false)
		blade(ear-Z*.021,ear+side*.109,ear+side*.238+U*.125,.079,Z,WINE,CLOUD,false)
		var disk=head+Vector3(.107*sign_,-.018,.157)
		peb(disk,Vector3(.143,.165,.071),CLOUD,Z*(-.35*sign_),12)
		peb(disk+Z*.029,Vector3(.114,.119,.071),OIL,O,10)
		eye(disk+Z*.085,.087,HONEY)
		blade(disk+U*.066-side*.096,disk+U*.098+Z*.142,disk+U*.168+side*.153,.036,U,COPPER,WHITE,false)
	wand(head+Z*.235-U*.045,head+Z*.298-U*.165,.041,.003,HONEY,7)

func _pinions(side:int):
	var x=X*side
	wand(O,x*.426+U*.12,.092,.064,OIL)
	var elbow=x*.382+U*.097
	peb(elbow-Z*.051,Vector3(.32,.07,.218),DUSK,Z*.22*side,9)
	for i in 7:
		var f=i/6.
		var start=elbow*f
		var stop=x*(.25+f*.74)+U*(.196*f-.08)-Z*(.535-.422*f)
		var centre=start.lerp(stop,.62)+U*(.062-.05*f)
		var across=Vector3(.91*(1.-f)*side,0.,.54+f*.39)
		blade(start,centre,stop,.112-.017*f,across,OIL,COPPER if i in [2,4,6] else WINE,false)
		blade(start+U*.027,centre+U*.035,centre.lerp(stop,.45),.103,across,DUSK,CLOUD if i%2==0 else COPPER,false)
	blade(-Z*.07,x*.39+U*.235+Z*.146,x*.788+U*.154+Z*.02,.065,Z,WINE,COPPER,false)
