extends Node3D
## The dressing glass uses a tiny, isolated render pass containing only the
## wearer's existing meshes. The reflected camera shares their exact pose and
## shader uniforms. This avoids rendering the whole liner a second time.
const WIDTH=1.60
const HEIGHT=2.44
const FACE=Vector3(0,1.446,.064)
const PAINT="""
shader_type spatial;
render_mode unshaded,cull_back,depth_draw_never;
uniform sampler2D reflection : filter_linear, repeat_disable;
void fragment(){
	vec2 q=UV-vec2(.5,.329);
	float r=length(vec2(q.x,min(q.y,0.)*1.525));
	float clip=1.-smoothstep(.479,.497,r);
	vec4 reflected=texture(reflection,vec2(1.-UV.x,UV.y));
	ALBEDO=mix(reflected.rgb,vec3(.83,.97,.966),.092);
	ALPHA=reflected.a*clip*.957;
}
"""
var target:Node3D
var glass:MeshInstance3D
var stage:SubViewport
var eye:Camera3D
var proxies=[]
var slow=0.
var prev_view=Vector3.ZERO
var prev_pose=Transform3D.IDENTITY

func setup():
	stage=SubViewport.new()
	stage.disable_3d=false
	stage.transparent_bg=true
	stage.size=Vector2i(240,366)
	stage.own_world_3d=true
	stage.render_target_update_mode=SubViewport.UPDATE_DISABLED
	stage.name="WardrobePortrait"
	add_child(stage)
	eye=Camera3D.new()
	eye.rotation.y=PI
	eye.keep_aspect=Camera3D.KEEP_HEIGHT
	stage.add_child(eye)
	eye.current=true
	var ambient=Environment.new()
	ambient.background_mode=Environment.BG_COLOR
	ambient.background_color=Color(0,0,0,0)
	ambient.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	ambient.ambient_light_color=Color("ddedea")
	ambient.ambient_light_energy=.812
	ambient.reflected_light_source=Environment.REFLECTION_SOURCE_DISABLED
	eye.environment=ambient
	var sun=DirectionalLight3D.new()
	sun.rotation_degrees=Vector3(-46,158,0)
	sun.light_energy=1.242
	stage.add_child(sun)
	glass=MeshInstance3D.new()
	var panel=QuadMesh.new()
	panel.size=Vector2(WIDTH,HEIGHT)
	var paint=ShaderMaterial.new()
	paint.shader=preload("res://shader_depot.gd").take(PAINT)
	paint.set_shader_parameter("reflection",stage.get_texture())
	panel.material=paint
	glass.mesh=panel
	glass.position=FACE
	glass.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	glass.visible=false
	add_child(glass)

func _clone(part:Node):
	if part is MeshInstance3D and part.cast_shadow!=GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY:
		var proxy=MeshInstance3D.new()
		proxy.mesh=part.mesh
		proxy.material_override=part.material_override
		proxy.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		stage.add_child(proxy)
		proxies.append([part,proxy])
	for child in part.get_children(): _clone(child)

func fit(actor):
	target=actor
	for pair in proxies: pair[1].free()
	proxies.clear()
	if is_instance_valid(actor): _clone(actor.rig)
	glass.visible=false
	slow=0.

func update(dt:float,low:bool):
	if not is_instance_valid(target) or not target.is_inside_tree() or not is_inside_tree():
		glass.visible=false
		return
	var p=to_local(target.global_position)-FACE
	if p.z<.035 or p.z>6.16 or absf(p.x)>4.129:
		glass.visible=false
		return
	var camera=get_viewport().get_camera_3d()
	if not is_instance_valid(camera):
		glass.visible=false
		return
	var cam=to_local(camera.global_position)-FACE
	if cam.z<.101 or cam.z>13. or camera.is_position_behind(to_global(FACE)):
		glass.visible=false
		return
	# The off-axis frustum projects onto the actual plane of the silvering.
	# As the player walks sideways, the reflected body leaves by the bezel.
	if absf(lerpf(p.x,cam.x,p.z/(cam.z+p.z)))>1.54:
		glass.visible=false
		return
	slow-=dt
	if slow>0. and glass.visible and cam.distance_squared_to(prev_view)<.035 and not target.global_position.distance_squared_to(prev_pose.origin)>.017:
		return
	slow=.067 if low else .032
	prev_view=cam
	prev_pose=target.global_transform
	var near_plane=maxf(.065,cam.z-.131)
	var ratio=near_plane/cam.z
	eye.position=Vector3(cam.x,cam.y,-cam.z)
	eye.set_frustum(HEIGHT*ratio,Vector2(cam.x,-cam.y)*ratio,near_plane,cam.z+10.)
	var inverse=global_transform.affine_inverse()
	inverse.origin-=FACE
	for pair in proxies:
		var part=pair[0]
		if not is_instance_valid(part) or not part.is_inside_tree():
			pair[1].visible=false
			continue
		if pair[1].mesh!=part.mesh: pair[1].mesh=part.mesh
		pair[1].visible=part.visible
		pair[1].transform=inverse*part.global_transform
	stage.render_target_update_mode=SubViewport.UPDATE_ONCE
	glass.visible=true
