extends Node3D
# A courier's gull has an envelope tied to one leg. The shoulder and the
# darker primary feathers rotate separately, for lift and glide.
const M=preload("res://alpine_mesh.gd")
var wings=[]
var tips=[]
var once=true

func build(mat):
	var bird=M.new()
	var milk=Color("fff5d6")
	var navy=Color("18465a")
	var gold=Color("ffbb42")
	var coral=Color("ff5e3f")
	bird.stone(Vector3.ZERO,Vector3(0.128,0.123,0.246),milk,11)
	bird.stone(Vector3(0,0.085,-0.143),Vector3(0.116,0.124,0.118),milk,11)
	bird.pole(Vector3(0,0.083,-0.227),Vector3(0,0.066,-0.329),0.043,0.009,gold,7)
	bird.pole(Vector3(0,0.014,-0.192),Vector3(0,0.033,-0.173),0.091,0.107,coral,10)
	bird.box(Vector3(0,-0.12,0.026),Vector3(0.129,0.085,0.024),Color("ffe8ba"))
	bird.tri(Vector3(-0.063,-0.077,0.04),Vector3(0.063,-0.077,0.04),Vector3(0,-0.132,0.046),coral)
	bird.stone(Vector3(0,-0.127,0.047),Vector3(0.015,0.015,0.007),gold)
	for side in [-1,1]:
		bird.stone(Vector3(side*0.088,0.109,-0.211),Vector3(0.019,0.023,0.017),navy,8)
		bird.stone(Vector3(side*0.094,0.117,-0.221),Vector3.ONE*0.006,milk)
		bird.tri(Vector3(0,0,0.11),Vector3(0,0.03,0.321),Vector3(side*0.137,0.023,0.353),milk)
		var arm=Node3D.new()
		add_child(arm)
		arm.position=Vector3(0.054*side,0.044,-0.027)
		var wing=M.new()
		wing.band(Vector3(0,0,-0.074),Vector3(0,0,0.141),Vector3(0.29*side,0.016,0.074),Vector3(0.29*side,0.027,-0.083),Color("bedadc"),milk)
		wing.tri(Vector3.ZERO,Vector3(0.19*side,-0.015,0.117),Vector3(0.29*side,0.012,0.022),Color("e7eddf"))
		wing.emit(arm,mat,"Feathers")
		var hand=Node3D.new()
		arm.add_child(hand)
		hand.position=Vector3(0.29*side,0.02,0)
		var tip=M.new()
		tip.tri(Vector3(0,0,-0.083),Vector3(0,0,0.074),Vector3(side*0.246,-0.029,0.064),Color("8cbcc2"))
		for i in 3:
			tip.tri(Vector3(side*0.082,0,-0.04+i*0.039),Vector3(side*0.06,0,0.019+i*0.039),Vector3(side*(0.286-i*0.037),-0.035,0.078+i*0.026),navy)
		tip.emit(hand,mat,"WingTips")
		wings.append(arm)
		tips.append(hand)
	bird.emit(self,mat,"PostGull")

func fly(dt:float,center:Vector3,facing:float,clock:float,salt:int):
	var time=clock+0.122*(salt%43)
	var distance=Vector3(0.22*sin(time*1.26),0.54+sin(time*2.55)*0.13,0.0)
	var pt=center+distance
	var snap=once or position.distance_squared_to(pt)>14.
	position=pt if snap else position.lerp(pt,1.0-exp(-10*dt))
	rotation.y=facing if snap else lerp_angle(rotation.y,facing,1-exp(-8*dt))
	rotation.z=sin(time*1.26)*0.11
	var power=smoothstep(-0.58,0.14,cos(time*1.95))
	for i in 2:
		wings[i].rotation.z=(1 if i else -1)*(0.1+0.58*power*sin(time*16.))
		tips[i].rotation.z=(1 if i else -1)*(-0.22+0.4*power*sin(time*16.-1.2))
	once=false
