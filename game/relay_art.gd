extends Node3D
const Builder=preload("res://relay_joinery.gd")
const Field=preload("res://relay_field.gd")
const U=Vector3.UP
const X=Vector3.RIGHT
const Z=Vector3.BACK
var parts={}
var sets={}
var calf
var wood:Material
var glow:StandardMaterial3D

func setup(j,v):
	j.relay.clear_trunks(j)
	wood=v.world.pm
	glow=StandardMaterial3D.new()
	glow.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	glow.cull_mode=BaseMaterial3D.CULL_DISABLED
	glow.vertex_color_use_as_albedo=true
	tick(j,v,0.)

func _mesh(k:int):
	if not parts.has(k):
		var m=Builder.new()
		if k in [0,4]:m.plank(k==4)
		elif k==-1:m.stone(Vector3.ZERO,Vector3(.144,.219,.144),Builder.ICE,7)
		else:m.mechanism(k)
		var temp=m.emit(self,glow if k in [-1,10] else wood)
		parts[k]=temp.mesh
		temp.free()
	return parts[k]

func _copy(group,k):
	var inst=MeshInstance3D.new()
	inst.mesh=_mesh(k)
	inst.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	group.add_child(inst)
	return inst

func _build(s):
	var group=Node3D.new()
	group.name="Relay"+str(sets.size())
	add_child(group)
	group.transform=Transform3D(Basis(U.cross(s.dir),U,s.dir),s.a)
	var m=Builder.new()
	m.anchor(s)
	m.emit(group,wood,"Mooring")
	var nodes=[]
	var lamp=_copy(group,-1)
	lamp.position=Vector3(-1.36 if s.kind in [1,3,6] else -1.05,1.42,0.)
	if s.kind in [0,4]:
		var bat=MultiMeshInstance3D.new()
		var mm=MultiMesh.new()
		mm.transform_format=MultiMesh.TRANSFORM_3D
		mm.mesh=_mesh(s.kind)
		mm.instance_count=ceili(s.span/.314)
		for i in mm.instance_count:
			var pt=Field.Layout.path(s.a,s.b,i/float(mm.instance_count),s.arch)
			var end=Field.Layout.path(s.a,s.b,(i+1.)/mm.instance_count,s.arch)
			var a=group.to_local(pt)
			var b=group.to_local(end)
			mm.set_instance_transform(i,Transform3D(Basis(X,U,b-a),(a+b)*.5))
		bat.multimesh=mm
		bat.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		group.add_child(bat)
		nodes.append(mm)
	elif s.kind in [8,9,10]:
		for q in s.pads:
			var item=_copy(group,s.kind)
			item.position=group.to_local(q)
			nodes.append(item)
	else:
		var deck=_copy(group,s.kind)
		nodes.append(deck)
		if s.kind==3:
			if not is_instance_valid(calf):
				var host={"scene":deck,"back":wood,"flippers":[],"tail":null,"whale":null}
				preload("res://depot_whale.gd").build(host)
				calf=host.whale
			else:deck.add_child(calf.duplicate())
			var whale=deck.get_child(0)
			whale.rotation.y=PI*.5
			whale.scale=Vector3(.31,.308,.351)
			whale.position=Vector3(0.,-1.153,-.663)
		if s.kind in [1,6]:nodes.append(_copy(group,-2))
		if s.kind==7:
			var spot=MeshInstance3D.new()
			spot.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			group.add_child(spot)
			spot.top_level=true
			nodes.append(spot)
	return [group,nodes,lamp]

func tick(j,v,_dt:float):
	if j.relay==null:return
	var eye=v.cam.global_position
	var far=43. if v.book.prefs.low else 71.
	for i in j.relay.routes.size():
		var s=j.relay.routes[i]
		var visible_=eye.distance_squared_to(s.a)<far*far
		if not visible_:
			if sets.has(i):sets[i][0].visible=false
			continue
		if not sets.has(i):sets[i]=_build(s)
		var set_=sets[i]
		var group=set_[0]
		group.visible=true
		var nodes=set_[1]
		set_[2].visible=s.light>.02
		set_[2].scale=Vector3.ONE*maxf(.02,s.light*(.78+.13*sin(j.clock*6.)))
		match s.kind:
			0,4:nodes[0].visible_instance_count=roundi(nodes[0].instance_count*s.u)
			8,9:
				for k in nodes.size():
					nodes[k].visible=(s.mask&(1<<k))!=0
					var blink=0. if s.until-j.clock>1.05 else .026*sin(j.clock*25.)
					nodes[k].position.y=s.pads[k].y-s.a.y+blink
			10:
				for k in nodes.size():
					var u=(k+fposmod(j.clock*1.77,1.))/nodes.size()
					var q=Field.Layout.path(s.a,s.b,u,s.arch)+U*(1.064+.075*sin(k+j.clock*4.))
					nodes[k].position=group.to_local(q)
					nodes[k].visible=s.light>0.
			_:
				var ride=nodes[0]
				ride.position=group.to_local(s.pos)
				if s.kind in [6,7]:
					var scale_=(Field.width(s)/1.2 if s.kind==6 else 1.+s.light*.835)
					ride.scale=Vector3(scale_,1.,scale_)
				if s.kind==7:
					nodes[1].visible=eye.distance_squared_to(s.pos)<28.*28.
					if nodes[1].visible:_shadow(j,s,nodes[1])
				if s.kind in [1,6]:
					var a=ride.position+U*2.59 if s.kind==1 else ride.position+U*.04+X*.92
					var b=Vector3(0.,4.42,s.u*s.span) if s.kind==1 else Vector3(1.02,.56,s.u*s.span)
					b.y+=(s.b.y-s.a.y)*s.u-.104*sin(s.u*PI)
					var d=b-a
					var side=d.normalized().cross(Z)
					nodes[1].transform=Transform3D(Basis(side,d,side.cross(d.normalized())),a)
				if s.kind==3:
					var whale=ride.get_child(0)
					preload("res://depot_whale.gd").tune(whale,preload("res://field_quality.gd").level_from_low(v.book.prefs.low))
					whale.get_child(2).rotation.z=.29*sin(j.clock*2.14)
					for wing in 2:whale.get_child(wing).rotation.x=(wing*2-1)*sin(j.clock*2.14+.36)*.36
					var phase=fposmod(j.clock/13.6+s.phase,1.)
					ride.rotation.y=PI*(smoothstep(.5,.63,phase)+smoothstep(.0,.13,phase)-1.)

var shade:StandardMaterial3D
func _shadow(j,s,spot):
	if spot.get_meta("stamp",-1.)>j.clock:return
	spot.set_meta("stamp",j.clock+.073)
	if shade==null:
		shade=glow.duplicate()
		shade.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	var mesh=Builder.new()
	var r=j.r
	var colour=Color(.081,.064,.14,.34)
	var last=[]
	for i in 17:
		var spoke=X.rotated(U,i*PI/8.)
		var ring=[]
		for radius in [0.,.48,.95,1.]:
			var q=s.pos+spoke*(1.77+1.48*s.light)*radius
			q.y=maxf(r.upper_floor(q+U*.37),r.height_at(q.x,q.z))+.041
			ring.append(q)
		if i:
			for k in 3:
				if absf(ring[k].y-ring[k+1].y)>.83 or absf(last[k].y-last[k+1].y)>.83 or absf(last[k+1].y-ring[k+1].y)>.83:continue
				mesh.band(last[k],ring[k],ring[k+1],last[k+1],colour,colour if k!=2 else Color(colour,0.))
		last=ring
	var ghost=mesh.emit(self,shade,"SailShadow")
	spot.mesh=ghost.mesh if ghost!=null else null
	if ghost:ghost.free()
