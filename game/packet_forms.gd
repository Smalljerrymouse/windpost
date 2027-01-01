extends RefCounted
## The title screen and the boarding scene are built successively. Keep a
## weak handle to their identical, immutable ArrayMeshes and shaders during that hand-off.
## No camera, node, material state, achievements or routes cross between them.
static var previous:WeakRef
var footprint:Array
var pieces:Array=[]
var floats:Array=[]
# The program is immutable. Uniforms (including the mirror sampler and
# changing flags) belong to each ShaderMaterial, never to the shared shader.
var programs:Dictionary={}

func reuse(materials:Array):
	for material in materials:
		if not material is ShaderMaterial:continue
		var source=material.shader.code
		if not programs.has(source):
			programs[source]=material.shader
		elif material.shader!=programs[source]:
			material.shader=programs[source]

static func acquire(route):
	var layout=[route.spots,route.sofas,route.shades,route.sunbeds,route.plants,
		route.lightposts,route.practice,route.solids]
	var plan=previous.get_ref() if previous else null
	if plan and plan.footprint==layout:
		return plan
	var fresh=new()
	fresh.footprint=layout.duplicate(true)
	previous=weakref(fresh)
	return fresh

func remember(liner,swatches:Array):
	var nodes=liner.ship.get_children()
	for part in nodes:
		# Leave the material on the instance. Sharing a writable material
		# across scenes would couple the tide, shadow quality and flags.
		var style=part.mesh.surface_get_material(0)
		var index=swatches.find(style)
		assert(index>=0)
		part.material_override=style
		part.mesh.surface_set_material(0,null)
		pieces.append([part.name,part.mesh,index,part.transform,part.cast_shadow])
	for pair in liner.buoys:
		floats.append([nodes.find(pair[0]),pair[1]])

func instance(liner,swatches:Array):
	for part in pieces:
		var node=MeshInstance3D.new()
		node.name=part[0]
		node.mesh=part[1]
		node.material_override=swatches[part[2]]
		node.transform=part[3]
		node.cast_shadow=part[4]
		liner.ship.add_child(node)
	liner.hull_shell=liner.ship.get_node("Hull")
	liner.pool_mail=liner.ship.get_node("FloatingInvitation")
	liner.mirror_frame=liner.ship.get_node("Wardrobe")
	liner.pendulum=liner.ship.get_node("ShipsBell")
	for pair in floats:
		liner.buoys.append([liner.ship.get_child(pair[0]),pair[1]])
