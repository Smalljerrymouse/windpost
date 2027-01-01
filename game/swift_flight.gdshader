shader_type spatial;
render_mode cull_disabled, unshaded;
// All parameters belong to one bird, never to the shared material of a parcel.
// x nod, y lateral tilt, z eyes open, w lower bill
uniform vec4 face = vec4(0.,0.,1.,0.);
// x wing extension, y beat, z breathing, w body lean
uniform vec4 action = vec4(0.);
varying vec3 tint;
varying vec3 dir;
varying float polish;

mat2 swivel(float a){
	float c=cos(a),s=sin(a);
	return mat2(vec2(c,s),vec2(-s,c));
}
void vertex(){
	float part=floor(UV.y+.5);
	vec3 p=VERTEX;
	vec3 n=NORMAL;
	polish=0.;
	if(part>.5 && part<3.5){
		if(part==2.){
			p.y=.163+(p.y-.163)*face.z;
			p.z+=.001*(1.-face.z);
			n.y/=max(face.z,.04);
			polish=.95;
		}
		if(part==3.){
			mat2 beak=swivel(face.w*.84);
			p.yz=vec2(.143,.103)+beak*(p.yz-vec2(.143,.103));
			p.z+=face.w*.003;
			n.yz=beak*n.yz;
		}
		mat2 tilt=swivel(face.y);
		mat2 nod=swivel(face.x);
		vec3 neck=vec3(0.,.123,.001);
		p-=neck;
		p.yz=nod*p.yz;
		p.xy=tilt*p.xy;
		n.yz=nod*n.yz;
		n.xy=tilt*n.xy;
		p+=neck;
	}else if(part==4. || part==5.){
		float s=part==4.?-1.:1.;
		vec3 shoulder=vec3(.077*s,.099,-.012);
		mat2 swing=swivel(1.1*action.x*s);
		mat2 beat=swivel(action.y*s);
		p-=shoulder;
		p.xz=swing*p.xz;
		p.xy=beat*p.xy;
		n.xz=swing*n.xz;
		n.xy=beat*n.xy;
		p+=shoulder;
	}else if(part==6.){
		p.y+=.022*action.x;
		p.z-=.033*action.x;
	}else if(part==7.){
		mat2 fan=swivel(.21*action.y+.06*face.x);
		p.yz=vec2(.07,-.066)+fan*(p.yz-vec2(.07,-.066));
		n.yz=fan*n.yz;
	}
	if(part!=6.){
		mat2 bank=swivel(action.w);
		p.yz=vec2(.084,0.)+bank*(p.yz-vec2(.084,0.));
		n.yz=bank*n.yz;
		p.y*=1.+action.z;
	}
	VERTEX=p;
	dir=MODEL_NORMAL_MATRIX*n;
	tint=COLOR.rgb;
}
void fragment(){
	vec3 n=normalize(dir);
	vec3 v=mat3(INV_VIEW_MATRIX)*VIEW;
	n=dot(n,v)<0.?-n:n;
	float warm=clamp(dot(n,vec3(-.49,.78,.39))*.69+.57,0.,1.);
	float rim=1.-clamp(dot(n,v),0.,1.);
	vec3 hue=tint*mix(vec3(.59,.65,.74),vec3(1.07,1.05,.98),warm);
	hue+=rim*rim*vec3(.083,.146,.17);
	float spec=max(0.,dot(n,normalize(v+vec3(-.55,.78,.3))));
	spec*=spec;spec*=spec;spec*=spec;spec*=spec;
	ALBEDO=hue+vec3(.74,.91,1.)*spec*(.038+spec*polish*.34);
}
