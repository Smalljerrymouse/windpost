extends RefCounted
## Neighbouring pillars carry a different set of plumes. Broad, shallow
## condensate ribbons between the spires give the lower deck parallax.
## None of the clouds can reach the landing tier or stand in for a platform.
const Batch=preload("res://basin_batch.gd")
const UP=Vector3.UP
const FLAT=Vector3(1.,0.,1.)
const HEADER="""
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, fog_disabled;
uniform sampler2D nimbus : repeat_enable,filter_linear_mipmap;
uniform highp float clock;
uniform highp float tide;
uniform float datum;
uniform float phase;
uniform int grade;
varying vec4 key;
varying highp vec2 here;
void vertex(){
	float seed=COLOR.a;
	float spin=clock*(1./1024.);
	float roll=6.283185*(fract(spin*37.)+seed);
	float d=distance(VERTEX,CAMERA_POSITION_WORLD);
	vec3 east=INV_VIEW_MATRIX[0].xyz;
	vec3 zenith=INV_VIEW_MATRIX[1].xyz;
"""
const STEAM="""
	float height=UV.y*.5+.5;
	float reach=grade==0?19.:(grade==1?34.:(grade==2?45.:62.));
	float fade=(1.-smoothstep(.55*reach,reach,d))*smoothstep(.95,3.,d);
	float rise=smoothstep(.22,.335,phase)*(1.-smoothstep(.62,.74,phase));
	float fall=smoothstep(.715,.84,phase)*(1.-smoothstep(.93,1.,phase));
	float breath=.29+.69*rise+.59*fall;
	float open=height*(.82+.22*sin(roll));
	vec2 outward=normalize(COLOR.rg-.5);
	vec2 foot=VERTEX.xz;
	VERTEX.y=tide+.008;
	float spread=UV.x*UV2.x*step(.001,fade)*(.43+.82*height);
	VERTEX+=east*spread;
	VERTEX+=mix(vec3(0.,1.,0.),zenith,.24)*UV2.y*open*(.68+.49*breath);
	VERTEX.xz+=vec2(.71+.43*cos(roll),.27*sin(roll+height))*open;
	here=vec2(dot(VERTEX.xz-foot,outward),0.);
	key=vec4(seed,breath,fade,height);
}
void fragment(){
	float spin=clock*(1./1024.);
	vec2 q=vec2(UV.x*.22+key.x,key.w*.43-key.x);
	vec4 curl=texture(nimbus,q*vec2(.72,1.13)-spin*vec2(33.,147.));
	vec4 veil=texture(nimbus,q.yx*vec2(1.73,1.52)+curl.gb*.19-spin*vec2(233.,41.));
	float width=1.-smoothstep(.08,.99,abs(UV.x+.34*(curl.a-.53)));
	float crown=1.-smoothstep(.43,.99,key.w+.23*(veil.a-.5));
	float drape=width*crown*smoothstep(0.,.09,key.w);
	float cloud=smoothstep(.21,.73,.52*curl.r+.46*veil.r+.18*curl.a);
	ALBEDO=mix(vec3(.993,.657,.34),vec3(.681,.624,.633),smoothstep(.07,.5,key.w+.13*veil.b));
	ALPHA=drape*cloud*key.z*key.y*.76*smoothstep(-.66,.02,here.x);
}
"""
const MIST="""
	float reach=grade==0?39.:(grade==1?52.:(grade==2?76.:98.));
	float fade=(1.-smoothstep(.52*reach,reach,d))*smoothstep(2.,7.5,d);
	float shift=fract(spin*51.+seed);
	float broad=COLOR.b;
	float cycle=6.283185*shift;
	float inflate=.84+.18*sin(roll);
	float width=UV2.x*step(.001,fade)*inflate;
	VERTEX.y=tide+UV2.y*(.49+.107*cos(roll));
	VERTEX+=east*UV.x*width+zenith*UV.y*UV2.y*.82;
	VERTEX.xz+=vec2(cos(cycle),sin(cycle)*.64)*mix(.45,.31*UV2.x,broad);
	VERTEX.y+=UV.x*UV2.y*.24*sin(roll);
	here=VERTEX.xz;
	key=vec4(seed,broad,fade,VERTEX.y-tide);
}
void fragment(){
	float spin=clock*(1./1024.);
	vec4 curl=texture(nimbus,here*vec2(.034,.023)+vec2(.11,.016)*UV+key.x+spin*vec2(17.,-8.));
	vec4 tuft=texture(nimbus,here*vec2(.091,.11)+UV*.21+curl.bg*.21+spin*vec2(49.,9.));
	float edge=length(UV*vec2(.99,.95))+.31*(tuft.r-.48)+.14*(curl.b-.52);
	float cloud=smoothstep(.15,.78,.57*curl.r+.43*tuft.r+.12*tuft.a);
	float flank=smoothstep(.11,.84,.51*curl.r+.49*tuft.g+UV.y*.25);
	vec3 tint=mix(vec3(.291,.39,.544),vec3(.864,.91,.953),flank);
	float lower=smoothstep(.01,.38,key.w);
	float fade=(1.-smoothstep(.46,.994,edge))*lower;
	ALBEDO=tint;
	ALPHA=fade*key.z*(.29+.55*cloud)*mix(.99,.85,key.y);
}
"""
var plume=Batch.new()
var rng=RandomNumberGenerator.new()

func build(owner,r,w,group):
	var hot=w.basin_kind==9
	for item in w.islands:
		var t=r.tors.list[item.tor]
		if t.bottom[0].y>w.water+(2.43 if hot else 1.82):continue
		rng.seed=item.seed*31007+19037
		if hot:_boil(t,w,item)
		else:_mist(t,w,item)
	if not hot:
		rng.seed=r.terrain_seed*30401+w.k*41341
		for i in ceili((w.exit-w.approach)*.54):
			var p=Vector3(rng.randf_range(-97.,97.),w.water,-rng.randf_range(w.approach,w.exit))
			_bill(p,Vector2(rng.randf_range(6.3,14.),rng.randf_range(1.4,3.29)),Color(.5,.5,1.))
	plume.install(owner,w,group,"ThermalSteam" if hot else "NimbusDrift",HEADER+(STEAM if hot else MIST),1,64. if hot else 102.,6. if hot else 20.)

func _boil(t,w,item):
	if t.top[0].y<w.water+2.93:return
	var k0=rng.randi_range(0,t.edge.size()-1)
	var amount=rng.randi_range(3,5) if item.tag=="bulk" else (1 if item.seed%3!=0 else 0)
	for i in amount:
		var k=(k0+i*t.edge.size()/amount)%t.edge.size()
		if t.top[t.edge[k]].y<w.water+2.66:continue
		var out=((t.top[t.edge[k]]-t.center)*FLAT).normalized()
		var pivot=t.top[t.edge[k]]+out*rng.randf_range(.81,1.24)
		pivot.y=w.water
		var h=rng.randf_range(1.95,3.79)
		_bill(pivot,Vector2(h*rng.randf_range(.29,.5),h),Color(.5+out.x*.5,.5+out.z*.5,.0))
		if i==0 and item.tag=="bulk":
			_bill(pivot+UP.cross(out)*.37,Vector2(.56,h*.74),Color(.5+out.x*.5,.5+out.z*.5,.0))

func _mist(t,w,item):
	var k0=rng.randi_range(0,t.edge.size()-1)
	var amount=3 if item.tag=="bulk" else 2
	for i in amount:
		var k=(k0+i*t.edge.size()/amount)%t.edge.size()
		var out=((t.top[t.edge[k]]-t.center)*FLAT).normalized()
		var foot=Batch.spoke(t,k,w.water)
		var p=foot+out*rng.randf_range(.29,1.69)
		var h=rng.randf_range(.93,2.64)
		_bill(p,Vector2(h*rng.randf_range(1.75,3.46),h),Color(.5,.5,.0))

func _bill(p:Vector3,extent:Vector2,tint:Color):
	tint.a=rng.randf()
	for corner in [Vector2(-1,-1),Vector2(1,-1),Vector2(1,1),Vector2(-1,1)]:
		plume.point(p,corner,extent,tint)
	plume.quad()
