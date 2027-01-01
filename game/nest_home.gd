extends Node3D
## Voluntary return visit to the passport desk. The signed egg and the
## fledgling have different perches. No HUD prompt, rollover or daily reset.
const Chick=preload("res://swift_chick.gd")
const Basket=preload("res://swift_post.gd")
const Shade=preload("res://parcel_site.gd")
const U=Vector3.UP
const LETTERS=Vector3(-.805,1.189,.153)
const BRASS=Vector3(1.246,1.049,.217)
var birds={}
var casework:MeshInstance3D
var _maker
var _egg=false
var _t=0.
var _near=false
var _timer=0.
var _leader=-1
var _call=false

static func seen(book)->bool:
	return book.stats.get("swift_joined",0)>0 or book.stats.get("swift_watched",0)>0

func peeping()->bool:return _egg

func setup(v):
	var book=v.book
	position=v.ridge.spots[0].p
	if book.stats.get("swift_joined",0)>0:
		var base=Node3D.new()
		add_child(base)
		base.position=BRASS
		Shade._shadow(base,v.alpha,.185,.148)
		_add(1)
	if book.stats.get("swift_watched",0)>0:
		_egg=book.stats.get("swift_home",0)==0
		_maker=Basket.new()
		casework=MeshInstance3D.new()
		add_child(casework)
		casework.position=LETTERS
		casework.scale=Vector3.ONE*.917
		casework.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		casework.mesh=_maker.model(1 if _egg else 3)
		Shade._shadow(casework,v.alpha,.28,.21)
		if not _egg:_add(0)

func _add(k:int):
	if birds.has(k):return
	var bird=Chick.new()
	add_child(bird)
	bird.build()
	bird.position=LETTERS+U*.266 if k==0 else BRASS
	bird.scale=Vector3.ONE*(.944 if k==0 else 1.18)
	birds[k]=bird

func target(k:int)->Vector3:
	if birds.has(k):return birds[k].global_position+U*.15
	if k==0 and _egg:return casework.global_position+U*.245
	return Vector3.INF

func _within(j)->bool:
	return j.aboard and j.photo_left<=0. and j.me.p.distance_squared_to(global_position)<3.6*3.6 and j.me.p.z>global_position.z+.33

func pick(j,cam,pos:Vector2)->String:
	if not visible or not _within(j):return ""
	var eye=cam.global_position
	for k in [0,1]:
		var at=target(k)
		if not at.is_finite() or cam.is_position_behind(at) or eye.z<at.z-.17:continue
		var screen=cam.unproject_position(at)
		var reach=screen.distance_to(cam.unproject_position(at+cam.global_basis.x*.183))
		if pos.distance_to(screen)<=maxf(28.,reach):return "homebird|"+str(k)
	return ""

func greet(j,k:int):
	if not _within(j) or not target(k).is_finite() or not visible:return
	if k==0 and _egg:
		# Only a committed hatch can displace the egg. The run slot
		# remains untouched on board, even after a later delivery.
		if j.book.replaying:return
		var had=j.book.stats.has("swift_home")
		j.book.best("swift_home",1)
		if not j.persist():
			if had:j.book.stats.swift_home=0
			else:j.book.stats.erase("swift_home")
			return
		casework.mesh=_maker.model(3)
		casework.rotation.z=0.
		_egg=false
		_add(0)
		j.sound.emit("nest_open")
	elif _timer>.87:return
	else:j.sound.emit("nest_fed")
	_timer=1.27
	_leader=k
	_call=true

func tick(v,dt:float):
	var j=v.sim
	visible=not v.world.indoors and not v.showcase and j.photo_left<=0. and j.me.p.distance_squared_to(global_position)<19.*19.
	if not visible:return
	_t+=dt
	_timer=maxf(0.,_timer-dt)
	var on_desk=_within(j)
	if on_desk and not _near and _timer<.05:_timer=1.
	_near=on_desk
	if _call and _timer<.83:
		_call=false
		if _near:
			if _egg:j.sound.emit("nest_tap")
			elif birds.size()>1:j.sound.emit("nest_open" if _leader==1 else "nest_fed")
	if _egg:
		var rock=pow(maxf(0.,sin(_t*1.97)),4.)
		casework.rotation.z=.053*sin(_t*16.)*rock
	for k in birds:
		var bird=birds[k]
		var b=LETTERS+U*.266 if k==0 else BRASS
		var delay=.43 if k!=_leader else 0.
		var s=clampf((1.27-_timer-delay)/.67,0.,1.)
		var joy=pow(sin(PI*s),2.)
		var wing=joy*(1. if k==_leader else .61)
		var watch=j.me.p-global_position-b
		var end=clampf(atan2(watch.x,watch.z),-.99,.99) if _near else (.28 if k==0 else -.36)
		bird.rotation.y=lerp_angle(bird.rotation.y,end,1.-exp(-dt*6.1))
		bird.position=b+U*(.205*wing)+Vector3.RIGHT*(.087 if k==0 else -.132)*wing
		bird.pose(_t+k*1.31,wing,0.,joy)
