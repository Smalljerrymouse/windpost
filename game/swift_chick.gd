extends Node3D
## No process, physics or timeline. The owner supplies seconds and world motion.
const Feathers=preload("res://swift_feather.gd")
const Flight=preload("res://swift_flight.gdshader")
static var flock:ArrayMesh
var plumage:ShaderMaterial
var chick:MeshInstance3D

func build():
	if is_instance_valid(chick):return
	if not flock:flock=Feathers.new().flying_mesh()
	plumage=ShaderMaterial.new()
	plumage.shader=Flight
	chick=MeshInstance3D.new()
	chick.name="CloudSwift"
	chick.mesh=flock
	chick.custom_aabb=AABB(Vector3(-.248,-.025,-.211),Vector3(.496,.36,.404))
	chick.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	chick.material_override=plumage
	add_child(chick)
	pose(0.,0.,0.,0.)

func pose(t:float,flight:float,hunger:float,joy:float):
	if not is_instance_valid(chick):build()
	var f=clampf(flight,0.,1.)
	var j=clampf(joy,0.,1.)
	var h=clampf(hunger,0.,1.)*(1.-.82*j)
	var hop=pow(maxf(0.,sin(13.8*t)),2.)*j
	var ask=pow(maxf(0.,sin(5.4*t+.1)),2.)*h
	var blink=1.-smoothstep(0.,.092,absf(fposmod(t+.7,3.42)-1.68))
	var peek=sin(t*2.28)*.041-.093*hop+.19*h-.43*ask
	var tilt=.094*sin(t*2.02+.6)+.22*j*sin(t*6.9)+h*.115
	var beak=.88*ask+.27*hop
	var lift=sin(t*34.6+.42*sin(t*5.3))
	var stretch=f+(1.-f)*(.77*j+.05*h)
	var on_ground=.105*j+.048*sin(t*2.7)-.095*h+.71*j*sin(t*18.)
	var stroke=lerpf(maxf(-.43,on_ground),.41+.81*lift,f)
	chick.position.y=.02*hop*(1.-f)
	plumage.set_shader_parameter(&"face",Vector4(peek,tilt,maxf(.055,1.-.97*blink-.36*h+.36*ask-.70*hop),beak))
	plumage.set_shader_parameter(&"action",Vector4(stretch,stroke,.018*sin(4.23*t)+.042*ask-.048*h+.036*hop,f*(.145-.069*lift)))
