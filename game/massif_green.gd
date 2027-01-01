extends RefCounted
## Terrain-independent models, deterministic woodland patches and a compact
## overhead contact map. Every stand is static apart from the wind shader.
const Canopy=preload("res://grove_stands.gd")
var grove=Canopy.new()
var fringe=preload("res://grove_understory.gd").new()
const Botany=preload("res://massif_botany.gd")
const Batch=preload("res://alpine_mesh.gd")
const UP=Vector3.UP
const X=Vector3.RIGHT
const Z=Vector3.BACK
const FIR=0
const TREE=1
const ROCK=2
const BUSH=3
const HERBS=4
const BLOOMS=5
const WALL=6
const LODS=[235.0,230.0,102.0,79.0,42.0,51.0,61.0]
const SHORT=[139.0,130.0,65.0,47.0,23.0,30.0,35.0]
const WIND="""
shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled;
uniform vec3 mist;
uniform vec3 daylight=vec3(1.0);
uniform vec2 haze;
uniform float phase;
uniform float push;
uniform float flex;
uniform float limit;
uniform vec3 key_direction;
uniform float leaves;
varying float eye;
void vertex(){
	vec3 place=MODEL_MATRIX[3].xyz;
	float dist=length(place-CAMERA_POSITION_WORLD);
	float falloff=1.0-smoothstep(0.80,1.0,dist/limit);
	float growth=clamp(VERTEX.y,0.0,1.0);
	float f=sin(place.x*0.47+place.z*0.23+phase*1.92);
	float wave=(f*0.5+0.47*sin(phase*2.73+place.x*0.61-place.z*0.37));
	// Stable hue per plant. The crown keeps a cooler lee side, even if
	// its model is instanced at a different angle on a steep shoulder.
	float hue=fract(dot(place.xz,vec2(.337,.651)))-.5;
	vec3 axis=mat3(MODEL_MATRIX)*vec3(VERTEX.x,0.,VERTEX.z);
	float directional=dot(axis,key_direction)*inversesqrt(.003+dot(axis,axis));
	vec3 wash=vec3(1.)+hue*vec3(.21,.105,-.117)*leaves;
	float lightness=.891+.17*growth+.121*directional;
	COLOR.rgb*=wash*mix(.986,lightness,leaves);
	VERTEX.x+=growth*growth*flex*(wave+push);
	VERTEX.y-=max(0.,VERTEX.y)*(1.0-falloff);
	vec3 view=(MODELVIEW_MATRIX*vec4(VERTEX,1.0)).xyz;
	float d=length(view);
	eye=length(view.xy);
	COLOR.rgb=mix(COLOR.rgb*daylight,mist,smoothstep(haze.x,haze.y,d)*0.92);
}
void fragment(){
	if(-VERTEX.z<4.0){
		float window=(1.0-smoothstep(0.34,0.95,eye))*(1.0-smoothstep(2.8,4.0,-VERTEX.z));
		window=max(window,1.0-smoothstep(0.42,0.78,-VERTEX.z));
		if(fract(dot(floor(FRAGCOORD.xy),vec2(0.75487766,0.5698403)))<window) discard;
	}
	ALBEDO=COLOR.rgb;
}
"""
const Surface=preload("res://massif_surface.gd")
var biome:int
var zone:int
var wind_shader:Shader
var route
var pal:Array
var rng=RandomNumberGenerator.new()
var forest=FastNoiseLite.new()
var map_w:int
var map_h:int
var left:float
var back:float
var apron:Image
var cover:Image
var clouds={}
var shapes=[]
var materials=[]
var stands={}
var draws=[]
var counts=[0,0,0,0,0,0,0]
var tor_shadows={}
var tor_trees=0
var tor_herbs=0
var moraine_trees=0
var visibility=Vector2(28,285)
var state_low=false
var rock_batches=[]
var silhouettes={}
var lod_origin=Vector3.INF
var ground:ShaderMaterial

func install(w):
	route=w.route
	pal=w.pal
	biome=w.biome
	zone=w.zone
	wind_shader=preload("res://shader_depot.gd").take(WIND)
	rng.seed=w.layout_code*5071+84911*w.layout_stage+7
	forest.seed=int(rng.randi()%2147483647)
	forest.noise_type=FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	forest.frequency=0.023
	forest.fractal_octaves=3
	visibility=w.haze_span(false)
	map_w=roundi(route.NX*route.CELL)
	map_h=roundi(route.NZ*route.CELL)
	left=route.X0
	back=route.Z0-map_h
	apron=Image.create_empty(map_w,map_h,false,Image.FORMAT_L8)
	apron.fill(Color.BLACK)
	for t in route.tiles: _reserve(t.p,4.25 if t.get("sign",false) else 2.62)
	for i in range(-roundi(route.DEPTH)-6,7):
		_reserve(Vector3(route.trail_x(i),0,i),2.12)
	var prev=Vector3.ZERO
	for q in route.safe_line:
		var distance=ceili(Vector2(q.x-prev.x,q.z-prev.z).length())
		for j in range(distance+1):
			_reserve(prev.lerp(q,float(j)/maxi(distance,1)),2.55)
		prev=q
	for bridge in route.bridges:
		var steps=ceili(bridge.from.distance_to(bridge.to))
		for j in range(steps+1):
			_reserve(bridge.from.lerp(bridge.to,float(j)/maxi(1,steps)),2.4)
	for t in route.camps: _reserve(t.p,6.5)
	for marker in w.reserved: _reserve(marker[0],marker[1])
	for basin in w.basins:
		var bounds:Rect2=basin[0].grow(3.2)
		var area=Rect2i(bounds.position.x-left,bounds.position.y-back,ceilf(bounds.size.x)+2,ceilf(bounds.size.y)+2)
		area=area.intersection(Rect2i(0,0,map_w,map_h))
		if area.has_area():apron.fill_rect(area,Color.WHITE)
	for a in route.passages:
		var hole=Rect2i(floori(a.x-left-a.w)-3,floori(a.z-back-a.l)-3,ceili(a.w*2)+7,ceili(a.l*2)+7)
		hole=hole.intersection(Rect2i(0,0,map_w,map_h))
		if hole.has_area(): apron.fill_rect(hole,Color.WHITE)
	if route.shore():
		apron.fill_rect(Rect2i(0,map_h-87,map_w,87),Color.WHITE)
	cover=Image.create_empty(map_w*2,map_h*2,false,Image.FORMAT_RGBA8)
	cover.fill(Color.BLACK)
	for q in w.shade_requests: _stamp(q[0],q[1],q[2])
	_camp_shadows(w)
	for i in range(7): _model(i,w)
	_woods(w)
	_sward()
	if route.get("tors")!=null:
		_rock_gardens(w)
		if route.citadel>=0:_moraine(w)
	_finish(w)
	grove.attach(w,draws)
	fringe.build(w,self,grove.maker)
	fringe.tick(0.,false,visibility,materials[0])
	cover.convert(Image.FORMAT_R8)
	cover.generate_mipmaps()
	var shadow_map=ImageTexture.create_from_image(cover)
	var source=preload("res://shader_depot.gd").take(Surface.GROUND)
	ground=w.terrain_mat
	ground.shader=source
	ground.set_shader_parameter("scattered",1. if route.has_meta("drift") else 0.)
	ground.set_shader_parameter("ground_bounds",Vector4(left,back,map_w,map_h))
	var texture=Surface.texture_field(route.terrain_seed)
	ground.set_shader_parameter("grain",texture)
	w.sky_ink.set_shader_parameter("turbulence",texture)
	w.sky_ink.set_shader_parameter("mantle",1.)
	w.pm.set_shader_parameter("wear",texture)
	w.pm.set_shader_parameter("beam_axis",w.sun_position)
	w.pm.set_shader_parameter("patina",1.)
	ground.set_shader_parameter("sky_edge",w._rgb(pal[1]))
	ground.set_shader_parameter("sky_top",w._rgb(pal[0]))
	ground.set_shader_parameter("beam",w._rgb(pal[13]))
	ground.set_shader_parameter("key_direction",w.sun_position)
	for i in 3:
		var bay=Vector3(1.,-1.,0.)
		if i<w.basins.size():
			var b=w.basins[i]
			bay=Vector3(-b[0].end.y-1.,-b[0].position.y+1.,b[1])
		ground.set_shader_parameter(["bay_a","bay_b","bay_c"][i],bay)
	ground.set_shader_parameter("details",1.0)
	ground.set_shader_parameter("province",float(zone))
	ground.set_shader_parameter("nocturne",1.0 if biome==4 else (0.58 if biome==2 else 0.29))
	if not route.camps.is_empty():
		cover=Image.create_empty(map_w*2,map_h*2,false,Image.FORMAT_RGBA8)
		cover.fill(Color.BLACK)
		_weathered_road(w)
		for camp in route.camps:
			if not w.station_frames.has(camp.row):
				_stamp(Vector3(-2.38,0,0.12),2.14,false)
				continue
			_stamp(w.station_frames[camp.row]*(camp.p+Vector3(-1.81,0,1.48)),4.91,false)
			_stamp(w.station_frames[camp.row]*(camp.p+Vector3(2.46,0,-0.37)),3.27,false)
		if biome==4:
			for p in w.places.anchors: _stamp(p,9.0,false)
			for t in route.outposts: _stamp(route.tiles[t].p,4.5,false)
		cover.convert(Image.FORMAT_RG8)
		cover.generate_mipmaps()
		ground.set_shader_parameter("warmth",ImageTexture.create_from_image(cover))
	w.terrain_mat.set_shader_parameter("mist",w._rgb(pal[2]))
	w.terrain_mat.set_shader_parameter("haze",visibility)
	w.terrain_mat.set_shader_parameter("cover",shadow_map)
	w.terrain_mat.set_shader_parameter("coastal",1.0 if route.shore() else 0.0)
	w.terrain_mat.set_shader_parameter("sea",route.sea_level(0.0) if route.shore() else -999.0)
	apron=null
	cover=null
	clouds.clear()
	stands.clear()

func _reserve(p:Vector3,r:float):
	var x=int(floor(p.x-left))
	var z=int(floor(p.z-back))
	var size=ceili(r)
	var rect=Rect2i(x-size,z-size,2*size+1,2*size+1)
	rect=rect.intersection(Rect2i(0,0,map_w,map_h))
	if rect.has_area(): apron.fill_rect(rect,Color.WHITE)

func _forbidden(x:float,z:float) -> bool:
	if x<left or x>=left+map_w or z<back or z>=back+map_h:return true
	return apron.get_pixel(floori(x-left),floori(z-back)).r>0.0

func _weathered_road(w):
	# The green channel shares the hearth map. Trail marks follow the
	# existing footpath, never the private route solver through open cliffs.
	var brushes=[]
	for r in range(2,6):
		var brush=Image.create_empty(2*r+1,2*r+1,false,Image.FORMAT_RGBA8)
		for x in range(-r,r+1):
			for z in range(-r,r+1):
				var d=(x*x+.74*z*z)/float(r*r)
				brush.set_pixel(x+r,z+r,Color(0.,1.,0.,.515*(1.-smoothstep(.05,1.,d))))
		brushes.append(brush)
	var z=1.
	while z>=-route.DEPTH:
		var x=route.trail_x(z)
		if not w.in_basin(x,z,1.) and route.normal_at(x,z).y>.64:
			var grain=route.local_noise.get_noise_2d(x*1.42,z)
			var offset=grain*1.13+.17*sin(z*1.62)
			var i=clampi(roundi(1.4+grain*2.82+.37*cos(z*1.1)),0,3)
			var dst=Vector2i(roundi((x-left+offset)*2.),roundi((z-back)*2.))-Vector2i.ONE*(i+2)
			cover.blend_rect(brushes[i],Rect2i(0,0,5+2*i,5+2*i),dst)
		z-=.58

func _camp_shadows(w):
	# Project the ground contact of the fabric and poles in the rotated
	# station frame. The sun direction stays in world space.
	var cast=Vector3(0.64 if biome==4 else -0.64,0,0.77)
	for camp in route.camps:
		var frame=w.station_frames.get(camp.row)
		if frame==null:
			_stamp(Vector3(2.7,0,-0.52),1.57,true)
			continue
		var center=camp.p
		for x in [-0.58,0.0,0.58]:
			for z in [-0.66,0.60]:
				var q=frame*(center+Vector3(-2.55+x,0,-0.32+z))
				_stamp(q,1.17,false)
				_stamp(q+cast*0.94,1.26,false)
		var mail=frame*(center+Vector3(2.21,0,-0.21))
		_stamp(mail,1.72,true)
		_stamp(mail+cast*1.16,0.92,false)
		_stamp(frame*w._camp_mast(camp),3.27,true)
		var parcel=frame*(center+Vector3(2.72,0,0.81))
		_stamp(parcel,1.02,false)
	for a in route.passages:
		for z in range(-ceili(a.l)+1,ceili(a.l),3):
			for x in range(-ceili(a.w)+1,ceili(a.w),3):
				if route.vaults.has(a.area) and route.vaults[a.area].span(a.x+x,a.z+z).y< -9000.:continue
				_stamp(Vector3(a.x+x,0,a.z+z),3.16,false)

func _stamp(p:Vector3,size:float,long_cast:bool):
	# Images are cached by apparent radius in half-metre pixels. Soft, cool
	# shadows keep trunks anchored even when the grass detail LOD is hidden.
	var r=clampi(roundi(size*2.0),1,19)
	var key=r if long_cast else -r
	if not clouds.has(key):
		var mask=Image.create_empty(2*r+1,2*r+1,false,Image.FORMAT_RGBA8)
		for i in range(-r,r+1):
			for j in range(-r,r+1):
				var dx=i/float(r)
				var dz=j/float(r)
				var size2=dx*dx+dz*dz
				var alpha=0.63*(1.0-smoothstep(0.0,0.95,size2))
				if long_cast:
					if biome==4: dx=-dx
					var depth=-0.64*dx+0.77*dz
					var side=0.77*dx+0.64*dz
					var lobe=pow((depth-0.45)/0.54,2.0)+pow(side/0.32,2.0)
					alpha=maxf(1.0-smoothstep(0.0,0.065,size2),0.79*(1.0-smoothstep(0.17,1.0,lobe)))
				mask.set_pixel(i+r,j+r,Color(1,0,0,alpha))
		clouds[key]=mask
	var mask:Image=clouds[key]
	var center=Vector2i(roundi((p.x-left)*2),roundi((p.z-back)*2))
	cover.blend_rect(mask,Rect2i(Vector2i.ZERO,mask.get_size()),center-Vector2i(r,r))

func _woods(w):
	var limit=[0.16,0.32,0.32,0.27,0.23,0.21][biome]
	for zi in floori((map_h-9.)/4.35):
		var root=back+3.+zi*4.35
		var middle=route.trail_x(root)
		for xi in floori((map_w-4.4)/4.36):
			var x=left+2.6+xi*4.36+rng.randf_range(-1.53,1.53)
			var z=root+rng.randf_range(-1.48,1.48)
			if _forbidden(x,z) or absf(x-middle)<2.61: continue
			var n=forest.get_noise_2d(x,z)
			var close=absf(x-middle)<13.2
			var chance=rng.randf()
			var kind=-1
			if n>limit-(0.032 if close else 0.0) and chance<0.61 and absf(x-middle)>3.24:
				kind=FIR if rng.randf()<(0.68 if biome!=1 else 0.18) else TREE
			elif n<-0.21 and chance<0.71:
				kind=ROCK
			elif absf(n)<0.24 and chance<0.42:
				kind=BUSH
			elif chance<0.27: kind=ROCK
			if kind==-1: continue
			var normal:Vector3=route.normal_at(x,z)
			if normal.y<0.56:
				if rng.randf()<0.53: continue
				kind=WALL
			elif normal.y<0.805 and kind in [TREE,FIR]:
				kind=ROCK
			var p=Vector3(x,route.height_at(x,z),z)
			if biome==0 and p.y<0.3: continue
			if kind==FIR or kind==TREE:
				var h=rng.randf_range(3.1,7.4)+clampf(n,0.0,1.0)*1.4
				if close: h*=0.82
				if biome==2: h*=0.78
				if w.arrival.blocks_view(p,h): continue
				var radius=h*(0.046 if kind==FIR else 0.059)
				w.trunks.append({"p":p,"radius":radius})
				_add(kind,p-UP*0.08,UP,h)
				_stamp(p,h*0.93,true)
			elif kind==ROCK:
				var size=rng.randf_range(0.46,1.94)
				if close: size*=0.54
				_add(ROCK,p,UP,size)
				_stamp(p,size*0.92,false)
			elif kind==BUSH:
				var size=rng.randf_range(0.38,1.23)
				_add(BUSH,p,normal,size)
				_stamp(p,size*0.89,false)
			else:
				_add(WALL,p,normal,rng.randf_range(0.56,1.45))

func _sward():
	# Dense grasses in the centre of each meadow, wind-sheltered clusters
	# elsewhere. Keep the line between route markers readable.
	for zi in floori((map_h-6.)/2.11):
		var root=back+3.3+zi*2.11
		var center=route.trail_x(root)
		for xi in floori((map_w-3.)/2.11):
			var x=left+2.8+xi*2.11+rng.randf_range(-0.86,0.86)
			var z=root+rng.randf_range(-0.86,0.86)
			var close=absf(x-center)<22.0
			if not close and rng.randf()>0.32: continue
			if absf(x-center)<2.21 or _forbidden(x,z): continue
			var n=forest.get_noise_2d(x+409.7,z-177.0)
			if n<(-0.27 if close else -0.092): continue
			if biome==3 and n<0.17: continue
			var normal:Vector3=route.normal_at(x,z)
			if normal.y<0.60: continue
			var p=Vector3(x,route.height_at(x,z),z)
			if biome==0 and p.y<0.18: continue
			var scale=rng.randf_range(0.56,1.31)
			var kind=HERBS if n<0.18 or rng.randf()<0.57 else BLOOMS
			_add(kind,p,normal,scale)
			if close and n>0.13:
				var other=p+Vector3(0.53,0,-0.29)
				if not _forbidden(other.x,other.z):
					other.y=route.height_at(other.x,other.z)
					_add(HERBS,other,normal,scale*0.88)

func _rock_gardens(w):
	# Creep out from the lee shoulder rather than occupying the flat centre.
	# All instances, including trees on rocks, use the common forest renderer.
	rng.seed=route.terrain_seed*14537+7281
	var blocks=route.tors
	var labels=blocks.get("tags")
	var gale=Vector3(1. if route.terrain_seed%2 else -1.,0.,.21).normalized()
	var crown_sites=[]
	var first_scarp=route.get_meta("drift",{}).get("first",blocks.list.size())
	for t in blocks.list:
		var weathered=t.idx>=first_scarp
		if not weathered and labels!=null and t.idx>=0 and t.idx<labels.size() and labels[t.idx]!="rock":continue
		if weathered:
			# Preserve the silhouette of a few bare teeth even inside a
			# thicket. Vegetation grows in patches and thins above the lee.
			var moisture=forest.get_noise_2d(t.center.x+t.center.y*.21,t.center.z)
			if zone in [9,10]:continue
			if rng.randf()>clampf((.65 if zone in [0,2,3,8] else .32)+moisture*.83,.03,.99):continue
		var size:float=t.bound
		if size<2.84 or t.edge.is_empty():continue
		if w.in_basin(t.center.x,t.center.z,size):continue
		var tree=size>5.1 and rng.randf()<clampf(.47+.053*(size-6.),.34,.95)
		if weathered:
			tree=size>4.3 and zone in [0,1,2,3,4,5,6,8] and rng.randf()<(.69 if zone in [2,3,8] else .31)
		var n=t.edge.size()
		var first=rng.randi_range(0,n-1)
		var root=Vector3.INF
		var normal=UP
		for i in mini(n,6):
			var idx=1+(first+i*3)%n
			var v=t.top[idx].lerp(t.top[idx+n],.74)
			var h=t.span(v).y
			if h< -9000. or t.normal.y<.76:continue
			normal=t.normal
			v.y=h
			if v.y<route.height_at(v.x,v.z)+.16:continue
			if blocks.highest(v.x,v.z)>h+.08:continue
			if route.roof(v)<v.y+4.9:continue
			if w.path_near(v.x,v.z,3.65 if tree else 1.97):continue
			root=v
			break
		if not root.is_finite():continue
		var height=clampf(size*.34,2.3,5.72)*rng.randf_range(.83,1.24)
		if weathered:height=minf(route.roof(root)-root.y-.3,height*rng.randf_range(1.17,1.61))
		if w.arrival.blocks_view(root,height):continue
		if tree:
			for old in crown_sites:
				if old.distance_squared_to(root)<35.:
					tree=false
					break
		if tree:
			var lean=(UP+gale*rng.randf_range(.073,.215)).normalized()
			var kind=TREE if weathered and (zone in [0,6,8] or (zone==2 and rng.randf()<.18)) else FIR
			_add(kind,root-UP*.086,lean,height)
			w.trunks.append({"p":root,"radius":height*.046})
			crown_sites.append(root)
			tor_shadows[t.idx]=Vector4(root.x,root.y,root.z,height)
			tor_trees+=1
			if size>8.0 and rng.randf()<.7:
				# A smaller companion breaks the even picket silhouette.
				var next=root-gale.rotated(UP,rng.randf_range(-.7,.7))*rng.randf_range(1.37,2.49)
				next.y=t.span(next).y
				if absf(next.y-root.y)<1.43 and t.normal.y>.76 and blocks.highest(next.x,next.z)<=next.y+.08 and route.height_at(next.x,next.z)<next.y+.14 and not w.path_near(next.x,next.z,2.84):
					var young=minf(2.9,height*.59)
					if not w.arrival.blocks_view(next,young):
						_add(kind,next-UP*.054,lean,young)
						if young>2.:w.trunks.append({"p":next,"radius":young*.046})
						tor_trees+=1
		var count=rng.randi_range(2,5) if size>6.7 else 2
		for j in count:
			var a=rng.randf_range(0.,TAU)
			var shift=Vector3(cos(a),0,sin(a))*rng.randf_range(.32,1.14)
			var start=root+shift
			start.y=t.span(start).y
			if absf(start.y-root.y)>.68 or t.normal.y<.64:continue
			if start.y<route.height_at(start.x,start.z)+.04:continue
			var kind=HERBS if j%2==0 else (BUSH if j==1 else BLOOMS)
			if j==1 and biome==3 and not tree:kind=ROCK
			_add(kind,start,t.normal,rng.randf_range(.67,1.22))
			tor_herbs+=1

func _moraine(w):
	# Windswept stands on the flat apron in front of the main face. Select
	# uncovered points from the same exclusion image as the other trees.
	var k=route.citadel
	var foot:Vector3=route.camps[k].p
	var ridge=route.walls[k]
	var wind=1. if route.terrain_seed%2 else -1.
	rng.seed=44195*route.terrain_seed+151
	var limit=47 if zone==3 else 28
	for i in 121:
		if moraine_trees>=limit:break
		var offset=rng.randf_range(10.,99.)*(1 if i%2 else -1)
		var origin=Vector3(foot.x+offset,0.,lerpf(foot.z,-ridge.d,rng.randf_range(.05,.87)))
		if _forbidden(origin.x,origin.z):continue
		for j in rng.randi_range(2,5):
			var a=rng.randf()*TAU
			var p=origin+Vector3(cos(a),0,sin(a))*sqrt(j)*rng.randf_range(1.74,3.4)
			if _forbidden(p.x,p.z) or route.normal_at(p.x,p.z).y<.799:continue
			p.y=route.height_at(p.x,p.z)
			if biome==0 and (p.z> -70. or p.y<.74):continue
			var length=rng.randf_range(3.8,7.5)*(1.-.11*j)
			if w.arrival.blocks_view(p,length) or route.roof(p)<p.y+length+.46:continue
			var free=true
			for other in w.trunks:
				if other.p.distance_squared_to(p)<3.8:
					free=false
					break
			if not free:continue
			var axis=Vector3(wind*rng.randf_range(.04,.19),1.,rng.randf_range(-.06,.13)).normalized()
			_add(FIR,p-UP*.061,axis,length)
			w.trunks.append({"p":p,"radius":length*.046})
			_stamp(p,length*.91,true)
			moraine_trees+=1
			if j%2==0:_add(BUSH,p,UP,.93)
			if moraine_trees>=limit:break

func _add(which:int,p:Vector3,normal:Vector3,magnitude:float):
	var section=96.0 if which<=1 else (64.0 if which==2 else 48.0)
	var code=Vector3i(floori((p.x-left)/section),floori((p.z-back)/section),which)
	if not stands.has(code): stands[code]=[]
	var basis=Basis(UP,rng.randf()*TAU)
	if normal.y<0.9995:
		var x=normal.cross(Z if absf(normal.z)<0.93 else X).normalized()
		basis=Basis(x,normal,x.cross(normal))*basis
	var wide=magnitude*rng.randf_range(0.82,1.19)
	basis=Basis(basis.x*wide,basis.y*magnitude,basis.z*wide)
	stands[code].append(Transform3D(basis,p))
	counts[which]+=1

func _finish(w):
	for code in stands:
		var group:Array=stands[code]
		var which:int=code.z
		var packed=MultiMesh.new()
		packed.transform_format=MultiMesh.TRANSFORM_3D
		packed.mesh=shapes[which]
		packed.instance_count=group.size()
		var box=AABB(group[0].origin,Vector3.ZERO)
		for i in range(group.size()):
			packed.set_instance_transform(i,group[i])
			box=box.expand(group[i].origin)
		packed.custom_aabb=box.grow(10 if which<=1 else 2.5)
		var node=MultiMeshInstance3D.new()
		node.name="Stand"+str(which)
		node.multimesh=packed
		node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var pad=box.size.length()*0.51+3.5
		node.visibility_range_end=LODS[which]+pad
		w.mid.add_child(node)
		draws.append([node,which,pad])
		if which==ROCK or which==WALL:
			rock_batches.append([packed,which,box.position,box.end])

# Swap an entire decorative batch, never an individual collision surface.
# Distance to the closest edge keeps each nearby rock in the detailed mesh.
func _ranges(eye:Vector3,low:bool):
	lod_origin=eye
	for b in rock_batches:
		var mm:MultiMesh=b[0]
		var kind:int=b[1]
		var near=shapes[kind]
		var cutoff=21.0 if low else 48.0
		if mm.mesh==near:cutoff+=6.0
		var delta=eye.distance_squared_to(eye.clamp(b[2],b[3]))
		var mesh=near if delta<cutoff*cutoff else silhouettes[kind]
		if mm.mesh!=mesh:mm.mesh=mesh

func tick(time:float,gust:float,low:bool,haze:Vector2,eye:Vector3=Vector3.ZERO):
	var changed=low!=state_low
	if changed or eye.distance_squared_to(lod_origin)>9.0:_ranges(eye,low)
	if changed:
		state_low=low
		ground.set_shader_parameter("details",0.0 if low else 1.0)
		for e in draws:
			if e[1] not in [ROCK,WALL]:continue
			e[0].visibility_range_end=(SHORT[e[1]] if low else LODS[e[1]])+e[2]
	for i in range(materials.size()):
		var mat:ShaderMaterial=materials[i]
		mat.set_shader_parameter("phase",time)
		mat.set_shader_parameter("push",gust*0.48)
		if changed:
			if i in [ROCK,WALL]:mat.set_shader_parameter("limit",SHORT[i] if low else LODS[i])
			mat.set_shader_parameter("haze",haze)
	grove.tick(low)
	fringe.tick(time,low,haze,materials[0])

func grove_stats()->Dictionary:
	var data=grove.stats()
	data.understory=fringe.report()
	return data

func _old_pattern_draws(which:int):
	# Old models were drawn immediately before placement, even on the
	# islands. Keep their exact RandomNumberGenerator calls, without
	# constructing the discarded meshes. The two rock types used none.
	match which:
		FIR:
			for j in 4:
				for k in 7-(j/2):
					rng.randf_range(.04,.34)
					rng.randf_range(.038,.106)
		HERBS:
			for j in 15:
				rng.randf()
				rng.randf_range(.027,.081)
				rng.randf_range(.036,.64)
				rng.randf_range(.24,.48)
				rng.randf_range(.9,1.11)
		BLOOMS:
			for j in 5:
				rng.randf_range(-.12,.18)
				rng.randf_range(.23,.54)

func _model(which:int,w):
	if which not in [ROCK,WALL]:
		_old_pattern_draws(which)
		var flex=[.011,.018,0.,.042,.35,.27,0.][which]
		if which<=1 and zone in [7,9,10]:flex*=.11
		if zone>=6 and which>=3:flex*=.66
		var plant=grove.plant(w,which,flex)
		materials.append(grove.material_for[which])
		shapes.append(plant)
		return
	# Leave the existing geology and its scoring and shade unchanged.
	var m=Batch.new()
	if zone>=6:Botany.plant(m,zone,which,pal)
	elif which==ROCK:_boulder(m)
	else:_wall(m)
	var mat=ShaderMaterial.new()
	mat.shader=wind_shader
	mat.set_shader_parameter("mist",w._rgb(pal[2]))
	mat.set_shader_parameter("haze",visibility)
	mat.set_shader_parameter("key_direction",w.sun_position)
	mat.set_shader_parameter("leaves",.31)
	mat.set_shader_parameter("flex",0.)
	mat.set_shader_parameter("limit",LODS[which])
	materials.append(mat)
	shapes.append(_batch_mesh(m,mat))
	var far_batch=Batch.new()
	_distant(far_batch,which)
	silhouettes[which]=_batch_mesh(far_batch,mat)

func _batch_mesh(m,mat)->ArrayMesh:
	var data=[]
	data.resize(Mesh.ARRAY_MAX)
	data[Mesh.ARRAY_VERTEX]=m.vertices
	data[Mesh.ARRAY_COLOR]=m.colors
	var shape=ArrayMesh.new()
	shape.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data)
	shape.surface_set_material(0,mat)
	return shape

func _distant(m,which:int):
	var rock=pal[5].lerp(pal[6],.35)
	if which==WALL:
		m.stone(Vector3.ZERO,Vector3(.58,.14,.32),rock,5,.15,.76)
		if biome in [2,3] or zone==10:
			m.pole(Vector3.ZERO,Vector3(.12,.24,-.16),.09,0.,pal[11],4,false)
		elif zone<6 and biome in [0,4,5]:
			m.stone(UP*.074-Z*.09,Vector3(.39,.1,.21),pal[10],4,.3)
	elif zone==7:
		m.pole(-UP*.14,UP*.26,.48,.63,rock,6,false)
		m.pole(UP*.26,UP*.48,.63,.35,pal[8],6)
	elif zone==9:
		m.pole(-UP*.15,UP*.48,.4,.33,Color("302237").lerp(rock,.45),6)
	elif zone>=6:
		m.stone(-UP*.04,Vector3(.62,.44,.54),rock,5,.3,.76)
		m.stone(UP*.23,Vector3(.52,.18,.46),pal[7],5,.7,.82)
	else:
		if biome==3:rock=pal[7].lerp(pal[6],.51)
		m.stone(-UP*.07,Vector3(.78,.48,.58),rock,6,.43,.74)
		m.stone(X*.64+Z*.26-UP*.04,Vector3(.34,.23,.35),rock*1.12,4,1.38,.78)
		if biome!=1:
			var cap=pal[10].lerp(pal[8],.31) if biome!=3 else Color("d7eaf8")
			m.stone(UP*.28-X*.08,Vector3(.49,.14,.44),cap,5,.91,.84)

func _boulder(m):
	var color=pal[5].lerp(pal[6],0.35)
	if biome==3: color=pal[7].lerp(pal[6],0.51)
	# Sculpted multi-facet primary boulder + wedged companion cobbles & pebbles
	m.stone(-UP*0.07,Vector3(0.78,0.48,0.58),color,8,0.43,0.74)
	m.stone(Vector3(-0.34,0.10,-0.22),Vector3(0.42,0.34,0.36),color*0.92,7,1.12,0.76)
	m.stone(X*0.64+Z*0.26-UP*0.04,Vector3(0.34,0.23,0.35),color*1.12,7,1.38,0.78)
	# Nestled anchor pebbles so the boulder looks naturally bedded into the ground
	for k in 3:
		var a=2.1+k*2.05
		var pq=Vector3(cos(a)*0.72,0.02,sin(a)*0.56)
		m.stone(pq,Vector3(0.15,0.07,0.12)*(0.85+0.25*(k%2)),color.lerp(pal[6],0.35),6,a,0.76)
	if biome==3:
		# Smooth wind-carved snow pillow draped across the ice boulder
		preload("res://flora_craft.gd")._snow_pillow(m,UP*0.27-X*0.06,0.54,0.14,0.44,0.85,9,Color("a4c3da"),Color("d7eaf8"),Color("f5fcff"))
	elif biome in [0,2,4,5]:
		var cap=pal[10].lerp(pal[8],0.31)
		m.stone(UP*0.28-X*0.08,Vector3(0.49,0.14,0.44),cap,7,0.91,0.84)
		m.stone(UP*0.22+X*0.24+Z*0.14,Vector3(0.24,0.09,0.22),cap*1.08,6,0.3,0.86)
		if biome==2:
			m.pole(UP*0.25+X*0.16,UP*0.52+X*0.24+Z*0.08,0.065,0.0,pal[11],6,false)

func _wall(m):
	var base=pal[6].lerp(pal[5],0.52)
	# Layered dual-strata cliff shelf + wedged shale flake + biome accent
	m.stone(Vector3.ZERO,Vector3(0.59,0.13,0.31),base,7,0.15,0.76)
	m.stone(Vector3(0.18,-0.08,0.06),Vector3(0.36,0.09,0.22),base*0.86,6,0.85,0.74)
	if biome in [0,4,5]:
		m.stone(-Z*0.09+UP*0.08,Vector3(0.40,0.11,0.22),pal[10],7,0.3,0.84)
		m.stone(X*0.26+UP*0.06,Vector3(0.19,0.07,0.14),pal[8].lerp(pal[10],0.5),6,1.1,0.86)
	elif biome in [2,3]:
		for k in 2:
			var off=Vector3(k*0.18-0.08,0.0,-0.04*k)
			var tip=off+Vector3(0.11-0.07*k,0.24-0.06*k,-0.15)
			m.pole(off,off.lerp(tip,0.72),0.095-0.02*k,0.065-0.01*k,pal[11],6,false)
			m.pole(off.lerp(tip,0.72),tip,0.065-0.01*k,0.0,Color("e8fbff"),6,false)
