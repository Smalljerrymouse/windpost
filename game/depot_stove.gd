extends RefCounted
## A field kitchen and storm light. All fittings are baked into the caller's
## vertex-colour batch so they use its distance cull, daylight, fog and wear.
const X=Vector3.RIGHT
const U=Vector3.UP
const Z=Vector3.BACK
const IRON=Color("283444")
const OXIDE=Color("754332")
const COPPER=Color("ca7d3d")
const BRASS=Color("f7bd62")
const CREAM=Color("fff1c7")
const WALNUT=Color("895039")
const CHAR=Color("3d2a2b")
const JADE=Color("145866")

# Turn sections of sheet metal, fired clay and glass around a common axis.
# A row holds radius, height, then the colours on either edge of its band.
# Adjacent bands can break colour sharply without opening seams. The pole
# caps each have only one triangle per side, even at the lowest resolution.
static func _turn(m,p:Vector3,n:int,profile:Array):
	var d=X
	for i in n:
		var theta=TAU*(i+1)/n
		var e=X*cos(theta)+Z*sin(theta) if i+1<n else X
		var normal=(d+e).normalized()
		var light=normal.dot(Vector3(.74,0,.47))
		var shine=pow(maxf(0.,normal.dot(Vector3(.3827,0,.9239))),20.)
		for j in range(profile.size()-1):
			var row=profile[j]
			var next=profile[j+1]
			var lo:float=row[0]
			var hi:float=next[0]
			var a=p+U*row[1]
			var b=p+U*next[1]
			var slope=Vector2(next[1]-row[1],lo-hi).normalized()
			var coat=.854+.204*light*slope.x+.155*slope.y
			var reflection:float=row[4] if row.size()>4 else .05
			var glint=Color(.66,.91,1.,0.)*shine*reflection
			var c:Color=row[2]
			var f:Color=row[3] if row.size()>3 else c
			var ca=c*coat+glint*.44
			var cb=f*coat+glint
			if lo==0.:
				m.wash(a,b+e*hi,b+d*hi,ca,cb,cb)
			elif hi==0.:
				m.wash(a+d*lo,a+e*lo,b,ca,ca,cb)
			else:
				m.band(a+d*lo,a+e*lo,b+e*hi,b+d*hi,ca,cb)
		d=e

static func hearth(m,fire:Vector3,accent:Color,level:int):
	var n:int=[8,10,13,16][level]
	var wall=Color("117188").lerp(accent,.26)
	var lid=Color("50b9bc").lerp(accent,.46)
	var shade=JADE.lerp(accent,.17)
	var lip=Color("e5e0b8")
	# Three forged legs; warm ferrules pick up light from the fire below.
	for j in 3:
		var t=TAU*j/3-PI*.5
		var d=X*cos(t)+Z*sin(t)
		var a=fire+d*.471-U*.022
		var b=fire+d*.207+U*.64
		var leg=b-a
		m.pole(a,b,.041,.032,IRON.lerp(OXIDE,.31),4 if not level else 6,false)
		if level>0:
			m.pole(a+leg*.65,a+leg*.736,.043,.042,COPPER,5,true)
			m.pole(a+leg*.892,a+leg*.974,.044,.047,IRON,5,false)
		if level>1:
			var q=fire+d*.288+U*.577
			m.pole(a+leg*.824,q,.022,.018,OXIDE,5,false)
			m.pole(q,q+U*.098,.018,.018,IRON,5,true)
			m.pole(q-d*.01+U*.034,q+d*.023+U*.034,.014,.012,BRASS,5,true)
	for s in [-1,1]:
		for k in [-1,1]:
			var d=Vector3(.32,0,.25*s)*k
			var foot=fire+d*.79+U*.182
			var hot=fire+d*.34+U*.194
			m.pole(foot,hot,.022,.038,Color("ff6a37"),4,false,.23)
	if level>1:
		m.pole(fire+U*.552,fire+U*.587,.268,.275,IRON,12,false)
		m.pole(fire+U*.581,fire+U*.607,.273,.24,OXIDE,12,false)
	# A soot-stained, rolled foot; enamel shoulders and a domed locking lid.
	var shell=[
		[0.,.603,Color("b33d21"),CHAR],
		[.226,.603,IRON,OXIDE],
		[.294,.671,shade,wall,.18]
	]
	if level>0:
		shell[1]=[.226,.603,CHAR,IRON]
		shell.insert(2,[.266,.621,IRON,Color("53333a")])
		shell.append([.308,.705,wall*.84,wall*1.24,.23])
	if level>1:
		shell.append([.319,.841,lip,CREAM])
		shell.append([.32,.853,wall,wall*.76,.15])
	shell.append_array([
		[.322,.875,IRON,shade],
		[.337,.888,lip,CREAM,.16],
		[.337,.919,shade,wall,.16]
	])
	if level>1:
		shell.append([.329,.935,wall*.92,lid,.21])
		shell.append([.285,.947,lid*.89,lid*1.05,.17])
		shell.append([.274,.957,lid*.85,lid*1.1,.25])
	if level>0:
		shell.append([.205,.986,lid,lid*1.14,.12])
	shell.append_array([[.082,1.003,IRON,JADE],[0.,1.003]])
	_turn(m,fire,n,shell)
	var cap=[
		[.075,1.001,OXIDE,COPPER],
		[.045,1.031,COPPER,BRASS],
		[.078,1.069,BRASS,CREAM],
		[0.,1.088]
	]
	if level>0:
		cap.insert(1,[.062,1.015,IRON,OXIDE])
		cap.insert(3,[.079,1.046,COPPER,BRASS,.14])
	if level>1:cap.insert(5,[.054,1.084,COPPER,BRASS])
	_turn(m,fire,5+level*2,cap)
	for side in [-1,1]:
		var arm=X*side
		var handle=fire+arm*.416+U*.836
		for k in [-1,1]:
			var along=Z*k
			var root=fire+arm*.298+U*.782+along*.079
			var end=handle+along*.079
			m.pole(root,end,.027,.021,IRON,4+level,false)
			if level>0:
				m.pole(handle+along*.064,handle+along*.09,.04,.043,COPPER,5+level,true)
			if level>1:
				m.pole(root+arm*.008,root+arm*.035,.031,.027,BRASS,5,true)
		m.pole(handle-Z*.107,handle+Z*.107,.037,.037,Color("b26434"),4+level,true)
		if level>0:
			m.pole(handle-Z*.103,handle-Z*.109,.033,.027,WALNUT,5+level,true)
		if level>1:
			for k in [-1,1]:
				m.pole(handle+Z*(k*.049),handle+Z*(k*.036),.038,.039,CHAR,4+level,false)
		if level>0:_seal(m,fire,side,level)
	if level==3:
		# A single low steam whistle. Its dark inset is recessed inside the lip.
		var at=fire+Vector3(.133,0.,-.083)
		_turn(m,at,7,[[.041,.981,JADE,COPPER],[.032,1.014,COPPER,BRASS],[.032,1.027,BRASS,CREAM],[.019,1.027,IRON,CHAR],[.019,1.014,CHAR],[0.,1.014]])

static func _seal(m,fire:Vector3,side:int,level:int):
	# Winged post seal riveted to the belly, wrapping the front and back.
	var out=Z*side
	var hub=fire+out*(.31 if level==1 else .317)+U*.768
	for k in [-1,1]:
		var a=X*k
		var knee=hub+a*.082-out*.007
		var tip=hub+a*.133-out*.026
		m.band(hub+U*.009,knee+U*.013,tip+U*.044,hub+U*.032,Color("d8be92"),CREAM)
		m.wash(hub-U*.025,knee-U*.014,hub,Color("cba577"),CREAM,CREAM)
	m.pole(hub-out*.036,hub+out*.019,.047,.042,COPPER,7,true)
	if level>1:m.pole(hub+out*.018,hub+out*.026,.033,.024,BRASS,7,true)
	if level==3:
		# A few broken chips along the exposed enamel edge.
		for j in 4:
			var angle=.626+j*.083
			var d=out*cos(angle)-X*sin(angle)
			var tangent=d.cross(U)
			var q=fire+d*.318+U*(.826-j*.005)
			m.wash(q-tangent*.012-d*.012,q+tangent*.019,q+U*(.009+.006*sin(j*3.8)),Color("b3a290"),CHAR,OXIDE)

static func lamp(m,p:Vector3,level:int):
	var n:int=[6,8,10,11][level]
	var cap=Color("23455a")
	var center=p+X*.21
	var post=p+U*.807
	var tip=post+X*.291
	m.pole(p-U*.018,post+U*.042,.043,.036,WALNUT,5+level,true)
	m.pole(post-X*.032,tip,.036,.031,WALNUT,5+level,true)
	m.pole(center+U*.746,center+U*.798,.013,.016,COPPER,4,false)
	if level>0:
		m.pole(p-U*.031,p+U*.144,.057,.05,IRON,6,true)
		m.pole(p+U*.118,p+U*.148,.054,.055,COPPER,6,true)
		m.pole(post-U*.147,post+X*.126,.018,.016,OXIDE,5,false)
		m.pole(tip-X*.033,tip+X*.007,.034,.036,BRASS,6,true)
		m.pole(post-U*.041,post+U*.04,.055,.051,IRON,6,true)
	if level>1:
		m.pole(post-Z*.048,post+Z*.055,.016,.016,BRASS,6,true)
		for i in 3:
			var a=post-U*(.053+i*.015)
			m.pole(a,a-U*.011,.043,.043,Color("ebb362"),7,false)
		m.pole(tip-X*.112,tip-X*.051,.036,.038,IRON,6,true)
		for k in [-1,1]:
			var near=center+X*k*.028+U*.754
			m.pole(near,center+U*.787,.009,.009,BRASS,4,false)
	if level==3:
		# Staggered checks in the face of the post, polished ends at the top.
		for j in 3:
			var side=Vector3(sin(j*2.3),0,cos(j*2.3))
			var q=p+side*.042+U*(.192+.067*j)
			m.wash(q-side.cross(U)*.006-side*.003,q+side.cross(U)*.005,q+U*(.106+j*.037),CHAR,Color("cb7643"),WALNUT)
		m.pole(post+U*.037,post+U*.07,.047,.023,COPPER,7,true)
	# Warm glass bell cradled by ribs, with a rolled brass oil reservoir
	# below and a blackened rain hood above. Keep the wick at y=.60.
	var orange=Color("ee651c")
	var flame=Color("ffe697")
	var glass=[
		[0.,.457,IRON],
		[.091,.457,IRON,cap],
		[.108,.489,COPPER,BRASS],
		[.096,.511,orange,flame,0.],
		[.088,.599,Color("fffada"),Color("ffa02e"),.04],
		[.076,.682,IRON,BRASS],
		[.125,.69,cap,Color("3f6772"),.12],
		[.04,.744,COPPER,BRASS],
		[0.,.759]
	]
	if level>0:
		glass.insert(2,[.109,.467,cap,IRON])
		glass.insert(5,[.078,.525,Color("ffb438"),Color("fffada"),.09])
		glass.insert(7,[.086,.646,flame,orange,.14])
	if level>1:
		glass.insert(9,[.122,.677,OXIDE,COPPER])
		glass.insert(11,[.082,.727,cap,IRON,.17])
		glass.insert(12,[.062,.731,IRON,cap,.13])
		glass.insert(13,[.051,.737,BRASS,COPPER])
	_turn(m,center,n,glass)
	var bars=4 if level<2 else 6
	for i in bars:
		var angle=TAU*i/bars+PI/bars
		var d=X*cos(angle)+Z*sin(angle)
		var a=center+d*.097+U*.502
		var b=center+d*.093+U*.686
		m.pole(a,b,.01,.008,IRON,3 if not level else 4,false)
		if level>1:m.pole(a-U*.011,a+U*.024,.013,.011,COPPER,4,true)
		if level==3:
			var crown=center+d*.054+U*.731
			m.pole(crown,crown+U*.014,.009,.0,IRON,4,false)
