extends RefCounted
## Optional animal spoor. Only real foot positions since entering the near
## field are used. No look-ahead, generated route, or shared simulation.
const PATH="res://relay_tracks/tracks.png"
const U=Vector3.UP
const FLAT=Vector3(1.,0.,1.)
var sheet
var voice=false
var _tracks=[]
var _seen={}
var _revealed={}
var _limit=0
var _zone=0

func setup(zone):
	_zone=zone
	_print_mesh=null
	voice=ResourceLoader.exists("res://relay_tracks/dig_%02d.wav"%zone)
	if ResourceLoader.exists(PATH):
		var src=load(PATH)
		if src is Texture2D and src.get_width()==1408 and src.get_height()==256:sheet=src

var _print_mesh

# Walk marks use one shared quad. Only a witnessed find builds the small
# grid, once, because its rim can cross the seam between two slope facets.
# Discard the whole mark at a cliff. Never stretch it over a void.
func _surface(r,at,axes,dig,size):
	if not dig and _print_mesh!=null:return _print_mesh
	var n=6 if dig else 1
	var verts=PackedVector3Array()
	var uv=PackedVector2Array()
	var ids=PackedInt32Array()
	var offset=axes.z*.013
	var inv=axes.transposed()
	for y in n+1:
		for x in n+1:
			var u=float(x)/n
			var v=float(y)/n
			var pt=Vector3((u-.5)*size,(.5-v)*size,0.)
			if dig:
				var test=at+axes*pt
				var floor_y=maxf(r.height_at(test.x,test.z),r.upper_floor(test+U*.17))
				if absf(floor_y-test.y)>.19:return null
				var delta=floor_y-test.y
				pt+=inv*(U*(delta+.014)-offset)
				var count=verts.size()
				if x>0 and verts[count-1].distance_squared_to(pt)>.030:return null
				if y>0 and verts[count-n-1].distance_squared_to(pt)>.030:return null
			verts.append(pt)
			uv.append(Vector2((_zone*128.+.5+127.*u)/1408.,((128. if dig else 0.)+.5+127.*v)/256.))
			if y==0 or x==0:continue
			var br=y*(n+1)+x
			var tl=br-n-2
			ids.append_array(PackedInt32Array([tl,tl+1,br,tl,br,br-1]))
	var arrays=[]
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX]=verts
	arrays[Mesh.ARRAY_TEX_UV]=uv
	arrays[Mesh.ARRAY_INDEX]=ids
	var mesh=ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	if not dig:_print_mesh=mesh
	return mesh

func _drop(root,r,at,heading,dig):
	var normal=r.footing(at)
	if normal.y<.76 or r.camera_blocked(at+U*.32):return
	var forward=heading.slide(normal).normalized()
	if forward.length_squared()<.9:return
	var right=forward.cross(normal).normalized()
	var axes=Basis(right,forward,normal)
	if not dig:
		for ray in [forward,right,-forward,-right]:
			var test=at+ray*.12
			var floor_y=maxf(r.height_at(test.x,test.z),r.upper_floor(test+U*.17))
			if absf(floor_y-test.y)>.04:return
	var surface=_surface(r,at,axes,dig,.64 if dig else .30)
	# A rock smaller than the normal rim may still have room for a small scuff.
	if dig and surface==null:surface=_surface(r,at,axes,true,.42)
	if surface==null:return
	var mark
	if _tracks.size()<_limit:
		var node=MeshInstance3D.new()
		var ink=StandardMaterial3D.new()
		ink.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
		ink.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
		ink.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR
		ink.albedo_texture=sheet
		node.material_override=ink
		node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(node)
		mark={"node":node,"start":0.,"left":0.,"frame":0,"ink":ink}
		_tracks.append(mark)
	else:
		mark=_tracks[0]
		for row in _tracks:
			if row.left<mark.left:mark=row
	mark.start=3.4 if dig else 1.78
	mark.left=mark.start
	mark.frame=_zone+(11 if dig else 0)
	mark.node.mesh=surface
	mark.node.transform=Transform3D(axes,at+normal*.013)
	mark.ink.albedo_color=Color(1.,1.,1.,.86)
	mark.node.visible=true

func tick(root,j,cam,dt,low):
	if sheet==null and not voice:return
	_limit=3 if low else 8
	while _tracks.size()>_limit:_tracks.pop_back().node.queue_free()
	for mark in _tracks:
		if mark.left<=0.:continue
		mark.left=maxf(0.,mark.left-dt)
		mark.node.visible=mark.left>0.
		mark.ink.albedo_color.a=.86*smoothstep(0.,mark.start*.56,mark.left)
	# Only a reveal we actually witnessed can disturb the ground.
	# The animal stops short of its find, and a small islet can make
	# the final reaching direction differ from its previous heading.
	if sheet!=null:
		var letters=j.wildlings.traces.open
		for slot in letters:
			if _revealed.has(slot):continue
			_revealed[slot]=true
			if not _seen.has(slot) or not j.wildlings._by_slot.has(slot):continue
			var pet=j.wildlings._by_slot[slot]
			var point=letters[slot][0]
			if cam.global_position.distance_squared_to(point)>(8.*8. if low else 13.*13.):continue
			var toward=(point-pet.at)*FLAT
			_drop(root,j.r,point,toward.normalized() if toward.length_squared()>.001 else pet.mind.face,true)
	for s in j.wildlings.sites:
		if not s.animal:continue
		var m=s.mind
		if m.intent not in ["lead","dig"] or cam.global_position.distance_squared_to(s.at)>(8.*8. if low else 13.*13.):
			_seen.erase(s.slot)
			continue
		if not _seen.has(s.slot):_seen[s.slot]={"p":s.at,"dig":false}
		var last=_seen[s.slot]
		if m.intent=="dig":
			if not last.dig:
				if voice:j.dispatch.bait.cue(j,"dig",s.at+U*.16,"paw")
				last.dig=true
			continue
		var diff=(s.at-last.p)*FLAT
		if diff.length_squared()<(.81 if low else .36):continue
		if sheet!=null and diff.length_squared()<2.25:_drop(root,j.r,last.p,diff.normalized(),false)
		last.p=s.at
		last.dig=false
