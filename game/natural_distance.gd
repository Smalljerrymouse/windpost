extends RefCounted
## A skyline built from warped watershed profiles, not a section extruded
## down to the horizon. These ridges remain outside every playable slope.
const UP=Vector3.UP
const RELIEF=preload("res://natural_rock.gd")
const Options=preload("res://field_quality.gd")
const CODE="""
shader_type spatial;
render_mode unshaded,cull_disabled,fog_disabled;
uniform sampler2D minerals:filter_linear_mipmap,repeat_enable;
uniform sampler2D clouds:filter_linear_mipmap,repeat_enable;
uniform vec3 daylight=vec3(1.);
uniform vec3 haze;
uniform vec3 glow;
uniform vec3 sun;
uniform vec3 snow;
uniform float frost;
uniform float dust;
uniform float humidity;
uniform float grade;
uniform highp float t;
varying vec3 p;
varying vec3 lookout;
void vertex(){
	p=VERTEX;
	lookout=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz-CAMERA_POSITION_WORLD;
}
void fragment(){
	if(COLOR.a>.987){
		ALBEDO=COLOR.rgb;
	}else{
		vec3 base=COLOR.rgb;
		vec3 dir=normalize(lookout);
		vec3 face=normalize(cross(dFdx(p),dFdy(p))+vec3(.000001));
		if(dot(face,dir)>.0)face=-face;
		float sky_edge=dot(sun,dir);
		float side=clamp(dot(face,sun)*.57+.43,0.,1.);
		float rim=clamp(COLOR.a/.93,.0,1.);
		float d=length(p.xz);
		float remote=smoothstep(289.,663.,d);
		vec2 uv=p.xz*vec2(.0089,.0097)+vec2(.0047,-.0023)*p.y;
		vec4 slope=texture(minerals,uv);
		float stripe=slope.r-.5;
		float cell=slope.a-.51;
		vec3 high=mix(snow,haze,.28);
		float up=face.y;
		float light=.74+.38*side;
		float leak=0.;
		float drift=.0;
		if(grade>.5){
			vec4 flake=texture(minerals,uv*3.6);
			stripe+=.31*(flake.a-.5)+.17*(flake.r-.5);
			cell+=.39*(flake.r-.5);
			vec3 flow=texture(clouds,p.xz*.00196+vec2(-.00063,.00081)*t).rgb;
			drift=(flow.r-.47);
			leak=.074*(flow.g-.48);
		}
		float folds=sin(p.y*.246+1.94*cell+.021*p.z);
		float band=dust*smoothstep(.44,.87,folds);
		light=light+.134*stripe+.076*band+leak;
		float ledge=rim+.131*up+.168*cell+.08*stripe;
		base=mix(base,high,.86*frost*smoothstep(.782,.96,ledge));
		base*=light;
		base=mix(base,glow,.071*smoothstep(.09,.87,side)*(.64+.29*rim));
		float dip=(1.-smoothstep(.1,.72,rim+drift*.43));
		float vapour=.057+.34*remote+.041*humidity+dip*(.42-.13*remote);
		vapour+=.18*smoothstep(.67,1.,sky_edge);
		vec3 air=mix(haze,glow,.17*smoothstep(.46,.97,sky_edge));
		ALBEDO=mix(base*daylight,air,min(.82,vapour));
	}
}
"""
var material:ShaderMaterial
var quality=-1
var stamp=-1000.
var last
var style:float
var dust=false
var cold=false
var mist_amount=0.

func install(w):
	var shader=preload("res://shader_depot.gd").take(CODE)
	material=ShaderMaterial.new()
	material.shader=shader
	dust=w.zone in [1,7]
	cold=w.zone==3
	mist_amount=[.51,.06,1.,.33,.67,.65,.66,.12,1.,.67,.76][w.zone]
	var info=RELIEF.FORMATIONS[w.zone]
	w.natural.grains.bind(material,"minerals",info[0])
	w.natural.grains.bind(material,"clouds","nimbus")
	material.set_shader_parameter("frost",1. if cold else (.53 if w.zone==5 else .0))
	material.set_shader_parameter("dust",1. if dust else .0)
	material.set_shader_parameter("snow",w._rgb(w.pal[4]))
	material.set_shader_parameter("haze",w._rgb(w.pal[2]))
	material.set_shader_parameter("sun",w.sun_position)
	material.set_shader_parameter("glow",w._rgb(w.pal[13]))
	material.set_shader_parameter("humidity",mist_amount)
	style=posmod(w.route.terrain_seed,113)*.127
	last=w.backdrop_mat

func tick(t:float,low:bool):
	var q=Options.level_from_low(low)
	if q!=quality:
		quality=q
		material.set_shader_parameter("grade",float(quality))
	if absf(t-stamp)<.172:return
	stamp=t
	var day=last.get_shader_parameter("daylight")
	var haze=last.get_shader_parameter("mist")
	if day!=null:material.set_shader_parameter("daylight",day)
	if haze!=null:material.set_shader_parameter("haze",haze)
	material.set_shader_parameter("t",fposmod(t,100000./9.))

func chain(h,m,layer:int):
	# Longitude is periodic. Each radial layer samples distinct watersheds
	# on a circle. A saddle carries farther down one talus fan than the next.
	var n=[242,210,187][layer]
	var radius=[689.,536.,416.][layer]
	var oct=[.88,1.29,1.84][layer]
	var shift=Vector2(h.source.randf_range(-5901,5702),h.source.randf_range(-5309,6901))
	var wind=style+layer*.77
	var top=h.palette[3].lerp(h.palette[5],.16 if dust else .048)
	var base=h.palette[6].lerp(top,.48)
	var sky=h.palette[2]
	if h.coastal:
		top=Color("497c87").lerp(sky,.19)
		base=Color("436277")
	var previous=[]
	var first=[]
	for i in n+1:
		var a=TAU*i/n
		var x=Vector2.from_angle(a)
		var dir=Vector3(x.x,0.,x.y)
		var along=dir.cross(UP)
		var loc=x*radius*oct+shift
		var u=h.noise.get_noise_2dv(loc)
		var v=h.noise.get_noise_2dv(loc*2.51)
		var grain=h.noise.get_noise_2dv(loc*5.73)
		var draw=.47+.19*cos(a*3.+wind)*sin(a*.5)+.13*sin(a*5.+wind)+.47*u+.14*v
		var broken=1.-absf(.81*v-.46*grain)
		var summit=[.078,.022,-.039][layer]+.315*draw+.037*grain+.034*broken
		if cold:summit+=.12*(1.-absf(v))-.071+.113*maxf(.0,grain)
		if dust:
			var shelf=smoothstep(.18,.55,draw*.71+.35*v)
			var level=.038+.215*shelf+.018*u+.007*grain+.042*layer
			summit=lerpf(summit,level,.69 if h.zone==7 else .39)
		summit*=1.-.55*smoothstep(.71,.96,-dir.z)
		if h.zone in [8,9]:summit*=.77
		if h.zone==10:summit*=.42
		if h.coastal:
			var sea=smoothstep(-.64,.16,dir.z)
			summit=lerpf(summit*(.84 if h.zone==0 else .69),-.095,sea)
		var alt=radius*summit
		var ridge=radius*(1.+.065*u+.029*v)
		var fan=.255+.055*v+.025*grain
		var bend=.035*sin(3.*a+wind)+.045*u+.034*v
		var row=[]
		var j=0
		for t in [1.,.673,.452,.284,.16,.089,.038,.013,.0]:
			var at=loc+Vector2(211.*t,121.*t*t)
			var l=h.noise.get_noise_2dv(at*2.27+shift)
			var r=h.noise.get_noise_2dv(at*5.23)
			var meander=.51*l+.34*r+.15*grain
			var crown=1.-smoothstep(.0,.29,t)
			var drift=sin(PI*pow(t,.78))
			var facet=meander*(.05*drift+.008*(1.-crown))
			var distance=ridge-radius*(fan*t+facet+.023*drift*u)
			var heel=t*(.67+.33*t)
			var y=lerpf(alt,-radius*.492,heel)
			y+=radius*(facet*.66+(l-.12*r)*.021*drift)
			if dust and j>=5:y-=radius*.036*clampf(1.-crown+.151,0.,1.)*smoothstep(.11,.31,summit)
			var nudge=radius*(bend*(1.-crown)*.41+.009*meander*drift)
			var p=dir*distance+along*nudge+UP*y
			var high=1.-pow(t,.61)
			var c=base.lerp(top,.2+.57*high+.16*meander).lerp(sky,.09+.21*(1.-high)+.053*layer)
			if cold:c=c.lerp(h.palette[4],.085+.16*broken*high)
			c.a=.065+.86*high
			row.append([p,c])
			j+=1
		if i==0:first=row
		if i==n:row=first
		if not previous.is_empty():
			for k in row.size()-1:
				var b=previous[k]
				var c=row[k]
				var d=row[k+1]
				var e=previous[k+1]
				if b[0].distance_squared_to(d[0])<c[0].distance_squared_to(e[0]):
					m.wash(b[0],c[0],d[0],b[1],c[1],d[1])
					m.wash(b[0],d[0],e[0],b[1],d[1],e[1])
				else:
					m.wash(c[0],d[0],e[0],c[1],d[1],e[1])
					m.wash(c[0],e[0],b[0],c[1],e[1],b[1])
		previous=row
