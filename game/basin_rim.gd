extends RefCounted
## Intersect the actual stone triangles with a horizontal plane. Each face
## produces at most two linear spans over the tide interval. Interpolate the
## intersection in the vertex shader so rising water never leaves a ring
## hanging off the old outline. Suspended keels only get a wake if immersed.
const Batch=preload("res://basin_batch.gd")
const CONTACT="""
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, fog_disabled;
uniform sampler2D field : repeat_enable,filter_linear_mipmap;
uniform highp float tide;
uniform highp float clock;
uniform float phase;
uniform int grade;
varying highp vec2 here;
varying vec3 line;
void vertex(){
	float f=clamp((tide-VERTEX.y)/max(.00001,UV2.x-VERTEX.y),0.,1.);
	float gate=step(VERTEX.y,tide)*(1.-step(UV2.x,tide));
	vec2 cut=mix(VERTEX.xz,UV,f);
	float d=length(cut-CAMERA_POSITION_WORLD.xz);
	float reach=grade==0?20.:(grade==1?34.:(grade==2?51.:71.));
	float fade=1.-smoothstep(reach*.61,reach,d);
	float w=COLOR.b*2.65;
	vec2 ray=(COLOR.rg*2.-1.);
	here=cut+ray*(w*UV2.y-.017)*gate*step(.002,fade);
	line=vec3(UV2.y,fade*gate,COLOR.a);
	VERTEX=vec3(here.x,tide+.006,here.y);
}
void fragment(){
	float u=line.x;
	float seed=line.z;
	float ticks=clock*(1./1024.);
	vec4 tex=texture(field,here*.187+seed+vec2(-7.,12.)*ticks);
"""
const SAP="""
	float d=clamp(u+.17*(tex.r-.51),0.,1.);
	float edge=1.-smoothstep(.012,.075,d);
	float wave=sin(6.283185*(d*3.32+seed-197.*ticks));
	float light=smoothstep(.47,.96,wave);
	float shade=smoothstep(.33,.87,-wave);
	float ring=smoothstep(.07,.31,d)*(1.-smoothstep(.63,.99,d));
	float pale=.39*edge+.25*light*ring;
	ALBEDO=mix(vec3(.026,.115,.107),vec3(.726,.832,.565),clamp(2.*pale,0.,1.));
	ALPHA=line.y*(1.-smoothstep(.62,1.,u))*(.56*(1.-smoothstep(.01,.47,d))+ring*(.23*light+.13*shade)*(.61+.39*tex.a));
"""
const CINDER="""
	float flick=.5+.5*sin(6.283185*(.5*tex.g+seed+ticks*263.));
	float hot=smoothstep(.219,.33,phase)*(1.-smoothstep(.56,.73,phase));
	float d=clamp(u+.31*(tex.r-.52),.0,1.);
	float edge=1.-smoothstep(.014,.51,d);
	float curl=smoothstep(.21,.74,tex.a+hot*.29);
	float seal=1.-smoothstep(.62,.98,u);
	vec3 col=mix(vec3(.646,.103,.032),vec3(1.,.474,.089),.44*curl+.54*edge);
	ALBEDO=mix(col,vec3(1.,.854,.396),edge*(.45+.36*flick+.19*hot));
	ALPHA=seal*line.y*(.36+.38*edge+.23*curl);
"""
const CLOUD="""
	float d=clamp(u+(tex.r-.53)*.51,0.,1.);
	float mist=smoothstep(.22,.63,tex.g+.12*d);
	ALBEDO=mix(vec3(.141,.192,.293),vec3(.69,.793,.884),mist*smoothstep(.1,.61,d));
	ALPHA=line.y*(1.-smoothstep(.22,1.,u))*(1.-smoothstep(.01,1.,d))*.65;
"""
const GLOW="""
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, fog_disabled;
uniform sampler2D field : repeat_enable,filter_linear_mipmap;
uniform highp float tide;
uniform highp float clock;
uniform float phase;
uniform float datum;
uniform int grade;
varying highp vec3 stone;
varying float weight;
void vertex(){
	stone=VERTEX;
	float d=distance(CAMERA_POSITION_WORLD,stone);
	float reach=grade==0?18.:(grade==1?29.:(grade==2?48.:67.));
	weight=1.-smoothstep(.55*reach,reach,d);
	VERTEX+=(COLOR.rgb*2.-1.)*.009;
}
void fragment(){
	// The highest wet mark belongs to this crossing, even during the ebb.
	float h=max(0.,stone.y-tide);
	float top=stone.y-datum;
	float ticks=clock*(1./1024.);
	float coast=smoothstep(.69,.864,phase)*(1.-smoothstep(.89,1.,phase));
	float up=smoothstep(.22,.36,phase)*(1.-smoothstep(.566,.7,phase));
	vec2 q=vec2(stone.x*.33+stone.z*.23,stone.z*.21-stone.x*.17);
	vec4 stain=texture(field,q+vec2(top*.034,-top*.06));
	vec4 trail=texture(field,q*vec2(3.7,2.6)+vec2(.012,top*.25+ticks*82.));
	float drip=smoothstep(.22,.79,stain.a+.22*trail.g);
	float depth=.196+coast*1.51;
	float exposed=1.-smoothstep(2.36,2.46,top);
	float finger=coast*exposed*smoothstep(.57,1.12,stain.r+.52*trail.a)*(1.-smoothstep(.16,2.12,h));
	float damping=1.-smoothstep(.024,depth*(.44+drip*.88),h);
	float warm=1.-smoothstep(.0,.72+up*.25,h);
	float flare=smoothstep(.41,.96,.36*trail.a+stain.a+up*.21)*warm;
	float fire=clamp(.83*damping+.54*finger+.42*flare,0.,1.);
	vec3 col=mix(vec3(.639,.118,.037),vec3(1.,.362,.056),fire);
	ALBEDO=mix(col,vec3(1.,.761,.184),smoothstep(.57,1.,fire)*(.4+.53*drip));
	ALPHA=weight*clamp(.31*warm+.4*damping+.39*flare+.43*finger,0.,.94);
}
"""
var foam=Batch.new()
var glow=Batch.new()
var low:float
var high:float
var width:float
var offset:float
var zone:int
var center:Vector3

func build(owner,r,w,group):
	zone=w.basin_kind
	low=w.water-([.54,.0,1.83][zone-8])-.002
	high=w.water+([.54,2.44,1.83][zone-8])+.002
	for island in w.islands:
		var t=r.tors.list[island.tor]
		if t.top[0].y<low or t.bottom[0].y>high:continue
		center=t.center
		offset=(island.seed%631)*.00158479
		width=[1.37,.83,2.11][zone-8]*(.83+.38*offset)
		for i in range(0,t.tri.size(),3):
			var a=t.tri[i]
			var b=t.tri[i+1]
			var c=t.tri[i+2]
			_face(t.bottom[a],t.bottom[c],t.bottom[b],true)
			if zone!=10:_face(t.top[a],t.top[b],t.top[c],false)
		for i in t.edge.size():
			var a=t.edge[i-1]
			var b=t.edge[i]
			_face(t.top[a],t.bottom[a],t.top[b],true)
			_face(t.top[b],t.bottom[a],t.bottom[b],true)
	foam.install(owner,w,group,"BasinWake",CONTACT+[SAP,CINDER,CLOUD][zone-8]+"}",0,73.,4.)
	glow.install(owner,w,group,"CoolingEdge",GLOW,0,69.,2.)

func _face(a:Vector3,b:Vector3,c:Vector3,side:bool):
	if maxf(a.y,maxf(b.y,c.y))<low:return
	var cut=minf(a.y,minf(b.y,c.y))
	if zone==9 and side and cut<=high+1.18:
		var normal=(b-a).cross(c-a).normalized()
		if normal.dot((a+b+c)/3.-center)<0.:normal=-normal
		glow.tri(a,b,c,Color(normal.x*.5+.5,normal.y*.5+.5,normal.z*.5+.5))
	if cut>high:return
	var tmp:Vector3
	if a.y>b.y:
		tmp=a;a=b;b=tmp
	if b.y>c.y:
		tmp=b;b=c;c=tmp
	if a.y>b.y:
		tmp=a;a=b;b=tmp
	if c.y-a.y<.00001:return
	var mid=a.lerp(c,(b.y-a.y)/(c.y-a.y))
	if b.y>=low and b.y-a.y>.00001:_strip(a,a,b,mid)
	if b.y<=high and c.y-b.y>.00001:_strip(b,mid,c,c)

func _strip(a:Vector3,b:Vector3,c:Vector3,d:Vector3):
	# Adjacent faces share the same radial extrusion at a common cut.
	var r1=Vector2(a.x+c.x-2.*center.x,a.z+c.z-2.*center.z).normalized()
	var r2=Vector2(b.x+d.x-2.*center.x,b.z+d.z-2.*center.z).normalized()
	var ca=Color(.5+r1.x*.5,.5+r1.y*.5,width/2.65,offset)
	var cb=Color(.5+r2.x*.5,.5+r2.y*.5,width/2.65,offset)
	foam.point(a,Vector2(c.x,c.z),Vector2(c.y,0.),ca)
	foam.point(b,Vector2(d.x,d.z),Vector2(d.y,0.),cb)
	foam.point(b,Vector2(d.x,d.z),Vector2(d.y,1.),cb)
	foam.point(a,Vector2(c.x,c.z),Vector2(c.y,1.),ca)
	foam.quad()
