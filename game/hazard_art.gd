extends Node3D
## The host supplies phases and timings. No visual state changes gameplay.
const Form=preload("res://hazard_form.gd")
var sim
var mat:Material
var rigs=[]
var _route
var _members=0

func build(session,material:Material):
	sim=session
	mat=material
	_sync()

func _hazards()->Array:
	if not sim: return []
	var wild=sim.get("wild")
	if wild==null: return []
	return wild.hazards

func _sync():
	for rig in rigs:
		if is_instance_valid(rig): rig.free()
	rigs.clear()
	_route=sim.r if sim else null
	var hazards=_hazards()
	_members=hazards.size()
	for data in hazards:
		var obj=Form.new()
		add_child(obj)
		obj.assemble(data,_route,mat)
		obj.visible=false
		rigs.append(obj)

func tick(_dt:float,ref_pos:Vector3,low:bool):
	var hazards=_hazards()
	if not sim: return
	if _route!=sim.r or hazards.size()!=_members: _sync()
	if rigs.is_empty(): return
	var time=float(sim.clock)
	for i in rigs.size():
		var data=hazards[i]
		var rig=rigs[i]
		if not rig.matches(data):
			_sync()
			return
		var dist=ref_pos.distance_squared_to(data.p)
		if dist>(38.*38. if low else 68.*68.):
			if rig.visible: rig.visible=false
			continue
		if not rig.visible: rig.visible=true
		var detail=dist<(18.*18. if low else 33.*33.)
		var lod=2 if detail and not low else 1 if detail or (not low and dist<45.*45.) else 0
		rig.update_pose(data,time,lod,ref_pos)
