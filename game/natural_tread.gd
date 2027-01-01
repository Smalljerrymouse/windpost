extends RefCounted
## Temporary sole impressions. One shared quad and a small ring of stamps.
## Never stored as a route, clue, waypoint, collider or player statistic.
const Form=preload("res://courier_skin.gd")
const Parcel=preload("res://post_cast.gd")
const H=Vector3(1.,0.,1.)
const LIMIT=32
const CODE="""
shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled, depth_draw_never, shadows_disabled;
uniform highp float sec;
uniform float powder;
uniform vec3 sun;
varying vec4 stamp;
varying float intensity;
varying vec2 sole_xy;
void vertex(){
	stamp=INSTANCE_CUSTOM;
	// Instance data can be half precision on mobile. Keep times short
	// even after an hour on the same chapter. CPU expiry removes old marks.
	float dt=sec-stamp.x;
	if(dt<-.1)dt+=96.;
	float age=clamp(dt/max(stamp.y,.01),0.,1.);
	sole_xy=vec2(VERTEX.x,-VERTEX.z);
	vec3 d=MODEL_MATRIX[3].xyz-CAMERA_POSITION_WORLD;
	intensity=(1.-smoothstep(.41,1.,age))*(1.-smoothstep(40.,118.,dot(d,d)));
	if(stamp.y<=0. || intensity<=.0001){ VERTEX=vec3(.0); }
}
float sole(vec2 p, vec2 center, vec2 radius){
	vec2 d=(p-center)/radius;
	return (length(d)-1.)*min(radius.x,radius.y);
}
void fragment(){
	// Mirrored heel, two webbed toe pads and a hint of displaced material
	// on the outer rim. Coordinates are in metres relative to the ankle.
	vec2 p=sole_xy;
	p.x*=stamp.z;
	p.y+=.078;
	float heel=sole(p,vec2(-.021,-.013),vec2(.044,.061));
	float pad=sole(p,vec2(.016,.059),vec2(.066,.077));
	float inner=sole(p,vec2(-.016,.137),vec2(.039,.071));
	float outer=sole(p,vec2(.057,.127),vec2(.037,.052));
	float edge=min(min(heel,pad),min(inner,outer));
	edge+=.00151*sin(dot(p,vec2(215.,104.)))*sin(p.y*279.-p.x*86.);
	float load=abs(stamp.w);
	float snow=step(.0,stamp.w)*powder;
	float wet=step(stamp.w,-.001);
	float width=max(.0035,fwidth(edge)*.85);
	float deep=1.-smoothstep(-.012-width,.004+width,edge);
	float rim=(1.-smoothstep(.002,.017+width,edge))*(1.-deep);
	float a=(deep*(.24+.163*load+.062*snow)+.326*rim)*intensity;
	vec3 dark=mix(vec3(.242,.137,.084),vec3(.102,.302,.483),snow);
	vec3 lip=mix(vec3(.999,.891,.627),vec3(.946,.989,1.),snow);
	float light=smoothstep(.016,.155,p.y)+.41*sin(p.x*64.+p.y*9.);
	vec3 body=mix(dark,lip,clamp(.14*light+.93*rim,0.,1.));
	body=mix(body,vec3(.105,.184,.226),wet*.64);
	ALBEDO=body*sun;
	ALPHA=a;
}
"""
var mm:MultiMesh
var node:MultiMeshInstance3D
var mat:ShaderMaterial
var prev=-1.
var foot=-1
var last=Vector3.INF
var toe=Vector3.INF
var index=0
var stamp_count=0
var marks=[]
var left=0
var soaked_until=-1.
var test_sea=-1.
var last_clock=-1.
var light=Vector3(-1.,0.,0.)
var coast=false
var snow=false
var wading=false
var retrieved=false
var wave_time=-1.
var hand_shadow=false
const HANDS=[&"left_palm",&"right_palm"]

func _touch(j,w,actor):
	# Only the short-range local contact shadow. No projections through
	# unrelated cliffs, no change to the arm solver or remote poses.
	var p=j.me
	var brush=p.wall>=0 and actor.wall_pose.active and not p.lost and p.down<=0.
	if not brush and not hand_shadow:return
	for i in 2:
		var point:Vector3=actor.world_hand_points[i]
		var n:Vector3=actor.world_hand_normals[i]
		var imprint=Vector4.ZERO
		if brush and point.is_finite() and n.is_finite() and n.length_squared()>.78:
			var at=point-n*.017
			imprint=Vector4(at.x,at.y,at.z,1.)
		w.terrain_mat.set_shader_parameter(HANDS[i],imprint)
	hand_shadow=brush

func build(w):
	coast=w.route.shore()
	snow=w.zone==3
	var shader=preload("res://shader_depot.gd").take(CODE)
	mat=ShaderMaterial.new()
	mat.shader=shader
	mat.set_shader_parameter("powder",1. if snow else 0.)
	var q=PlaneMesh.new()
	q.size=Vector2(.3,.426)
	q.material=mat
	mm=MultiMesh.new()
	mm.transform_format=MultiMesh.TRANSFORM_3D
	mm.use_custom_data=true
	mm.mesh=q
	mm.instance_count=LIMIT
	mm.visible_instance_count=0
	node=MultiMeshInstance3D.new()
	node.name="SoleImpressions"
	node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.multimesh=mm
	node.visible=false
	w.add_child(node)
	marks.resize(LIMIT)

func _surface(r,p:Vector3)->float:
	return maxf(r.height_at(p.x,p.z),r.upper_floor(p))

func _remove(i:int):
	marks[i]=null
	mm.set_instance_custom_data(i,Color(0.,0.,0.,0.))
	left-=1

func _settle(j,w,t:float):
	if left==0:return
	mat.set_shader_parameter("sec",fposmod(t,96.))
	if t<test_sea:return
	test_sea=t+.09
	var sea=j.r.sea_level(t) if coast else -9999.
	for i in marks.size():
		var stamp=marks[i]
		if stamp==null:continue
		if stamp.y<=t or (coast and stamp.z> -89. and stamp.x<sea+.026):
			_remove(i)
	node.visible=left>0
	if not node.visible:return
	var current=w.pm.get_shader_parameter("daylight")
	if current!=null and light!=current:
		light=current
		mat.set_shader_parameter("sun",light)

func _press(j,w,actor,i:int,t:float):
	var r=j.r
	var p=j.me
	var sand=coast and p.p.z> -63. and p.p.y<3.85 and absf(r.height_at(p.p.x,p.p.z)-p.p.y)<.145
	var powder=snow and (r.living.standing>=0 or p.climate_cover!=5)
	if not sand and not powder and t>=soaked_until:return
	var s=i*2-1
	var leg=actor.legs[i].global_transform
	var shin=leg.basis*Basis(actor.calves[i])
	var ball=shin*Basis(actor.ankles[i])
	var ankle=leg*Form.to_scene(Form.knee(s)-Form.hip(s))+shin*Form.to_scene(Form.ankle(s)-Form.knee(s))
	var fwd=((ball.z*-1.)*H).normalized()
	var sole=ankle+ball*Vector3(.017*s,-.117,-.064)
	if fwd.length_squared()<.92 or absf(sole.y-p.p.y)>.155:return
	var q=sole+ball.x*.028*s
	var floor_y=_surface(r,q)
	if absf(floor_y-sole.y)>.156:return
	q.y=floor_y
	if coast and wading and t-wave_time>.143 and q.y<r.sea_level(t)+.05:
		w.tide.contact(q,t,.84)
		wave_time=t
	var up=r.footing(q)
	if up.y<.83 or toe.distance_squared_to(q)<.039:return
	if coast and q.z> -89. and q.y<r.sea_level(t)+.027:return
	if r.camera_blocked(q+Vector3.UP*.255):return
	var axis=fwd.cross(up).normalized()
	var f=up.cross(axis)
	var a=axis*cos(.285)-f*s*sin(.285)
	var b=f*cos(.285)+axis*s*sin(.285)
	# Reject steps across gaps, at a cliff edge or on temporary equipment.
	for v in [a*.095,-a*.095,b*.136,-b*.136]:
		var e=q+v
		if absf(_surface(r,e)-e.y)>.016:return
	var life=38. if powder else 30.
	if powder and r.weather==5:life=11.5
	elif r.weather in [2,9]:life=8.
	var weight=.47+clampf(p.load_cost()/14.,0.,.48)
	if not sand and not powder:
		life=5.4
		weight=-weight
	elif t<soaked_until and not powder:weight=-weight
	if marks[index]==null:left+=1
	marks[index]=Vector3(q.y,t+life,q.z)
	var basis=Basis(a,up,-b)
	var xf=Transform3D(basis,q+up*.011)
	mm.set_instance_transform(index,xf)
	mm.set_instance_custom_data(index,Color(fposmod(t,96.),life,float(s),weight))
	mm.visible_instance_count=maxi(mm.visible_instance_count,index+1)
	index=(index+1)%LIMIT
	toe=q
	stamp_count+=1
	test_sea=-1.
	_settle(j,w,t)

func _wade(j,w,t:float):
	var p=j.me
	var sea=j.r.sea_level(t)
	var contact=p.water>.042 and p.p.y<sea and not p.on_bridge and p.wall<0 and p.rope<0 and p.down<=0. and not p.lost
	if contact and not wading and t-wave_time>.2:
		w.tide.contact(p.p,t,1.1)
		wave_time=t
	wading=contact
	if not j.dispatch:return
	var cast=j.dispatch.cast
	var returning=cast.state==Parcel.RETURNING
	if returning and not retrieved and cast.elapsed<.24 and cast.return_from.y<sea+.117:
		w.tide.contact(cast.return_from,t,1.31)
	retrieved=returning

func tick(j,w,actor):
	var p=j.me
	var t=j.clock
	_touch(j,w,actor)
	if t==last_clock:return
	last_clock=t
	_settle(j,w,t)
	if coast:_wade(j,w,t)
	var zone=j.r.zone
	var springs=j.r.living.springs
	if springs.wet or (coast and p.water>.04) or (zone==8 and p.basin_time>.04):
		soaked_until=t+2.25
	var step=actor.phase
	var delta=(p.p-last)*H if last.is_finite() else Vector3.INF
	var moved=delta.length_squared()
	last=p.p
	if not is_finite(moved) or moved>2.25 or p.ground<0 or p.wall>=0 or p.rope>=0 or p.on_bridge or p.down>0. or p.carried_by or j.cables.riding or p.state not in ["run","carry"] or j.laughs.has(j.id):
		prev=-1.
		foot=-1
		return
	# Same phase and ankle transforms as the visible walk and jog. Contact
	# just after each strike. No print for a stationary turn or a stalled leg.
	var k=1 if fposmod(step-.426,TAU)<PI else 0
	if prev>=0. and k!=foot and moved>.000016 and moved<.42:_press(j,w,actor,k,t)
	foot=k
	prev=step
