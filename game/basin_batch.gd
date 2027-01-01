extends RefCounted
## Append-only unindexed attributes with shared vertices inside each strip.
## All dressing for a crossing is batched by material. No physics nodes.
var points=PackedVector3Array()
var st=PackedVector2Array()
var flow=PackedVector2Array()
var ink=PackedColorArray()
var index=PackedInt32Array()

func point(p:Vector3,uv:Vector2,h:Vector2,c:Color):
	points.append(p)
	st.append(uv)
	flow.append(h)
	ink.append(c)

func quad():
	var i=points.size()-4
	index.append_array(PackedInt32Array([i,i+1,i+2,i,i+2,i+3]))

func tri(a:Vector3,b:Vector3,c:Vector3,tint:Color):
	var i=points.size()
	point(a,Vector2.ZERO,Vector2.ZERO,tint)
	point(b,Vector2.ZERO,Vector2.ZERO,tint)
	point(c,Vector2.ZERO,Vector2.ZERO,tint)
	index.append_array(PackedInt32Array([i,i+1,i+2]))

func install(owner:Node3D,w,group:Array,id:String,source:String,tier:int,reach:float,extent:float=8.):
	if index.is_empty():return
	var arrays=[]
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX]=points
	arrays[Mesh.ARRAY_TEX_UV]=st
	arrays[Mesh.ARRAY_TEX_UV2]=flow
	arrays[Mesh.ARRAY_COLOR]=ink
	arrays[Mesh.ARRAY_INDEX]=index
	var geom=ArrayMesh.new()
	geom.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	var mat=owner.fluid_material(id,source,w)
	var mesh=MeshInstance3D.new()
	mesh.name=id+"_"+str(w.k)
	mesh.mesh=geom
	mesh.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mesh.material_override=mat
	mesh.custom_aabb=geom.get_aabb().expand(Vector3(0,w.water-2.,-w.d)).grow(extent)
	owner.add_child(mesh)
	group.append([mesh,mat,tier,reach])


# Intersect a physical underside rib, then continue up its side.
static func spoke(t,k:int,y:float)->Vector3:
	var prev:Vector3=t.bottom[0]
	for i in t.RINGS:
		var q:Vector3=t.bottom[1+k+i*t.edge.size()]
		if q.y>y+.001 and prev.y<=y:
			return prev.lerp(q,(y-prev.y)/(q.y-prev.y))
		prev=q
	return Vector3(prev.x,y,prev.z)
