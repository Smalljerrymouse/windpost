extends RefCounted
## Sand-binding plants and the exposed first line of trees. The host retains
## all registration, gameplay random draws, footprints and contact shadows.
const M=preload("res://grove_mesh.gd")
const Detail=preload("res://grove_detail.gd")
const U=Vector3.UP
const X=Vector3.RIGHT
const Z=Vector3.BACK
const GOLDEN=2.3999632297
const CELL=24.
const RANGES=[[153.,31.,0.,0.],[189.,50.,23.,0.],[246.,67.,39.,19.],[266.,86.,57.,33.]]
var r
var island=false
var landscape_seed:int
var groups={}
var nodes=[]
var light_indices={}
var fallen=[]
var live_level=-1
var mat:ShaderMaterial

func begin(w)->ShaderMaterial:
	r=w.route
	island=w.zone==6
	landscape_seed=r.terrain_seed+471713
	mat=M.material(w,false,true)
	return mat

func stream(p:Vector3,salt:int)->RandomNumberGenerator:
	var f=RandomNumberGenerator.new()
	f.seed=landscape_seed+roundi(p.x*101.)*15485863+roundi(p.z*101.)*982451653+salt
	return f

func section(p:Vector3,layer:int):
	var key=Vector3i(floori(p.x/CELL),floori(p.z/CELL),layer)
	if not groups.has(key):groups[key]=M.new()
	return groups[key]

func finish(w):
	for key in groups:
		var part=groups[key]
		var mesh=part.mesh(mat)
		if not mesh:continue
		var node=MeshInstance3D.new()
		node.mesh=mesh
		node.name="Windward"+str(key.z)
		node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.extra_cull_margin=.21
		w.add_child(node)
		var coarse=null
		if key.z==0 and light_indices.has(part):
			var far=M.new()
			far.subset(part,light_indices[part])
			coarse=far.mesh(mat)
		nodes.append([node,key.z,mesh.get_aabb().size.length()*.48,mesh,coarse])
	groups.clear()
	fallen.clear()
	light_indices.clear()
	update_detail(false)

func update_detail(low:bool):
	var level=Detail.get_level(low)
	if live_level==level:return
	live_level=level
	mat.set_shader_parameter("wind_scale",[.63,.88,1.,1.][level])
	for entry in nodes:
		var far:float=RANGES[level][entry[1]]
		if entry[4]!=null:entry[0].mesh=entry[4] if level<2 else entry[3]
		entry[0].visible=far>0
		entry[0].visibility_range_end=far+entry[2]

# The deep curve starts above head height. Trunk centre and radius at
# shoulder height agree with the original vertically swept collision.
func palm(p:Vector3,h:float,lean:Vector3,phase:float,lengths:Array):
	var f=stream(p,703)
	var m=section(p,0)
	var lean_ix:PackedInt32Array=light_indices.get(m,PackedInt32Array())
	var skirt=m.ix.size()
	var mid=section(p,1)
	var detail=section(p,2)
	var wind=Vector3(.934,0,-.357)
	var bend=lean*f.randf_range(.84,1.39)+wind*h*f.randf_range(.016,.089)
	var height=h*f.randf_range(1.09,1.32)
	var radius=h*.035+.05
	var roll=f.randf_range(-.35,.35)
	var tone=Color("866348").lerp(Color("c2a985"),f.randf_range(.08,.74))
	if island:tone=tone.lerp(Color("73635c"),.24)
	var crown=p+U*height+bend
	var arcs=[-.33/height,0.,.051,.127,.243,.393,.55,.718,.864,.96,1.]
	var widths=[1.45,1.37,1.15,1.03,.93,.88,.813,.731,.674,.731,.67]
	var points=[]
	var sides=9
	for j in arcs.size():
		var t:float=arcs[j]
		var y=maxf(t,0.)
		var drift=smoothstep(minf(.65,3.3/height),1.15,y)
		var q=p+U*(height*t)+bend*(drift*1.07)+Z*roll*sin(y*y*PI)
		if j==arcs.size()-1:q=crown
		points.append(q)
		var width=widths[j]*radius
		var pigment=tone.lerp(Color("ded2b3"),.28*y)*clampf(.56+y*2.85,.55,1.)
		if j>7:pigment=pigment.lerp(Color("80502c"),(j-7)*.22)
		for k in sides+1:
			var a=float(k)/sides
			var dir=M.axis(a*TAU+phase+.018*j)
			var fwidth=width*(1.+.051*sin(a*6.*PI+4.*t+phase))
			var at=q+dir*fwidth+U*(radius*.087*cos(a*TAU*2.+j*.43))
			var vtx=m.v.size()
			m.pt(at,(dir+U*.06).normalized(),pigment,0.,M.uv(M.PALM,a,1.-absf(fmod(j*.39,2.)-1.)),Vector2(-1,.59))
			if k and j:m.quad(vtx-sides-2,vtx-sides-1,vtx,vtx-1)
	# Weathered frond bases sit proud of the fibrous skin, staggered in a helix.
	for j in range(2,points.size()-1):
		var start:Vector3=points[j]
		var stop:Vector3=points[j+1]
		var rad=radius*widths[j]
		var dir=(stop-start+M.axis(phase+float(j)*GOLDEN)*radius*.23).normalized()
		var lift=rad*f.randf_range(.083,.167)
		var root=start.lerp(stop,.14)
		var bark=tone.lerp(Color("634433"),f.randf_range(.3,.7))
		detail.stem(root-dir*lift,root,rad*.954,rad*1.041,bark,M.PALM,9,false,.27,0.,0.,phase)
		detail.stem(root,root+dir*lift*.36,rad*1.041,rad*.894,tone*1.21,M.PALM,9,false,.3,0.,0.,phase)
	for j in 6:
		var d=M.axis(phase+j*1.047+f.randf_range(-.11,.11))
		var q=p+d*(radius*f.randf_range(1.43,2.39))
		var heel=r.point(q.x,q.z)-U*radius*.32
		if absf(heel.y-p.y)<.72:
			mid.stem(heel,p+d*radius*.63+U*radius*1.68,radius*.31,radius*.48,tone*.78,M.PALM,5)
	lean_ix.append_array(m.ix.slice(skirt))
	var sink=f.randf_range(-.092,.075)
	var sun=Color("afd865") if not island else Color("9add9e")
	var deep=Color("106347") if not island else Color("006767")
	var count=f.randi_range(16,21)
	var spread=f.randf_range(.9,1.206)
	var upper=f.randf_range(.63,.94)
	var yellow=f.randf_range(.59,.92)
	var breeze=f.randf_range(-.03,.22)
	for j in count:
		var t=(j+.5)/count
		var a=phase+j*GOLDEN+f.randf_range(-.233,.233)
		var axis=M.axis(a)
		var rise=clampf(t+sink+f.randf_range(-.09,.09),0.,1.)
		var length=lengths[j%12]*f.randf_range(1.164,1.454)
		var extent=(.49+.59*sin(rise*PI))*(1.08-.21*rise)*spread
		var lift=lerpf(-.747,upper,rise)
		var wave=wind*(.076+(.162+breeze)*t)*(1.-.39*wind.dot(axis))
		var shift=axis*extent+U*lift+wave
		var arc=U*(.135+.191*sin(PI*rise))+axis*f.randf_range(.019,.109)+wind*.043
		var dye=deep.lerp(sun,pow(t,1.49)*yellow)*f.randf_range(.87,1.13)
		var atlas=0 if t>.78 else 1
		if j==0 or (j==1 and f.randf()<.47):
			atlas=2
			dye=Color("aa8245").lerp(deep,.43)
		var span=f.randf_range(.147,.208)*(1.13-.32*t)
		var shear=f.randf_range(-.58,.66)
		var origin=crown+U*(radius*(1.21*t-.96))-axis*.045
		var first=m.v.size()
		_frond(m,detail,origin,axis,shift*length,arc*length,span*length,shear,dye,atlas,rise)
		# Same silhouette at half the longitudinal subdivisions, no new RNG.
		if j%5!=3:
			for i in range(first,first+18,6):
				lean_ix.append_array(PackedInt32Array([i,i+1,i+7,i,i+7,i+6,i+1,i+2,i+8,i+1,i+8,i+7]))
	light_indices[m]=lean_ix
	# Upright unopened central spears and the skirt of old, splintered sheaths.
	for j in 6:
		var d=M.axis(phase+j*GOLDEN)
		var pos=crown+d*radius*.53-U*(.097+radius*.51)
		var down=(d*f.randf_range(.14,.47)-U*f.randf_range(.61,1.46))*radius*2.22
		mid.leaf(pos,down,d*radius*.38,d.cross(U)*radius*.56,M.DRY,Color("966036"),.34,.18,3,.25)
		if j<3:
			var delta=(U+d*.28+wind*.23)*h*f.randf_range(.27,.424)
			mid.leaf(crown,delta,d*h*.023,d.cross(U)*h*.015,M.RIB,sun,.33,.65,4,.67)
	# Tightly packed small fruit, under the petioles. Never place loose pickups.
	for k in f.randi_range(2,3):
		var axis=M.axis(phase+float(k)*GOLDEN)
		var at=crown+axis*radius*.85-U*radius*1.02
		var husk=Color("b77b30").lerp(Color("a9b43b"),f.randf())
		for j in 3:
			var d=M.axis(phase+float(j)*TAU/3.)
			var q=at+d*.123-U*.108*j
			var fruit=Vector3(.124,.169,.121)*f.randf_range(.89,1.14)
			mid.seed(q,fruit,husk*(1.08-.124*j),M.WOOD,6,-d*.065)
			detail.stem(q+U*.10,at+U*.22,.017,.036,husk*.77,M.DRY,4)

func _frond(m,mid,p:Vector3,axis:Vector3,d:Vector3,arch:Vector3,w:float,twist:float,dye:Color,tile:int,rise:float):
	var side=axis.cross(U)
	var style=Vector2(2,(.49 if not island else .293) if tile!=0 else .282)
	var nodes=6
	var last=p
	var offset=Vector2((tile*512.+(260. if tile==0 else 256.))/1536.,0.)
	for k in nodes+1:
		var t=float(k)/nodes
		var h=4.*t*(1.-t)
		var spine=p+d*t+arch*h
		var roll=side.rotated(d.normalized(),twist*(t-.22))
		var normal=(d+arch*(4.-8.*t)).cross(roll).normalized()
		if normal.y<0.:normal=-normal
		var edge=roll*w
		var droop=(normal*(.37+.32*h)+U*(.29-.12*rise))*w
		var wash=dye*(.55+.64*sqrt(t))
		var flutter=t*(.78+.22*rise)
		var st=offset+Vector2(0.,.991-.987*t)
		var i=m.v.size()
		# Match UV attachment and bend on the central rachis. Culled parts of
		# the two wings can fall away without opening a seam along the spine.
		m.pt(spine-edge-droop,(normal-roll*.52).normalized(),wash*.93,flutter,st-Vector2(.159,0.),style)
		m.pt(spine,normal,wash*1.16,flutter,st,style)
		m.pt(spine+edge-droop*.88,(normal+roll*.52).normalized(),wash*.84,flutter,st+Vector2(.159,0.),style)
		if k:
			m.quad(i-3,i-2,i+1,i)
			m.quad(i-2,i-1,i+2,i+1)
			if k<=3:
				var a=(k-1.)/nodes
				mid.stem(last,spine,w*(.072-a*.085),w*(.072-t*.085),dye.lerp(Color("e6c87f"),.44),M.RIB,4,false,.09,a*(.78+.22*rise),flutter)
		last=spine

# Seed each tuft by its own root. Removing a distant tuft cannot reshuffle the rest.
func tuft(p:Vector3,size:float,kind:int=-1):
	if not _room(p) or p.y<-.28 or r.normal_at(p.x,p.z).y<.64:return
	var f=stream(p,119)
	var origin=p-U*clampf(size*.085,.024,.081)
	var a=f.randf()*TAU
	var m=section(p,1)
	var near=section(p,2)
	var fine=section(p,3)
	if kind<0:
		var patch=sin(p.x*.51+p.z*.15)+sin(p.z*.88-p.x*.17)+f.randf_range(-.53,.53)
		kind=0 if patch<-.57 else (2 if patch<.15 else 1)
		if size<.37:kind=3
		elif f.randf()<.22:kind=4
	size*=f.randf_range(.89,1.23)
	var wind=Vector3(.11,0,-.04)*size
	var green=Color("458038") if not island else Color("187966")
	var lime=Color("bfd862") if not island else Color("80d69c")
	var salt=Color("dad181")
	var cool=Color("2b7545") if not island else Color("1b7e74")
	# A crouched pandanus rosette, a small beach cabbage, grass daubed with
	# salt, a pioneer tuft or the long blades of a bird's-nest fern.
	match kind:
		0,4:
			var count=f.randi_range(7,10)
			for k in count:
				var d=M.axis(a+k*GOLDEN+f.randf_range(-.42,.42))
				var t=(k+.5)/count
				var length=size*f.randf_range(.68,1.29)*(1.23 if kind==4 else 1.)
				var w=length*f.randf_range(.067,.128)*(1.47 if kind==4 else 1.)
				var delta=(d*(.75-.48*t)+U*(.23+t*.73))*length+wind
				var tone=cool.lerp(lime,t*.78)*f.randf_range(.81,1.12)
				var blade=M.RIB if kind==4 else M.BLADE
				if k==0 and f.randf()<.74:
					tone=Color("b19548")
					blade=M.DRY
				var q=origin+U*(.06*size*t)
				var body=m if k%3!=2 else near
				body.leaf(q,delta,(U*(.291-.151*t)-d*.059)*length,d.cross(U)*w,blade,tone,.46,.44,3,.34,f.randf_range(-.74,.72))
				if kind==4 and k%3==0:
					var left=d.cross(U)
					fine.leaf(q,delta*.78+left*w,(U*.179-d*.034)*length,left*w*.26,M.BLADE,tone,.28,.42,3)
		1:
			var flower=f.randf()<.28
			var base=origin+U*size*.048
			for j in 6:
				var d=M.axis(a+j*GOLDEN)
				var t=j/6.
				var top=base+(d*f.randf_range(.22,.52)+U*(.54+t*.46))*size+wind
				var tile=M.BLOOM if j==4 and flower else (M.LAUREL if j%2==1 else M.ALDER)
				var shade=green.lerp(lime,.19+t*.31)
				var body=m if j<5 else near
				var w=size*f.randf_range(.234,.358)
				body.spray(base,top,(d.cross(U)+d*.34)*w,tile,shade,.58 if tile!=M.BLOOM else .81,.36,.38)
				near.leaf(base,(d*.48+U*.309)*size,U*size*.154,d.cross(U)*size*.102,M.NET,shade,.41,.32,3,.38)
		2,3:
			var tint=green.lerp(salt,f.randf_range(.15,.48))
			for k in (3 if kind==3 else 4):
				var d=M.axis(a+k*GOLDEN)
				var h=size*f.randf_range(.53,1.04)
				m.spray(origin,origin+(U+d*.35)*h+wind,d.cross(U)*h*.46,M.REED,tint,.365,.57,.31)
			for k in 7:
				var d=M.axis(a+k*GOLDEN)
				var h=size*f.randf_range(.34,.78)
				near.leaf(origin,(d*.52+U*.64)*h+wind,U*h*.22,d.cross(U)*h*.044,M.BLADE,green.lerp(salt,f.randf()),.21,.52,2)
	if size>.33 and kind!=3:
		for j in 3:
			var d=M.axis(a+GOLDEN*j)
			var toe=p+d*size*f.randf_range(.24,.47)
			var root=r.point(toe.x,toe.z)
			if absf(root.y-p.y)<.37:
				var base=root-U*.026
				near.spray(base,root+(d*.57+U*.48)*size*.51,d.cross(U)*size*.166,M.FERN,cool,.35,.24,.22)
				near.spray(base,root+(d*.26+U*.32)*size*.62,(d.cross(U)+d*.61)*size*.111,M.FERN,cool,.32,.23,.19)
				litter(fine,root,f)
		if f.randf()<.53:runner(p,f,near,size)

# Paired, broad leaves sit low on creeping shoots. The stem follows the sand
# sample by sample; break it at ravines or at the wet edge, never bridge air.
func runner(p:Vector3,f,m,size:float):
	var a=f.randf()*TAU
	var q=p+U*.007
	var dye=Color("719743") if not island else Color("339065")
	for j in f.randi_range(4,8):
		a+=f.randf_range(-.59,.59)
		var d=M.axis(a)
		var s=clampf(size,.48,1.05)*f.randf_range(.135,.228)
		var at=q+d*s
		var root=r.point(at.x,at.z)+U*.008
		if absf(root.y-q.y)>.072 or root.y<-.115:break
		m.stem(q,root,.013,.011,Color("96a84e"),-1,3)
		for side in [-1.,1.]:
			var dir=(d.cross(U)*side+d*.43).normalized()
			var v=dir*s*.96+U*s*f.randf_range(.055,.26)
			m.leaf(root,v,U*s*.116,dir.cross(U)*s*.436,M.NET,dye*f.randf_range(.82,1.19),.28,.057,4,-.17)
		q=root

func litter(m,p:Vector3,f):
	var d=M.axis(f.randf()*TAU)
	var s=f.randf_range(.12,.39)
	var end=p+d*s
	var q=r.point(end.x,end.z)
	if absf(p.y-q.y)<.102:
		var dye=Color("9d7027").lerp(Color("b9a94f"),f.randf())
		m.leaf(p+U*.004,q-p,U*.016,d.cross(U)*s*.182,M.DRY,dye,.37,.015,4,.12)

func bracts(p:Vector3,size:float):
	if not _room(p):return
	var m=section(p,2)
	var f=stream(p,955)
	var dye=Color("be5425")
	var a=f.randf()*TAU
	var b=p-U*.06
	var top=p+U*.86*size+M.axis(a)*size*.18
	m.stem(b,top,.024,.016,Color("669342"),M.RIB,5,false,.37,0.,.22)
	for j in range(5):
		var t=float(j)*.2
		var d=M.axis(a+float(j)*GOLDEN)
		var pos=top+U*(.19*t*size)
		m.leaf(pos,(d*(.124-t*.07)+U*(.136+t*.017))*size,U*size*.046,d.cross(U)*size*.059,M.DRY,dye.lerp(Color("ffd474"),t),.12,.32,3,-.82,.21,.22)
		if j<4:m.stem(pos,pos+U*.038*size,.014,.013,dye,-1,4,false,0.,.22,.22)

# A wind-stripped frond sinks back into sand. Sample the three rails
# independently and stop before doing anything at a breach in the bank.
func salt_leaf(p:Vector3,d:Vector3,reach:float,f,m):
	var side=d.cross(U).normalized()
	var tint=Color("82522a").lerp(Color("c29a49"),f.randf_range(.14,.8))
	var style=Vector2(2,.291)
	var curve=f.randf_range(-.16,.16)*reach
	var width=reach*f.randf_range(.123,.211)
	var last=p
	var valid=0
	for k in 8:
		var t=k/7.
		var center=p+d*reach*t+side*curve*sin(t*PI)
		var q=r.point(center.x,center.z)
		if absf(last.y-q.y)>.121 or q.y<-.24 or r.normal_at(q.x,q.z).y<.87:return
		valid+=1
		last=q
	for k in valid:
		var t=k/7.
		var h=sin(t*PI)
		var center=p+d*reach*t+side*curve*h
		var q=r.point(center.x,center.z)
		var normal=r.normal_at(q.x,q.z)
		var i=m.v.size()
		var a=Vector2(.833,.986-t*.977)
		for sign_side in [-1.,0.,1.]:
			var test=q+side*width*sign_side
			var at=r.point(test.x,test.z)
			at.y+=.008+(.014+.026*h if sign_side==0. else .009*(1.+sin(t*7.9+sign_side)))
			m.pt(at,normal,tint*(.867+.117*sign_side),0.,a+Vector2(.155*sign_side,0.),style)
		if k:
			m.quad(i-3,i-2,i+1,i)
			m.quad(i-2,i-1,i+2,i+1)

func _room(p:Vector3)->bool:
	for pair in fallen:
		if p.distance_squared_to(Geometry3D.get_closest_point_to_segment(p,pair[0],pair[1]))<.038:return false
	return true

# Bleached wood follows the original footprint. One end is weathered into
# a fan of roots, the thinner end splinters, and the centre catches wrack.
func drift(p:Vector3,q:Vector3):
	var f=stream(p,933)
	var m=section(p,1)
	var near=section(p,2)
	var d=(q-p).normalized()
	var side=d.cross(U).normalized()
	var radius=f.randf_range(.116,.151)
	var k=f.randf_range(-.139,.147)
	var tone=Color("8b6547").lerp(Color("d3b98c"),f.randf_range(.17,.79))
	var vein=tone.lerp(Color("594036"),.32)
	var old=p+U*radius*.239
	var width=radius
	fallen.append([p,q])
	var count=f.randi_range(3,5)
	var bank=side*signf(f.randf()-.5)
	for i in count:
		var v=(bank*lerpf(-1.12,1.08,i/float(count-1))-d*f.randf_range(.28,.95)).normalized()
		var elbow=old+(v+U*f.randf_range(.08,.57))*radius*1.14
		var at=elbow+v*radius*f.randf_range(.61,1.875)+d*.018
		var ground=r.point(at.x,at.z)
		if absf(ground.y-p.y)>.118:continue
		var tip=ground+U*radius*f.randf_range(-.14,.32)
		m.stem(old,elbow,radius*.401,radius*.316,vein,M.WOOD,5,false,.501)
		m.stem(elbow,tip,radius*.327,radius*.123,tone,M.WOOD,5,true,.619)
		if i%2==1:near.stem(elbow,elbow+(v*.46+d*.19+U*.66)*radius,radius*.174,radius*.056,tone*1.12,M.WOOD,4,true)
	for j in range(1,7):
		var t=j/6.
		var at=p.lerp(q,t)+side*(k*sin(t*PI))
		var taper=(1.-.39*t)*radius*f.randf_range(.963,1.078)
		var end=r.point(at.x,at.z)+U*(taper*(.217+.189*sin(t*PI)))
		if absf(end.y-old.y)>.203:break
		m.stem(old,end,width,taper,tone,M.WOOD,9,j==6,.616,0.,0.,.31,(j-1.)/6.,t)
		if j in [2,4]:
			var arm=(bank*(1. if j==2 else -1.)+U*.55+d*.23).normalized()
			var knot=end+arm*radius*1.471
			m.stem(end,knot,radius*.63,radius*.424,tone*.78,M.WOOD,6)
			m.stem(knot,knot+(d*.77+arm*.34)*radius*1.92,radius*.439,radius*.218,tone,M.WOOD,5,true)
			near.stem(knot,knot+arm*radius*.91,radius*.243,.016,tone*1.13,M.WOOD,4,true)
		# Dark strips under the bleached outer fibres and raised salt knots.
		var a=old+U*width*.994
		var b=end+U*taper*.994
		near.stem(a,b,.012,.009,vein,M.BARK,4,false,.29)
		if j==5:
			near.seed(b,Vector3(.034,.014,.031),vein,M.BARK,6)
			near.seed(b+U*.012,Vector3(.021,.007,.017),tone*1.11,M.WOOD,5)
		if j==6:
			for i in 6:
				var chip=side*f.randf_range(-.61,.61)+U*f.randf_range(-.71,.71)
				near.stem(end+chip*taper*.57,end+chip*taper+d*f.randf_range(.056,.16),.024,.003,tone,M.WOOD,4)
		width=taper
		old=end
	var dir=Vector3(d.x,0,d.z).normalized()
	var lee=p+bank*.194
	var leaf=r.point(lee.x,lee.z)
	salt_leaf(leaf,(dir+bank*.214).normalized(),p.distance_to(q)*.79,f,near)
	for i in 4:
		var site=p.lerp(q,f.randf())-bank*f.randf_range(.128,.368)
		var root=r.point(site.x,site.z)
		litter(near,root,f)
		if i==1 or i==3:
			for j in 3:
				var ray=M.axis(j*GOLDEN+i)
				var ink=Color("65722c").lerp(Color("8b672e"),f.randf())
				near.leaf(root-U*.023,ray*.152+U*.083,U*.058,ray.cross(U)*.031,M.BLADE,ink,.22,.13,3)

# Sheltered eddies fill in around the original groups. No decorative object
# owns a collision or a gameplay marker. The high beach and centre stay clear.
func strand(w,shore):
	var f=stream(Vector3.ZERO,341)
	for i in 92:
		var x=f.randf_range(-44.,43.)
		var z=f.randf_range(-59.,-3.8)
		if absf(x)<5.35 or not shore._clear(x,z,3.36) or w.path_near(x,z,4.):continue
		var p=r.point(x,z)
		if p.y<-.09 or p.y>8.6 or r.normal_at(x,z).y<.81:continue
		if r.tors and r.tors.highest(x,z)>p.y+.1:continue
		var clear=true
		for other in w.reserved:
			if p.distance_squared_to(other[0])<pow(other[1]+1.42,2):clear=false;break
		if not clear:continue
		var exposed=p.y<.57
		var a=f.randf()*TAU
		var s=f.randf_range(.43,.98)*(.83 if exposed else 1.45)
		var type=2 if exposed else (1 if i%3 else 4)
		tuft(p,s,type)
		for j in f.randi_range(2,5):
			var v=p+M.axis(a+GOLDEN*j)*s*f.randf_range(.53,1.52)
			var next=r.point(v.x,v.z)
			if absf(next.y-p.y)>.48 or next.y<-.146:continue
			if w.path_near(v.x,v.z,3.16) or not shore._clear(v.x,v.z,2.32):continue
			tuft(next,s*f.randf_range(.29,.71),type if j%2 else 3)
