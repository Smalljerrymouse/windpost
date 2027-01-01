extends RefCounted
## Traces of people who walked this post before us. They are scenery.
## Reuse the live habitat's clearance volumes, never reserve a landing or
## advance a route's random stream. The waybill and the animal own gameplay.
const W=preload("res://windrack_layout.gd")
const Habitat=preload("res://wildling_layout.gd")
const Path=preload("res://lan_paths.gd")
const Rim=preload("res://oldpost_den.gd")
const Model=preload("res://oldpost_keepsake.gd")
const U=Vector3.UP
const H=Vector3(1,0,1)
const FEET=[Vector3.RIGHT, Vector3.BACK, Vector3.LEFT, Vector3.FORWARD,
	Vector3(.707,0,.707), Vector3(-.707,0,.707), Vector3(.707,0,-.707), Vector3(-.707,0,-.707)]
var sites=[]
var _edges={}
var _wood={}
var _zone:int
var surveyed=false

# Place each fragment on the actual triangles. On relief too sharp for
# a thin shell or twig leave bare ground rather than hanging off the lip.
func _rim(r,s,turn:Basis):
	var k=int(s.slot/3)
	var d=s.mind.den
	var variant=(int(r.terrain_seed)+s.slot+k)&1
	if not _edges.has(variant):_edges[variant]=Rim.new().rim(r.zone,variant)
	var source=_edges[variant]
	var arr=source.surface_get_arrays(0)
	var v:PackedVector3Array=arr[Mesh.ARRAY_VERTEX]
	var heights={}
	for i in v.size():
		var local=v[i]
		var key=local*H
		if not heights.has(key):
			var foot=d.center+turn*key
			var actual=Habitat._point(r,k,foot,s.islet)
			var delta=actual.y-foot.y
			if not actual.is_finite() or absf(delta)>.085 or r.upper_floor(actual)>actual.y+.03:return null
			heights[key]=delta-.004
		v[i]=local+turn.transposed()*U*heights[key]
	arr[Mesh.ARRAY_VERTEX]=v
	var mesh=ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arr)
	mesh.surface_set_material(0,source.surface_get_material(0))
	return mesh

func _prop(parent:Node3D,label:String)->MeshInstance3D:
	var obj=MeshInstance3D.new()
	obj.name=label
	obj.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(obj)
	obj.visible=false
	return obj

func den(r,a,eye:Vector3,q:int):
	var s=a.site
	var d=s.mind.den
	var reach=[8.,11.,14.,17.][q]
	var show=d.level>0 and d.center.distance_squared_to(eye)<reach*reach
	if show and not a.has("litter"):
		var to_front=(s.stand-d.center)*H
		var turn=Basis(Quaternion(U,d.normal))*Basis(U,atan2(to_front.x,to_front.z))
		var mesh=_rim(r,s,turn)
		a.litter=null
		if mesh!=null:
			a.litter=_prop(a.grove,"NestFloor")
			a.litter.transform=Transform3D(turn,d.center-s.root)
			a.litter.mesh=mesh
	if a.has("litter") and a.litter!=null:a.litter.visible=show

# No walkable cap. Test the lip and base on both sides, not just their
# centre. The broken board has a narrow embedded skirt on uneven sand.
func _support(r,s,at:Vector3,n:Vector3)->bool:
	var k=int(s.slot/3)
	for dir in FEET:
		var p=Habitat._point(r,k,at+.53*dir,s.islet)
		if not p.is_finite() or absf(n.dot(p-at))>.054:return false
		if r.upper_floor(p)>p.y+.018 or r.camera_blocked(p+U*.29) or r.camera_blocked(p+U*.78):return false
		if s.islet and not W.Ground.usable(r,k,p):return false
	return true

func _place(j,s,obstacles,cache):
	var r=j.r
	var k=int(s.slot/3)
	var around=W._local(r,s.root,obstacles)
	var eye=s.stand+U*Habitat.EYES
	var angle=s.phase*.618+r.zone
	for t in 23:
		var radial=Vector3(sin(angle),0,cos(angle))
		angle+=2.39996323
		var at=Habitat._point(r,k,s.root+radial*[3.68,4.34,3.09,4.59][t%4],s.islet)
		if absf(at.y-s.root.y)>.93 or r._area(-at.z)!=k:continue
		if not W._room(at,around,-.67):continue
		if not Habitat._open(r,k,at,s.islet,.93,1.57):continue
		var on_path=false
		for seg in around[2]:
			if at.distance_squared_to(Geometry3D.get_closest_point_to_segment(at,seg[0],seg[1]))<3.61:
				on_path=true
				break
		if on_path:continue
		var n=r.footing(at)
		if not _support(r,s,at,n) or not Path.line(r,eye,at+U*.36):continue
		if not W._clear_reply(j,{"part":k,"p":at,"stand":at},cache):continue
		var side=(s.stand-at)*H
		var yaw=atan2(side.x,side.z)+(.38 if t%2 else -.45)
		var basis=Basis(Quaternion(U,n))*Basis(U,yaw)
		return {"p":at,"stand":s.stand,"basis":basis,"slot":s.slot}
	return {}

func setup(host,j):
	surveyed=true
	_zone=j.r.zone
	if j.dispatch==null or j.wild==null or j.cables==null:return
	var obstacles=W._obstacles(j)
	for tile in j.r.main:obstacles[0].append([tile.p,1.42])
	for s in j.wildlings.sites:
		if s.animal:obstacles[0].append([s.mind.den.center,1.55])
	for rack in j.dispatch.bait.letter.sites:
		obstacles[0].append([rack.p,1.81])
		obstacles[0].append([rack.stand,1.33])
	var used=[]
	var cache={}
	var patches=j.wildlings.sites
	# Vary the location. An empty valley is fine, a monument on every
	# turn would read like a direction marker.
	for i in patches.size():
		var s=patches[(i+posmod(j.r.terrain_seed,patches.size()))%patches.size()]
		var k=int(s.slot/3)
		if k in used:continue
		var place=_place(j,s,obstacles,cache)
		if place.is_empty():continue
		used.append(k)
		place.obj=_prop(host,"Keepsake"+str(s.slot))
		place.obj.transform=Transform3D(place.basis,place.p-place.basis.y*.017)
		# The garden owns a shared soft contact disk. Keep it on the
		# fitted plane and under the same culling parent as the prop.
		var shade=host._shadow(place.obj,U*.037)
		shade.scale=Vector3(1.21,1.,1.16)
		place.lod=-1
		sites.append(place)
		obstacles[0].append([place.p,32.])
		if sites.size()>=2:break

func tick(eye:Vector3,q:int):
	var reach=[22.,28.,36.,48.][q]
	for s in sites:
		var dist=eye.distance_squared_to(s.p)
		s.obj.visible=dist<reach*reach
		if not s.obj.visible:continue
		var lod=1 if q>=2 and dist<225. else 0
		if s.lod!=lod:
			if not _wood.has(lod):_wood[lod]=Model.new().model(_zone,lod==0)
			s.obj.mesh=_wood[lod]
			s.lod=lod
