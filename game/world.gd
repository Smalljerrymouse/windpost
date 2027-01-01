extends Node3D
## Windpost. Each stack shares its collision octagon at the rim; below the
## climbable faces the strata merge into one ridge. No physics bodies here.
const MeshBatch = preload("res://alpine_mesh.gd")
const U=Vector3.UP
const R=Vector3.RIGHT
const B=Vector3.BACK
const CREAM=Color("fff4cf")
const APRICOT=Color("ffbe52")
const ORANGE=Color("ee5132")
const WOOD=Color("85503f")
const DARK=Color("332f47")
const CORNERS=[Vector3(.46,0,1),Vector3(-.46,0,1),Vector3(-1,0,.46),Vector3(-1,0,-.46),Vector3(-.46,0,-1),Vector3(.46,0,-1),Vector3(1,0,-.46),Vector3(1,0,.46)]
# zenith, horizon, fog, near mountain, far snows, rock sun, rock shade,
# walking surface, rim, pine dark, pine light, accent, cloud shade, sunlight
const PALETTES=[
	["107ccb","dafbf3","ace0ee","3b899c","fff6d9","b59277","3c4b6b","8cc960","bde778","134e58","3d9665","fff6a1","c2eaf7","fff2cf"],
	["4e8bc6","ffdc91","f6c797","ad635b","fff0cf","d97143","713e53","eeb25c","ffcf86","8a3f2b","ee7637","ffe697","e99775","ffe5b7"],
	["434c99","d3c8fc","9aafdc","54418b","ffe2ff","8171ad","352d5b","8d87bd","aca1de","29426a","586bcc","9bffff","9c8cc6","d9ddff"],
	["478cc0","e2faff","afd5e9","4c7caa","f7fdff","7091b6","34496d","d7effd","f8fdff","295475","619aad","eaffff","adc7ed","e9faff"],
	["081737","755297","57558a","222e62","aaaaff","625785","222542","52768d","6794a9","172957","387e97","ffe19a","4a538c","aad4ff"],
	["6878be","ffcf8c","f5bcab","875d80","fff2d3","bc7b67","4b416a","e9bd88","ffe0a2","653862","c35d5a","fffebb","dd89aa","ffdc9a"]
]
const MAT_CODE = """
shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled;
uniform vec3 mist;
uniform vec2 haze;
uniform vec4 postlight;
uniform vec3 daylight=vec3(1.0);
void vertex(){
	vec3 view=(MODELVIEW_MATRIX*vec4(VERTEX,1.0)).xyz;
	float d=length(view);
	if(postlight.w>0.0){
		vec3 offset=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz-postlight.xyz;
		float gain=postlight.w*(1.0-smoothstep(2.0,47.0,dot(offset,offset)));
		COLOR.rgb+=vec3(0.39,0.31,0.108)*gain;
	}
	COLOR.rgb=mix(COLOR.rgb*daylight,mist,smoothstep(haze.x,haze.y,d)*0.91);
}
void fragment(){ALBEDO=COLOR.rgb;}
"""
const SKY_CODE = """
shader_type sky;
render_mode use_debanding;
uniform vec3 top;
uniform vec3 horizon;
uniform vec3 sun_col;
uniform vec3 sun_pos;
uniform float night;
uniform float cloud_cover;
uniform float mantle;
uniform sampler2D turbulence : filter_linear_mipmap, repeat_enable;
void sky(){
	vec3 ray=EYEDIR;
	float ht=clamp(ray.y,0.0,1.0);
	vec3 col=mix(horizon,top,sqrt(smoothstep(0.0,0.75,ht)));
	float d=length(ray-sun_pos);
	float exposure=1.0-0.93*cloud_cover;
	vec3 orb=mix(col,sun_col,exposure);
	// The wide aureole and the smaller warm scattering lobe scale with
	// humidity. The disc stays compact enough to see the distant passes.
	float shaft=1./(1.+d*d*4.9);
	float aureole=1./(1.+d*d*39.);
	col=mix(col,orb,.21*shaft+.38*aureole);
	if(mantle>.5 && ht>.005){
		vec2 sheet=ray.xz/(ht+.105);
		vec2 uv=sheet*vec2(.124,.161)+vec2(.12,.67);
		vec3 plume=texture(turbulence,uv).rgb;
		float wisp=texture(turbulence,uv.yx*vec2(1.81,3.4)+plume.r*.055).r;
		float fine=texture(turbulence,uv*6.89+plume.gb*.067).r;
		float field=.51*plume.r+.34*wisp+.15*fine+.128*cloud_cover;
		float edge=smoothstep(.486,.617,field);
		float steep=smoothstep(.559,.741,field);
		vec3 lining=mix(horizon,sun_col,.23+.5*aureole);
		vec3 ice=mix(lining,mix(top,horizon,.31),steep*(.52+cloud_cover*.46));
		float high=smoothstep(.018,.196,ht)*(1.-smoothstep(.58,.98,ht));
		float occlusion=edge*high*(.29+.24*cloud_cover)*(1.-night*.79);
		col=mix(col,ice,occlusion);
		orb=mix(orb,ice,occlusion*.63);
	}
	col=mix(col,orb,.23/(1.+d*d*361.));
	col=mix(col,orb,1.0-smoothstep(.028,.031,d));
	if(night>0.5){
		float a=ray.x*6.0-ray.z*3.0;
		float y=0.54+0.10*sin(a)+0.02*cos(a*2.5);
		float ribbon=smoothstep(y-0.035,y,ht)*(1.0-smoothstep(y,y+0.22,ht));
		col+=vec3(0.015,0.39,0.27)*ribbon*(0.52+0.23*sin(a*4.5)+0.07*sin(a*42.0));
	}
	COLOR=col;
}
"""
var route
var biome:int
var pal=[]
var rng=RandomNumberGenerator.new()
var terrain_mat:ShaderMaterial
var backdrop_mat:ShaderMaterial
var panorama:Node3D
var near_clouds:Node3D
var fog_sea:Node3D
var mid:Node3D
var extras:Node3D
var animations:Node3D
var points:Node3D
var cracked={}
var fabric=[]
var flames=[]
var wisps=[]
var near_batches=[]
var elapsed=0.0
var places=preload("res://alpine_places.gd").new()
var sky_ink:ShaderMaterial
var sun_light:DirectionalLight3D
var sun_position=Vector3(0.64,0.54,-1.0).normalized()

func build(ridge):
	route=ridge
	biome=route.biome
	rng.seed=route.code*3749+route.stage*87179+618
	for s in PALETTES[biome]: pal.append(Color(s))
	if biome==1 or biome==5: sun_position=Vector3(0.48,0.345,-1).normalized()
	if biome==4: sun_position=Vector3(-0.59,0.49,-1).normalized()
	_setup_environment()
	panorama=_group("Crown")
	mid=_group("MiddleDistance")
	near_clouds=_group("CloudSea")
	fog_sea=_group("StormFront")
	extras=_group("Details")
	animations=_group("Air")
	points=_group("Weather")
	_landscape()
	_bedrock()
	var section=MeshBatch.new()
	var plants=MeshBatch.new()
	var props=MeshBatch.new()
	for row in range(route.end+1):
		for t in route.rows[row]:
			rng.seed=t.seed+513
			if t.kind=="crack":
				var chip=MeshBatch.new()
				_tile(chip,chip,chip,t)
				cracked[t.id]=chip.emit(self,terrain_mat,"Shale")
			else:
				_tile(section,plants,props,t)
		if row%4==3 or row==route.end:
			var chunk=section.emit(self,terrain_mat,"Rock")
			far.append([chunk,row-1.5])
			var structures=props.emit(self,pm,"Furnishings")
			if structures: detail.append([structures,row-1.5])
			var foliage=plants.emit(self,terrain_mat,"CloseUp")
			if foliage: near_batches.append([foliage,row-1.5])
			section=MeshBatch.new()
			plants=MeshBatch.new()
			props=MeshBatch.new()
	_weather()
	places.install(self)
	tick(0,0,Vector3.ZERO,{},-9999,false)

func _group(title):
	var group=Node3D.new()
	group.name=title
	add_child(group)
	return group

func _rgb(c:Color): return Vector3(c.r,c.g,c.b)

func _setup_environment():
	var sky_shader=preload("res://shader_depot.gd").take(SKY_CODE)
	var sky_mat=ShaderMaterial.new()
	sky_ink=sky_mat
	sky_mat.shader=sky_shader
	sky_mat.set_shader_parameter("top",_rgb(pal[0]))
	sky_mat.set_shader_parameter("horizon",_rgb(pal[1]))
	sky_mat.set_shader_parameter("sun_col",_rgb(Color("ffeedd") if biome==4 else Color("ffffe1")))
	sky_mat.set_shader_parameter("sun_pos",sun_position)
	sky_mat.set_shader_parameter("night",1.0 if biome==4 else 0.0)
	var env=Environment.new()
	env.background_mode=Environment.BG_SKY
	env.sky=preload("res://natural_sky.gd").dome(self,sky_mat)
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color=Color("e3eeff") if biome!=4 else Color("c6dbff")
	env.ambient_light_energy=0.70
	env.reflected_light_source=Environment.REFLECTION_SOURCE_DISABLED
	var sky_node=WorldEnvironment.new()
	sky_node.environment=env
	add_child(sky_node)
	var light=DirectionalLight3D.new()
	sun_light=light
	light.light_color=pal[13]
	light.light_energy=1.1
	light.rotation_degrees=Vector3(-44,53,0)
	light.shadow_enabled=false
	add_child(light)
	var shade=preload("res://shader_depot.gd").take(MAT_CODE)
	terrain_mat=ShaderMaterial.new()
	terrain_mat.shader=shade
	terrain_mat.set_shader_parameter("mist",_rgb(pal[2]))
	terrain_mat.set_shader_parameter("haze",Vector2(6,64) if route.weather==3 else Vector2(9,101))
	var cloth=preload("res://shader_depot.gd").take(MAT_CODE.replace("void vertex(){",PROP_WEAR).replace("void fragment(){ALBEDO=COLOR.rgb;}",PROP_FRAGMENT))
	pm=terrain_mat.duplicate()
	pm.shader=cloth
	pm.set_shader_parameter("mist",_rgb(pal[2]))
	pm.set_shader_parameter("haze",Vector2(6,64) if route.weather==3 else Vector2(9,101))
	backdrop_mat=terrain_mat.duplicate()
	backdrop_mat.set_shader_parameter("haze",Vector2(500,700))

func _tile(m,decor,props,t):
	var p:Vector3=t.p
	var special=t.kind
	var camp=special=="camp"
	var top:Color=pal[7]
	var rim:Color=pal[8]
	var day:Color=pal[5]
	var night:Color=pal[6]
	match special:
		"ice":
			top=Color("69d5f3")
			rim=Color("c3fdff")
			day=Color("6eafd5")
			night=Color("31679d")
		"wet":
			top=Color("3483ba")
			rim=Color("64b8ec")
			day=Color("477dae")
			night=Color("273959")
		"crack":
			top=Color("cd6849")
			rim=Color("f98b53")
			day=Color("b45845")
			night=Color("502f41")
		"spring":
			top=Color("dda947")
			rim=Color("ffdd61")
		"camp":
			top=pal[7].lerp(Color("d5bb88"),0.31)
	var raw=[]
	for i in 8:
		var a:Vector3=CORNERS[i]
		var b:Vector3=CORNERS[(i+1)%8]
		raw.append(a*Vector3(t.rx,1,t.rz))
		raw.append(a.lerp(b,rng.randf_range(0.28,0.72))*Vector3(t.rx,1,t.rz))
	var rings=[[],[],[],[],[],[]]
	for i in 16:
		var v:Vector3=raw[i]
		var n:Vector3=v.normalized()
		var jitter:float=rng.randf_range(-0.08,0.065)
		rings[0].append(p+v*(0.96+jitter*0.25))
		rings[1].append(p+v+n*0.035-U*rng.randf_range(0.10,0.22))
		rings[2].append(p+v+n*(0.04+jitter)-U*rng.randf_range(0.22,0.63))
		rings[3].append(p+v+n*rng.randf_range(-0.15,0.11)-U*rng.randf_range(1.1,2.6))
		rings[4].append(p+v+n*rng.randf_range(-0.16,0.2)-U*rng.randf_range(3.8,5.7))
		rings[5].append(p+v+n*rng.randf_range(0.2,2.15)-U*rng.randf_range(15.5,19.2))
	if t.lane==0:
		# Paint is flush with the broad central plane of the rock.
		for k in [1,2,3]:
			for j in [0,1,2]: rings[k][j].z=t.p.z+t.rz+0.004
	var center_color=top*1.04
	for i in 16:
		var j=(i+1)%16
		var v:Vector3=(raw[i]+raw[j]).normalized()
		var lum=clampf(0.49+0.53*v.dot(Vector3(0.85,0,0.54))+rng.randf_range(-0.13,0.1),0.05,1.0)
		var rock:Color=night.lerp(day,lum)
		var bright:Color=rim*(0.86+lum*0.2)
		var turf:Color=top*rng.randf_range(0.92,1.04)
		m.wash(p,rings[0][i],rings[0][j],center_color,turf,turf)
		m.band(rings[1][i],rings[1][j],rings[0][j],rings[0][i],bright*0.88,bright)
		var sod:Color=top.lerp(rock,0.38)
		m.band(rings[2][i],rings[2][j],rings[1][j],rings[1][i],sod*(0.62+lum*0.24),sod*0.91)
		for k in range(2,5):
			var a:Vector3=rings[k][i]
			var b:Vector3=rings[k][j]
			var c:Vector3=rings[k+1][j]
			var d:Vector3=rings[k+1][i]
			var bottom:Color=rock.lerp(night,[0,0,0.035,0.24,0.86][k])
			var head:Color=rock*[1,1,0.72,1.06,0.93][k]
			var f=rng.randf_range(0.86,1.08)
			m.wash(a,b,c,head,head,bottom)
			m.wash(c,d,a,bottom*f,bottom*f,head*f)
			# Broken bands of shale cut obliquely across the cliff.
			if rng.randf()<0.48:
				var u=a.lerp(d,0.24)+v*0.015
				var w=b.lerp(c,0.19)+v*0.015
				m.tri(u,w,u.lerp(w,0.55)-U*0.065,rock*0.67)
		if t.lane==0 and i in [0,1,2]: continue
		if special=="ice" or (biome==3 and special=="rock"):
			var ic:Vector3=rings[2][i]
			m.pole(ic+v*0.025,ic+v*0.07-U*rng.randf_range(0.28,1.05),0.105,0,Color("acdcf8"),4,false)
		elif special=="wet":
			var drop:Vector3=rings[2][i]+v*0.075
			m.tri(drop,drop+Vector3(-v.z,0,v.x)*0.09,drop-U*rng.randf_range(0.3,1.45),Color("5ac0fb"))
		elif (biome in [0,2,4]) and special in ["rock","camp"] and i%3==0 and i!=0:
			_vine(decor,rings[1][i]+v*0.06,v,rng.randf_range(0.45,1.76))
		if i%5==2 and special=="rock":
			var edge:Vector3=rings[3][i]+v*0.03
			m.stone(edge,Vector3(0.19,0.096,0.135),rock*1.09,5)
	_strata(m,decor,t,rings,day,night)
	if special not in ["crack","camp"]: _spur(m,t,day,night)
	if t.lane==0 and t.row>0:
		_sign(m,t,special)
	if camp:
		_camp(props,decor,t)
	elif special=="rock":
		_garden(props,decor,t)
	else:
		_surface(m,decor,t)
	if t.lane==0 and t.row<route.end:
		var direction=(route.main[t.row+1].p-p)
		direction.y=0
		direction=direction.normalized()
		var place:Vector3=p+direction*(t.rz*0.68)+U*0.048
		_chevron(m,place,direction,0.38,DARK,0.145)
		_chevron(m,place+U*0.01,direction,0.335,CREAM,0.12)

func _chevron(m,p:Vector3,dir:Vector3,size:float,col:Color,width:float):
	var side=dir.cross(U)*size
	var center=p+dir*(size*0.35)
	for k in [-1,1]:
		var wing:Vector3=center+side*k-dir*(size*0.73)
		m.quad(center,wing,wing-dir*width,center-dir*width,col)

func _sign(m,t,special):
	# Twin paint marks remain visible even when the top is out of view.
	var p:Vector3=t.p+B*(t.rz+0.023)-U*0.39
	var base=Color("1c4054") if special!="crack" else Color("602c3c")
	var w=0.53 if special!="camp" else 0.63
	for j in [0,1]:
		var center=p-U*j*0.26
		for k in [-1,1]:
			var edge:Vector3=center+R*k*w-U*0.23
			m.quad(center+U*0.05,edge+U*0.045,edge-U*0.17,center-U*0.18,base)
			m.quad(center+B*0.009,edge+B*0.009,edge+B*0.009-U*0.115,center+B*0.009-U*0.12,CREAM)

func _vine(m,p:Vector3,n:Vector3,h:float):
	var side=Vector3(-n.z,0,n.x)
	var q=p-U*h+n*0.07
	m.tri(p+side*0.065,p-side*0.05,q,pal[9])
	for i in 5:
		var stem=p.lerp(q,i*0.18)
		var tip=stem+side*(0.18 if i%2 else -0.18)-U*0.18
		m.tri(stem,tip,stem-U*0.14,pal[10] if i%3 else pal[7])

func _tree(m,p:Vector3,h:float,light:Color,dark:Color,snow:bool=false,hero:bool=false):
	var n=8 if hero else 5
	var lean=R*0.09*h
	m.pole(p-U*0.03,p+U*h*0.84+lean*0.73,h*0.062 if hero else h*0.057,h*0.024,WOOD,7 if hero else 5,false)
	if hero:
		# Flared mossy roots anchoring camp hero trees into the ground
		for r_i in 4:
			var ra=r_i*PI*0.5+0.4
			var rd=Vector3(cos(ra),0,sin(ra))
			m.pole(p+rd*h*0.13-U*0.03,p+rd*h*0.03+U*h*0.14,h*0.032,h*0.044,WOOD.darkened(0.15),5,false)
	for j in 3:
		var y=(0.19+0.205*j)
		var root=p+U*y*h+lean*y
		var tip=root+U*h*(0.43-0.012*j)+lean*0.39
		var width=h*(0.27-0.047*j)
		var c:Color=dark.lerp(light,0.18+j*0.34)
		var phase=rng.randf()*TAU
		for i in n:
			var ang=phase+i*TAU/n
			var end=ang+TAU/n
			var a=root+Vector3(cos(ang),0,sin(ang))*width
			var b=root+Vector3(cos(end),0,sin(end))*width
			var t=(a+b)*0.5
			var low=t+(t-root)*0.15-U*h*rng.randf_range(0.018,0.078)
			var shade=0.90+0.19*cos(ang)
			m.wash(a,low,tip,c*shade,c*0.8*shade,c*1.23*shade)
			m.wash(low,b,tip,c*0.77*shade,c*0.86*shade,c*1.17*shade)
			if hero: m.tri(a,b,root,dark*0.8)
			if snow:
				var sh:Color=pal[8]*(0.85+0.13*cos(ang))
				var aa=tip.lerp(a,0.68)+(a-root)*0.08
				var bb=tip.lerp(b,0.68)+(b-root)*0.08
				m.tri(aa,bb,tip+U*0.03,sh)
				m.tri(aa,bb,low.lerp(tip,0.17)+U*0.03+(low-root)*0.08,sh*0.91)
		# Staggered interstitial bough layer on hero camp trees (no extra rng calls!)
		if hero:
			var y2=y+0.10
			var r2=p+U*y2*h+lean*y2
			var t2=r2+U*h*(0.34-0.015*j)+lean*0.32
			var w2=width*0.82
			var c2=c.lerp(light,0.22)
			for i in n:
				var a0=phase+(float(i)+0.5)*TAU/n
				var a1=a0+TAU/n
				var p0=r2+Vector3(cos(a0),0,sin(a0))*w2
				var p1=r2+Vector3(cos(a1),0,sin(a1))*w2
				var midp=(p0+p1)*0.5+(p0+p1-r2*2.0)*0.08-U*h*0.042
				var sh2=0.92+0.16*cos(a0)
				m.wash(p0,midp,t2,c2*sh2,c2*0.82*sh2,c2*1.18*sh2)
				m.wash(midp,p1,t2,c2*0.80*sh2,c2*0.88*sh2,c2*1.14*sh2)
				if snow:
					var shs:Color=pal[8]*(0.88+0.10*cos(a0))
					m.tri(t2.lerp(p0,0.62),t2.lerp(p1,0.62),t2+U*0.025,shs)

func _crystals(m,p:Vector3,h:float,night:bool=false):
	for i in range(3):
		var z=Vector3(rng.randf_range(-0.17,0.17),0,rng.randf_range(-0.18,0.18))
		var pos=p+z
		var size=h*[1.0,0.57,0.38][i]
		var axis=Vector3(-0.08+rng.randf_range(-0.35,0.35),1,rng.randf_range(-0.15,0.15))*size
		var c=Color("ffd45c") if night else [Color("bd84fe"),Color("94ecf5"),Color("ee9af4")][i]
		m.pole(pos,pos+axis*0.72,size*0.15,size*0.14,c,5,false,0.43)
		m.pole(pos+axis*0.72,pos+axis,size*0.14,0,c.lerp(Color.WHITE,0.62),5,false)

func _garden(m,decor,t):
	var p:Vector3=t.p
	var side:float=t.lane if t.lane else (1 if t.seed%2 else -1)
	var v:Vector3=p+R*t.rx*side*0.85+B*t.rz*0.28
	var d=1.0 if t.lane!=0 else 0.67
	var hero=t.lane!=0
	var h=d*rng.randf_range(1.5,3.05)
	var tree_chance=0.78 if hero else 0.34
	if rng.randf()<tree_chance:
		m.disk(v+U*0.008,h*0.18,h*0.14,pal[7]*0.64)
		match biome:
			2: _crystals(m,v,h*0.88)
			4: _crystals(m,v,h*0.74,true)
			1:
				if hero and rng.randf()<0.68:
					m.pole(v,v+U*h*0.68,0.14,0.065,WOOD)
					for j in 3:
						m.stone(v+U*h*(0.54+0.16*j)+R*rng.randf_range(-0.38,0.36),Vector3(0.30,0.21,0.24)*h,pal[10].lerp(pal[11],j*0.19),6)
				else: m.stone(v,Vector3(0.52,0.51,0.4)*d,pal[5],6)
			_: _tree(m,v,h,pal[10],pal[9],biome==3,hero)
	for i in range(4 if hero else 3):
		var a=rng.randf()*TAU
		var edge=Vector3(cos(a)*t.rx,0,sin(a)*t.rz)
		var pt=p+edge*rng.randf_range(0.68,0.86)
		if absf(pt.x-p.x)<0.88: continue
		m.stone(pt,Vector3(0.27,0.15,0.31)*rng.randf_range(0.52,1.45),pal[8] if biome==3 else pal[5].lerp(pal[6],rng.randf()),5,a)
		if biome!=3:
			_tuft(decor,pt+edge*0.081,0.48)
			_tuft(decor,pt-edge*0.1,0.31)
		if biome in [0,4,5]:
			for k in 4:
				_flower(decor,pt+Vector3(rng.randf_range(-0.31,0.31),0,rng.randf_range(-0.31,0.31)),rng.randf_range(0.14,0.41),[CREAM,APRICOT,pal[11],Color("f3837a")][(t.id+i)%4])
	for i in 17:
		var q=p+Vector3(rng.randf_range(-0.73,0.73)*t.rx,0.011,rng.randf_range(-0.71,0.71)*t.rz)
		var rr=rng.randf_range(0.025,0.144)
		decor.tri(q-R*rr,q+R*rr,q+B*rr*0.75,pal[7]*(1.11 if i%2 else 0.87))

func _tuft(m,p:Vector3,h:float):
	for j in range(5):
		var a=rng.randf()*TAU
		var dir=Vector3(cos(a),0,sin(a))
		var side=Vector3(-dir.z,0,dir.x)
		var base=p+dir*h*0.21
		var tip=base+dir*h*0.4+U*h*rng.randf_range(0.48,1.0)
		m.wash(base+side*h*0.16,base-side*h*0.16,tip,pal[9],pal[10],pal[8])

func _flower(m,p:Vector3,h:float,col:Color):
	var q=p+U*h+R*0.05
	m.tri(p,p+R*0.035,q,pal[9])
	m.tri(q-R*0.069,q+R*0.074,q+U*0.078,col)
	m.tri(q-B*0.066,q+B*0.066,q+U*0.07,col*1.08)

func _surface(m,decor,t):
	var p=t.p+U*0.024
	match t.kind:
		"spring":
			for i in 16:
				var a=TAU*i/16.0
				var b=TAU*(i+1)/16.0
				var x=Vector3(cos(a),0,sin(a))
				var y=Vector3(cos(b),0,sin(b))
				m.quad(p+x*1.45,p+y*1.45,p+y*1.13,p+x*1.13,Color("6b483c"))
				m.quad(p+x*1.32+U*0.01,p+y*1.32+U*0.01,p+y*1.19+U*0.01,p+x*1.19,Color("fff8a3"))
				if i%2==0:
					m.tri(p+x*1.07,p+y*1.07,p+(x+y)*0.33,Color("fffccc"))
			var wave=MeshBatch.new()
			for j in range(3):
				for i in range(9):
					var a=i*0.18+j*2.094
					var b=a+0.18
					var x=Vector3(cos(a),0.05*i,sin(a))
					var y=Vector3(cos(b),0.05*(i+1),sin(b))
					wave.quad(x,y,y+U*0.07,x+U*0.07,Color("fff4a5"))
			var whirl=wave.emit(animations,terrain_mat,"Lift")
			whirl.position=p
			wisps.append([whirl,p,t.phase])
		"ice":
			for i in range(9):
				var v=p+Vector3(rng.randf_range(-1.08,1.08),0,rng.randf_range(-1.07,1.07))
				var axis=Vector3(0.61,0,0.42)*rng.randf_range(0.36,1.35)
				m.tri(v-axis,v+axis,v+R*0.18,Color("b0f5ff") if i%3 else Color("f1ffff"))
		"wet":
			for i in 4:
				var v=p+Vector3(rng.randf_range(-1.10,1.10),0,rng.randf_range(-1.10,1.10))
				m.disk(v,0.48,0.33,Color("2b6ca3"),7)
				m.tri(v+U*0.009-R*0.27,v+U*0.009+R*0.31,v+U*0.009+B*0.09,Color("8edcf9"))
		"crack":
			for j in 6:
				var a=j*TAU/6.0+t.phase
				var d=Vector3(cos(a),0,sin(a))
				var side=Vector3(-d.z,0,d.x)
				var last=p
				for k in range(1,5):
					var next=p+d*t.rx*0.21*k+side*rng.randf_range(-0.31,0.31)
					m.quad(last-side*0.078,last+side*0.078,next+side*0.078,next-side*0.078,Color("562c34"))
					m.tri(last+U*0.01,last+U*0.01+side*0.09,next+U*0.01,Color("ffc276"))
					last=next

func _camp_mast(t):
	return t.p+Vector3(2.55,0,-1.46)

func _camp(m,decor,t):
	var p:Vector3=t.p
	var last=t.row==route.end
	var ground=pal[7].lerp(Color("d5bb88"),0.31)
	var tent=p+Vector3(-2.55,0,-0.32)
	_print_shadow(m,tent-R*0.16,1.23,1.38,ground,0.41)
	var a=tent-R*0.92+B*0.98
	var b=tent+R*0.92+B*0.98
	var c=tent+B*0.98+U*1.48
	m.tri(a,b,c,Color("ffba4b"))
	m.tri(a-B*2,b-B*2,c-B*2,APRICOT)
	m.quad(a,c,c-B*2,a-B*2,Color("e26333"))
	m.quad(b,c,c-B*2,b-B*2,Color("ff853c"))
	m.quad(b+U*0.025,c+U*0.025,c+U*0.025-B*0.16,b+U*0.025-B*0.16,CREAM)
	m.quad(b+U*0.025-B*1.55,c+U*0.025-B*1.55,c+U*0.025-B*1.72,b+U*0.025-B*1.72,CREAM)
	m.tri(a+R*0.21+B*0.01,b-R*0.32+B*0.01,c-U*0.32+B*0.01,DARK)
	m.tri(a+B*0.02,a+R*0.61+B*0.02,c-U*0.26+B*0.02,Color("f4762c"))
	m.pole(c+B*0.15,c-B*2.21,0.061,0.057,WOOD)
	m.pole(a+R*0.03,c+U*0.12,0.045,0.047,WOOD)
	m.pole(b-R*0.03,c+U*0.12,0.045,0.047,WOOD)
	_post_mark(m,b.lerp(c,0.48)-B*0.87+R*0.024)
	var fire=p+Vector3(-1.81,0,1.48)
	_print_shadow(m,fire,0.63,0.58,ground)
	m.disk(fire+U*0.03,0.54,0.5,Color("6a4540"))
	for i in range(9):
		var angle=i*TAU/9.0
		m.stone(fire+Vector3(cos(angle),0.08,sin(angle))*0.44,Vector3(0.14,0.13,0.14),pal[6].lerp(pal[5],i*0.1),4)
	for i in [-1,1]:
		m.pole(fire+Vector3(-0.32,0.12,-0.25*i),fire+Vector3(0.32,0.12,0.25*i),0.083,0.079,WOOD)
	var flame=MeshBatch.new()
	for i in range(5):
		var delta=Vector3(cos(i*1.42),0,sin(i*1.42))*0.17
		flame.pole(delta,delta*0.9+U*rng.randf_range(0.39,0.68),0.14,0,[Color("ff781f"),Color("ffd33c")][i%2],5)
	flame.pole(Vector3.ZERO,U*0.75,0.22,0,Color("fff4a5"),5)
	var ember=flame.emit(animations,terrain_mat,"Ember")
	ember.position=fire+U*0.14
	flames.append([ember,t.phase])
	_tree(m,p+Vector3(-3.10,0,-1.74),3.28,pal[10],pal[9],biome==3,true)
	_tree(m,p+Vector3(3.30,0,-1.46),2.43,pal[10],pal[9],biome==3,true)
	var mail=p+Vector3(2.21,0,-0.21)
	_print_shadow(m,mail-R*0.20,0.75,0.53,ground)
	m.box(mail+U*0.45,Vector3(0.14,0.9,0.16),WOOD)
	m.box(mail+U*0.77,Vector3(1.07,0.12,0.65),WOOD)
	m.box(mail+U*1.14,Vector3(0.89,0.72,0.49),ORANGE)
	m.box(mail+U*1.52,Vector3(1.05,0.14,0.69),Color("ac4536"))
	m.box(mail+U*1.32+B*0.25,Vector3(0.64,0.085,0.04),DARK)
	m.box(mail+U*1.03+B*0.251,Vector3(0.47,0.246,0.04),CREAM)
	m.tri(mail+Vector3(-0.238,1.167,0.28),mail+Vector3(0.238,1.167,0.28),mail+Vector3(0,0.984,0.28),ORANGE)
	m.tri(mail+Vector3(-0.21,1.169,0.29),mail+Vector3(0.21,1.169,0.29),mail+Vector3(0,1.036,0.29),CREAM)
	var mast=_camp_mast(t)
	var height=5.2 if last else 3.57
	m.pole(mast,mast+U*height,0.082,0.049,WOOD,7)
	m.stone(mast+U*height,Vector3.ONE*0.116,APRICOT)
	var cloth=MeshBatch.new()
	var color=Color("ffd249") if last else ORANGE
	# Tail of a wind sock, deliberately asymmetric.
	_token(cloth,color)
	var flag=cloth.emit(animations,terrain_mat,"WindFlag")
	flag.position=mast+U*(height-0.17)
	fabric.append([flag,t.phase])
	if last: _beacon(m,p+Vector3(0,0,-1.84),5.8)
	_meadow(decor,p,ground)
	_trek_gear(m,decor,p,ground)

func _token(m,color:Color):
	m.quad(Vector3.ZERO,Vector3(0.84,-0.05,0.16),Vector3(0.84,-0.66,0.16),-U*0.68,color)
	m.tri(Vector3(0.84,-0.05,0.16),Vector3(1.52,-0.09,-0.08),Vector3(0.84,-0.39,0.16),color*0.84)
	m.tri(Vector3(0.84,-0.25,0.16),Vector3(1.51,-0.69,-0.08),Vector3(0.84,-0.66,0.16),color*0.80)
	m.quad(Vector3(0.13,-0.01,0.030),Vector3(0.28,-0.017,0.062),Vector3(0.28,-0.66,0.061),Vector3(0.13,-0.67,0.031),CREAM)

func _beacon(m,p:Vector3,h:float):
	preload("res://emblem_craft.gd").beacon(m,p,h)

func _bedrock():
	var m=MeshBatch.new()
	var plants=MeshBatch.new()
	var old=[]
	var heights=[]
	# The climbable mesh sits in a crumpled spine. Broad sloping sweeps on
	# alternate sides leave sight lines to the surrounding peaks.
	for k in range(-3,route.end+4):
		var i=clampi(k,0,route.end)
		var home:Vector3=route.main[i].p+B*(i-k)*route.GAP
		var row=[]
		var cols=[]
		for j in range(-5,6):
			var d=absi(j)
			var side=signi(j)
			var turn=0.5+0.5*sin(0.47*k+route.wind_phase+side*1.69)
			if i<6 and side==-1: turn*=maxf(0.0,i/6.0-0.1)
			var radius:float=[0,9,14,20,27,42][d]+rng.randf_range(-1.25,1.25)
			var h:float=[-12.8,-10.3,-8,-12,-18,-39][d]
			h+=rng.randf_range(-3.0,2.4)
			if d>1: h+=turn*turn*[0,0,6,16,28,12][d]
			var point=home+Vector3(side*radius,h,rng.randf_range(-1.33,1.33))
			var c:Color=pal[6].lerp(pal[3],rng.randf_range(0.19,0.87))
			if d>1 and d<5 and rng.randf()>0.47: c=c.lerp(pal[10],0.47)
			if d<2: c=c*0.62
			row.append(point)
			cols.append(c)
			if d in [3,4] and rng.randf()<0.57:
				var h2=rng.randf_range(2.8,9.8)
				if biome==2:
					_crystals(m,point,h2)
				else:
					_tree(m,point-U*0.36,h2,pal[10],pal[9],biome==3)
			if d==4 and k%5==1 and turn>0.64 and i>5:
				_peak(m,point-U*12,rng.randf_range(19,27),rng.randf_range(6.8,11.8),pal[6].lerp(pal[5],0.37),pal[8],biome==3,9)
		if old:
			for j in 10:
				m.wash(row[j],row[j+1],old[j],cols[j],cols[j+1],heights[j])
				m.wash(row[j+1],old[j],old[j+1],cols[j+1]*0.91,heights[j]*0.91,heights[j+1]*0.91)
		old=row
		heights=cols
	m.emit(self,terrain_mat,"Spine")

func _peak(m,p:Vector3,h:float,width:float,c:Color,snow:Color,cap:bool,n:int):
	var foot=[]
	var waist=[]
	var high=[]
	var top=p+Vector3(rng.randf_range(-0.4,0.4)*width,h,rng.randf_range(-0.3,0.3)*width)
	for i in range(n):
		var a=i*TAU/n
		var d=Vector3(cos(a),0,sin(a))*width*rng.randf_range(0.62,1.27)
		var mid=p.lerp(top,rng.randf_range(0.27,0.57))+d*0.68
		foot.append(p+d-U*(h*0.16+(19.0 if n==9 else 0.0)))
		waist.append(mid)
		high.append(mid.lerp(top,rng.randf_range(0.25,0.79))+d*0.033)
	for i in range(n):
		var j=(i+1)%n
		var light=0.88+0.16*cos(i*TAU/n+0.41)+rng.randf_range(-0.06,0.04)
		var base=c*light
		var hi=snow*(light*0.93+0.097) if cap else base*1.09
		var bottom=base.lerp(pal[2],0.54)
		m.band(foot[i],foot[j],waist[j],waist[i],bottom,base)
		m.wash(waist[i],waist[j],high[i],base,base,base*1.08)
		m.tri(waist[j],high[j],high[i],base*1.06)
		m.tri(high[i],high[j],top,hi)

func _landscape():
	var m=MeshBatch.new()
	for layer in range(2):
		var n=24 if layer==0 else 17
		for i in n:
			var a=i*TAU/n+rng.randf_range(-0.10,0.10)
			var dist=rng.randf_range(176,232) if layer==0 else rng.randf_range(90,145)
			var height=dist*rng.randf_range(0.33,0.66) if layer==0 else dist*rng.randf_range(0.33,0.62)
			var p=Vector3(cos(a)*dist,dist*(-0.33 if layer==0 else -0.50),sin(a)*dist)
			var color:Color=pal[3].lerp(pal[2],(0.6 if layer==0 else 0.37)+rng.randf_range(-0.08,0.06))
			_peak(m,p,height,dist*rng.randf_range(0.27,0.46),color,pal[4].lerp(pal[2],0.15 if layer==0 else 0.29),layer==0 or biome==3,10)
	for i in range(21):
		var a=i*TAU/21+rng.randf_range(-0.1,0.1)
		var p=Vector3(cos(a),rng.randf_range(0.26,0.72),sin(a))*158.0
		var scale=rng.randf_range(4,10)
		_cloud(m,p,scale,3,0.91 if biome==2 else 1.0)
	if biome==4:
		for j in 315:
			var d=Vector3(rng.randf_range(-1,1),rng.randf_range(0.14,1),rng.randf_range(-1,1)).normalized()
			var v=d*296
			var side=d.cross(U).normalized()*rng.randf_range(0.13,0.56)
			m.tri(v+side,v-side,v+U*0.87,pal[4])
	m.emit(panorama,backdrop_mat,"Horizon")
	var clouds=MeshBatch.new()
	for j in 36:
		var angle=j*TAU/36
		var next=(j+1)*TAU/36
		var n=Vector3(cos(angle),0,sin(angle))
		var m2=Vector3(cos(next),0,sin(next))
		var zenith=pal[12].lerp(pal[1],0.58)
		clouds.tri(-U*21,n*63-U*21,m2*63-U*21,pal[12])
		clouds.band(n*63-U*21,m2*63-U*21,m2*212-U*19,n*212-U*19,pal[12],zenith)
	for i in range(53):
		var a=i*2.41
		var r=rng.randf_range(21,82)
		_cloud(clouds,Vector3(cos(a)*r,rng.randf_range(-19,-11),sin(a)*r),rng.randf_range(3.9,8.6),2)
	clouds.emit(near_clouds,backdrop_mat,"Below")
	if route.mode==2:
		var storm=MeshBatch.new()
		storm.disk(Vector3.ZERO,98,98,Color("aa7590"),16)
		for i in 21:
			var p=Vector3(cos(i*2.41),0,sin(i*2.41))*rng.randf_range(9,38)
			storm.stone(p,Vector3(10,1.25,12),Color("d88e87"),6)
		storm.emit(fog_sea,terrain_mat,"Pursuit")

func _cloud(m,p:Vector3,size:float,count:int,shade:float=1.0):
	var day:Color=pal[4].lerp(Color("fff9ea"),0.5)
	var top:Color=day if biome!=4 else Color("735ea1")
	var base:Color=pal[12].lerp(top,0.24)
	if biome in [2,5]: base=pal[12].lerp(top,0.45)
	var across=Vector3(p.z,0,-p.x).normalized()
	var into=Vector3(p.x,0,p.z).normalized()
	var sky=p.y>0
	var q=p
	var side=size*(2.39 if sky else 2.03)
	var deep=size*(0.88 if sky else 1.38)
	for i in range(count+1):
		var ratio=1.0 if i==0 else rng.randf_range(0.49,0.92)
		var x=across*side*ratio
		var z=into*deep*ratio
		var h=size*(0.81 if sky else 0.97)*ratio
		var a=q+x
		var b=q+x*0.72+U*h*0.73
		var high=q+U*h
		var low=q-U*h*(0.16 if sky else 0.39)
		for k in range(1,9):
			var theta=k*TAU/8.0
			var v=cos(theta)*x+sin(theta)*z
			var next=q+v
			var up=q+v*0.72+U*h*0.73
			var f=0.98+0.032*cos(theta)
			var bottom=base*(shade*f)
			m.wash(a,next,low,bottom,bottom,base*shade)
			m.band(a,next,up,b,bottom,top*f*shade)
			m.wash(b,up,high,top*f*shade,top*f*shade,top*shade)
			a=next
			b=up
		q=p+across*side*(1.0 if i%2 else -1.0)*rng.randf_range(0.69,1.39)+into*size*rng.randf_range(-0.31,0.56)
		q.y-=size*rng.randf_range(0.017,0.14)
	if sky:
		for i in range(2):
			q=p+U*size*(0.19+i*0.24)+across*side*rng.randf_range(-2.9,2.9)
			m.tri(q+across*side*1.3,q-across*side*0.93,q+U*size*0.076,base*shade)

# A single instanced-looking mesh, one triangle per airborne speck/drop.
# Each triangle has the same origin packed into VERTEX at its three corners;
# UV supplies local offsets. Wrapping moves each whole drop, never its points.
const WEATHER_CODE="""
shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled;
uniform vec3 shift;
uniform vec3 hue;
uniform float rain;
void vertex(){
	vec3 u=mod(VERTEX+shift+vec3(9.),vec3(18.))-vec3(9.);
	vec3 w=(MODELVIEW_MATRIX*vec4(u,1.0)).xyz;
	float d=length(w);
	float fade=smoothstep(1.5,4.0,d)*(1.0-smoothstep(8.0,11.0,d));
	vec3 offsets=mix(mat3(INV_VIEW_MATRIX)*vec3(UV,0.0),vec3(UV,0.0),rain);
	VERTEX=u+offsets*fade;
}
void fragment(){
	ALBEDO=hue;
}
"""

# Close vegetation and tents may occasionally be between the camera and
# the player. A screened cutaway opens just this area, keeping depth writes.
const PROP_WEAR="""
uniform sampler2D wear : filter_linear_mipmap, repeat_enable;
uniform float patina;
uniform bool first_person=false;
uniform vec3 beam_axis;
varying highp vec3 fibre;
void vertex(){
	fibre=VERTEX;
"""
const PROP_FRAGMENT="""
void fragment(){
	float radius=length(VERTEX.xy*vec2(1.0,0.77));
	// A first-person look at the stove or post box has no hidden hero.
	// Keep only the near-lens fade in case we walk through a canvas flap.
	float hole=1.0-smoothstep(0.13,0.39,-VERTEX.z);
	if(!first_person){
		hole=(1.0-smoothstep(0.30,0.87,radius))*(1.0-smoothstep(2.93,3.95,-VERTEX.z));
		hole=max(hole,1.0-smoothstep(0.28,0.68,-VERTEX.z));
	}
	if(hole>0.001){
		vec2 p=floor(FRAGCOORD.xy);
		float pattern=fract(dot(vec2(0.75487766,0.5698403),p));
		if(pattern<hole) discard;
	}
	vec3 paint=COLOR.rgb;
	if(patina>.5 && -VERTEX.z<38.){
		float close=1.-smoothstep(12.,38.,-VERTEX.z);
		vec2 uv=vec2(fibre.x+.61*fibre.z,fibre.y+.41*fibre.z-.23*fibre.x);
		vec4 grain=texture(wear,uv*vec2(.67,1.37));
		vec3 n=mat3(INV_VIEW_MATRIX)*normalize(cross(dFdx(VERTEX),dFdy(VERTEX)));
		float light=dot(n,beam_axis);
		float sun=smoothstep(-.18,.71,light);
		float rub=smoothstep(.61,.709,grain.r)*smoothstep(.39,.57,grain.b);
		float stain=1.-smoothstep(.238,.39,grain.r);
		vec3 canvas=paint*(.886+.066*n.y+.173*sun+.151*(grain.r-.5));
		canvas=mix(canvas,vec3(.882,.761,.526),.23*rub);
		canvas*=1.-.148*stain;
		paint=mix(paint,canvas,close);
	}
	ALBEDO=paint;
}
"""
var pm:ShaderMaterial
var weather_material:ShaderMaterial
var flow=Vector3.ZERO
var detail=[]
var far=[]
var last_low_quality=false

func _weather():
	var rain=route.weather==2
	var count=543 if rain else (385 if route.weather==5 else 157)
	var hue=Color("8fc1ec") if rain else (Color("e9f9ff") if route.weather==5 else pal[11])
	var vertices=PackedVector3Array()
	var uv=PackedVector2Array()
	var data=[]
	data.resize(Mesh.ARRAY_MAX)
	for j in count:
		var p=Vector3(rng.randf_range(-9,9),rng.randf_range(-9,9),rng.randf_range(-9,9))
		var s=rng.randf_range(0.68,1.36)
		vertices.append_array(PackedVector3Array([p,p,p]))
		if rain:
			uv.append_array(PackedVector2Array([Vector2(-0.009,0)*s,Vector2(0.009,0)*s,Vector2(0.043,0.38)*s]))
		else:
			uv.append_array(PackedVector2Array([Vector2(-0.027,0)*s,Vector2(0.024,-0.019)*s,Vector2(0.004,0.034)*s]))
	data[Mesh.ARRAY_VERTEX]=vertices
	data[Mesh.ARRAY_TEX_UV]=uv
	var mesh=ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data)
	var source=preload("res://shader_depot.gd").take(WEATHER_CODE)
	weather_material=ShaderMaterial.new()
	weather_material.shader=source
	weather_material.set_shader_parameter("hue",_rgb(hue))
	weather_material.set_shader_parameter("rain",1.0 if rain else 0.0)
	mesh.surface_set_material(0,weather_material)
	var cloud=MeshInstance3D.new()
	cloud.mesh=mesh
	cloud.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	points.add_child(cloud)

func _breeze(dt:float,p:Vector3,wind:float):
	var rain=route.weather==2
	var snow=route.weather==5
	var breeze=-1.31 if rain else (wind+0.33+0.42*sin(elapsed*0.57))
	flow+=Vector3(breeze,-11.6 if rain else (-1.42 if snow else -0.41),0.17)*dt
	flow=flow.posmod(18)
	points.position=p
	weather_material.set_shader_parameter("shift",flow-p)

func tick(dt:float, clock:float, player_pos:Vector3, fallen:Dictionary, fog_height:float, low:bool):
	elapsed+=dt
	places.tick(elapsed,player_pos,low)
	panorama.position=player_pos*Vector3(0.84,0.92,0.84)
	near_clouds.position=player_pos*Vector3(0.96,0.99,0.96)
	near_clouds.rotation.y=elapsed*0.004
	fog_sea.visible=route.mode==2
	if fog_sea.visible: fog_sea.position=Vector3(player_pos.x,fog_height,player_pos.z)
	var row=route.row_of(player_pos.z)
	if low!=last_low_quality:
		last_low_quality=low
		var haze=Vector2(6,64) if route.weather==3 else (Vector2(8,71) if low else Vector2(9,101))
		terrain_mat.set_shader_parameter("haze",haze)
		pm.set_shader_parameter("haze",haze)
	for id in cracked: cracked[id].visible=not fallen.has(id) and abs(row-route.tiles[id].row)<(14 if low else 20)
	for e in far: e[0].visible=absf(e[1]-row)<(15 if low else 23)
	for e in detail: e[0].visible=absf(e[1]-row)<(11 if low else 19)
	for e in near_batches: e[0].visible=absf(e[1]-row)<(4 if low else 8)
	for e in flames:
		var fire=e[0]
		fire.visible=absf(fire.position.z-player_pos.z)<(31.0 if low else 61.0)
		fire.scale.y=0.85+0.12*sin(elapsed*10+e[1])+0.07*cos(elapsed*16)
		fire.rotation.y=elapsed*1.4
	var gust=route.wind(clock)
	for e in fabric:
		e[0].visible=absf(e[0].position.z-player_pos.z)<(65.0 if low else 101.0)
		var turn=PI*(1.0-smoothstep(-0.53,0.53,gust)) if (route.weather==1 or route.stage>=5) and route.mode!=0 else 0.0
		e[0].rotation.y=turn+0.22*sin(4.1*elapsed+e[1])+0.17
		e[0].rotation.z=0.075*sin(7.2*elapsed+e[1])
	for e in wisps:
		e[0].visible=absf(e[0].position.z-player_pos.z)<(34.0 if low else 62.0)
		var theta=elapsed*2.9+e[2]
		e[0].rotation.y=theta
		e[0].position=e[1]+U*(0.17+0.16*sin(theta*2.0))
	points.visible=not low
	if points.visible: _breeze(dt,player_pos,gust)

func _print_shadow(m,p:Vector3,rx:float,rz:float,ground:Color,opacity:float=0.38):
	var col=ground.lerp(pal[6],opacity)
	var inside=ground.lerp(pal[6],minf(1.0,opacity*1.7))
	var basis=p+U*0.021
	var last=basis+Vector3(rx,0,0)
	for i in range(1,13):
		var a=TAU*i/12
		var next=basis+Vector3(cos(a)*rx,0,sin(a)*rz)
		m.wash(basis,last,next,inside,col,col)
		last=next

func _parcel(m,p:Vector3,s:float,card:Color):
	m.box(p+U*0.21*s,Vector3(0.69,0.42,0.46)*s,card)
	m.box(p+U*0.215*s,Vector3(0.053,0.43,0.47)*s,CREAM)
	m.box(p+U*0.215*s,Vector3(0.70,0.44,0.046)*s,CREAM)
	m.box(p+Vector3(-0.17,0.32,0.234)*s,Vector3(0.17,0.08,0.009)*s,CREAM)
	m.box(p+Vector3(0.19,0.20,0.234)*s,Vector3(0.13,0.13,0.009)*s,ORANGE)

func _landing_parcel(m,p:Vector3,s:float,card:Color):
	# Bound cargo stays distinct from the two operable lids out on the ridge.
	var ink=Color("634335")
	var tape=Color("f3da9d")
	m.box(p+U*.207*s,Vector3(.69,.414,.46)*s,card)
	m.box(p+U*.329*s,Vector3(.699,.017,.469)*s,card*.57)
	m.box(p+U*.379*s,Vector3(.709,.084,.478)*s,card.lightened(.091))
	m.box(p+U*.215*s,Vector3(.054,.43,.486)*s,tape)
	m.box(p+U*.215*s,Vector3(.716,.437,.046)*s,tape)
	for k in [-1,1]:
		var face=p+Vector3(k*.349,.167,0)*s
		var a=face-B*.217*s+U*.14*s
		var b=a+B*.434*s
		m.tri(a,b,face+U*.015*s,card.darkened(.162))
		for dz in [-1,1]:
			m.box(p+Vector3(k*.319,.033,dz*.205)*s,Vector3(.064,.065,.064)*s,ink)
	var tag=p+Vector3(-.17,.221,.234)*s
	m.box(tag,Vector3(.214,.132,.01)*s,CREAM)
	for i in 3:
		var line=tag+Vector3(-.022,.033-.032*i,.006)*s
		m.box(line,Vector3(.132-.017*i,.01,.006)*s,ink)
	var seal=p+Vector3(.176,.19,.235)*s
	m.box(seal,Vector3(.147,.149,.012)*s,tape)
	m.box(seal+B*.008*s,Vector3(.119,.12,.009)*s,ORANGE)
	m.tri(seal+Vector3(-.051,-.031,.016)*s,seal+Vector3(.046,-.031,.016)*s,seal+Vector3(.006,.041,.016)*s,CREAM)
	for i in 2:
		var mark=seal+Vector3(.079,.007+.021*i,.019)*s
		m.pole(mark-R*.073*s,mark+R*.033*s,.005*s,.005*s,ink,3,false)

func _post_mark(m,p:Vector3):
	# Cream wing badge stitched to the right-hand canvas.
	var x=Vector3(0.2,-0.323,0)
	var y=Vector3(0,0,0.47)
	var n=Vector3(0.011,0.0065,0)
	m.quad(p+y+x,p+y-x,p-y-x,p-y+x,ORANGE)
	m.quad(p+y*0.81+x*0.8+n,p+y*0.81-x*0.8+n,p-y*0.81-x*0.8+n,p-y*0.81+x*0.8+n,CREAM)
	m.tri(p+y*0.80-x*0.8+n*2,p-y*0.80-x*0.8+n*2,p+x*0.38+n*2,ORANGE)
	m.tri(p+y*0.64-x*0.81+n*3,p-y*0.64-x*0.81+n*3,p+x*0.12+n*3,CREAM)

func _meadow(decor,p:Vector3,ground:Color):
	var quick=RandomNumberGenerator.new()
	quick.seed=76283+int(p.z)
	for j in range(215):
		var x=quick.randf_range(-3.66,3.66)
		var z=quick.randf_range(-2.96,2.96)
		if absf(x)/3.95+absf(z)/3.15>1.34: continue
		if x<-1.41 and z<0.98 and z>-1.59: continue
		var q=p+Vector3(x,0.012,z)
		if absf(x)<1.06 and z<1.0 and j%3==0: continue
		var c=ground*quick.randf_range(0.82,1.11)
		var length=quick.randf_range(0.035,0.16)
		decor.tri(q,q-R*length+B*0.055,q+R*length*0.4-B*0.07,c)
		if absf(x)>1.03 or z>1.7:
			for i in range(2):
				var tip=q+R*i*0.031
				decor.wash(tip,tip-R*0.032,tip+R*0.025+U*length,ground*0.7,c,pal[8]*1.18)
	for i in range(13):
		var x=quick.randf_range(-2.31,2.72)
		var z=quick.randf_range(2.05,2.74)
		if absf(x)/3.95+z/3.15>1.33: continue
		var q=p+Vector3(x,0,z)
		_print_shadow(decor,q,0.23,0.13,ground,0.28)
		_tuft(decor,q,0.21)
		_daisy(decor,q,quick.randf_range(0.12,0.24),CREAM)
		_daisy(decor,q+R*0.084,quick.randf_range(0.17,0.28),APRICOT)
	for j in range(36):
		var x=quick.randf_range(1.40,3.55)*(1 if j%2 else -1)
		var z=quick.randf_range(-1.88,2.28)
		if x<-1.42 and z<1.0 and z>-1.57: continue
		if absf(x)/3.95+absf(z)/3.15>1.31: continue
		var pt=p+Vector3(x,0.026,z)
		_tuft(decor,pt,0.35)
		_daisy(decor,pt+R*0.05,quick.randf_range(0.2,0.46),CREAM)
		_daisy(decor,pt+B*0.11,quick.randf_range(0.16,0.41),APRICOT)

func _daisy(m,p:Vector3,h:float,col:Color):
	var q=p+U*h+R*0.051
	m.tri(p,p+R*0.031,q,pal[9])
	var lean=Vector3(0.1,0.95,-0.3)
	for i in 5:
		var a=i*TAU/5.0
		var dir=R*cos(a)+lean*sin(a)
		var side=R*sin(a)-lean*cos(a)
		var tip=q+dir*0.057
		m.tri(q,tip+side*0.026,tip-side*0.026,col)
	m.tri(q+Vector3(-0.021,-0.014,0.009),q+Vector3(0.021,-0.014,0.009),q+Vector3(0,0.028,0.009),Color("fa824e"))

func _trek_gear(m,decor,p:Vector3,ground:Color):
	var pos=p+Vector3(-1.52,0,-0.79)
	_print_shadow(decor,pos,0.54,0.41,ground)
	_parcel(m,pos,0.83,Color("a76941"))
	_parcel(m,pos+U*0.36,0.59,Color("d29146"))
	var peg=p+Vector3(-1.37,0.021,0.77)
	m.pole(peg,peg+U*0.25,0.045,0.047,WOOD,5)
	m.pole(peg+U*0.185,p+Vector3(-2.54,1.49,0.80),0.014,0.014,CREAM,4)
	var post=p+Vector3(-1.45,0.011,0.18)
	_print_shadow(decor,post,0.25,0.18,ground,0.26)
	m.pole(post,post+U*0.82,0.039,0.038,WOOD,5)
	m.pole(post+U*0.8,post+U*0.80+R*0.28,0.035,0.035,WOOD,5)
	var lantern=post+R*0.21+U*0.46
	m.pole(lantern,lantern+U*0.045,0.11,0.104,DARK)
	m.pole(lantern+U*0.044,lantern+U*0.222,0.073,0.090,Color("fff78a"))
	m.pole(lantern+U*0.22,lantern+U*0.33,0.128,0.025,Color("283646"))
	var bag=p+Vector3(2.68,0,0.47)
	_print_shadow(decor,bag,0.57,0.37,ground)
	_parcel(m,bag,1.0,Color("c77e4a"))


# Short broken strata on actual climbable faces. Their outermost tips sit
# inside the hand reach, to leave the wall and camera collision planes honest.
func _strata(m,decor,t,rings,day:Color,night:Color):
	var f=RandomNumberGenerator.new()
	f.seed=702331+t.seed
	var lush=t.kind in ["rock","camp"] and biome in [0,4,5]
	var wet=t.kind=="wet"
	var ice=t.kind=="ice"
	var brittle=t.kind=="crack"
	var bright=day.lerp(pal[8],0.32)
	if wet: bright=Color("87cee9")
	if ice: bright=Color("c6fdff")
	if brittle: bright=Color("ed9064")
	var offset=f.randf_range(0.02,0.23)
	for k in [2,3,4]:
		var phase=f.randf()*TAU
		var width=f.randf_range(0.066,0.18)
		for i in range(16):
			var j=(i+1)%16
			if k==2 and t.lane==0 and i in [0,1]: continue
			var n:Vector3=(rings[0][i]+rings[0][j]-t.p*2).normalized()
			var light=clampf(0.58+0.55*n.dot(Vector3(0.8,0,0.59)),0.14,1.0)
			var stone=night.lerp(day,light)
			var hue=stone.lerp(bright,0.28)
			var a:Vector3=rings[k][i].lerp(rings[k+1][i],offset+0.25+0.134*sin(phase+i*TAU/16))+n*0.023
			var b:Vector3=rings[k][j].lerp(rings[k+1][j],offset+0.25+0.134*sin(phase+j*TAU/16))+n*0.023
			# An eroded, shaded lip followed by thin quartz veins.
			var shadow=stone.lerp(night,0.86)*0.84
			if f.randf()<(0.70 if k==3 else 0.41):
				var size=width*f.randf_range(0.57,1.55)
				var low=a-U*size+n*0.058
				var edge=b-U*size*0.6+n*0.03
				m.band(low,edge,b,a,hue*0.81,hue)
				m.tri(low,edge,low.lerp(edge,0.44)-U*size*0.82,shadow)
				if k!=4:
					var q=a.lerp(b,0.6)+U*0.057+n*0.053
					decor.tri(a+n*0.041,b+n*0.042,q,hue*1.16)
					if f.randf()<0.37:
						var chip=a.lerp(b,0.68)+U*0.16+n*0.074
						decor.tri(chip,chip+Vector3(-n.z,0,n.x)*0.11,chip+U*0.055,hue*1.31)
			if k>=4 or f.randf()>0.38 or i in [7,8]: continue
			var h=a.lerp(b,f.randf_range(0.16,0.84))
			var side=Vector3(-n.z,0,n.x)*f.randf_range(0.10,0.35)
			var up=U*f.randf_range(0.16,0.31)
			var l=h-side
			var r=h+side+up*0.21
			var top=h+up
			var low=h-side*0.59-up*0.55
			var tip=h+up*0.42+n*0.11
			var colorful=Color("91c05e") if biome==0 else pal[10]
			var glaze=bright if ice or wet else hue*1.13
			var greenish=biome==0 and f.randf()<0.53 and not brittle and not ice and not wet
			m.tri(l,top,tip,glaze if not greenish else colorful)
			m.tri(top,tip,r,hue*1.07)
			m.tri(l,tip,low,shadow)
			m.tri(tip,r,low,stone*0.79)
			if lush and k==2 and i not in [0,1] and f.randf()<0.38:
				_tuft(decor,tip,0.22)
				if f.randf()<0.73: _vine(decor,tip,n,f.randf_range(0.34,1.03))
	# Irregular grass scallops and leafy shadows below the walking edge.
	if not lush: return
	for i in 16:
		if i in [0,1] or f.randf()<0.52: continue
		var j=(i+1)%16
		var a:Vector3=rings[1][i]
		var b:Vector3=rings[1][j]
		var normal=(a+b-t.p*2)*Vector3(1,0,1)
		normal=normal.normalized()
		var c=a.lerp(b,0.45)+normal*0.094-U*f.randf_range(0.28,0.67)
		m.tri(a+normal*0.039,b+normal*0.025,c,pal[10].lerp(pal[7],0.52))
		var v=a.lerp(b,f.randf_range(0.23,0.77))+normal*0.08-U*0.059
		decor.tri(v,b+normal*0.122,c+normal*0.044-U*0.09,pal[10])
		if f.randf()<0.41:
			_vine(decor,c,normal,f.randf_range(0.36,1.25))

# Broken spurs extend away from the outside of the route, taking the
# silhouette from a vertical stack to a crumpled continuation of the ridge.
func _spur(m,t,day:Color,night:Color):
	var f=RandomNumberGenerator.new()
	f.seed=t.seed+2147783
	var side=t.lane
	if side==0:
		if route.rows[t.row].size()>=3: return
		side=1 if t.seed%2 else -1
		for a in route.rows[t.row]:
			if a.lane!=0: side=-a.lane
	if t.row==0: return
	var p:Vector3=t.p
	var radius:float=t.rx
	var axis=R*side
	var base:Vector3=p+axis*(radius-0.42)+B*f.randf_range(-0.46,0.31)
	var start=f.randf_range(2.35,4.13)
	var top=base-U*start
	var shade=night.lerp(day,0.74 if side<0 else 0.45)
	var w=f.randf_range(1.21,2.16)
	var end=base+axis*f.randf_range(3.7,5.9)-U*f.randf_range(8.9,13.4)
	var rim=top+axis*f.randf_range(0.59,1.42)+B*f.randf_range(-0.62,0.19)-U*f.randf_range(1.1,2.03)
	var a=top+B*w-U*1.24-axis*0.46
	var b=top-B*w-U*0.93-axis*0.58
	var c=end+B*w*1.8
	var d=end-B*w*1.65
	var core=end-U*11-axis*5
	m.tri(a,top,rim,shade*1.07)
	m.tri(b,top,rim,shade*1.14)
	m.wash(a,rim,c,shade*0.96,shade,night)
	m.wash(b,rim,d,shade*1.02,shade*1.12,night)
	m.wash(rim,d,end,shade*0.88,night,night)
	m.wash(rim,end,c,shade*0.76,night,night)
	m.tri(c,end,core,night)
	m.tri(d,end,core,night)
	m.wash(a,c,core,shade*0.79,night,night*0.81)
	m.wash(b,d,core,shade*0.74,night,night*0.81)
	if t.lane!=0 and t.kind=="rock" and f.randf()<0.67:
		var loc=rim+axis*0.09-U*0.19
		if biome==2: _crystals(m,loc,1.6)
		else: _tree(m,loc,f.randf_range(1.19,2.94),pal[10],pal[9],biome==3)
