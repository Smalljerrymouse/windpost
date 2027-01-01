extends "res://alpine_mesh.gd"
## Varnished ash, copper sleeves, raised enamel seals and striped canvas.
const U=Vector3.UP
const X=Vector3.RIGHT
const Z=Vector3.BACK
const INK=Color("153951")
const TEAL=Color("148595")
const WAX=Color("cd4931")
const PEARL=Color("fff0cc")
const GOLD=Color("ffbb55")
const BRONZE=Color("b26c38")
const TIMBER=Color("9a532d")
const ICE=Color("73e4ed")
const KINDS=["219d9c","da7e16","4499bf","2b759a","7150a5","df5f46","1673a8","bd4233","ab526e","325375","4666c4"]

func _hoop(p:Vector3,axis:Vector3,r:float,thick:float,col:Color,n=12):
	var a=axis.cross(X if absf(axis.x)<.8 else Z).normalized()
	var b=axis.cross(a)
	var q=p+a*r
	for k in range(1,n+1):
		var t=k*TAU/n
		var h=p+(a*cos(t)+b*sin(t))*r
		pole(q,h,thick,thick,col,5,false)
		q=h

func _mail(q:Vector3,col:Color):
	box(q,Vector3(.49,.326,.106),INK)
	box(q-Z*.053,Vector3(.436,.273,.039),col)
	box(q-Z*.079,Vector3(.375,.222,.025),PEARL)
	for side in [-1.,1.]:
		pole(q+X*(side*.18)+U*.102-Z*.1,q-U*.023-Z*.1,.014,.014,BRONZE,5)
	pole(q-Z*.09,q-Z*.14,.052,.045,WAX,8)

func _peg(o:Vector3,k:int,coat:Color,origin:bool):
	var h=4.63 if k==1 else (2.42 if k==10 else 1.16)
	var cap=o+U*h
	pole(o-U*.73,cap,.094,.067,TIMBER,7)
	for i in 3:
		var centre=o+U*(.07+.127*i)
		pole(centre,centre+U*.115,.168-i*.02,.161-i*.02,[INK,coat,GOLD][i],8)
	pole(cap-U*.23,cap+U*.06,.093,.103,INK,8)
	pole(cap+U*.06,cap+U*.116,.136,.116,GOLD,8)
	stone(cap+U*.166,Vector3(.101,.127,.101),coat)
	if origin:
		_mail(o+U*.76,coat)
	if k==1:
		var mid=cap-U*.21
		pole(mid-X*.12,mid+X*.12,.201,.201,BRONZE,10)
		for t in [-1.,1.]:
			var pivot=mid+X*(t*.116)
			_hoop(pivot,X,.183,.034,GOLD)
			stone(pivot,Vector3(.095,.091,.091),INK)
	elif k==10:
		for i in 3:
			var end=cap+X*(.22+.25*i)-U*.12
			pole(end,end-U*(.28-i*.05),.022,.022,GOLD)
			pole(end-U*(.18-i*.05),end-U*(.54-i*.05),.065,.128,ICE if i%2 else PEARL,7)
		pole(cap-U*.12,cap-U*.12+X*.87,.055,.038,GOLD)
	else:
		for i in 3:
			var a=cap+Z*(.18*i)-U*(.18+.052*sin(i*2.))
			var b=cap+Z*(.18*(i+1))-U*(.18+.052*sin((i+1)*2.))
			quad(a,b,b-U*.17,a-U*.17,[coat,PEARL,WAX][i])

func anchor(s):
	var k=s.kind
	var coat=Color(KINDS[s.sender])
	var target=Vector3(0.,s.b.y-s.a.y,s.span)
	for stop in [false,true]:
		var o=target if stop else Vector3.ZERO
		var width=1.36 if k in [1,6,3] else 1.05
		# A cantilevered bracket keeps the upright seated on narrow lips.
		pole(o-U*.15,o-X*width-U*.18,.087,.075,INK)
		pole(o-U*.19,o-X*width+U*.37,.053,.044,BRONZE)
		if k in [0,4,6]:pole(o-U*.115,o+X*1.02-U*.066,.071,.073,INK)
		_peg(o-X*width,k,coat,not stop)
		# A shallow scalloped brass receiving plate around the real parcel trigger.
		if not stop or k in [1,8,9]:
			var p=o+U*.044
			pole(p-U*.14,p,.64,.603,BRONZE,12)
			disk(p+U*.004,.534,.534,coat,12)
			disk(p+U*.009,.38,.38,INK,12)
			for i in 8:
				var q=p+X.rotated(U,i*PI*.25)*.474
				stone(q,Vector3(.05,.018,.05),PEARL,5)
			_hoop(p+U*.028,U,.324,.024,GOLD)
			box(p+U*.03,Vector3(.33,.034,.205),PEARL)
			stone(p+U*.063,Vector3(.049,.03,.049),WAX)
		if k in [0,4,6]:
			var q=o+X*1.02
			pole(q-U*.47,q+U*.58,.099,.083,TIMBER)
			pole(q+U*.48,q+U*.58,.11,.12,GOLD)
		if k==1:
			var q=o+U*4.42
			pole(q-X*1.45,q+X*.3,.079,.083,INK)
			pole(q-X*1.36-U*.68,q-X*.57,.055,.066,BRONZE)
	if k in [1,6]:
		var last=Vector3.ZERO
		var origin=U*4.42 if k==1 else X*1.02+U*.56
		for i in 15:
			var t=i/14.
			var here=origin+target*t-U*(.104*sin(t*PI))
			if i:pole(last,here,.03,.03,INK,5,false)
			last=here
	if k==10:
		for o in [Vector3.ZERO,target]:
			for k1 in 11:
				var t=(k1-5)*PI/11.
				var a=o+Vector3(sin(t)*1.78,1.42+cos(t)*1.79,0.)
				var b=o+Vector3(sin(t+.26)*1.78,1.42+cos(t+.26)*1.79,0.)
				pole(a,b,.072,.049,coat if k1%2 else PEARL)
				stone(a,Vector3(.081,.104,.101),GOLD)

func plank(night:bool):
	box(-U*.075,Vector3(1.754,.147,.959),Color("53668d") if night else Color("cb8955"))
	for t in [-1.,1.]:
		var q=X*(.768*t)
		box(q-U*.009,Vector3(.108,.055,.93),ICE if night else TEAL)
		box(q-U*.168,Vector3(.116,.096,1.05),INK)
		pole(q,q+U*.033,.037,.029,GOLD if not night else PEARL,7)
		box(q*.47-U*.005,Vector3(.42,.016,.039),BRONZE)
		box(q*.81+U*.002,Vector3(.036,.032,.83),GOLD if not night else ICE)

func _canvas(p:Vector3,r:float,coat:Color,drop:float):
	var top=p+U*.59
	for i in 16:
		var col=coat if i%4<2 else PEARL
		var x=X.rotated(U,i*PI/8.)
		var y=x.rotated(U,PI/8.)
		var a=p+x*r
		var b=p+y*r
		var c=p+(x+y).normalized()*r*.96-U*drop
		wash(a,b,top,col*.81,col,col.lightened(.14))
		tri(a,b,c,col.darkened(.15))
		pole(top,a,.018,.028,BRONZE,5)
		stone(c,Vector3(.045,.086,.045),GOLD,5)
	stone(top,Vector3(.12,.182,.12),GOLD)

func _whale():
	pole(-U*.25,-U*.068,1.14,1.22,INK,14)
	pole(-U*.068,Vector3.ZERO,1.22,1.21,GOLD,14)
	disk(U*.004,1.12,1.12,TEAL,14)
	_hoop(U*.011,U,.9,.024,PEARL)
	_hoop(U*.025,U,1.166,.032,BRONZE)
	for i in 8:
		var a=X.rotated(U,i*PI/4.)
		var b=U.cross(a)
		tri(a*.862+U*.021,b*.171+U*.021,-b*.171+U*.021,GOLD if i%2==0 else PEARL)
	pole(U*.021,U*.039,.21,.19,WAX,9)

func mechanism(k:int):
	if k==-2:
		pole(Vector3.ZERO,U,.026,.026,INK,6)
	elif k==3:
		_whale()
	elif k==7:
		_canvas(U*2.85,1.81,Color("ce5e35"),.275)
		for i in [-1.,1.]:
			pole(X*1.73*i-U*.47,X*1.73*i+U*2.89,.054,.036,BRONZE,7)
	elif k in [1,6]:
		var coat=TEAL if k==6 else Color("dc9335")
		pole(-U*.48,-U*.18,.86,1.2,INK,12)
		pole(-U*.18,-U*.04,1.2,1.212,coat,12)
		pole(-U*.041,Vector3.ZERO,1.199,1.19,PEARL,12)
		disk(U*.008,1.095,1.095,TIMBER,12)
		for i in range(-4,5):
			var length_=sqrt(1.118-i*i*.049)
			box(Vector3(i*.221,.01,0),Vector3(.207,.031,2.*length_),Color("d79958") if i%2 else Color("bd7946"))
		_hoop(U*.026,U,1.132,.037,coat)
		if k==1:
			for t in [-1.,1.]:
				pole(X*t*1.16,X*t*1.036+U*1.857,.055,.05,BRONZE)
				pole(X*t*1.036+U*1.85,U*2.46,.029,.039,INK)
			_canvas(U*1.96,1.13,coat,.12)
		else:
			for i in 12:
				var q=X.rotated(U,i*PI/6.)*1.112-U*.304
				stone(q,Vector3(.183,.177,.189),WAX if i%2 else PEARL,8)
	elif k==8:
		pole(-U*.92,-U*.284,.14,.234,Color("c5948b"),8)
		pole(-U*.325,-U*.143,.21,.843,PEARL,15)
		pole(-U*.148,Vector3.ZERO,.842,.695,Color("b83c55"),15)
		disk(U*.005,.615,.615,Color("e2645e"),14)
		for i in 9:
			var q=X.rotated(U,i*TAU/9.)*(.29 if i%2 else .498)
			disk(q+U*.013,.084,.074,PEARL,7)
	elif k==9:
		pole(-U*.603,-U*.11,.61,.914,Color("273953"),8)
		pole(-U*.12,Vector3.ZERO,.923,.877,Color("6196ad"),8)
		disk(U*.009,.778,.778,INK,8)
		for i in 6:
			var q=X.rotated(U,i*PI/3.)
			pole(q*.35,q*.79,.036,.022,ICE,5)
			stone(q*.624-U*.241,Vector3(.279,.082,.28),TEAL,6)
	elif k==10:
		for i in range(-1,2):
			var b=Vector3(i*.46,.1*i,0.)
			tri(b-X*.068,b+X*.068,b+Z*(.46+i*.075),ICE)
