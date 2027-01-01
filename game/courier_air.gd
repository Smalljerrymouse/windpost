extends RefCounted
## Short-lived active ragdoll. Pilot owns the collision root and the impact
## velocity. Each of the four chains carries its own hinge and tip momentum.
## The elbow/knee and distal bone cannot stretch, even on a long render frame.
const Form=preload("res://courier_skin.gd")
const H=1./120.

class Chain:
	var upper:Vector3
	var lower:Vector3
	var hinge:Vector3
	var tip:Vector3
	var v_hinge=Vector3.ZERO
	var v_tip=Vector3.ZERO
	var side:int
	var is_arm:bool
	var maximum:float

	func _init(s:int,arm:bool):
		side=s
		is_arm=arm
		upper=Form.to_scene(Form.elbow(s)-Form.shoulder(s) if arm else Form.knee(s)-Form.hip(s))
		lower=Form.to_scene(Form.palm(s)-Form.elbow(s) if arm else Form.ankle(s)-Form.knee(s))
		maximum=upper.length()+lower.length()-.0005

	func start(q:Quaternion,bend:Quaternion,impulse:float):
		hinge=q*upper
		tip=hinge+q*(bend*lower)
		v_tip=Vector3(.28*side,-impulse*.18,.24*side)
		v_hinge=v_tip*.52

	func step(n:int,goal:Array,acceleration:Vector3,landing:bool):
		var middle:Vector3=goal[0]*upper
		var end:Vector3=middle+goal[0]*(goal[1]*lower)
		var spring=128. if landing else (67. if is_arm else 94.)
		var damp=17. if landing else 10.5
		for _i in n:
			var p0=hinge
			var p1=tip
			v_hinge+=((middle-hinge)*spring*1.25+acceleration*.45-v_hinge*damp)*H
			v_tip+=((end-tip)*spring+acceleration-v_tip*damp)*H
			hinge+=v_hinge*H
			tip+=v_tip*H
			# Enforce a bend limit and keep the joint on the anatomical side
			# of the chain. The exact two-sphere intersection avoids iteration.
			tip.x=side*maxf(-.065 if is_arm else -.048,side*tip.x)
			var axis=tip.normalized() if not tip.is_zero_approx() else Vector3.DOWN
			var d=clampf(tip.length(),.184 if is_arm else .154,maximum)
			tip=axis*d
			var along=(upper.length_squared()-lower.length_squared()+d*d)/(2.*d)
			var radius=sqrt(maxf(0.,upper.length_squared()-along*along))
			var bend=hinge.slide(axis)
			var pole=Vector3(side*.85,-.25,.19) if is_arm else Vector3(side*.39,.04,-.93)
			if bend.length_squared()<.000001:bend=pole.slide(axis)
			if bend.length_squared()<.000001:bend=Vector3.UP.slide(axis)
			hinge=axis*along+bend.normalized()*radius
			v_hinge=((hinge-p0)/H).limit_length(6.)
			v_tip=((tip-p1)/H).limit_length(9.)
		var qa=Quaternion(upper.normalized(),hinge.normalized())
		var qb=Quaternion(lower.normalized(),qa.inverse()*(tip-hinge).normalized())
		if is_arm:return [qa,qb]
		var foot:Quaternion=goal[0]*goal[1]*goal[2]
		return [qa,qb,(qa*qb).inverse()*foot]

var arms=[Chain.new(-1,true),Chain.new(1,true)]
var legs=[Chain.new(-1,false),Chain.new(1,false)]
var active=false
var landing=false
var pressure=0.
var compression=0.
var last_v=0.
var remainder=0.
var age=0.
var rate=0.
var steps=0
var pitch=0.
var roll=0.
var omega=Vector2.ZERO
var push=Vector3.ZERO
var previous=Vector3.ZERO

func clear():
	active=false
	landing=false
	remainder=0.
	compression=0.
	pressure=0.
	last_v=0.

func advance(a,dt:float,state:String,speed:float,vy:float):
	var airborne=state=="jump" or state=="fall"
	var ground=state=="idle" or state=="run" or state=="carry" or state=="slide"
	if not airborne and (not ground or not active):
		if active:clear()
		return
	if airborne and (not active or landing):
		clear()
		active=true
		age=0.
		rate=speed
		pitch=a.chest.rotation.x
		roll=a.chest.rotation.z
		omega=Vector2(-vy*.21,-cos(a.phase)*.56)
		previous=a.position
		for i in 2:
			arms[i].start(a.arms[i].quaternion,a.wrists[i],vy)
			legs[i].start(a.legs[i].quaternion,a.calves[i],vy)
	if a.position.distance_squared_to(previous)>16.:
		clear()
		return
	previous=a.position
	if not airborne and not landing:
		landing=true
		age=0.
		pressure=clampf(-last_v*.258,.26,5.)
		omega.x-=pressure*.97
	remainder+=clampf(dt,0.,.10)
	steps=mini(12,floori(remainder/H))
	remainder-=steps*H
	var drag=clampf(-vy*.49,-4.,9.)
	var front=clampf((speed-rate)/maxf(dt,H),-16.,16.)
	rate=speed
	last_v=vy
	for _k in steps:
		age+=H
		if landing:
			pressure+=(-495.*compression-26.*pressure)*H
			compression=maxf(0.,compression+H*pressure)
		var target=-compression*1.75 if landing else clampf(-vy*.013-speed*.012,-.255,.26)
		omega.x+=((target-pitch)*103.-omega.x*13.-front*.21)*H
		# Off-centre arm loads tip the chest slightly. The camera does not
		# inherit this angle.
		var twist=(arms[1].tip.y-arms[0].tip.y)*.165
		omega.y+=((twist-roll)*82.-omega.y*10.)*H
		pitch=clampf(pitch+omega.x*H,-.52,.47)
		roll=clampf(roll+omega.y*H,-.29,.29)
	push=Vector3(-omega.y,drag if not landing else -pressure*2.,front*.48+omega.x*.57)
	if landing and age>.34:clear()
