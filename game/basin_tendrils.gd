extends RefCounted
## Short, tapered feeder roots bridge the buttress and the water. Their
## crowns start inside a real trunk rib. Their ends hide below the lowest
## tide. The little moving collars on top follow the submerged taper.
const Batch=preload("res://basin_batch.gd")
const UP=Vector3.UP
const FLAT=Vector3(1.,0.,1.)
const BARK="""
shader_type spatial;
render_mode unshaded,cull_disabled;
uniform sampler2D nimbus : repeat_enable,filter_linear_mipmap;
uniform highp float tide;
varying float raised;
void vertex(){
	raised=VERTEX.y-tide;
}
void fragment(){
	vec4 vein=texture(nimbus,UV*vec2(1.8,.29)+vec2(UV2.x,.13));
	float moss=smoothstep(.47,.89,vein.r+.13*UV2.y);
	float moist=1.-smoothstep(.016,.47,raised);
	float rib=.86+.14*cos(6.283185*(4.*UV.x+.3*vein.g+.1*UV.y));
	vec3 tone=mix(COLOR.rgb*vec3(1.13,.91,.77),vec3(.184,.294,.135),moss*.71);
	vec3 bark=mix(tone*(.71+.51*vein.g)*rib,vec3(.058,.137,.114),.74*moist);
	ALBEDO=UV2.x<0.?COLOR.rgb:bark;
}
"""
const FLOTSAM="""
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, fog_disabled;
uniform sampler2D field : repeat_enable,filter_linear_mipmap;
uniform highp float clock;
uniform highp float tide;
uniform float datum;
uniform int grade;
varying vec4 key;
varying highp vec2 world;
void vertex(){
	float kind=UV2.x;
	float seed=COLOR.a;
	float ticks=clock*(1./1024.);
	float wave=6.283185*(fract(ticks*51.)+seed);
	float reach=grade==0?12.:(grade==1?22.:(grade==2?35.:49.));
	float dist=length(CAMERA_POSITION_WORLD.xz-VERTEX.xz);
	float fade=1.-smoothstep(reach*.56,reach,dist);
	float scale=UV2.y*step(.002,fade);
	float cycle=fract(ticks*241.+seed);
	if(kind<.5){
		// The intersection with the narrow slanted end of a real prop root.
		vec2 chain=(COLOR.rg-.5)*3.6;
		VERTEX.xz+=chain*(tide-datum)+UV*scale;
		VERTEX.y=tide+.012;
	}else if(kind<1.5){
		float a=6.283185*seed+.27*sin(wave);
		mat2 rot=mat2(vec2(cos(a),sin(a)),vec2(-sin(a),cos(a)));
		VERTEX.xz+=rot*(UV*vec2(.47,1.)*scale)+vec2(sin(wave)*.23,cos(wave)*.25);
		VERTEX.y=tide+.016;
	}else{
		float drift=fract(ticks*179.+seed);
		VERTEX.xz+=vec2(sin(wave+drift)*.19,.39*drift);
		VERTEX.y=tide+.056+drift*(.47+1.1*seed);
		VERTEX+=(INV_VIEW_MATRIX[0].xyz*UV.x+INV_VIEW_MATRIX[1].xyz*UV.y)*scale;
		fade*=smoothstep(.0,.14,drift)*(1.-smoothstep(.61,1.,drift));
	}
	world=VERTEX.xz;
	key=vec4(kind,cycle,fade,seed);
}
void fragment(){
	float d=length(UV);
	float opacity;
	vec3 col;
	if(key.x<.5){
		vec4 sap=texture(field,world*.22+clock*vec2(4.,-9.)*(1./1024.));
		float r=d+.094*(sap.r-.5);
		float wave=sin(6.283185*(r*3.41-key.y*2.+.083*sap.a));
		float fade=smoothstep(.07,.24,r)*(1.-smoothstep(.56,.99,d));
		float inner=1.-smoothstep(.05,.23,r);
		float white=smoothstep(.36,.92,wave);
		col=mix(vec3(.031,.114,.119),vec3(.793,.878,.654),white);
		float broken=smoothstep(.25,.63,sap.r+.13*sap.a);
		opacity=fade*(.043+.21*white)*(.27+.73*broken)+inner*.37;
	}else if(key.x<1.5){
		float x=abs(UV.x+.14*UV.y*UV.y);
		float blade=.85*(1.-abs(UV.y)*abs(UV.y))*(.94-.16*UV.y);
		float edge=1.-smoothstep(blade-.067,blade+.01,x);
		float vein=(1.-smoothstep(.013,.084,x))*.69;
		float ribs=1.-smoothstep(.026,.075,abs(fract(4.*UV.y+x*1.6)-.5));
		col=mix(COLOR.rgb*(1.-.27*x),vec3(.947,.863,.471),.63*vein+.32*ribs);
		opacity=edge*.94;
	}else{
		float center=1.-smoothstep(.13,.66,d);
		col=mix(vec3(.627,.767,.201),vec3(1.,.886,.527),center);
		opacity=.14*(1.-smoothstep(.6,.99,d))+.84*center;
	}
	ALBEDO=col;
	ALPHA=opacity*key.z;
}
"""
var roots=Batch.new()
var drift=Batch.new()
var rng=RandomNumberGenerator.new()
var datum:float

func build(owner,r,w,group):
	datum=w.water
	for island in w.islands:
		var t=r.tors.list[island.tor]
		rng.seed=island.seed*32321+74107
		if island.tag=="trunk":
			_tree(t)
		elif island.tag=="cap" and island.seed%3!=1:
			var k=rng.randi_range(0,t.edge.size()-1)
			var radial=((t.bottom[t.edge[k]]-t.center)*FLAT).normalized()
			var p=Batch.spoke(t,k,datum+0.02)
			_eddy(p+radial*rng.randf_range(.55,1.82),radial,2+rng.randi_range(0,4))
	roots.install(owner,w,group,"WetRoots",BARK,1,57.,1.)
	drift.install(owner,w,group,"FernWake",FLOTSAM,1,51.,3.2)

func _tree(t):
	var n=t.edge.size()
	var turned=rng.randi_range(0,1)
	for i in range(turned,n,2):
		var out=((t.bottom[t.edge[i]]-t.center)*FLAT).normalized()
		var cross=UP.cross(out)
		var reach=rng.randf_range(1.52,2.63)
		var radius=rng.randf_range(.24,.401)
		var side=cross*(1. if i%4<2 else -1.)
		var lateral=side*rng.randf_range(.47,1.23)
		var high=minf(datum+rng.randf_range(2.15,4.13),t.top[t.edge[i]].y-.037)
		if high<datum+1.51:continue
		var start=Batch.spoke(t,i,high)-out*radius
		var ledge=Vector3(t.top[t.edge[i]].x,datum,t.top[t.edge[i]].z)
		var middle=ledge+out*(.39*reach)+lateral*.18+UP*((high-datum)*.53)
		var crown=start.lerp(middle,.64)+UP*.19-cross*.07
		var knee=ledge+out*reach*.81+lateral+UP*rng.randf_range(.67,1.04)
		var bend=middle.lerp(knee,.61)+lateral*.19+UP*.127
		var end=knee+out*rng.randf_range(.34,.79)-side*rng.randf_range(.38,.77)
		end.y=datum-.8
		var hue=Color("76522e").lerp(Color("34583a"),rng.randf_range(.26,.82))
		_stem([start,crown,middle,bend,knee,end],radius,hue)
		_pool(knee,end,out,1.27+radius)
		var fork=middle-side*rng.randf_range(.39,.89)+out*.74
		fork.y=datum+.68
		var shoot=fork-side*.27+out*.51
		shoot.y=datum-.78
		var knuckle=middle.lerp(fork,.53)+out*.16-side*.093+UP*.13
		_stem([middle,knuckle,fork,shoot],radius*.57,hue*.84)
		_pool(fork,shoot,out,.83)
		_sprig(middle.lerp(bend,.68),out,side,radius)
		if rng.randf()<.58:
			_sprig(knuckle,out,-side,radius*.74)
		elif radius>.29:
			_shelf(middle,out,side,radius*.8)

func _facets(a:Vector3,b:Vector3,c:Vector3,tint:Color):
	var count=roots.points.size()
	var leaf=Vector2(-1,0)
	roots.point(a,Vector2.ZERO,leaf,tint*.62)
	roots.point(b,Vector2.ZERO,leaf,tint)
	roots.point(c,Vector2.ZERO,leaf,tint*.87)
	roots.index.append_array(PackedInt32Array([count,count+1,count+2]))

func _sprig(p:Vector3,out:Vector3,side:Vector3,radius:float):
	# Small epiphytes grow through the upper side of a root fork, with
	# unequal paired blades. Nothing projects onto a landing surface.
	var hue=Color("447037").lerp(Color("b8bd49"),rng.randf_range(.12,.81))
	for i in rng.randi_range(3,5):
		var sign_=1. if i%2==0 else -1.
		var reach=radius*rng.randf_range(1.08,2.38)
		var axis=(out*rng.randf_range(.61,1.25)+side*sign_*rng.randf_range(.46,1.37)).normalized()
		var edge=UP.cross(axis)*reach*rng.randf_range(.105,.184)
		var heart=p+axis*reach*.46+UP*reach*rng.randf_range(.42,.83)
		var tip=p+axis*reach+UP*reach*rng.randf_range(.12,.64)
		var left=heart-edge-UP*reach*.075
		var right=heart+edge-UP*reach*.11
		_facets(p,left,tip,hue*.79)
		_facets(p,tip,right,hue)

func _shelf(p:Vector3,out:Vector3,side:Vector3,radius:float):
	for j in 2:
		var center=p+side*(.08-.21*j)+UP*(.13-.19*j)
		var tone=Color("bd743b").lerp(Color("d5a35e"),j*.67)
		var back=center-UP*.084
		var prev=center-side*radius
		for i in range(1,6):
			var a=PI*i/5.
			var rim=center+(out*sin(a)-side*cos(a))*(radius*(1.59-j*.48))+out*.19-UP*.022
			_facets(center,prev,rim,tone)
			_facets(back,rim,prev,tone*.57)
			prev=rim

func _stem(path:Array,radius:float,hue:Color):
	var phase=rng.randf()
	var surface=0.
	for i in path.size():
		var p:Vector3=path[i]
		if i>0:surface+=p.distance_to(path[i-1])
		var tangent=(path[mini(i+1,path.size()-1)]-path[maxi(0,i-1)]).normalized()
		var quarter=tangent.cross(Vector3(1,0,.4)).normalized()
		var side=tangent.cross(quarter)
		var radius_now=radius*lerpf(1.,.28,i/float(path.size()-1))
		for k in 6:
			var angle=TAU*(k/5.+phase)
			var normal=quarter*cos(angle)+side*sin(angle)
			var light=.68+.21*normal.y+.14*normal.z
			var flute=.97+.107*cos(2.*angle+.89*surface)
			roots.point(p+normal*radius_now*flute,Vector2(k/5.,surface),Vector2(phase,normal.y),hue*light)
			if k>0 and i>0:
				var m=roots.points.size()-1
				roots.index.append_array(PackedInt32Array([m-7,m-6,m,m-7,m,m-1]))

func _pool(a:Vector3,b:Vector3,out:Vector3,radius:float):
	var p=a.lerp(b,(a.y-datum)/(a.y-b.y))
	var slope=(a-b)/(a.y-b.y)
	_card(p,0,radius,Color(.5+slope.x/3.6,.5+slope.z/3.6,.0))
	_eddy(p+out*.62,out,rng.randi_range(3,8))
	for j in rng.randi_range(2,5):
		_card(p+out*rng.randf_range(.16,.64)+UP.cross(out)*rng.randf_range(-.74,.73),2,rng.randf_range(.022,.048),Color.WHITE)

func _eddy(p:Vector3,out:Vector3,count:int):
	var colors=[Color("aecc5f"),Color("dba547"),Color("83a34b"),Color("cd6436"),Color("7b9149")]
	for j in count:
		var q=p+out*rng.randf_range(-.25,.51)+UP.cross(out)*rng.randf_range(-.74,1.09)
		_card(q,1,rng.randf_range(.066,.193),colors[rng.randi_range(0,colors.size()-1)])

func _card(p:Vector3,kind:int,radius:float,tint:Color):
	tint.a=rng.randf()
	for corner in [Vector2(-1,-1),Vector2(1,-1),Vector2(1,1),Vector2(-1,1)]:
		drift.point(p,corner,Vector2(kind,radius),tint)
	drift.quad()
