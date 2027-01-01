extends "res://packet_craft.gd"
## A barrel vault on the eight existing feet. The two end walls have a
## clear central arch, long glass fans and a clock facing both directions.
const AZURE=Color(.23,.74,.85,.25)
const MILK_GLASS=Color(.87,.98,.91,.36)
const SEA_GLASS=Color(.15,.691,.701,.48)
const HONEY=Color(.97,.666,.291,.64)
const LEAD=Color("385867")

func build(trim,glass):
	for s in [-1,1]:
		for z in [-6.,-2.,2.,6.]:
			_column(Vector3(s*9.4,0,z),trim)
			if s==1 and absf(z)<3.:
				var p=Vector3(0,5.25,z)
				hoop(p,X*9.4,U*3.75,.126,IVORY,24,0.,PI)
				trim.hoop(p-U*.136,X*9.4,U*3.75,.039,GOLD,24,0.,PI)
		_side(s,trim,glass)
		_front(s,trim,glass)
	_roof(trim,glass)

func _column(p,trim):
	ferrule(p,[[0.,.413],[.133,.421,NIGHT],[.179,.397,GOLD],[.46,.355,DEEP],[.565,.387,GOLD],[.737,.299,LEMON],[2.72,.251,IVORY],[2.811,.293,GOLD],[2.906,.287,OXIDE],[3.215,.285,NIGHT],[3.497,.371,GOLD],[4.654,.285,DEEP],[4.756,.363,GOLD],[5.173,.59,IVORY],[5.277,.59,GOLD]],10)
	for j in 5:
		var a=TAU*j/5.
		var d=Vector3(cos(a),0,sin(a))
		trim.pole(p+U*.706+d*.306,p+U*2.719+d*.254,.018,.015,BRASS,4,false)
		trim.diamond(p+U*3.049+d*.291,d.cross(U)*.072,U*.111,LEMON)
	trim.box(p+U*5.21,Vector3(.854,.129,.879),NIGHT)

func _side(s,trim,glass):
	var ref=X*s*9.4
	var back=X*s
	var f=-back
	box(ref+U*5.034,Vector3(.46,.356,12.94),DEEP)
	box(ref+U*4.799,Vector3(.514,.115,12.841),GOLD)
	for k in range(-1,2):
		var p=ref+Z*(4*k)
		var q=p+U*2.929
		glass.band(q-Z*1.89,q+Z*1.89,q+Z*1.89+U*1.827,q-Z*1.89+U*1.827,Color(.38,.87,.864,.087),Color(.36,.747,.841,.292))
		trim.pole(q-Z*1.83,q+Z*1.83,.065,.065,ROSEWOOD,7,false)
		var a=p+U*3.05
		trim.hoop(a,Z*1.9,U*1.412,.079,GOLD,12,0.,PI)
		for j in 8:
			var ang=PI*j/8
			var t1=a+Z*1.9*cos(ang)+U*1.412*sin(ang)
			var t2=a+Z*1.9*cos(ang+PI/8)+U*1.412*sin(ang+PI/8)
			var mid=p+U*4.812+Z*1.92*(1.-j*.25)
			glass.quad(t1,t2,mid-Z*.48,mid,SEA_GLASS if j%2==0 else MILK_GLASS)
			trim.pole(t1,mid,.027,.023,LEAD,4,false)
		for d in [-1,1]:
			var u=q+Z*1.899*d
			trim.pole(u,u+U*.338,.069,.069,OXIDE)
			var h=p+Z*2.*d+f*.195
			_curtain(h,-Z*d,f,trim)
		var ray=ref+U*5.19+Z*(k*4)
		trim.sweep(ray+f*1.759+U*.001,ray+f*1.51-U*.041,ray+f*.565-U*.242,ray+f*.12-U*1.081,.058,GOLD,7)
		trim.pole(ray+f*.126,ray+f*1.759,.064,.046,GOLD,5,false)
		trim.pole(ray+f*1.32-U*.499,ray+f*1.32,.031,.025,GOLD,4,false)
		if k!=0:trim.drop_light(ray+f*1.32-U*.473,1.01)

func _curtain(p,d,f,trim):
	# Heavy canvas gathered behind each column, well above head height.
	for i in 6:
		var v=float(i)/6.
		var w=v+1./6.
		var a=p+d*(.184+.906*v)+f*.071*(i%2)+U*4.87
		var b=p+d*(.184+.906*w)+f*.071*((i+1)%2)+U*4.87
		var q=p+U*3.245+d*.058
		var c=q+d*.239*v+f*(.044+.038*(i%2))
		var e=q+d*.239*w+f*(.044+.038*((i+1)%2))
		var tone=[RUBY,CORAL,CHERRY][i%3]
		band(c,e,b,a,tone*.794,tone)
		band(c-U*(.178+.18*v),e-U*(.178+.18*w),e,c,tone,tone*.68)
	trim.pole(p+U*3.274,p+U*3.274+d*.33+f*.08,.041,.041,GOLD,5)
	trim.octa(p+U*3.156+d*.33+f*.08,Vector3(.055,.127,.055),LEMON)

func _arch(s,t):
	return Vector3(9.36*cos(t),3.37+2.23*sin(t),6.13*s)

func _front(s,trim,glass):
	var f=Z*s
	var c=Vector3(0,5.25,6.13*s)
	var inside=Color("1d5362")
	for i in 28:
		var a=PI*i/28
		var b=a+PI/28
		var l=_arch(s,a)
		var r=_arch(s,b)
		var h=c+X*9.42*cos(a)+U*3.75*sin(a)
		var k=c+X*9.42*cos(b)+U*3.75*sin(b)
		var o=U*.306
		# Deep soffit with a continuous walnut underside.
		band(l-f*.277,r-f*.277,r-f*.277+o,l-f*.277+o,NIGHT,inside)
		band(l+f*.158,r+f*.158,r+f*.158+o,l+f*.158+o,OXIDE,DEEP)
		quad(l-f*.277,r-f*.277,r+f*.158,l+f*.158,LACQUER)
		quad(l-f*.277+o,r-f*.277+o,r+f*.158+o,l+f*.158+o,IVORY)
		for rail in [f*.158,-f*.277]:
			trim.pole(l+rail,r+rail,.049,.049,GOLD,5,false)
			trim.pole(l+rail+o,r+rail+o,.035,.035,LEMON,4,false)
		trim.diamond((l+r)*.5-f*.285+o*.5,X*.096+U*(r.y-l.y)*.081,U*.103,LEMON)
		pole(h,k,.152,.152,IVORY,6,false)
		var apex=(h+k)*.5-U*.368
		var foot=(l+r)*.5+o+U*.491
		var low=l+o
		var low2=r+o
		var near_middle=absf(14.-(i+.5))
		if near_middle<9.:
			# The fan is built of four differently coloured pieces, with lead cames.
			glass.tri(low,foot,apex,SEA_GLASS)
			glass.tri(foot,low2,apex,SEA_GLASS)
			glass.tri(h,apex,k,HONEY if i%3==1 else MILK_GLASS)
			glass.tri(low,h,apex,AZURE if i%2 else MILK_GLASS)
			glass.tri(low2,apex,k,AZURE if i%2 else SEA_GLASS)
			glass.tri(low,foot,low2,HONEY)
			for pair in [[foot,low],[foot,low2],[apex,h],[apex,k],[apex,low],[apex,low2]]:
				trim.pole(pair[0],pair[1],.018,.018,LEAD,4,false)
		else:
			glass.quad(low,low2,k,h,SEA_GLASS if i%2 else AZURE)
		trim.pole(low,h,.044,.044,LEAD,4,false)
		if i%2:trim.pole(low+f*.02,h+f*.02,.025,.025,GOLD,4,false)
	for j in [-1,1]:
		_swag(s,j,trim)
		var t=Vector3(6.218*j,4.256,5.481*s)
		trim.pole(t,t+U*.814+Z*.384*s,.034,.034,LEMON,4,false)
		trim.pole(t-U*.046,t+U*.063,.096,.091,DEEP,7)
		trim.drop_light(t,1.039)
		var bracket=Vector3(9.36*j,3.143,6.03*s)
		trim.sweep(bracket-X*j*.163,bracket-X*j*1.131,bracket-X*j*1.454+U*1.46,t,.049,GOLD,10)
	# Double sided, readable from the well and from the forward landing.
	var origin=Vector3(0,4.632 if s<0 else 6.349,6.068*s)
	var first_vertex=trim.vertices.size()
	if s<0:
		trim.box(origin+U*1.016,Vector3(.266,1.081,.246),DEEP)
		for j in [-1,1]:
			trim.pole(origin+X*.319*j+U*.586,origin+X*.805*j+U*1.423,.055,.055,BRASS,5,false)
		trim.pole(origin+U*.836,origin+U*1.015,.165,.234,GOLD,8)
	trim.pole(origin-f*.312,origin+f*.294,.751,.751,NIGHT,32)
	for d in [-1,1]:
		var front=f*d
		var q=origin+front*(.339 if d==1 else .382)
		trim.pole(q-front*.112,q,.786,.723,GOLD,32)
		for j in [-1,1]:trim.feather(q+X*j*.555,X*j,U,front,1.047 if s<0 else .838)
		if d==1:
			trim.crest(q+front*.006,X,U,front,.675)
		else:
			_clock(q+front*.006,front,trim)

	# Hang the clock clear of the title shot but fully inside the
	# first-person view. Its brass crown closes the join in the swags.
	if s<0:
		for i in range(first_vertex,trim.vertices.size()):
			trim.vertices[i]=origin+(trim.vertices[i]-origin)*.648
		trim.box(origin+U*.691,Vector3(.939,1.022,.201),DEEP)
		for j in [-1,1]:
			var leaf=origin+Z*j*.116+U*.314
			trim.diamond(leaf,X*.421,U*.582,LEMON)
			trim.diamond(leaf+Z*j*.009,X*.36,U*.512,OXIDE)
			trim.diamond(leaf+Z*j*.016+U*.331,X*.069,U*.099,LEMON)

func _clock(p,f,trim):
	trim.ellipse(p,X*.668,U*.668,VELLUM,32)
	trim.orbit(p+f*.013,X*.655,U*.655,.892,NIGHT,32)
	for i in 12:
		var d=Vector3(cos(i*TAU/12.),sin(i*TAU/12.),0.)
		var t=p+f*.017+d*.504
		trim.diamond(t,d.cross(f)*(.046 if i%3==0 else .033),d*.092,CHERRY if i%3==0 else DEEP)
	trim.orbit(p+f*.011,X*.348,U*.348,.967,GOLD,24)
	trim.pole(p+f*.04,p+f*.04+Vector3(.397*f.z,.274,0),.041,.019,NIGHT,5)
	trim.pole(p+f*.04,p+f*.04+Vector3(-.308*f.z,.23,0),.058,.022,NIGHT,5)
	trim.pole(p+f*.046,p+f*.046-X*.059+U*.49,.016,.013,CORAL,4)
	trim.pole(p+f*.013,p+f*.082,.095,.082,GOLD,12)

func _swag(s,j,trim):
	# Two cloth panels follow a common catenary. The hard brass hem and
	# turned-back corners throw the shadow, not a second transparent layer.
	var center=Vector3(0,0,6.11*s)
	var d=X*j
	var f=-Z*s
	var old=[]
	for i in range(25):
		var t=i/24.
		var x=.44+t*8.518
		var y=5.62-.554*t-1.096*sin(PI*t)-(.901*pow(1.-t,1.18) if s<0 else 0.)
		var target=Vector3(x*j,5.804-.89*t*t,center.z)+f*.23
		var tip=center+d*x+U*y+f*(.394+.044*sin(t*TAU*4.))
		var line=[]
		for k in 6:
			var w=float(k)/5.
			line.append(target.lerp(tip,w)+f*(.085*sin(w*TAU*2.75)*sin(t*PI)))
		if i:
			for k in 5:
				var c=[NIGHT,OXIDE,DEEP,BAY,DEEP][k]
				band(old[k+1],line[k+1],line[k],old[k],c*.832,c)
			trim.pole(old[5],tip,.041,.041,LEMON,4,false)
			var hem=U*.096+f*.013
			trim.pole(old[5]+hem,tip+hem,.021,.021,GOLD,4,false)
			if i%3==0 and i<23:
				var top=tip-U*.138
				trim.pole(tip,top,.021,.022,BRASS,4,false)
				trim.gem(top-U*.02,X*.062,U*.109,f*.05,LEMON)
		old=line
	# Overlapping ribbon tails tie the end to the column.
	var pin=center+d*8.305+U*4.696+f*.473
	for k in 2:
		var q=pin+d*(.132*k)+f*.057*k
		var b=q+d*(.172+.565*k)-U*(1.511-.286*k)
		band(b-d*.218,b+d*.218,q+d*.153,q-d*.173,RUBY,ROSE)
		triangle_tail(q,b,d,f)
	trim.pole(pin-f*.192,pin+f*.232,.294,.281,GOLD,12)
	trim.ellipse(pin+f*.239,X*.212,U*.212,RUBY,12)
	trim.rosette(pin+f*.257,X*.182,U*.182,[LEMON,MILK],8)
	# The gilt wing and droplet sit over the folds, below the clock.
	trim.pole(pin+f*.149,pin-f*.364,.083,.086,GOLD,6,false)

func triangle_tail(q,b,d,f):
	for s in [-1,1]:
		tri(b,b+d*.218*s,b+d*.218*s-U*.232,CORAL)
		pole(q+d*.141*s+f*.021,b+d*.19*s-U*.132+f*.021,.014,.015,LEMON,4,false)

func _roof(trim,glass):
	var length=Z*6.172
	var p=U*5.25
	for j in 24:
		var t=PI*j/24
		var t2=t+PI/24
		var a=p+X*9.4*cos(t)+U*3.75*sin(t)
		var b=p+X*9.4*cos(t2)+U*3.75*sin(t2)
		var c=[SEA_GLASS,AZURE,MILK_GLASS,AZURE,AZURE,AZURE][j%6]
		if j in [0,23,11,12]: c=HONEY if j in [0,23] else MILK_GLASS
		glass.band(a-length,b-length,b+length,a+length,c,Color(c.r,c.g,c.b,c.a*.762))
		if j in [0,6,12,18]:pole(a-length,a+length,.089,.089,IVORY,6,false)
		else:trim.pole(a-length,a+length,.037,.037,LEAD,4,false)
	# A long ventilating lantern with a shallow copper spire.
	box(U*8.896,Vector3(1.723,.149,12.214),DEEP)
	for j in 6:
		var k=Vector3(0.,8.819,-5.+j*2.)
		trim.plane(k,X*.692,Z*.873,OXIDE)
		trim.diamond(k-U*.009,X*.464,Z*.766,GOLD)
		trim.diamond(k-U*.013,X*.387,Z*.662,DEEP)
		trim.rosette(k-U*.016,X*.211,Z*.347,[VELLUM,GOLD],8)
	cornice(U*9.,[[.012,1.94,.166,12.594,.329,NIGHT],[.119,1.575,.155,12.052,.357,GOLD],[.254,1.436,.237,11.705,.383,OXIDE],[.388,.773,.134,11.399,.331,MINT]])
	for s in [-1,1]:
		var q=Vector3(0,9.12,5.501*s)
		pole(q,q+U*.612,.186,.043,GOLD,8)
		octa(q+U*.655,Vector3(.112,.218,.112),LEMON)
	ferrule(p+U*4.021,[[0.,1.062],[.176,.899,NIGHT],[.28,.86,GOLD],[.604,.461,MINT],[.769,.291,DEEP],[1.59,.016,BRASS]],12)
	octa(p+U*5.548,Vector3(.148,.218,.148),LEMON)

func chandelier():
	# A ribbed opal lantern, seen mostly from below. Airmail charms and
	# turquoise pendants hang on two brass rings about its spindle.
	ferrule(U*4.685,[[0.,.049],[.207,.133,GOLD],[.356,.238,NIGHT],
		[.563,.611,LUSTER],[.642,.632,LEMON],[.703,.581,DEEP],
		[1.312,.764,LUSTER],[1.392,.842,GOLD],[1.475,.82,NIGHT],
		[1.553,.664,GOLD],[1.933,.423,LUSTER],[2.006,.44,BRASS],
		[2.276,.165,OXIDE],[2.44,.192,GOLD],[2.521,.068,NIGHT],
		[3.875,.069,BRASS],[4.072,.449,DEEP],[4.192,.515,LEMON]],16)
	octa(U*4.631,Vector3(.166,.293,.166),JADE)
	for i in 8:
		var d=Vector3(cos(i*PI*.25),0,sin(i*PI*.25))
		var p=U*5.368+d*.591
		var q=U*6.001+d*.773
		pole(p,q,.033,.026,GOLD,4,false)
		pole(U*6.207+d*.691,U*6.622+d*.411,.031,.022,GOLD,4,false)
		pole(U*5.027+d*.212,U*5.256+d*.613,.029,.025,OXIDE,4,false)
	for j in 2:
		var r=2.062-j*.712
		var pos=U*(6.628-.774*j)
		ferrule(pos,[[-.151,r-.029],[-.096,r+.047,GOLD],[-.011,r+.044,OXIDE],
			[.083,r+.043,LUSTER],[.124,r+.066,GOLD],[.168,r+.014,LEMON]],24)
		orbit(pos-U*.151,X*(r-.029),Z*(r-.029),.937,LEMON,24)
		belt(pos-U*.151,U*.32,X*(r-.142),Z*(r-.142),GOLD,24)
		orbit(pos+U*.168,X*(r+.014),Z*(r+.014),.934,DEEP,24)
		for i in 12:
			var t=(i+j*.5)*PI/6.
			var d=Vector3(cos(t),0,sin(t))
			var tangent=d.cross(U)
			var ring=pos+d*(r-.084)
			var q=ring-U*(.418-.049*j)
			pole(ring-U*.148,q,.018,.014,GOLD,4,false)
			var col=JADE if (i+j)%2 else LUSTER
			if i%2==0 and not j:
				envelope(q,tangent*.142,U*.106,d*.521)
				envelope(q-d*.001,-tangent*.142,U*.106,-d*.521)
			else:
				octa(q-U*.087,Vector3(.092,.191,.092),col)
			if i%3==0:
				pole(ring+U*.13,U*(8.642-j*1.592),.029,.023,GOLD,4,false)
				pole(ring, pos+d*(.37+j*.231),.035,.031,GOLD,4,false)
