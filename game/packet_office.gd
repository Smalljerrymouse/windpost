extends "res://packet_craft.gd"
## The working side of the check-in counter is visible from the pool.
## Local coordinates use the existing stations, with no new touch targets.
const LABEL=Color("fcdb94")
const PEN=Color("377c99")

# Keep the original mirror's frustum, plane, framing and reflection pass.
# Only its opaque backing and the opal lamps need a brighter finish in shade.
class Vanity extends "res://deck_lobby.gd":
	func panel(p:Vector3,r:float,base:float,c1:Color,c2:Color):
		if c1==Color("69a7ad"):
			c1=Color("4dabad40")
			c2=Color("abe5e640")
		super.panel(p,r,base,c1,c2)
	func quad(a:Vector3,b:Vector3,c:Vector3,d:Vector3,col:Color):
		if col in [Color("d1f8f3"),Color("fff7e6"),Color("9ededf")]:col.a=.25
		super.quad(a,b,c,d,col)
	func stone(p:Vector3,size:Vector3,col:Color,sides:int=6,angle:float=0.,shade:float=.8):
		if col==STAR:col.a=.125
		super.stone(p,size,col,sides,angle,shade)
	func rosette(p:Vector3,a:Vector3,b:Vector3,cols:Array,points:=8):
		super.rosette(p,a,b,[Color("fff3d621"),Color("ffecca21")],points)

func passport():
	# A brass footrest, twin sash lines, airmail border and ink blotter.
	for i in [-1,1]:
		var q=X*i*1.108+U*.227+Z*.46
		pole(q,q+Z*.091,.029,.026,BRASS,5)
		for k in 5:
			var x=i*(.57+.168*k)
			var a=X*x+Z*.517+U*.443
			diamond(a,X*.039,U*.126,GOLD)
		var e=Vector3(i*.748,.798,.511)
		pole(e-X*.565,e+X*.565,.014,.014,VELLUM,4,false)
	pole(X*-1.36+Z*.551+U*.227,X*1.36+Z*.551+U*.227,.029,.029,LEMON,6)
	for i in 28:
		var q=Vector3((i-13.5)*.096,.947,.573)
		var a=q-X*.035
		quad(a,a+X*.049,a+X*.086+U*.052,a+X*.037+U*.052,MILK if i%2==0 else (DEEP if i%4==1 else CHERRY))
	for j in 2:
		# Shallow slots to either side of the bound passport.
		var s=j*2-1
		for k in 2:
			var q=Vector3(s*.628,1.174+k*.143,-.215)
			box(q,Vector3(.41,.119,.119),WALNUT)
			plane(q+Z*.061,X*.18,U*.044,NIGHT)
			plane(q+Z*.065-U*.007,X*.14,U*.016,LABEL)
			if j==k:box(q+Z*.073,Vector3(.072,.057,.018),GOLD)
		# Paired octagonal opal lamps, including the original lamp cores.
		var g=Vector3(1.238*s,1.859,-.31)
		pole(g-U*.453,g-U*.391,.094,.067,GOLD,7)
		ferrule(g,[[-.058,.044],[-.023,.112,OXIDE],[.072,.178,GOLD],[.114,.181,NIGHT],[.324,.162,LUSTER],[.362,.179,LEMON],[.433,.071,DEEP],[.466,.047,GOLD],[.531,.0,BRASS]],8)
		for k in 4:
			var d=Vector3(cos(PI*k*.5),0,sin(PI*k*.5))
			pole(g+d*.182+U*.112,g+d*.163+U*.332,.012,.012,BRASS,4,false)
	var q=Vector3(0.,2.512,-.17)
	for i in [-1,1]:
		for k in 3:
			var h=q+X*i*(.171+.091*k)-U*(k*k)*.017
			diamond(h,X*.024,U*.052,LABEL)
	rosette(q,X*.118,U*.132,[MILK,LEMON],8)
	# Tied mail and date stamp. Neither reaches the mirror or travel chart.
	var e=Vector3(-.813,1.173,.146)
	envelope(e,X*.224-Z*.023,Z*.154+X*.016,U*.26)
	for s in [-1,1]:
		var b=e+X*.178*s
		pavement(b-Z*.139+U*.009,b+Z*.123+U*.009,.016,Color("d6a972"))
	var base=Vector3(.026,1.052,.284)
	surface(base,.802,.407,OXIDE)
	for s in [-1,1]:surface(base+Z*.177*s+U*.003,.753,.008,LEMON)
	var note=base-X*.101+U*.009
	surface(note,.453,.294,VELLUM,.126)
	for k in 4:
		var a=note-X*.153+Z*(.049*k-.099)+U*.006
		surface(a+X*.108-Z*.011,.135+.036*sin(k*4.6),.012,PEN,.122)
	orbit(note+X*.141+U*.007,X*.066,Z*.066,.77,CHERRY,14)
	surface(note+X*.141+U*.008,.103,.019,CHERRY,.35)
	q=base+X*.265+U*.006
	box(q+U*.021,Vector3(.131,.045,.122),WALNUT)
	box(q+U*.051,Vector3(.137,.021,.129),GOLD)
	ferrule(q,[[.05,.056],[.118,.023,BRASS],[.185,.058,LACQUER],[.231,.061,CHERRY],[.256,.031,ROSEWOOD]],8)
	disk(q+U*.256,.035,.035,GOLD,8)
	# Ink, brass pen nib and two-coloured feather.
	var pot=Vector3(-1.273,1.043,.031)
	ferrule(pot,[[0,.102],[.031,.134,GOLD],[.151,.116,DEEP],[.197,.072,OXIDE],[.228,.085,GOLD]],8)
	disk(pot+U*.229,.073,.073,NIGHT,8)
	var a=pot+U*.219
	var stem=-X*.169+U*.521-Z*.061
	pole(a,a+stem,.014,.006,GOLD,5,false)
	var wing=X*.081+U*.016
	for i in 7:
		var t=.294+.099*i
		var wa=wing*sin((t-.258)*4.21)
		var wb=wing*sin((t-.181)*4.11)
		var one=a+stem*t
		var two=a+stem*(t+.099)
		for s in [-1,1]:
			var seam=U*.012*s
			quad(one,two,two+wb*s+U*.052,one+wa*s+U*.049+seam,PEN if s>0 else MINT)
	var gong=Vector3(.856,1.05,.197)
	for prof in [[.048,.219,.018,GOLD],[.121,.178,.021,LEMON],[.162,.139,.012,GOLD]]:
		pole(gong+U*prof[0],gong+U*(prof[0]+prof[2]),prof[1],prof[1]-.006,prof[3],14,false)
	_sorting_wall()

func _sorting_wall():
	var p=Vector3(0,1.12,-.388)
	box(p+U*.438,Vector3(1.628,.981,.105),LACQUER)
	for s in [-1,1]:
		# Wooden cupboard doors sit within the existing worktop.
		var b=Vector3(.686*s,.488,-.502)
		plane(b,X*.642,U*.266,NIGHT)
		plane(b-Z*.009,X*.616,U*.244,OXIDE)
		for i in [-1,1]:
			var v=b+X*i*.303
			plane(v-Z*.016,X*.27,U*.164,DEEP)
			diamond(v-Z*.024,X*.225,U*.116,GOLD)
			diamond(v-Z*.028,X*.18,U*.083,NIGHT)
		pole(b+U*.019+X*(-.554)*s,b+U*.019+X*(-.554)*s-Z*.041,.041,.047,GOLD,8)
	for row in 4:
		var v=p+U*(.074+.227*row)-Z*.063
		for col in 4:
			var q=v+X*((col-1.5)*.384)
			plane(q,X*.183,U*.099,WALNUT)
			plane(q-Z*.002,X*.162,U*.079,NIGHT)
			if (col+row*3)%5!=0:
				var u=q-Z*.017-U*.013
				plane(u,X*.135,U*.056,LEMON)
				if col==row or (col+row)%3==0:envelope(u-Z*.01,X*.123,U*.053,-Z*.21)
				else:plane(u-Z*.01,X*.119,U*.047,[VELLUM,ROSE,FOAM,HULL][row])
			box(q-Z*.037-U*.066,Vector3(.357,.057,.061),ROSEWOOD)
			plane(q-Z*.073-U*.064,X*.061,U*.019,LABEL)
		box(v-Z*.022-U*.102,Vector3(1.565,.021,.074),GOLD)
	for c in 5:box(p+U*.426-Z*.084+X*((c-2)*.384),Vector3(.024,.935,.07),LACQUER)
	crest(p+U*1.185-Z*.023,X,U,-Z,.229)
	for s in [-1,1]:feather(p+U*1.185-Z*.023+X*.164*s,X*s,U,-Z,.209)

func wardrobe():
	# Silver panel and reflected courier stay on their original planes.
	for s in [-1,1]:
		var f=X*s
		var foot=f*.982+U*.244
		pole(foot,foot+U*.127,.129,.099,GOLD,10)
		pole(foot+U*.125,foot+U*.174,.106,.083,LEMON,10)
		for k in 5:
			var p=Vector3(.934*s,.357+.29*k,.149)
			orbit(p,X*.075,U*.081,.804,BRASS,8)
		var pin=Vector3(.966*s,1.664,.044)
		var tip=pin+f*.216+U*.143
		sweep(pin-U*.317,pin+f*.263-U*.184,tip+f*.179,tip,.027,GOLD,6)
		diamond(tip+Z*.013,f*.086,U*.19,GOLD)
		diamond(tip+Z*.018,f*.048,U*.133,BAY)
		for j in 3:
			var q=Vector3((.375+.087*j)*s,2.764-.042*j,.123)
			diamond(q,f*.059,U*.11,LEMON if j!=1 else CHERRY)
		for i in 2:
			var at=Vector3((.475+.35*i)*s,.216,.419)
			diamond(at,X*.142,U*.028,DEEP)
			diamond(at+Z*.004,X*.082,U*.013,GOLD)
	# The back of a cheval glass is upholstered, with brass studs and a seal.
	var p=Vector3(0.,1.357,-.078)
	orbit(p+U*.526,X*.896,U*.858,.952,GOLD,22,0.,PI)
	for j in 11:
		var t=PI*(j/10.)
		var d=X*cos(t)+U*sin(t)
		var e=p+U*.527
		tri(e,e+X*.79*cos(t-.056)+U*.747*sin(t-.056),e+X*.79*cos(t+.056)+U*.747*sin(t+.056),BAY)
		diamond(e+d*.686-Z*.013,X*.024,U*.024,LEMON)
	crest(p+U*.527-Z*.021,X,U,-Z,.368)
	for s in [-1,1]:
		pole(p+X*.86*s-U*1.061,p+X*.86*s+U*.527,.028,.029,GOLD,4,false)
		pole(p+X*.659*s-U*.938,p+X*.659*s+U*.442,.014,.014,BAY,4,false)
		feather(p+U*.527+X*.281*s-Z*.012,X*s,U,-Z,.278)
		diamond(p+X*.483*s-U*.384,X*.135,U*.526,OXIDE)
		diamond(p+X*.483*s-U*.384-Z*.01,X*.068,U*.257,LEMON)
	rosette(p-U*.284,X*.298,U*.497,[MINT,VELLUM],8)
	pole(p-U*.304,p-U*.304-Z*.015,.056,.056,GOLD,12)

func luggage():
	for s in [-1,1]:
		var p=X*.359*s
		var h=.694 if s<0 else .907
		for j in [-1,1]:
			for k in [-1,1]:
				var axis=Z*j
				var a=p+axis*.267+X*.277*k
				for y in [.093,h-.036]:
					plane(a+U*y,X*.049,U*.038,LEMON)
					diamond(a+U*y+axis*.005,X*.026,U*.025,LACQUER)
			var loop=p+Z*.279+X*.226*j+U*.372
			plane(loop,X*.065,U*.058,LEMON)
			plane(loop+Z*.009,X*.047,U*.038,WALNUT)
			plane(loop+Z*.017,X*.027,U*.028,GOLD)
		# two different forwarding tags on the cases
		var root=p+U*h+Z*.236
		var axis=(X+U*.283*s).normalized()
		var up=(U-X*.283*s).normalized()
		var b=root+Z*.057+X*.068*s-U*.124
		pole(p+U*(h+.097)+X*.117*s,root,.009,.009,BRASS,4,false)
		pole(root,b,.009,.009,GOLD,4,false)
		plane(b,axis*.063,up*.086,PLANK)
		plane(b+Z*.006,axis*.053,up*.065,MILK)
		plane(b+Z*.009,axis*.041,up*.032,CHERRY if s<0 else BAY)
		plane(b+Z*.012,axis*.025,up*.012,IVORY)
	# A strapped leather handle on the two horizontal satchels.
	for i in 2:
		var p=Vector3(-.335,.993+.289*i,.299)
		for s in [-1,1]:
			box(p+X*.274*s,Vector3(.063,.078,.031),WALNUT)
			box(p+X*.274*s,Vector3(.044,.054,.046),LEMON)
			pole(p+X*.095*s,p+X*.092*s+Z*.061,.021,.018,GOLD,5)
		pole(p-X*.109+Z*.061,p+X*.109+Z*.061,.032,.032,WALNUT,7)

func clothes():
	for i in 5:
		var p=Vector3((i-2)*.249,1.592,0)
		var a=X*.176+Z*.176
		var b=Vector3(-.016,0,.016)
		var c=[RUBY,PEN,Color("ac8f6c"),ROSE,DEEP][i]
		for s in [-1,1]:
			tri(p+b,p+b+a*.58*s,p+b-U*.173,IVORY)
			var q=p+a*s*.993+b
			quad(q,q-U*.338+a*s*.092,q-U*.374+a*s*.437,q-U*.089+a*s*.416,c)
			pole(q-U*.323,q-U*.368+a*s*.435,.019,.019,VELLUM,4,false)
		pole(p+b,p+b-U*.615,.012,.013,c,4,false)
		for k in 4:
			octa(p+b*1.5-U*(.172+.116*k),Vector3.ONE*.016,LEMON)
		plane(p+b*1.123+a*.604-U*.214,a*.204,U*.045,c)
		plane(p+b*1.69+a*.604-U*.192,a*.189,U*.008,MILK)
		var t=p+a*1.16-U*(.859-.167*sin(i*3.43))*.65
		plane(t+b*.241,a*.08,U*.069,LEMON)

func chart():
	# A depth ring and compass edge below the little yacht. Keep both the
	# shells and the ship's selectable triangle envelope clear.
	var p=U*1.13
	for i in 24:
		var t=i*TAU/24.
		var d=Vector3(cos(t),0,sin(t))
		var s=d.cross(U)
		var q=p+d*1.386
		diamond(q,s*.036,d*.021,CORAL if i%6==0 else LEMON)
		var j=d*1.418+U*1.017
		diamond(j,s*.047,U*.034,NIGHT)
		var b=d*1.062+U*.18
		diamond(b,s*.056,U*.043,LEMON)
	for i in 18:
		var t=TAU*i/18.
		var d=Vector3(cos(t),0,sin(t))
		var b=d*.911+U*.376
		pole(b,b+U*.077,.091,.062,GOLD,6,false)
		pole(b+U*.294-U*.044,b+U*.321,.056,.088,LEMON,6,false)
	p=U*1.127
	for i in 3:
		var r=.99-i*.239
		for j in 4:
			var a=PI*.5*j+.023
			orbit(p,X*r,Z*r,1.-.009/r,Color("61abb5"),10,a,a+1.498)
	for j in 8:
		var d=Vector3(cos(j*PI*.25),0,sin(j*PI*.25))
		pavement(p+d*.35,p+d*1.139,.007,FOAM)
		var b=p+d*1.069
		diamond(b+U*.003,d*.063,d.cross(U)*.038,LEMON if j%2 else CORAL)
	rosette(p-U*.001+X*.751-Z*.283,X*.149,Z*.149,[LEMON,MILK],8)

func bell_house():
	# Belaying brackets, a curved soundboard and a gilded transom.
	for s in [-1,1]:
		var p=X*s*.917
		for i in 4:
			var d=Vector3(cos(PI*.5*i+.79),0,sin(PI*.5*i+.79))
			pole(p+d*.158+U*.748,p+d*.144+U*2.477,.015,.014,BRASS,4,false)
		for a in [[.295,.261,.269,GOLD],[.516,.224,.227,LEMON],[.791,.165,.164,BAY],[2.413,.164,.165,BAY],[2.719,.217,.239,LEMON]]:
			pole(p+U*a[0],p+U*(a[0]+.038),a[1],a[2],a[3],12,false)
		var cap=p+U*2.769
		box(cap,Vector3(.488,.081,.461),DEEP)
		box(cap+U*.04,Vector3(.553,.047,.506),GOLD)
		for j in [-1,1]:
			var f=Z*j
			var v=p+U*1.642+f*.163
			diamond(v,X*.071,U*.359,GOLD)
			diamond(v+f*.009,X*.054,U*.271,DEEP)
			gem(v+f*.02,X*.039,U*.128,f*.026,FOAM)
			var a=cap+U*.07+f*.199
			diamond(a,X*.216,U*.103,GOLD)
			diamond(a+f*.013,X*.147,U*.061,RUBY)
			for n in [-1,1]:gem(a+n*X*.214+f*.018,X*.028,U*.028,f*.023,LEMON)
			var u=p+U*.427+f*.239
			octa(u,Vector3(.087,.087,.036),GOLD)
		# Fold the pennant back on itself under the soundboard. From the
		# group camera this clears the courier's face and sailor hat.
		for j in [-1,1]:
			var k=X*s
			var tip=k*.53+U*2.582+Z*.1
			var tail=tip+k*.207-U*.551+Z*.022
			var hem=tip+k*.057-U*.116+Z*.014
			var relief=Z*(.028*j)
			var top=tip+relief
			var a=top+k*.141-U*.217
			var b=tail+relief
			band(a,b,hem+relief-k*.046,top,CHERRY,CORAL)
			tri(b,a,a+k*.168,ROSE)
			pole(top,b,.011,.009,LEMON,4,false)
		var fin=X*1.213*s+U*2.957
		pole(fin,fin+U*.074,.108,.069,GOLD,8)
		octa(fin+U*.162,Vector3(.091,.187,.091),BAY)
		# An open fan echoes the glass vault overhead.
		var center=U*2.965
		for k in 5:
			var t=PI*(k+.5)/10.
			var d=U*sin(t)+X*cos(t)*s
			tri(center,center+d*.801-d.cross(Z)*.063,center+d*.801+d.cross(Z)*.063,DEEP)
			pole(center,center+d*.804,.023,.012,LEMON,4,false)
	var b=U*3.626-Z*.221
	crest(b,X,U,-Z,.319)
	for s in [-1,1]:feather(b+X*s*.234,X*s,U,-Z,.464)
	for j in [-1,1]:
		var q=U*.249+Z*.44*j
		for k in 11:
			diamond(q+X*(k-5)*.146,X*.062,U*.032,GOLD)
	for j in 12:
		var a=U*2.867+X*(j-5.5)*.109+Z*.204
		diamond(a,X*.047,U*.057,GOLD if j%2 else VELLUM)

func bell():
	for spec in [[.29,.345,.017,LEMON],[.41,.385,.029,GOLD],[.688,.426,.021,BRASS],[1.099,.557,.026,BRASS],[1.16,.626,.027,LEMON],[1.236,.665,.019,LEMON]]:
		var q=-U*spec[0]
		pole(q,q-U*spec[2],spec[1],spec[1]+.009,spec[3],32,false)
	for i in 24:
		var t=(i+.5)*TAU/24.
		var d=Vector3(sin(t),0,cos(t))
		var q=-U*1.096+d*.563
		gem(q,d.cross(U)*.047,(U-d*.624)*.066,d*.018,GOLD if i%2 else MILK)
	for i in 9:
		var q=-U*(1.637+i*.026)
		var prev=q+X*.044
		for j in range(1,7):
			var a=j*TAU/6.
			var b=q+X*.044*cos(a)+Z*.044*sin(a)-U*(.026*j/6.)
			pole(prev,b,.008,.008,VELLUM,3,false)
			prev=b
	var pin=-U*.83-Z*.447
	crest(pin,X,U,-Z,.144)
