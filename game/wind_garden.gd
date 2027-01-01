extends RefCounted
## A thin fringe of sediment on the actual, load-bearing rim. Vertex
## interpolation follows the same diagonal as Massif.height_at. No planar
## decals across ravines, false steps or altered physics in the art layer.
const MeshBatch=preload("res://alpine_mesh.gd")
const U=Vector3.UP
const X=Vector3.RIGHT
const Z=Vector3.BACK
const COLORS=[
	["405330","74993d","c2d86b","fff3b5"], # salt meadow
	["693727","bb6035","e7a349","ffdf86"], # amber
	["463e6f","5d67a1","8fd4d4","eaaaff"], # rain crystal
	["43749a","8dcce2","e0f7ff","fbfeff"], # rime
	["392e63","605298","c795c8","ffe798"], # lantern heath
	["783e35","bb754b","e8af68","ffce9b"], # sun
	["244b4c","468775","98c890","ffba83"], # raised reef
	["823318","cf672c","eba655","b1ca68"], # desert
	["204a45","36875c","8fcc63","fff3a8"], # spore forest
	["632e32","a34935","de7a31","ffe095"], # sulphur
	["3d456b","6083a7","adcee0","fffbd4"]  # sky
]
var dark:Color
var base:Color
var tip:Color
var bloom:Color
var rng=RandomNumberGenerator.new()
var patches=[]
var land
var biome:int
var segments={}
var low=false

func _range(lo,hi):return rng.randf_range(lo,hi)

func _world(v:Vector3)->Vector3:
	return land.point(v.x,v.z)

func _batch(p:Vector3):
	var index=Vector2i(floori(p.x/83.),floori(p.z/83.))
	if not segments.has(index):segments[index]=MeshBatch.new()
	return segments[index]

func _crystal(m,p:Vector3,up:Vector3,length:float,tint:Color):
	var r=_range(.09,.16)*length
	var axis=up.normalized()
	var high=p+axis*length
	var cap=high-axis*minf(.22*length,1.75*r)
	var vec=Vector3.FORWARD.cross(axis).normalized()*r
	for j in 5:
		var next=vec.rotated(axis,TAU/5.)
		var c=tint*(.87+.17*(vec.x+next.x)/(2*r)+.05*(j%2))
		m.band(p+vec,p+next,cap+next*.82,cap+vec*.82,c.lerp(base,.62),c)
		m.tri(cap+vec*.82,cap+next*.82,high,c.lerp(Color.WHITE,.34))
		vec=next

func _tuft(m,p:Vector3,size:float):
	var spin=_range(0.,TAU)
	var wind=Vector3(.38,0,.16)*size
	var green=tip if biome in [0,6,8,4] else bloom.lerp(base,.16)
	for j in range(6):
		var rad=Vector3(cos(spin),0,sin(spin))
		var end=p+rad*size*_range(.27,.65)+U*size*_range(.36,.95)+wind
		var b=p.lerp(end,.53)+U*.13*size
		var h=U.cross(rad)*size*_range(.07,.128)
		var col=green.lerp(base,_range(.03,.55))
		m.band(p-h*.41,p+h*.41,b+h,b-h,dark,col*.88)
		m.wash(b-h,b+h,end,col*.94,col,col.lerp(tip,.47)*1.08)
		spin+=2.4
	if biome==8 or biome==4:
		var head=p+U*size*.95+wind*.83
		m.pole(p,head,.043*size,.035*size,tip,4,false)
		if biome==8:
			m.stone(head,Vector3(.33,.15,.33)*size,bloom,6)
			m.stone(head+X*.19*size-U*size*.28,Vector3(.21,.09,.21)*size,bloom*.92,5)
		else:
			m.stone(head,Vector3(.10,.16,.10)*size,bloom,5)
	elif biome in [0,6] and rng.randf()>.3:
		var head=p+U*size*.93+wind
		m.pole(p,head,.021*size,.014*size,base,3,false)
		var side=Vector3(.086,0.,0.)*size
		for k in 5:
			var across=side.rotated(U,TAU/5.)
			m.tri(head,head+side*1.62+U*size*.08,head+across+U*size*.05,bloom)
			side=across
		m.stone(head,Vector3.ONE*.047*size,Color("ffb22e"),4)

func _cluster(m,p:Vector3,s:float):
	if biome in [2,9,10]:
		for j in 4:
			var a=TAU*j/4.+_range(-.43,.43)
			var v=Vector3(cos(a),0,sin(a))
			_crystal(m,p+v*.086*s,U+v*_range(.08,.64),s*_range(.34,1.23),bloom if j==1 else tip)
	elif biome==3:
		m.stone(p,Vector3(.41,.19,.25)*s,tip,6,.4)
		m.stone(p+X*.24*s,Vector3(.21,.095,.23)*s,bloom,5)
	else:_tuft(m,p,s)

func _hem(m,a:Vector3,b:Vector3,c:Vector3,d:Vector3,shade:float):
	# a--b lies on the +Z edge. c is its back-left corner and d
	# the downhill right corner of the adjoining triangle.
	var top=(b-a).cross(c-a).normalized()
	var face=(a-b).cross(d-b).normalized()
	if top.y<.73:return
	var lit=tip*shade
	var tint=base*shade
	var inner=tint.lerp(dark,.43)
	var count=rng.randi_range(6,9)
	var depth=_range(.14,.45)
	var u=.015
	var high=0.
	var low_d=0.
	var h=maxf(.001,minf(a.y,b.y)-d.y)
	var has_front=h>.36
	var toe=_range(.33,.62) if biome!=3 else _range(.38,.71)
	for i in count:
		var t=.02+.957*(i+1.)/count
		var x=a.lerp(b,u)
		var y=a.lerp(b,t)
		var f=sin(PI*t)
		var v=minf(.52,depth*f*_range(.48,1.7)) if i<count-1 else 0.
		var z=clampf(f*toe*_range(.42,1.6)/h,0.,.48) if i<count-1 else 0.
		var color=lit.lerp(tint,_range(.06,.34))
		var offset=top*.014
		var e=x.lerp(c,high)+offset
		var g=y.lerp(c,v)+offset
		m.band(e,g,y+offset,x+offset,inner,color)
		if has_front:
			var toward=face*.013
			var ft=x.lerp(d,low_d)+toward
			var gt=y.lerp(d,z)+toward
			var shoulder=x.lerp(d,low_d*.43)+toward
			var end=y.lerp(d,z*.43)+toward
			m.band(ft,gt,end,shoulder,dark.lerp(tint,.1),tint)
			m.band(shoulder,end,y+toward,x+toward,tint,color)
			m.quad(x+offset,y+offset,y+toward,x+toward,color)
			# Hanging rime on only the outward, wind-sheltered side.
			if biome==3 and absf(face.z)>.46 and f>.37 and low_d>0. and rng.randf()<.45:
				var icicle=x.lerp(d,low_d*.4)+toward*2.
				var l=_range(.16,.51)
				m.pole(icicle,icicle+face*.08-U*l,.148*l,.0,lit,4,false,.96)
		high=v
		low_d=z
		u=t

func _shelf(site:Dictionary):
	var p:Vector3=site.p
	var m=_batch(p)
	var half=land.CELL*.5
	var left=p-X*half+Z*half
	var n=1
	if site.width>=6:
		n=2
		if site.side<0:left-=X*land.CELL
	var shade=_range(.88,1.04)
	for i in n:
		var a=_world(left+X*land.CELL*i)
		var b=_world(a+X*land.CELL)
		var c=_world(a-Z*land.CELL)
		var d=_world(b+Z*land.CELL)
		_hem(m,a,b,c,d,shade)
		var end=_world(c+X*land.CELL)
		if i==0:_hem(m,c,a,b,_world(c-X*land.CELL),shade*.95)
		if i==n-1:_hem(m,b,end,c,_world(b+X*land.CELL),shade)
	# Keep a clear central space. Roots and side stones follow the
	# supporting triangle even on a strongly cambered shelf.
	var sign_x=site.side if n==2 else (1 if rng.randf()<.5 else -1)
	var off=_range(.47,.59) if n==1 else _range(.92,1.8)
	var anchor=p+X*sign_x*off+Z*_range(.07,.5)
	var start=_world(anchor)
	if absf(start.y-p.y)<.57:
		_cluster(m,start-U*.035,_range(.36,.69))
	if biome in [0,4,6,8] and rng.randf()<.67:
		var other=_world(p-X*sign_x*.54+Z*.43)
		_tuft(m,other-U*.02,_range(.17,.39))
	for i in rng.randi_range(2,5):
		var q=_world(anchor+Vector3(_range(-.12,.09),0,_range(-.3,.15)))
		if absf(q.y-p.y)<.63:
			m.stone(q,Vector3(.16,.09,.126)*_range(.41,1.08),base.lerp(tip,_range(.07,.53)),4,_range(0.,TAU))

# Some natural ledges catch the same sediment as the wind-cut notches.
# This growth is independent of the marked route, items or checkpoints.
func _exposures(r,world):
	var width:int=r.STRIDE
	var v:PackedFloat32Array=r.values
	var left=ceili((-95.-r.X0)/r.CELL)
	var right=width-left-1
	var placed=0
	var pockets=land.get_meta("wind_cut").steps
	for z in range(ceili((r.Z0+9.)/r.CELL),r.NZ-20):
		var prev=left-2
		var row=z*width
		for x in range(left,right):
			var i:int=row+x
			if v[i]-v[i-width+1]<2.16 or x-prev<2:continue
			if absf(v[i+1]-v[i])>.62 or absf(v[i+width]-v[i])>.69 or absf(v[i+width+1]-v[i])>.74:continue
			if rng.randf()>.59:continue
			var a=Vector3(r.X0+r.CELL*x,v[i],r.Z0-z*r.CELL)
			if world.in_basin(a.x,a.z) or (r.shore() and a.y<2.4):continue
			if r.roof(a)<a.y+2. or r.upper_floor(a)>a.y:continue
			var near=false
			for s in pockets:
				if s.p.distance_squared_to(a)<8.:
					near=true
					break
			if near:continue
			var m=_batch(a)
			var b=_world(a+X*r.CELL)
			var c=_world(a-Z*r.CELL)
			var d=_world(b+Z*r.CELL)
			_hem(m,a,b,c,d,_range(.74,.92))
			if rng.randf()<.28:
				var root=_world(a+X*.24-Z*.22)
				_cluster(m,root-U*.017,_range(.22,.49))
			prev=x
			placed+=1
			if placed>=150:return

func _head(p:Vector3):
	var m=_batch(p)
	for k in 22:
		var angle=_range(-PI,PI)
		var r=_range(.4,3.7)
		var spot=_world(p+Vector3(cos(angle),0,sin(angle))*r)
		if land.normal_at(spot.x,spot.z).y<.7 or spot.y<p.y-4.3:continue
		var size=_range(.3,.82)
		m.stone(spot-U*.06,Vector3(.26,.19,.21)*size,dark.lerp(base,.67),5,angle)
		if rng.randf()<.62:_cluster(m,spot-U*.02,size)

# A narrow stable cap. The brittle rock below it breaks along individual
# fractures. Keep the edge at the physics height and grow the broken
# tips into the parent wall so the strip reads as weathered rock.
func _seam(s):
	var p:Vector3=s.p
	var n:Vector3=s.out
	var tangent:Vector3=s.side
	var m=_batch(p)
	var a=p-tangent*s.half-n*.029
	var b=a+n*.052
	var c=b-U*.031-n*.008
	var d=a-U*.056
	var line=tip.lerp(bloom,.14)
	var slate=dark.lerp(base,.28)
	var pieces=clampi(ceili(s.half*6.8),8,14)
	var fall_side=-1. if rng.randi()%2 else 1.
	var drop=_range(.42,.81)
	var bloom_side=2 if fall_side<0. else pieces-2
	for i in pieces:
		var u=(i+1.+(_range(-.25,.25) if i<pieces-1 else 0.))/pieces
		var edge=p+tangent*(s.half*(u*2.-1.))
		var f=clampf(sin(u*PI)*3.9,.06,1.)
		var depth=_range(.157,.236)*f
		var e=edge-n*.022
		var h=edge+n*depth
		var t=h-U*_range(.062,.144)*f-n*.032*f
		var foot=edge-tangent*fall_side*_range(.0,.18)*f
		var under=foot-n*.021-U*drop*_range(.39,1.17)*f
		var g=base.lerp(tip,_range(.06,.45))
		var cap=line.lerp(tip,_range(.08,.42))*_range(.85,1.08)
		var shade=slate*_range(.78,1.04)
		var lip=t.lerp(c,.51)+n*.032*f
		var cleft=i%4==1
		# Cool occlusion under the rock, worn brighter on the outer lip.
		m.band(a,e,h,b,shade.lerp(base,.4),cap)
		m.wash(c,lip,b,g*.79,g,cap)
		m.wash(lip,h,b,g,cap*.94,cap)
		m.wash(lip,t,h,g,shade if cleft else g*.92,cap*.94)
		m.wash(d,under,lip,slate*.68,shade*.76,g*.90)
		m.wash(d,lip,c,shade*.79,g*.78,g*.68)
		m.wash(under,t,lip,shade*.77,shade if cleft else g*.84,g*.89)
		if cleft and f>.6:
			m.tri(lip+n*.004,under+n*.004,t+n*.013,shade*.82)
		if i>0 and i<pieces-1:
			if biome==3 and f>.65 and rng.randf()<.48:
				m.pole(t,t+n*.021-U*_range(.17,.44),.036,0.,cap,4)
			elif i==bloom_side:
				_cluster(m,h-n*.113-U*.04,_range(.21,.34))
			# Mineral stains above the seam, right against the parent face.
			if i==bloom_side or rng.randf()<.28:
				var start=edge+n*.009
				var hang=start+U*_range(.09,.25)*f+tangent*fall_side*.081
				m.wash(start,start-tangent*_range(.14,.36)*f,hang,g,shade,base*.8)
		a=e
		b=h
		c=t
		d=under

func _bed(s):
	var m=_batch(s.p)
	var n=s.out
	var cap=tip.lerp(bloom,.15)
	var last=null
	for i in s.line.size():
		var edge=s.line[i]
		var u=i/float(s.line.size()-1)
		var f=clampf(3.4*sin(u*PI),.09,1.)
		var rock=land.normal_at(edge.x,edge.z)
		var out=(rock*Vector3(1.,0.,1.)).normalized()
		var along=U-out*rock.y/maxf(.01,rock.dot(out))
		var crest=edge+n*_range(.134,.201)*f
		var under=crest-along*_range(.064,.108)*f-n*.02
		var foot=edge-along*_range(.18,.42)*f-n*.029
		var socket=edge-n*.039
		if last!=null:
			var g=tip.lerp(base,_range(.24,.49))
			var color=cap*_range(.92,1.02)
			m.band(last[0],socket,crest,last[1],base,color)
			m.band(last[2],under,crest,last[1],g*.83,color)
			m.wash(foot,under,last[2],dark*.79,base*.88,g*.72)
			m.wash(foot,last[2],last[3],dark*.79,g*.72,dark*.68)
			if i==1 and rng.randf()<.4:
				_cluster(m,crest-n*.074-U*.03,_range(.14,.26))
		last=[socket,crest,under,foot]

func build(parent,r,world):
	if not r.has_meta("wind_cut"):return
	land=r
	biome=r.zone
	dark=Color(COLORS[biome][0])
	base=Color(COLORS[biome][1])
	tip=Color(COLORS[biome][2])
	bloom=Color(COLORS[biome][3])
	rng.seed=r.terrain_seed*779+1207
	var data=r.get_meta("wind_cut")
	for s in data.steps:_shelf(s)
	for p in data.ridges:_head(p)
	_exposures(r,world)
	if r.has_meta("wind_seams"):
		for group in r.get_meta("wind_seams").values():
			for seam in group:_seam(seam)
	for s in r.get_meta("wind_veins",[]):_bed(s)
	for a in segments.values():
		var node=a.emit(parent,world.geology_mat,"RimGarden")
		if node==null:continue
		node.visibility_range_end=111.
		node.visibility_range_end_margin=4.
		patches.append(node)
	segments.clear()
	land=null

func tick(reduced:bool):
	if low==reduced:return
	low=reduced
	for node in patches:
		node.visibility_range_end=87. if low else 111.
