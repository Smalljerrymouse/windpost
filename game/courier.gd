extends Node3D
## Windpost pilot. Built from the player's three-view design. The original
## unadorned suit is always style 0. Every style reuses the same body.
const Form=preload("res://courier_skin.gd")
const Joy=preload("res://courier_joy.gd")
var grin:MeshInstance3D
var squint:MeshInstance3D
const Kit=preload("res://courier_kit.gd")
const Art=preload("res://courier_mesh.gd")
const Ridge=preload("res://ridge.gd")
const GOLD=Color("ffc94f")
const INK=Color("223649")
const MILK=Color("fff3d4")
const RED=Color("ea503c")
const LEATHER=Color("77422c")
const AQUA=Color("65e6cd")
const PLUM=Color("833f6a")
static var accessories={}
var suit=0
var pigment:int=-1

func dye(packed:int):
	if pigment==packed:return
	pigment=packed
	var value=Form.dye_vector(packed)
	body.material_override.set_shader_parameter("pigment",value)
	for i in 2:
		arms[i].material_override.set_shader_parameter("pigment",value)
		legs[i].material_override.set_shader_parameter("pigment",value)

var hat_id=0
var gear_id=0
var mesh_detail=0
var silhouette:MeshInstance3D
static var silhouette_mesh:ArrayMesh
static var shadow_shader:Shader
const LIMB_NAMES=[&"thigh_l",&"shin_l",&"arm_l",&"wrist_l",&"thigh_r",&"shin_r",&"arm_r",&"wrist_r"]
const SHADOW_CODE="""
shader_type spatial;
render_mode unshaded,cull_disabled;
uniform mat4 thigh_l;
uniform mat4 shin_l;
uniform mat4 arm_l;
uniform mat4 wrist_l;
uniform mat4 thigh_r;
uniform mat4 shin_r;
uniform mat4 arm_r;
uniform mat4 wrist_r;
void vertex(){
	int bone=int(floor(COLOR.a*10.+.5));
	vec4 p=vec4(VERTEX,1.);
	if(bone==0){VERTEX=(thigh_l*p).xyz;}
	else if(bone==1){VERTEX=(shin_l*p).xyz;}
	else if(bone==2){VERTEX=(arm_l*p).xyz;}
	else if(bone==3){VERTEX=(wrist_l*p).xyz;}
	else if(bone==4){VERTEX=(thigh_r*p).xyz;}
	else if(bone==5){VERTEX=(shin_r*p).xyz;}
	else if(bone==6){VERTEX=(arm_r*p).xyz;}
	else if(bone==7){VERTEX=(wrist_r*p).xyz;}
}
"""
var native_hat:MeshInstance3D
var custom_hat:MeshInstance3D
var custom_gear:MeshInstance3D
var _pack_slot=0
var _kit_cut=0
var spindle:MeshInstance3D
var accent=Color.WHITE
var rig:Node3D
var chest:Node3D
var body:MeshInstance3D
var head:Node3D
var eyes:MeshInstance3D
var mouth:MeshInstance3D
var arms=[]
var legs=[]
var wrists=[]
var calves=[]
var ankles=[]
var wings=[]
var scarf:Node3D
var look_up:=0.0
var phase:=0.0
var effort:=0.0
var unfold:=0.0
var last_state:=""
var jog:=0.0
var smile:=0.0
var wave_clock:=0.0
var raise_arm:=0.0
var open_hand:=0.0
var hand_rotation:=Quaternion.IDENTITY
var wall_pose=preload("res://courier_climb.gd").new()
var air_pose=preload("res://courier_air.gd").new()
var rope_hands=[Vector3.INF,Vector3.INF]
var held_rope=false
# Left (-X), right (+X). These are the posed skin pivots, not IK goals.
var world_hand_points:Array[Vector3]=[Vector3.INF,Vector3.INF]
var parcel_span=0.
var parcel_push=0.
var world_hand_normals:Array[Vector3]=[Vector3.ZERO,Vector3.ZERO]
var world_foot_points:Array[Vector3]=[Vector3.INF,Vector3.INF]
var world_foot_normals:Array[Vector3]=[Vector3.ZERO,Vector3.ZERO]

func set_rope_line(line):
	if line==null or line.points.size()<3:return
	rope_hands[0]=line.points[-2]
	rope_hands[1]=line.points[-1]

func _rope_hold(j:int):
	var side=j*2-1
	var upper=Form.to_scene(Form.elbow(side)-Form.shoulder(side))
	var lower=Form.to_scene(Form.palm(side)-Form.elbow(side))
	var frame:Transform3D=transform*rig.transform*chest.transform
	var at:Vector3=frame*arms[j].position
	var goal:Vector3=rope_hands[j]+frame.basis.x*(side*.017)
	var q=_arm_target(upper,lower,frame.basis.inverse()*(goal-at),side)
	world_hand_points[j]=at+frame.basis*(q[0]*(upper+q[1]*lower))
	world_hand_normals[j]=frame.basis.x*side
	arms[j].material_override.set_shader_parameter("ankle",Basis(q[0]*q[1]).inverse()*frame.basis.inverse()*basis)
	return q

func set_climb_surface(r,foot:Vector3,tor_id:int=-1,contacts=null):
	wall_pose.prepare(self,r,foot,tor_id,contacts)

func _joint(parent:Node3D,at:Vector3):
	var node=Node3D.new()
	parent.add_child(node)
	node.position=at
	return node

func _skin(parent:Node3D,kind:String,side:int,p:Vector3,center:Vector3,pivot:Vector3=Vector3.ZERO) -> MeshInstance3D:
	var rel=Form.to_scene(pivot-p) if pivot!=Vector3.ZERO else Vector3.ZERO
	var bone=Form.new().create(kind,side,rel)
	parent.add_child(bone)
	bone.position=Form.to_scene(p-center)
	return bone

func _detail(parent:Node3D,id:String,p:Vector3,s:=0):
	var key=str(suit)+id+str(s)
	if not accessories.has(key):
		var m=Art.new()
		call("_draw_"+id,m,s)
		accessories[key]=m.finish()
	var node=MeshInstance3D.new()
	node.mesh=accessories[key]
	node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.name=id+str(s)
	node.position=p
	parent.add_child(node)
	return node

func build(style:int):
	pigment=-1
	air_pose.clear()
	held_rope=false
	rope_hands.fill(Vector3.INF)
	if wall_pose.active:wall_pose.release(self)
	world_hand_points.fill(Vector3.INF)
	world_hand_normals.fill(Vector3.ZERO)
	if is_instance_valid(rig):
		remove_child(rig)
		rig.free()
		for group in [arms,legs,wrists,calves,ankles,wings]: group.clear()
		scarf=null
	hat_id=0
	gear_id=0
	_pack_slot=0
	_kit_cut=0
	mesh_detail=0
	native_hat=null
	custom_hat=null
	custom_gear=null
	spindle=null
	suit=posmod(style,8)
	accent=Color(Ridge.COATS[suit])
	rig=_joint(self,Vector3.UP*Form.S*151)
	rig.name="Pilot"
	chest=_joint(rig,Vector3.ZERO)
	body=_skin(chest,"body",0,Form.PELVIS,Form.PELVIS,Form.NECK)
	_shadow_hull()
	head=_joint(chest,Form.to_scene(Form.NECK-Form.PELVIS))
	eyes=_skin(head,"eyes",0,Form.EYE,Form.NECK)
	mouth=_skin(head,"mouth",0,Form.NECK,Form.NECK)
	for s in [-1,1]:
		arms.append(_skin(chest,"arm",s,Form.shoulder(s),Form.PELVIS,Form.elbow(s)))
		legs.append(_skin(rig,"leg",s,Form.hip(s),Form.PELVIS,Form.knee(s)))
		wrists.append(Quaternion.IDENTITY)
		calves.append(Quaternion.IDENTITY)
		ankles.append(Quaternion.IDENTITY)
		var wing=_detail(chest,"wing",Vector3(0.115*s,0.44,0.269),s)
		wing.visible=false
		wings.append(wing)
	if suit in [1,3,6]:
		_detail(chest,"collar",Vector3(0,0.698,0.053))
		scarf=_detail(chest,"ribbon",Vector3(-0.168,0.696,0.219))
	elif suit==2:
		_detail(chest,"satchel",Vector3(0,0.425,0.296))
	elif suit in [4,5,7]:
		native_hat=_detail(head,"hat",Form.to_scene(Vector3(0,111,425)-Form.NECK))
	phase=0.0
	unfold=0.0
	effort=0.0
	last_state=""
	jog=0.
	smile=0.
	wave_clock=0.
	raise_arm=0.
	open_hand=0.
	hand_rotation=Quaternion.IDENTITY

func _shadow_hull():
	# A single inexpensive silhouette casts the moving body shadow. The
	# articulated high-detail fingers and eyes never enter a shadow pass.
	if not silhouette_mesh:
		var proxy=Art.new()
		var rings=[]
		for r in [[.104,-.036],[.269,.041],[.336,.228],[.329,.392],[.304,.587],[.169,.767],[.139,.941],[.068,1.033]]:
			rings.append(Vector3(r[0],r[1],r[0]*.896))
		proxy.lathe(Vector3.ZERO,rings,[Color.WHITE],10)
		for i in 2:
			var side=2*i-1
			var k=i*4
			var thigh=Form.to_scene(Form.knee(side)-Form.hip(side))
			var shin=Form.to_scene(Form.ankle(side)-Form.knee(side))
			var arm=Form.to_scene(Form.elbow(side)-Form.shoulder(side))
			var hand=Form.to_scene(Vector3(125*side,406,435)-Form.elbow(side))
			proxy.tube(Vector3.ZERO,thigh,.093,Color(1,1,1,k*.1),5,.061)
			proxy.tube(Vector3.ZERO,shin-Vector3.UP*.071,.062,Color(1,1,1,(k+1)*.1),5,.041)
			proxy.tube(Vector3.ZERO,arm,.086,Color(1,1,1,(k+2)*.1),5,.071)
			proxy.tube(Vector3.ZERO,hand,.072,Color(1,1,1,(k+3)*.1),5,.039)
		shadow_shader=Shader.new()
		shadow_shader.code=SHADOW_CODE
		silhouette_mesh=proxy.finish()
	silhouette=MeshInstance3D.new()
	silhouette.name="ShadowHull"
	silhouette.mesh=silhouette_mesh
	silhouette.extra_cull_margin=1.02
	var palette=ShaderMaterial.new()
	palette.shader=shadow_shader
	silhouette.material_override=palette
	silhouette.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	chest.add_child(silhouette)

func _shadow_pose():
	# One surface carries eight bone colours. Its silhouette moves with the
	# actual elbows and knees, including when a teammate waves or reaches out.
	if not silhouette.is_visible_in_tree(): return
	var paint=silhouette.material_override
	var inverse=chest.transform.affine_inverse()
	for i in 2:
		var k=i*4
		var side=2*i-1
		var knee=Form.to_scene(Form.knee(side)-Form.hip(side))
		var elbow=Form.to_scene(Form.elbow(side)-Form.shoulder(side))
		var thigh=inverse*legs[i].transform
		var arm=arms[i].transform
		paint.set_shader_parameter(LIMB_NAMES[k],thigh)
		paint.set_shader_parameter(LIMB_NAMES[k+1],thigh*Transform3D(Basis(calves[i]),knee))
		paint.set_shader_parameter(LIMB_NAMES[k+2],arm)
		paint.set_shader_parameter(LIMB_NAMES[k+3],arm*Transform3D(Basis(wrists[i]),elbow))

# The open left palm is shared by the climbing and celebration poses.
func _arm_shape(i:int)->String:
	if held_rope:return "rope_arm"
	if i==0 and (wall_pose.active or last_state=="laugh"):return "laugh_arm"
	return "arm"

func camera_detail(camera:Camera3D,low:bool):
	# External visibility belongs to Trail. Only cull our own skeleton so a
	# camera moving past a teammate cannot get trapped inside their body.
	if not is_instance_valid(camera) or not is_instance_valid(rig) or not visible: return
	var rel=camera.global_position-global_position
	var radius=.733 if rig.visible else .873
	rig.visible=rel.x*rel.x+rel.z*rel.z>=radius*radius or rel.y>1.936 or rel.y<-.251
	if not rig.visible: return
	var dist2=(rel-Vector3.UP*.881).length_squared()
	silhouette.visible=not low and dist2<441.
	var d=sqrt(dist2)*(1.42 if low else 1.)
	var detail=3 if d>19. else (2 if d>8.9 else (1 if d>3.21 else 0))
	if detail==mesh_detail: return
	if detail<mesh_detail and d>[0.,2.869,7.949,17.11][mesh_detail]: return
	mesh_detail=detail
	body.mesh=Form.new().geometry("body",0,detail)
	eyes.mesh=Form.new().geometry("eyes",0,detail)
	mouth.mesh=Form.new().geometry("mouth",0,detail)
	for i in 2:
		arms[i].mesh=Form.new().geometry(_arm_shape(i),2*i-1,detail)
		legs[i].mesh=Form.new().geometry("leg",2*i-1,detail)

func _new_kit(parent:Node3D,label:String,index:int,p:Vector3):
	var key=label+"_"+str(index)
	if not accessories.has(key):
		var mesh=Kit.new()
		if label=="propeller": mesh.propeller()
		else: mesh.call(label,index)
		accessories[key]=mesh.finish()
	var node=MeshInstance3D.new()
	node.name=key
	node.mesh=accessories[key]
	node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.position=p
	parent.add_child(node)
	return node

func outfit(hat:int,gear:int):
	if not is_instance_valid(rig): return
	hat=clampi(hat,0,Ridge.HATS.size()-1)
	gear=clampi(gear,0,Ridge.GEARS.size()-1)
	if hat==hat_id and gear==gear_id: return
	for item in [custom_hat,custom_gear,spindle]:
		if is_instance_valid(item): item.free()
	custom_hat=null
	custom_gear=null
	spindle=null
	hat_id=hat
	gear_id=gear
	var cap_anchor=Form.to_scene(Vector3(0,111,425)-Form.NECK)
	var bare_flight_cap=suit==5 and gear in [1,3,5,6]
	if is_instance_valid(native_hat): native_hat.visible=hat==0 and not bare_flight_cap
	if hat>0:
		custom_hat=_new_kit(head,"hat",hat,cap_anchor)
		if hat in [1,3,6,7,9,10,11] and gear in [1,3,5,6]:
			# Tilt just the brim above the lens, keeping the rear rim seated.
			custom_hat.position.y+=.014
			custom_hat.rotation.x=(.30 if hat==1 else .15) if gear in [3,5] else .05
		if hat==4: spindle=_new_kit(head,"propeller",1,cap_anchor+Vector3.UP*.157)
	elif bare_flight_cap:
		custom_hat=_detail(head,"hat",cap_anchor,1)
	if gear in [1,3,5,6]:
		custom_gear=_new_kit(head,"gear",gear,Form.to_scene(Form.EYE-Form.NECK))
	elif gear in [2,4]:
		custom_gear=_new_kit(chest,"gear",gear,Vector3(0,.681 if gear==2 else .712,-.204))
	elif gear>=7:
		custom_gear=_new_kit(chest,"gear",gear,Vector3(0,.698,.053))
	_kit_cut=0
	_fit_clothes()

# The shared bag has priority. It must not erase the cosmetic outfit
# when a different player takes it or a rescue moves it to the front.
func fit_pouch(slot:int):
	if slot==_pack_slot or not is_instance_valid(chest):return
	_pack_slot=slot
	_fit_clothes()

func _fit_clothes():
	var over=gear_id in [2,4] or gear_id>=7
	var satchel=chest.get_node_or_null("satchel0")
	if satchel:satchel.visible=_pack_slot==0 and gear_id not in [7,8,9,11]
	var collar=chest.get_node_or_null("collar0")
	if collar:collar.visible=not over
	if is_instance_valid(scarf):
		# Keep the colour of the chosen suit as a short shoulder ribbon.
		scarf.visible=gear_id!=11
		scarf.position=Vector3(-.168,.696,.219)
		scarf.scale=Vector3.ONE
		if gear_id>=7:
			scarf.position=Vector3(-.215,.636,.178)
			if gear_id==8:scarf.position=Vector3(-.225,.61,.178)
			if gear_id==10:scarf.position=Vector3(-.187,.636,.2)
			scarf.scale=Vector3.ONE*.40
	if gear_id not in [7,8,9,11] or not is_instance_valid(custom_gear):return
	var cut=_pack_slot
	if gear_id==8 and cut==1:cut=0
	if unfold>.02 and gear_id in [9,11]:cut=2
	if _kit_cut==cut:return
	_kit_cut=cut
	var key="gear_"+str(gear_id)
	if cut!=0:key+="_cut"+str(cut)
	if not accessories.has(key):
		var item=Kit.new()
		item.gear(gear_id,cut)
		accessories[key]=item.finish()
	custom_gear.mesh=accessories[key]

func _draw_collar(m,_s):
	var colors=[accent.darkened(0.19),accent,accent.lightened(0.08)]
	m.lathe(Vector3.ZERO,[Vector3(0.298,-0.043,0.257),Vector3(0.282,-0.017,0.251),Vector3(0.271,0.017,0.239),Vector3(0.241,0.053,0.222)],colors,24)
	m.lathe(Vector3.ZERO,[Vector3(0.286,-0.016,0.254),Vector3(0.283,-0.006,0.251)],[MILK if suit!=6 else GOLD],24)
	m.egg(Vector3(-0.162,0,0.189),Vector3(0.067,0.048,0.051),accent.darkened(0.14))
	match suit:
		1:
			m.egg(Vector3(0.147,-0.017,-0.211),Vector3(0.039,0.039,0.013),GOLD,12,5,Vector3(0,-0.46,0))
		3:
			for s in [-1,1]:
				m.leaf(Vector3(0,-0.022,-0.255),Vector3(s*0.119,0.061,-0.222),0.038,0.018,Color("a3df54") if s>0 else Color("74c954"))
			m.egg(Vector3(0,-0.012,-0.259),Vector3.ONE*0.023,GOLD)
		6:
			for i in 8:
				var a=i*PI/4
				var z=0.228*cos(a)
				m.egg(Vector3(0.25*sin(a),0.034,z),Vector3.ONE*0.012,GOLD,7,4)
			for side in [-1,1]: _star(m,Vector3(0,0.0,side*0.259),0.073,GOLD)

func _draw_ribbon(m,_s):
	var strip=[Vector3.ZERO,Vector3(-0.073,-0.033,0.113),Vector3(-0.124,-0.063,0.254),Vector3(-0.201,-0.044,0.365),Vector3(-0.257,-0.07,0.434)]
	var v=Vector3(0.049,0.006,0.027)
	for i in range(1,strip.size()):
		var p=strip[i-1]
		var q=strip[i]
		var c=accent if i!=3 else (GOLD if suit==6 else MILK)
		m.quad(p-v,p+v,q+v,q-v,c)
		m.tube(p,q,0.018,c,6)
		m.tube(p-v,q-v,0.007,c,6)
		m.tube(p+v,q+v,0.007,c,6)
	m.tri(strip[-1]-v,strip[-1],strip[-1]-v+Vector3(-0.054,-0.012,0.07),accent)
	m.tri(strip[-1],strip[-1]+v,strip[-1]+v+Vector3(-0.025,-0.013,0.086),accent)

func _draw_satchel(m,_s):
	m.box(Vector3.ZERO,Vector3(0.207,0.154,0.086),accent.darkened(0.21),Vector3.ZERO,0.25)
	m.box(Vector3(0,0.038,0.071),Vector3(0.212,0.116,0.039),accent)
	m.box(Vector3(0,0.053,0.109),Vector3(0.147,0.073,0.012),MILK)
	for s in [-1,1]:
		m.tube(Vector3(s*0.135,0.113,0.123),Vector3(0,0.042,0.124),0.006,LEATHER,6)
		m.box(Vector3(s*0.172,-0.015,0.101),Vector3(0.016,0.085,0.018),LEATHER)
		m.box(Vector3(s*0.172,-0.069,0.116),Vector3(0.022,0.023,0.01),GOLD)
		var knots=[Vector3(0.147*s,0.093,-0.031),Vector3(0.194*s,0.207,-0.082),Vector3(0.213*s,0.266,-0.156),Vector3(0.218*s,0.295,-0.242),Vector3(0.213*s,0.261,-0.343),Vector3(0.203*s,0.219,-0.402),Vector3(0.211*s,0.185,-0.437),Vector3(0.244*s,0.132,-0.427),Vector3(0.278*s,0.089,-0.376),Vector3(0.305*s,0.043,-0.275),Vector3(0.271*s,0.043,-0.176),Vector3(0.179*s,0.031,-0.037)]
		for i in range(1,knots.size()): m.tube(knots[i-1],knots[i],0.021,accent,9)
		m.box(Vector3(s*0.212,0.188,-0.442),Vector3(0.026,0.024,0.015),GOLD,Vector3(0,-s*0.51,s*0.17))
	m.tube(Vector3(0,0.04,0.117),Vector3(0,0.04,0.138),0.027,RED,10)

func _star(m,p:Vector3,r:float,c:Color):
	for i in 10:
		var a=TAU*i/10
		var b=TAU*(i+1)/10
		var x=Vector3(sin(a),cos(a),0)*(r if i%2==0 else r*0.46)
		var y=Vector3(sin(b),cos(b),0)*(r if i%2!=0 else r*0.46)
		m.tri(p+Vector3(0,0,-0.008*signf(p.z)),p+x,p+y,c)

func _draw_hat(m,_s):
	if suit==4:
		m.lathe(Vector3.ZERO,[Vector3(0.139,-0.011,0.144),Vector3(0.137,0.01,0.14)],[Color("66994b")],24)
		for i in 9:
			var a=i*TAU/9
			var out=Vector3(sin(a),0,-cos(a))
			var tangent=Vector3(cos(a),0,sin(a))
			var p=out*0.136
			for j in 5:
				var b=j*TAU/5
				var delta=(Vector3.UP*cos(b)+tangent*sin(b))*0.019
				m.egg(p+delta,Vector3.ONE*0.015,MILK if i%2 else Color("fff9e2"),6,4)
			m.egg(p+out*0.014,Vector3.ONE*0.015,GOLD,8,4)
	elif suit==5:
		m.lathe(Vector3.ZERO,[Vector3(0.149,-0.024,0.151),Vector3(0.145,0.004,0.152),Vector3(0.122,0.044,0.121),Vector3(0.08,0.066,0.085),Vector3(0.014,0.078,0.017)],[LEATHER,accent,accent,accent.lightened(0.09)],18)
		for s in [-1,1]:
			var p=Vector3(0.053*s,0.021,-0.133)
			m.egg(Vector3(0.147*s,-0.048,0.016),Vector3(0.03,0.079,0.052),LEATHER,9,6)
			m.egg(Vector3(0.168*s,-0.057,0.007),Vector3(0.012,0.041,0.033),GOLD,10,5)
			if _s==1: continue
			var out=Vector3(s*0.254,0.31,-0.916)
			m.tube(p-out*0.006,p+out*0.013,0.055,GOLD,12,0.05)
			m.tube(p+out*0.013,p+out*0.02,0.041,INK,12)
			m.egg(p+out*0.021,Vector3(0.036,0.036,0.01),Color("42bdcd"),10,5,Vector3(0.3,-s*0.28,0))
			m.egg(p+out*0.033+Vector3(0,0.011,0),Vector3(0.021,0.006,0.006),MILK,7,4,Vector3(0.3,-s*0.28,0.56))
	else:
		m.lathe(Vector3.ZERO,[Vector3(0.151,-0.022,0.151),Vector3(0.144,-0.009,0.148),Vector3(0.135,0.013,0.142)],[GOLD,accent],22)
		for s in [-1,1]:
			for i in 3:
				var p=Vector3(s*0.126,-0.015,0)
				var end=Vector3(s*(0.198+0.014*i),0.115-i*0.068,0.114+0.022*i)
				m.leaf(p,end,0.031,0.022,[AQUA,MILK,Color("c894ef")][i])
		_star(m,Vector3(0,0.019,-0.151),0.044,GOLD)

func _draw_wing(m,s):
	var root=Vector3.ZERO
	var tip=Vector3(1.22*s,0.55,-0.17)
	var far=Vector3(1.33*s,0.34,0.73)
	var low=Vector3(0.67*s,0.12,0.74)
	var inner=Vector3(0.15*s,-0.083,0.475)
	var middle=Vector3(0.78*s,0.34,0.258)
	var sail=[RED,accent,accent,accent,Color("f79479"),Color("e17338"),accent,accent][suit]
	m.tri(root,tip,middle,sail.lightened(0.15))
	m.tri(tip,far,middle,AQUA if suit!=6 else GOLD)
	m.tri(root,middle,inner,MILK)
	m.tri(middle,far,low,MILK)
	m.tri(middle,low,inner,sail)
	for p in [tip,far,inner]: m.tube(root,p,0.018,LEATHER,6,0.013)
	for p in [[tip,far],[far,low],[low,inner]]: m.tube(p[0],p[1],0.016,GOLD,6)
	m.tube(root,middle,0.027,GOLD,6,0.012)
	m.leaf(far,far+Vector3(0.022*s,-0.071,0.24),0.033,0.018,sail)

func _grip(side:int,amount:float,reaching:float,rope:bool):
	# The fingers track a point on the face of the wall. A free elbow swings
	# outward so the avatar never appears to reach through its own body.
	var upper=Form.to_scene(Form.elbow(side)-Form.shoulder(side))
	var lower=Form.to_scene(Vector3(119*side,399,453)-Form.elbow(side))
	var hand_pos=Vector3(side*(0.185 if rope else 0.389),0.154+amount*0.287,-0.332+reaching*0.097)
	return _arm_target(upper,lower,hand_pos,side)

func _arm_target(upper:Vector3,lower:Vector3,hand_pos:Vector3,side:int):
	var reach=clampf(hand_pos.length(),0.13,upper.length()+lower.length()-0.005)
	var dir=hand_pos.normalized()
	var upper_len=upper.length_squared()
	var lower_len=lower.length_squared()
	var u=(upper_len-lower_len+reach*reach)/(2*reach)
	var h=sqrt(maxf(0.0,upper_len-u*u))
	var pole=Vector3(0.91*side,-0.26,0.24)
	var elbow=dir*u+pole.slide(dir).normalized()*h
	var qa=Quaternion(upper.normalized(),elbow.normalized())
	var qb=Quaternion(lower.normalized(),qa.inverse()*(dir*reach-elbow).normalized())
	return [qa,qb]

func _rescue(side:int,pulled:bool,bob:float):
	var upper=Form.to_scene(Form.elbow(side)-Form.shoulder(side))
	var lower=Form.to_scene(Vector3(119*side,399,453)-Form.elbow(side))
	var delta:Vector3
	if pulled:
		delta=Vector3(-side*.052,.55+side*.033*bob,-.22)
	else:
		delta=Vector3(-side*.165,-.408+side*.042*bob,-.42)
	return _arm_target(upper,lower,chest.basis.inverse()*delta,side)

func _foot_plant(side:int,step:float,lift:float):
	# Hip, knee and ankle share one continuous skin. Solve the knee with an
	# outward pole and counterrotate the long toes to meet the wall.
	var upper=Form.to_scene(Form.knee(side)-Form.hip(side))
	var lower=Form.to_scene(Form.ankle(side)-Form.knee(side))
	var target=Vector3(0.088*side,-0.274-0.086*step,-0.059+0.067*lift)
	var dir=target.normalized()
	var reach=target.length()
	var u=(upper.length_squared()-lower.length_squared()+reach*reach)/(2*reach)
	var h=sqrt(maxf(0.0,upper.length_squared()-u*u))
	var knee=dir*u+Vector3(0.87*side,0.31,-0.79).slide(dir).normalized()*h
	var qa=Quaternion(upper.normalized(),knee.normalized())
	var qb=Quaternion(lower.normalized(),qa.inverse()*(target-knee).normalized())
	var qc=(qa*qb).inverse()*Quaternion.from_euler(Vector3(-0.016-0.13*lift,0,0.061*side))
	return [qa,qb,qc]

func _brace(side:int):
	var upper=Form.to_scene(Form.knee(side)-Form.hip(side))
	var lower=Form.to_scene(Form.ankle(side)-Form.knee(side))
	var target=Vector3(.08*side,-.288,.144+.068*side)
	var dir=target.normalized()
	var reach=target.length()
	var u=(upper.length_squared()-lower.length_squared()+reach*reach)/(2.*reach)
	var h=sqrt(maxf(.0,upper.length_squared()-u*u))
	var joint=dir*u+Vector3(.277*side,.011,-.943).slide(dir).normalized()*h
	var thigh=Quaternion(upper.normalized(),joint.normalized())
	var shin=Quaternion(lower.normalized(),thigh.inverse()*(target-joint).normalized())
	return [thigh,shin,(thigh*shin).inverse()]

# Apply after smoothing. On a fast heel strike the interpolated ankle can
# otherwise carry the toe below the support plane even if both keys are safe.
func _sole_floor(i:int,frame:=Basis.IDENTITY)->float:
	var s=i*2-1
	var top=frame*legs[i].basis
	var lower=top*Basis(calves[i])
	var toe=lower*Basis(ankles[i])
	var knee=frame*legs[i].position+top*Form.to_scene(Form.knee(s)-Form.hip(s))
	var ankle=knee+lower*Form.to_scene(Form.ankle(s)-Form.knee(s))
	if frame!=Basis.IDENTITY:
		var bound=INF
		for tip in [Vector3(-8*s,-36,-6),Vector3(26*s,-37,-49),Vector3(34*s,-35,-61),Vector3(47*s,-36,-39),Vector3(52*s,-31,-42),Vector3(31*s,-23,-48)]:
			bound=minf(bound,(ankle+toe*(tip*Form.S)).y)
		return bound-.0072
	var y=ankle.y
	var yx=toe.x.y*s
	var yy=toe.y.y
	var yz=toe.z.y
	var heel=minf(-9.*yx-36.*yy+12.*yz,-7.*yx-37.*yy+7.*yz)
	var sole=minf(27.*yx-37.*yy-51.*yz,34.*yx-35.*yy-60.*yz)
	sole=minf(sole,46.*yx-36.*yy-39.*yz)
	return y+(minf(heel,sole)-.90)*Form.S

# One cycle from heel strike to the next strike of the same foot.
# Forward reach and sole clearance in metres, then toe pitch in radians.
# The planted leg rolls from heel to toes. The run has two short flight phases.
const STROLL=[
	Vector3(.153,0,.253), Vector3(.110,0,.106), Vector3(.061,0,0), Vector3(.009,0,0),
	Vector3(-.044,0,0), Vector3(-.098,0,0), Vector3(-.150,0,-.039), Vector3(-.208,0,-.205),
	Vector3(-.254,0,-.396), Vector3(-.268,0,-.587), Vector3(-.245,.012,-.692), Vector3(-.196,.021,-.609),
	Vector3(-.121,.030,-.395), Vector3(-.018,.046,-.125), Vector3(.071,.042,.115), Vector3(.134,.024,.266)]
const TROT=[
	Vector3(.178,0,.322), Vector3(.101,0,.084), Vector3(.014,0,0), Vector3(-.082,0,-.048),
	Vector3(-.173,0,-.198), Vector3(-.250,0,-.471), Vector3(-.294,.055,-.71), Vector3(-.318,.087,-.907),
	Vector3(-.328,.089,-1.145), Vector3(-.307,.097,-1.285), Vector3(-.265,.091,-1.19), Vector3(-.192,.071,-.924),
	Vector3(-.091,.057,-.525), Vector3(.025,.072,-.156), Vector3(.129,.075,.09), Vector3(.183,.040,.302)]

func _plant_goal(t:float,run:float,amount:float)->Vector3:
	var frame=fposmod(t,TAU)*(16./TAU)
	var i=int(frame)%16
	var j=(i+1)%16
	var a:Vector3=STROLL[i].lerp(TROT[i],run)
	var b:Vector3=STROLL[j].lerp(TROT[j],run)
	var step=Vector3(-20.*Form.S,0,0).lerp(a.lerp(b,frame-int(frame)),amount)
	var c=cos(step.z)
	var sn=sin(step.z)
	# Lowest of heel, ball, and tip. All are relative to the ankle.
	var depth=maxf(maxf(35.*c+14.*sn,37.*c-45.*sn),maxf(36.*c-65.*sn,32.*c-70.*sn))
	step.y+=Form.S*depth
	return step

func _ground_leg(goal:Vector3,height:float,side:int,pace:float)->Array:
	# Sagittal two-bone IK. Keep both bone lengths even on the airborne leg.
	var a=Form.S*sqrt(63.*63.+11.*11.)
	var b=Form.S*sqrt(52.*52.+9.*9.)
	var down=height+Form.S-goal.y
	var d=clampf(sqrt(down*down+goal.x*goal.x),absf(a-b)+.0001,a+b-.0001)
	var base=atan2(goal.x,down)
	var top=base+acos(clampf((a*a+d*d-b*b)/(2.*a*d),-1.,1.))+atan2(11.,63.)
	var shin=base-acos(clampf((b*b+d*d-a*a)/(2.*b*d),-1.,1.))+atan2(9.,52.)
	var curl=smoothstep(.04,1.18,-goal.z)
	var gather=Quaternion(Vector3.BACK,-side*pace*(.123+.132*curl))
	var foot=Quaternion(Vector3.RIGHT,goal.z)*Quaternion(Vector3.UP,side*pace*(.293+.221*curl))
	return [gather*Quaternion(Vector3.RIGHT,top),Quaternion(Vector3.RIGHT,shin-top),Quaternion(Vector3.RIGHT,-shin)*gather.inverse()*foot]

func _swing(side:int,t:float,run:float,amount:float,hello:=false)->Array:
	# The elbow leads the wrist. The returning arm brushes the flank,
	# the advancing hand comes inward across the belly.
	var swing=-cos(t+.37)
	var pump=pow(clampf(.5-.5*cos(t+.13),0.,1.),1.6)
	var high=Vector3(.38*side,-.86-.018*swing,.59*swing).lerp(Vector3(.51*side,-.68-.05*swing,.69*swing-.06),run)
	var low=Vector3(-.25*side*pump,-1.+.77*pump,.28+.64*swing).lerp(Vector3(-.61*side*pump,-.90+1.12*pump,.58+.25*swing),run)
	if hello:
		high=Vector3(.52*side,-.656,.53)
		low=Vector3(-.58*side,.063,.812)
	var upper=Form.to_scene(Form.elbow(side)-Form.shoulder(side))
	var lower=Form.to_scene(Form.palm(side)-Form.elbow(side))
	var qa=Quaternion(upper.normalized(),Vector3(high.x,high.y,-high.z).normalized())
	var qb=Quaternion(lower.normalized(),qa.inverse()*Vector3(low.x,low.y,-low.z).normalized())
	return [Quaternion.IDENTITY.slerp(qa,amount),Quaternion.IDENTITY.slerp(qb,amount)]

# A local cue lets teammates answer each other at different times. Both
# bones move on fixed-length arcs. Let the wrist finish each turn last.
func _salute_arc(rest:Vector3, angle:float, depth:float, twist:float, k:float) -> Quaternion:
	var a=atan2(rest.y,rest.x)
	var b=asin(clampf(-rest.normalized().z,-1.0,1.0))
	var e=lerpf(a,deg_to_rad(angle),k)
	var pitch=Quaternion(Vector3(-sin(e),cos(e),0.),k*(depth-b))
	return (pitch*Quaternion(Vector3.BACK,e-a)*Quaternion(rest.normalized(),deg_to_rad(twist)*k)).normalized()

func _salute() -> Array:
	var top=Form.to_scene(Form.elbow(1)-Form.shoulder(1))
	var lower=Form.to_scene(Form.palm(1)-Form.elbow(1))
	var k=smoothstep(.0,1.0,raise_arm)
	var hand=smoothstep(.062,1.,raise_arm)
	# The front and rear views show the same right hand. The wrist goes
	# from outside to inside and back in about 14 frames at 24 Hz.
	var phase_angle=(wave_clock-.608)*TAU*(24./14.)
	var rock=cos(phase_angle)
	var lead=cos(phase_angle+.42)
	var tip=cos(phase_angle-.45)
	var qa=_salute_arc(top,12.1-4.2*lead,.62+.076*rock+.18*(1.-k),33.,k)
	var angle=87.8+17.5*rock
	var depth=.485+.03*lead
	var qb=_salute_arc(lower,angle,depth+.99*(1.-hand),79.,hand)
	var e=deg_to_rad(87.+12.6*rock+8.2*tip)
	var b=.025+.08*tip
	var along=Vector3(cos(e)*cos(b),sin(e)*cos(b),-sin(b))
	var across=Vector3(-sin(e),cos(e),0.)
	var face=Basis(across.cross(-along),-along,-across).get_rotation_quaternion()
	var hinge=_salute_arc(lower,angle,depth,79.,1.)
	var palm=Quaternion.IDENTITY.slerp(hinge.inverse()*face,hand)
	return [qa,(qa.inverse()*qb).normalized(),palm.normalized()]

func animate(dt:float,state:String,speed:float,vertical:float,clock:float):
	if not is_instance_valid(rig): return
	air_pose.advance(self,dt,state,speed,vertical)
	if held_rope:
		world_hand_points.fill(Vector3.INF)
		world_hand_normals.fill(Vector3.ZERO)
	if last_state=="laugh" and state!="laugh":
		Joy.clear(self)
		for arm in arms:arm.material_override.set_shader_parameter("greeting",0.)
		last_state=""
	var has_handles=state=="rope" and rope_hands[0].is_finite() and rope_hands[1].is_finite()
	if held_rope!=has_handles:
		for i in 2:
			arms[i].material_override.set_shader_parameter("line_grip",has_handles)
			arms[i].material_override.set_shader_parameter("ankle",Basis.IDENTITY)
	var on_rock=state=="climb" and wall_pose.pending
	var switch_grip=wall_pose.active!=on_rock or held_rope!=has_handles
	held_rope=has_handles
	if not held_rope:rope_hands.fill(Vector3.INF)
	wall_pose.pending=false
	if wall_pose.active and not on_rock:wall_pose.release(self)
	wall_pose.active=on_rock
	if switch_grip:
		for i in 2:
			arms[i].mesh=Form.new().geometry(_arm_shape(i),i*2-1,mesh_detail)
			arms[i].material_override.set_shader_parameter("braced",on_rock)
	if state=="laugh":
		Joy.draw(self,clock)
		last_state="laugh"
		return
	var snap=last_state.is_empty()
	var blend=1.0 if snap else 1.0-exp(-18.0*dt)
	var smooth=1.0 if snap else 1.0-exp(-11.0*dt)
	var wave_pose=[]
	if state=="wave":
		if last_state!="wave" and raise_arm<.01: wave_clock=0.
		wave_clock+=dt
		raise_arm=minf(1.,raise_arm+dt/.412)
	elif state=="idle":
		wave_clock+=dt if raise_arm>0. else 0.
		raise_arm=maxf(0.,raise_arm-dt/.47)
	else:
		raise_arm=0.
	if raise_arm>0.:
		wave_pose=_salute()
	if raise_arm>0. or open_hand>0. or hand_rotation!=Quaternion.IDENTITY:
		var goal:Quaternion=Quaternion.IDENTITY if wave_pose.is_empty() else wave_pose[2]
		hand_rotation=hand_rotation.slerp(goal,blend).normalized()
		open_hand=lerpf(open_hand,smoothstep(.17,.87,raise_arm),blend)
		if raise_arm==0. and open_hand<.001:
			open_hand=0.
			hand_rotation=Quaternion.IDENTITY
		arms[1].material_override.set_shader_parameter("greeting",open_hand)
		arms[1].material_override.set_shader_parameter("ankle",Basis(hand_rotation))
	var entering=last_state!="run" and last_state!="carry"
	last_state=state
	var climb=state=="climb" or state=="rope"
	var walk=state=="run" or state=="carry"
	var rate=maxf(speed,absf(vertical)) if climb else speed
	var power=clampf(rate/4.3,0,1) if walk or climb else 0.
	if state=="rope":power=.88*clampf(rate/2.8,0.,1.)
	effort=lerpf(effort,power,blend)
	var cadence=effort*14.6 if climb else 2.5
	var pace=clampf(rate/1.82,0.,1.) if walk else 0.
	var fast=smoothstep(2.34,3.98,rate) if walk else 0.
	jog=lerpf(jog,fast,1. if entering else 1.-exp(-10.*dt))
	if walk:
		if entering: phase=.227*TAU
		# Keep a shared phase as the thumb passes from walk to jog.
		cadence=TAU*lerpf(24./25.,24./16.,jog)*lerpf(.55,1.,pace)
		blend=1.0 if snap else 1.-exp(-37.0*dt)
	phase=fmod(phase+cadence*dt,TAU)
	var breathing=clock*2.34+0.52*suit
	var bob=sin(breathing)
	var kick=smoothstep(.02,.88,effort) if state=="rope" else 1.
	var stride=sin(phase)*kick
	var lift=absf(cos(phase))
	var pelvis=Vector3(0,Form.S*151,0)
	var goals=[]
	var lean=Vector3.ZERO
	var pose=Vector3.ZERO
	var tilt=Vector3(0.019*bob,0.0,0.012*sin(0.87*breathing))
	match state:
		"idle":
			tilt.y=0.046*sin(breathing*0.65)
			pose.x=-0.006*bob
		"run","carry":
			var shift=sin(phase+.21)
			var swing=cos(phase+.20)
			var spring=cos(2.*phase-1.52)
			pelvis.x=shift*lerpf(.033,.022,jog)*pace
			pelvis.y=lerpf(pelvis.y,lerpf(.478-.019*spring,.483-.053*spring,jog),pace)
			for i in 2:
				var goal=_plant_goal(phase+(PI if i==0 else 0.),jog,pace)
				goals.append(goal)
				var limit=Form.S*116.55
				pelvis.y=minf(pelvis.y,goal.y-Form.S+sqrt(maxf(0.,limit*limit-goal.x*goal.x)))
			pose.x=(-.021-jog*.118+.021*jog*spring)*pace
			pose.y=-swing*lerpf(.077,.137,jog)*pace
			pose.z=-shift*lerpf(.027,.022,jog)*pace
			tilt.x=-.91*pose.x+.011*spring*pace
			tilt.y=-.83*pose.y
			tilt.z=-.35*pose.z
			if state=="carry":
				pose.x-=0.206
				tilt.x+=0.188
		"climb","rope":
			pose.x=0.034
			pose.y=-0.039*stride
			pose.z=-0.084*stride
			pelvis.z=0.012
			pelvis.y+=0.04*lift*effort
			tilt.x=0.342+cos(phase*2)*0.043*kick
			tilt.y=0.175*stride
		"jump","fall":
			pose.x=clampf(-0.019*vertical,-0.183,0.185)
			pose.z=0.043*sin(2.1*breathing)
			tilt.x=clampf(0.039*vertical,-0.24,0.32)
			pelvis.y+=0.076
		"glide":
			lean.x=-0.41
			lean.z=0.068*sin(clock*2.05)
			pose.x=-0.617+0.036*bob
			pelvis.y+=0.12
			tilt.x=0.693
		"down":
			pelvis.y=0.287+0.003*bob
			pelvis.z=0.197
			lean.x=-1.366
			pose.x=-0.134
			tilt.x=-0.18
			tilt.y=0.532
		"sit":
			pelvis.y=0.232
			pose.x=-0.169
			tilt.x=-0.163
		"reach":
			pelvis.y-=.093
			pelvis.z-=.109
			pose.x=-.78+.039*bob
			pose.z=.041*bob
			tilt.x=.137
			tilt.y=-.06*bob
		"pulled":
			pose.x=-.016
			pose.y=.147*bob
			tilt.x=.446
			tilt.y=.078*bob
			pelvis.y+=.107
		"cheer":
			var hop=absf(sin(clock*5.43))
			pelvis.y+=0.267*hop
			pose.z=0.076*sin(clock*5.43)
			tilt.x=0.126
			tilt.z=0.193*cos(clock*5.43)
	if not wave_pose.is_empty():
		var greeting=smoothstep(0.,1.,raise_arm)
		var nod=cos((wave_clock-.608)*TAU*(24./14.))
		pose.z=(.044+.005*nod)*greeting
		pose.y=-.026*greeting
		tilt.z=(.092+.019*nod)*greeting
		tilt.y=.037*greeting
		tilt.x+=.022*nod*greeting
	if state in ["idle","run","carry"]: tilt.x+=0.421*clampf(look_up,0,1)
	if air_pose.active:
		var load_pose=1.-smoothstep(.21,.34,air_pose.age) if air_pose.landing else 1.
		pelvis.y-=air_pose.compression
		pose.x=lerpf(pose.x,air_pose.pitch,load_pose)
		pose.z=lerpf(pose.z,air_pose.roll,load_pose)
		tilt.x+=clampf(-.048*air_pose.omega.x,-.21,.21)*load_pose
	rig.quaternion=rig.quaternion.slerp(Quaternion.from_euler(lean),blend).normalized()
	if on_rock:wall_pose.place(self,pelvis.y,dt)
	elif held_rope:
		var handle:Vector3=(rope_hands[0]+rope_hands[1])*.5
		rig.position=transform.affine_inverse()*handle+Vector3(0.,-.67,.273)
		rig.quaternion=Quaternion.IDENTITY
	chest.rotation=chest.rotation.lerp(pose,blend)
	head.rotation=head.rotation.lerp(tilt,smooth)
	body.material_override.set_shader_parameter("joint",head.basis)
	var blink=clampf(absf(fposmod(clock+0.19*suit,4.94)-2.76)*14.3,0.1,1)
	if not wave_pose.is_empty(): blink=clampf(absf(wave_clock-.231)*12.8,.07,1.)
	var expression=maxf(smoothstep(.25,.95,raise_arm),jog*pace*.86)
	if absf(smile-expression)>.0001:
		smile=lerpf(smile,expression,blend)
		if absf(smile-expression)<.001: smile=expression
		mouth.material_override.set_shader_parameter("smile",smile)
	eyes.scale.y=0.116 if state in ["down","sit"] else blink
	var sail=state=="glide"
	var open=unfold>.02
	unfold=lerpf(unfold,1.0 if sail else 0.0,1.0 if snap else 1.0-exp(-16.0*dt))
	if open!=(unfold>.02) and gear_id in [9,11]:_fit_clothes()
	if is_instance_valid(spindle):
		spindle.rotation.y=fmod(spindle.rotation.y+dt*(3.63+effort*13.2),TAU)
	if is_instance_valid(scarf):
		scarf.rotation=Vector3(0.152*bob-0.102*effort+0.094*cos(phase*1.57),0.085*bob,0.167*sin(phase*1.73))
	for j in 2:
		var s=j*2-1
		var step=s*stride
		var arm=Vector3(-0.012*bob,0,0.013*s*bob)
		var elbow=Vector3.ZERO
		var thigh=Vector3.ZERO
		var shin=Vector3.ZERO
		match state:
			"carry":
				arm.x=-0.96
				arm.z=0.101*s
				elbow.x=-0.277
			"jump","fall":
				arm.z=s*(0.973+0.163*bob+(0.49 if state=="fall" else 0))
				arm.x=-0.217*s
				elbow.z=0.143*s
				thigh.x=0.614*s+0.088*bob
				shin.x=-0.578
			"glide":
				thigh=Vector3(-0.626,-0.09*s,0.134*s)
				shin.x=-0.42-0.13*sin(breathing+s)
				arm=Vector3(-0.1,0,1.175*s)
				elbow=Vector3(-0.32,0,-0.138*s)
			"down":
				arm=Vector3(-0.238,0,1.314*s)
				elbow.x=0.34
				shin.x=-0.148
				thigh.z=0.133*s
			"sit":
				arm=Vector3(1.231,0,0.162*s)
				elbow.x=-0.136
				thigh=Vector3(1.292,0,0.418*s)
				shin.x=-0.891
			"pulled":
				thigh.x=.224+s*.352*sin(clock*5.38)
				thigh.z=.154*s
				shin.x=-.763-.15*bob
			"cheer":
				arm=Vector3(0.131,0,s*(2.085+0.12*bob))
				elbow.z=0.29*s
				thigh.z=0.192*s
				shin.x=-0.361
		var targets
		if on_rock:targets=wall_pose.arm(self,j,step)
		elif held_rope:targets=_rope_hold(j)
		elif climb:targets=_grip(s,step,maxf(0,cos(phase)*s),state=="rope")
		else:targets=[Quaternion.from_euler(arm),Quaternion.from_euler(elbow)]
		if state in ["reach","pulled"]: targets=_rescue(s,state=="pulled",bob)
		var t=phase+(PI if s==-1 else 0.)
		if state=="run": targets=_swing(s,t,jog,pace)
		if not wave_pose.is_empty():
			targets=wave_pose if s==1 else _swing(s,0.,0.,smoothstep(.05,.99,raise_arm),true)
		if parcel_span>0. and state in ["idle","run"] and not air_pose.active:
			var origin=Form.shoulder(s)
			var upper=Form.to_scene(Form.elbow(s)-origin)
			var lower=Form.to_scene(Form.palm(s)-Form.elbow(s))
			var hold=Vector3(s*(parcel_span-.275),-.09+parcel_push*.27,-.491-.06*parcel_push)
			targets=_arm_target(upper,lower,chest.basis.inverse()*hold,s)
		var recovery=minf(blend,1.-exp(-14.*dt)) if open_hand>.01 and wave_pose.is_empty() else blend
		if air_pose.active:
			targets=air_pose.arms[j].step(air_pose.steps,targets,air_pose.push,air_pose.landing)
		if on_rock or held_rope or air_pose.active:recovery=1.
		arms[j].quaternion=arms[j].quaternion.slerp(targets[0],recovery).normalized()
		wrists[j]=wrists[j].slerp(targets[1],recovery).normalized()
		arms[j].material_override.set_shader_parameter("joint",Basis(wrists[j]))
		if s==1 and open_hand>0.:
			var turn:Quaternion=wrists[j]
			if turn.w<0.:turn=-turn
			arms[j].material_override.set_shader_parameter("elbow_turn",Vector4(turn.x,turn.y,turn.z,turn.w))
		var foot
		if on_rock:foot=wall_pose.leg(self,j,step)
		elif climb:foot=_foot_plant(s,step,maxf(0.0,-cos(phase)*s)*kick)
		else:foot=[Quaternion.from_euler(thigh),Quaternion.from_euler(shin),Quaternion.IDENTITY]
		if walk: foot=_ground_leg(goals[j],pelvis.y,s,pace)
		if state=="reach": foot=_brace(s)
		if air_pose.active:
			if not air_pose.landing:foot=air_pose.legs[j].step(air_pose.steps,foot,air_pose.push*.56,false)
			elif not walk:foot=_ground_leg(Vector3(0.,.125,0.),pelvis.y,s,0.)
		var seat=1. if on_rock or air_pose.active else blend
		legs[j].quaternion=legs[j].quaternion.slerp(foot[0],seat).normalized()
		calves[j]=calves[j].slerp(foot[1],seat).normalized()
		ankles[j]=ankles[j].slerp(foot[2],seat).normalized()
		legs[j].material_override.set_shader_parameter("ankle",Basis(ankles[j]))
		legs[j].material_override.set_shader_parameter("joint",Basis(calves[j]))
		wings[j].visible=unfold>0.02
		if wings[j].visible:
			wings[j].scale=Vector3.ONE*maxf(0.02,unfold)
			wings[j].rotation.x=1.28+0.031*sin(clock*4.1)
			wings[j].rotation.z=s*(0.062*sin(clock*4.1)-0.83*(1.0-unfold))
	if held_rope:rope_hands.fill(Vector3.INF)
	elif not on_rock:rig.position=rig.position.lerp(pelvis,1. if air_pose.landing else blend)
	if walk or air_pose.landing:
		rig.position.y=maxf(rig.position.y,-minf(_sole_floor(0),_sole_floor(1)))
	_shadow_pose()

