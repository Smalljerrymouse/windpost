extends Node3D
const MeshBatch=preload("res://alpine_mesh.gd")
const SIZE=32
const FAR_STEP=4
var zone=0
var rough=false
var bastions
var fault=Vector3(.27,.16,-.39)
var strata=PackedFloat32Array()
var shoulder=PackedFloat32Array()
var distant=false
var last_center=Vector3.INF
var reduced=false
var preparing=-1
var row_next=0
var scratch
var groups=[]
var markers=[]
var patches=[]
var r
var pal
var mat
var light=Vector3(0.72,0.82,0.29).normalized()
var ao:PackedFloat32Array
var origin=Vector2.ZERO
var span:int
var pitch:float
var shape:PackedFloat32Array
var tints:PackedColorArray
var up=Vector3.UP
var rng=RandomNumberGenerator.new()
var garden=preload("res://wind_garden.gd").new()
var relief=preload("res://relief.gd").new()

func build(ridge,world,start=Vector3.ZERO):
	r=ridge
	origin=Vector2(r.X0,r.Z0)
	shape=r.values
	span=r.STRIDE
	pitch=r.CELL
	zone=world.zone
	rough=r.rugged or r.has_meta("drift")
	if rough:
		var phase=(r.terrain_seed%81)*.078
		fault=Vector3(.43*cos(phase),.18+.12*sin(phase*1.72),.43*sin(phase))
		strata.resize(r.values.size())
		shoulder.resize(r.values.size())
	pal=world.pal
	mat=world.terrain_mat
	rng.seed=r.terrain_seed
	if world is Node and world.get("sun_position") is Vector3:
		var sunlight:Vector3=world.sun_position
		# Match the incident light in the sky. A little blue fill keeps the
		# landward cliff readable against the brighter horizon.
		light=(sunlight+Vector3(.0,.21,.24)).normalized()
	elif r.biome==4:
		light=Vector3(-0.74,0.68,0.35).normalized()
	if r.get("tors")!=null and not r.tors.list.is_empty():
		bastions=preload("res://massif_bastions.gd").new()
		bastions.prepare(r,zone,light)
		preload("res://natural_rock.gd").foothold(mat,r,bastions.summit)
	_color_field()
	if rough and r.grottes!=null:_overhangs(r.grottes)
	if r.has_meta("drift") and world is Node and world.get("climate")!=null:
		world.climate.install_skyline(r,bastions.summit if bastions!=null else r.values)
	if bastions!=null:bastions.install(self,mat,world.foliage.tor_shadows)
	# A complete 96 x 96 m block can be rendered with one call. Only
	# blocks straddling a detail boundary need separate 48 m children.
	var bundles={}
	for iz in range(0,r.NZ,SIZE):
		for ix in range(0,r.NX,SIZE):
			var batch=_horizon_block(ix,iz)
			var group_id=Vector2i(ix/(SIZE*2),iz/(SIZE*2))
			if not bundles.has(group_id):
				bundles[group_id]={"mesh":MeshBatch.new(),"children":[]}
			var group=bundles[group_id]
			group.mesh.vertices.append_array(batch.vertices)
			group.mesh.colors.append_array(batch.colors)
			group.children.append(patches.size())
			var coarse=batch.emit(self,mat,"DistantRidge")
			var bounds=coarse.get_aabb()
			var hi=_mesh_block(ix,iz) if bounds.grow(32.0).has_point(start) else null
			coarse.visible=hi==null
			patches.append({"lo":coarse,"hi":hi,"ix":ix,"iz":iz,"bounds":bounds,"mid":bounds.get_center(),"fine":hi!=null})
	for unit in bundles.values():
		var node=unit.mesh.emit(self,mat,"Foothills")
		node.visible=false
		groups.append([node,unit.children])
	_markers()
	relief.build(r,world,self)
	garden.build(self,r,world)

func _color_field():
	ao.resize(r.values.size())
	tints.resize(r.values.size())
	# Keep the packed chart and typed colours local. This pass visits
	# 102,825 vertices in a wide chart and runs before the first frame.
	var world:PackedFloat32Array=r.values
	var width:int=r.STRIDE
	var nx:int=r.NX
	var nz:int=r.NZ
	var origin_x:float=r.X0
	var origin_z:float=r.Z0
	var step_:float=r.CELL
	var coast:bool=r.biome==0
	var weather_noise:FastNoiseLite=r.local_noise
	var grain_noise:FastNoiseLite=r.terrain_noise
	var grass:Color=pal[7]
	var honey:Color=pal[8]
	var deep:Color=pal[6]
	var light_rock:Color=pal[5]
	var with_blocks:bool=bastions!=null
	var depths=PackedFloat32Array()
	if with_blocks:depths.resize(world.size())
	var b=Color("cfab71") if zone!=3 else Color("d9eefa")
	if zone==6: b=Color("bfe9d4")
	if zone==8: b=Color("d6b75d")
	if zone==9: b=Color("d58755")
	if zone==10: b=Color("c6cedd")
	var shadow=PackedFloat32Array()
	shadow.resize(width)
	shadow.fill(-1000.0)
	var skyline:PackedFloat32Array=bastions.summit if with_blocks else world
	var night:bool=r.biome==4
	var sign_x:int=1 if night else -1
	var row_start:int=0 if night else nx
	var camp:Color=grass.lerp(Color("d5bb88"),0.31)
	var solar:bool=zone in [1,7,9]
	var slots=PackedInt32Array()
	var weights=PackedVector4Array()
	if solar:
		for depth in [2.0,4.0,7.0,11.0,17.0]:
			var dx=depth*0.64/r.CELL
			var dz=depth*0.77/r.CELL
			var bx=floori(dx)
			var bz=floori(dz)
			var base=bx+bz*width
			var ax=dx-bx
			var az=dz-bz
			if ax+az<=1.0:
				slots.append_array(PackedInt32Array([base,base+1,base+width]))
				weights.append(Vector4(1.0-ax-az,ax,az,1.2+depth*0.93))
			else:
				slots.append_array(PackedInt32Array([base+width+1,base+width,base+1]))
				weights.append(Vector4(ax+az-1.0,1.0-ax,1.0-az,1.2+depth*0.93))
	var sun_x=nx-8
	var sun_z=nz-9
	var slots_count=slots.size()
	var dry_tint=Color("dee3c4") if zone==6 else Color("edd3a4")
	var wet_tint=Color("74b9aa") if zone==6 else Color("cf9f6a")
	var reef=Color("6bbdb3")
	var gem=Color("faba63") if zone!=3 else Color("a9effd")
	for zrow in range(nz+1):
		var iz:int=nz-zrow
		var z:float=origin_z-iz*step_
		var c=r.camps[clampi(roundi(r.row_of(z)/float(r.length)),0,4)]
		var offset:float=r.path[iz]
		var edge=-1000.0
		var w=r.walls[r._area(-z)]
		var ledge=absf(z+w.d)<11
		var shelf:float=r.shelf_x(w,-z) if ledge and not rough else 0.0
		var bank=1.0-smoothstep(59.,84.,-z) if coast else 0.0
		var near_shelter=not (coast and c.row==0) and absf(z-c.p.z)<9.
		var station:Vector3=c.p
		var shade_row=solar and iz<sun_z
		var mask_row=iz>1 and iz<nz-2
		var crest_now=ledge and not rough
		for index:int in range(width):
			var ix:int=row_start+sign_x*index
			var i:int=ix+iz*width
			var x:float=origin_x+ix*step_
			var h:float=world[i]
			var occlusion=0.0
			if mask_row and ix>1 and ix<nx-2:
				occlusion=clampf((world[i-1]+world[i+1]+world[i-width]+world[i+width]-h*4)*0.061,0,0.29)
				occlusion+=clampf((world[i+2]+world[i-2]+world[i+width*2]+world[i-width*2]-h*4)*0.014,0,0.13)
			# A single light-space sweep preserves distant ridge shadows on
			# every LOD. The soft penumbra is baked into the vertex colours.
			var crest=lerpf(edge,shadow[ix],0.548)-0.98
			edge=maxf(skyline[i],crest)
			shadow[ix]=edge
			var shade=smoothstep(0.16,3.45,crest-h)
			if with_blocks:
				depths[i]=crest
				shade=maxf(shade,smoothstep(.7,3.4,skyline[i]-h))
			if shade_row and ix<sun_x:
				for k in range(0,slots_count,3):
					var sample:Vector4=weights[k/3]
					var dh:float=world[i+slots[k]]*sample.x+world[i+slots[k+1]]*sample.y+world[i+slots[k+2]]*sample.z-h-sample.w
					if dh>0.:
						shade=1.12
						break
			var grain:float=weather_noise.get_noise_2d(x+137.,z)
			var climate:float=grain_noise.get_noise_2d(x,z)
			if rough:
				# The mineral seam follows the tilt of the massif. Keep one
				# continuous field across LODs, interrupted by local fractures.
				strata[i]=sin(x*fault.x+h*fault.y+z*fault.z+1.62*climate+.84*grain)
			var normal=Vector3.UP
			if (rough or coast) and ix>0 and iz>0 and ix<nx and iz<nz:
				normal=Vector3(world[i-1]-world[i+1],step_*2.,world[i+width]-world[i-width]).normalized()
				if rough:shoulder[i]=normal.dot(light)
			var stone:Color=grass.lerp(honey,clampf(0.27+climate*0.59+grain*0.14,0,1))*clampf(0.92+climate*0.15+grain*0.08,0.74,1.1)
			var distance:float=absf(x-offset)
			if distance<3.5 and not r.has_meta("drift"):
				var dirt=1.0-smoothstep(0.74,2.3,distance+grain*1.16)
				stone=stone.lerp(b,0.29*dirt)
			if bank>0. and h<11.:
				var dry:Color=dry_tint.lerp(wet_tint,clampf(0.33+climate*0.58,0,1))
				if h< -1.5: dry=dry.lerp(reef,smoothstep(1.5,5.0,-h))
				stone=stone.lerp(dry,bank*(1.0-smoothstep(1,11,h+1.5*grain)))
			if coast:
				# Sand and turf gather on flatter shoulders. Blend at shared
				# chart samples so an LOD boundary cannot split a deposit.
				var bed=1.0-smoothstep(.49,.87,normal.y+.15*grain+.083*climate)
				var sun=shoulder[i] if rough else normal.dot(light)
				var mineral=.53+.34*sun+.23*grain+.12*climate
				if rough:mineral+=.15*strata[i]
				stone=stone.lerp(deep.lerp(light_rock,clampf(mineral,0.,1.)),bed)
				stone*=lerpf(1.,clampf(.804+.302*sun,.594,1.15),.65)
			if crest_now and absf(x-shelf)<4.5:
				stone=stone.lerp(gem,0.55)
			if near_shelter and absf(x-station.x)<9.:
				var near=Vector2(x-station.x,z-station.z).length()
				stone=stone.lerp(camp,1.0-smoothstep(4.4,9,near))
			tints[i]=stone.lerp(deep,0.169*shade)
			ao[i]=(1.0-occlusion)*(1.0-0.204*shade)
	if with_blocks:bastions.shadow=depths

# A far tile keeps every sample along the four outside edges. Where the
# density changes, the fan and the near triangles meet at exactly the same
# positions. Only the terrain beyond the playable actor's vicinity is coarse.
func _mesh_vertex(index:int)->Vector3:
	return Vector3(origin.x+(index%span)*pitch,shape[index],origin.y-(index/span)*pitch)

func _horizon_block(ix:int,iz:int):
	var batch=MeshBatch.new()
	var zmax=mini(r.NZ,iz+SIZE)
	var xmax=mini(r.NX,ix+SIZE)
	var width=r.STRIDE
	var j=FAR_STEP
	if rough and r.citadel>=0 and absf(iz*r.CELL-r.Z0+SIZE*r.CELL*.5-r.walls[r.citadel].d)<58.:
		j=2
	var row_skip=width*j
	distant=true
	for z in range(iz,zmax,j):
		for x in range(ix,xmax,j):
			var first=z*width+x
			var last=first+j+row_skip
			if z>iz and z<zmax-j and x>ix and x<xmax-j:
				var ne=_mesh_vertex(first+j)
				var sw=_mesh_vertex(first+row_skip)
				_face(batch,_mesh_vertex(first),ne,sw,first,first+j,first+row_skip)
				_face(batch,_mesh_vertex(last),sw,ne,last,first+row_skip,first+j)
				continue
			var center=first+(row_skip+j)/2
			var c=_mesh_vertex(center)
			var list=PackedInt32Array()
			for n in range(j if z==iz else 1): list.append(first+n)
			for n in range(j if x==xmax-j else 1): list.append(first+j+n*width)
			for n in range(j if z==zmax-j else 1): list.append(last-n)
			for n in range(j if x==ix else 1): list.append(first+row_skip-n*width)
			var a=list[-1]
			var v=_mesh_vertex(a)
			for b in list:
				var t=_mesh_vertex(b)
				_face(batch,c,v,t,center,a,b)
				v=t
				a=b
	distant=false
	return batch

func _mesh_block(ix,iz):
	rng.seed=r.terrain_seed+ix*1009+iz*977
	var batch=MeshBatch.new()
	_append_rows(batch,ix,iz,mini(r.NZ,iz+SIZE))
	return batch.emit(self,mat,"Ridge")

func _append_rows(batch,ix:int,iz:int,zmax:int):
	var xmax=mini(r.NX,ix+SIZE)
	var width=int(r.STRIDE)
	var field=r.values
	for row in range(iz,zmax):
		# Deterministic regardless of how many frames this patch required.
		rng.seed=r.terrain_seed+ix*1009+row*977
		var z=r.Z0-row*r.CELL
		for col in range(ix,xmax):
			var j=row*width+col
			var x=r.X0+col*r.CELL
			var a=Vector3(x,field[j],z)
			var b=Vector3(x+r.CELL,field[j+1],z)
			var c=Vector3(x,field[j+width],z-r.CELL)
			var d=Vector3(x+r.CELL,field[j+1+width],z-r.CELL)
			_face(batch,a,b,c,j,j+1,j+width)
			_face(batch,d,c,b,j+width+1,j+width,j+1)

func _face(m:MeshBatch,a:Vector3,b:Vector3,c:Vector3,i:int,j:int,k:int):
	var n=(b-a).cross(c-a).normalized()
	var diffuse=n.dot(light)
	if rough and n.y<.74:
		diffuse=.64*diffuse+.12*(shoulder[i]+shoulder[j]+shoulder[k])
	var brightness=clampf(0.804+diffuse*0.302,0.594,1.15)
	var stone=1.0-smoothstep(0.47,0.81,n.y)
	var color:Color=pal[5]
	if stone>0:
		var plane=0.51+0.34*diffuse
		if rough:plane+=.08*strata[i]+.04*(strata[j]+strata[k])
		else:plane+=0.06*sin(a.y*0.79+b.x*0.28)+0.035*cos(a.z*0.4)
		color=pal[6].lerp(pal[5],clampf(plane,0.08,1.0))
		if zone==3:
			if rough:
				var glacier=Color("294570").lerp(Color("68bfdf"),smoothstep(.04,.93,plane))
				color=glacier.lerp(pal[8],smoothstep(.29,.82,n.y)*.8)
			else:color=color.lerp(pal[8],0.36*n.y)
		elif zone in [1,7]:
			var vein=strata[i]*.51+.26*strata[j]+.23*strata[k] if rough else sin(a.y*1.37+sin(a.z*0.13)*0.86+cos(a.x*0.07))
			color=color.lerp(pal[8],smoothstep(0.39,0.86,vein)*(0.36 if zone==7 else 0.15))
		elif zone==9: color=color.lerp(Color("2a2539"),0.33)
	# Keep local breaks visible against the softer coastal deposits.
	# The geometric slope still drives contact shading and rock chips.
	var facet=stone
	if zone==0 or zone==6:
		facet*=.34
		brightness=lerpf(1.,brightness,.49)
	var aa:Color=tints[i].lerp(color,facet)*brightness*ao[i]
	var bb:Color=tints[j].lerp(color,facet)*brightness*ao[j]
	var cc:Color=tints[k].lerp(color,facet)*brightness*ao[k]
	aa.a=1.0-stone
	bb.a=1.0-stone
	cc.a=1.0-stone
	m.wash(a,b,c,aa,bb,cc)
	if not distant and stone>.59 and rng.randf()<.178:
		# Paired dark and sunlit fractures. Convex combinations keep
		# each point on this facet, even at a knife edge or a cave.
		var a0=a.lerp(b,rng.randf_range(.29,.79))
		var c0=c.lerp(b,rng.randf_range(.15,.83))
		if rough and strata[i]+fault.x<0.:
			a0=a.lerp(c,rng.randf_range(.16,.68))
			c0=b.lerp(c,rng.randf_range(.14,.82))
		var span=a0.distance_to(c0)
		var d=minf(.84/maxf(span,.25),.68)
		var off=n*.009
		var middle=a0.lerp(c0,rng.randf_range(.39,.61))
		var left=middle.lerp(a0,d)+off
		var right=middle.lerp(c0,d*.86)+off
		var center=left.lerp(right,rng.randf_range(.34,.69))
		var toward=(b-a).normalized()*minf(.052,.045*span*d)
		var dark=(aa+bb+cc)/3.
		dark.a=0.
		var shade=dark*clampf(.62+strata[i]*.21 if rough else .74,.53,.82)
		m.wash(left,center-toward,right,dark*.94,shade,dark*.89)
		m.wash(right,center+toward*.85,left,dark*.94,dark*1.18,dark)

func _overhangs(caves):
	# Roof shadows affect the bedrock only, never the tread over the void.
	# The same triangles used by the sampler form the visible vault and rim.
	var sectors={}
	for q in caves.roofs:
		var c:Vector3=q.p
		var reach=q.radius+1.1
		var x0=maxi(0,floori((c.x-reach-r.X0)/r.CELL))
		var x1=mini(r.NX,ceili((c.x+reach-r.X0)/r.CELL))
		var z0=maxi(0,floori((r.Z0-c.z-reach)/r.CELL))
		var z1=mini(r.NZ,ceili((r.Z0-c.z+reach)/r.CELL))
		for z in range(z0,z1+1):
			for x in range(x0,x1+1):
				var i=z*r.STRIDE+x
				var p=_mesh_vertex(i)
				var h=caves.span(p)
				if h.y<=p.y:continue
				var blend=1.-smoothstep(h.x-.4,h.y,p.y)
				ao[i]*=1.-.39*blend
				tints[i]=tints[i].lerp(pal[6],.24*blend)
		var key=floori(-c.z/118.)
		if not sectors.has(key):sectors[key]=MeshBatch.new()
		_lip(sectors[key],q,caves.SIZE)
	for m in sectors.values():
		var node=m.emit(self,mat,"RockShelter")
		node.visibility_range_end=214.
		node.visibility_range_end_margin=9.

func _lip(m,q,size:int):
	var base:PackedVector3Array=q.base
	var caps:PackedVector3Array=q.cap
	var idx:PackedInt32Array=q.tri
	var slate=pal[6].lerp(pal[5],.56)
	if zone==9:slate=slate.lerp(Color("2a2539"),.33)
	var moss=pal[7].lerp(pal[8],.26)
	var tones=PackedColorArray()
	var underside=PackedColorArray()
	for i in caps.size():
		var p:Vector3=caps[i]
		var layer=clampf((i-1)/float(size),0.,3.)
		var grain=r.local_noise.get_noise_2d(p.x+137,p.z)
		var mix_amt=smoothstep(.28,.79,grain+.84-layer*.16)
		var tint=slate.lerp(moss,mix_amt*.87)
		tint.a=mix_amt
		tones.append(tint)
		var shade=clampf(.13+layer*.11+grain*.16,.08,.62)
		var low=pal[6].lerp(slate,shade)*(.9+.08*shade)
		low.a=0.
		underside.append(low)
	for j in range(0,idx.size(),3):
		var a=idx[j]
		var b=idx[j+1]
		var c=idx[j+2]
		var n=(caps[b]-caps[a]).cross(caps[c]-caps[a]).normalized()
		var bright=clampf(.85+.33*n.dot(light),.62,1.15)
		m.wash(caps[a],caps[b],caps[c],tones[a]*bright,tones[b]*bright,tones[c]*bright)
		n=(base[c]-base[a]).cross(base[b]-base[a]).normalized()
		bright=clampf(.92+.31*n.dot(light),.68,1.14)
		var side=1.-smoothstep(.19,.98,absf(n.y))
		var sunlit=slate.lerp(pal[5],clampf(.11+.52*n.dot(light),.02,.65))
		sunlit.a=0.
		m.wash(base[c],base[b],base[a],underside[c].lerp(sunlit,.77*side)*bright,underside[b].lerp(sunlit,.81*side)*bright,underside[a].lerp(sunlit,.66*side)*bright)
	for j in size:
		var a=caps.size()-size+j
		var b=caps.size()-size+(j+1)%size
		var n=(base[b]-base[a]).cross(caps[a]-base[a]).normalized()
		var face=slate.lerp(pal[5],clampf(.11+.52*n.dot(light),.02,.66))
		var hi=face.lerp(moss,.14)*1.06
		var lo=face.lerp(pal[6],.37)*.86
		lo.a=0.
		hi.a=.07
		m.wash(base[a],base[b],caps[b],lo,lo*.89,hi)
		m.wash(caps[b],caps[a],base[a],hi*.97,hi*1.04,lo*1.08)

func _markers():
	var batches=[]
	for i in ceili(r.DEPTH/91.):batches.append(MeshBatch.new())
	var m
	var base=Color("73493c")
	var white=Color("fff6d7")
	# Coloured arrows used the original survey. New solo cliffs can break
	# those old lines, so retain the air vents and stations only.
	for key in ([] if r.has_meta("drift") else r.posts):
		var t=r.tiles[key]
		m=batches[clampi(int(-t.p.z/91),0,batches.size()-1)]
		var sign_color=Color("ff6231") if t.lane==0 else Color("33b69f")
		var p=t.p
		var dest=r.main[mini(r.end,t.row+3)].p if t.lane==0 else r.main[mini(r.end,t.row+4)].p
		if t.lane:
			for i in r.rows[mini(t.row+4,r.end)]:
				if i.lane==t.lane: dest=i.p
		var dir=dest-p
		dir.y=0
		dir=dir.normalized()
		var side=Vector3(-dir.z,0,dir.x).normalized()
		p+=side*(1.25 if t.lane==0 else 1.45)
		p.y=r.height_at(p.x,p.z)
		m.pole(p-up*0.16,p+up*1.49,0.065,0.046,base)
		m.pole(p+up*0.35,p+up*0.63,0.073,0.065,white)
		m.pole(p+up*1.29,p+up*1.50,0.068,0.068,sign_color)
		m.stone(p+up*1.54,Vector3.ONE*0.082,white)
		var a=p+up*1.39
		var w=side*0.68
		m.tri(a,a+w+Vector3.UP*0.04,a+w-up*0.34,sign_color)
		m.tri(a,a+w-up*0.34,a-up*0.40,sign_color)
		m.tri(a+w*0.2-up*0.06,a+w*0.2-up*0.29,a+w*0.55-up*0.18,white)
		var b=p+up*1.03
		var color=sign_color
		m.quad(b-dir*0.37,b+dir*0.11,b+dir*0.11-up*0.19,b-dir*0.37-up*0.19,color)
		m.tri(b+dir*0.11+up*0.07,b+dir*0.42-up*0.095,b+dir*0.11-up*0.26,color)
	for key in r.airways:
		var t=r.tiles[key]
		m=batches[clampi(int(-t.p.z/91),0,batches.size()-1)]
		for i in 8:
			var a=t.p+Vector3(cos(i*PI/4),0,sin(i*PI/4))*1.03
			a.y=r.height_at(a.x,a.z)
			var color=Color("ffe762") if i%2 else Color("fff3b7")
			m.pole(a-up*0.13,a+up*0.26,0.09,0.0,color,5)
			m.stone(a+up*0.43,Vector3(0.04,0.08,0.04),color)
	for post in r.outposts:
		var a=r.tiles[post].p
		m=batches[clampi(int(-a.z/91),0,batches.size()-1)]
		var p=r.point(a.x+1.55,a.z)
		m.pole(p,p+up*3.1,0.086,0.072,base,7)
		m.pole(p+up*2.2,p+up*2.25,0.38,0.38,base,8)
		m.pole(p+up*2.25,p+up*2.9,0.23,0.23,Color("ffdf67"),8)
		m.pole(p+up*2.9,p+up*3.33,0.41,0.0,Color("df573a"),8)
	for set in batches:
		var node=set.emit(self,mat,"Trailhead")
		if node: markers.append(node)

func tick(p:Vector3,low:bool):
	if preparing>=0:
		# Construct the next optional patch over a few frames. Keep the old
		# mesh visible until all rows, including its full rim, are present.
		var job=patches[preparing]
		var cap=mini(r.NZ,job.iz+SIZE)
		var stop=mini(cap,row_next+(5 if low else 7))
		_append_rows(scratch,job.ix,row_next,stop)
		row_next=stop
		if stop==cap:
			job.hi=scratch.emit(self,mat,"Ridge")
			preparing=-1
			scratch=null
			last_center=Vector3.INF
	if low==reduced and last_center.distance_squared_to(p)<2.25: return
	last_center=p
	reduced=low
	relief.tick(p,low)
	garden.tick(low)
	for signpost in markers: signpost.visibility_range_end=123.0 if low else 173.0
	var cutoff=r.DEPTH+123. if r.biome==0 else (236.0 if low else 341.0)
	if rough and r.biome!=0:cutoff=345. if low else 455.
	if bastions!=null:bastions.tick(p,low)
	var max_dist=80.0 if low else 119.0
	var next=-1
	var best=INF
	for i in patches.size():
		var pair=patches[i]
		var mid=pair.mid
		var delta=Vector2(p.x-mid.x,p.z-mid.z)
		var d2=delta.length_squared()
		var visible_tile=d2<cutoff*cutoff
		var threshold=max_dist+(16.0 if pair.fine else 0.0)
		var fine=visible_tile and d2<threshold*threshold
		if fine and pair.hi==null:
			if d2<45.0*45.0:
				if preparing==i:
					scratch=null
					preparing=-1
				pair.hi=_mesh_block(pair.ix,pair.iz)
			elif d2<best:
				best=d2
				next=i
		elif not fine and pair.hi!=null and d2>(25600.0 if low else 51529.0):
			pair.hi.queue_free()
			pair.hi=null
		pair.fine=fine and pair.hi!=null
		pair.lo.visible=visible_tile and not pair.fine
		if pair.hi!=null: pair.hi.visible=pair.fine
	for group in groups:
		var united=true
		for idx in group[1]:
			if not patches[idx].lo.visible:
				united=false
				break
		group[0].visible=united
		if united:
			for idx in group[1]: patches[idx].lo.visible=false
	if next>=0 and preparing<0:
		preparing=next
		row_next=patches[next].iz
		scratch=MeshBatch.new()
