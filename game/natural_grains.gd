extends RefCounted
## The climate, relief and sky share the same numerical fields. Keep the
## active mip chain only. Each live material is swapped in one frame, without
## rebuilding geometry or changing the field key or any survival variables.
const Presets=preload("res://field_quality.gd")
var small:bool=Presets.applied_low()
var clients={}
var active={}
func _get_field(k:String)->Texture2D:
	if not active.has(k):
		var name_=("res://lite_earth_" if small else "res://earth_")+k+".png"
		active[k]=load(name_)
	return active[k]
func bind(mat:ShaderMaterial,slot:StringName,k:String):
	if not clients.has(k):clients[k]=[]
	clients[k].append([mat,slot])
	mat.set_shader_parameter(slot,_get_field(k))
func apply(low:bool):
	if low==small:return
	small=low
	active.clear()
	for k in clients:
		var texture=_get_field(k)
		for pair in clients[k]:
			pair[0].set_shader_parameter(pair[1],texture)
