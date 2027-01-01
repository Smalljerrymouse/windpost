extends RefCounted
## Seamless mountain belts. Each ridge has its own altitude, saddles and
## lighting. Nothing in the backdrop represents additional walkable ground.
const Batch=preload("res://alpine_mesh.gd")
const U=Vector3.UP
var air=[]
var hills=preload("res://natural_distance.gd").new()
var skyline=preload("res://massif_skyline.gd").new()
var compact=[]
var noise=FastNoiseLite.new()
var source=RandomNumberGenerator.new()
var palette
var biome:int
var zone:int
var coastal=false
var storm_mat:ShaderMaterial

func build(w):
	biome=w.biome
	zone=w.zone
	palette=w.pal
	coastal=w.route.shore()
	source.seed=w.route.terrain_seed*373+997
	noise.seed=w.route.terrain_seed+14793
	noise.noise_type=FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	noise.frequency=0.0049
	noise.fractal_octaves=4
	noise.fractal_gain=0.57
	hills.install(w)
	var m=Batch.new()
	for layer in [0,2]:
		hills.chain(self,m,layer)
	var middle=Batch.new()
	hills.chain(self,middle,1)
	compact.append(middle.emit(w.panorama,hills.material,"InnerFoothills"))
	if zone==4:
		for i in 540:
			var v=Vector3(source.randf_range(-1,1),source.randf_range(0.14,1),source.randf_range(-1,1)).normalized()*741
			var u=v.cross(U).normalized()*source.randf_range(0.27,1.36)
			m.tri(v-u,v+u,v+U*1.51,palette[4])
	m.emit(w.panorama,hills.material,"SawtoothRange")
	# The upper layer lives on the spherical sky. Keep only the valley fog.
	# Fine cirrus is sampled in the sky dome. Keep the silhouette free
	# of straight, screen-width strips as the camera rolls and climbs.
	if not coastal: _valley_clouds(w)
	if w.route.fog_line(0.,0)!=-9999.: _pursuit(w)
	skyline.build(w)

func _valley_clouds(w):
	var sea=Batch.new()
	for j in range(48):
		var a=j*TAU/48
		var b=(j+1)*TAU/48
		var n=Vector3(cos(a),0,sin(a))
		var u=Vector3(cos(b),0,sin(b))
		var tone=palette[12].lerp(palette[1],0.43)
		sea.tri(-U*57,n*202-U*57,u*202-U*57,palette[12])
		sea.band(n*202-U*57,u*202-U*57,u*625-U*76,n*625-U*76,palette[12],tone)
	var billow=Batch.new()
	for j in range(69):
		var a=j*2.39996
		var r=source.randf_range(42,376)
		var y=source.randf_range(-56,-32.5)
		w._cloud(sea if j%3==0 else billow,Vector3(cos(a)*r,y,sin(a)*r),source.randf_range(12,27),2)
	compact.append(billow.emit(w.near_clouds,w.backdrop_mat,"CloudBanks"))
	sea.emit(w.near_clouds,w.backdrop_mat,"Below")

# The pursuit's true surface is visible from above, even at the lowest
# detail tier. Near the rising front, take into account how much of the
# sight line is inside the air, instead of looking up at a solid disk.
var _skyline:MeshInstance3D
var _breath:MeshInstance3D
var _veil:ShaderMaterial
var _mobile=OS.has_feature("mobile") or OS.has_feature("android")
var _density=0.
var _simple=false
var _in_mist=false

func front(t:float,delta_y:float,simple:bool):
	# No depth copy or full-screen pass away from the storm. A metre
	# of hysteresis avoids repeated switches on the same uneven ledge.
	var close=delta_y<(11.5 if _in_mist else 10.5)
	if _in_mist!=close:
		_in_mist=close
		_skyline.visible=not close
		_breath.visible=close
		if close:_veil.set_shader_parameter("billows",storm_mat.get_shader_parameter("billows"))
	if close:
		if simple!=_simple:
			_simple=simple
			_veil.set_shader_parameter("lite",simple)
		_veil.set_shader_parameter("phase",t)
	else:storm_mat.set_shader_parameter("phase",t)

func storm_light(mist:Vector3,daylight:Vector3,span:Vector2):
	for m in [storm_mat,_veil]:
		m.set_shader_parameter("mist",mist)
		m.set_shader_parameter("daylight",daylight)
		m.set_shader_parameter("haze",span)

func _pursuit(w):
	var shader=preload("res://shader_depot.gd").take("""
shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled;
uniform sampler2D billows : filter_linear_mipmap, repeat_enable;
uniform vec3 mist;
uniform vec3 daylight = vec3(1.);
uniform vec2 haze;
uniform float phase;
varying vec3 wp;
void vertex(){
	wp=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
}
void fragment(){
	vec2 uv=wp.xz*.0084+vec2(.0015,-.0011)*phase;
	float mip=smoothstep(14.,105.,length(wp-CAMERA_POSITION_WORLD))*3.;
	vec3 n=textureLod(billows,uv,mip).rgb;
	float d=textureLod(billows,uv.yx*4.31+.15*n.gb+vec2(.0016*phase,0.),mip+.55).r;
	float h=.64*n.r+.36*d;
	vec3 low=mix(vec3(.355,.212,.383),mist,.17);
	vec3 lit=vec3(.995,.698,.65);
	vec3 tint=mix(low,lit,smoothstep(.18,.72,h))*(.98+.23*(n.g-n.b));
	float l=length(wp-CAMERA_POSITION_WORLD);
	ALBEDO=mix(tint*daylight,mist,.94*smoothstep(haze.x,haze.y*.74,l));
}
""")
	storm_mat=ShaderMaterial.new()
	storm_mat.shader=shader
	var storm=Batch.new()
	storm.disk(Vector3.ZERO,427,427,Color.WHITE,37)
	_skyline=storm.emit(w.fog_sea,storm_mat,"StormFloor")
	if _mobile:
		_mobile_front(w,storm)
		return
	var depth_shader=preload("res://shader_depot.gd").take("""
shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled, depth_draw_never, depth_test_disabled;
uniform sampler2D view_z : hint_depth_texture, filter_nearest, repeat_disable;
uniform sampler2D billows : filter_linear_mipmap, repeat_enable;
uniform vec3 mist;
uniform vec3 daylight = vec3(1.);
uniform vec2 haze;
uniform float phase;
uniform bool lite;
varying float above;
void vertex(){
	above=CAMERA_POSITION_WORLD.y-MODEL_MATRIX[3].y;
	POSITION=vec4(VERTEX.xy,1.,1.);
}
// Antiderivative of a clamped linear ramp, measured in metres of fog.
float air(float v,float soft){
	float n=clamp(.5-v/(2.*soft),0.,1.);
	return n*n*soft+max(0.,-soft-v);
}
void fragment(){
	float depth=textureLod(view_z,SCREEN_UV,0.).x;
	#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
		vec3 ndc=vec3(SCREEN_UV,depth)*2.-1.;
	#else
		vec3 ndc=vec3(SCREEN_UV*2.-1.,depth);
	#endif
	vec4 p=INV_PROJECTION_MATRIX*vec4(ndc,1.);
	vec3 delta=mat3(INV_VIEW_MATRIX)*p.xyz/max(.00001,p.w);
	float l=min(length(delta),400.);
	vec3 direction=normalize(delta);
	float h=above+l*direction.y;
	if(min(h,above)>3.5)discard;
	float arrival=-above/(abs(direction.y)<.0005?.0005:direction.y);
	float sample_d=(arrival>=0.)?min(arrival,l):0.;
	vec3 impact=CAMERA_POSITION_WORLD+direction*sample_d;
	vec2 drift=vec2(.0015,-.0011)*phase;
	vec2 uv=impact.xz*.0084+drift;
	float mip=smoothstep(14.,105.,sample_d)*3.;
	vec3 n=textureLod(billows,uv,mip).rgb;
	float detail=textureLod(billows,uv.yx*4.31+.15*n.gb+vec2(.0016*phase,0.),mip+.55).r;
	float lump=.64*n.r+.36*detail;
	vec3 fine=CAMERA_POSITION_WORLD+direction*min(l*.62,9.6);
	vec2 wisps=(fine.xz+fine.y*vec2(.27,-.43))*.019+drift*3.5;
	float billow=textureLod(billows,wisps,.77).g;
	if(!lite)billow=.7*billow+.3*textureLod(billows,wisps*2.1-drift*7.,1.).r;
	float high=smoothstep(1.,7.5,above);
	float crest=(lump-.45)*mix(.83,.05,high);
	float rise=(billow-.4)*1.93;
	float a=above-rise;
	float b=h-mix(rise,crest,high);
	float soft=mix(1.36,.16,high);
	float dense=abs(a-b)<.002?clamp(.5-(a+b)*.25/soft,0.,1.):clamp((air(b,soft)-air(a,soft))/(a-b),0.,1.);
	float optical=dense*max(0.,l-.74)*mix(.145,5.,high)*(.58+.95*billow);
	float fog=1.-exp(-optical);
	float amount=mix(billow,lump,high);
	vec3 low=mix(vec3(.355,.212,.383),mist,.17);
	vec3 lit=vec3(.995,.698,.65);
	vec3 tint=mix(low,lit,smoothstep(.18,.72,amount))*(.98+.23*high*(n.g-n.b));
	float haze_edge=smoothstep(haze.x,haze.y*.74,sample_d);
	ALBEDO=mix(tint*daylight,mist,mix(.17,.94*haze_edge,high));
	ALPHA=mix(fog*mix(.83,1.,high),1.-step(0.,h),smoothstep(5.,8.,above));
}
""")
	_veil=ShaderMaterial.new()
	_veil.shader=depth_shader
	_veil.render_priority=-7
	var mist=Batch.new()
	mist.quad(Vector3(-1,-1,0),Vector3(1,-1,0),Vector3(1,1,0),Vector3(-1,1,0),Color.WHITE)
	_breath=mist.emit(w.fog_sea,_veil,"LowClouds")
	_breath.custom_aabb=AABB(-Vector3.ONE*720.,Vector3.ONE*1440.)
	_breath.visible=false

# No sampling of a potentially unresolved mobile depth copy. Geometry
# occludes the cloud surface directly. The small veil in front of the
# camera is continuous through the surface and bounded in opacity.
func _mobile_front(w,storm):
	var shader=preload("res://shader_depot.gd").take("""
shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled, depth_draw_never;
uniform sampler2D billows : filter_linear_mipmap, repeat_enable;
uniform vec3 mist;
uniform vec3 daylight = vec3(1.);
uniform vec2 haze;
uniform float phase;
uniform bool lite;
varying vec3 ray;
varying float above;
varying float skin;
void vertex(){
	above=CAMERA_POSITION_WORLD.y-MODEL_MATRIX[3].y;
	skin=COLOR.r;
	if (skin>.5){
		ray=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz-CAMERA_POSITION_WORLD;
		POSITION=PROJECTION_MATRIX*vec4(mat3(VIEW_MATRIX)*ray,1.);
		if(above<=.04)POSITION=vec4(2.,2.,2.,1.);
	}else{
		ray=mat3(INV_VIEW_MATRIX)*(INV_PROJECTION_MATRIX*vec4(VERTEX.xy,1.,1.)).xyz;
		POSITION=vec4(VERTEX.xy,.9999,1.);
		if(above>=4.8)POSITION=vec4(2.,2.,2.,1.);
	}
}
void fragment(){
	vec2 drift=vec2(.0015,-.0011)*phase;
	vec3 low=mix(vec3(.355,.212,.383),mist,.17);
	vec3 lit=vec3(.995,.698,.65);
	if(skin>.5){
		vec3 wp=CAMERA_POSITION_WORLD+ray;
		float d=length(ray);
		vec2 uv=wp.xz*.0084+drift;
		float mip=smoothstep(14.,105.,d)*3.;
		vec3 n=textureLod(billows,uv,mip).rgb;
		float detail=textureLod(billows,uv.yx*4.31+.15*n.gb+vec2(.0016*phase,0.),mip+.55).r;
		float h=.64*n.r+.36*detail;
		vec3 tint=mix(low,lit,smoothstep(.18,.72,h))*(.98+.23*(n.g-n.b));
		ALBEDO=mix(tint*daylight,mist,.94*smoothstep(haze.x,haze.y*.74,d));
		float soft=smoothstep(.04,4.8,above);
		ALPHA=mix(soft*smoothstep(.4,16.,d)*(.45+.55*h),1.,smoothstep(2.2,5.4,above));
	}else{
		vec3 dir=normalize(ray);
		vec3 pn=CAMERA_POSITION_WORLD+dir*6.9;
		vec2 uv=(pn.xz+pn.y*vec2(.28,-.58))*.018+drift*3.;
		float n=textureLod(billows,uv,.77).g;
		if(!lite)n=mix(n,textureLod(billows,(pn.xy+pn.z*vec2(-.62,.38))*.018-drift*2.,1.).b,.44);
		float weight=1.-smoothstep(-2.7,3.7,above+1.47*dir.y-(n-.42)*2.);
		vec3 tint=mix(low,lit,smoothstep(.04,.86,n));
		ALBEDO=mix(tint*daylight,mist,.19);
		ALPHA=(.18+.27*n)*weight*(1.-smoothstep(3.6,4.8,above));
	}
}
""")
	_veil=ShaderMaterial.new()
	_veil.shader=shader
	_veil.render_priority=-7
	storm.quad(Vector3(-1,-1,0),Vector3(1,-1,0),Vector3(1,1,0),Vector3(-1,1,0),Color.BLACK)
	_breath=storm.emit(w.fog_sea,_veil,"LowClouds")
	_breath.custom_aabb=AABB(-Vector3.ONE*720.,Vector3.ONE*1440.)
	_breath.visible=false

# When immersed, use the existing per-surface distance haze for ground,
# trees and rock. The atmosphere cannot occlude reeds with a flat ring.
func set_air_gap(gap:float,ground:ShaderMaterial)->bool:
	if not _mobile or storm_mat==null:return false
	var next=snappedf(1.0-smoothstep(-5.8,1.9,gap),.005) if is_finite(gap) else 0.
	if is_equal_approx(_density,next):return false
	_density=next
	ground.set_shader_parameter("clouding",next)
	return true

func span(base:Vector2)->Vector2:
	if _density<=0.:return base
	var left=lerpf(base.x,3.,_density)
	var end=minf(base.y,78. if coastal else 42.)
	return Vector2(left,1./lerpf(1./base.y,1./end,_density))

func tick(time:float,low:bool):
	skyline.tick(time,low)
	hills.tick(time,low)
	for layer in compact: layer.visible=not low
	for e in air:
		e[0].rotation.y=time*e[1]
	if not air.is_empty(): air[0][0].visible=not low
