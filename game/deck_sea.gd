extends Node3D
## A bright archipelago viewed from the upper promenade.
const Art=preload("res://deck_art.gd")
const U=Vector3.UP
const X=Vector3.RIGHT
const Z=Vector3.BACK
const SEA=-10.0
const SKY="""
shader_type sky;
render_mode use_debanding;
float hash(vec2 x){return fract(sin(dot(x,vec2(87.643,38.219)))*1354.561);}
float noise(vec2 p){
	vec2 id=floor(p);
	vec2 f=fract(p);
	f=f*f*(3.0-2.0*f);
	return mix(mix(hash(id),hash(id+vec2(1.,0.)),f.x),mix(hash(id+vec2(0.,1.)),hash(id+1.),f.x),f.y);
}
void sky(){
	vec3 ray=EYEDIR;
	float h=clamp(ray.y,0.,1.);
	vec3 horizon=vec3(.98,.931,.821);
	vec3 upper=vec3(.109,.493,.823);
	vec3 sky=mix(horizon,vec3(.44,.814,.913),smoothstep(0.,.182,h));
	sky=mix(sky,upper,pow(smoothstep(.028,.812,h),0.69));
	float d=length(ray-normalize(vec3(-.57,.43,-1.0)));
	float beam=exp(-4.6*d);
	sky+=vec3(.37,.25,.154)*beam;
	if(h>.022){
		vec2 p=ray.xz/(h+.014);
		vec2 q=vec2(.35,.58)*p+3.6;
		float cl=noise(q)*.75+noise(q*2.31)*.32+noise(q*5.14)*.16;
		float shape=smoothstep(.765,.945,cl)*smoothstep(.022,.106,h)*(1.0-smoothstep(.57,.94,h));
		sky=mix(sky,vec3(.997,.991,.951),shape*.43);
	}
	sky=mix(sky,vec3(1.,.99,.831),1.-smoothstep(.043,.046,d));
	COLOR=sky;
}
"""
const OCEAN="""
shader_type spatial;
render_mode unshaded,cull_disabled,fog_disabled;
uniform float tide=0.0;
uniform bool pool=false;
uniform vec2 visitor=vec2(92.,92.);
varying vec3 world_pos;
float hash(vec2 p){
	vec3 q=fract(vec3(p.xyx)*vec3(.1031,.1030,.0973));
	q+=dot(q,q.yzx+33.33);
	return fract((q.x+q.y)*q.z);
}
float noise(vec2 p){
	vec2 q=floor(p);
	vec2 f=fract(p);
	f=f*f*(3.0-2.0*f);
	return mix(mix(hash(q),hash(q+vec2(1.,0.)),f.x),mix(hash(q+vec2(0.,1.)),hash(q+1.),f.x),f.y);
}
void vertex(){world_pos=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;}
void fragment(){
	vec2 p=world_pos.xz;
	float t=tide;
	float distance_to_eye=length(CAMERA_POSITION_WORLD-world_pos);
	vec3 eye=normalize(CAMERA_POSITION_WORLD-world_pos);
	vec2 q=p*vec2(.79,1.79);
	if(pool){q*=1.47;}
	float n=noise(q*.42+vec2(.31*t,.077*t));
	float v=noise(q*1.35-vec2(.25*t,.64*t)+n*.9);
	float w=sin(q.y*4.71+n*4.52+v*4.7+t*2.3);
	float glint=pow(max(.0,w),6.0)*smoothstep(.29,.78,v)*smoothstep(.25,.73,n);
	vec3 color;
	if(pool){
		color=mix(vec3(.019,.587,.732),vec3(.196,.909,.873),.28+.19*n+.33*v);
		float depth=min(3.9-abs(p.x),5.8-abs(p.y+19.));
		float ripples=distance(p,visitor);
		if(ripples<1.84){
			float wave=cos(ripples*11.7-t*4.34+n);
			color+=vec3(.22,.14,.09)*smoothstep(.61,.98,wave)*(1.-smoothstep(.38,1.84,ripples));
		}
		color*=.86+.14*smoothstep(.0,.49,depth);
		vec2 c=p*1.43;
		c+=vec2(sin(p.y+t),cos(.72*p.x+t))*.34;
		float caustic=abs(sin(c.x*4.9+v*2.41)*cos(c.y*4.92+n));
		color+=vec3(.12,.16,.132)*(1.-smoothstep(.0,.11,caustic))*(v*.62+.38);
		color=mix(color,vec3(.718,.971,.94),glint*.92);
		color=mix(color,vec3(.87,.98,.90),1.-smoothstep(.018,.095,depth));
	}else{
		float side=abs(p.x);
		float depth=distance_to_eye;
		float shallows=(1.-smoothstep(11.0,94.,depth))*(.48+.25*noise(p*.055));
		color=mix(vec3(.014,.425,.741),vec3(.041,.813,.779),shallows);
		float focus=dot(normalize(eye.xz+vec2(.0001)),normalize(vec2(.57,1.)));
		float path=pow(max(0.,focus),22.);
		color+=vec3(.007,.061,.076)*(n-.41+v-.39);
		color+=vec3(.093,.091,.052)*path;
		color=mix(color,vec3(.98,.992,.891),glint*(.73+path)*1.41*(1.-smoothstep(61.,124.,depth)));
		float angle=abs(p.x)-max(11.,14.5-.023*pow(max(0.,-p.y-33.),2.)); 
		float top=1.-smoothstep(22.,27.,p.y);
		float wake=(1.-smoothstep(0.57,3.8,abs(angle+1.-n*3.5)))*top*smoothstep(-56.,-47.,p.y);
		color=mix(color,vec3(.78,.986,.924),wake*(.42+.56*v));
		color=mix(color,vec3(.511,.791,.858),smoothstep(62.,306.,depth));
	}
	color+=vec3(.029,.063,.061)*(1.-clamp(eye.y,.0,1.));
	ALBEDO=color;
}
"""
const GLASS="""
shader_type spatial;
render_mode unshaded,cull_disabled,depth_draw_never;
varying vec3 world_pos;
void vertex(){world_pos=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;}
void fragment(){
	vec3 vp=world_pos.xyz-CAMERA_POSITION_WORLD;
	float phase=dot(vp,vec3(.36,.64,.15));
	float glint=.17*smoothstep(.91,.972,sin(phase));
	ALBEDO=COLOR.rgb+glint*vec3(.5,.41,.27);
	ALPHA=COLOR.a+glint*.69;
}
"""
const CLOUD="""
shader_type spatial;
render_mode unshaded,cull_disabled;
void fragment(){ALBEDO=COLOR.rgb;}
"""
const DAY="""
shader_type spatial;
render_mode cull_disabled,ambient_light_disabled,specular_disabled;
varying vec3 tint;
void vertex(){tint=COLOR.rgb;}
void fragment(){ALBEDO=tint;EMISSION=tint*vec3(.651,.738,.833);}
void light(){
	DIFFUSE_LIGHT+=vec3(.281,.211,.125)*ATTENUATION;
}
"""
const BIRDS="""
shader_type spatial;
render_mode cull_disabled,unshaded;
uniform float tide=0.0;
void vertex(){
	float h=COLOR.a;
	VERTEX.y+=h*(.255*sin(tide*3.31+VERTEX.z*.22)+.19);
}
void fragment(){ALBEDO=COLOR.rgb;}
"""
var dry:ShaderMaterial
var sky_mat:ShaderMaterial
var glass:ShaderMaterial
var ocean:ShaderMaterial
var pool:ShaderMaterial
var birds_mat:ShaderMaterial
var light:DirectionalLight3D
var flock:Node3D
var clouds:Node3D
var craft=[]
var mode=-1
var rng=RandomNumberGenerator.new()
static func paint(code:String) -> ShaderMaterial:
	var shader=preload("res://shader_depot.gd").take(code)
	var material=ShaderMaterial.new()
	material.shader=shader
	return material

func setup():
	rng.seed=75490522
	sky_mat=paint(CLOUD)
	dry=paint(DAY)
	glass=paint(GLASS)
	ocean=paint(OCEAN)
	pool=ocean.duplicate()
	pool.set_shader_parameter("pool",true)
	birds_mat=paint(BIRDS)
	var sk=preload("res://natural_sky.gd").dome(self,paint(SKY))
	var env=Environment.new()
	env.background_mode=Environment.BG_SKY
	env.sky=sk
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color=Color("d6eafb")
	env.ambient_light_energy=0.69
	env.reflected_light_source=Environment.REFLECTION_SOURCE_DISABLED
	var air=WorldEnvironment.new()
	air.environment=env
	add_child(air)
	light=DirectionalLight3D.new()
	light.light_color=Color("fff1da")
	light.light_energy=1.05
	light.rotation_degrees=Vector3(-53.0,46.0,0)
	light.shadow_enabled=true
	light.directional_shadow_mode=DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	light.directional_shadow_max_distance=40.0
	light.directional_shadow_blend_splits=true
	light.shadow_bias=0.187
	light.shadow_normal_bias=0.37
	add_child(light)
	var sea=Art.new()
	sea.surface(U*SEA,886.0,886.0,Color.WHITE)
	sea.emit(self,ocean,"Pacific")
	_islands()
	_clouds()
	_gulls()
	_sails()

func _islands():
	var cliffs=Art.new()
	for i in 12:
		if i in [0,3,5,8,10]: continue
		var theta=TAU*(float(i)+0.221)/12
		var p=Vector3(sin(theta),0,-cos(theta))*rng.randf_range(153,251)+U*SEA
		var far=clampf(p.length()/310.0,0.12,0.9)
		var hi=Color("548ba1").lerp(Color("b7d3da"),far)
		var lo=Color("6aa9ba").lerp(Color("cceae3"),far)
		for j in 5:
			var q=p+X*rng.randf_range(-38,38)+Z*rng.randf_range(-29,29)
			var radius=rng.randf_range(16,39)
			var height=rng.randf_range(7,34)
			var tip=q+U*height+Z*rng.randf_range(-9.0,9.0)
			var rim=tip.lerp(q,0.217)
			var a=q+X*radius-U
			var b=rim+X*radius*.458
			for k in range(1,10):
				var t=TAU*k/9
				var out=Vector3(cos(t),0,sin(t))
				var c=q+out*radius-U
				var d=rim+out*radius*.458
				var shade=hi.lerp(lo,rng.randf())
				cliffs.band(a,c,d,b,lo,shade)
				cliffs.wash(b,tip,d,shade,hi,shade)
				a=c
				b=d
	for s in [-1,1]:
		for i in 3:
			var p=Vector3(s*[57.0,91.0,63.0][i],SEA-.08,[-54.0,-18.0,41.0][i])
			if s>0 and i==1: p.x=65
			var scale_factor=0.8+0.26*i
			cliffs.pole(p-U*1.4,p+U*.73,23*scale_factor,17.0*scale_factor,Color("ffdfa1"),15)
			cliffs.pole(p+U*.7,p+U*1.2,14.4*scale_factor,12.2*scale_factor,Color("67ad65"),14)
			for j in 6:
				var q=p+X*rng.randf_range(-10,10)+Z*rng.randf_range(-9,9)
				cliffs.stone(q,Vector3(rng.randf_range(3.4,7.9),rng.randf_range(2.4,10.9),6),Color("538f82") if j%2 else Color("5ca060"),7)
			for j in 6:
				var t=TAU*(j+0.2)/6
				var pos=p+Vector3(cos(t),.062,sin(t))*12.9*scale_factor
				var top=pos+U*rng.randf_range(4.8,7.0)+X*s*1.13
				cliffs.pole(pos,top,0.27,0.14,Color("896749"),6)
				for k in 8:
					var d=Vector3(cos(k*TAU/8),0,sin(k*TAU/8))
					var far=top+2.43*d-U*(1+0.83*cos(k))
					var mid=top+.63*(far-top)+U*1.12
					var side=U.cross(d)*.64
					cliffs.quad(top,mid+side,far,mid-side,Color("349759") if k%2 else Color("6cb748"))
			if (s==1 and i==0) or (s==-1 and i==2): _beacon(cliffs,p+U*4.0)
	cliffs.emit(self,sky_mat,"Islands")

func _beacon(m,p):
	for i in range(4):
		m.pole(p+U*i*3.1,p+U*(i+1)*3.1,2.72-i*0.31,2.41-i*0.31,Art.IVORY if i%2==0 else Art.ROSE,12)
	m.pole(p+U*12.4,p+U*12.96,2.06,2.46,Art.INK,12)
	m.pole(p+U*12.96,p+U*15.22,1.68,1.57,Art.RIM,9)
	m.pole(p+U*15.22,p+U*17.04,2.2,0.08,Art.ROSE,10)
	m.pole(p+U*17,p+U*18.74,0.09,0.04,Art.INK)

func _clouds():
	var layer=Art.new()
	for i in 19:
		var t=TAU*(i+.27)/19
		var direction=Vector3(cos(t),0,sin(t))
		var p=direction*rng.randf_range(173,244)+U*rng.randf_range(9,67)
		var scale=rng.randf_range(.59,1.25)
		var tangent=Vector3(sin(t),0,-cos(t))
		_cloud_bank(layer,p,tangent,scale,0.)
		if i%2==0:
			var q=p+U*.723+tangent*(19.*scale)-direction*6.
			_cloud_bank(layer,q,tangent,.51*scale,.153)
		for j in 2:
			var q=p+U*(.77+j*4.83)-tangent*(28.+7.*j)*scale-direction*(1.4+j)
			_cloud_bank(layer,q,tangent,scale*rng.randf_range(.105,.231),.121)
	clouds=layer.emit(self,sky_mat,"Cumulus")

func _cloud_bank(m,p:Vector3,axis:Vector3,size:float,lightness:float):
	# A hand-shaped horizon silhouette. The lobe heights share a continuous
	# profile so the underside reads as cloud shade even when viewed from below.
	var knots=[]
	for i in 8:
		var x=(i-3.5)*6.78
		var hi=2.72+pow(sin(PI*i/7.),1.6)*rng.randf_range(5.6,15.2)
		knots.append(Vector3(x,.57*hi+2.47,hi))
	var low=Color("baddeb").lightened(lightness)
	var under=Color("e2f4f3").lightened(lightness)
	var cap=Color("fffcf1")
	var prev=[]
	var slices=34 if size>.49 else 11
	for j in range(slices+1):
		var x=(float(j)/slices-.5)*56.
		var y=0.
		for k in knots:
			var r=1.-pow((x-k.x)/k.y,2.)
			if r>0.: y=maxf(y,sqrt(r)*k.z)
		var tilt=.347*cos(x*.15)-.68
		var b=tilt-minf(1.,y)*(.72+.31*cos(x*.46))
		if j==0 or j==slices: b=tilt
		var a=p+axis*x*size
		var now=[a+U*b*size,a+U*(tilt+y*.17)*size,a+U*(tilt+y+.029)*size]
		if j>0:
			m.band(prev[0],now[0],now[1],prev[1],low,under)
			m.band(prev[1],now[1],now[2],prev[2],under,cap)
			
		prev=now

func _gulls():
	var mesh=Art.new()
	for i in 9:
		var p=Vector3(rng.randf_range(-17,17),rng.randf_range(7,15),-28.0-rng.randf()*27)
		for s in [-1,1]:
			var a=p+X*.41*s+U*.17
			var tip=p+X*.91*s+Z*.253
			mesh.wash(p,p+Z*.215,a,Color(.76,.82,.83,0),Color(.99,.97,.9,0),Color(1,.99,.91,.42))
			mesh.wash(a,p+Z*.215,tip,Color(1,.99,.91,.42),Color(1,.99,.95,0),Color(.73,.79,.81,1))
	flock=mesh.emit(self,birds_mat,"Gulls")

func _sails():
	for i in 6:
		var m=Art.new()
		var c=[Art.ROSE,Art.LAGOON,Art.CITRUS][i%3]
		m.pole(Vector3.DOWN*0.52,Vector3.UP*.81,1.3,2.2,Art.IVORY,7)
		m.pole(Vector3.ZERO,U*7.1,.10,.058,Art.WOOD,5)
		m.tri(U*6.76,U*1.03,Z*2.91+U*1.23,Art.IVORY)
		m.tri(U*5.93,-Z*2.48+U*1.12,U*1.21,c)
		m.tri(U*7.07,U*6.73,U*6.91+Z*1.21,c)
		var boat=m.emit(self,sky_mat,"Sail")
		craft.append(boat)

func update(clock:float,low:bool,indoors:=false):
	var quality=int(low)+2*int(indoors)
	if quality!=mode:
		mode=quality
		light.shadow_enabled=not low and not indoors
		flock.visible=not low
	ocean.set_shader_parameter("tide",clock)
	pool.set_shader_parameter("tide",clock)
	birds_mat.set_shader_parameter("tide",clock)
	clouds.rotation.y=clock*.0018
	flock.rotation.y=.041*clock-0.34
	for i in craft.size():
		var t=(i+.32)*TAU/6+clock*0.006
		var p=Vector3(cos(t)*39.0,SEA+0.06*sin(i+clock*1.65),sin(t)*58.0-12.0)
		craft[i].position=p
		craft[i].rotation=Vector3(0.075*sin(2.04*clock+i),-t,0)
