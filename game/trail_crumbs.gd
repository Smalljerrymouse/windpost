extends Node3D
## A model is built once and reused across releases. Only the aim copy is
## camera relative. Every cast, scent and pickup uses world coordinates.
const Model=preload("res://parcels.gd")
const U=Vector3.UP
const Rest=preload("res://resting_pose.gd")
const Griddle=preload("res://griddle_art.gd")
const TRAY_TOP=Griddle.FLOOR_Y
var tray
const Shadow=preload("res://parcel_site.gd")
const EMPTY=Vector3.INF
var display=[]
var _alpha
var _aim
var letter=preload("res://windletter_view.gd").new()
var shimmer=preload("res://trail_shimmer.gd").new()
var _installed=false

func _object():
	var fruit=Model.new()
	add_child(fruit)
	var bed=Node3D.new()
	add_child(bed)
	Shadow._shadow(bed,_alpha,.265,.198)
	bed.visible=false
	return {"node":fruit,"bed":bed,"item":0,"span":.4,"offset":Vector3.ZERO,"back":Basis.IDENTITY,"plate":null,"shade":bed.get_child(0),"id":-1}

func setup(paint:Material):
	_alpha=paint.duplicate()
	_alpha.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	add_child(letter)
	add_child(shimmer)
	shimmer.setup(paint)
	_aim=_object()

func _change(o,id:int):
	if o.item==id:return
	o.item=id
	var fruit=o.node
	fruit.build(id)
	if fruit.distant:fruit.distant.hide()
	fruit.model.visibility_range_end=0.
	var bounds=fruit.model.mesh.get_aabb()
	o.span=maxf(.01,bounds.size[bounds.size.max_axis_index()])
	o.offset=fruit.model.basis*bounds.get_center()
	o.back=fruit.model.basis.inverse()

func _plate(o,at:Vector3):
	if tray==null:tray=Griddle.new().plate()
	if o.plate==null:
		o.plate=MeshInstance3D.new()
		o.plate.mesh=tray
		o.plate.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(o.plate)
	o.plate.position=at
	o.plate.visible=true

func _seat(o,x,n:Vector3,floor_at:Vector3,pan:bool):
	var fit=Rest.FORM[x.item]
	var roll=0. if pan else clampf((x.velocity.length()-.14)*.71,0.,1.)
	var tilt=Basis(Quaternion(U,n))
	# Turn with the object, never the camera. Cancel the pickup's
	# decorative thumbnail tilt before putting a real face on the ground.
	var turn=tilt*Basis(U,0. if pan else x.spin*.72)
	var rotation=turn*Basis(Quaternion(fit[0],U))*o.back
	var size=fit[2]
	var base=floor_at-turn*fit[1]*size
	if roll>0.:
		var motion=turn*Basis(Vector3.RIGHT,sin(x.spin)*1.08)
		var rolling_size=.4/o.span
		var center=floor_at+n*.196
		base=base.lerp(center-motion*o.offset*rolling_size,roll)
		size=lerpf(size,rolling_size,roll)
		rotation=rotation.slerp(motion,roll)
	o.node.transform=Transform3D(rotation.scaled(Vector3.ONE*size),base)
	o.bed.visible=pan or not x.wet
	o.bed.transform=Transform3D(tilt.scaled(Vector3.ONE*(.65 if pan else 1.)),floor_at)
	o.shade.position.y=.003 if pan else .017

func _show(b,o,s):
	var x=s.body
	_change(o,x.item)
	o.node.visible=true
	o.id=s.id
	o.bed.visible=false
	if o.plate!=null:o.plate.visible=false
	var q:Vector3=x.point
	if s.pan>=0:
		var anchor=b.kitchen.fires[s.pan]
		_plate(o,anchor)
		_seat(o,x,U,anchor+U*TRAY_TOP,true)
		return
	if x.grounded:
		var n=x.normal.normalized()
		if n.y<.48:n=U
		_seat(o,x,n,q-U*x.HEIGHT+n*.002,false)
		return
	var orient=Basis.from_euler(Vector3(x.spin,x.spin*.51,.18))
	if x.wet:orient=Basis.from_euler(Vector3(.32*sin(x.spin),x.spin,.21))
	var rot=orient.scaled(Vector3.ONE*(.40/o.span))
	o.node.transform=Transform3D(rot,q-rot*o.offset)

func _aim_spot(b,s)->Vector3:
	var x=s.body
	if x.item==0:return letter.point(b,s)
	if s.pan>=0:return b.kitchen.fires[s.pan]+U*(TRAY_TOP+Rest.FORM[x.item][3]*.5)
	if x.grounded and x.velocity.length_squared()<.02:
		return x.point-U*x.HEIGHT+x.normal*(Rest.FORM[x.item][3]*.5)
	return x.point

func tick(j,b,cam,fp:bool):
	if not _installed:
		if b.letter.sites.is_empty() and not b.visible():return
		letter.setup(j,b.letter,_alpha)
		_installed=true
	letter.tick(j,b,cam)
	shimmer.tick(j,b,cam,fp)
	_aim.node.visible=b.aiming
	if b.aiming:
		_change(_aim,b.item)
		var scale=(.069 if fp else .32)/_aim.span
		var rot=Basis.from_euler(Vector3(-.2,.2,.13)).scaled(Vector3.ONE*scale)
		if fp:_aim.node.global_transform=cam.global_transform*Transform3D(rot,Vector3(0,-.093,-.237)-rot*_aim.offset)
		else:_aim.node.transform=Transform3D(rot,b.Cast.hand(j.me)-cam.global_basis.z*.53-rot*_aim.offset)
	var count=0
	for s in b.slots:
		if s.body.item==0 or s.body.point.distance_squared_to(cam.global_position)>38.*38.:continue
		if count>=display.size():display.append(_object())
		_show(b,display[count],s)
		count+=1
	for i in range(count,display.size()):
		display[i].node.visible=false
		display[i].bed.visible=false
		if display[i].plate!=null:display[i].plate.visible=false

func _target(j,b,cam,pos:Vector2,q:Vector3,span:float,body:Vector3=Vector3.INF)->float:
	if not q.is_finite() or cam.is_position_behind(q):return INF
	var at=cam.global_position
	var dist=q.distance_to(at)
	if dist>10. or dist<.09:return INF
	var px=cam.get_viewport().get_visible_rect().size.y/720.
	var radius=maxf(26.*px,cam.unproject_position(q+cam.global_basis.x*span).distance_to(cam.unproject_position(q)))
	var length=cam.unproject_position(q).distance_to(pos)
	if length>radius:return INF
	# Use the folded paper for the tap. The padded camera test uses the
	# physical body, with an exact low ray to keep a real lip in the way.
	if body.is_finite() and body!=q and not b.PathCheck.line(j.r,at,q+U*.046):return INF
	if not b.unobstructed(j.r,at,(body if body.is_finite() else q)+U*.046):return INF
	return length/radius+dist*.016

func pick(j,cam,pos:Vector2)->String:
	var b=j.dispatch.bait
	if not _installed or not b.hands(j):return ""
	var best=INF
	var choice=""
	for s in b.slots:
		if not b.can_touch(j,s):continue
		var q=_aim_spot(b,s)
		var f=_target(j,b,cam,pos,q,.237,s.body.point)
		if f<best:
			choice="scoop|%d"%s.id
			best=f
	if b.letter.mode==b.letter.HUNG:
		var q=letter.header(b)
		if q.is_finite() and b.within(j,q) and _target(j,b,cam,pos,q,.263)<best:
			choice="wing|%d"%b.letter.part
	return choice
