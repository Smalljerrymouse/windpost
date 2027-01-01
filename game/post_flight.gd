extends Node3D
## Visuals only. Ground, wind, reach and return are owned by post_cast.
## One reusable parcel and one depth-tested scattering of eight guide dots.
const Site=preload("res://parcel_site.gd")
const Gull=preload("res://letter_gull.gd")
const Tide=preload("res://tide_art.gd")
const U=Vector3.UP
const XZ=Vector3(1,0,1)
const HALF=[0.,.151,.23,.245,.215]
var _parcel:MeshInstance3D
var _shade:Node3D
var _dots:MultiMeshInstance3D
var _bird:Node3D
var _friend:MeshInstance3D
var _tag:MeshInstance3D
var _kind=0
var _raise=0.
var cradled:Node3D


func setup(stand):
	_parcel=stand._part(self,stand.PLAN,"PostInTransit",Vector3.ZERO)
	_parcel.visible=false
	var alpha=stand._paint.duplicate()
	alpha.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	_shade=Node3D.new()
	add_child(_shade)
	Site._shadow(_shade,alpha,.353,.276)
	var ribbon=stand.Batch.new()
	var o=U*.29
	ribbon.pole(Vector3.ZERO,o,.009,.007,stand.BRASS,5)
	for i in [-1,1]:
		var b=Vector3(i*.082,.057,.016)
		var c=Vector3(i*.139,.094,.027)
		ribbon.band(o,o+U*.056,o+b+U*.037,o+b,stand.RED,stand.RED)
		ribbon.band(o+b,o+b+U*.037,o+c+U*.038,o+c,stand.RED,stand.CREAM)
	_tag=ribbon.emit(self,stand._paint,"RedTwill")
	_dots=MultiMeshInstance3D.new()
	add_child(_dots)
	_dots.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var ball=SphereMesh.new()
	ball.radial_segments=8
	ball.rings=3
	ball.radius=1.
	ball.height=2.
	ball.material=stand._paint
	var marks=MultiMesh.new()
	marks.transform_format=MultiMesh.TRANSFORM_3D
	marks.use_colors=true
	marks.mesh=ball
	marks.instance_count=8
	_dots.multimesh=marks
	for i in 8:marks.set_instance_color(i,stand.CREAM.lerp(stand.GOLD,i/7.))

func _aim(j,d,cam,dt:float,fp:bool):
	var cast=d.cast
	var look=-cam.global_basis.z
	var dots=cast.arc(j,d,look)
	var m=_dots.multimesh
	# On a steep throw the far side of the arc folds over itself on screen.
	# Keep only the separated part and never draw over a wall.
	var shown=0
	var prev=Vector2.INF
	var gap=cam.get_viewport().get_visible_rect().size.y*.015
	for k in dots.size():
		if cam.is_position_behind(dots[k]):continue
		var pt=cam.unproject_position(dots[k])
		if shown>0 and pt.distance_to(prev)<gap:continue
		prev=pt
		var r=(.012+.005*k)*(1.-.41*smoothstep(4.,8.,k))
		m.set_instance_transform(shown,Transform3D(Basis.from_scale(Vector3.ONE*r),dots[k]))
		shown+=1
	m.visible_instance_count=shown
	_raise=minf(1.,_raise+dt*6.)
	_hold(j,cam,fp,look,smoothstep(0.,1.,_raise))

func _hold(j,cam,fp:bool,look:Vector3,lift:float):
	if fp:
		var rock=0.
		if _kind==j.dispatch.NEST:
			var n=j.dispatch.nest
			rock=.036*sin(j.clock*18.)*maxf(n.echo,.24 if n.phase()==1 else 0.)
		var b=Basis.from_euler(Vector3(-.23,.05,rock)).scaled(Vector3.ONE*(.241 if _kind==j.dispatch.NEST else .26))
		var h=-.099+sin(j.clock*2.1)*.0015-.153*(1.-lift)
		_parcel.global_transform=cam.global_transform*Transform3D(b,Vector3(0,h,-.236)-b.y*HALF[_kind])
	else:
		var forward=(look*XZ).normalized()
		var b=Basis(U,atan2(-forward.x,-forward.z))
		_parcel.transform=Transform3D(b,j.dispatch.cast.hand(j.me)+forward*.505-U*(HALF[_kind]+.095))

func _lift(stand,j,c,cam,dt:float):
	var v=(c.hand(j.me)-c.return_from)*XZ
	var yaw=atan2(-v.x,-v.z) if v.length_squared()>.001 else c.bearing+PI
	var f=c.elapsed/c.returning_for
	var t=j.clock*18.
	var pos=c.point+U*(HALF[_kind]+.157+.32*(1.-smoothstep(0.,.14,f))+.017*sin(t))
	var size=smoothstep(0.,.115,f)*(1.-smoothstep(.76,.965,f))
	if size<.015 or pos.distance_squared_to(cam.global_position)<.46 or j.r.camera_blocked(pos):return
	if c.with_gull:
		if not _friend:
			_friend=MeshInstance3D.new()
			_friend.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(_friend)
		_friend.visible=true
		_friend.mesh=Tide._model("flap" if cos(t)>-.38 else "gull")
		_friend.transform=Transform3D(Basis.from_euler(Vector3(-.14,yaw+PI,.1*cos(t))).scaled(Vector3.ONE*1.72*size),pos)
	else:
		if not _bird:
			_bird=Gull.new()
			add_child(_bird)
			_bird.build(stand._paint)
		_bird.visible=true
		_bird.fly(dt,pos,yaw,j.clock,7)
		_bird.position=pos
		_bird.rotation.y=yaw
		_bird.scale=Vector3.ONE*1.12*size

func tick(stand,j,cam,dt:float,fp:bool):
	var d=j.dispatch
	var c=d.cast
	var received=c.catch_left>0. and j.me.state in ["idle","run"] and j.me.ground>=0
	if _friend:_friend.visible=false
	if _bird:_bird.visible=false
	visible=d.active_kind()!=0 and (c.aiming or c.away() or received)
	if not visible:
		_raise=0.
		return
	if _kind!=d.active_kind():
		_kind=d.active_kind()
		_parcel.mesh=stand._mesh(_kind)
	var swift=_kind==d.NEST and d.nest.live() and c.state in [c.FLYING,c.LANDED]
	if cradled:cradled.visible=false
	if _kind==d.NEST:
		var held=d.nest.live() and fp and (c.aiming or received)
		_parcel.mesh=stand.roost.model(3 if swift or held else d.nest.phase())
		if held:
			if not cradled:
				cradled=preload("res://swift_chick.gd").new()
				_parcel.add_child(cradled)
				cradled.build()
				cradled.scale=Vector3.ONE*1.15
			cradled.visible=true
			cradled.position=Vector3(0.,.164,.031)
			cradled.rotation.y=.068*sin(j.clock*2.36)
			cradled.pose(j.clock,0.,1. if d.nest.hungry else 0.,d.nest.echo*.61)
	_parcel.visible=true
	_shade.visible=false
	_tag.visible=false
	_dots.visible=c.aiming
	if c.aiming:
		_aim(j,d,cam,dt,fp)
		return
	_raise=0.
	if received:
		var lift=smoothstep(.0,.18,.58-c.catch_left)*smoothstep(0.,.23,c.catch_left)
		_hold(j,cam,fp,-cam.global_basis.z,lift)
		if not fp:_parcel.visible=lift>.35
		return
	var b=Basis(U,c.bearing)*Basis(Vector3.RIGHT,-c.spin)
	if _kind==d.NEST and c.state==c.FLYING:
		# Keep the open basket upright on a throw.
		b=Basis(U,c.bearing)*Basis(Vector3.RIGHT,.13*sin(c.spin))
	var center=c.point
	if c.state==c.LANDED:
		var n=U if c._bridge or c._pad else j.r.footing(center).normalized()
		b=Basis(Quaternion(U,n))*b
		_shade.transform=Transform3D(b,center-U*c.RAD)
		_shade.visible=true
		center=_shade.position+n*HALF[_kind]
		var breeze=clampf(j.r.wind(j.clock)*.045,-.45,.45)
		_tag.visible=_kind!=d.NEST
		_tag.transform=Transform3D(Basis.from_euler(Vector3(.12*sin(j.clock*4.),cam.rotation.y,-breeze+.09*sin(j.clock*5.))),center+n*(HALF[_kind]-.04))
	elif c.state==c.RETURNING:
		var f=c.elapsed/c.returning_for
		b=Basis(U,c.bearing)*Basis(Vector3.BACK,.1*sin(f*TAU*2.))
		if j.r.camera_blocked(c.point):
			_parcel.visible=false
			return
		_lift(stand,j,c,cam,dt)
	if swift:stand.roost.flutter(stand,j,cam,j.clock)
	var size=smoothstep(.21,.53,center.distance_to(cam.global_position)) if fp else 1.
	_parcel.visible=size>.015
	if _parcel.visible:
		b=b.scaled(Vector3.ONE*size)
		_parcel.transform=Transform3D(b,center-b.y*HALF[_kind])
