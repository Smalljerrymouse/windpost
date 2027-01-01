extends "res://packet_craft.gd"
## Stacked wheelhouse, bridge wings and double funnels. Everything below
## the ceiling stays within the cabin's original 7 by 5.6 metre footprint.
const Deck=preload("res://deck.gd")
const BASE=Vector3(0,Deck.RISE,16.8)
const SMOKE=Color("253645")
const WALL=Color("faf2d9")
const SEA=Color("316778")
const TOP=Color("e6d7b8")

func build(trim,rig):
	cornice(BASE,[
		[.218,7.,.435,5.6,.685,NIGHT],[.446,7.015,.076,5.615,.694,GOLD],
		[1.853,6.921,2.784,5.526,.677,WALL],[.746,6.965,.429,5.573,.706,DEEP],
		[.971,7.,.061,5.605,.743,LEMON],[2.776,6.945,.117,5.572,.695,OXIDE],
		[3.088,7.165,.183,5.744,.836,LACQUER],[3.219,7.425,.073,5.916,.919,GOLD],
		[3.401,8.367,.323,6.891,1.228,IVORY],[3.621,9.411,.16,7.871,1.449,NIGHT],
		[3.743,9.475,.095,7.925,1.486,GOLD],[3.886,9.376,.187,7.811,1.373,HULL],
		[4.034,9.385,.103,7.829,1.431,NIGHT],[4.165,7.933,.242,6.569,1.358,IVORY],
		[4.368,7.654,.276,6.233,1.244,OXIDE],[4.522,7.771,.071,6.352,1.319,GOLD],
		[5.318,7.388,1.545,5.974,1.198,NIGHT],[6.147,8.069,.179,6.58,1.429,DEEP],
		[6.245,8.226,.084,6.72,1.483,GOLD],[6.446,8.391,.324,6.892,1.602,IVORY],
		[6.631,8.425,.066,6.934,1.627,BRASS],[6.708,8.146,.104,6.748,1.519,NIGHT]])
	_bridge_windows(trim)
	for s in [-1,1]:
		_doors(trim,s)
		_flank(trim,s)
		_funnel(trim,s)
		_cowl(trim,s)
		_lamp(trim,s)
		var top=BASE+Vector3(4.632*s,4.079,0.)
		trim.rail(top-Z*2.497,top+Z*2.497,false,.731)
		# Rail returns run around each radius to the bridge-front fascia.
		for t in [-1,1]:
			var a=top+Z*2.423*t
			var b=top-X*s*1.434+Z*3.784*t
			trim.rail(a,b,false,.731)
			trim.rail(b,BASE+Z*t*3.786+U*4.079,false,.731)
			var corner=BASE+Vector3(3.401*s,4.29,3.459*t)
			trim.pole(corner-U*.196,corner+U*.535,.042,.04,BRASS,5,false)
		var side=Vector3(1.586*s,10.463,.935)+BASE
		var target=Vector3(10.573*s,Deck.RISE+3.564,22.932)
		trim.pole(target-U*3.576,target,.076,.049,WALL,7)
		trim.pole(target-U*.366,target+U*.094,.102,.094,GOLD,7)
		trim.octa(target+U*.203,Vector3(.128,.203,.128),LEMON)
		rig.line(side,target,.651,11,true)
	_antenna(trim)

func _doors(trim,s):
	var f=Z*s
	var c=BASE+f*2.823
	trim.box(c+U*1.391,Vector3(2.396,2.782,.124),LACQUER)
	trim.box(c+U*2.714,Vector3(2.595,.152,.29),WALNUT)
	trim.box(c+U*2.831,Vector3(2.726,.093,.344),BRASS)
	for j in [-1,1]:
		var a=c+X*.536*j+f*.096
		trim.box(a+U*1.331,Vector3(1.036,2.579,.076),ROSEWOOD)
		var lower=a+U*.568+f*.039
		plane(lower,X*.421,U*.405,WALNUT)
		plane(lower+f*.013,X*.379,U*.348,LACQUER)
		diamond(lower+f*.019,X*.284,U*.286,GOLD)
		diamond(lower+f*.024,X*.223,U*.223,CHERRY)
		for k in 6:
			var q=a+Vector3(0.,1.082+.066*k,.047*s)
			plane(q,X*.394,U*.027,WALNUT)
			plane(q+f*.012-U*.021,X*.405,U*.011,PLANK)
		var mid=a+U*2.022
		trim.pole(mid+f*.028,mid+f*.089,.423,.406,NIGHT,20)
		trim.pole(mid+f*.078,mid+f*.118,.396,.373,GOLD,20)
		ellipse(mid+f*.122,X*.317,U*.317,SEA,20)
		ellipse(mid+f*.126-U*.041,X*.257,U*.234,NIGHT,18)
		plane(mid+f*.13+U*.096,X*.276,U*.014,FOAM)
		for k in range(0,8,2):
			var t=TAU*k/8.
			octa(mid+f*.129+(X*cos(t)+U*sin(t))*.346,Vector3(.025,.025,.019),VELLUM)
		var handle=a-X*.386*j+U*1.212+f*.122
		for k in [-1,1]:
			trim.pole(handle+U*.214*k,handle+U*.214*k-f*.083,.039,.054,GOLD,6,false)
		trim.pole(handle-U*.228,handle+U*.228,.032,.037,LEMON,6)
		var w=c+X*2.022*j+U*1.87
		_pane(w,X,f,.622,.677)
		var col=c+X*1.319*j
		trim.pole(col+U*.055,col+U*2.87,.096,.071,BRASS,8)
		trim.pole(col+U*.221,col+U*2.661,.105,.095,WALL,8,false)
		var lamp=c+X*2.766*j+U*2.824
		trim.pole(lamp-f*.246,lamp+f*.062,.046,.047,NIGHT,5,false)
		trim.drop_light(lamp+f*.051,.667)
	for side in [-1,1]:
		var q=BASE+U*5.93+f*3.051+X*2.051*side
		trim.pole(q-U*.866,q+U*.138,.027,.027,BRASS,4,false)
		trim.pole(q-U*.742,q+U*.079-X*.421*side,.025,.017,NIGHT,4,false)
	# A single winged mail seal, centred above the entry.
	var crest_point=BASE+U*3.454+f*3.973
	crest(crest_point,X,U,f,.389)
	for j in [-1,1]: feather(crest_point+X*.326*j,X*j,U,f,.444)
	# The handrail at the boarding end carries a long oval company panel.
	var sign_p=BASE+U*4.389+f*3.818
	plane(sign_p,X*1.018,U*.275,GOLD)
	plane(sign_p+f*.016,X*.972,U*.217,DEEP)
	envelope(sign_p+f*.027,X*.221,U*.131,f*.448)
	for j in [-1,1]:
		for k in 3:diamond(sign_p+f*.042+X*j*(.387+.193*k),X*.094,U*(.129-.027*k),LEMON)

func _pane(q,d,f,a,b):
	plane(q,d*a,U*b,LACQUER)
	plane(q+f*.009,d*(a-.049),U*(b-.049),GOLD)
	plane(q+f*.024,d*(a-.071),U*(b-.071),NIGHT)
	plane(q+f*.034,d*(a-.11),U*(b-.114),SEA)
	var r=d*(a-.108)
	var h=U*(b-.136)
	var m=q+f*.05
	band(m-r-h,m+r-h,m+r+h*.38,m-r+h*.38,Color("15314a"),Color("2a5667"))
	plane(m+f*.009+h*.405,r*1.021,U*.042,IVORY)
	plane(m+f*.013,d*.031,h*1.071,WALL)
	plane(q+f*.036-U*(b+.021),d*(a+.039),U*.048,WALNUT)
	quad(m-r+h*.195,m-r*.815+h*.23,m+r*.213-h,m+r*.037-h,Color("447184"))

func _flank(trim,s):
	var f=X*s
	for j in range(-1,2):
		var q=BASE+f*3.489+U*1.882+Z*j*1.35
		_pane(q,Z,f,.573,.691)
		var low=q-U*1.185
		plane(low,Z*.548,U*.156,OXIDE)
		plane(low+f*.012,Z*.486,U*.114,NIGHT)
		for k in [-1,1]:
			plane(low+U*.042*k+f*.019,Z*.436,U*.013,BRASS)
	for k in [-1,1]:
		var corner=BASE+f*3.351+Z*2.357*k
		trim.pole(corner,corner+U*3.191,.081,.081,GOLD,6)
		trim.pole(corner+U*.383,corner+U*2.741,.096,.096,OXIDE,6,false)
		var girder=BASE+f*3.455+Z*1.992*k+U*2.263
		trim.sweep(girder,girder+U*.73,girder+U*.931+f*.231,girder+U*1.31+f*1.115,.067,BRASS,7)
		tri(girder+U*.428,girder+U*1.346,girder+f*.76+U*1.346,OXIDE)

func _bridge_windows(trim):
	# Pilothouse glass is raked out slightly, with a deep teal recess.
	var a=ring_rect(BASE+U*4.581,7.519,6.061,1.23,4)
	var b=ring_rect(BASE+U*6.081,7.869,6.424,1.35,4)
	join(a,b,Color("2b6379"),.567)
	for j in a.size():
		var width=a[j-1].distance_to(a[j])
		var n=maxi(1,roundi(width/.856))
		for i in n:
			var f=float(i)/n
			var t=float(i+1)/n
			var one=a[j-1].lerp(a[j],f)
			var two=b[j-1].lerp(b[j],f)
			var left=a[j-1].lerp(a[j],t)
			var right=b[j-1].lerp(b[j],t)
			var norm=(one-BASE)*Vector3(1.,0.,1.)
			norm=norm.normalized()
			trim.pole(one,two,.062,.054,WALL,5,false)
			var seam=one.lerp(two,.765)
			trim.pole(seam,left.lerp(right,.765),.034,.037,GOLD,4,false)
			var u=norm*.028
			quad(two.lerp(right,.164)+u,two.lerp(right,.369)+u,one.lerp(left,.81)+u,one.lerp(left,.623)+u,Color("538c94"))
			pole(two,right,.064,.069,GOLD,5,false)

func _funnel(trim,s):
	var b=BASE+X*s*1.586+U*6.75-Z*.419
	var d=U+Z*.23
	for k in [[0.,.41,1.441,1.307,WALL],[.38,.579,1.38,1.318,GOLD],[.557,.79,1.292,1.23,NIGHT],
			[.781,2.917,1.218,1.104,CORAL],[2.897,3.012,1.137,1.123,GOLD],[2.994,3.82,1.125,1.116,WALL],
			[3.793,3.887,1.147,1.139,GOLD],[3.875,4.819,1.128,1.162,CHERRY],
			[4.811,5.25,1.173,1.212,SMOKE],[5.215,5.349,1.258,1.25,BRASS],[5.343,5.492,1.258,1.227,NIGHT]]:
		pole(b+d*k[0],b+d*k[1],k[2],k[3],k[4],20,false)
	var u=d.normalized()
	var f=X*s
	var v=X.cross(u)
	var lip=b+d*5.491
	orbit(lip,X*1.226,v*1.226,.827,GOLD,20)
	belt(lip-d*.342,d*.342,X*1.014,v*1.014,SMOKE,20)
	ellipse(lip-d*.342,X*1.015,v*1.015,Color("15212c"),20)
	for i in 20:
		var t=TAU*i/20.
		var r=(X*sin(t)+v*cos(t))
		if i%2==0:
			trim.pole(b+d*.783+r*1.211,b+d*2.967+r*1.107,.031,.031,ROSEWOOD,4,false)
		plane(lip-d*.427+r*1.198,(u.cross(r))*.089,u*.174,Color("111e2d"))
	var centre=b+d*3.396+f*1.159
	crest(centre,v,u,f,.406)
	for k in [-1,1]:
		var root=b+d*.722+v*1.23*k
		trim.pole(root,b+d*3.008+v*k*1.197,.046,.037,GOLD,5)
		trim.pole(root+U*.166,root+U*.292,.074,.079,NIGHT,5)
	# Long exhaust pipes against the white cap, outside the passenger deck.
	var q=BASE+U*6.756+Z*1.664+X*s*2.586
	trim.pole(q,q+U*2.928,.139,.129,IVORY,10)
	trim.pole(q+U*2.853,q+U*3.092,.198,.18,BAY,10)
	trim.pole(q+U*3.082,q+U*3.165,.216,.196,GOLD,10)
	trim.pole(q+U*3.15,q+U*3.222,.141,.119,NIGHT,10)

func _cowl(trim,s):
	var p=BASE+X*s*2.667+U*6.76-Z*1.893
	var d=(X*.532*s-Z).normalized()
	var a=p+U*.899
	var b=p+U*1.315+d*.329
	trim.pole(p,p+U*.16,.448,.331,OXIDE,12)
	trim.pole(p+U*.149,a,.269,.229,IVORY,10,false)
	trim.pole(a-U*.112,b,.262,.268,WALL,10)
	trim.pole(b-d*.083,b+d*.407,.248,.367,IVORY,10,false)
	trim.pole(b+d*.321,b+d*.491,.383,.443,GOLD,12)
	trim.pole(b+d*.486,b+d*.495,.362,.385,RUBY,12)
	trim.pole(b+d*.494,b+d*.504,.237,.238,WALNUT,12)

func _lamp(trim,s):
	var p=BASE+X*s*4.209+U*4.008-Z*2.802
	var tint=CORAL if s<0 else MINT
	trim.ferrule(p,[[0.,.155],[.18,.129,NIGHT],[.59,.064,GOLD],[.637,.167,DEEP],[.924,.187,tint],[1.02,.098,GOLD],[1.093,.0,NIGHT]],8)
	trim.ferrule(p+U*.632,[[.0,.184],[.033,.184,GOLD]],8)
	trim.pole(p+U*1.087,p+U*1.229,.091,.027,WALL,5)

func _antenna(trim):
	var p=BASE+U*6.727-Z*2.309
	trim.pole(p,p+U*.472,.427,.271,DEEP,10)
	trim.pole(p+U*.407,p+U*5.729,.166,.081,IVORY,9)
	for k in 2:
		var center=p+U*(3.121+k*1.941)
		var r=1.75-.658*k
		trim.pole(center-X*r,center+X*r,.068,.064,GOLD,6)
		for s in [-1,1]:
			var q=center+X*s*r
			trim.pole(center-U*.731,q,.025,.025,NIGHT,4,false)
			trim.pole(center+U*.491,q,.02,.02,NIGHT,4,false)
			trim.octa(q,Vector3(.081,.124,.081),LEMON)
	for i in 2:
		var q=p+U*(1.188+i*.979)
		trim.pole(q,q+U*.11,.482,.496,IVORY,10)
		trim.pole(q+U*.107,q+U*.369,.347,.306,OXIDE,10)
		trim.pole(q+U*.357,q+U*.488,.37,.414,GOLD,10)
	trim.octa(p+U*5.813,Vector3(.159,.242,.159),LUSTER)
