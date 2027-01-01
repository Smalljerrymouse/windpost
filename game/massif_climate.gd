extends RefCounted
const SeasonsSky=preload("res://seasons_sky.gd")
## One precipitation mesh survives a change of front. Lighting follows the
## simulation, while the safe distance, terrain and seeded forest stay fixed.
const PAINTS=[
	["167dc9","ecffdc","9fddeb","417c95","fffaec","ae8866","3c465e","6abd61","d5df65","104440","429f59","fff580","a4d9ed","fff0c6"],
	["3c85c7","ffdfb0","e9b292","a6565a","fff3c7","da7945","733149","e29b4c","ffe595","732d2b","f36b27","fff16b","e29968","ffe3b3"],
	["3e4598","e0c8fc","a2afd9","493875","ffe8fb","8d77c5","302850","8192b1","beb1e6","254171","5c69ca","80fff6","8b81c1","d8ddff"],
	["1e80c8","e6feff","abdaef","346799","fdfdf9","5786b6","22385d","b6dbfa","f9fdff","174965","6396b4","cdffff","a4c4e0","effbff"],
	["081337","714987","595689","1a2152","b9a2ff","6e5485","201e42","42728c","648ebb","152155","2f7793","ffdd85","3d4579","abc6ff"],
	["706db7","ffc481","e9afb1","87507a","fff2d4","bd7963","58365f","da9271","ffdeb1","603061","dd5e52","fff398","dd89a9","ffd69a"],
	["0977a3","ffe3c3","8bd5cd","225f79","fff2bc","8fa4a0","28434f","37ab8d","92dab9","064953","13a095","ffada7","77babc","ffefc4"],
	["1294ba","ffe1af","f7bd7e","bc5841","ffebb9","e58c44","7e3540","eead58","ffdf8c","25594c","74ac6b","ff4c69","ed996a","ffdb95"],
	["144760","76b593","76b0a2","124953","d5f9b3","43877a","1f2846","4c9670","abc756","154444","6bba68","02ffcb","496f78","e4ffce"],
	["351734","ff9763","b15c51","521e39","ffdf82","734241","251f39","63434d","af6652","361628","d24f27","ffae2e","65263c","ff9968"],
	["101e54","9b98db","6c81af","2f3077","b8f7ff","55659d","232247","497485","8ebabc","222859","4985ac","62f5ff","40436b","c0e2ff"]
]
# Sky filter, fog, weight, irradiance, near/far profile, damp/frost/sun.
const FRONTS=[
	["80ceff","ceefff",0.0,Vector3(1.01,1,0.985),1.0,Vector3(0,0,0)],
	["7cbcd7","abd2da",0.18,Vector3(1,0.99,0.985),0.95,Vector3(0,0,0)],
	["426889","9fbfd7",0.54,Vector3(0.84,0.924,1.03),0.76,Vector3(1,0,0)],
	["a2bdc8","d4dfde",0.67,Vector3(0.95,0.974,1.02),0.60,Vector3(0.14,0,0)],
	["fb9e47","ffd798",0.14,Vector3(1.06,1.01,0.948),1.0,Vector3(0,0,0.2)],
	["698ea7","c8e3f4",0.45,Vector3(0.922,0.985,1.05),0.79,Vector3(0,1,0)],
	["fab34a","ffd098",0.24,Vector3(1.09,1.015,0.905),0.93,Vector3(0,0,1)],
	["24836f","aace86",0.40,Vector3(0.94,1.065,0.954),0.71,Vector3(0.19,0,0)],
	["943734","ff8654",0.38,Vector3(1.14,0.94,0.884),0.81,Vector3(0,0,1)],
	["19375b","818bd2",0.63,Vector3(0.844,0.92,1.09),0.77,Vector3(0.84,0,0)]
]
# Periodic world-space drift, colour, number of particles, billboard shape.
const FALL=[
	[Vector3(0.2,-0.23,0.2),"ffe7b9",100,Vector2(0.014,0.026)],
	[Vector3(0,-0.38,0.13),"ffefcd",286,Vector2(0.135,0.011)],
	[Vector3(-1.7,-12.4,0.4),"a7d4f0",706,Vector2(0.012,0.217)],
	[Vector3(-0.39,-0.08,0.51),"d6eef2",131,Vector2(0.019,0.024)],
	[Vector3(0.5,-0.63,0.22),"ffb14d",276,Vector2(0.052,0.021)],
	[Vector3(0.38,-1.63,0.2),"effaff",597,Vector2(0.034,0.051)],
	[Vector3(-0.55,0.7,0.35),"ffeb9f",148,Vector2(0.018,0.027)],
	[Vector3(0.49,0.74,0.18),"b3ff80",320,Vector2(0.035,0.045)],
	[Vector3(-1.84,1.7,0.2),"ff9840",379,Vector2(0.032,0.081)],
	[Vector3(-1.6,-14.1,0.25),"99bddd",801,Vector2(0.012,0.27)]
]
const PARTICLES="""
shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled;
uniform vec3 shift;
uniform vec3 hue;
uniform vec2 size;
uniform float lean;
uniform float rain;
uniform float phase;
uniform float flutter;
uniform float count;
uniform sampler2D sky_height : filter_nearest, repeat_disable;
uniform vec4 sky_grid;
uniform bool clip_weather=false;
void vertex(){
	vec3 p=mod(VERTEX+shift+vec3(10.0),vec3(20.0))-vec3(10.0);
	float wave=sin(phase*2.0+VERTEX.x*1.2+VERTEX.z);
	p.x+=wave*0.37*flutter;
	vec3 v=(MODELVIEW_MATRIX*vec4(p,1.0)).xyz;
	float fade=smoothstep(1.25,3.5,-v.z)*(1.0-smoothstep(8.0,10.0,-v.z));
	float scale=fade*(0.6+COLOR.g)*step(COLOR.r,count);
	if (clip_weather) {
		vec3 pos=(MODEL_MATRIX*vec4(p,1.0)).xyz;
		vec2 texcoord=(pos.xz-sky_grid.xy)*sky_grid.zw;
		if (all(greaterThanEqual(texcoord, vec2(0.0))) && all(lessThan(texcoord, vec2(1.0)))) {
			float deck=textureLod(sky_height,texcoord,0.0).r;
			scale*=smoothstep(-0.12,0.42,pos.y-deck);
		}
	}
	vec2 q=UV*size*scale;
	float tilt=flutter*(0.72*wave-0.26)+lean;
	vec2 screen=mat2(vec2(cos(tilt),sin(tilt)),vec2(-sin(tilt),cos(tilt)))*q;
	vec3 drape=mat3(INV_VIEW_MATRIX)*vec3(screen,0.0);
	vec3 streak=mat3(INV_VIEW_MATRIX)*vec3(q.x,0.,0.)+vec3(-lean,1.0,0.0)*q.y;
	VERTEX=p+mix(drape,streak,rain);
	COLOR.rgb=mix(hue,vec3(1.),COLOR.b*0.24)*(0.81+COLOR.g*0.21);
}
void fragment(){ ALBEDO=COLOR.rgb; }
"""
var current=-1
var offset=Vector3.ZERO
var particles:ShaderMaterial
var front:MeshInstance3D
var advance=0.0
var target=[]
var source=[]
var raw_paint=[]
var paint=[]
var rain=false
var simple=false
var phase=0.0

var skyline_ready=false

# Reuse the light occlusion grid, plus the tunnel crowns. The vertex
# shader clips individual drops in world space. No per-frame rain casts.
# Half-floats here are visual only. Stamina always tests the real mesh.
func install_skyline(r,surface:PackedFloat32Array):
	if particles==null or surface.size()!=r.STRIDE*(r.NZ+1):return
	var heights=surface.duplicate()
	for a in r.passages:
		if r.vaults.has(a.area):
			_cap(heights,r.vaults[a.area].top,r)
		else:
			for iz in range(maxi(0,ceili((r.Z0-a.z-a.l)/r.CELL)),mini(r.NZ,floori((r.Z0-a.z+a.l)/r.CELL))+1):
				for ix in range(maxi(0,ceili((a.x-a.w-r.X0)/r.CELL)),mini(r.NX,floori((a.x+a.w-r.X0)/r.CELL))+1):
					var i=ix+iz*r.STRIDE
					heights[i]=maxf(heights[i],r.crown_pos(a,r.X0+ix*r.CELL,r.Z0-iz*r.CELL))
	if r.grottes!=null:
		for cave in r.grottes.roofs:_cap(heights,cave.cap,r)
	var img=Image.create_from_data(r.STRIDE,r.NZ+1,false,Image.FORMAT_RF,heights.to_byte_array())
	img.convert(Image.FORMAT_RH)
	particles.set_shader_parameter("sky_height",ImageTexture.create_from_image(img))
	particles.set_shader_parameter("sky_grid",Vector4(r.X0-.5*r.CELL,r.Z0+.5*r.CELL,1./(r.CELL*r.STRIDE),-1./(r.CELL*(r.NZ+1))))
	skyline_ready=true
	current=-1

static func _cap(h:PackedFloat32Array,verts:PackedVector3Array,r):
	for q in verts:
		var x=roundi((q.x-r.X0)/r.CELL)
		var z=roundi((r.Z0-q.z)/r.CELL)
		if x<0 or z<0 or x>r.NX or z>r.NZ:continue
		var i=x+z*r.STRIDE
		h[i]=maxf(h[i],q.y)

func install(w):
	var rng=RandomNumberGenerator.new()
	rng.seed=w.route.terrain_seed+31218
	var vertices=PackedVector3Array()
	var uv=PackedVector2Array()
	var colors=PackedColorArray()
	for j in 816:
		var v=Vector3(rng.randf_range(-10,10),rng.randf_range(-10,10),rng.randf_range(-10,10))
		var c=Color(j/816.0,rng.randf(),rng.randf(),1.0)
		for corner in [Vector2(-1,0),Vector2(0.27,1),Vector2(1,0),Vector2(-1,0),Vector2(1,0),Vector2(-0.27,-1)]:
			vertices.push_back(v)
			colors.push_back(c)
			uv.push_back(corner)
	var arrays=[]
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX]=vertices
	arrays[Mesh.ARRAY_COLOR]=colors
	arrays[Mesh.ARRAY_TEX_UV]=uv
	var shape=ArrayMesh.new()
	shape.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	var shader=preload("res://shader_depot.gd").take(PARTICLES)
	particles=ShaderMaterial.new()
	particles.shader=shader
	shape.surface_set_material(0,particles)
	front=MeshInstance3D.new()
	front.mesh=shape
	front.name="PassingFront"
	front.extra_cull_margin=0.65
	front.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	w.points.add_child(front)

func _forecast(w,kind:int,low:bool):
	var weather_changed=current!=kind
	simple=low
	current=kind
	rain=kind==2 or kind==9
	particles.set_shader_parameter("clip_weather",skyline_ready and (rain or kind==5))
	var f=FALL[kind]
	particles.set_shader_parameter("hue",w._rgb(Color(f[1]) if kind!=0 else w.pal[11]))
	particles.set_shader_parameter("size",f[3])
	particles.set_shader_parameter("count",float(f[2])*(0.48 if simple else 1.0)/816.0)
	particles.set_shader_parameter("rain",1.0 if rain else 0.0)
	particles.set_shader_parameter("flutter",0.0 if rain else (0.10 if kind==1 else 1.0))
	if not weather_changed: return
	var profile=FRONTS[kind]
	var dark=0.39 if w.zone in [4,9,10] else 1.0
	var weight=profile[2]*dark
	var top=w.pal[0].lerp(Color(profile[0]),weight)
	var fog=w.pal[2].lerp(Color(profile[1]),weight)
	var edge=w.pal[1].lerp(Color(profile[1]),weight*0.95)
	target=[w._rgb(top),w._rgb(fog),w._rgb(edge),profile[3],profile[5],Vector3(profile[4],profile[2],0.0)]
	source=raw_paint.duplicate()
	if source.is_empty():
		source=target.duplicate()
		paint=target.duplicate()
		advance=1.0
	else: advance=0.0
	phase=0.15

func refresh_air():
	phase=.15

func _lighting(w,low:bool):
	var mix_time=smoothstep(0.0,1.0,advance)
	for i in paint.size(): paint[i]=source[i].lerp(target[i],mix_time)
	raw_paint=paint.duplicate()
	SeasonsSky.tune_lighting(w,paint,low)
	w.sky_ink.set_shader_parameter("top",paint[0])
	w.sky_ink.set_shader_parameter("horizon",paint[2])
	w.sky_ink.set_shader_parameter("cloud_cover",paint[5].y)
	w.sky_ink.set_shader_parameter("mantle",preload("res://seasons_quality.gd").cloud_cover(low))
	w.pm.set_shader_parameter("patina",0. if low else 1.)
	w.sun_light.light_energy=1.1-0.32*paint[5].y
	w.sun_light.light_color=w.pal[13]*Color(paint[3].x,paint[3].y,paint[3].z)
	w.high_range=Vector2(34.0,304.0)*paint[5].x
	w.low_range=Vector2(24.0,216.0)*paint[5].x
	if w.route.get("rugged"):
		# Let the mass of the mountain read above the fog, including on a
		# phone in low mode. Keep separate coastal sightlines to the lens.
		var clarity=lerpf(.63,1.,paint[5].x)
		w.high_range=Vector2(32.,409.)*clarity
		w.low_range=Vector2(28.,309.)*clarity
	if w.biome==0:
		w.high_range=Vector2(12,w.route.DEPTH+125.)
		w.low_range=Vector2(12,w.route.DEPTH+93.)
	var span=w.haze_span(low)
	for mat in [w.geology_mat,w.terrain_mat,w.pm,w.backdrop_mat]:
		mat.set_shader_parameter("mist",paint[1])
		mat.set_shader_parameter("daylight",paint[3])
		if mat!=w.backdrop_mat: mat.set_shader_parameter("haze",span)
	if w.horizon.storm_mat:
		w.horizon.storm_light(paint[1],paint[3],span)
	for mat in w.foliage.materials:
		mat.set_shader_parameter("mist",paint[1])
		mat.set_shader_parameter("daylight",paint[3])
		mat.set_shader_parameter("haze",span)
	w.terrain_mat.set_shader_parameter("weathering",paint[4])
	w.terrain_mat.set_shader_parameter("sky_edge",paint[2])
	w.terrain_mat.set_shader_parameter("sky_top",paint[0])
	w.terrain_mat.set_shader_parameter("gloom",paint[5].y)
	if w.fronts.shelter_mat:
		w.fronts.shelter_mat.set_shader_parameter("haze",span)
		w.fronts.shelter_mat.set_shader_parameter("mist",paint[1])
		w.fronts.shelter_mat.set_shader_parameter("daylight",paint[3])
	if w.tide:
		w.tide.material.set_shader_parameter("daylight",paint[3])
		w.beach.canopy_material.set_shader_parameter("daylight",paint[3])
		w.beach.canopy_material.set_shader_parameter("mist",paint[1])
	if w.places.waterfall: w.places.waterfall.set_shader_parameter("haze",paint[1])

func tick(w,dt:float,t:float,p:Vector3,gust:float,low:bool):
	var kind=clampi(w.route.weather,0,9)
	var refresh=kind!=current or low!=simple
	if refresh: _forecast(w,kind,low)
	if advance<1.0:
		advance=minf(1.0,advance+dt*0.72)
		phase+=dt
	if refresh or phase>0.081 or (advance==1.0 and phase>0):
		_lighting(w,low)
		phase=0.0
	var clock=fposmod(t,TAU*40.0) # 74 ember cycles and 80 gust cycles.
	w.terrain_mat.set_shader_parameter("pulse",clock)
	var under=w.route.roof(p)<9999.0
	w.points.visible=(not under or (skyline_ready and (rain or kind==5))) and (not low or kind!=0)
	if not w.points.visible: return
	var local=preload("res://lee_air.gd").flow(w.route,p+Vector3.UP*.95,gust)
	var wind=local*(2.68 if kind==1 else 0.87)
	var velocity=FALL[kind][0]+Vector3(wind,0,0)
	offset=(offset+velocity*dt).posmod(20.0)
	w.points.position=p
	particles.set_shader_parameter("shift",(offset-p).posmod(20.0))
	particles.set_shader_parameter("lean",velocity.x*0.076 if rain else (clampf(local*.095,-.29,.29) if kind==1 else 0.0))
	particles.set_shader_parameter("phase",clock)
