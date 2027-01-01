shader_type spatial;
render_mode unshaded,cull_disabled;
uniform sampler2D pierced : filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D watch : filter_linear_mipmap_anisotropic, repeat_disable;
uniform bool simple=false;
varying vec3 wp;
varying vec3 wn;
void vertex(){
	wp=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	wn=MODEL_NORMAL_MATRIX*NORMAL;
}
void fragment(){
	vec2 dxuv=dFdx(UV);
	vec2 dyuv=dFdy(UV);
	vec4 cut;
	if(UV.x>1.){
		cut=textureGrad(watch,UV-vec2(1.,0.),dxuv,dyuv);
	}else{
		cut=textureGrad(pierced,UV,dxuv,dyuv);
	}
	vec3 v=CAMERA_POSITION_WORLD-wp;
	float range=length(v);
	v/=max(range,.001);
	vec3 n=normalize(wn);
	float l=dot(cut.rgb,vec3(.27,.63,.10));
	// Project the fine chasing gradient onto the curved bronze casting.
	// No screen sampler. At distance the mip chain carries the detail.
	if (!simple){
		vec3 dx=dFdx(wp);
		vec3 dy=dFdy(wp);
		vec3 a=cross(dy,n);
		vec3 b=cross(n,dx);
		float area=dot(dx,a);
		float local=(1.-smoothstep(2.,11.,range))*.0019;
		vec3 grad=dFdx(l)*a+dFdy(l)*b;
		n=normalize(n-local*sign(area)*grad/max(abs(area),.0000002));
	}
	if(cut.a<.43){discard;}
	if(dot(n,v)<0.)n=-n;
	vec3 r=reflect(-v,n);
	float noon=dot(n,vec3(-.557,.589,-.586));
	float shade=.91+.119*noon+.061*n.y;
	float edge=1.-clamp(dot(v,n),0.,1.);
	float sparkle=pow(max(0.,1.-abs(r.y-.34+.12*r.x)),7.);
	float ice=smoothstep(.11,.21,cut.b-cut.r);
	vec3 tone=mix(cut.rgb*vec3(.948,1.,1.047),cut.rgb*vec3(.74,1.21,1.25),ice);
	vec3 gleam=vec3(.64,.837,1.)*(sparkle*.307+.164*edge*edge)*smoothstep(.21,.68,l);
	ALBEDO=clamp(shade*tone+gleam+vec3(.007,.019,.034),vec3(0.),vec3(.999));
}
