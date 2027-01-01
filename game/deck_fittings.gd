extends "res://deck_art.gd"
## The fittings use the same centres and extents as the promenade collision data.
const PEARL=Color("ffebcc")
const SHERRY=Color("ac4139")
const TAN=Color("bd744b")
const MOCHA=Color("80462e")
const CANVAS=Color("efe1c4")
const AZURE=Color("24668b")
const MARBLE=Color("e9e5d4")

func lamp(p:Vector3):
	pole(p,p+U*.17,.194,.162,INK,7)
	pole(p+U*.122,p+U*.31,.149,.097,BRASS,7)
	pole(p+U*.3,p+U*2.338,.079,.05,INK,7)
	pole(p+U*2.314,p+U*2.462,.095,.16,BRASS,7)
	pole(p+U*2.463,p+U*2.568,.206,.176,INK,7)
	pole(p+U*2.554,p+U*2.958,.152,.196,Color("ffea9a"),7)
	pole(p+U*2.94,p+U*3.122,.28,.065,INK,7)
	octa(p+U*3.126,Vector3(.059,.113,.059),BRASS)
	for i in 4:
		var d=Vector3(cos(i*PI*.5),0,sin(i*PI*.5))
		pole(p+U*2.557+d*.145,p+U*2.957+d*.196,.024,.024,BRASS,4,false)

func parasol(p:Vector3,index:int):
	var c=[ROSE,LAGOON,AZURE,SHERRY][index%4]
	pole(p,p+U*.118,.328,.28,INK,10)
	pole(p+U*.084,p+U*.237,.214,.069,BRASS,9)
	pole(p+U*.194,p+U*2.949,.049,.039,MOCHA,8)
	pole(p+U*1.799,p+U*1.943,.082,.082,IVORY,8)
	var top=p+U*2.938
	var r=1.93
	for i in 14:
		var a=i*TAU/14
		var b=(i+1)*TAU/14
		var p1=Vector3(cos(a),0,sin(a))
		var p2=Vector3(cos(b),0,sin(b))
		var f=p1*r-U*.678
		var g=p2*r-U*.678
		var j=p1*.963-U*.193
		var k=p2*.963-U*.193
		var tint=c if i%2==0 else PEARL
		tri(top,top+j,top+k,tint)
		band(top+j,top+k,top+g,top+f,tint*.926,tint*.795)
		var low=top+(f+g)*.51-U*.22
		tri(top+g,top+f,low,tint*.80)
		tri(top+f,top+f-U*.129,low,tint*.78)
		tri(top+g,top+g-U*.129,low,tint*.73)
		pole(top+f-U*.129,low,.019,.019,PEARL,4,false)
		pole(top+g-U*.129,low,.019,.019,PEARL,4,false)
		if i%2==0:
			pole(p+U*1.935,top+j,.027,.027,BRASS,4,false)
			pole(top+j-U*.017,top+f,.031,.023,MOCHA,4,false)
	pole(top-U*.05,top+U*.061,.168,.076,BRASS,9)
	octa(top+U*.083,Vector3(.103,.164,.103),RIM)

func lounger(p:Vector3,index:int):
	var d=X*signf(p.x)
	var c=[ROSE,LAGOON,AZURE,SHERRY][(index/2)%4]
	var start=p-d*1.09+U*.361
	var base=p+d*.425+U*.361
	var end=p+d*1.026+U*.907
	for s in [-1,1]:
		var q=Z*s*.394
		pole(start+q,base+q,.066,.073,MOCHA,5,false)
		pole(base+q,end+q,.073,.068,MOCHA,5)
		for sign_x in [-1,1]:
			var o=p+q+X*.657*sign_x
			pole(o+X*.044*sign_x,o+U*.355-X*.104*sign_x,.059,.061,WOOD,5)
	for seg in [[start,base],[base,end]]:
		var a=seg[0]
		var b=seg[1]
		for j in 9:
			var z=(float(j)-4.5)*.0855
			var u=Z*z
			var v=Z*(z+.0855)
			quad(a+u,a+v,b+v,b+u,c if j%2 else CANVAS)
		pole(a-Z*.391,a+Z*.391,.041,.041,MOCHA,5,false)
	pole(end-Z*.391,end+Z*.391,.052,.052,MOCHA,5,false)
	var pillow=end-d*.154-U*.062
	pole(pillow-Z*.309,pillow+Z*.309,.105,.105,PEARL,8)
	pole(pillow-Z*.307,pillow-Z*.311,.105,.105,PEARL,8)
	for s in [-1,1]: pole(pillow+Z*.202*s,pillow+Z*.238*s,.11,.11,c,8,false)

func sofa(p:Vector3):
	var side=signf(p.x)
	for s in [-1,1]:
		for t in [-1,1]:
			var q=p+X*s*.34+Z*t*1.012
			pole(q,q+U*.266,.073,.098,BRASS,6)
	rounded(p+U*.242,1.077,.226,2.639,.214,INK)
	rounded(p+U*.356,1.105,.074,2.684,.224,BRASS)
	rounded(p+U*.484,1.044,.198,2.596,.21,PEARL)
	rounded(p+U*.87+X*.377*side,.356,.772,2.497,.172,JADE)
	for i in 2:
		rounded(p+U*.598-X*.127*side+Z*(i-.5)*1.11,.812,.151,1.078,.144,IVORY)
	for s in [-1,1]:
		rounded(p+U*.676+Z*s*1.173,1.066,.54,.261,.126,LAGOON)
		rounded(p+U*.957+Z*s*1.173,1.086,.094,.286,.136,PEARL)
		var q=p+U*.901+Z*s*.751
		rounded(q,.343,.465,.48,.13,RIM if s<0 else ROSE)
		octa(q-X*side*.181,Vector3.ONE*.044,PEARL)

func crate(t:Dictionary,index:int):
	var p:Vector3=t.p
	var h=p.y-t.base
	var layers=maxi(1,roundi(h/1.46))
	var w=2.*t.rx
	var d=2.*t.rz
	var color=[Color("c97342"),Color("1f9097"),Color("458399"),Color("d36346"),Color("169598"),Color("d18e45")][index%6]
	for j in layers:
		var y=h/layers
		var q=p-U*(h-y*(.5+j))
		rounded(q,w-.071,y-.028,d-.071,.143,color,3)
		for side in [-1,1]:
			rounded(q+U*(y-.14)*.5*side,w,.134,d,.136,INK,2)
			for s in [-1,1]:
				var corner=q+Vector3((t.rx-.103)*side,0,(t.rz-.104)*s)
				box(corner,Vector3(.183,y-.06,.183),MOCHA)
				box(corner-U*(y*.5-.129),Vector3(.21,.228,.21),BRASS)
				box(corner+U*(y*.5-.129),Vector3(.21,.228,.21),BRASS)
			var m=q+X*t.rx*side
			var n=q+Z*t.rz*side
			for f in [[m,Z,d],[n,X,w]]:
				var a=f[0]
				var dir=f[1]
				var span=f[2]
				var lateral=dir*span*.265
				for s in [-1,1]:
					pole(a+lateral*s-U*(.5*y-.098),a+lateral*s+U*(.5*y-.098),.071,.069,RIM,5,false)
					for k in [-1,1]:
						pole(a+lateral*s+U*k*(.5*y-.175)-dir*.09,a+lateral*s+U*k*(.5*y-.175)+dir*.09,.056,.056,INK,5)
				# Arrows and handholds are on every side of the practice cargo.
				var arrow=U*minf(.26,y*.265)
				var wide=dir*minf(.255,y*.258)
				quad(a-arrow*.13-wide,a+arrow,a+arrow*.331,a-arrow*.79-wide,IVORY)
				quad(a-arrow*.13+wide,a+arrow,a+arrow*.331,a-arrow*.79+wide,IVORY)
	var center=p+U*.005
	surface(center,w-.256,d-.256,color.lightened(.155))
	for s in [-1,1]:
		surface(center+U*.003+Z*s*(t.rz-.216),w-.343,.062,RIM)
		surface(center+U*.003+X*s*(t.rx-.216),.063,d-.343,RIM)
	orbit(center+U*.012,X*.652,Z*.652,.936,PEARL,24)
	if index in [3,5]:
		rosette(center+U*.017,X*.517,Z*.517,[RIM,IVORY])
	else:
		var dir=Z if index>3 else -Z
		for i in 2:
			var a=center+U*.016+dir*(i-.6)*.279
			for s in [-1,1]: quad(a+X*s*.309-dir*.12,a+dir*.141,a+dir*.331,a+X*s*.309+dir*.083,IVORY)

func medallion(p:Vector3,r:float,field:Color,wheat:Color):
	disk(p,r,r,INK,64)
	disk(p+U*.002,r*.914,r*.914,field,64)
	var o=p+U*.006
	for spec in [[.991,.956],[.944,.989],[.805,.964],[.769,.987],[.454,.956]]:
		var a=r*spec[0]
		orbit(o,X*a,Z*a,spec[1],wheat,64)
	for i in 32:
		var v=Vector3(cos(i*TAU/32.),0,sin(i*TAU/32.))
		var wide=.048*r if i%4==0 else .022*r
		var q=o+v*.858*r
		quad(q+v*wide,q+v.cross(U)*wide*.635,q-v*wide,q-v.cross(U)*wide*.635,wheat if i%2==0 else PEARL)
	var u=o+U*.004
	rosette(u,X*.734*r,Z*.734*r,[wheat,PEARL])
	disk(u+U*.004,r*.123,r*.123,field,32)
	disk(u+U*.008,r*.096,r*.096,wheat,32)
	disk(u+U*.013,r*.073,r*.073,INK,32)
	rosette(u+U*.018,X*.061*r,Z*.061*r,[RIM,PEARL],4)

func salon():
	var floor_p=U*.009
	# Marble tiles under the atrium. A brass star and two compass lines
	# lead to the outdoor navigation table.
	var width=18.71
	var depth=11.97
	var p=floor_p
	cap(ring_rect(p,width,depth,1.072),p,Color("dbd5bf"))
	for i in range(-8,9):
		for k in range(-5,6):
			var swatch=Color("dfd8c3") if (i+k)%2==0 else Color("e4decc")
			surface(p+Vector3(i*1.092,.003,k*1.072),1.078,1.058,swatch)
	for s in [-1,1]:
		for d in [[9.029,.24,INK],[8.831,.061,BRASS],[8.712,.044,LAGOON]]:
			surface(p+U*.01+X*s*d[0],d[1],11.98,d[2])
		for d in [[5.775,.219,INK],[5.62,.061,BRASS],[5.508,.044,LAGOON]]:
			surface(p+U*.011+Z*s*d[0],17.811,d[1],d[2])
	for s in [-1,1]:
		for a in [[6.452,.107,LAGOON],[6.327,.041,BRASS]]:
			surface(p+U*.011+X*s*a[0],a[1],11.04,a[2])
		for j in 7:
			var o=p+Vector3(5.953*s,.012,(j-3)*1.551)
			rosette(o,X*.234,Z*.319,[LAGOON,JADE],4)
		var q=p+Z*s*4.5+U*.018
		surface(q,3.122,3.18,LAGOON)
		for j in [-1,1]:
			surface(q+X*j*1.436+U*.003,.078,3.18,RIM)
			surface(q+X*j*1.319+U*.003,.027,3.18,IVORY)
	medallion(floor_p+U*.031,3.772,Color("177b84"),RIM)
	for s in [-1,1]:
		var q=p+Vector3(s*4.5,.014,-3.826)
		var c=RIM if s<0 else BRASS
		orbit(q,X*1.623,Z*1.623,.931,c,36)
		orbit(q,X*1.477,Z*1.477,.967,LAGOON,36)
	medallion(Vector3(0,.022,-8.8),2.307,Color("398c99"),RIM)
	medallion(Vector3(0,2.251,-39.463),4.117,Color("238a8f"),RIM)
	for s in [-1,1]:
		var q=Vector3(0,2.252,-34.571)
		surface(q+X*s*3.13,.092,2.74,BRASS)
		surface(q+X*s*2.972,.033,2.74,IVORY)
	# Runner on the final landing, narrowing to the compass at the bell.
	for k in range(3):
		var q=Vector3(0,2.263,-33.71-.588*k)
		for s in [-1,1]:
			var d=X*.534*s
			quad(q-Z*.153,q+Z*.009,q+Z*.211+d,q+Z*.061+d,IVORY)

func chandelier():
	# A floating orrery with star pendants. The lower edge stays above cameras.
	for j in 3:
		var r=[.683,1.471,2.194][j]
		var y=[5.384,5.927,6.644][j]
		var o=U*y
		for h in [-.127,.127]:
			hoop(o+U*h,X*r,Z*r,.045,RIM,24)
		pole(o-U*.094,o+U*.094,r,r,BRASS,32,false)
		for i in 12:
			var a=TAU*i/12+.18*j
			var v=Vector3(cos(a),0,sin(a))
			var p=o+v*r
			var q=p-U*(.27+.16*(i%2))
			pole(p,q,.027,.021,BRASS,5,false)
			octa(q,Vector3(.113,.194,.113),Color("fff6ba") if i%2 else JADE)
			if i%3==0:
				pole(p+U*.124,U*8.681,.031,.028,BRASS,5,false)
	pole(U*4.882,U*9.04,.042,.065,BRASS,9)
	octa(U*4.898,Vector3(.286,.524,.286),JADE)
	stone(U*5.186,Vector3(.29,.37,.29),STARLIGHT,9)

const STARLIGHT=Color("ffe58e")
func portico():
	for s in [-1,1]:
		for j in [-1,1]:
			var q=Vector3(9.39*s,4.988,6.12*j)
			for k in range(3):
				var center=q-X*s*(1.56-.25*k)+Z*j*.05
				hoop(center,X*s*(1.56-.25*k),U*(1.47-.255*k),.046,BRASS if k!=1 else IVORY,9,-PI/2.,0)
			var a=q-X*s*3.153-U*.026
			pole(q-U*.118,a-U*.118,.093,.093,INK)
			pole(a,a-U*.361,.052,.04,BRASS)
			pole(a-U*.361,a-U*.556,.21,.318,LAGOON,10)
			pole(a-U*.556,a-U*1.062,.314,.235,STARLIGHT,10)
			pole(a-U*1.062,a-U*1.241,.24,.111,BRASS,10)
			octa(a-U*1.328,Vector3(.104,.192,.104),JADE)
		var a=Vector3(0,8.893,6.078*s)
		for j in [-1,1]:
			var q=Vector3(9.312*j,5.197,6.078*s)
			cord(q,a,1.45,13,false)
		pole(a,a-U*.839,.047,.047,BRASS)
		var p=a-U*1.443
		pole(p-Z*.194*s,p+Z*.194*s,.811,.811,BRASS,24)
		pole(p-Z*.194*s,p-Z*.215*s,.694,.697,INK,24)
		rosette(p-Z*.22*s,X*.554,U*.554,[RIM,PEARL])
		pole(p+Z*.19*s,p+Z*.224*s,.689,.689,INK,24)
		var face=p+Z*.23*s
		for i in 12:
			var d=Vector3(cos(i*TAU/12),sin(i*TAU/12),0)
			pole(face+d*.507,face+d*.625,.029,.03,IVORY,4,false)
		pole(face,face+Vector3(.437*s,.214,0),.033,.027,RIM)
		pole(face,face+Vector3(-.286*s,.224,0),.051,.042,PEARL)
		octa(face,Vector3(.088,.088,.065),RIM)

func shadow(p:Vector3,rx:float,rz:float,strength:=.28):
	var center=Color(.115,.074,.052,strength)
	var clear=Color(.192,.132,.08,0.)
	var last=p+X*rx
	for i in range(1,17):
		var t=i*TAU/16
		var q=p+Vector3(cos(t)*rx,0,sin(t)*rz)
		wash(p,last,q,center,clear,clear)
		last=q
