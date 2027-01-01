extends Node3D
# Small enamel letterbox with a lifting flag. The filled/empty signal is
# derived from the host's shared route record, never from local animation.
const M=preload("res://alpine_mesh.gd")
const BRASS=Color("ffb437")
const DARK=Color("113548")
const INK=Color("146964")
const PAPER=Color("fff6d1")
const RED=Color("fe4e32")
var flap
var halo

func build(mat):
	var body=M.new()
	body.pole(Vector3(0,-0.54,0),Vector3.UP*0.18,0.31,0.29,INK,10)
	body.pole(Vector3.UP*0.16,Vector3.UP*0.9,0.14,0.11,DARK,9)
	for y in [0.28,0.43,0.58]: body.pole(Vector3.UP*y,Vector3.UP*(y+0.08),0.143,0.143,PAPER,10)
	body.box(Vector3(0,1.014,0),Vector3(0.65,0.54,0.49),BRASS)
	body.box(Vector3(0,0.75,0),Vector3(0.71,0.096,0.55),DARK)
	body.pole(Vector3(0,1.221,-0.26),Vector3(0,1.221,0.24),0.33,0.33,BRASS,14)
	for side in [-1,1]:
		var z=0.257*side
		body.box(Vector3(0,1.217,z),Vector3(0.477,0.09,0.035),DARK)
		body.box(Vector3(0,1.297,z),Vector3(0.55,0.037,0.09),INK)
		body.box(Vector3(0,0.944,z),Vector3(0.361,0.219,0.05),PAPER)
		body.tri(Vector3(-0.177,1.047,z*1.12),Vector3(0.177,1.047,z*1.12),Vector3(0,0.93,z*1.12),RED)
		body.pole(Vector3(0,0.943,z*1.12),Vector3(0,0.943,z*1.18),0.034,0.031,BRASS)
	body.emit(self,mat,"Postbox")
	flap=Node3D.new()
	add_child(flap)
	flap.position=Vector3(0.348,1.126,0)
	var baton=M.new()
	baton.pole(Vector3.ZERO,Vector3(0,0.66,0),0.028,0.024,RED)
	baton.box(Vector3(0.128,0.596,0),Vector3(0.27,0.153,0.029),RED)
	baton.stone(Vector3.ZERO,Vector3.ONE*0.066,PAPER,7)
	baton.emit(flap,mat,"Flag")
	var wing=M.new()
	for side in [-1,1]:
		for i in 3:
			var a=0.07+i*0.087
			var b=0.447+0.073*i
			wing.quad(Vector3(side*0.107,a-0.068,0),Vector3(side*b,a+0.031,0),Vector3(side*b*1.084,a+0.089,0),Vector3(side*0.1,a,0),PAPER)
	wing.box(Vector3(0,0.146,0),Vector3(0.443,0.293,0.06),BRASS)
	for f in [-1,1]:
		wing.tri(Vector3(-0.22,0.28,0.032*f),Vector3(0.22,0.28,0.032*f),Vector3(0,0.093,0.032*f),RED)
	halo=wing.emit(self,mat,"WingMail")

func signal_state(state:int,age:float,yaw:float,eye:Vector3):
	var dist=position.distance_squared_to(eye)
	visible=dist<5050.0 and dist>0.20
	if not visible: return
	halo.visible=state==0
	if halo.visible:
		halo.position.y=1.97+sin(age*2.7)*0.096
		halo.rotation.y=yaw
		halo.scale=Vector3.ONE*clampf(sqrt(dist)/13.,0.74,1.85)
	flap.rotation.x=0.0 if state==0 else -1.42
