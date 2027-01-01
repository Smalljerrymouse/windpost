extends RefCounted
## Local forms occupy the same one-metre model space as the underlying tree
## records. Silhouettes remain independent of the placement random sequence.
const UP=Vector3.UP
const X=Vector3.RIGHT
const Z=Vector3.BACK
const AMBER=Color("ffb23f")
const IVORY=Color("fff4cc")
const TEAL=Color("48e9d7")
const SALT=Color("ff9d88")
const STEM=Color("b0ddad")
const LAVA=Color("ff6926")
const COAL=Color("302237")
const BARK=Color("693c34")

const Species=preload("res://grove_species.gd")
static var camp_shapes:Dictionary={}

# The same foliage family in the station's existing vertex-colour batch.
# No new node, collider, shade request or random draw is introduced.
static func _station(m,zone:int,kind:int):
	var key=zone*2+kind
	if not camp_shapes.has(key):
		var form=Species.new()
		form.setup(zone)
		camp_shapes[key]=form.emblem(kind)
	var shape=camp_shapes[key]
	m.vertices.append_array(shape[0])
	m.colors.append_array(shape[1])

static func plant(m,zone:int,kind:int,pal:Array):
	if kind<=1:
		if zone>=6 and zone<=10:_station(m,zone,kind)
		return
	var root=Vector3.ZERO
	match kind:
		2:
			var c=pal[5].lerp(pal[6],0.37)
			if zone==7:
				# Wind-carved stratified red sandstone hoodoo + base desert cobbles
				m.pole(-UP*0.14,UP*0.18,0.48,0.56,c*0.86,8)
				m.pole(UP*0.18,UP*0.32,0.63,0.58,pal[5],8)
				m.pole(UP*0.32,UP*0.42,0.58,0.46,pal[8],8)
				m.pole(UP*0.42,UP*0.48,0.46,0.34,c*1.08,8)
				m.stone(X*0.58+Z*0.18,Vector3(0.22,0.11,0.18),c,6,0.6)
			elif zone==9:
				# Hexagonal columnar basalt cluster with subtle warm magma fissure glow
				for j in 4:
					var a=j*1.65+0.2
					var q=Vector3(cos(a)*0.31,0.0,sin(a)*0.24) if j>0 else Vector3.ZERO
					var h=0.44 if j==0 else (0.21+0.09*j)
					var rad=0.25 if j==0 else 0.19
					m.pole(q-UP*0.15,q+UP*h,rad,rad*0.90,COAL.lerp(c,0.45),6)
					m.pole(q+UP*h,q+UP*(h+0.055),rad*0.90,rad*0.66,COAL,6)
				m.stone(Vector3(0.08,0.04,0.14),Vector3(0.18,0.06,0.12),LAVA*0.85,5,0.4,0.95)
			else:
				# Sculpted biome boulder + nestled pebbles + zone crust
				m.stone(root-UP*0.04,Vector3(0.62,0.44,0.54),c,8,0.3,0.76)
				m.stone(X*0.48-Z*0.22,Vector3(0.28,0.19,0.26),c*0.92,7,1.2,0.78)
				m.stone(UP*0.23,Vector3(0.52,0.18,0.46),pal[7],7,0.7,0.82)
				if zone==6:
					for i in 4:
						var q=X*0.40+Z*(i-1.5)*0.13+UP*0.14
						m.pole(q,q+UP*(0.20+i*0.03),0.085,0.068,SALT,6)
						m.disk(q+UP*(0.202+i*0.03),0.052,0.052,BARK,6)
				elif zone==8:
					for i in 2:
						var q=Vector3(0.32-i*0.56,0.16+i*0.10,0.28)
						m.stone(q,Vector3(0.24,0.06,0.18),TEAL.lerp(IVORY,0.35),7,i*1.2,0.88)
				elif zone==10:
					m.pole(UP*0.24+X*0.12,UP*0.52+X*0.22,0.08,0.0,TEAL.lerp(IVORY,0.5),6,false)
		3,4,5:
			var s=1.0 if kind==3 else 0.56
			var f=pal[10]
			if zone==9: f=Color("c96b40")
			# Broad sword leaves, ribbed paddles and singed nettles.
			for j in (10 if kind==3 else 7):
				var d=_axis(j*2.39996)
				var side=d.cross(UP)
				var q=d*0.24*s
				var high=0.29+0.193*(j%3)
				var tip=q+(UP*high+d*(0.51-high*0.42))*s
				var rib=tip*0.57+UP*0.14*s
				var spread=side*s*(0.14 if zone in [6,8] else 0.076)
				var edge=pal[11] if zone in [9,10] else pal[8]
				m.wash(-UP*0.05,rib-spread,tip,pal[9],f*0.71,edge)
				m.wash(-UP*0.05,rib+spread,tip,pal[9],f,edge)
				if zone==8 and kind==3:
					m.tri(rib-spread,rib+spread,tip,f*0.93)
			if kind==5 or kind==3:
				var q=UP*s*0.74
				var tint=[SALT,Color("ea4973"),Color("ff915d"),AMBER,TEAL][zone-6]
				if zone==8:
					m.pole(-UP*0.04,q,0.047,0.037,STEM,5,false)
					m.pole(q-UP*0.11,q+UP*0.083,0.24,0.125,tint,6)
				else:
					for k in 5:
						var d=_axis(k*TAU/5)
						var rim=d.cross(UP)*0.081
						m.wash(q+UP*0.16+d*0.15,q+rim,q-rim,tint,tint*0.72,IVORY)
		6:
			m.stone(root,Vector3(0.56,0.14,0.35),pal[6].lerp(pal[5],0.46),7,0.2,0.76)
			m.stone(Vector3(-0.22,-0.06,0.08),Vector3(0.32,0.09,0.22),pal[6]*0.9,6,0.9,0.74)
			for i in 3:
				var d=_axis(i*2.1)
				var q=d*(0.12+i*0.051)
				var tip=q+UP*(0.24+i*0.06)+d*0.13
				if zone in [7,9]:
					m.pole(q,tip,0.125,0.075,pal[5] if zone==7 else COAL.lerp(pal[5],0.4),6)
				elif zone in [6,8]:
					m.stone(tip*0.53,Vector3(0.21,0.062,0.168),pal[11] if i==0 else pal[10],7,i*0.8,0.86)
				else:
					m.pole(q,q.lerp(tip,0.72),0.078,0.052,TEAL,6,false)
					m.pole(q.lerp(tip,0.72),tip,0.052,0.0,IVORY,6,false)

static func _axis(a:float)->Vector3:
	return Vector3(cos(a),0,sin(a))

static func cap(m,kind:int):
	_station(m,8,kind)
