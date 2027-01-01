shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled;

// UV.x is surface class (0 skin, 1 wing, 2 hide, 3 enamel, 4 plume).
// UV.y is the polished fraction. The colour bands and pigment pools are
// defined in the animal's own space; they travel with the family.
uniform vec3 daylight=vec3(1.);
uniform vec3 mist=vec3(.70,.84,.93);
uniform vec2 haze=vec2(855.,951.);
uniform float grade=2.;
varying vec3 local_p;
varying float fog_mix;
varying vec3 sun;
void vertex(){
	local_p=VERTEX;
	vec3 p=(MODELVIEW_MATRIX*vec4(VERTEX,1.)).xyz;
	fog_mix=smoothstep(haze.x,haze.y,length(p))*.91;
	sun=(VIEW_MATRIX*vec4(normalize(vec3(.53,.51,-1.)),0.)).xyz;
}

void fragment(){
	vec3 n=normalize(NORMAL);
	float facing=clamp(dot(n,VIEW),0.,1.);
	float lit=dot(n,sun);
	float wrap=smoothstep(-.92,.92,lit);
	vec3 pigment=COLOR.rgb;
	float mask=UV.x;
	float gloss=UV.y;
	vec3 q=local_p;
	if(mask<1.5 && grade>.5){
		// Thin, asymmetric pools of glacial colour on back and fin tips.
		vec3 p=q*vec3(1.16,2.8,1.93);
		float vein=sin(p.x+sin(p.z*.93)+p.y)+sin(p.z*.91-p.y*.7+p.x*.76);
		float sheen=smoothstep(.54,1.89,vein)*smoothstep(-1.4,1.,q.y);
		pigment=mix(pigment,vec3(.85,1.,1.),.215*sheen);
		pigment+=vec3(.022,.019,.013)*vein;
		if(grade>1.5 && mask<.5){
			float dapples=sin(p.z*2.39+vein)*sin(p.x*3.41-p.y*1.78)+sin(p.y*4.3+p.x*2.58);
			pigment=mix(pigment,vec3(1.,1.,.96),.38*smoothstep(1.17,1.96,dapples)*smoothstep(-.2,1.9,q.y));
			float folds=sin(dot(p,vec3(6.56,3.1,2.99))+vein*.76);
			pigment+=.027*folds*sheen;
		}
	}
	if(mask<.5){
		// Pale underjaw and warm blush. Keep the outline under the eye soft.
		float gap=q.y+.52+.13*sin(q.x*1.42);
		float ivory=1.-smoothstep(-.15,.052,gap);
		pigment=mix(pigment,vec3(1.,.965,.87),.62*ivory);
		float s=length((q.xy+vec2(4.26,.32))*vec2(1.09,2.27));
		pigment=mix(pigment,vec3(1.,.605,.52),.462*(1.-smoothstep(.08,1.05,s)));
	} else if(mask<1.5 && grade>.5){
		// Glacial streaks follow the sweep of each foil.
		float d=abs(q.z);
		float flow=sin(14.*(q.x-.19*d*d)+.9*sin(q.y*3.1));
		pigment+=.036*flow*smoothstep(1.1,2.87,d);
		pigment=mix(pigment,vec3(.91,.98,1.),.36*smoothstep(.69,.93,flow)*smoothstep(2.62,3.89,d));
	} else if(mask>1.5 && mask<2.5 && grade>1.5){
		float grains=sin(13.*q.x+11.*q.z)*sin(q.y*51.-q.z*7.);
		pigment*=1.+.043*grains;
	}
	float rim=1.-facing;
	float glint=max(dot(n,normalize(sun+VIEW)),0.);
	float spec=glint*glint;
	spec*=spec; spec*=spec; spec*=spec;
	vec3 light=mix(vec3(.643,.744,.852),vec3(1.115,1.092,1.063),wrap);
	// Light bounced by the snow under the pod.
	light+=vec3(.025,.033,.035)*(1.-abs(lit));
	vec3 finish=pigment*light;
	finish+=vec3(.91,.985,1.)*(.062*rim*rim+.26*spec)*gloss;
	finish+=vec3(.30,.75,1.)*rim*rim*rim*(mask<1.5?.115:.026);
	if(mask>3.5)finish=mix(finish,pigment,.75);
	ALBEDO=mix(finish*daylight,mist,fog_mix);
}
