extends RefCounted
## Mesh selection is independent of the historical transform stream.
## A shared template per species and size class, no per-tree scene nodes.
const Species=preload("res://grove_species.gd")
const Detail=preload("res://grove_detail.gd")
const M=preload("res://grove_mesh.gd")
const VIEW=[
	[139.,130.,0.,47.,23.,30.],
	[183.,178.,0.,62.,31.,38.],
	[235.,230.,0.,79.,42.,51.],
	[249.,245.,0.,89.,49.,59.]]
const MID=[0.,42.,74.,93.]
const NEAR=[0.,0.,25.,49.]
var maker=Species.new()
var templates={}
var patches=[]
var bounds=[]
var anchor
var level=-1
var eye=Vector3(0.,-9999.,0.)
var triangles={}
var material_for={}
var near_stands=0
var middle_stands=0

func plant(w,kind:int,flex:float)->ArrayMesh:
	maker.setup(w.zone)
	var material=M.material(w,true)
	material.set_shader_parameter("flex",flex)
	material.set_shader_parameter("woody",kind<=1)
	material.set_shader_parameter("season",.93 if w.zone in [1,5] else (.333 if w.zone in [0,6,7,8] else 0.))
	material.set_shader_parameter("limit",VIEW[2][kind])
	material_for[kind]=material
	var models=[]
	for rank in 3:
		if rank==2 and kind==4:
			models.append(models[1])
		else:models.append(maker.make(kind,rank,material))
	templates[kind]=models
	var sizes=[]
	for model in models:sizes.append(model.surface_get_array_index_len(0)/3)
	triangles[kind]=sizes
	return models[0]

func attach(w,draws:Array):
	anchor=w.mid
	for group in draws:
		var kind=group[1]
		if not templates.has(kind):continue
		var mesh=group[0].multimesh
		var boundary=mesh.custom_aabb
		patches.append([mesh,kind,group[0],group[2],0])
		bounds.append(boundary)
	tick(false)

func tick(low:bool):
	var next=Detail.get_level(low)
	var dirty=next!=level
	if dirty:
		level=next
		for k in material_for:
			var mat:ShaderMaterial=material_for[k]
			mat.set_shader_parameter("limit",VIEW[level][k])
			mat.set_shader_parameter("wind_scale",[.71,.89,1.,1.][level])
		for e in patches:
			e[2].visibility_range_end=VIEW[level][e[1]]+e[3]
	var cam:Camera3D=anchor.get_viewport().get_camera_3d() if is_instance_valid(anchor) and anchor.is_inside_tree() else null
	var pos=cam.global_position if cam else Vector3.ZERO
	if not dirty and (level==0 or eye.distance_squared_to(pos)<5.76):return
	eye=pos
	near_stands=0
	middle_stands=0
	for i in patches.size():
		var e=patches[i]
		var tree=e[1]<=1
		var tile:AABB=bounds[i]
		var d2=pos.distance_squared_to(pos.clamp(tile.position,tile.end))
		var band=0
		if level>0:
			var regular=MID[level]*(1. if tree else .42)+(3. if e[4]>0 else 0.)
			if d2<regular*regular:band=1
			if level>1:
				var close=NEAR[level]*(1. if tree else .51)+(3. if e[4]==2 else 0.)
				if d2<close*close:band=2
		if band==2:near_stands+=1
		elif band==1:middle_stands+=1
		if band!=e[4]:
			e[0].mesh=templates[e[1]][band]
			e[4]=band

func stats()->Dictionary:
	return {"detail":level,"models":triangles,"near_stands":near_stands,"mid_stands":middle_stands,"all_stands":patches.size()}
