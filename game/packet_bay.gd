extends "res://deck_sea.gd"
## The quiet morning anchorage. Lives only in the intact liner scene.
const Craft=preload("res://packet_craft.gd")
const Grain="res://packet_grain.png"
const KEY=Vector3(-.557,.589,-.586)
const DISTANT="""
vec3 offshore(float dawn,float y){
	float tint=dawn*dawn;
	vec3 horizon=mix(vec3(.782,.873,.911),vec3(1.,.914,.734),tint);
	vec3 ripple=mix(vec3(.399,.686,.812),vec3(.69,.782,.763),tint*tint);
	return mix(horizon,ripple,pow(smoothstep(.0,.096,abs(y)),.373));
}
"""
const PEACH="""
shader_type sky;
render_mode use_debanding;
uniform sampler2D atlas : filter_linear_mipmap,repeat_enable;
uniform vec3 key;
uniform bool simple = false;
"""+DISTANT+"""
float bank(vec2 p){
	vec4 a=textureLod(atlas,p,1.);
	vec4 b=textureLod(atlas,p*2.416,1.);
	return .506*a.g+.214*b.g+.195*a.a+.085*b.a;
}
void sky(){
	vec3 d=EYEDIR;
	float h=max(.0,d.y);
	float side=dot(normalize(vec3(d.x,.001,d.z)),normalize(vec3(key.x,0.,key.z)));
	float dawn=clamp(.5+.5*side,0.,1.);
	float s=length(d-key);
	float halo=exp(-2.36*s);
	vec3 day=mix(vec3(.804,.893,.893),vec3(1.,.792,.595),dawn*dawn);
	vec3 blue=mix(vec3(.26,.694,.854),vec3(.42,.778,.881),dawn);
	vec3 c=mix(day,blue,smoothstep(.005,.339,h));
	c=mix(c,vec3(.119,.481,.759),pow(smoothstep(.136,.99,h),.87));
	c+=vec3(.146,.128,.087)*exp(-31.*h);
	if(h>.004){
		vec2 uv=d.xz*vec2(.196,.174)/(h+.071);
		float n=bank(uv);
		float w=smoothstep(.486,.756,n);
		float a=smoothstep(.026,.13,h)*(1.-smoothstep(.47,.962,h));
		float mask=smoothstep(.55,.658,n)*a;
		vec3 cloud=mix(vec3(.725,.808,.916),vec3(1.,.963,.887),w);
		vec2 offset=uv*(1.-.026*min(1.,h*6.));
		float rim=.282;
		if(!simple)rim=1.-smoothstep(.42,.565,bank(offset));
		cloud+=vec3(.16,.124,.11)*rim;
		vec3 haze=mix(vec3(.966,.932,.838),vec3(.937,.948,.989),w);
		c=mix(c,haze,.16*sqrt(w)*a);
		c=mix(c,cloud,mask*.659);
	}
	c+=vec3(.458,.257,.183)*halo+vec3(.373,.288,.204)*exp(-14.*s);
	c=mix(c,vec3(1.,.998,.862),1.-smoothstep(.038,.041,s));
	COLOR=mix(c,offshore(dawn,d.y),smoothstep(.0,.003,-d.y));
}
"""
const BAY=""" 
shader_type spatial;
render_mode unshaded,cull_disabled,fog_disabled;
uniform sampler2D cloth : filter_linear_mipmap,repeat_enable;
uniform float tide=0.;
uniform vec3 sun;
uniform sampler2D deck_light : filter_linear_mipmap,repeat_disable;
uniform vec2 visitor=vec2(92.,92.);
uniform vec2 red_buoy=vec2(-1.78,-16.1);
uniform vec2 blue_buoy=vec2(1.78,-22.);
uniform vec2 letter=vec2(0.,-19.);
uniform bool pool=false;
uniform bool simple=false;
varying vec3 point;
void vertex(){point=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;}
"""+DISTANT+"""
float wave(float radius,float clock,float stop) {
	float curl=sin((radius-clock)*17.);
	return smoothstep(.23,.98,curl)*(1.-smoothstep(.0,stop,radius));
}
float edge(float k,float z){
	float breadth=13.84-.15*smoothstep(-11.,15.,z);
	float stem=mix(.845,5.38,smoothstep(-50.41,-46.,z));
	breadth=min(breadth,mix(10.22,13.85,clamp((z+38.08)/7.52,0.,1.)));
	if (z< -38.08)breadth=mix(5.38,10.22,clamp((z+45.71)/7.63,0.,1.));
	if (z< -45.71)breadth=stem;
	breadth=min(breadth,13.81-.27*max(0.,z-13.826));
	if(z>18.46)breadth=12.56-1.36*(z-18.46);
	return max(k-breadth,max(-49.88-z,z-21.692));
}
void fragment(){
	vec2 p=point.xz;
	float t=tide;
	vec3 look=CAMERA_POSITION_WORLD-point;
	float dist=length(look);
	vec3 eye=look/max(.001,dist);
	vec2 shift=t*vec2(.009,.016);
	vec2 q=pool?p*vec2(.116,.147):p*vec2(.022,.038);
	vec4 a=texture(cloth,q+shift);
	vec4 b=texture(cloth,vec2(q.y,-q.x)*.816-shift*.537+a.g*.031);
	vec2 uv=vec2(a.a,b.a)-.5;
	float pattern=a.g*.48+b.g*.52;
	float crest=sin(q.y*171.+t*1.91+pattern*23.+uv.x*16.);
	vec2 reflection=eye.xz/max(.015,length(eye.xz));
	float facing=max(0.,dot(-reflection,normalize(sun.xz)));
	float path=pow(facing,14.);
	float fresnel=pow(1.-max(.0,eye.y),3.);
	vec3 color;
	if(pool){
		// Pool geometry and its sampled floor share the same rounded corners.
		vec2 corner=max(abs(p+vec2(0.,19.))-vec2(2.7,4.6),vec2(0.));
		float lip=length(corner);
		float depth=clamp((1.04-lip)*1.89,0.,1.);
		vec2 base=p-(eye.xz*.304+uv*.216)*depth;
		vec2 grid=base*5.7;
		vec2 w=max(fwidth(grid),vec2(.008));
		vec2 tile=smoothstep(vec2(.466)-w*.573,vec2(.466)+w*.573,abs(fract(grid)-.5))*min(vec2(1.),.086/w);
		float line=max(tile.x,tile.y)*(.71-.55*depth);
		float fleck=simple?.018:fract(dot(fract(floor(grid)*vec2(.087,.197)),vec2(41.03,27.35)))*.037;
		color=mix(vec3(.32,.84,.813),vec3(.044,.557,.667),depth);
		color+=vec3(.042,.25,.173)*pattern+vec3(fleck);
		color+=line*vec3(.261,.188,.144);
		float lint=abs(uv.x-uv.y+.049*sin(dot(base,vec2(.1,5.))));
		float caustic=1.-smoothstep(.015,.087,lint);
		color+=vec3(.193,.142,.109)*caustic*(.14+.86*smoothstep(.22,.76,b.g));
		color*=.738+.262*smoothstep(.0,.35,1.061-lip);
		float d=min(distance(p,red_buoy),distance(p,blue_buoy));
		float e=length((p-letter)*vec2(.82,1.18));
		color*=1.-.458*(1.-smoothstep(.09,.461,e))-.462*(1.-smoothstep(.152,.43,abs(d-.679)));
		float r=distance(p,visitor);
		float rings=0.;
		if(!simple){
			rings=wave(abs(d-.69),t*.151,.53)*.91+wave(e,t*.137,.792)*.71;
			if(r<1.91)rings+=wave(r,t*.311+uv.x*.043,1.92)*.937;
		}
		color+=vec3(.264,.241,.184)*rings;
		color=mix(color,vec3(.645,.887,.945),fresnel*.658);
		color+=vec3(.226,.18,.107)*smoothstep(.86,.996,crest)*smoothstep(.608,.898,pattern);
		color+=vec3(.18,.16,.138)*smoothstep(1.,1.087,lip);
		if(!simple){
			// Local reflection of the four striped awnings on a shallow
			// rippled surface. No offscreen camera or framebuffer copy.
			vec2 reflected=p-eye.xz*(3.075/max(.137,eye.y))+uv*1.337;
			vec2 shade=vec2(abs(reflected.x)-7.72,abs(reflected.y+19.25)-3.55);
			float canopy=(1.-smoothstep(1.462,1.934,length(shade)));
			vec3 tint=reflected.x<0.?vec3(.57,.38,.296):vec3(.107,.34,.41);
			float stripe=sin(6.*atan(shade.y,shade.x+.001));
			tint=mix(tint,vec3(.932,.813,.658),smoothstep(-.41,.41,stripe));
			color=mix(color,tint,canopy*(.076+.369*fresnel));
			vec2 light_uv=(p+vec2(15.918,53.917))/vec2(32.,80.);
			vec2 film=texture(deck_light,light_uv).rg;
			color*=.821+.109*film.x+.07*film.y;
		}
	}else{
		float hull=edge(abs(p.x),p.y);
		float undertow=1.-smoothstep(.11,20.,max(.0,hull)+3.*(a.g-.5));
		float blue=smoothstep(29.,138.,dist);
		float horizon=smoothstep(69.,322.,dist);
		float fold=simple?pattern:texture(cloth,p*.007+uv*.041).g;
		color=mix(vec3(.056,.516,.673),vec3(.076,.399,.629),blue);
		color=mix(color,vec3(.047,.69,.704),undertow*.723+.374*fold);
		color+=vec3(.073,.114,.116)*(pattern-.42+uv.x*.43);
		color+=vec3(.249,.138,.066)*path;
		float small=1.-smoothstep(53.,177.,dist);
		float flicker=smoothstep(.89,.996,crest)*smoothstep(.526,.762,pattern)*small;
		float fire=(simple?0.:pow(max(0.,crest),12.))*smoothstep(.047,.306,uv.x);
		color=mix(color,vec3(1.,.961,.795),min(1.,flicker*(.42+1.11*path)+fire*.49*path));
		color=mix(color,vec3(.602,.839,.895),fresnel*.284);
		// A moored ship has a broken collar of foam, no long propeller wake.
		float band=abs(hull);
		color*=1.-(1.-smoothstep(.05,3.26,band+uv.x*.74))*.548;
		float surge=hull+uv.x*.65+.412*sin(p.y*.481+t*.913);
		float suds=(1.-smoothstep(.0,1.266,abs(surge)))*smoothstep(.298,.695,b.a);
		float splashes=(1.-smoothstep(.0,.547,abs(surge-1.24)))*smoothstep(.586,.88,a.g);
		color=mix(color,vec3(.764,.96,.929),suds*.927+splashes*.37);
		color=mix(color,mix(vec3(.495,.795,.859),vec3(.937,.843,.682),path*.746),horizon);
		float dawn=.5-.5*dot(reflection,normalize(sun.xz));
		color=mix(color,offshore(dawn,eye.y),smoothstep(146.,302.,dist));
	}
	ALBEDO=color;
}
"""
var traffic=[]
var morning:ShaderMaterial
func setup():
	super.setup()
	var sun=KEY.normalized()
	var sky=paint(PEACH)
	morning=sky
	sky.set_shader_parameter("atlas",load(Grain))
	sky.set_shader_parameter("key",sun)
	for child in get_children():
		if child is WorldEnvironment:child.environment.sky.sky_material=sky
	light.rotation_degrees=Vector3(-rad_to_deg(asin(sun.y)),rad_to_deg(atan2(sun.x,sun.z)),0.)
	light.light_color=Color("ffe7bd")
	var sh=preload("res://shader_depot.gd").take(BAY)
	ocean.shader=sh
	pool.shader=sh
	for m in [ocean,pool]:
		m.set_shader_parameter("cloth",load(Grain))
		m.set_shader_parameter("sun",sun)
	pool.set_shader_parameter("pool",true)
	pool.set_shader_parameter("deck_light",load("res://packet_light.png"))

func update(clock:float,low:bool,indoors:=false):
	if mode!=(int(low)+2*int(indoors)):
		for mat in [morning,pool,ocean]:mat.set_shader_parameter("simple",low)
	super.update(clock,low,indoors)
