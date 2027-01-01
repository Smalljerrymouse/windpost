extends RefCounted
## A basket rests above the two original parcels. On the receiving desk,
## put the signed basket right of the lantern, away from the takeable mail.
const Basket=preload("res://swift_post.gd")
const Chick=preload("res://swift_chick.gd")
const U=Vector3.UP
const X=Vector3.RIGHT
const Z=Vector3.BACK
const SLOT=Vector3(-.046,1.576,.024)
const SIGNED=Vector3(.904,1.426,-.13)
const INK=Color("153748")
const JADE=Color("157577")
const WING=Color("7ce1d4")
const LIGHT=Color("f1f7df")
const OCHRE=Color("b9612c")
const RIM=Color("f8c565")
var _maker=Basket.new()
var _cache={}
var _source:MeshInstance3D
var _rack:MeshInstance3D
var _return:MeshInstance3D
var _nest:MeshInstance3D
var _chick:Node3D
var _in_flight:Node3D
var _landed=false
var _age=-1.
var _hello=0.
var _answer=false
const LISTEN=1.47

# The little passenger on the receiving shelf is never another contract.
# Check the actual target from the current camera, including any rock
# between the player and the perch, then revalidate the stop on release.
func _beside(j)->bool:
	if not is_instance_valid(_nest) or not _nest.is_visible_in_tree():return false
	var d=j.dispatch
	if d==null or d.station(j)!=d.nest.part+1 or d.cast.away():return false
	return _nest.global_position.distance_squared_to(j.me.p)<4.65*4.65

func pick(j,cam,pos:Vector2)->String:
	if not _beside(j):return ""
	var spot=_nest.global_position+U*(.368 if _chick else .211)
	if cam.is_position_behind(spot):return ""
	var q=cam.unproject_position(spot)
	var rad=q.distance_to(cam.unproject_position(spot+cam.global_basis.x*.156))
	if pos.distance_to(q)>maxf(23.,rad):return ""
	var eye=cam.global_position
	var steps=ceili(eye.distance_to(spot)/.17)
	for k in range(1,steps):
		if j.r.camera_blocked(eye.lerp(spot,float(k)/steps)):return ""
	return "nestcall|%d"%j.dispatch.nest.part

func answer(j,stop:int):
	if _hello>0. or not _beside(j) or stop!=j.dispatch.nest.part:return
	_hello=LISTEN
	_answer=true
	j.sound.emit("nest_fed" if _chick else "nest_tap")


func model(phase:int)->ArrayMesh:
	if not _cache.has(phase):_cache[phase]=_maker.model(phase)
	return _cache[phase]

func _porch(stand,desk,at:Vector3,signing:bool)->MeshInstance3D:
	var m=stand.Batch.new()
	var o=at-U*.068
	# Brass corner irons and a bent iron stay cast an unambiguous shadow
	# line under the wooden cradle. No new pickups or collision proxies.
	if signing:
		var root=stand.MAST+U*1.055
		m.pole(root,o+X*.085,.032,.024,JADE,7)
		m.pole(root+U*.219,o-X*.14,.024,.017,INK,6)
		m.pole(root,root+U*.073,.046,.047,RIM,7)
	else:
		for dir in [-1.,1.]:
			var root=Vector3(SLOT.x+dir*.216,.913,-.283)
			var top=root+U*.615
			m.pole(root,top,.022,.017,INK,7)
			m.pole(root+U*.399,top+Z*.294,.016,.016,JADE,6)
			m.pole(top-U*.098,top-U*.058,.023,.023,RIM,7)
			m.pole(top,top+Z*.48,.023,.023,OCHRE,6)
	m.box(o,Vector3(.581,.069,.516),INK)
	m.box(o+U*.024,Vector3(.57,.043,.523),OCHRE)
	m.box(o+U*.046,Vector3(.579,.017,.524),RIM)
	m.box(o+U*.06,Vector3(.542,.016,.503),JADE)
	for side in [-1.,1.]:
		var eye=o+Z*.264*side
		for h in [-1.,1.]:
			var v=eye+X*h*.26
			m.pole(v,v+Z*.008*side,.013,.011,RIM,6)
			for k in 3:
				var origin=eye+X*h*(.022+.018*k)+U*(.018-.012*k)
				m.quad(origin,origin+X*h*(.102-.028*k)+U*.008,origin+X*h*(.12-.028*k)+U*.016,origin+U*.007,LIGHT if k!=1 else WING)
		m.pole(eye,eye+Z*.009*side,.023,.019,LIGHT,8)
		m.pole(eye+Z*.009*side,eye+Z*.015*side,.016,.013,Color("dc4224"),7)
		for h in [-1,1]:
			var end=o+X*.272*h+Z*.234*side
			m.pole(end,end+U*.086,.019,.017,RIM,6)
	var node=m.emit(desk,stand._paint,"NestRail")
	node.visibility_range_end=29.
	return node

func make(stand,frame):
	_rack=_porch(stand,frame,SLOT,false)
	_source=stand._part(frame,stand.NEST,"SwiftBasket",SLOT)
	_source.visibility_range_end=23.
	return _source

func place(stand,j,stations,cam,t:float,dt:float):
	var d=j.dispatch
	fabric(stand,j)
	var desk=stations[d.nest.part]
	var closed=d.finished(d.nest.part) or (d.active_kind()>0 and d.origin+1==d.nest.part)
	_rack.visible=not closed
	if not closed and desk.frame.visible and _source.visible:
		_source.mesh=model(d.nest.phase())
		_source.rotation.z=.017*sin(t*7.9)*pow(maxf(0.,cos(t*1.78)),5.) if d.nest.warmth>0. else 0.
	var row=d.receipts.get(d.nest.part)
	if row==null or row[0]!=d.NEST or row[1]<70:return
	var next=stations[d.nest.part+1].frame
	if not next.visible:return
	if not _return:
		_return=_porch(stand,next,SIGNED,true)
		_nest=stand._part(next,stand.NEST,"Received",SIGNED)
		_nest.mesh=model(3 if d.nest.live() else d.nest.phase())
		_nest.visibility_range_end=28.
		if d.nest.live():
			_chick=Chick.new()
			next.add_child(_chick)
			_chick.build()
	_hello=maxf(0.,_hello-dt)
	if _answer and _hello<LISTEN-.37:
		_answer=false
		if _beside(j):j.sound.emit("nest_open" if _chick else "nest_tap")
	var hop=maxf(0.,sin((LISTEN-_hello)*PI/.56)) if _hello>LISTEN-.56 else 0.
	if not _chick:
		var pulse=maxf(0.,sin((LISTEN-_hello-.37)*PI/.36)) if _hello>LISTEN-.73 else 0.
		_nest.rotation.z=.101*sin(_hello*16.)*(pulse+.66*hop)
		return
	var local=next.to_local(cam.global_position)-SIGNED
	_chick.visible=local.length_squared()<24.*24.
	if not _chick.visible:return
	_age=maxf(0.,_age)+dt
	var wing=maxf(0.,1.-_age*.7)
	var dance=maxf(hop,.53*pow(maxf(0.,cos(t*1.47)),7.))
	_chick.position=SIGNED+U*(.262+wing*.52+.045*dance+hop*.235)+X*.044*sin(t*2.)
	_chick.rotation.y=atan2(local.x,local.z)+.2*sin(t*3.)
	_chick.pose(t,maxf(wing,hop*.84),0.,.14+.78*dance)

func leave():
	if _in_flight:_in_flight.visible=false

func flutter(stand,j,cam,t:float):
	var d=j.dispatch
	var c=d.cast
	if not _in_flight:
		_in_flight=Chick.new()
		stand.add_child(_in_flight)
		_in_flight.build()
	var n=d.nest
	var travel=clampf(n.flying/.75,0.,1.)
	var beat=sin(PI*travel)
	var tired=n.hungry and travel<=0.
	var air=c.state==c.FLYING
	var pos=c.point+U*((.39 if air else (.21 if tired else .51))+.055*sin(t*5.8))
	var toward=(j.me.p-c.point)*Vector3(1.,0.,1.)
	var aim=toward.normalized()
	var side=aim.cross(U)
	pos+=side*(.18 if air else (.035 if tired else .22))*cos(3.*t)
	pos+=U*(beat*.39)+aim*minf(2.4*beat,toward.length()*.36)
	if j.r.camera_blocked(pos) or pos.distance_squared_to(cam.global_position)<.25:return
	_in_flight.visible=true
	_in_flight.position=pos
	_in_flight.rotation.y=atan2(aim.x,aim.z)+.14*sin(t*3.7)
	_in_flight.pose(t,.14 if tired and not air else 1.,1. if tired else 0.,beat)

# A stitched vermilion band, built only when the resting point changes.
var _hem:MeshInstance3D
var _built=-1
func fabric(stand,j):
	var d=j.dispatch
	var strap=d.nest.strap
	var show=strap.visible_line(d) and j.me.rope!=0
	if _hem:_hem.visible=show
	if not show or _built==strap.revision:return
	if _hem:_hem.queue_free()
	_built=strap.revision
	var line=strap.ribbon
	var m=stand.Batch.new()
	var first=(line[1]-line[0]).cross(U).normalized()
	if first.length_squared()<.6:first=X
	var burnt=Color("912f24")
	var red=Color("fa5033")
	var end=line[-1]
	for i in range(1,line.size()):
		var a=line[i-1]
		var b=line[i]
		var side=first*(.052+.007*sin(i*1.77))
		var n=(b-a).cross(side).normalized()
		m.band(a-side,a+side,b+side,b-side,red*.85,red)
		for s in [-1,1]:
			m.pole(a+side*s,b+side*s,.012,.012,RIM,4,false)
			if i%2==0:
				var bias=n*.003*s
				m.quad(a-side+bias,a+side+bias,a.lerp(b,.21)+side+bias,a.lerp(b,.21)-side+bias,LIGHT)
	var along=(end-line[-2]).normalized()
	var edge=first*.083
	m.pole(end-edge,end+edge,.025,.025,INK,7)
	for h in [-1,1]:
		var a=end+edge*h
		m.pole(a,a+along*.105,.021,.021,RIM,7)
	m.pole(end+along*.105-edge,end+along*.105+edge,.023,.023,burnt,8)
	_hem=m.emit(stand,stand._paint,"EggStrap")
