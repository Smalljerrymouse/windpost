extends RefCounted
## Two moisture layers on a spherical sky. Their shadow is sampled upwind,
## not tied to screen space. The dome uses no screen texture or sky capture.
const Region=preload("res://natural_region.gd")
const SKY="""
shader_type sky;
render_mode use_debanding;
uniform vec3 top;
uniform vec3 horizon;
uniform vec3 sun_col;
uniform vec3 sun_pos;
uniform float night;
uniform float cloud_cover;
uniform float mantle;
uniform float climate_zone;
uniform float air_clock;
uniform float humidity;
uniform float grade;
uniform vec2 offset;
uniform sampler2D nimbus : filter_linear_mipmap, repeat_enable;
uniform sampler2D turbulence : filter_linear_mipmap, repeat_enable;
void sky(){
	vec3 ray=EYEDIR;
	float ht=clamp(ray.y,0.,1.);
	float clear=1.-.86*cloud_cover;
	float d=length(ray-sun_pos);
	float halo=1./(1.+d*d*9.);
	float core=1./(1.+d*d*82.);
	float morning=1.-smoothstep(.11,.63,abs(ht-.09));
	vec3 horizon_tint=mix(horizon,vec3(.846,.915,.934),.128*clear*(1.-night));
	vec3 col=mix(horizon_tint,top,sqrt(smoothstep(.014,.974,ht)));
	vec3 orb=mix(col,sun_col,clear);
	float beam=halo*(.11+humidity*.12)+core*.43;
	col=mix(col,orb,beam);
	float peach=morning*smoothstep(.12,1.,dot(sun_pos,ray))*(1.-night);
	col+=vec3(.118,.051,.016)*peach*clear;
	float under=1.-smoothstep(.0,.1,ht);
	vec2 flow=vec2(.0013,.00057)*air_clock;
	vec2 patch_uv=ray.xz*vec2(.163,.211)/(ht+.183)+offset;
	vec2 upper=ray.xz*vec2(.19,.24)/(ht+.08)-.42*flow;
	vec4 cell=texture(nimbus,patch_uv+flow);
	float mass=cell.r;
	float curl=cell.a;
	float density=.55-.29*cloud_cover-.061*humidity;
	float attenuation=smoothstep(.019,.138,ht)*(1.-.49*smoothstep(.68,.98,ht));
	float cirrus=cell.b;
	float rim=cell.g;
	if(grade>.5){
		vec4 vapour=texture(nimbus,patch_uv.yx*1.96+vec2(.71,.55)+flow*.65);
		mass=.73*mass+.19*vapour.r+.08*cell.a;
		curl=.58*cell.a+.42*vapour.a;
		cirrus=texture(nimbus,upper*.71).b;
		vec2 toward=normalize(sun_pos.xz)*.016;
		rim=texture(nimbus,patch_uv+flow+toward).r;
	}
	if(grade>1.5){
		float grain=texture(nimbus,patch_uv*4.61+flow*1.27).g;
		mass+=.071*(grain-.5)+.019*(curl-.5);
		curl+=.28*(grain-.5);
	}
	// Cold blue-grey bases, with thick ivory edges lit from above.
	float cloud=smoothstep(density-.125,density+.08,mass);
	float puff=smoothstep(density-.036,density+.05,mass+.032*curl);
	float rim_lit=clamp((mass-rim)*2.98+.46*curl+.26,0.,1.);
	float hot=smoothstep(.38,.77,rim_lit+.12*halo);
	vec3 silver=mix(horizon,sun_col,.24+.66*halo);
	vec3 cool=mix(top,horizon,.48-.22*cloud_cover+.16*morning);
	vec3 white=mix(cool,silver,.16+.6*hot+.21*core);
	float overcast=smoothstep(.26,.86,cloud_cover);
	white=mix(white,top*.89,overcast*(.28+.46*(1.-curl)));
	float veil=smoothstep(.44,.86,cirrus)*(.08+.18*morning)*clear;
	vec3 air=mix(col,white,(.29*cloud+.59*puff)*attenuation);
	air=mix(air,silver,veil*attenuation);
	col=mix(col,air,1.-night*.75);
	float eclipsed=.59*puff*attenuation;
	col=mix(col,orb,(1.-eclipsed)*(.24/(1.+d*d*311.)));
	float radius=night>.5 ? .037 : .025;
	col=mix(col,orb,(1.-eclipsed)*(1.-smoothstep(radius-.0035,radius+.002,d)));
	if(night>.5){
		// Aurora bands and sparse ice stars vary with altitude, never HUD markers.
		float a=dot(ray,vec3(5.21,0.,-3.67));
		float y=.43+.137*sin(a)+.029*cos(a*2.7+air_clock*.077);
		float band=smoothstep(y-.046,y+.029,ht)*(1.-smoothstep(y,y+.326,ht));
		float thread=texture(nimbus,vec2(a*.176-1.31*flow.x,ht*.094)).g;
		vec3 hue=mix(vec3(.079,.36,.274),vec3(.252,.136,.293),smoothstep(y,y+.21,ht));
		col+=hue*band*(.13+.94*thread*thread)*(.56+.44*clear);
	}
	COLOR=col;
}
"""
var t0=-1000.
var rank=-1
func install(w):
	var shader=preload("res://shader_depot.gd").take(SKY)
	var sk=w.sky_ink
	sk.shader=shader
	w.natural.grains.bind(sk,"nimbus","nimbus")
	sk.set_shader_parameter("top",w._rgb(w.pal[0]))
	sk.set_shader_parameter("horizon",w._rgb(w.pal[1]))
	sk.set_shader_parameter("sun_col",w._rgb(Color("ffeedd") if w.zone==4 else Color("ffffe1")))
	sk.set_shader_parameter("sun_pos",w.sun_position)
	sk.set_shader_parameter("climate_zone",float(w.zone))
	sk.set_shader_parameter("offset",Vector2(w.route.terrain_seed%343,w.route.terrain_seed%601)*.00614)
	var wet=[.66,.02,.99,.41,.32,.68,.81,.05,.94,.57,.84][w.zone]
	sk.set_shader_parameter("humidity",clampf(.93*wet+.24*float(Region.variant(w.route)==3),0.,1.))
func tick(w,t:float,grade:int):
	if rank!=grade:
		rank=grade
		w.sky_ink.set_shader_parameter("grade",float(rank))
	if absf(t-t0)<.24:return
	t0=t
	w.sky_ink.set_shader_parameter("air_clock",t)


# A rush through resume, menu and departure can replace several scenes
# before the first draw. The GLES renderer otherwise drops a pair of
# 32px radiance maps for each unrendered sky. Only one environment is
# active in this world. Give it one reusable dome, but a fresh material.
static func dome(owner:Node3D, ink:Material)->Sky:
	var space=owner.get_world_3d() if owner.is_inside_tree() else null
	var sk:Sky=space.get_meta(&"_windpost_dome") if space and space.has_meta(&"_windpost_dome") else null
	if sk==null:
		sk=Sky.new()
		sk.radiance_size=Sky.RADIANCE_SIZE_32
		if space:space.set_meta(&"_windpost_dome",sk)
	sk.sky_material=ink
	return sk
