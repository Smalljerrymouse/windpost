shader_type spatial;
render_mode cull_disabled, specular_disabled, ambient_light_disabled;
uniform sampler2D cloth : filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D pantry : filter_linear_mipmap, repeat_disable;
varying vec3 pos;
varying vec3 direction;
varying vec3 tint;
// Adjacent rings may use different finishes. Interpolating a material ID
// across the join would sample unrelated tiles between their two values.
varying flat float finish_id;
void vertex() {
	pos=VERTEX;
	direction=MODEL_NORMAL_MATRIX*NORMAL;
	tint=COLOR.rgb;
	finish_id=floor(.5-UV.x);
}
void fragment() {
	vec3 w=direction;
	w*=inversesqrt(max(dot(w,w),.00001));
	vec3 v=mat3(INV_VIEW_MATRIX)*VIEW;
	w=dot(w,v)<0.?-w:w;
	vec3 r=reflect(-v,w);
	float rim=1.-clamp(dot(w,v),0.,1.);
	float skydome=clamp(.5+.5*w.y,0.,1.);
	float sun=dot(w,normalize(vec3(-.51,.79,.37)));
	float lamp=smoothstep(-.55,.94,sun);
	float glaze=pow(max(0.,1.-abs(.39-r.y+.28*r.x)),6.);
	float glint=pow(max(0.,dot(r,vec3(-.481,.841,.246))),33.);
	vec3 c=tint;
	float high=max(c.r,max(c.g,c.b));
	float low=min(c.r,min(c.g,c.b));
	float metal=smoothstep(.41,.83,low)*(1.-smoothstep(.09,.28,high-low));
	
	float sheen=.48;
	bool mapped=UV.x>0.;
	float id=finish_id;
	if(mapped){
		c*=texture(cloth,UV).rgb;
		metal=step(.335,UV.y)*(1.-step(.334,UV.x))*(1.-step(.668,UV.y));
		metal+=step(.669,UV.y)*(1.-step(.669,UV.x));
		sheen=UV.y>.335?.59:.19;
		if(UV.x<.334 && UV.y>.67)c=mix(c,vec3(.43,.98,1.),.16);
		if(UV.x>.334 && UV.x<.665 && UV.y>.335 && UV.y<.663)
			c*=vec3(1.20,1.04,1.04);
	}else if(id==15.){
		// Opaque glass for the mobile renderer. Reflect the sky in the
		// flutes, without alpha sorting between neighbouring bells.
		float flute=smoothstep(.60,.96,cos(9.*atan(w.x,w.z+.0001)));
		float tip=smoothstep(.14,.31,pos.y);
		c=mix(c*vec3(.53,.76,1.),vec3(.72,.96,1.),.37*tip+.42*rim+.15*flute);
		c+=vec3(.20,.30,.31)*pow(abs(w.x),11.)+.163*flute;
		sheen=1.28;
		metal=.16;
	}else if(id>=6.){
		// Object-space projected microstructure. No camera noise or time dependency.
		float tile=id-6.;
		vec2 cell=vec2(mod(tile,3.),floor(tile/3.));
		vec2 slope=vec2(pos.x+pos.z*.477,pos.y-pos.z*.731);
		float freq=(tile==7.||tile==6.)?1.92:1.27;
		vec2 coord=abs(fract(slope*freq+.27)*2.-1.);
		vec3 swatch=texture(pantry,(cell+.035+.93*coord)/3.).rgb;
		float lightness=dot(swatch,vec3(.28,.59,.13));
		float elev=smoothstep(-.27,.225,pos.y);
		float green=smoothstep(.015,.25,c.g-c.r);
		vec3 natural=mix(c,vec3(.194,.398,.165)*high,green*.24);
		vec3 warm=mix(natural,natural*vec3(1.085,.913,.785),1.-green);
		float amp=.45;
		metal=.05;
		if(tile==0.){
			c=warm;
			c*=.95+.17*elev;
			c+=vec3(.094,.013,.006)*high*(1.-green)*(1.-elev);
			amp=.71;
			sheen=.48;
		}else if(tile==1.){
			c=mix(c,natural,green);
			c*=.91+.245*elev;
			amp=.85;sheen=.23;
		}else if(tile==2.){
			amp=.72;
			c=mix(c,c.bgr,.14*rim)+vec3(.028,.059,.108)*elev;
			sheen=1.17;
		}else if(tile<6.){
			c=mix(c,warm,.45);
			sheen=tile==4.?.61:.235;
			amp=tile==5.?.81:.69;
			lightness-=tile==5.?.378:(tile==3.?.149:-.093);
		}else if(tile==6.){
			amp=.83;sheen=.16;
		}else if(tile==7.){
			amp=.73;sheen=.237;
			c=mix(c,c*vec3(.75,.904,.983),.3);
		}else{
			amp=.54;metal=.783;sheen=.70;
		}
		c*=clamp(1.+(lightness-.50)*amp,.64,1.48);
	}else{
		vec2 p=(pos.xy+pos.z*vec2(.467,.837))*2.67;
		vec2 uv=.70+.27*abs(fract(p)*2.-1.);
		uv.y-=.334;
		float grain=texture(cloth,uv).r-.556;
		bool forged=id==2.;
		bool food=id==1.;
		bool nectar=id==3.;
		bool canvas=id==4.;
		if(forged)metal=max(metal,.86);
		if(food)metal*=.07;
		if(canvas)metal*=.09;
		c*=1.+grain*(food?.31:(canvas?.46:.21));
		if(food)c=mix(c,vec3(.934,.614,.369)*high,.067);
		else if(canvas)c=mix(c,c*vec3(.73,.856,.96),.23);
		else if(nectar)c=mix(c,c.bgr,.081*rim);
		sheen=food?.28:(canvas?.13:(nectar?.93:.66));
	}
	vec3 bounce=mix(vec3(.64,.655,.697),vec3(.89,.956,1.04),skydome);
	vec3 base=c*(bounce+.165*lamp);
	base+=vec3(.081,.111,.133)*rim*rim*(1.16-.55*smoothstep(.11,.45,low));
	float shine=glaze*(.105*sheen+.227*metal)+glint*(sheen*.296+metal*.241);
	base+=vec3(.891,.964,1.)*shine;
	base*=1.-.154*metal*(1.-smoothstep(.0,.32,abs(r.y+.064)));
	vec3 peak=max(base-.85,vec3(0.));
	base=min(base,vec3(.85))+peak/(1.+peak*5.);
	float self_light=id==5.?1.:.82;
	EMISSION=base*self_light;
	ALBEDO=base*(1.-self_light)*.78;
}
