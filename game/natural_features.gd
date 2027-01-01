extends RefCounted
## A single pass shares weather and time with the scene. Vertex groups
## reveal pressure, flow and direction without a HUD marker or physics prop.
const Weave=preload("res://natural_weave.gd")
const H=Vector3(1.,0.,1.)
const CODE="""
shader_type spatial;
render_mode unshaded,cull_disabled,fog_disabled;
uniform int area;
uniform vec3 joint;
uniform vec4 parcel_press = vec4(0.0);
uniform vec3 haze_colour;
uniform vec3 daylight=vec3(1.0);
uniform vec2 haze;
uniform vec4 cycle;
uniform vec2 away;
uniform float drift;
uniform float detail=1.0;
uniform sampler2D strata : filter_linear_mipmap, repeat_enable;
uniform sampler2D mantle : filter_linear_mipmap, repeat_enable;
uniform float reach;
uniform vec3 solar;
varying vec3 material_pos;
varying float crust;
varying float section;
void vertex(){
	int group=int(COLOR.a*16.+0.5);
	section=float(group);
	material_pos=VERTEX;
	crust=group==6?1.:0.;
	float f=cycle.x;
	float b=cycle.y;
	float t=cycle.w;
	vec3 c=COLOR.rgb;
	float h=max(0.,VERTEX.y);
	float a=sin(t*2.8+drift);
	float live=0.;
	if(group==3){
		// Ascending dew, pollen and windborne snow crystals
		float k=clamp(cycle.z,0.,1.);
		if(k<.01 || detail<.01){VERTEX=vec3(.0);}
		else {
			VERTEX.y+=k*.088*a;
			VERTEX.xz+=away*(.03+.067*a)*k;
			float lift=mod(t*.88+drift,1.);
			if(area==2){VERTEX.y-=lift*.85;}
			if(area==3){VERTEX.y+=lift*1.19;}
			if(area==5 || area==6 || area==9 || area==10){
				VERTEX.y+=k*(.21+lift);
				VERTEX.xz+=vec2(.11,-.06)*lift;
			}
			if(area==4 || area==8)VERTEX.xz+=away*lift*.38;
			live=.63;
		}
	}
	if(area==0 && group==1){
		c=mix(vec3(.46,.54,.49),c,.42+f*.58);
		VERTEX.y-=.097*(1.-f);
		live=.17*f;
	}
	if(area==1 && group==1){
		c=mix(c,vec3(.91,.31,.055),f*(.46+.14*a));
		VERTEX.y+=f*.012*a;
	}
	if(area==2 && group==2){
		vec3 v=VERTEX-joint;
		VERTEX=joint+vec3(v.x*mix(.23,1.,f),v.y+length(v.xz)*.78*(1.-f),v.z*mix(.23,1.,f));
		c*=.87+.17*f;
	}
	if(area==3){
		if(group==1 || group==2) {
			float show=group==1?mix(.32,1.,smoothstep(.02,.57,f)):smoothstep(.41,.88,f);
			c=mix(vec3(.84,.95,1.),c,show);
			if(group==2 && f<.36)VERTEX=vec3(.0);
		}
		if(group==4){
			if(b<.5)VERTEX=vec3(.0);
			else VERTEX.y+=cycle.z*.13;
		}
		if(group==6 && b>.5)c=mix(c,vec3(.28,.54,.68),.49);
	}
	if(area==4 && group==1){
		c=mix(c*.86,vec3(1.,.91,.64),f*(.47+a*.19));
		live=.22+f*.78;
	}
	if(area==5 && group==2){
		VERTEX.xz+=away*h*h*(.06+a*.027+f*.225);
		c=mix(c,vec3(1.,.95,.69),smoothstep(.25,.83,h)*f*.46);
	}
	if(area==6 && group==1){
		c=mix(c,vec3(.58,.86,.87),f*.33);
	}
	if(area==7 && group==1){
		c=mix(vec3(.75,.48,.29),c,.26+f*.74);
		live=.26*f;
	}
	if(area==8 && (group==2 || group==5)){
		float z=f*(.5+.5*a);
		VERTEX.y+=h*(.015*a+.16*f+z*.19);
		// Bend only the caps beneath the actual delivery. Their luminous
		// rim continues to pulse, leaving the seal and handle visible.
		if(parcel_press.w>.001){
			float dist=length(VERTEX.xz-parcel_press.xz);
			float press=parcel_press.w*(1.-smoothstep(.37,.68,dist));
			float ground=parcel_press.y;
			VERTEX.y=mix(VERTEX.y,min(VERTEX.y,ground+.014+max(0.,VERTEX.y-ground)*.036),press);
		}
		if(group==5){
			c=mix(c,vec3(1.,.906,.51),f*.74+z*.21);
			live=.29+.71*f;
		}else{
			c=mix(c,vec3(1.,.626,.203),f*.45+z*.2);
			live=.53*f;
		}
	}
	if(area==9){
		if(group==1){
			c=mix(mix(vec3(.27,.19,.22),vec3(.38,.69,.74),b),c,f*(.81+.15*a));
			live=.21+f*.72;
		}
		if(group==3){c=mix(c,vec3(.79,.93,1.),b);}
	}
	if(area==10){
		if(group==1)c=mix(c,vec3(.83,.95,1.),f*.41);
		if(group==4){
			if(f<.48)VERTEX=vec3(.0);
			else {
				VERTEX.x+=sin(7.37*h+floor(t*8.))*h*.023;
				VERTEX.z+=cos(9.81*h+t*3.)*h*.012;
			}
			live=.79;
		}
	}
	vec3 view=(MODELVIEW_MATRIX*vec4(VERTEX,1.)).xyz;
	float dist=length(view);
	vec3 lit=mix(daylight,vec3(1.06),live);
	COLOR.rgb=mix(c*lit,haze_colour,smoothstep(haze.x,haze.y,dist)*.91);
}
void fragment(){
	vec3 base=COLOR.rgb;
	vec2 uv=material_pos.xz+vec2(drift,-drift);
	vec3 unit=cross(dFdx(VERTEX),dFdy(VERTEX));
	vec3 n=mat3(INV_VIEW_MATRIX)*normalize(unit);
	vec3 eye=mat3(INV_VIEW_MATRIX)*normalize(-VERTEX);
	if(dot(n,eye)<.0)n=-n;
	float sky=smoothstep(-.49,.87,n.y);
	float key=clamp(dot(n,solar),0.,1.);
	float rim=1.-abs(dot(n,eye));
	float close=1.-smoothstep(3.7,13.,length(VERTEX));
	int part=int(section+.5);
	if(crust>.5){
		// Keep the stone and sand visible between deposits. Both noise maps
		// are already bound for this region, including on budget phones.
		vec4 top=texture(strata,uv*.64);
		vec4 dust=texture(mantle,uv*.49);
		float chip=top.r-.5;
		float grain=dust.r-.5;
		float dist=length(material_pos.xz)/reach;
		float v=dist+(chip+.69*grain)*1.29+(top.a-.4)*.21;
		float threshold=.57;
		if(area==0 || area==7)threshold=.54;
		if(area==1 || area==9)threshold=.716;
		if(area==3){
			threshold=.82;
			v=mix(dist,v,.48);
		}
		if(area==6)threshold=.66;
		if(v>threshold || (area==0 && dist<.38 && v<.29))discard;
		float bevel=smoothstep(threshold-.091,threshold,v);
		float grain_light=dot(top.gb+dust.gb-1.,vec2(-.133,.14));
		float scale=(area==3)?.61:1.;
		base*=clamp(1.+scale*(chip*.86+grain*.75+grain_light),.62,1.24);
		if(area==0 || area==3)base=mix(base,vec3(.96,.98,.91),bevel*.47);
		else if(area==6){
			base=mix(base,vec3(.59,.83,.78),bevel*.65);
			base+=vec3(.15,.17,.17)*smoothstep(.74,.89,dust.a)*cycle.x;
		}else base*=1.-bevel*.22;
		if(area==3){
			// Visible fine snow, with a colder band at the broken edge.
			float blue=smoothstep(.61,.87,dust.a+.14*chip);
			base=mix(base,vec3(.45,.719,.896),blue*.3*close);
			base+=vec3(.16,.177,.148)*smoothstep(.65,.84,top.r)*close;
		}
		base*=.878+.104*sky+.131*key;
	}else if(part!=3 && !(area==10 && part==4)){
		// Thin stems and cut crystal facets are tinted by sky and ground.
		// No secondary render pass or transparent layer in a playable hold.
		float glint=pow(max(.0,dot(reflect(-solar,n),eye)),28.);
		vec3 ground=vec3(.764,.775,.808);
		base*=mix(ground,vec3(1.041,1.021,.987),sky)+key*.154;
		base+=vec3(.042,.065,.083)*rim*rim;
		if(detail>.5 && close>.0){
			vec3 q=material_pos;
			vec2 paper=vec2(q.x+.56*q.z+.071*q.y,q.y+.631*q.z-.373*q.x)+vec2(drift,.54*drift);
			vec4 mineral=texture(strata,paper*1.21);
			vec4 dust=texture(mantle,(q.xz+vec2(.395,.176)*q.y)*.872);
			float glint_edge=glint*.84+rim*rim*.29;
			float variegate=(mineral.r-.5)*.28+(dust.r-.5)*.32;
			base*=1.+variegate*close;
			if(area==2 && part==2){
				// Each canopy is a pleated water funnel. Veins fork along
				// the same eighteen radial ribs as the actual moving leaf.
				vec2 offset=q.xz-joint.xz;
				float length_m=length(offset);
				float angle=atan(offset.y,offset.x+.00001)-drift;
				float rib=abs(fract(angle*(18./6.2831853)+.5)-.5);
				float phase=length_m*10.1-rib*1.83+mineral.g*.19;
				float riblet=abs(fract(phase)-.5);
				float branch=(1.-smoothstep(.008,.073+fwidth(phase),riblet))*(1.-smoothstep(.26,.49,rib));
				float line=1.-smoothstep(.009,.093,rib);
				float lobe=smoothstep(.22,.59,dust.r+.31*mineral.g);
				float spot=smoothstep(.578,.757,mineral.a+.21*(dust.r-.5));
				base*=.82+.16*lobe+.12*cos(6.2831853*rib);
				base=mix(base,vec3(.77,.927,.413),(.151*branch+.36*line)*close);
				base+=vec3(.066,.115,.076)*spot+vec3(.491,.76,.72)*glint_edge*cycle.z*.42;
			}else if(area==8 && part==2){
				// Tiny pale colonies stay fixed while the cap swells.
				float star=smoothstep(.607,.693,dust.r+.11*mineral.g);
				float pearl=smoothstep(.354,.67,mineral.a)*star;
				base=mix(base,vec3(1.,.927,.64),pearl*sky*close*.82);
				base*=.86+.12*sky+.15*cycle.x;
				base+=vec3(.321,.213,.129)*glint_edge;
			}else if(area==8 && part==5){
				base=mix(base,vec3(1.,.953,.658),.73*cycle.x);
			}else if(area==4 && part==1){
				base+=vec3(.26,.183,.075)*(.44+rim)*cycle.x;
				base*=.88+.18*smoothstep(.376,.664,mineral.r);
			}else if(area==5 && part==2){
				base+=vec3(.155,.121,.064)*rim*cycle.x;
			}else if(area==0 || area==1 || area==7 || area==10){
				float fire=smoothstep(.62,.77,mineral.r+.19*dust.g);
				base+=vec3(.82,.861,.741)*(.27*glint_edge+.13*fire)*close;
				if(area==1)base+=vec3(.297,.123,.041)*cycle.x*rim*.57;
			}else {
				base+=vec3(.34,.48,.529)*glint_edge*.47;
			}
		}
	}
	ALBEDO=base;
}
"""
var entries=[]

func install(w):
	var r=w.route
	if r.living==null:return
	var blade=Weave.new()
	var src=preload("res://shader_depot.gd").take(CODE)
	var field=w._group("LivingShelves")
	for s in r.living.sites:
		var art=blade.weave(r,s)
		var mat=ShaderMaterial.new()
		mat.shader=src
		var n=art.mesh.emit(field,mat,"Habitat")
		n.position=s.p
		n.extra_cull_margin=1.45
		if r.zone==2:n.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_DOUBLE_SIDED
		n.visible=false
		mat.set_shader_parameter("area",r.zone)
		mat.set_shader_parameter("solar",w.sun_position)
		var info=preload("res://natural_rock.gd").FORMATIONS[w.zone]
		w.natural.grains.bind(mat,"strata",info[0])
		w.natural.grains.bind(mat,"mantle",info[1])
		mat.set_shader_parameter("reach",s.radius)
		mat.set_shader_parameter("joint",art.pivot)
		mat.set_shader_parameter("away",Vector2(cos(s.heading),sin(s.heading)))
		mat.set_shader_parameter("drift",s.heading)
		# The salt vent stays fixed. Its shelter changes only when the
		# weather switches how sunlight is tested. Never cache the player.
		entries.append([s,n,mat,-2,false,-1.,-1.,Vector3.ZERO])

func tick(w,p:Vector3,t:float,low:bool):
	if entries.is_empty():return
	var r=w.route
	var x=r.living
	if x==null:return
	var cutoff=49. if low else 83.
	var sun=w.pm.get_shader_parameter("daylight")
	if sun==null:sun=Vector3.ONE
	var mist=w.pm.get_shader_parameter("mist")
	var span=w.haze_span(low)
	for b in entries:
		var s=b[0]
		var n=b[1]
		var ds=p.distance_squared_to(s.p)
		if ds>cutoff*cutoff:
			if n.visible:n.visible=false
			continue
		var mat=b[2]
		if not n.visible:n.visible=true
		var f=.0
		var a=.0
		var c=.0
		match r.zone:
			0:
				if x.dry(r,s,t) and s.until<=t:
					f=1.
					c=.72
			1:
				f=s.change if x.standing==s.id else (1. if r.weather in [6,8] else .2)
				c=f*.53
			2:
				f=smoothstep(0.,1.,s.change)
				c=f if r.weather==2 else .0
			3:
				f=s.stress
				a=1. if s.until>t else 0.
				c=clampf(1.-(t-s.wake)*1.64,0.,1.)
			4,8:
				f=smoothstep(.0,.47,s.pulse-t)
				c=f
				if r.zone==8 and (s.id==x.posted or b[6]>=0.):
					if s.id==x.posted:
						b[7]=x.post_base-s.p
						b[6]=t
					var at:Vector3=b[7]
					var weight=1.-smoothstep(.0,.31,maxf(t-b[6],.0))
					mat.set_shader_parameter("parcel_press",Vector4(at.x,at.y,at.z,weight))
					if weight<=0.:b[6]=-1.
			5,6:
				f=maxf(smoothstep(.0,.53,s.pulse-t),x.rise(r,s,t))
				c=smoothstep(.31,.84,f)
			7:
				if b[3]!=r.weather:
					b[3]=r.weather
					b[4]=r.weather not in [6,8] or r.shelter_at(s.p)>=0
				f=1. if b[4] else s.change
				c=f*.48
			9:
				f=x.rise(r,s,t)
				a=1. if s.pulse>t else .0
				c=maxf(a,f)
			10:
				f=maxf(smoothstep(.0,.46,s.pulse-t),x.rise(r,s,t))
				c=f
		mat.set_shader_parameter("cycle",Vector4(f,a,c,t))
		mat.set_shader_parameter("haze_colour",mist)
		mat.set_shader_parameter("daylight",sun)
		mat.set_shader_parameter("haze",span)
		var detail=1. if ds<(.163 if low else .31)*cutoff*cutoff else .0
		if detail!=b[5]:
			b[5]=detail
			mat.set_shader_parameter("detail",detail)
