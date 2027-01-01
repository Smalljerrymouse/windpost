extends RefCounted
## Colour and finish for the intact passenger ship only. Compatibility renderer,
## sRGB vertex colours. The ship is moored, so the deck light can be baked once.
const COMPASS = "res://packet_compass.png"
const GRAIN = "res://packet_grain.png"
const BAKE = "res://packet_light.png"
const BASE = """
shader_type spatial;
uniform sampler2D loom : filter_linear_mipmap, repeat_enable;
uniform bool simple = false;
varying vec3 wp;
varying vec4 paint;
void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX,1.)).xyz;
	paint = COLOR;
}
vec3 face(vec3 eye){
	vec3 t=cross(dFdx(wp),dFdy(wp));
	t *= inversesqrt(max(dot(t,t),1e-22));
	return dot(t,eye)<0. ? -t : t;
}
vec3 shoulder(vec3 x){
	vec3 b=max(x-.78,vec3(0.));
	return min(x,vec3(.78)) + b/(1.+b*3.86);
}
"""
const MARINE = """
render_mode unshaded,cull_disabled;
uniform float tide=0.;
void fragment(){
	vec3 eye=normalize(CAMERA_POSITION_WORLD-wp);
	vec3 n=face(eye);
	vec3 c=paint.rgb;
	vec3 r=reflect(-eye,n);
	float diffuse=dot(n,vec3(-.557,.589,-.586));
	float up=n.y*.5+.5;
	float key=smoothstep(-.57,.76,diffuse);
	float pale=smoothstep(.43,.759,min(c.r,c.g));
	float dark=1.-smoothstep(.062,.38,c.r);
	float edge=1.-max(0.,dot(n,eye));
	vec2 q=vec2(wp.z+wp.x,wp.y)*vec2(.136,.287);
	vec4 fiber=texture(loom,q);
	vec3 cool=vec3(.698,.801,.875)+vec3(.18,.091,.043)*up;
	vec3 sun=vec3(1.06,1.001,.942);
	vec3 lit=mix(cool,sun,key);
	float bounce=1.-smoothstep(-10.,-2.,wp.y);
	float rain=1.;
	if(!simple && wp.y<-2.){
		rain=texture(loom,q*.43+tide*vec2(.039,.031)).a;
		rain+=texture(loom,q*.56-tide*vec2(.074,-.042)).a;
	}
	float stripe=pow(max(0.,1.-abs(r.y+.15)),5.);
	float glint=smoothstep(1.17,1.52,rain);
	c=c*lit*(.968+.068*fiber.g);
	c+=pale*vec3(.056,.036,.012);
	c+=pow(edge,2.)*vec3(.16,.24,.279);
	c+=dark*stripe*vec3(.012,.051,.063);
	c+=bounce*vec3(.018,.083,.089)*(.486+.906*glint);
	ALBEDO=shoulder(c);
}
"""
const ENAMEL = """
render_mode cull_disabled, ambient_light_disabled, specular_disabled;
const vec3 key=vec3(-.557,.589,-.586);
void fragment() {
	vec3 delta=CAMERA_POSITION_WORLD-wp;
	float dist=length(delta);
	vec3 eye=delta/max(dist,.0001);
	vec3 n=face(eye);
	vec3 r=reflect(-eye,n);
	vec3 c=paint.rgb;
	float sun=dot(n,key);
	float up=n.y*.5+.5;
	float edge=1.-clamp(dot(n,eye),.0,1.);
	edge*=edge;
	// Selection uses the existing palette. Mail-red wax, sand and glazed
	// blue panes stay separate from the broad reflections on spun brass.
	float brass=smoothstep(.155,.338,c.g-c.b)*smoothstep(.48,.69,c.r)*smoothstep(.01,.066,c.r-c.g);
	float window=smoothstep(.16,.28,c.b-c.r)*smoothstep(.034,.104,c.b-c.g)*smoothstep(.28,.57,c.b);
	float cream=smoothstep(.62,.94,min(c.g,c.r))*smoothstep(.46,.76,c.b);
	float dark=1.-smoothstep(.06,.42,c.r+c.g*.43);
	float near_w=1.-smoothstep(3.,20.,dist);
	float under=(1.-smoothstep(5.42,8.74,abs(wp.z)))*(1.-smoothstep(8.1,10.4,abs(wp.x)));
	float base=clamp(wp.y-2.24*smoothstep(8.,13.6,max(wp.z,-wp.z-19.6)),0.,2.);
	float occlusion=mix(.69,1.,smoothstep(0.,.52,base));
	occlusion=mix(occlusion,1.,1.-smoothstep(-1.,0.,wp.y));
	float dye=0.;
	if(!simple && dist<21.){
		vec3 grain=texture(loom,(wp.xy+wp.z*vec2(.592,-.734))*.61).rgb-.5;
		dye=dot(grain,vec3(.026,.049,.096))*near_w;
	}
	c=mix(c,vec3(.968,.941,.833),cream*.33);
	// Pale alloy with a warm undertone beside blue enamel. Retain the mail reds.
	float alloy=dot(c,vec3(.399,.484,.117));
	c=mix(c,vec3(.995,1.084,1.153)*alloy,brass*.799);
	float timber=smoothstep(.096,.195,c.r-c.g)*(1.-smoothstep(.545,.77,c.g));
	c*=1.+timber*dye*3.45;
	c=mix(c,vec3(.05,.144,.235)+c*vec3(.734,.536,.644),dark*.44);
	c=c*(1.+dye);
	// A broad sky reflection, a dark horizon and the warm deck reflected
	// below it, held on the model as the camera passes a curved fitting.
	float sky=smoothstep(-.04,.83,r.y);
	float ribbon=smoothstep(-.14,.08,r.y)*(1.-smoothstep(.08,.26,r.y));
	float stripe=pow(max(0.,1.-abs(r.y-.64-.17*r.x)),9.);
	vec3 glass=mix(vec3(.069,.182,.249),vec3(.16,.49,.59),sky)+
		vec3(.214,.29,.32)*ribbon + vec3(.134,.182,.161)*stripe;
	c=mix(c,glass,window*.63);
	float trim=mix(.65,1.,smoothstep(-.3,.62,sun));
	vec3 spec=vec3(.57,.62,.686)*(ribbon*.431+stripe*.34)*brass;
	spec+=vec3(.38,.68,.75)*edge*(.058+window*.31+.044*dark);
	float point=max(dot(r,key),0.);
	spec+=pow(point,25.)*(.096+brass*.52+window*.26)*vec3(1.,.926,.757);
	vec3 bounce=mix(vec3(.526,.393,.361),vec3(.706,.774,.876),up);
	bounce+=vec3(.084,.068,.056)*max(-sun,0.);
	bounce+=vec3(.073,.134,.145)*max(-n.y,0.);
	float sunlit=smoothstep(-.23,.86,sun);
	float skylight=1.-under*.053;
	vec3 albedo=shoulder(c*bounce*occlusion*skylight+spec*trim);
	vec3 clear=shoulder(c*(bounce*skylight+vec3(.443,.344,.245)*(.29+.71*sunlit))*occlusion+spec);
	// An engraved edge can glint but never becomes a featureless white bar.
	EMISSION=mix(albedo,clear,.18);
	ALBEDO=max(clear-albedo,vec3(0.))*.82;
	if(paint.a>.239 && paint.a<.264){
		// Blue-silver backing. The courier's existing live reflection
		// is drawn over it. Keep contrast even at a grazing angle.
		float glow=smoothstep(.18,.64,r.y+.32*r.x);
		float band=1.-smoothstep(.028,.18,abs(r.y-.23*r.x-.14));
		vec3 silver=paint.rgb*vec3(.886,.905,.962)+vec3(.004,.027,.039);
		silver+=vec3(.046,.075,.073)*glow+vec3(.091,.079,.062)*band;
		EMISSION=shoulder(silver);
		ALBEDO=vec3(0.);
	}else if(paint.a<.212){
		EMISSION=mix(vec3(1.,.899,.631),vec3(1.,.991,.868),.35+.63*max(0.,dot(eye,n)));
		ALBEDO=vec3(0.);
	}
}
void light(){
	DIFFUSE_LIGHT+=vec3(ATTENUATION);
}
"""
const DECK = """
render_mode unshaded, cull_disabled;
uniform sampler2D shade : filter_linear_mipmap, repeat_disable;
uniform bool teak=false;
uniform sampler2D compass : filter_linear_mipmap_anisotropic, repeat_disable;
void fragment() {
	vec2 p=wp.xz;
	vec3 look=wp-CAMERA_POSITION_WORLD;
	float dist=length(look);
	float close=1.-smoothstep(3.,24.,dist);
	vec3 c=paint.rgb;
	vec3 data=texture(shade,(p+vec2(16.,54.))/vec2(32.,80.)).rgb;
	float sun=data.r;
	float ao=data.g;
	float through=data.b;
	float gloss=0.;
	vec2 cell=vec2(p.x/.218,p.y/3.32);
	float plank=fract(sin(floor(cell.x)*11.123)*24.63);
	cell.y+=plank;
	float seed=fract(dot(fract(floor(cell)*vec2(.023,.379)),vec2(67.42,16.35)));
	vec2 footprint=max(vec2(.003),fwidth(cell));
	vec2 m=abs(fract(cell)-.5);
	vec3 g=texture(loom,p*vec2(.288,.138)).rgb-.5;
	if(teak){
		// A narrow caulk seam, staggered end grain, and varnish worn by feet.
		vec2 seam=vec2(.48,.4977);
		vec2 cut=smoothstep(seam-.54*footprint,seam+.54*footprint,m);
		cut*=min(vec2(1.),(1.-seam)*3.15/footprint);
		float grain=g.x*.293+g.y*.094+g.z*.088;
		float line=max(cut.x,cut.y);
		if(!simple){
			vec2 linepos=vec2((cell.x+.51*seed)*.161,cell.y*.71);
			grain+=(texture(loom,linepos).r-.48)*.117;
			vec2 end=vec2((m.x-.252)*.82,(m.y-.48)*13.);
			line+=.37*(1.-smoothstep(.021,.062,length(end)))*close;
		}
		float f=.886+.13*seed+.057*plank+grain;
		c=vec3(.669,.464,.338)*f*mix(vec3(1.),vec3(.505,.41,.391),min(1.,line*.91));
		c*=mix(vec3(1.),vec3(.893,.893,.848),smoothstep(12.2,14.6,abs(p.x)));
		gloss=.57;
	}else{
		if(paint.a<.5){
			vec2 center=vec2(0.,p.y< -22.?-39.463:(p.y< -5.?-8.8:0.));
			float width=p.y< -22.?8.232:(p.y< -5.?4.608:7.58);
			c=texture(compass,(p-center)/width+.5).rgb;
		}
		// Carpet with a stitched nap, limestone tiles and brass inlay.
		float metal=smoothstep(.213,.44,c.r-c.b)*smoothstep(.49,.81,c.r);
		float stone=smoothstep(.51,.808,min(c.r,c.g));
		float sea=1.-smoothstep(.06,.38,c.r);
		if(paint.a>.5 && sea>.32) c=mix(c,vec3(.039,.215,.308)+c*vec3(.04,.202,.24),.82*sea);
		vec2 grain=texture(loom,p*.49).gb-.5;
		float thread=grain.y*.14+grain.x*.072;
		c*=1.+thread*close+g.y*.068+g.x*.027;
		c=mix(c,c*vec3(.927,.953,.989),stone);
		c=mix(c,vec3(.899,.642,.284)*(1.+.112*g.x),metal*.76);
		gloss=.147+.41*stone+.52*metal;
	}
	vec3 ray=-look/max(dist,.01);
	float sheen=pow(clamp(1.-abs(ray.y),0.,1.),3.);
	float canopy=1.-smoothstep(4.,8.,abs(p.y));
	float side=(.5+.5*sin(p.x*1.51+g.y*.52));
	vec3 day=vec3(.532,.62,.734)+vec3(.542,.405,.286)*sun;
	day+=vec3(-.055,.028,.057)*through;
	vec3 color=c*day*mix(.48,1.,ao);
	color+=sheen*(.176+.054*side)*vec3(.61,.797,.922)*gloss*ao;
	color+=vec3(.142,.191,.163)*through*gloss*canopy;
	ALBEDO=shoulder(color);
}
"""
const CLEAR = """
render_mode cull_disabled, unshaded, depth_draw_never;
uniform bool portrait=false;
uniform sampler2D cameo : filter_linear,repeat_disable;
void fragment(){
	if(portrait){
		vec2 q=UV-vec2(.5,.329);
		float radius=length(vec2(q.x,min(q.y,0.)*1.525));
		float soft=1.-smoothstep(.479,.497,radius);
		vec4 reflection=texture(cameo,vec2(1.-UV.x,UV.y));
		ALBEDO=mix(reflection.rgb,vec3(.83,.97,.966),.092);
		ALPHA=reflection.a*soft*(FRONT_FACING?.957:0.);
	}else{
		vec3 eye=normalize(CAMERA_POSITION_WORLD-wp);
		vec3 n=face(eye);
		vec3 r=reflect(-eye,n);
		float edge=pow(1.-clamp(dot(eye,n),.0,1.),2.);
		float cloud=smoothstep(.21,.35,r.y)*(1.-smoothstep(.35,.66,r.y));
		float line=1.-smoothstep(.0,.044,abs(r.y-.08-.083*r.x));
		vec3 c=paint.rgb;
		vec3 glint=vec3(.62,.874,.945)*edge+vec3(.51,.49,.36)*cloud+vec3(.29,.27,.23)*line;
		ALBEDO=c*.78+glint;
		ALPHA=min(1.,paint.a*(1.02+.197*cloud)+.27*edge+.085*line);
	}
}
"""
var marine: ShaderMaterial
var enamel: ShaderMaterial
var inlay: ShaderMaterial
var teak: ShaderMaterial
var prism: ShaderMaterial
var current=-1

static func make(body:String)->ShaderMaterial:
	var sh=Shader.new()
	var parts=body.strip_edges().split("\n",true,1)
	sh.code=BASE.replace("shader_type spatial;","shader_type spatial;\n"+parts[0])+parts[1]
	var m=ShaderMaterial.new()
	m.shader=sh
	m.set_shader_parameter("loom",load(GRAIN))
	return m

func _init():
	marine=make(MARINE)
	enamel=make(ENAMEL)
	prism=make(CLEAR)
	inlay=make(DECK)
	inlay.set_shader_parameter("shade",load(BAKE))
	inlay.set_shader_parameter("compass",load(COMPASS))
	teak=inlay.duplicate()
	teak.set_shader_parameter("teak",true)

# The glass roof is drawn before a player can reach the dressing glass.
# Use its compiled program for the portrait too. Only the portrait material
# gets the private 240 x 366 texture. Nothing is added to the roof pass.
func portrait(view:ViewportTexture)->ShaderMaterial:
	var m=prism.duplicate()
	m.set_shader_parameter("portrait",true)
	m.set_shader_parameter("cameo",view)
	return m

func quality(low:bool):
	if int(low)==current:return
	current=int(low)
	for m in [enamel,inlay,teak,marine]:
		m.set_shader_parameter("simple",low)
