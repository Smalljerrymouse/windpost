extends Node3D
## Small, batched silhouettes visible from ground level. Every part of a
## woven ring follows the same triangle on which a courier can stand.
const Shapes=preload("res://hazard_shapes.gd")
const U=Vector3.UP
const X=Vector3.RIGHT
const Z=Vector3.BACK
const SUN=Color("ffd158")
const SHINE=Color("fff3ba")
const REED=Color("d17d28")
const PEARL=Color("e0f9fb")
const MINT=Color("7adbd9")
var spindles=[]
var lamps=[]
var quiet=[]
var lens=0.

static func _toe(rock,p:Vector3)->Vector3:
	var q=rock.span(p)
	if q.y< -8000.:return p
	p.y=q.y+.043
	return p

func build(r,mat):
	var air=r.crossings
	preload("res://dew_caps.gd").draw(self,r,mat)
	for f in air.pollen:
		var kit=Shapes.new()
		var rock=r.tors.list[f[2]]
		var p=f[0]
		var size=f[1]
		for i in 25:
			var turn=TAU*i/25.
			var dir=X*cos(turn)+Z*sin(turn)
			var axis=U.cross(dir)
			var q=_toe(rock,p+dir*(size-.12))
			var core=_toe(rock,p+dir*(size-.58))
			var edge=_toe(rock,p+dir*size)
			kit.leaf(core,edge,axis*.112,U*.076,SHINE if i%5==0 else SUN)
			kit.egg(q+U*.064,Vector3(.083,.08+.067*sin(5.*turn),.083),SHINE if i%5==0 else REED,5)
		for i in 5:
			var d=X*sin(TAU*i/5.)+Z*cos(TAU*i/5.)
			kit.leaf(_toe(rock,p+d*.17),_toe(rock,p+d*(size-.64)),d.cross(U)*.145,U*.1,SUN)
		var disc=kit.emit(self,mat,"PollenVeins")
		quiet.append([p,disc])
		kit=Shapes.new()
		for i in 11:
			var d=X*sin(i*3.252)+Z*cos(i*3.252)
			kit.egg(d*size*(.58+.37*sin(i*3.7))+U*(.08+.7*absf(sin(i*7.4))),Vector3(.036,.054,.036),SUN if i%2==1 else SHINE,5)
		spindles.append([p,kit.emit(self,mat,"RisingSeeds"),false])
	for f in air.drafts:
		var kit=Shapes.new()
		for side in 3:
			var start=TAU*side/3.
			kit.spiral(-U*2.4,1.4,2.35,6.4,1.4,start,.152,PEARL,34)
			kit.spiral(-U*.9,1.7,1.82,3.3,.79,start+.24,.13,MINT,23)
			for i in 5:
				var yaw=1.4*i+start
				var d=(sin(yaw)*X+cos(yaw)*Z)
				var p=(i-2.)*U*.94+d*1.8
				kit.leaf(p,p+U*.59+U.cross(d)*.53,d*.147,.07*U,PEARL)
		var ob=kit.emit(self,mat,"CumulusTails")
		spindles.append([f[0],ob,true])
	for item in air.pulses:
		var rock=r.tors.list[item[2]]
		var p=item[0]
		var kit=Shapes.new()
		for k in 5:
			var d=X*sin(k*2.36)+Z*cos(k*2.36)
			var q=_toe(rock,p+1.26*d)+U*.015
			kit.crystal(q,q+U*.14+d*.25,.072,Color("81372c"))
			for j in 4:
				var b=_toe(rock,p+(1.55+.21*j)*d+U.cross(d)*(.11 if j%2==0 else -.12))
				var side=U.cross(d)*.045
				kit.band(q-side,q+side,b+side,b-side,Color("d84224"),Color("fec35b"))
				q=b
		quiet.append([p,kit.emit(self,mat,"SaltLines")])
		kit=Shapes.new()
		for k in 9:
			var d=X*sin(k*1.23)+Z*cos(k*1.23)
			kit.egg((1.6+d.z*.32)*d+U*(.08+.34*cos(k*5.52)),Vector3(.054,.104,.056),Color("ffbd79"),5)
		lamps.append([p,kit.emit(self,mat,"SteamJets"),item[1]])
	tick(0.,Vector3.ZERO,false)

func tick(t:float,eye:Vector3,low:bool):
	for entry in quiet:
		entry[1].visible=entry[0].distance_squared_to(eye)<(1200. if low else 5200.)
	for entry in spindles:
		var n=entry[1]
		var wind=entry[2]
		n.visible=entry[0].distance_squared_to(eye)<((4225. if low else 14400.) if wind else (324. if low else 900.))
		if n.visible:
			n.position=entry[0]+U*((.48 if wind else .21)+sin(t*(1.9 if wind else 3.1)+entry[0].x)*(.6 if wind else .24))
			n.rotation.y=t*(2.1 if wind else 1.2)
	for entry in lamps:
		var n=entry[1]
		var phase=fposmod(t/16.+entry[2].cycle,1.)
		n.visible=phase>.12 and phase<.59 and entry[0].distance_squared_to(eye)<(800. if low else 2800.)
		if n.visible:
			n.position=entry[0]+U*fposmod(t*1.8,1.16)
			n.rotation.y=t*.31
