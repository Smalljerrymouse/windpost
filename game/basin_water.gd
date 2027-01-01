extends Node3D
## Synced opaque hazard surface and purely visual local details.
## Never modify a crossing, terrain sample, RNG or collider here.
const Bay=preload("res://basin.gd")
const Grade=preload("res://field_quality.gd")
const Surface=preload("res://basin_surface.gd")
const Rim=preload("res://basin_rim.gd")
const Tendrils=preload("res://basin_tendrils.gd")
const Plume=preload("res://basin_plume.gd")
var streams=[]
var accents=[]
var fields={}
var grains=preload("res://natural_grains.gd").new()
var field_key=""
var marks
var wave:Shader

func build(r,material=null):
	if material==null:
		material=StandardMaterial3D.new()
		material.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
		material.vertex_color_use_as_albedo=true
		material.cull_mode=BaseMaterial3D.CULL_DISABLED
	marks=preload("res://channel_signs.gd").new()
	add_child(marks)
	marks.build(r,material)
	if r.crossings.ranges.is_empty():return
	var kind=r.crossings.ranges[0].basin_kind
	wave=preload("res://shader_depot.gd").take(Surface.source(kind))
	field_key="nimbus" if kind==10 else ("swell" if kind==8 else "cinder")
	for w in r.crossings.ranges:
		var mesh=MeshInstance3D.new()
		var data=ArrayMesh.new()
		var v=PackedVector3Array()
		var idx=PackedInt32Array()
		var left=-132.
		var a=w.approach-6.
		var b=w.exit+6.
		var nx=88
		var nz=ceili((b-a)/3.)
		for j in nz+1:
			var z=-lerpf(a,b,j/float(nz))
			for i in nx+1:
				var x=left+i*3.
				v.append(r.point(x,z))
				if i==0 or j==0:continue
				var n=v.size()-1
				idx.append_array(PackedInt32Array([n-nx-2,n-nx-1,n,n-nx-2,n,n-1]))
		var arr=[]
		arr.resize(Mesh.ARRAY_MAX)
		arr[Mesh.ARRAY_VERTEX]=v
		arr[Mesh.ARRAY_INDEX]=idx
		data.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arr)
		mesh.mesh=data
		var mat=ShaderMaterial.new()
		mat.shader=wave
		grains.bind(mat,"field",field_key)
		grains.bind(mat,"nimbus","nimbus")
		mat.set_shader_parameter("origin",float(w.d))
		mat.set_shader_parameter("offset",Vector2(w.cycle,fposmod(w.d*.071+r.terrain_seed*.001,1.)))
		mat.set_shader_parameter("tide",float(w.water))
		mesh.material_override=mat
		mesh.custom_aabb=AABB(Vector3(left-1.,w.water-3.,-b-1.),Vector3(266.,7.,b-a+2.))
		mesh.name="Water_"+str(w.k)
		mesh.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mesh)
		streams.append([w,mat,mesh])
		var group=[]
		Rim.new().build(self,r,w,group)
		if kind==8:Tendrils.new().build(self,r,w,group)
		else:Plume.new().build(self,r,w,group)
		accents.append(group)

func fluid_material(id:String,source:String,w)->ShaderMaterial:
	if not fields.has(id):
		var shader=preload("res://shader_depot.gd").take(source)
		fields[id]=shader
	var mat=ShaderMaterial.new()
	mat.shader=fields[id]
	grains.bind(mat,"field",field_key)
	grains.bind(mat,"nimbus","nimbus")
	mat.set_shader_parameter("datum",float(w.water))
	mat.set_shader_parameter("tide",float(w.water))
	return mat

func tick(t:float,pos:Vector3,low:bool):
	grains.apply(low)
	marks.tick(t,pos,low)
	var grade=Grade.level_from_low(low)
	for i in streams.size():
		var entry=streams[i]
		var w=entry[0]
		var mat=entry[1]
		entry[2].visible=-pos.z>w.approach-(156. if low else 221.) and -pos.z<w.exit+(161. if low else 217.)
		if not entry[2].visible:
			for accent in accents[i]:accent[0].visible=false
			continue
		var tide=Bay.water_level(w,t)
		var phase=fposmod(t/[17.,16.,12.][w.basin_kind-8]+w.cycle,1.)
		var clock=fposmod(t,1024.)
		_stamp(mat,tide,phase,clock,grade)
		mat.set_shader_parameter("swell",(tide-w.water)*.4)
		var dist=maxf(w.approach+pos.z,-pos.z-w.exit)
		for accent in accents[i]:
			accent[0].visible=grade>=accent[2] and dist<accent[3]
			if accent[0].visible:_stamp(accent[1],tide,phase,clock,grade)

func _stamp(mat:ShaderMaterial,tide:float,phase:float,clock:float,grade:int):
	mat.set_shader_parameter("tide",tide)
	mat.set_shader_parameter("phase",phase)
	mat.set_shader_parameter("clock",clock)
	mat.set_shader_parameter("grade",grade)
