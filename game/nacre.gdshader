shader_type canvas_item;
render_mode unshaded;

// Only stamp draws from postmark.gd carry the (2, 7, finish) vertex code.
// All inherited text, 2D props, inventory sprites and untagged drawing use
// their own colours. Nothing in this material samples the scene or the screen.
varying flat float finish;
varying flat float pressure;

void vertex() {
	vec3 key = floor(COLOR.rgb * 255.0 + 0.5);
	bool marked = key.r == 2.0 && key.g == 7.0 && key.b >= 1.0 && key.b < 32.0;
	finish = marked ? mod(key.b, 16.0) : 0.0;
	pressure = marked && key.b > 16.0 ? 0.80 : 1.0;
	if (marked) { COLOR.rgb = vec3(1.0); }
}

// sRGB ramps for Windpost's Compatibility canvas. Chased shadows stay blue-grey,
// the body reflects skylight and the shoulder rolls off into mother-of-pearl.
vec3 silver(float l) {
	vec3 body = mix(vec3(.065,.126,.205), vec3(.59,.715,.795), smoothstep(.015,.61,l));
	return mix(body, vec3(.881,.919,.947), smoothstep(.49,.975,l));
}
vec3 glass(float t) {
	vec3 c = mix(vec3(.052,.145,.225),vec3(.135,.455,.661),smoothstep(.0,.51,t));
	return mix(c,vec3(.73,.938,.982),smoothstep(.45,.91,t));
}
void fragment() {
	if (finish > 0.5) {
		vec3 c=COLOR.rgb;
		float l=dot(c,vec3(.27,.61,.12));
		float cool=max(c.b,c.g)-c.r;
		float chroma=max(c.r,max(c.g,c.b))-min(c.r,min(c.g,c.b));
		vec3 metal=silver(l);
		vec3 out_c=metal;
		if (finish==1.0) {
			// Mountain crest, winged stone and dark midnight cloisonne.
			float water=smoothstep(.01,.11,cool);
			vec3 enamel=glass(l*1.24);
			vec3 stone=glass(.03+c.r*.84);
			float fire=smoothstep(.016,.118,c.r*.59-c.g);
			out_c=mix(mix(metal,stone,fire),enamel,water);
		} else if (finish==2.0 || finish==11.0) {
			// Separately cut title and raised action punches.
			out_c=silver(l*1.025);
			if (finish==11.0) {out_c+=vec3(.025,.017,.012)*smoothstep(.48,.86,l);}
		} else if (finish==3.0 || finish==4.0) {
			// The original ruby and sapphire inlays identify two cuts of crystal.
			bool primary=finish==3.0;
			float mask=primary?smoothstep(.012,.088,.61*c.r-c.g):smoothstep(.013,.106,cool);
			float t=primary?c.r:c.b;
			vec3 crystal=primary ?
				mix(vec3(.407,.693,.833),vec3(.807,.925,.985),smoothstep(.11,.79,t)) :
				( glass(t*.90) + vec3(.022,.056,.079) );
			out_c=mix(metal,crystal,mask);
		} else if (finish==5.0) {
			// Keep only the little heart ruby warm, never the wings or the frame.
			float heart=smoothstep(.012,.086,.61*c.r-c.g);
			out_c=mix(metal,c*vec3(.94,.92,1.)+vec3(.069,.021,.065),heart);
		} else if (finish==6.0 || finish==7.0) {
			// Readable dark wells behind the ivory relief on the pocket-watch keys.
			float water=smoothstep(.012,.088,cool);
			float fire=smoothstep(.01,.10,c.r*.59-c.g);
			out_c=mix(metal,glass(l*.79),water);
			out_c=mix(out_c,glass(c.r*.58)+vec3(.0,.081,.14),fire);
		} else if (finish==8.0) {
			// Cool rag paper, preserving its fine fibres.
			vec3 rag=vec3(.836,.873,.899)+(l-.857)*.71;
			out_c=mix(metal,rag,smoothstep(.54,.77,l));
		} else if (finish==9.0) {
			// Leather and corner protectors.
			vec3 leather=vec3(.055,.133,.225)+vec3(.81,.90,1.03)*l;
			out_c=mix(leather,metal,smoothstep(.0,.13,c.r-c.b));
		} else if (finish==10.0) {
			out_c=mix(vec3(.08,.455,.718),vec3(.747,.937,.973),clamp(l,0.,1.));
			out_c+=vec3(.02,.073,.091)*chroma;
		} else if (finish==12.0) {
			out_c=mix(metal,vec3(.05,.102,.195)+l*.55,1.-smoothstep(.028,.19,chroma));
			out_c=mix(out_c,vec3(.43,.87,.95),smoothstep(.03,.165,.60*c.r-c.g));
		} else if (finish>=13.0) {
			vec3 colour=finish==13.0?vec3(.59,.812,.948):vec3(.704,.744,.78);
			out_c=mix(metal,colour+(l-.84)*.76,smoothstep(.5,.77,l));
		}
		COLOR.rgb=clamp(out_c*pressure,vec3(0.),vec3(1.));
	}
}

