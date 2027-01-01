extends RefCounted
## The visible surface always sits exactly on the hazard plane. Shape comes
## from optically moving material, not extra waves above/below a safe ledge.
## Earth fields are packed linear data already used by the terrain and sky.
const COMMON="""
shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled;
uniform sampler2D field : repeat_enable, filter_linear_mipmap;
uniform sampler2D nimbus : repeat_enable, filter_linear_mipmap;
uniform highp float tide;
uniform highp float clock;
uniform highp float origin;
uniform float swell;
uniform float phase;
uniform int grade;
uniform vec2 offset;
uniform vec3 daylight=vec3(1.);
varying highp vec2 p;
varying highp vec3 to_eye;
varying float bank;
void vertex(){
	p=vec2(VERTEX.x,VERTEX.z+origin);
	bank=tide-VERTEX.y;
	VERTEX.y=tide;
	to_eye=CAMERA_POSITION_WORLD-VERTEX;
}
void fragment(){
	highp float dist=length(to_eye);
	vec3 eye=to_eye/max(dist,.0001);
	float loop=clock*(1./1024.);
	vec2 turn=vec2(p.x*.83147+p.y*.55557,p.y*.83147-p.x*.55557);
"""
const FINISH="""
	ALBEDO=mix(col*daylight,haze,smoothstep(64.,266.,dist)*.78);
}
"""
const SAP="""
	// Amber pollen rafts break up as water turns under the roots.
	vec4 a=texture(field,p*vec2(.049,.067)+offset+loop*vec2(4.,-9.));
	vec4 canopy=texture(nimbus,turn*.032+offset+(a.gb-.5)*.32+loop*vec2(-1.,2.));
	vec2 slope=(a.gb-.5)*vec2(1.65,1.12);
	float swell_r=a.r;
	float mist=canopy.r;
	float slick=a.a;
	float dew=0.;
	if(grade>=1){
		vec4 b=texture(field,turn.yx*vec2(.12,.146)+loop*vec2(-14.,7.)+(canopy.ga-.5)*.12);
		slope+=(b.bg-.5)*vec2(.8,1.21);
		swell_r+=.39*(b.r-.5);
		slick=mix(slick,b.a,.36);
		dew=b.a*b.a;
	}
	if(grade>=2){
		vec4 c=texture(field,p*vec2(.31,.41)+loop*vec2(12.,19.)+(a.gr-.5)*.19);
		slope+=(c.gb-.5)*vec2(1.14,.49);
		mist+=(c.r-.5)*.36;
		dew*=c.a;
	}
	if(grade>=3){
		vec4 d=texture(nimbus,turn*vec2(.8,1.03)+(a.gb-.5)*.61-loop*vec2(26.,-19.));
		dew*=smoothstep(.42,.69,d.g);
		mist+=.24*(d.r-.5);
	}
	vec3 normal=normalize(vec3(slope.x,1.,slope.y));
	float angle=1.-clamp(dot(eye,normal),0.,1.);
	float gloss=.095+.8*angle*angle*angle;
	float edge=1.-smoothstep(.03,.91,max(0.,bank+.37*(swell_r-.46)));
	float amber=smoothstep(.48,.83,slick*.65+canopy.b*.47-.11*swell);
	float moon=smoothstep(.38,.68,mist+.7*slope.y-.24*slope.x);
	float foam=smoothstep(.44,.93,slick)*edge;
	vec3 base=mix(vec3(.047,.168,.173),vec3(.239,.497,.441),clamp(.27+(swell_r-.45)*.81+.37*canopy.g+.17*edge,0.,1.));
	base=mix(base,vec3(.588,.603,.267),.36*amber);
	vec3 sky=mix(vec3(.123,.286,.259),vec3(.84,.864,.656),moon);
	vec3 col=mix(base,sky,gloss);
	vec3 shine=normalize(eye+vec3(-.29,.7,-.63));
	float light=clamp(dot(normal,shine),0.,1.);
	light=light*light;light*=light;light*=light;light*=light;
	col+=vec3(.43,.4,.205)*(light*light*light*moon+.63*foam);
	col=mix(col,vec3(.976,.813,.316),smoothstep(.11,.83,dew)*(.18+.67*amber));
	vec3 haze=vec3(.609,.731,.66);
"""
const CINDER="""
	// A cool graphite skin rides the current. Its joints open and brighten
	// before the rising front, then small crusts raft over them as it ebbs.
	float surge=smoothstep(.22,.31,phase)*(1.-smoothstep(.5,.67,phase));
	float hot=surge*.58+swell*.42;
	vec4 eddy=texture(nimbus,turn*vec2(.021,.018)+offset+loop*vec2(2.,-1.));
	vec2 drift=(eddy.rg-.5)*.084;
	vec4 crust=texture(field,p*vec2(.049,.058)+offset.yx+drift+loop*vec2(-6.,3.));
	float minor=0.;
	float soot=crust.r;
	float wash=eddy.r;
	float coal=crust.a;
	if(grade>=1){
		vec4 surge_field=texture(field,turn.yx*vec2(.103,.115)+drift+loop*vec2(8.,7.));
		minor=surge_field.a*(.23+.33*crust.r+.22*hot);
		soot+=(surge_field.r-.5)*.57;
		coal=max(coal,minor*.71);
	}
	if(grade>=2){
		vec4 slag=texture(field,turn*vec2(.34,.37)+loop*vec2(-37.,18.)+(crust.gb-.5)*.12);
		soot+=(slag.r-.5)*.37;
		minor+=.21*slag.a*(crust.a+.2);
		wash+=.31*(slag.r-.5);
	}
	if(grade>=3){
		vec4 fine=texture(field,p.yx*vec2(.89,.84)+loop*vec2(42.,-79.)+(eddy.rg-.5)*.34);
		soot+=(fine.r-.5)*.22;
		wash+=.13*(fine.b-.5);
		minor+=.18*fine.a*coal;
	}
	float edge=1.-smoothstep(.12,.88,max(0.,bank+.31*(crust.r-.44)));
	float current=smoothstep(.22,.75,wash+.17*(eddy.g-.5));
	float depth=coal*.78+minor*.19+current*.28+hot*.158+.12*edge+.28*(.46-soot);
	float vein=smoothstep(.256,.704,depth);
	vec3 ash=mix(vec3(.087,.062,.078),vec3(.303,.134,.101),smoothstep(.13,.75,soot));
	ash+=vec3(.16,.126,.122)*(crust.b-crust.g);
	vec3 col=mix(ash,vec3(.766,.174,.041),smoothstep(.12,.5,depth)*.91);
	col=mix(col,vec3(1.,.393,.069),vein);
	col=mix(col,vec3(1.,.754,.268),smoothstep(.54,.995,depth));
	col=mix(col,vec3(1.,.921,.616),smoothstep(.87,1.21,depth)*.84);
	vec3 haze=vec3(.812,.466,.376);
"""
const CLOUD="""
	// Parallax in two storm strata under the contact surface. Never move
	// the near cloud mass with the camera or it would obscure the rim.
	vec2 depth=-eye.xz/max(.37,abs(eye.y));
	vec2 stream=turn*vec2(.029,.039)+offset+loop*vec2(17.,-8.);
	vec2 lower=p*vec2(.017,.021)+depth*vec2(.106,.135)+loop*vec2(6.,3.);
	vec4 pit=texture(nimbus,lower);
	vec4 puff=texture(nimbus,stream+(pit.gb-.5)*.053);
	float mass=.65*puff.r+.35*puff.g;
	float crest=puff.b;
	float shadow=pit.r;
	float breakage=pit.b;
	if(grade>=1){
		vec4 sheared=texture(nimbus,p*vec2(.074,.12)+loop*vec2(49.,9.)+(puff.gb-.5)*.21);
		mass+=.41*(sheared.r-.46);
		crest+=.31*(sheared.g-.49);
		breakage+=.21*(sheared.a-.48);
	}
	if(grade>=2){
		vec4 flank=texture(nimbus,stream+(pit.gb-.5)*.053+vec2(.019,-.011));
		float roll=puff.r-flank.r;
		crest+=.92*roll;
		shadow-=.28*roll;
	}
	if(grade>=3){
		vec4 skein=texture(nimbus,turn.yx*vec2(.21,.17)+loop*vec2(-43.,98.)+puff.gb*.18);
		mass+=.14*(skein.g-.46);
		crest+=.17*(skein.b-.5);
	}
	float hollow=smoothstep(.205,.776,mass);
	float lit=smoothstep(.24,.76,crest+.14*swell);
	vec3 deep=mix(vec3(.118,.154,.266),vec3(.503,.607,.749),smoothstep(.16,.78,shadow));
	// Compact pale pulses beneath the gaps. No full-frame flash.
	float pulse=sin(6.283185*(phase*2.+offset.x*.31+pit.g*.047));
	float shimmer=smoothstep(.814,.997,pulse)*smoothstep(.53,.88,breakage)*smoothstep(.47,.74,pit.a);
	deep+=vec3(.383,.478,.44)*shimmer;
	if(grade>=2){
		// Distant sheet lightning catches only a handful of the lower
		// tendrils. Both the fork and its light live underneath the fog.
		float trace=lower.x*1.73+pit.g*.27+pit.b*.069+offset.x;
		float edge=abs(fract(trace)-.5);
		float fork=abs(fract(trace+lower.y*.61+pit.r*.13)-.5);
		float arc=1.-smoothstep(.003,.038,min(edge,fork+.014));
		float stain=smoothstep(.544,.814,breakage)*smoothstep(.19,.51,pit.a);
		deep+=vec3(.501,.643,.75)*arc*stain*smoothstep(.836,.992,pulse);
	}
	vec3 over=mix(vec3(.384,.511,.671),vec3(.86,.902,.949),lit);
	vec3 col=mix(deep,over,hollow);
	col=mix(col,vec3(.58,.701,.834),.109);
	col=mix(col,vec3(.857,.893,.935),.45*smoothstep(.61,.87,mass));
	col=mix(col,vec3(.715,.791,.883),.37*smoothstep(.39,.92,1.-abs(eye.y)));
	vec3 haze=vec3(.637,.715,.817);
"""
static func source(zone:int)->String:
	return COMMON+[SAP,CINDER,CLOUD][zone-8]+FINISH
