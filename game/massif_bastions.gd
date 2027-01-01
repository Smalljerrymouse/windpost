extends RefCounted
## Exposed blocks on the main wall. At climbing distances use the complete
## gameplay geometry. The far representation only sheds the interior rings.
const Batch=preload("res://alpine_mesh.gd")
const U=Vector3.UP
# Deep crevice, cool bounce, sunlight, surface, upper rim, mineral fleck.
const BED=[
	["2b384e","624e52","ab8b68","71ae57","bfdb70","f4d082"],
	["532443","943c3c","db7947","e5ac51","ffd88a","ffe295"],
	["281f49","52497d","9886b9","798eb7","c3bff4","bdeeff"],
	["162853","255474","69aecf","c5eaff","fffefe","9dfdff"],
	["21193a","463566","886a9f","43799d","97c3cf","ffc877"],
	["432446","80506e","ca836b","d99085","ffeba8","ffcc99"],
	["1e3544","356273","76979b","61ba8d","b4edbc","f3b3ac"],
	["61263b","a03f32","db7135","eba557","ffdd96","fff2c3"],
	["1e2038","2a4652","4c8573","60aa67","aed265","6effdd"],
	["1b172b","3e2737","80524e","86554d","b98b71","ff773b"],
	["191a36","343566","6373ad","58859f","a7d7df","79faff"]]
var summit:PackedFloat32Array
var shadow:PackedFloat32Array
var nx:int
var nz:int
var stride:int
var left:float
var back:float
var cell:float
var field:FastNoiseLite
var zone:int
var r
var sun:Vector3
var night:Color
var cool:Color
var warm:Color
var cap:Color
var light:Color
var accent:Color
var sectors=[]
var tree_shade={}
var labels
var clusters={}
var bloom=preload("res://drift_growth.gd").new()
var wild=preload("res://massif_oldgrowth.gd").new()
var detail=preload("res://massif_strata.gd").new()
var smoke:MeshInstance3D
var count=0
var seaward=0.
var high_tris=0
var low_tris=0
var rng=RandomNumberGenerator.new()

func prepare(route,province:int,source:Vector3):
	r=route
	zone=province
	seaward=r.DEPTH+106.
	sun=source
	night=Color(BED[zone][0])
	cool=Color(BED[zone][1])
	warm=Color(BED[zone][2])
	cap=Color(BED[zone][3])
	light=Color(BED[zone][4])
	accent=Color(BED[zone][5])
	summit=r.values.duplicate()
	nx=r.NX
	nz=r.NZ
	stride=r.STRIDE
	left=r.X0
	back=r.Z0
	cell=r.CELL
	field=r.local_noise
	# Splat the cap vertices onto the terrain grid before the common sun
	# sweep. Bias the penumbra down to avoid self-shadowing the sunny lip.
	for t in r.tors.list:
		for v:Vector3 in t.top:
			var fx=(v.x-left)/cell
			var fz=(back-v.z)/cell
			var ix=floori(fx)
			var iz=floori(fz)
			if ix<0 or ix>=nx or iz<0 or iz>=nz:continue
			var i=ix+iz*stride
			var j=i+stride
			var dx=fx-ix
			var dz=fz-iz
			summit[i]=maxf(summit[i],v.y-.72*(dx+dz))
			summit[i+1]=maxf(summit[i+1],v.y-.72*(1.-dx+dz))
			summit[j]=maxf(summit[j],v.y-.72*(1.+dx-dz))
			summit[j+1]=maxf(summit[j+1],v.y-.72*(2.-dx-dz))

func install(parent:Node3D,material,local_shadows={}):
	tree_shade=local_shadows
	labels=r.tors.get("tags")
	for t in r.tors.list:
		var id=Vector2i(floori((t.center.x+36.)/72.),floori(-t.center.z/68.))
		if not clusters.has(id):clusters[id]=[Batch.new(),Batch.new()]
		var pair=clusters[id]
		_block(t,pair[0],pair[1])
		count+=1
	for pair in clusters.values():
		var hi=pair[0].emit(parent,material,"LivingRock")
		var lo=pair[1].emit(parent,material,"BlueDistance")
		if not hi or not lo:continue
		high_tris+=pair[0].vertices.size()/3
		low_tris+=pair[1].vertices.size()/3
		lo.visible=false
		var box=hi.get_aabb()
		sectors.append([hi,lo,box.get_center(),box.size*.5])
	smoke=detail.smoke(parent)
	clusters.clear()
	shadow.clear()
	summit.clear()
	labels=null
	tree_shade={}
	r=null

func tick(p:Vector3,reduced:bool):
	# Use the distance to the nearest point of the sector, so its whole
	# contact edge remains at full resolution when an actor approaches.
	if smoke:smoke.visible=not reduced
	var cutoff=48. if reduced else 89.
	var sight=seaward if zone in [0,6] else (336. if reduced else 448.)
	for sector in sectors:
		var d=(p-sector[2]).abs()-sector[3]
		var dist=maxf(0.,d.x)**2+maxf(0.,d.y)**2+maxf(0.,d.z)**2
		var close=cutoff+(11. if sector[0].visible else 0.)
		sector[0].visible=dist<close*close
		sector[1].visible=not sector[0].visible and dist<sight*sight

func _shade(p:Vector3)->float:
	var x=clampi(roundi((p.x-left)/cell),0,nx)
	var z=clampi(roundi((back-p.z)/cell),0,nz)
	var i=z*stride+x
	var ambient=smoothstep(1.55,5.1,summit[i]-p.y)
	var umbra=smoothstep(.51,4.1,shadow[i]-p.y)
	return maxf(ambient*.79,umbra)

func _block(t,full:Batch,far:Batch):
	var n:int=t.edge.size()
	var top:PackedVector3Array=t.top
	var low:PackedVector3Array=t.bottom
	var tri:PackedInt32Array=t.tri
	if n<3 or top.is_empty() or low.size()!=top.size():return
	rng.seed=r.terrain_seed*59+int(t.idx)*29191+219
	var tag:String=labels[t.idx] if labels!=null and t.idx>=0 and t.idx<labels.size() else "rock"
	var tree:Vector4=tree_shade.get(t.idx,Vector4.ZERO)
	var velvet:Color=[Color("bc5638"),Color("bb7744"),Color("a44856"),Color("c76b61"),Color("995555"),Color("c9905c")][posmod(t.idx,6)]
	var struck=tag in ["block","needle","eave","talus","wedge","fin"]
	var special=tag in ["cap","trunk","spire","isle","bulk"]
	var bay=r.walls[r._area(-t.center.z)] if special else {}
	var water:float=bay.get("water",-9999.)
	var basalt=Color("28323c") if zone==10 else Color("251f26")
	var ore=Color("ab9f84") if zone==10 else Color("774137")
	var strata=posmod(t.idx*37,23)*.09
	var cast=rng.randf_range(.08,.64)
	var body:Color=cool.lerp(warm,cast)
	var tint:Color=warm.lerp(light,.12+rng.randf()*.12)
	var rock=PackedColorArray()
	var mantle=PackedColorArray()
	var skirt=PackedColorArray()
	var shoulder=PackedColorArray()
	var lip=PackedVector3Array()
	var shape=rng.randf_range(.55,1.)
	var turn=rng.randf_range(-.94,.94)
	for i in top.size():
		var v=top[i]
		var layer:int=0 if i==0 else 1+int((i-1)/n)
		var grain=field.get_noise_2d(v.x+49.,v.z-.39*v.y)
		var band=clampf(.44+.54*grain+.1*sin(v.y*.37+v.z*.21+v.x*turn),.07,.9)
		var shade=_shade(v)
		var surface:Color=body.lerp(tint,band).lerp(night,shade*.29)
		if zone==3:
			var ice=clampf(.20+.39*grain+.27*turn-.16*shade,.0,.8)
			surface=surface.lerp(Color("70e3f0"),ice*.37)
			if layer==3:surface=surface.lerp(cap,.12+.12*band)
		var snow=smoothstep(.07,.8,band+.2)
		var frost:Color=cap.lerp(light,snow)
		if zone in [3,5]:frost=frost.lerp(light,.37)
		var amount=1.-smoothstep(1.65,3.91,float(layer)-.84*grain+(1.-shape)*.69)
		if layer>=4:amount=0.
		if zone==3:
			# Even from the foot of a tall cliff the snow must be visible.
			# Wind breaks up the lower edge into a scalloped cornice.
			var load_=float(layer)-.59*grain+.26*turn
			amount=1.-smoothstep(2.74,4.12,load_)
			if layer==4:amount*=.71
			frost=frost.lerp(light,.66)
		if zone==9:amount*=.56
		frost=frost.lerp(cool,shade*(.23 if zone==3 else .56))
		var base:Color=night.lerp(cool,clampf(.81-.30*_shade(low[i])+grain*.38,.22,.96))
		if zone==3:base=base.lerp(warm,.065)
		if not special:
			var anchor=smoothstep(-.6,3.55,r.height_at(low[i].x,low[i].z)-low[i].y)
			base=base.lerp(night,anchor*.32)
		if struck:
			# Surfaces split together also weather together. Use world-space
			# deposits over several pieces, fading out on the darker lee side.
			var ripples=.46*grain+.37*field.get_noise_2d(v.x*3.7+v.y*1.26,v.z*2.77)
			var wet=clampf(.52+ripples-.22*turn-.24*shade,.05,.98)
			if zone==2:
				var rain=Color("24454f").lerp(Color("71c6a7"),wet)
				var wash=Color("313963").lerp(Color("a38aba"),band)
				frost=rain.lerp(Color("96e3cb"),.31*wet)
				amount=clampf((1.-smoothstep(2.37,4.22,float(layer)+.67*ripples))*smoothstep(.09,.52,wet),.0,1.)
				surface=wash.lerp(Color("286377"),.68*wet).lerp(Color("292039"),.51*shade)
				base=base.lerp(Color("182c40"),.34+.24*wet)
			elif zone==3:
				frost=Color("9fcfdf").lerp(Color("fff8ee"),clampf(.74+.22*grain-.69*shade,.06,1.))
				var glaze=Color("196782").lerp(Color("77e2df"),wet)
				surface=surface.lerp(glaze,.65-.18*shade)
				amount=clampf(1.-smoothstep(3.08,4.28,float(layer)+.95*ripples+.12*turn),0.,1.)
				base=base.lerp(Color("236e78"),.21+.27*wet)
			elif zone in [1,7]:
				var soil=sin(.34*v.y+.041*v.x-.074*v.z+.82*ripples)*.5+.5
				surface=surface.lerp(Color("8b3a28").lerp(Color("ffc172"),soil),.26+.22*wet)
				frost=frost.lerp(Color("ffdfa7"),.37*wet)
			elif zone in [0,6,8]:
				frost=frost.lerp(Color("bbdd75"),.24*wet)
				amount=clampf(1.-smoothstep(2.28,4.11,float(layer)+.84*ripples),0.,1.)
			surface=surface.lerp(night,shade*.23)
			base=base.lerp(night,.19*_shade(low[i]))
		if tree.w>.001:
			# One tree casts onto its own tread only. A top-down mask
			# would also paint the shadow onto the underside and ground.
			var dx=(v.x-tree.x)/tree.w
			var dz=(v.z-tree.z)/tree.w
			var lobe=(dx*.65-dz*.76+.25)**2*1.96+(dx*.76+dz*.65)**2*5.92
			var contact=1.-.34*(1.-smoothstep(.01,1.,lobe))
			frost*=contact
			surface*=contact
		match tag:
			"cap":
				# Pores gather at the darker lip. The gills and stem reflect
				# only a little amber light from the thin rim above them.
				surface=velvet.lerp(Color("502e31"),.21+.28*shade)
				frost=velvet.lerp(Color("efac64"),.08+.19*band)
				frost=frost.lerp(Color("62314a"),.38*shade)
				amount=1.-smoothstep(2.26,4.,float(layer)+grain*.42)
				base=Color("443837").lerp(Color("a4865b"),.19+.40*band+.10*(i%2))
				if layer>=3:base=base.lerp(Color("e2bc88"),.34+.07*(i%2))
				base=base.lerp(Color("303830"),(1.-smoothstep(water-.46,water+2.93,low[i].y))*.80)
			"trunk":
				surface=Color("392e2c").lerp(Color("977246"),.15+.60*band)
				frost=Color("42653a").lerp(Color("90a853"),band)
				amount=1.-smoothstep(1.72,4.,float(layer)+grain)
				base=Color("262c25").lerp(Color("604331"),.13+.55*band)
			"spire","bulk","isle":
				var frost_peak=zone==10
				var scale=clampf(.34+.30*grain+.19*sin(low[i].y*.43+strata+float(i)*.73),.05,.84)
				surface=basalt.lerp(ore,(.11+band*.45)*(1.-.39*shade))
				base=basalt.lerp(ore,scale*.69)
				if frost_peak:
					frost=Color("62746f").lerp(Color("bdc9b3"),.27+.59*band)
					base=base.lerp(Color("a4b5bd"),.76*(1.-smoothstep(water-2.,water+16.,low[i].y)))
				else:
					frost=Color("745040").lerp(Color("c28e60"),band)
					base=base.lerp(Color("92402b"),.41*(1.-smoothstep(water-.1,water+1.5,low[i].y)))
				amount=1.-smoothstep(1.86,3.86,float(layer)+grain*.61)
				if tag=="bulk":amount*=.42
			"arch":
				surface=Color("2a3541").lerp(Color("465b67"),band)
				frost=Color("8c8473").lerp(Color("b8cec1"),.51+.31*band)
				base=Color("262537").lerp(Color("445564"),.22+.31*band)
				amount=1.-smoothstep(2.,3.8,float(layer)+grain*.5)
		frost.a=1.
		surface.a=.82 if tag=="cap" else .0
		rock.append(surface)
		mantle.append(surface.lerp(frost,amount))
		base.a=.67 if tag=="cap" and layer>1 else .0
		skirt.append(base)
		if layer==4:
			# Split the broad vertical faces at shared, uneven heights.
			# Every additional point stays on the collision plane.
			var width=clampf(.47+.44*grain-.32*sin(turn*1.96+float(i)*.91),.09,.89)
			lip.append(v.lerp(low[i],width))
			var seam=surface.lerp(cool,width*.58)
			if zone==3:
				seam=seam.lerp(Color("61c1db"),clampf(.16-.13*shade+.29*grain,.06,.29))
			if zone in [1,7]:
				seam=seam.lerp(accent,clampf(.13-.21*grain,0.,.34))
			if tag=="cap":
				seam=velvet.lerp(Color("ead2a4"),.33+.27*grain)
			elif tag=="trunk":
				seam=Color("422c26").lerp(Color("9c7246"),.08+.57*band)
			elif tag in ["bulk","isle","spire"]:
				seam=basalt.lerp(ore,.12+.36*band)
				if zone==10:seam=seam.lerp(Color("b1c5d0"),.56*(1.-smoothstep(water-.7,water+9.,lip[-1].y)))
			elif tag=="arch":
				seam=Color("3c4256").lerp(Color("5c8191"),smoothstep(.11,.87,band))
			seam.a=.84 if tag=="cap" else .0
			shoulder.append(seam)
	for k in range(0,tri.size(),3):
		var a=tri[k]
		var b=tri[k+1]
		var c=tri[k+2]
		_face(full,top,rock,mantle,a,b,c)
		_foot(full,low,skirt,c,b,a)
		# The bottom fan of a boulder would turn each stalk into a cone
		# and leave the flared roots floating above the water at range.
		if special:_foot(far,low,skirt,c,b,a)
	for i in n:
		var a:int=t.edge[i]
		var b:int=t.edge[(i+1)%n]
		var face:Vector3=(low[a]-top[a]).cross(top[b]-top[a]).normalized()
		if face.dot(top[a]-t.center)<0.:face=-face
		var bright=.81+.44*face.dot(sun)
		var aa=rock[a]*bright
		var bb=rock[b]*bright
		if struck and zone in [0,2,6,8]:
			aa=aa.lerp(mantle[a]*maxf(.83,bright),.7)
			bb=bb.lerp(mantle[b]*maxf(.83,bright),.7)
		if zone==3:
			aa=mantle[a]*maxf(.79,bright)
			bb=mantle[b]*maxf(.79,bright)
		var cc=skirt[a].lerp(rock[a],.16)*bright
		var dd=skirt[b].lerp(rock[b],.21)*bright
		if t.bound>=2.8 and lip.size()==n:
			var j=(i+1)%n
			var u=lip[i]
			var v=lip[j]
			var seama=shoulder[i]*bright
			var seamb=shoulder[j]*bright
			var joint=.83+.22*rng.randf()
			full.wash(top[a],u,top[b],aa,seama*joint,bb*1.03)
			full.wash(top[b],u,v,bb,seama,seamb)
			full.wash(u,low[a],v,seama*.92,cc,seamb*joint)
			full.wash(v,low[a],low[b],seamb*.97,cc,dd)
		else:
			full.wash(top[a],low[a],top[b],aa,cc,bb)
			full.wash(top[b],low[a],low[b],bb*.98,cc,dd)
		far.wash(top[a],low[a],top[b],aa,cc,bb)
		far.wash(top[b],low[a],low[b],bb*.98,cc,dd)
		# Exact edge vertices keep the silhouette and seams between blocks.
		if t.bound>2.15 and top.size()==1+4*n:
			var u=1+n+i
			var v=1+n+(i+1)%n
			_face(far,top,rock,mantle,0,u,v)
			_face(far,top,rock,mantle,u,a,b)
			_face(far,top,rock,mantle,u,b,v)
		else:_face(far,top,rock,mantle,0,a,b)
		if not special:_foot(far,low,skirt,0,b,a)
	if struck:bloom.draw(full,t,r,zone,body)
	if tag=="cap":detail.cap(full,far,t,velvet)
	elif tag=="trunk":wild.old_tree(full,far,t,water,bay)
	elif tag in ["spire","isle","bulk"]:
		detail.carve(full,far,t,water,zone,tag)
		if tag=="bulk":wild.ribs(full,far,t,water,zone,tag)

func _face(m:Batch,positions:PackedVector3Array,rock:PackedColorArray,mantle:PackedColorArray,a:int,b:int,c:int):
	var p=positions[a]
	var q=positions[b]
	var s=positions[c]
	var normal=(q-p).cross(s-p).normalized()
	if normal.y<0.:normal=-normal
	var diffuse=normal.dot(sun)
	var bright:float=clampf(.81+.34*diffuse,.56,1.14)
	var up=smoothstep(.34,.82,normal.y)
	if zone==3:
		up=.37+.63*smoothstep(.28,.83,normal.y) if r.has_meta("drift") else .82+.18*smoothstep(.08,.71,normal.y)
		bright=maxf(bright,.89+.14*normal.y)
	var aa=rock[a].lerp(mantle[a],up)*bright
	var bb=rock[b].lerp(mantle[b],up)*bright
	var cc=rock[c].lerp(mantle[c],up)*bright
	m.wash(p,q,s,aa,bb,cc)

func _foot(m:Batch,positions:PackedVector3Array,skirt:PackedColorArray,a:int,b:int,c:int):
	var p=positions[a]
	var q=positions[b]
	var s=positions[c]
	var normal=(q-p).cross(s-p).normalized()
	if normal.y>0.:normal=-normal
	var bright:float=clampf(.89+.22*normal.dot(sun)+.12*(1.+normal.y),.71,1.12)
	m.wash(p,q,s,skirt[a]*bright,skirt[b]*bright,skirt[c]*bright)
