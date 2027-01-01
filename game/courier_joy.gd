extends RefCounted
## Performance clock follows the supplied laugh take (17.38s) plus a get-up.
## Rotations are in the courier's own frame. Neither the root nor hitbox moves.
const Form=preload("res://courier_skin.gd")
const END=18.8
const DIP=[[0.,0.],[1.76,0.],[2.14,.54],[3.68,.45],[4.03,.6],[4.47,-.625],[4.7,-.50],[5.14,-.15],[5.75,.025],[6.88,.11],[7.43,-.13],[8.44,-.14],[8.78,.12],[9.52,-.065],[9.99,-.48],[10.47,-.135],[10.85,.49],[12.19,.48],[12.54,.14],[12.79,-.215],[13.09,.03],[13.37,.14],[13.75,-.08],[17.3,-.08],[17.88,-.36],[18.24,-.28],[18.6,.04],[18.8,0.]]
const FALL=[[0.,0.],[13.,0.],[13.27,.34],[13.57,1.],[13.76,.91],[13.99,1.],[17.25,1.],[17.63,.9],[18.1,.16],[18.34,0.]]
const CURL=[[0.,0.],[1.8,0.],[2.24,.33],[3.93,.18],[4.46,1.],[5.25,.065],[6.7,.08],[7.6,.53],[8.38,.45],[8.95,.16],[9.47,.37],[9.97,1.],[10.39,.19],[10.87,.32],[12.1,.28],[12.57,.14],[12.86,.78],[13.1,.22],[17.4,.2],[18.1,1.],[18.58,.01],[18.8,0.]]
const REACH=[[0.,0.],[3.51,0.],[3.97,.8],[4.34,-.62],[4.75,-.49],[5.17,.26],[5.96,.12],[6.94,0.],[7.25,.75],[8.75,.6],[9.2,-.51],[10.,-.49],[11.05,-.17],[12.74,-.19],[13.24,.56],[13.65,-.19]]
static func sample(keys:Array,t:float)->float:
	for i in range(1,keys.size()):
		var a=keys[i-1]
		var b=keys[i]
		if t<=b[0]:return lerpf(a[1],b[1],smoothstep(a[0],b[0],t))
	return keys.back()[1]

static func window(t:float,a:float,b:float,c:float,d:float)->float:
	return smoothstep(a,b,t)*(1.-smoothstep(c,d,t))

static func expression(a,t:float,laugh:float,puff:float):
	if not is_instance_valid(a.grin):
		a.grin=a._skin(a.head,"laugh_face",0,Form.NECK,Form.NECK)
		a.squint=a._skin(a.head,"laugh_eyes",0,Form.NECK,Form.NECK)
	var eyes_closed=laugh>.31 and window(t,8.97,9.06,9.42,9.57)<.5 and t<13.37
	a.squint.visible=eyes_closed
	a.eyes.visible=not eyes_closed
	a.eyes.scale.y=clampf(absf(t-.69)*11.,.09,1.)
	a.grin.visible=laugh>.21
	a.mouth.visible=not a.grin.visible
	a.grin.scale.x=.92+.065*laugh+.025*puff
	a.grin.scale.y=.65+.32*laugh+.048*puff
	a.grin.position.y=.149*(1.-a.grin.scale.y)
	a.grin.position.z=-.038*(1.-a.grin.scale.y)

static func clear(a):
	if is_instance_valid(a.grin):
		a.grin.hide()
		a.squint.hide()
	a.mouth.show()
	a.eyes.show()
	a.arms[0].mesh=Form.new().geometry("arm",-1,a.mesh_detail)
	a.arms[0].material_override.set_shader_parameter("wave_hand",false)
	for arm in a.arms:arm.material_override.set_shader_parameter("ankle",Basis.IDENTITY)

# Project the horizontal rings of the skinned body onto the floor normal.
# This follows the neck joint and keeps the cheek and belly on the ground.
static func _support(a)->float:
	var up=Vector3.UP*(a.rig.basis*a.chest.basis)
	var tilted=up*a.head.basis
	var support=0.
	for row in Form.HEAD_PROFILE:
		var w=1.-smoothstep(158.,226.,row[0])
		var axis=up.lerp(tilted,w)
		var center=Form.to_scene(Vector3(0,row[0],(row[2]+row[3])*.5)-Form.PELVIS)
		var h=axis.dot(center)+(up-axis).dot(a.head.position)
		var width=axis.x*row[1]
		var depth=axis.z*(row[3]-row[2])*.5
		support=maxf(support,Form.S*sqrt(width*width+depth*depth)-h)
	return support+.0015

static func draw(a,t:float):
	if a.last_state!="laugh":a.arms[0].mesh=Form.new().geometry("laugh_arm",-1,a.mesh_detail)
	var grip=window(t,0.,.53,17.52,18.66)
	var laugh=maxf(window(t,1.88,2.1,12.21,12.52),window(t,12.6,12.79,17.38,18.14))
	var chuckle=maxf(window(t,1.84,2.08,4.45,5.03),maxf(window(t,5.26,5.67,11.96,12.5),window(t,13.,13.63,17.16,17.55)))
	var phase=t*TAU*4.48+.54*sin(t*5.78)
	var puff=sin(phase)*chuckle
	var inhale=cos(phase)*chuckle
	var dip=sample(DIP,t)
	var topple=sample(FALL,t)
	var squat=sample(CURL,t)
	var high=window(t,6.87,7.56,8.32,9.01)
	var reach=sample(REACH,t)
	var nod=sin(t*6.2)*.026*grip
	var floor_wiggle=topple*window(t,13.54,14.,17.15,17.6)
	var spread=sin(t*5.3+.32)*floor_wiggle
	var weight=sample([[0.,0.],[13.,0.],[13.29,.125],[13.57,.275],[17.4,.275],[18.26,0.]],t)
	var pos=Vector3(weight,.495-.116*squat+.013*puff,0.)
	pos.y=lerpf(pos.y,.388+.006*spread,topple)
	pos.y+=.115*window(t,13.1,13.31,13.39,13.585)+.082*window(t,17.57,17.86,17.98,18.21)
	var lean=1.712*topple+.015*spread
	a.rig.rotation=Vector3(.18*topple,.047*spread,lean)
	a.chest.rotation=Vector3(dip*.62+.023*puff,grip*(.11*sin(t*1.74)+.17*(1.-smoothstep(1.81,2.33,t))),nod+.018*puff+.039*topple)
	a.head.rotation=Vector3(.42*dip+.05*chuckle+.055*inhale,-.042*grip*sin(t*1.93),.018*puff+.094*spread)
	a.body.material_override.set_shader_parameter("joint",a.head.basis)
	expression(a,t,laugh,puff)
	a.unfold=0.
	a.effort=0.
	a.raise_arm=0.
	a.open_hand=0.
	a.hand_rotation=Quaternion.IDENTITY
	for j in 2:
		var s=j*2-1
		var belly=Vector3(s*(.194+.036*reach+.018*nod+.024*topple),.339+.109*reach+.014*puff+.014*s,-.297-.008*inhale)
		var temple=a.head.position+a.head.basis*Vector3(s*.112,.278,-.131)
		var up=Form.to_scene(Form.elbow(s)-Form.shoulder(s))
		var low=Form.to_scene(Form.palm(s)-Form.elbow(s))
		var point=belly.lerp(temple,high)
		point.x+=s*.22*sin(PI*high)
		point.z-=.12*sin(PI*high)
		var target=a._arm_target(up,low,point-a.arms[j].position,s)
		a.arms[j].quaternion=Quaternion.IDENTITY.slerp(target[0],grip)
		var elbow=Quaternion.IDENTITY.slerp(target[1],grip)
		a.wrists[j]=elbow
		if elbow.w<0.:elbow=-elbow
		var mat=a.arms[j].material_override
		mat.set_shader_parameter("joint",Basis(elbow))
		mat.set_shader_parameter("elbow_turn",Vector4(elbow.x,elbow.y,elbow.z,elbow.w))
		var down=Vector3(s,.37-.86*high,-.12).normalized()
		var palm=Vector3.FORWARD*s
		var span=palm.cross(down).normalized()
		var hand=Basis(down.cross(span),down,span)
		var turn=Basis(a.arms[j].quaternion*elbow).inverse()*hand
		mat.set_shader_parameter("wave_hand",true)
		mat.set_shader_parameter("ankle",Basis(Quaternion.IDENTITY.slerp(turn.get_rotation_quaternion(),grip)))
		mat.set_shader_parameter("greeting",.89*grip)
		var foot=a._ground_leg(Vector3(-.052,Form.S*37.,0.),pos.y,s,0.)
		var kick=sin(phase*.53+s)*.26*floor_wiggle
		var thigh=Quaternion.from_euler(Vector3(.31+s*.13+kick,0.,(.21+kick*.74) if s==1 else -.094))
		var shin=Quaternion(Vector3.RIGHT,-.43+kick)
		var fly=smoothstep(0.,.65,topple)
		a.legs[j].quaternion=foot[0].slerp(thigh,fly)
		a.calves[j]=foot[1].slerp(shin,fly)
		a.ankles[j]=foot[2].slerp(Quaternion.IDENTITY,fly)
		a.legs[j].material_override.set_shader_parameter("joint",Basis(a.calves[j]))
		a.legs[j].material_override.set_shader_parameter("ankle",Basis(a.ankles[j]))
		a.wings[j].hide()
	if topple>.01:pos.y=maxf(pos.y,_support(a))
	pos.y=maxf(pos.y,-minf(a._sole_floor(0,a.rig.basis),a._sole_floor(1,a.rig.basis)))
	a.rig.position=pos
	a._shadow_pose()
