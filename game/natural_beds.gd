extends RefCounted
## Small, non-colliding growth on a landscape. Six shared mesh buffers,
## independent spatial seeds, bounded draw distance, no global RNG calls.
const Model=preload("res://natural_specimen.gd")
const Climate=preload("res://natural_region.gd")
const CELL=9.
const CAP=[175,77,74,62,85,121]
const LOAD=[.22,.47,.78,1.]
const RANGE=[11.5,18.,28.,37.]
const U=Vector3.UP
const VERT="""
shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled;
uniform float zone;
uniform float reach;
uniform float tide;
uniform vec3 daylight=vec3(1.);
uniform vec3 sun;
uniform vec3 mist;
uniform float phase;
uniform float wind;
uniform float brush;
varying vec3 pos;
varying float washed;
varying float altitude;
void vertex(){
	vec3 foot=MODEL_MATRIX[3].xyz;
	float d=length(foot-CAMERA_POSITION_WORLD);
	float growth=1.-smoothstep(reach*.67,reach,d);
	altitude=clamp(VERTEX.y*6.,0.,1.);
	washed=step(-89.,foot.z)*(1.-smoothstep(.0,.6,foot.y-tide))*float(zone==0.||zone==6.);
	float wave=sin(phase*1.41+dot(foot.xz,vec2(1.26,.73)));
	VERTEX.x+=(.021*wave+.047*wind)*altitude*brush;
	VERTEX*=growth;
	vec3 world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	pos=world;
	COLOR.rgb*=.84+.16*altitude;
}
void fragment(){
	vec3 n=normalize(cross(dFdx(pos),dFdy(pos)));
	if(dot(CAMERA_POSITION_WORLD-pos,n)<0.)n=-n;
	float light=clamp(dot(n,sun),0.,1.);
	vec3 body=COLOR.rgb*daylight*(.83+.172*light+.073*n.y);
	body*=mix(vec3(1.),vec3(.68,.86,.91),washed);
	if(altitude>.19 && (zone==3. || zone==2. || zone==10. || washed>.04)){
		vec3 eye=normalize(CAMERA_POSITION_WORLD-pos);
		float catchlight=pow(max(0.,dot(normalize(eye+sun),n)),22.);
		body+=vec3(.212,.257,.274)*catchlight;
	}
	ALBEDO=mix(body,mist,.132*smoothstep(7.,reach,length(VERTEX)));
}
"""
var buffers=[]
var inks=[]
var bank={}
var blocks={}
var rng=RandomNumberGenerator.new()
var natural=FastNoiseLite.new()
var pivot=Vector3.INF
var seed_id:int
var zone:int
var year:int
var level=-1
var last_light=-1000.
var counts=[]
var phase=0.

func install(w):
	var r=w.route
	zone=w.zone
	year=Climate.variant(r)
	seed_id=Climate.field_seed(r,85)
	natural.seed=seed_id%2147483647
	natural.frequency=.189
	natural.fractal_octaves=2
	var form=Model.new()
	var shared=preload("res://shader_depot.gd").take(VERT)
	for k in 6:
		var mat=ShaderMaterial.new()
		mat.shader=shared
		mat.set_shader_parameter("zone",float(w.zone))
		mat.set_shader_parameter("sun",w.sun_position)
		mat.set_shader_parameter("brush",1. if k==5 else 0.)
		inks.append(mat)
		var mesh=form.make(w.zone,k)
		mesh.surface_set_material(0,mat)
		var mm=MultiMesh.new()
		mm.transform_format=MultiMesh.TRANSFORM_3D
		mm.use_colors=true
		mm.mesh=mesh
		mm.instance_count=CAP[k]
		mm.visible_instance_count=0
		buffers.append(mm)
		var node=MultiMeshInstance3D.new()
		node.name="NaturalBed%d"%k
		node.multimesh=mm
		node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		w.add_child(node)
	if r.get("tors")!=null:
		for tor in r.tors.list:
			# Rim fragments on solid triangles, not guessed planes. No
			# mutation of the collision cache used by hands or feet.
			rng.seed=seed_id+tor.idx*373
			var size=clampi(ceili(tor.bound*.82),2,14)
			for i in size:
				var t=rng.randi_range(0,tor.tri.size()/3-1)*3
				var a:Vector3=tor.top[tor.tri[t]]
				var b:Vector3=tor.top[tor.tri[t+1]]
				var c:Vector3=tor.top[tor.tri[t+2]]
				var n=(b-a).cross(c-a).normalized()
				if n.y<.02 or (n.y<.42 and i%2): continue
				var p=a.lerp(b,rng.randf_range(.18,.81)).lerp(c,rng.randf_range(.11,.78))
				if p.y<r.height_at(p.x,p.z)-.073:continue
				var k=5 if n.y>.82 and rng.randf()<.51 else (2 if i%2 else 3)
				if year!=2 and rng.randf()<.39:k=rng.randi_range(0,1)
				if zone in [0,6] and (p.y>4. or p.z< -81.):
					k=5 if n.y>.62 and rng.randf()<.46 else (1 if i%3 else 4)
				var size_=rng.randf_range(.48,1.17)*(.53 if n.y<.46 else 1.)
				var loc=_key(p)
				if not blocks.has(loc):blocks[loc]=[]
				blocks[loc].append(_piece(k,p,n,size_))
func _key(p:Vector3)->Vector2i:
	return Vector2i(floori(p.x/CELL),floori(p.z/CELL))
func _piece(k:int,p:Vector3,n:Vector3,size_:float)->Array:
	var axis=n.cross(Vector3.RIGHT if absf(n.x)<.73 else Vector3.BACK).normalized()
	var facing=Basis(axis,n,axis.cross(n)).rotated(n,rng.randf_range(-PI,PI))
	var sz=Vector3(rng.randf_range(.82,1.23),rng.randf_range(.82,1.21),rng.randf_range(.81,1.14))*size_
	var transform_=Transform3D(facing.scaled_local(sz),p-n*.004)
	var bright=rng.randf_range(.81,1.13)
	var col=Color(bright,bright*rng.randf_range(.92,1.031),bright*rng.randf_range(.89,1.11),1.)
	return [k,transform_,col,rng.randf()]
func _grow(r,key:Vector2i):
	var list=blocks.get(key,[]).duplicate()
	rng.seed=seed_id+key.x*809+key.y*66289
	var at=Vector2(key)*CELL
	var shore=zone in [0,6] and at.y>=-90.
	var count=13 if shore else 9
	for i in count:
		var x=at.x+CELL*rng.randf()
		var z=at.y+CELL*rng.randf()
		if x<r.X0+.5 or x> -r.X0-.5 or z>r.Z0-.4 or z<r.Z0-r.NZ*r.CELL+.4:continue
		var p:Vector3=r.point(x,z)
		var n:Vector3=r.normal_at(x,z)
		if n.y<.23 or (shore and p.y< -3.):continue
		var fertility=natural.get_noise_2d(x,z)
		var beach=shore and p.y<3.1
		var tide_pool=beach and p.y<-.44
		var dust=beach and p.y<.35
		var slope=n.y<.67
		var pocket=tide_pool or fertility>.34 or slope
		if not pocket and fertility<-.16 and rng.randf()<.64:continue
		var r0=rng.randf()
		var k=0
		var size_=rng.randf_range(.7,1.42)
		if beach:
			if tide_pool:
				k=3 if r0<.4 else (2 if r0<.71 else 4)
			elif r0<.29:k=2
			elif r0<.54:k=0
			elif r0<.74:k=4
			elif r0<.89 or dust:k=1
			else:k=5
			if dust:size_*=.75
		elif slope:
			k=3 if r0<.49 else (1 if r0<.79 else 2)
			size_*=.72
		elif fertility>.078:
			k=5 if r0<.52 else (2 if r0<.77 else 4)
		elif r0<.54:k=0
		elif r0<.74:k=1
		elif r0<.9:k=4
		else:k=3
		if zone in [0,6] and not beach and k in [2,3]:k=5 if n.y>.66 else 1
		if zone in [0,6] and year==0 and tide_pool and r0<.55:k=2
		if p.y<.26 and x*x+z*z<21.:
			if x*x+z*z<5.:continue
			if k in [3,4,5]:k=0
			size_*=.67
		var bunch=1
		if pocket and r0<.77:bunch=2+(1 if rng.randf()<.47 else 0)
		if year==2 and pocket and k==5:bunch+=1
		for j in bunch:
			var q=p
			var up=n
			if j:
				var a=rng.randf_range(-PI,PI)
				var v=Vector2(x,z)+Vector2.from_angle(a)*rng.randf_range(.22,.86)
				q=r.point(v.x,v.y)
				if absf(q.y-p.y)>1.: continue
				up=r.normal_at(v.x,v.y)
				if up.y<.37:continue
			if j==1 and k in [2,4]:list.append(_piece(0,q,up,size_*.72))
			else:list.append(_piece(k,q,up,size_/(1.+.23*j)))
	bank[key]=list

func refresh(w,p:Vector3,grade:int):
	var reach=RANGE[grade]
	var fraction=LOAD[grade]
	var span=reach+4.5
	var side=ceili(span/CELL)
	var center=_key(p)
	var keep={}
	var tally=[0,0,0,0,0,0]
	var spread=(span+CELL*.71)*(span+CELL*.71)
	for ring in range(0,side+1):
		for a in range(-ring,ring+1):
			for b in range(-ring,ring+1):
				if maxi(absi(a),absi(b))!=ring:continue
				var key=center+Vector2i(a,b)
				var d=(Vector2(key)+Vector2(.5,.5))*CELL-Vector2(p.x,p.z)
				if d.length_squared()>spread:continue
				if not bank.has(key):_grow(w.route,key)
				var list=bank[key]
				keep[key]=list
				for sample in list:
					var k=sample[0]
					if tally[k]>=CAP[k] or sample[3]>fraction:continue
					var xf:Transform3D=sample[1]
					if xf.origin.distance_squared_to(p)>span*span:continue
					var mm:MultiMesh=buffers[k]
					mm.set_instance_transform(tally[k],xf)
					mm.set_instance_color(tally[k],sample[2])
					tally[k]+=1
	for i in 6:
		buffers[i].visible_instance_count=tally[i]
		inks[i].set_shader_parameter("reach",reach)
	counts=tally
	level=grade
	pivot=p
	bank=keep

func tick(w,p:Vector3,t:float,low:bool,wind:float):
	if buffers.is_empty():return
	var grade=w.natural.quality
	if grade!=level or pivot.distance_squared_to(p)>13.69:refresh(w,p,grade)
	if absf(t-last_light)<.083:return
	last_light=t
	var paint=w.climate.paint
	if paint.is_empty():return
	var water=w.route.sea_level(t) if w.tide else -9999.
	for mat in inks:
		mat.set_shader_parameter("daylight",paint[3])
		mat.set_shader_parameter("mist",paint[1])
		mat.set_shader_parameter("tide",water)
	inks[5].set_shader_parameter("phase",fposmod(t,TAU*32./1.41))
	inks[5].set_shader_parameter("wind",wind)
