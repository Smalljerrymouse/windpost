extends "res://packet_harbour.gd"
## Title shot only. Frame the intact ship by its actual waterline and gunwale.
## Keep the lens level across both phone and tablet layouts.
const Hull=preload("res://packet_hull.gd")
const PIVOT=Vector3(0,-.6,-14.5)
var bearing=37.85
var span=123.
var height=15.55
var sides=PackedVector3Array()

func setup():
	super.setup()
	for row in Hull.SECTIONS:
		for side in [-1,1]:
			sides.append(Vector3(side*(row[1]+.43),.71,row[0]))
			sides.append(Vector3(side*row[2],Hull.WATERLINE,row[3]))
	morning.shader=preload("res://outbound_dawn.gdshader")
	morning.set_shader_parameter("nimbus",preload("res://lite_earth_nimbus.png"))
	ocean.shader=preload("res://outbound_wake.gdshader")
	ocean.set_shader_parameter("cloth",preload("res://packet_grain.png"))
	var light_dir=Vector3(.684,.077,.73).normalized()
	for material in [morning,ocean]:
		material.set_shader_parameter("sun",light_dir)
	light.shadow_enabled=false
	_plumes()

func frame(lens:Camera3D,clock:float,aspect:float):
	var phase=clock*.125
	var theta=deg_to_rad(bearing+1.66*sin(phase))
	var ray=Vector3(sin(theta),0,cos(theta))
	var port=ray.cross(Vector3.UP)
	var origin=PIVOT-ray*(span+1.35*sin(.67*phase))
	var near_angle=PI
	var far_angle=-PI
	for p in sides:
		var q=p-origin
		var a=atan2(q.dot(port),q.dot(ray))
		near_angle=minf(near_angle,a)
		far_angle=maxf(far_angle,a)
	var width=minf(.458,.987/maxf(1.,aspect))
	var mid=clampf(.693-.07*(aspect-1.778),.63,.693)
	var l=mid*2.-1.-width
	var r=l+2.*width
	var tangent=tan(far_angle-near_angle)/(r-l)
	# tan(a-b) = (tan(a)-tan(b))/(1 + tan(a)*tan(b)).
	var hf=tangent
	for i in 3:hf=tangent*(1.+l*r*hf*hf)
	var orbit=atan(l*hf)-near_angle
	var vf=hf/maxf(.75,aspect)
	origin.y=height+.32*sin(.91*phase)
	var tilt=atan2(origin.y-PIVOT.y,origin.distance_to(PIVOT)*cos(orbit))-atan(vf*.035)
	lens.fov=rad_to_deg(2.*atan(vf))
	lens.position=origin
	lens.rotation=Vector3(-tilt,PI+theta+orbit,0)

# Frame the same bay from its outer channel. Keep land, small boats and birds
# clear of the entire camera arc, including the edges of wide phones.
func _islands():
	var m=Craft.new()
	_range(m,.892,1.403,306.,[0,22,37,25,56,40,72,53,46,43,62,52,32,44,33,21,8,12,3,0])
	_range(m,2.378,1.162,332.,[0,7,4,13,14,23,26,45,33,58,79,46,50,26,43,7,0])
	_range(m,.98,1.09,187.,[0,8,11,23,17,31,28,16,11,24,12,15,10,4,0])
	_range(m,2.684,.862,192.,[0,9,7,19,35,27,21,13,15,9,12,5,0])
	_station(m,Vector3(122.,SEA,40.),1.)
	var village=Vector3(79.,SEA,-53.)
	_headland(m,village,Vector2(24.,38.),3.8,-X*1.8,14)
	_quay(m,village)
	m.emit(self,sky_mat,"Roadstead")

func _position_sails(clock:float):
	for i in traffic.size():
		var home=[Vector3(7.,SEA,126.),Vector3(104.,SEA,95.),Vector3(-40.,SEA,125.)][i]
		var angle=clock*.032+1.37*i
		traffic[i].position=home+Vector3(14.*sin(angle),.09*sin(i+1.73*clock),8.5*cos(angle))
		traffic[i].rotation=Vector3(.046*sin(1.71*clock+i),atan2(-1.647*cos(angle),sin(angle)),.052*cos(1.29*clock+i))

func update(clock:float,low:bool,indoors:=false):
	if mode!=int(low):
		for node in filigree:node.visible=not low
	super.update(clock,low,indoors)
	light.shadow_enabled=false
	morning.set_shader_parameter("breeze",clock)
	whiff.set_shader_parameter("tide",clock)
	_flight(clock,low)

# One batch. Pin the shoulders, let the wingtips lag behind the elbow and
# spend part of each turn gliding. The cluster never passes between lens and hull.
const PLUMAGE="""
shader_type spatial;
render_mode unshaded,cull_disabled;
uniform float tide;
void vertex(){
	float t=tide+float(INSTANCE_ID)*1.467;
	float w=abs(VERTEX.x);
	float beat=sin(t*7.81-w*.936);
	float bank=smoothstep(-.32,.65,cos(t*1.23));
	VERTEX.y+=w*(.015+.325*beat*bank);
	VERTEX.x*=1.-.119*beat*beat*bank;
	VERTEX.z+=.095*w*beat*bank;
}
void fragment(){ALBEDO=COLOR.rgb;}
"""
var flock_mesh:MultiMesh
func _gulls():
	var m=Craft.new()
	var white=Color("fff7de")
	var wing=Color("586673")
	var edge=Color("384d62")
	m.pole(Z*.264,-Z*.207,.031,.112,wing,6)
	m.pole(-Z*.207,-Z*.336+U*.058,.112,.065,white,6)
	m.pole(-Z*.319+U*.054,-Z*.464+U*.029,.047,0.,WARM,4)
	for s in [-1.,1.]:
		var a=-Z*.203
		var b=Z*.097
		var crest=X*.504*s+U*.206-Z*.156
		var mid=X*.603*s+U*.136+Z*.116
		var elbow=X*.713*s+U*.199-Z*.104
		var tip=X*1.153*s+Z*.357-U*.007
		m.wash(a,crest,mid,white,white,wing)
		m.wash(a,mid,b,white,wing,edge)
		m.wash(crest,elbow,mid,white,white,wing)
		m.wash(elbow,tip,mid,wing,edge,edge)
		m.tri(Z*.079,Z*.412+X*.157*s,Z*.368,white)
	birds_mat=paint(PLUMAGE)
	var data=[]
	data.resize(Mesh.ARRAY_MAX)
	data[Mesh.ARRAY_VERTEX]=m.vertices
	data[Mesh.ARRAY_COLOR]=m.colors
	var shape=ArrayMesh.new()
	shape.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data)
	shape.surface_set_material(0,birds_mat)
	flock_mesh=MultiMesh.new()
	flock_mesh.transform_format=MultiMesh.TRANSFORM_3D
	flock_mesh.mesh=shape
	flock_mesh.instance_count=5
	var batch=MultiMeshInstance3D.new()
	batch.multimesh=flock_mesh
	batch.name="PilotGulls"
	batch.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	batch.extra_cull_margin=1.
	add_child(batch)
	flock=batch

func _flight(t:float,low:bool):
	flock.visible=true
	flock.rotation.y=0.
	flock_mesh.visible_instance_count=3 if low else 5
	for i in flock_mesh.visible_instance_count:
		var trim=1.17*sin(.5*t+i*4.67)
		var a=.179*t+.216*i+.61+trim*.031
		var radius=22.+4.29*sin(i*1.64)+trim
		var centre=Vector3(1.,22.3+2.46*sin(i*3.94),-8.8)
		var orbit=Vector3(-sin(a),0.,cos(a))
		var posture=Basis(U,PI*.5-a)*Basis(Z,-.21+trim*.087)
		flock_mesh.set_instance_transform(i,Transform3D(posture.scaled(Vector3.ONE*(1.15+.14*sin(i*2.37))),centre+orbit*radius+U*trim))

const STEAM="""
shader_type spatial;
render_mode unshaded,cull_disabled,fog_disabled,depth_draw_never;
uniform sampler2D atlas : filter_linear_mipmap,repeat_enable;
uniform float tide;
void vertex(){
	VERTEX.x+=.91*sin(tide*1.12-UV.y*6.+COLOR.r)*UV.y;
	VERTEX.y+=.42*sin(tide*1.62-UV.y*7.8)*UV.y;
}
void fragment(){
	vec2 uv=vec2(UV.x*.23+COLOR.r,UV.y*.83-tide*.144);
	vec4 a=texture(atlas,uv);
	vec4 b=texture(atlas,uv*1.67+a.g*.145);
	float m=.68*a.a+.32*b.g;
	float x=UV.x+(.125+.499*UV.y)*(m-.5)+.18*(b.a-.5);
	float w=1.-smoothstep(.123,1.,abs(x)*1.25);
	float f=smoothstep(.0,.047,UV.y)*(1.-smoothstep(.06,1.,UV.y));
	ALBEDO=mix(vec3(.671,.789,.831),vec3(1.,.971,.878),m+.221);
	ALPHA=w*f*min(.486,.027+.88*smoothstep(.25,.839,m));
}
"""
var whiff:ShaderMaterial

func _plumes():
	var m=Craft.new()
	var bridge=preload("res://packet_bridge.gd").BASE
	var uv=PackedVector2Array()
	for s in [-1.,1.]:
		var exit=bridge+Vector3(1.586*s,12.232,.842)
		var previous=[]
		var dye=Color(.5+.39*s,0.,0.)
		for i in 13:
			var t=float(i)/12.
			var centre=exit+U*(14.22*t-4.9*t*t)+Z*(3.4*t+18.*t*t)
			var rise=U*(14.22-9.8*t)+Z*(3.4+36.*t)
			var wing=rise.cross(Vector3(-.62,0.,-.789)).normalized()*(1.14+6.39*t)
			var next=[centre+wing,centre-wing]
			if i:
				m.tri(previous[0],next[0],next[1],dye)
				m.tri(previous[0],next[1],previous[1],dye)
				var prev=t-1./12.
				uv.append_array(PackedVector2Array([Vector2(-1,prev),Vector2(-1,t),Vector2(1,t),Vector2(-1,prev),Vector2(1,t),Vector2(1,prev)]))
			previous=next
	var data=[]
	data.resize(Mesh.ARRAY_MAX)
	data[Mesh.ARRAY_VERTEX]=m.vertices
	data[Mesh.ARRAY_COLOR]=m.colors
	data[Mesh.ARRAY_TEX_UV]=uv
	var mesh=ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data)
	whiff=paint(STEAM)
	whiff.set_shader_parameter("atlas",preload("res://packet_grain.png"))
	var stream=MeshInstance3D.new()
	stream.mesh=mesh
	stream.material_override=whiff
	stream.name="TwinFunnels"
	stream.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(stream)

const Gallery=preload("res://deck_gallery.gd")
var filigree=[]
func facade(liner):
	# There is a real opening behind each window. Keep the wood, glass and
	# entrance, but leave the private display cases and labels for boarding.
	var hall=Gallery.new()
	var panes=Gallery.new()
	var stair=Gallery.new()
	stair.entering(liner.route)
	stair.emit(self,liner.opaque,"Landing")
	hall.architecture(panes)
	hall.surface(Vector3(0,Gallery.F,(Gallery.J+Gallery.K)*.5),2.*Gallery.W,Gallery.K-Gallery.J,Color("ae7755"))
	hall.emit(self,sky_mat,"Saloon")
	panes.emit(self,glass,"GalleryGlass")
	for node in liner.ship.get_children():
		match node.name:
			&"Chart",&"Wardrobe",&"SunSilhouettes",&"FloatingInvitation":
				node.hide()
			&"SaloonSilver",&"BellChasing",&"TrainingStarboard",&"Clothes",&"AmbientOcclusion":
				filigree.append(node)
