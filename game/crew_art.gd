extends Node3D
## Visual replicas only. All interaction goes back through the body owner.
const U=Vector3.UP
const Fruit=preload("res://parcels.gd")
const Paper=preload("res://windletter_art.gd")
const HALF=[0.,.151,.23,.245,.215]
var _paper
var _live={}
var _used={}
var _step=0.
const Rest=preload("res://resting_pose.gd")
const Griddle=preload("res://griddle_art.gd")
var _tray
var _stoves={}
var _pans={}

# If two portions have just arrived, show a single pan. The reliable
# cooking decision will either combine them or bounce one off the lip.
func _griddle(j,key,row):
	var b=j.dispatch.bait
	var pan=b.kitchen.hearth(row[2],.15)
	if pan<0 or not Rest.FORM.has(row[1]):return
	var fire=b.kitchen.fires[pan]
	var in_use=_pans.has(pan)
	_pans[pan]=true
	if not in_use:
		if not _stoves.has(pan):
			var m=MeshInstance3D.new()
			if _tray==null:_tray=Griddle.new().plate()
			m.mesh=_tray
			m.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(m)
			_stoves[pan]=m
		_stoves[pan].position=fire
		_stoves[pan].visible=true
	var x=_live[key]
	var fit=Rest.FORM[row[1]]
	var rot=Basis(Quaternion(fit[0],U))*x.root.model.basis.inverse()
	var pos=fire+U*Griddle.FLOOR_Y-fit[1]*fit[2]
	if in_use:pos+=Vector3(.064,.18,-.045)
	x.root.transform=Transform3D(rot.scaled(Vector3.ONE*fit[2]),pos)

func _node(key,kind,mesh,point,spin):
	_used[key]=true
	var entity=_live.get(key)
	if entity==null or entity.kind!=kind:
		if entity!=null:entity.root.queue_free()
		var root
		var offset=Vector3.ZERO
		var factor=1.
		if kind>0:
			root=Fruit.new()
			add_child(root)
			root.build(kind)
			if root.distant:root.distant.hide()
			root.model.visibility_range_end=0.
			var box=root.model.mesh.get_aabb()
			offset=root.model.basis*box.get_center()
			factor=.40/maxf(.01,box.size[box.size.max_axis_index()])
		else:
			root=MeshInstance3D.new()
			add_child(root)
			root.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			root.mesh=mesh
			if kind<0:offset=U*HALF[-kind]
		entity={"root":root,"kind":kind,"center":point,"offset":offset,"factor":factor}
		_live[key]=entity
	elif kind<=0 and entity.root.mesh!=mesh:entity.root.mesh=mesh
	entity.center=point if point.distance_squared_to(entity.center)>9. else entity.center.lerp(point,_step)
	var rot=spin.scaled(Vector3.ONE*entity.factor)
	entity.root.transform=Transform3D(rot,entity.center-rot*entity.offset)

func tick(stand,j,cam,dt):
	_used.clear()
	_pans.clear()
	for stove in _stoves.values():stove.visible=false
	for x in j.dispatch.bait.slots:
		if x.pan>=0:_pans[x.pan]=true
	_step=1.-exp(-24.*dt)
	var eye=cam.global_position
	for who in j.crew.others:
		if not j.players.has(who):continue
		var data=j.players[who]
		var v=j.crew.others[who].view
		var held=data.get("supply",0)
		if held>0 and held<=64 and data.s in ["idle","run"] and not data.lost and not data.down and eye.distance_squared_to(data.p)<24.*24.:
			var facing=Basis(U,data.f)
			var q=data.p+facing*Vector3(0.,1.12,-.53)
			_node(Vector2i(who,-1),held,null,q,facing.scaled(Vector3.ONE*.80))
		var kind=int(v[0])
		if kind>0 and not data.lost:
			var state=v[1]
			var base=Basis(U,data.f)
			var center=v[2]
			if state==0 or state==4:
				center=data.p+base*Vector3(.0,1.065,-.505 if state==4 else .53)
				if state==0:base=base.rotated(U,PI)
			elif state==2:center+=U*(HALF[kind]-.215)
			elif kind!=4:base=base*Basis(Vector3.RIGHT,-v[7])
			if center.distance_squared_to(eye)<44.*44.:
				var mesh=stand.roost.model(v[8]) if kind==4 else stand._mesh(kind)
				_node(Vector2i(who,0),-kind,mesh,center,base)
		for row in v[5]:
			if eye.distance_squared_to(row[2])>35.*35.:continue
			var mesh=null
			if row[1]==0:
				if not _paper:_paper=Paper.new()
				mesh=_paper.packet(j.r.zone,0)
			var spin=row[8]
			var key=Vector2i(who,row[0])
			var point=row[2]
			if not row[6] and row[3].length_squared()>4.:
				var since=clampf(j.crew._time-j.crew.others[who].until+1.6,0.,.09)
				var target=point+row[3]*since
				if not j.r.camera_blocked(target):point=target
			_node(key,row[1],mesh,point,Basis.from_euler(Vector3(spin,spin*.51,.18)))
			if row[6]:_griddle(j,key,row)
	for key in _live.keys():
		if not _used.has(key):
			_live[key].root.queue_free()
			_live.erase(key)

func pick(j,cam,pos):
	var b=j.dispatch.bait
	if not b.hands(j):return ""
	var best=INF
	var result=""
	for who in j.crew.others:
		for row in j.crew.others[who].view[5]:
			if not row[7] or not b.within(j,row[2]):continue
			var at=row[2]
			if cam.is_position_behind(at) or not b.unobstructed(j.r,cam.global_position,at+U*.046):continue
			var screen=cam.unproject_position(at)
			var limit=maxf(cam.get_viewport().get_visible_rect().size.y*.038,screen.distance_to(cam.unproject_position(at+cam.global_basis.x*.23)))
			var distance=screen.distance_to(pos)/limit
			if distance<1. and distance<best:
				result="ground|%d|%d"%[who,row[0]]
				best=distance
	return result
