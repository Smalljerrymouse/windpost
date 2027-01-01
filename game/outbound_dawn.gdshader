shader_type sky;
render_mode use_debanding;

uniform sampler2D nimbus : filter_linear_mipmap,repeat_enable;
uniform vec3 sun;
uniform bool simple=false;
uniform float breeze=0.;

void sky() {
	vec3 ray=EYEDIR;
	float y=max(ray.y,0.);
	float d=length(ray-sun);
	float warmth=1./(1.+d*d*14.);
	vec3 dawn=mix(vec3(.83,.91,.938),vec3(1.,.752,.514),warmth);
	vec3 upper=mix(vec3(.102,.566,.804),vec3(.422,.754,.827),warmth);
	vec3 c=mix(dawn,upper,pow(smoothstep(.0,.278,y),.526));
	c=mix(c,vec3(.086,.348,.637),smoothstep(.22,.79,y));
	c+=vec3(.122,.118,.106)*exp(-45.*y);

	// Condensation and a thin layer of high cirrus move at different speeds.
	vec2 uv=ray.xz*vec2(.179,.21)/(y+.163);
	vec2 wind=vec2(.00162,-.00054)*breeze;
	vec2 q=uv+vec2(.613,.402)+wind;
	vec4 cell=textureLod(nimbus,q,0.);
	float mass=cell.r;
	float edge=cell.g;
	float veil=cell.b;
	if(!simple) {
		vec4 fold=textureLod(nimbus,q.yx*2.08+vec2(.71,.55)-wind*.44,.45);
		mass=.71*cell.r+.18*fold.r+.11*cell.a;
		mass+=.074*(textureLod(nimbus,q*4.83,.34).g-.5);
		edge=textureLod(nimbus,q+.018*sun.xz,.1).r;
		veil=textureLod(nimbus,uv*.693-.48*wind,.6).b;
	}
	float rim=clamp(3.36*(mass-edge)+cell.a*.28+.27,0.,1.);
	float height=smoothstep(.009,.124,y);
	float bank=smoothstep(.402,.533,mass+.027*cell.a)*height;
	vec3 cool=mix(vec3(.619,.78,.892),vec3(.954,.752,.648),warmth);
	vec3 ivory=mix(vec3(.986,.991,1.),vec3(1.,.926,.751),warmth);
	c=mix(c,ivory,height*.233*smoothstep(.37,.83,veil));
	c=mix(c,mix(cool,ivory,rim),.871*bank);
	float halo=1./(1.+d*d*194.);
	c+=vec3(.295,.232,.131)*halo+vec3(.18,.167,.117)*exp(-33.*d);
	c=mix(c,vec3(1.,.998,.901),1.-smoothstep(.026,.0278,d));

	float west=pow(max(0.,dot(ray.xz,sun.xz)),21.);
	vec3 sea=mix(vec3(.686,.847,.909),vec3(1.,.879,.692),west);
	vec3 blue=mix(vec3(.268,.624,.793),vec3(1.,.826,.681),west*west*.62);
	sea=mix(sea,blue,sqrt(smoothstep(.0,.078,-ray.y)));
	float far_line=sin(ray.y*671.+veil*22.+.37*breeze);
	float sparkle=smoothstep(.927,1.,far_line)*smoothstep(.453,.62,cell.r);
	sea+=vec3(.049,.054,.066)*(sparkle*west+far_line*.15);
	COLOR=mix(c,sea,smoothstep(.0,.011,-ray.y));
}
