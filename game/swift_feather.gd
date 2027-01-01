extends "res://silversmith.gd"
## The same chick is used in the nest and on the wing. Units are metres.
## UV.y is a rigid part index used only by the flying version.
const SEA=Color("12496b")
const AZURE=Color("258bab")
const DAWN=Color("73dcda")
const CLOUD=Color("fff5d7")
const CREAM=Color("ffe6ab")
const PLUM=Color("311b33")
const PEEL=Color("ff9e2c")
const CHILI=Color("de4820")
const RUBY=Color("9a2731")
const PEEP=Vector3(0,.158,.018)
const HEAD=Vector3(.105,.083,.089)
const CHEST=Vector3(0,.083,-.008)
const HIP=Vector3(.077,.099,-.012)
var marks=[]
var mark_start=0
var part=0

func group(index:int):
	if verts.size()>mark_start:marks.append([mark_start,verts.size(),part])
	mark_start=verts.size()
	part=index

func dot_at(p,r,col,sides=8,rows=5,rot=O):
	egg(p,r,col,sides,rows,rot,1.)

# Sweep a shaped section along a curve. The two rounded caps are real geometry.
func sweep(points,widths,thickness,across,tones,n=7):
	var first=verts.size()
	for j in points.size():
		var tangent=(points[mini(j+1,points.size()-1)]-points[maxi(0,j-1)]).normalized()
		var b=tangent.cross(across).normalized()
		var a=b.cross(tangent).normalized()
		for i in n:
			var t=TAU*i/n
			var radial=a*cos(t)*widths[j]+b*sin(t)*thickness[j]
			var normal=(a*cos(t)*thickness[j]+b*sin(t)*widths[j]).normalized()
			vertex(points[j]+radial,normal,tones[mini(j,tones.size()-1)])
			if j>0:
				var u=first+j*n+i
				var v=first+j*n+(i+1)%n
				indices.append_array([u-n,u,v,v,v-n,u-n])
	for j in [0,points.size()-1]:
		var root=first+j*n
		for i in range(1,n-1):
			if j==0:indices.append_array([root,root+i,root+i+1])
			else:indices.append_array([root,root+i+1,root+i])

# A continuous two-lobed mask keeps the eyes legible at phone size.
func head(hatching=false):
	group(1)
	kind(4)
	var n=32
	var start=verts.size()
	for j in 13:
		for i in n:
			var a=TAU*i/n
			var f=maxf(0.,cos(a))
			var arch=-.56+.8*pow(f,.5)+.26*exp(-pow((absf(sin(a))-.53)*4.2,2.))-.21*pow(f,19.)
			var h=lerpf(-PI*.5,arch-.036,j/6.) if j<=6 else lerpf(arch+.02,PI*.5,(j-7)/5.)
			var ray=Vector3(sin(a)*cos(h),sin(h),cos(a)*cos(h))
			var col=[CREAM,CREAM,CLOUD,CLOUD,CLOUD,CLOUD,CLOUD,SEA,SEA,Color("185682"),Color("217ea2"),Color("43b4bc"),DAWN][j]
			vertex(PEEP+ray*HEAD,(ray/HEAD).normalized(),col)
			if j:
				var u=start+j*n+i
				var v=start+j*n+(i+1)%n
				if j>1:indices.append_array([u-n,u,v-n])
				if j<12:indices.append_array([v-n,u,v])
	# A curled double crest and a star of pale down.
	if not hatching:
		sweep([Vector3(.009,.229,.01),Vector3(.011,.246,-.003),Vector3(.001,.259,-.03),Vector3(-.016,.258,-.054)],[.013,.018,.011,.0015],[.009,.009,.007,.0015],X,[SEA,AZURE,DAWN,SHINE],8)
		sweep([Vector3(-.016,.230,.003),Vector3(-.03,.245,-.011),Vector3(-.051,.25,-.035)],[.009,.012,.0014],[.009,.007,.0018],X,[SEA,AZURE,DAWN])
	for sign_ in [-1.,1.]:
		var a=X*sign_
		# Raised feather on the temple, graduated into a pale tip.
		var tuft=a*.081+U*.152-Z*.012
		if not hatching:
			sweep([tuft,tuft+a*.011-Z*.021+U*.005,tuft+a*.023-Z*.052+U*.028],[.019,.014,.0013],[.01,.008,.001],U,[SEA,AZURE,DAWN])
		# Peach feathers sit flush with the cream mask.
		var blush=a*.068+U*.140+Z*.082
		dot_at(blush,Vector3(.018,.0076,.0056),Color("ff9873"),10,4,Vector3(.15,sign_*.72,sign_*.085))
		var brow=a*.053+U*.202+Z*.079
		dot_at(brow,Vector3(.012,.0048,.0056),DAWN,8,4,Vector3(-.37,sign_*.57,-sign_*.18))
	# The two halves of the beak hinge independently of the eyes.
	kind(0)
	sweep([U*.15+Z*.099,U*.151+Z*.113,U*.147+Z*.123,U*.143+Z*.132],[.019,.018,.012,.0015],[.009,.009,.006,.0015],X,[CHILI,PEEL,Color("ffbe42"),PEEL],10)
	group(3)
	dot_at(U*.141+Z*.111,Vector3(.016,.006,.015),PLUM,10,4)
	dot_at(U*.138+Z*.122,Vector3(.008,.0029,.004),Color("ff7870"),7,4)
	sweep([U*.14+Z*.098,U*.136+Z*.112,U*.139+Z*.126],[.014,.014,.0015],[.006,.006,.001],X,[RUBY,CHILI,PEEL],8)
	group(2)
	for s in [-1.,1.]:
		var eye=Vector3(.048*s,.163,.095)
		var tilt=Vector3(-.07,s*.446,s*.02)
		dot_at(eye,Vector3(.0156,.019,.0095),Color("081329"),12,7,tilt)
		dot_at(eye+Vector3(.003*s,-.008,.006),Vector3(.010,.007,.0035),Color("19537c"),9,5,tilt)
		kind(5)
		dot_at(eye+Vector3(.004*s-.0038,.006,.0071),Vector3.ONE*.0049,Color.WHITE,8,4)
		dot_at(eye+Vector3(.004*s+.004,-.007,.007),Vector3.ONE*.0021,SHINE,6,4)
		kind(0)

func wing(s:float):
	group(4 if s<0 else 5)
	var a=X*s
	var p=Vector3(HIP.x*s,HIP.y,HIP.z)
	var transverse=Vector3(0,.84,-.54)
	dot_at(p+Vector3(s*.016,-.014,-.009),Vector3(.018,.032,.049),SEA,12,6,Vector3(-.52,0.,0.))
	for i in 3:
		var root=p+a*.022+transverse*(.017-i*.016)
		var shaft=Vector3(.012*s,-.048-.005*i,-.125+.025*i)
		sweep([root,root+shaft*.33+a*.006,root+shaft*.7+a*.006,root+shaft],[.012,.015,.011,.0013],[.007,.009,.006,.0012],transverse,[SEA,AZURE,SEA,DAWN if i==0 else AZURE])
	# Two pale coverts turn into chevrons in flight.
	for i in 2:
		var start=p+a*.032+transverse*(.009-i*.015)
		sweep([start,start+Vector3(.003*s,-.006,-.017),start+Vector3(.002*s,-.011,-.04)],[.004,.007,.0009],[.004,.005,.001],transverse,[AZURE,DAWN,SHINE],6)

func bird():
	group(0)
	kind(4)
	dot_at(CHEST,Vector3(.092,.071,.093),SEA,18,10)
	dot_at(CHEST+Vector3(0,-.009,.031),Vector3(.083,.06,.074),CREAM,16,9)
	group(7)
	for sign_ in [-1.,1.]:
		var start=U*.069-Z*.071+X*.024*sign_
		sweep([start,start+U*.01-Z*.044+X*.01*sign_,start+U*.028-Z*.073+X*.024*sign_,start+U*.06-Z*.11+X*.051*sign_],[.019,.024,.017,.001],[.011,.012,.008,.001],X,[SEA,SEA,AZURE,DAWN])
	group(6)
	for sign_ in [-1.,1.]:
		var p=X*.038*sign_+U*.01+Z*.026
		tube(p-U*.001-Z*.009,p+U*.031-Z*.015,.011,CHILI,7,.009)
		dot_at(p+U*.003,Vector3(.021,.012,.023),CHILI,8,4)
		for k in [-1,0,1]:
			var axis=Vector3(.011*k,0,.018-absf(k)*.004)
			dot_at(p+axis,Vector3(.008,.010,.02-absf(k)*.003),PEEL,7,4,Vector3(0,k*.35,0))
	group(0)
	# Knitted tangerine muffler with one sideways fluttering end.
	loop(U*.098+Z*.003,X*.086,Z*.094,.0125,CHILI,24,7)
	loop(U*.102+Z*.004,X*.095,Z*.102,.0041,PEEL,24,4)
	var knot=Vector3(-.071,.09,.063)
	dot_at(knot,Vector3(.021,.019,.018),CHILI,10,6)
	sweep([knot,knot+Vector3(-.016,-.021,-.001),knot+Vector3(-.02,-.042,.01),knot+Vector3(-.024,-.05,.019)],[.013,.016,.015,.014],[.007,.005,.005,.002],X,[RUBY,CHILI,PEEL,CLOUD])
	kind(1)
	tube(Z*.104+U*.098,Z*.11+U*.098,.0125,STEEL,8)
	dot_at(Z*.111+U*.098,Vector3(.008,.008,.004),OPAL,8,4)
	for s in [-1.,1.]:wing(s)
	head()
	group(0)

func flying_mesh()->ArrayMesh:
	bird()
	_pad()
	for m in marks:
		for j in range(m[0],m[1]):coordinates[j]=Vector2(coordinates[j].x,float(m[2]))
	var mesh=metalwork()
	mesh.surface_set_material(0,null)
	return mesh
