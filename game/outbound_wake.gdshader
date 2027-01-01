shader_type spatial;
render_mode unshaded,cull_disabled,fog_disabled;

uniform sampler2D cloth : filter_linear_mipmap,repeat_enable;
uniform vec3 sun;
uniform bool simple=false;
uniform float tide=0.;
varying vec2 surface;
void vertex(){surface=(MODEL_MATRIX*vec4(VERTEX,1.)).xz;}

// Signed distance in the water plane. Stations are the hull below the gallery.
float hull(vec2 p) {
	float z=p.y;
	float w=mix(.82,5.332,clamp((z+49.88)/4.17,0.,1.));
	w+=4.878*clamp((z+45.71)/7.63,0.,1.)+3.37*clamp((z+38.08)/7.52,0.,1.);
	w+=.26*clamp((z+30.56)/18.96,0.,1.);
	w-=1.28*clamp((z-13.826)/4.641,0.,1.)+4.39*clamp((z-18.467)/3.225,0.,1.);
	return max(abs(p.x)-w,max(-49.88-z,z-21.692));
}

void fragment() {
	vec2 p=surface;
	vec3 to_lens=CAMERA_POSITION_WORLD-vec3(p.x,-10.,p.y);
	float dist=length(to_lens);
	vec3 eye=to_lens/max(.001,dist);
	vec2 back=eye.xz/max(.001,length(eye.xz));
	float facing=max(0.,dot(-back,sun.xz));
	float path=pow(facing,21.);
	float glint=pow(path,6.);
	float t=tide;
	vec2 flow=vec2(.012,-.077)*t;
	vec2 face=vec2(dot(p,vec2(-.81,.59)),dot(p,vec2(.59,.81)));
	vec2 uv=face*vec2(.013,.052);
	vec4 a=texture(cloth,uv+flow*.66);
	vec4 b=texture(cloth,(uv.yx-vec2(flow.y,flow.x)*.41)*vec2(.74,1.29)+.08*a.g);
	float pattern=.5*(a.g+b.g);
	vec2 offset=vec2(a.a,b.a)-.5;
	float swell=sin(face.y*2.61+pattern*17.+offset.x*16.-t*2.07);
	float band=smoothstep(70.,210.,dist);
	float shore=hull(p);
	float shelf=1.-smoothstep(.04,42.,shore+6.*offset.y);
	vec3 c=mix(vec3(.027,.403,.583),vec3(.178,.584,.761),band);
	c=mix(c,vec3(.032,.731,.76),.65*shelf);
	c+=vec3(.112,.179,.165)*(pattern-.47+offset.x*.29);
	c+=vec3(.029,.042,.05)*(swell*.61+offset.y);
	float gleam=glint*(.28+.24*band);
	c=mix(c,vec3(1.,.836,.58),gleam);
	float sunfleck=smoothstep(.76,.99,swell)*smoothstep(.461,.697,pattern);
	float light=smoothstep(.39,.92,glint)*smoothstep(.518,.701,pattern+.09*swell);
	float flicker=(light*.86+sunfleck*(.43+.44*path))*(1.-smoothstep(119.,294.,dist));
	if(!simple) {
		float ripple=texture(cloth,uv*1.96+flow*.19).a;
		flicker+=.66*glint*smoothstep(.751,.89,ripple+.085*swell);
	}
	c=mix(c,vec3(1.,.967,.847),min(1.,flicker));
	float west=pow(max(0.,dot(-eye.xz,sun.xz)),21.);
	vec3 haze=mix(vec3(.686,.847,.909),vec3(1.,.879,.692),west);
	vec3 blue=mix(vec3(.268,.624,.793),vec3(1.,.826,.681),west*west*.62);
	haze=mix(haze,blue,sqrt(smoothstep(.0,.078,eye.y)));
	c=mix(c,haze,smoothstep(172.,379.,dist));

	// Approximate the broken reflection with a ray into the waterline shape.
	// This does not render a second copy of the ship or use a screen texture.
	float height=max(.057,eye.y);
	vec2 drift=p+offset*vec2(3.9,5.9)+back*(1.21*swell);
	float dark=1.-smoothstep(.05,5.,shore+1.04*offset.y);
	float reflection=1.-smoothstep(-1.,5.,hull(drift-eye.xz*(4.61/height)));
	float fading=1.-smoothstep(2.,26.,shore);
	c=mix(c,vec3(.011,.189,.256),min(.93,.74*dark+.59*reflection*fading));
	if(!simple){
		float window=1.-smoothstep(-2.,5.,hull(drift-eye.xz*(8.3/height)));
		c=mix(c,vec3(.823,.84,.705),max(0.,window-reflection)*.27*(1.-smoothstep(7.,37.,shore)));
	}

	// Two curved foam ridges leave the bow, merge into the broken side wash
	// and separate at the stern, where the turning screws leave a wider trail.
	float run=max(0.,p.y+50.);
	float wash=smoothstep(-51.3,-47.,p.y)*(1.-smoothstep(36.,118.,p.y));
	float foam=0.;
	if(wash>.001 && abs(p.x)<64.) {
		vec2 wake_uv=p*vec2(.092,.065)+vec2(.0,-.176*t);
		vec4 noise=texture(cloth,wake_uv+offset*.17);
		float curl=noise.a-.5;
		float fine=.35*a.a+.33*noise.g+.32*b.g;
		float bow=1.-smoothstep(6.,31.,run);
		float flow_width=1.67+1.7*bow+smoothstep(25.,62.,run)*2.6;
		float froth=shore+1.93*curl+1.07*offset.y-.13*swell;
		float suds=1.-smoothstep(.35,flow_width,abs(froth-.68));
		float crest=1.-smoothstep(.04,.82,abs(froth-.96));
		float arc=min(1.45+run*1.05,8.2+run*.424);
		float track=abs(p.x)-arc+2.9*curl+.31*sin(run*.31-1.08*t)+.7*offset.x;
		float lip=1.-smoothstep(.1,1.2+run*.018,abs(track));
		float trail=1.-smoothstep(.18,4.54,abs(track+2.87));
		float wing=smoothstep(4.,14.,run)*(1.-smoothstep(21.,83.,run));
		float trough=smoothstep(12.,28.,p.y)*(1.-smoothstep(61.,115.,p.y));
		float churn=1.-smoothstep(5.1,15.+.163*run,abs(p.x)+4.1*curl);
		float vein=1.-smoothstep(.42,3.7,abs(abs(p.x)-9.83-.182*(p.y-18.)+2.36*curl));
		suds*=1.-smoothstep(19.,26.,p.y);
		float spume=smoothstep(.372,.663,fine);
		float bubbles=smoothstep(.461,.596,fine+.097*noise.a);
		float spray=(suds*(.61+bow*.259)+.37*crest)*(.41+.65*spume);
		spray+=wing*(.69*lip+.45*trail)*bubbles;
		spray+=trough*(.51*churn+.67*vein)*spume;
		foam=clamp(spray*wash,0.,1.);
		c=mix(c,vec3(.181,.828,.834),.46*wash*clamp(suds+wing*trail+trough*churn,0.,1.));
	}
	ALBEDO=mix(c,vec3(.906,.999,.987),foam);
}
