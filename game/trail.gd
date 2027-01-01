extends Node3D
const R=preload("res://ridge.gd")
const M=preload("res://alpine_mesh.gd")
const World=preload("res://massif_world.gd")
const Coast=preload("res://liner.gd")
const Crags=preload("res://crags.gd")
const Parcel=preload("res://parcels.gd")
const Site=preload("res://parcel_site.gd")
const TwinCase=preload("res://tide_case_art.gd")
var sight_pad=false
var crags
const PostFX=preload("res://post_fx.gd")
var effects
var wreck
var landfall=0.0
const LANDFALL_SECONDS=3.45
var skiffs=[]
var crossing_meshes={}
var bridge_ranges={}
var made_group=false
var shot_time=0.0
var paused_frame=false
var wardrobe_angle=0.0
var roadstead
var preview_dye:int=-2
var photo_people=[]
var preview_hero
var platform_tilt=0.0
var focus_point=Vector3.ZERO
var yaw_goal=0.0
var change_of_course=false
var close_t=0.0
var aboard=false
var group_pose=false
var ship_marker=2
var last_badges=-1
var hidden_self=false
var active_post=0
var camp_cam=0.0
const LetterGull=preload("res://letter_gull.gd")
var birds={}
const LetterBox=preload("res://signal_box.gd")
var postboxes=[]
var watcher=0
var pool_wear=0.0
var view_target=Vector3.ZERO
const Courier=preload("res://courier.gd")
var sim
var senses_art
var book
var ridge
var world
var cam
var pieces
var sling_art=preload("res://wall_sling_art.gd").new()
var cable_art
var encounter_art
var waterways
var avatars={}
var masking={}
var drops={}
var shadows={}
var threats=[]
var trails={}
var tension_art
var mat
var alpha
var yaw=0.0
var pitch=0.0
var pitch_follow=0.0
const ViewArms=preload("res://courier_view.gd")
const Joy=preload("res://courier_joy.gd")
var forearms:Node3D
var camera_arm=4.3
var near_case_time=0.
var climb_eye=Vector3.ZERO
var brow_room=Vector3.ZERO
var last_eye=Vector3.INF
var last_foot=Vector3.INF
var visual=Vector3.ZERO
var menu=false
var age=0.0
var reset=true
var auto_time=0.0
var guided=false
var base=0.0
var look_delta=0.0
var balloon_model
var legs={}
var targets={}
var demo=false
var showcase=false
var view_width=1.778
func setup(j,b):
	sim=j
	book=b
	mat=StandardMaterial3D.new()
	mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.vertex_color_use_as_albedo=true
	mat.cull_mode=BaseMaterial3D.CULL_DISABLED
	alpha=mat.duplicate()
	alpha.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	cam=Camera3D.new()
	cam.near=0.065
	cam.far=950
	add_child(cam)
	cam.current=true
	sim.reset_camera.connect(center)
	sim.cut.connect(func(): reset=true)
	sim.refresh.connect(refresh)
var tide_art
var post_art
var guests
var wildling_art
var reply_art

var relay_art
var foot_art
var treads
func load_scene(r,home=false):
	sling_art.clear()
	laugh_shot=false
	if is_instance_valid(forearms):forearms.hide()
	tide_art=null
	post_art=null
	senses_art=null
	guests=null
	wildling_art=null
	reply_art=null
	relay_art=null
	foot_art=null
	treads=null
	menu=home
	ridge=r
	aboard=menu or r.stage<0
	crags=null
	effects=null
	wreck=null
	landfall=0.0
	crossing_meshes.clear()
	bridge_ranges.clear()
	made_group=false
	preview_hero=null
	wardrobe_angle=0.0
	photo_people.clear()
	group_pose=false
	ship_marker=2
	watcher=0
	change_of_course=false
	cable_art=null
	encounter_art=null
	waterways=null
	if is_instance_valid(pieces):
		remove_child(pieces)
		pieces.queue_free()
	pieces=Node3D.new()
	add_child(pieces)
	drops.clear()
	shadows.clear()
	avatars.clear()
	birds.clear()
	postboxes.clear()
	roadstead=null
	cam.near=.5 if menu else .065
	masking.clear()
	threats.clear()
	trails.clear()
	tension_art=null
	legs.clear()
	targets.clear()
	balloon_model=null
	world=Coast.new() if aboard else World.new()
	pieces.add_child(world)
	if menu:
		roadstead=preload("res://outbound.gd").new()
		world.build(r,roadstead)
	else:
		world.build(r)
		tide_art=preload("res://tide_art.gd").new()
		pieces.add_child(tide_art)
		if aboard and preload("res://nest_home.gd").seen(book):
			guests=preload("res://nest_home.gd").new()
			pieces.add_child(guests)
			guests.setup(self)
		if not aboard:
			foot_art=preload("res://tide_foot_art.gd").new()
			pieces.add_child(foot_art)
			foot_art.build(sim,mat)
			if r.living!=null:
				treads=preload("res://natural_tread.gd").new()
				treads.build(world)
	last_badges=-1
	hidden_self=false
	if not aboard:
		crags=Crags.new()
		pieces.add_child(crags)
		crags.build(r,world,sim.me.p)
		effects=PostFX.new()
		pieces.add_child(effects)
		effects.bind(sim,world,mat,drops)
		if sim.dispatch!=null:
			post_art=preload("res://post_stand.gd").new()
			senses_art=preload("res://sense_view.gd").new()
			pieces.add_child(senses_art)
			pieces.add_child(post_art)
			post_art.setup(sim)
			reply_art=preload("res://reply_art.gd").new()
			pieces.add_child(reply_art)
			reply_art.setup(sim,world.pm)
			match sim.r.zone:
				2:relay_art=preload("res://rainway_art.gd").new()
				3:relay_art=preload("res://icepass_art.gd").new()
				4:relay_art=preload("res://nightway_art.gd").new()
				_:relay_art=preload("res://relay_art.gd").new()
			pieces.add_child(relay_art)
			relay_art.setup(sim,self)
		if sim.wildlings!=null:
			wildling_art=preload("res://wildling_art.gd").new()
			pieces.add_child(wildling_art)
			wildling_art.setup(sim)
		if r.crossings!=null:
			waterways=preload("res://basin_water.gd").new()
			pieces.add_child(waterways)
			waterways.build(r,mat)
		if is_instance_valid(waterways): world.set_meta("waterways",weakref(waterways))
		if r.voyage_live:
			encounter_art=preload("res://hazard_art.gd").new()
			pieces.add_child(encounter_art)
			encounter_art.build(sim,mat)
			if not sim.cables.list.is_empty():
				cable_art=preload("res://cable_art.gd").new()
				pieces.add_child(cable_art)
				cable_art.build(sim,mat)
		if r.biome==0:
			wreck=Coast.new()
			pieces.add_child(wreck)
			wreck.build_wreck()
			wreck.rotation=Vector3(0.115,-1.3,-0.21)
			wreck.position=Vector3(-61,-4.1,32.0)
			wreck.scale=Vector3.ONE*0.89
			if world.tide:world.tide.mount(wreck)
	age=0
	yaw=0
	pitch=0
	pitch_follow=-0.31
	look_delta=0
	guided=false
	reset=true
	camera_arm=4.3
	near_case_time=0.
	climb_eye=Vector3.ZERO
	brow_room=Vector3.ZERO
	last_eye=Vector3.INF
	if menu:
		view_width=get_viewport().get_visible_rect().size.aspect()
		_home(0.)
	else:
		cam.fov=67.0
		for t in r.tiles:
			if not t.item or sim.taken.has(t.id): continue
			var sealed=sim.cargo.crates.has(t.id)
			var node=TwinCase.new() if sealed else Parcel.new()
			pieces.add_child(node)
			node.build(t.item)
			Site.install(node,t,r,mat,alpha,sealed)
			drops[t.id]=node
		if not aboard:
			preload("res://risk_site_art.gd").build(pieces,r,mat)
			for message in sim.express:
				var box=LetterBox.new()
				pieces.add_child(box)
				box.position=message.p
				box.build(mat)
				postboxes.append(box)
		make_bridges()
		make_threats()
		refresh()
		center()

func costume_id(style,hat,gear):
	return style+R.STYLES.size()*(hat+R.HATS.size()*gear)

func avatar(id,style,hat=0,gear=0):
	var outfit=costume_id(style,hat,gear)
	if avatars.has(id):
		if avatars[id].get_meta("coat")==outfit: return avatars[id]
		avatars[id].queue_free()
		shadows[id].queue_free()
	var a=Courier.new()
	pieces.add_child(a)
	a.build(style)
	if a.has_method("outfit"): a.outfit(hat,gear)
	if aboard and not menu and id==sim.id and world.has_method("fit_mirror"): world.fit_mirror(a)
	a.set_meta("coat",outfit)
	avatars[id]=a
	var shadow=M.new()
	# Smooth 4-ring Gaussian radial-falloff contact shadow (replaces hard 2-step bullseye!)
	var rings=[[0.0, 0.36], [0.42, 0.26], [0.74, 0.11], [1.0, 0.0]]
	var segs=20
	for k in segs:
		var a0=TAU*float(k)/segs
		var a1=TAU*float(k+1)/segs
		var d0=Vector3(cos(a0)*0.46, 0.0, sin(a0)*0.37)
		var d1=Vector3(cos(a1)*0.46, 0.0, sin(a1)*0.37)
		var c0=Color(0.04, 0.10, 0.17, rings[0][1])
		var c1=Color(0.04, 0.10, 0.17, rings[1][1])
		var c2=Color(0.04, 0.10, 0.17, rings[2][1])
		var c3=Color(0.04, 0.10, 0.17, rings[3][1])
		shadow.wash(Vector3.ZERO, d0*rings[1][0], d1*rings[1][0], c0, c1, c1)
		shadow.band(d0*rings[1][0], d1*rings[1][0], d1*rings[2][0], d0*rings[2][0], c1, c2)
		shadow.band(d0*rings[2][0], d1*rings[2][0], d1*rings[3][0], d0*rings[3][0], c2, c3)
	shadows[id]=shadow.emit(pieces,alpha,"Contact")
	return a

func refresh():
	if menu: return
	for k in drops.keys():
		if sim.taken.has(k):
			if effects: effects.collect(drops[k].position,ridge.tiles[k].item==4)
			if sim.cargo.opened.has(k) and drops[k] is TwinCase:drops[k].reveal(sim.cargo.opened[k],sim.cargo.returned.get(k,0))
			elif drops[k] is Parcel and sim.taken[k]==sim.id:Site.take(drops[k],sim.me.p+Vector3.UP*.83)
			else:drops[k].queue_free()
			drops.erase(k)
	for k in sim.ropes:
		if not trails.has(k): make_rope(k)

func make_bridges():
	for b in ridge.bridges:
		var m=M.new()
		var a=b.from
		var z=b.to
		var axis=(z-a).normalized()
		var off=Vector3(-axis.z,0,axis.x).normalized()
		var n=ceili(a.distance_to(z)/0.43)
		var batch=Color("b95940") if b.fragile else Color("9c5835")
		var edge=Color("ffd79f") if b.fragile else Color("cbb084")
		var iron=Color("2d3442")
		var wood_dark=Color("593a2e")
		for i in n:
			var p=ridge.bridge_point(b,float(i)/n)
			var q=ridge.bridge_point(b,(i+0.93)/n)
			var s=off*(1.05+0.042*cos(i*2.71))
			var y=Vector3.UP*0.092
			var grain=1.02+0.11*(i%3)-0.06*((i+1)%2)
			var color=batch*grain
			# Solid beveled wooden plank (top, front/back thickness, left/right end-grain caps)
			m.band(p-s,p+s,q+s,q-s,color*0.95,color*1.05)
			m.quad(p-s,p+s,p+s-y,p-s-y,color*0.66)
			m.quad(q-s,q+s,q+s-y,q-s-y,color*0.68)
			m.quad(p-s,q-s,q-s-y,p-s-y,color*0.58)
			m.quad(p+s,q+s,q+s-y,p+s-y,color*0.62)
			for dir in [-1,1]:
				var x=dir*0.966*off
				var mid_e=p.lerp(q,0.5)+x*0.90
				# Recessed rope lashing & dark iron bolt stud anchoring plank to side cable
				m.box(mid_e+Vector3.UP*0.012,Vector3(0.055,0.022,0.055),iron,0.0)
				if i%6==0 or i==n-1:
					# Carved timber stanchion post with iron base collar, rope lashing & cap finial
					m.pole(p+x-y*3.0,p+x+Vector3.UP*0.88,0.064,0.054,wood_dark,6,true)
					m.pole(p+x-y*1.2,p+x+Vector3.UP*0.08,0.072,0.072,iron,6,false)
					m.pole(p+x+Vector3.UP*0.56,p+x+Vector3.UP*0.72,0.074,0.074,Color("ffba47") if b.fragile else Color("f2dfc0"),6,false)
					m.pole(p+x+Vector3.UP*0.88,p+x+Vector3.UP*0.94,0.056,0.024,edge,6,true)
				if i%2==0:
					var next=ridge.bridge_point(b,minf(1.0,(i+2.0)/n))
					# Main handrail rope + mid safety cable + heavy under-deck carrier cable
					m.pole(p+x+Vector3.UP*0.66,next+x+Vector3.UP*0.66,0.034,0.034,edge,5,false)
					m.pole(p+x+Vector3.UP*0.33,next+x+Vector3.UP*0.33,0.019,0.019,edge*0.88,4,false)
					m.pole(p+x-y*1.05,next+x-y*1.05,0.052,0.052,wood_dark,5,false)
					# Vertical suspender rope tying deck plank up to handrail!
					if i%6!=0:
						m.pole(p+x-y*0.6,p+x+Vector3.UP*0.66,0.015,0.015,edge*0.90,4,false)
				if b.fragile and i%5==0:
					# Split warning cloth pennant hanging from fragile bridge edge
					var top_a=p+s*dir*0.86+Vector3.UP*0.64
					var top_b=p+s*dir*0.98+Vector3.UP*0.64
					var mid_f=p+s*dir*0.94+Vector3.UP*0.24
					var tip_f=p+s*dir*0.90-Vector3.UP*0.22
					m.band(top_a,top_b,mid_f+off*(dir*0.06),mid_f-off*(dir*0.06),Color("f25438"),Color("d13524"))
					m.wash(mid_f-off*(dir*0.06),mid_f+off*(dir*0.06),tip_f,Color("d13524"),Color("d13524"),Color("ffba47"))
		var node=m.emit(pieces,world.geology_mat,"RopeBridge")
		crossing_meshes[b.b]=node
		bridge_ranges[b.b]=[b,node.mesh,_span_silhouette(b,n,off,batch,edge,wood_dark)]

# Distance mesh for long sight lines. Both meshes use the sag of the playable
# deck and share the very same instance for collapse, movement and tint.
func _span_silhouette(b:Dictionary,n:int,off:Vector3,batch:Color,edge:Color,wood:Color)->ArrayMesh:
	var m=M.new()
	var down=Vector3.UP*.092
	var top=Vector3.UP*.66
	for i in range(0,n,3):
		var p=ridge.bridge_point(b,float(i)/n)
		var q=ridge.bridge_point(b,minf(1.,float(i+3)/n))
		var s=off*1.05
		m.band(p-s,p+s,q+s,q-s,batch*.96,batch*1.11)
		for arm in [-1,1]:
			var rim=s*arm
			var x=off*(.966*arm)
			m.quad(p+rim,q+rim,q+rim-down,p+rim-down,wood)
			m.pole(p+x+top,q+x+top,.038,.038,edge,3,false)
			if i%6==0:
				m.pole(p+x-down,p+x+Vector3.UP*.91,.063,.052,wood,4,false)
			if b.fragile and i%15==0:
				m.wash(p+x+top,p+x+top+(q-p)*.19,p+x-down,Color("f25438"),Color("df3422"),Color("ffba47"))
	var data=[]
	data.resize(Mesh.ARRAY_MAX)
	data[Mesh.ARRAY_VERTEX]=m.vertices
	data[Mesh.ARRAY_COLOR]=m.colors
	var far_mesh=ArrayMesh.new()
	far_mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data)
	far_mesh.surface_set_material(0,world.geology_mat)
	return far_mesh

func _span_detail(node:MeshInstance3D,pair:Array,eye:Vector3,low:bool):
	var b:Dictionary=pair[0]
	var span:Vector3=b.to-b.from
	var t=clampf(span.dot(eye-b.from)/maxf(.001,span.length_squared()),0.,1.)
	var near=33. if low else 73.
	if node.mesh==pair[1]:near+=7.
	var target=pair[1] if eye.distance_squared_to(ridge.bridge_point(b,t))<=near*near else pair[2]
	if node.mesh!=target:node.mesh=target

# The resting line is baked once per pin. Upper floors are sampled at
# the hanging strand's height so that a roof never pulls it through a cave.
func _rope_clear(a:Vector3,b:Vector3)->bool:
	for i in range(4,0,-1):
		if ridge.camera_blocked(a.lerp(b,i*.25)):return false
	return true

func _tail(stem:PackedVector3Array,side:Vector3,steps:int,total:float)->PackedVector3Array:
	var path=stem.duplicate()
	for i in range(path.size()-1,steps):
		var stride=minf(.5,total-.5*i)
		var p=path[-1]
		var q=p+side*stride
		var floor_y=maxf(ridge.height_at(q.x,q.z),ridge.upper_floor(q))
		q.y=maxf(floor_y+.24,p.y-.68)
		if q.y>p.y+.12:break
		var end=p.move_toward(q,stride)
		if not _rope_clear(p,end):
			# Keep the strand flat across the last sliver of a lip.
			q.y=p.y
			end=q
			if not _rope_clear(p,end):break
		path.append(end)
	return path

func _drape(anchor:Vector3,total:float)->PackedVector3Array:
	var directions=[]
	var root=anchor+Vector3.UP*.64
	for i in 12:
		var side=Vector3(cos(TAU*i/12),0,sin(TAU*i/12))
		var q=root+side*2.6
		var y=maxf(ridge.height_at(q.x,q.z),ridge.upper_floor(q))
		directions.append([y if ridge.roof(q)>q.y+.2 else root.y+100.,side])
	directions.sort_custom(func(a,b):return a[0]<b[0])
	var start=PackedVector3Array([root])
	var best=start
	var steps=ceili(total*2.)
	for option in directions:
		var path=_tail(start,option[1],steps,total)
		if path.size()>steps:return path
		if path.size()>best.size():best=path
	if best.size()>1:
		# Only in a pocket with no full descent, round one shoulder.
		var stem=best
		var along=(stem[-1]-stem[-2]).slide(Vector3.UP).normalized()
		for angle in [PI*.25,-PI*.25,TAU/3.,-TAU/3.]:
			var path=_tail(stem,along.rotated(Vector3.UP,angle),steps,total)
			if path.size()>steps:return path
			if path.size()>best.size():best=path
	return best

func _classic_rope(k):
	var m=M.new()
	var anchor=sim.ropes[k].p
	var c=Color("ff962c")
	var side=Vector3.BACK
	var drop=1000.0
	for i in 12:
		var d=Vector3(cos(TAU*i/12),0,sin(TAU*i/12))
		var probe=anchor+d*2.6
		var h=ridge.height_at(probe.x,probe.z)
		if h<drop:
			drop=h
			side=d
	m.pole(anchor-Vector3.UP*0.11,anchor+Vector3.UP*0.95,0.085,0.062,Color("2b4352"))
	m.stone(anchor+Vector3.UP*0.95,Vector3(0.14,0.15,0.14),c)
	# Follow the downhill side of the real face. The cable never draws through the ground.
	var p=anchor+Vector3.UP*0.64
	var total=sim.ropes[k].length
	for i in range(1,ceili(total*2)+1):
		var ideal=anchor+side*(0.34*i)
		var y=ridge.height_at(ideal.x,ideal.z)
		ideal.y=maxf(y+0.14,p.y-0.47)
		var q=p.move_toward(ideal,0.5)
		m.pole(p,q,0.049,0.049,c,6)
		if i%2==0: m.pole(p,p.lerp(q,0.21),0.078,0.078,Color("fff2b6"))
		p=q
	trails[k]=m.emit(pieces,world.geology_mat,"ClimbingLine")

func make_rope(k):
	if aboard or not ridge.has_meta("rock_fell"):
		_classic_rope(k)
		return
	var m=M.new()
	var anchor=sim.ropes[k].p
	var c=Color("ff962c")
	m.pole(anchor-Vector3.UP*0.11,anchor+Vector3.UP*0.95,0.085,0.062,Color("2b4352"))
	m.stone(anchor+Vector3.UP*0.95,Vector3(0.14,0.15,0.14),c)
	var path=_drape(anchor,sim.ropes[k].length)
	for i in range(1,path.size()):
		var p=path[i-1]
		var q=path[i]
		m.pole(p,q,0.049,0.049,c,6)
		if i%2==0: m.pole(p,p.lerp(q,0.21),0.078,0.078,Color("fff2b6"))
	trails[k]=m.emit(pieces,world.geology_mat,"ClimbingLine")

func make_threats():
	for h in ridge.hazards:
		var m=M.new()
		var ring=M.new()
		var flag=Color("ff4939")
		match h.kind:
			0:
				m.stone(Vector3.ZERO,Vector3(0.41,0.39,0.41),Color("a73547"),10)
				for i in range(12):
					var d=Vector3(cos(TAU*i/12.0),0.1+0.72*(i%2),sin(TAU*i/12.0)).normalized()
					m.pole(d*0.31,d*0.69,0.097,0,Color("ffcb64"))
			1:
				m.stone(Vector3.ZERO,Vector3(0.58,0.59,0.6),Color("773d39"),8)
				for i in 6:
					var d=Vector3(cos(TAU*i/6.0),0.12,sin(TAU*i/6.0))
					m.stone(d*0.50,Vector3(0.16,0.13,0.16),Color("f18749"))
			2:
				var p=Vector3.ZERO
				for i in range(11):
					var q=Vector3(sin(i*13)*0.43,(i+1)*1.46,sin(i*4)*0.27)
					m.pole(p,q,0.07,0.13,Color("fffabe"))
					p=q
			3:
				m.stone(Vector3.ZERO,Vector3(0.57,0.88,0.57),Color("b2fbff"),7)
				flag=Color("54c7ff")
			4:
				m.stone(Vector3.ZERO,Vector3(0.41,0.5,0.38),Color("463559"),10)
				for d in [-1,1]:
					m.stone(Vector3(0.2*d,0.12,0.26),Vector3(0.125,0.13,0.12),Color("ffbc54"))
					m.pole(Vector3(0.2*d,0.25,0),Vector3(0.38*d,0.6,0),0.17,0,Color("614666"))
					m.pole(Vector3(0.3*d,0,0),Vector3(1.02*d,0.3,-0.38),0.23,0.02,Color("815175"))
				m.pole(Vector3(0,0,0.28),Vector3(0,-0.09,0.52),0.1,0,Color("f4853b"))
			5:
				m.stone(Vector3.ZERO,Vector3(0.44,0.48,0.44),Color("ff571e"))
				m.pole(Vector3.ZERO,Vector3(0.1,1.15,0),0.30,0,Color("ffbd32"))
				for i in 5:
					m.stone(Vector3(cos(i*4.4)*0.47,0.62+i*0.12,sin(i*4.4)*0.45),Vector3.ONE*0.094,Color("fff265"))
		for i in 24:
			var a=Vector3(cos(TAU*i/24.0),0,sin(TAU*i/24.0))
			var b=Vector3(cos(TAU*(i+0.87)/24.0),0,sin(TAU*(i+0.87)/24.0))
			ring.quad(a,b,b*0.88,a*0.88,flag)
		threats.append([m.emit(pieces,world.geology_mat,"Hazard"),ring.emit(pieces,world.geology_mat,"Warning")])

func _home(dt):
	roadstead.frame(cam,age,view_width)
	world.tick(dt,age,Vector3.ZERO,{},-9999,book.prefs.low)

func tick(dt):
	if not is_instance_valid(world): return
	age+=dt
	view_width=get_viewport().get_visible_rect().size.aspect()
	if is_instance_valid(forearms):forearms.visible=false
	if menu:
		_home(dt)
		return
	if not sim.running: return
	var local=sim.me
	var ref_pos=local.p
	var before=watcher
	if local.lost: watcher=sim.gull_target
	if watcher and sim.players.has(watcher) and (local.lost or local.did_finish) and not sim.players[watcher].get("lost",false): ref_pos=sim.players[watcher].p
	else: watcher=0
	if before!=watcher:
		reset=true
		change_of_course=false
		pitch=0.
	if aboard and last_badges!=book.earned.size() and world.has_method("show_achievements"):
		world.show_achievements(book)
		last_badges=book.earned.size()
	world.tick(dt,sim.clock,ref_pos,sim.fallen,sim.fog,book.prefs.low)
	if is_instance_valid(guests):guests.tick(self,dt)
	if not aboard:world.pm.set_shader_parameter("first_person",book.prefs.fp and not watcher and landfall<=0. and not sim.laughs.has(sim.id))
	if is_instance_valid(foot_art):foot_art.tick(dt,ref_pos,book.prefs.low)
	if is_instance_valid(encounter_art):encounter_art.tick(dt,ref_pos,book.prefs.low)
	if is_instance_valid(cable_art):cable_art.tick(dt,ref_pos,book.prefs.low)
	if local.rope>=0 and not is_instance_valid(tension_art):
		tension_art=preload("res://tension_art.gd").new()
		pieces.add_child(tension_art)
	if is_instance_valid(tension_art):tension_art.follow(local,trails)
	if is_instance_valid(waterways):waterways.tick(sim.clock,ref_pos,book.prefs.low)
	if is_instance_valid(crags):
		crags.tick(ref_pos,book.prefs.low)
		if is_instance_valid(wreck):
			wreck.rotation.z=-0.21+0.013*sin(sim.clock*0.83)
			wreck.position.y=-4.1+(ridge.sea_level(sim.clock)+1.8)*0.48
			wreck.visible=ref_pos.z> -195
		for key in crossing_meshes:
			var mesh=crossing_meshes[key]
			mesh.visible=not sim.fallen.has(key)
			if mesh.visible:_span_detail(mesh,bridge_ranges[key],ref_pos,book.prefs.low)
			mesh.position.y=0.066*sin(sim.clock*34) if sim.cracked.has(key) else 0.0
	for i in avatars.keys():
		if not sim.players.has(i) and (i!=-1 or not showcase):
			avatars[i].queue_free()
			shadows[i].queue_free()
			avatars.erase(i)
			if birds.has(i):
				birds[i].queue_free()
				birds.erase(i)
			masking.erase(i)
			shadows.erase(i)
	for id in sim.players:
		var data=sim.players[id]
		var mine=id==sim.id
		var a=avatar(id,book.prefs.style if mine else data.style,book.prefs.hat if mine else data.get("hat",0),book.prefs.gear if mine else data.get("gear",0))
		a.dye(book.prefs.get("pigment",-1) if mine else data.get("pigment",-1))
		var st=local.state if mine else data.s
		var pos=local.p if mine else data.p
		var facing=local.face if mine else data.f
		a.parcel_span=0.
		a.parcel_push=0.
		if sim.crew!=null and st in ["idle","run"] and (sim.crew.hands.ready if mine else data.get("palm",false)):
			facing=sim.crew.hands.yaw if mine else data.f
			a.parcel_span=.214
			a.parcel_push=.55
		if not aboard and sim.dispatch!=null and st in ["idle","run"]:
			var bait=sim.dispatch.bait
			var poised=bait.aiming if mine else data.get("supply",0)>0
			var release=bait.follow_through/.38 if mine else data.get("throwing",0)/15.
			if poised or release>0.:
				facing=(yaw if poised else bait.release_yaw) if mine else data.f
				a.parcel_span=.154 if poised else .154+.073*(1.-release)
				a.parcel_push=.13 if poised else .13+.78*sin(PI*(1.-release))
		if not mine and sim.crew!=null and sim.crew.others.has(id) and st in ["idle","run"]:
			var extra=sim.crew.others[id].view
			if extra[1]==4:a.parcel_span=.245 if extra[0]==1 else .177
		if mine and not aboard and sim.dispatch!=null and st in ["idle","run"]:
			var c=sim.dispatch.cast
			if c.aiming or c.release_left>.14 or c.catch_left>.14:
				a.parcel_span=.245 if sim.dispatch.active_kind()==1 else .177
				a.parcel_push=sin(PI*clampf((.43-c.release_left)*3.6,0.,1.)) if c.release_left>0. else 0.
				facing=c.bearing if c.release_left>0. else yaw
		# The dressing mirror renders this local model, even with first-person
		# body culling. Follow an idle look without rotating physics or peers.
		if mine and aboard and book.prefs.fp and st=="idle" and not watcher and not showcase and sim.photo_left<=0.:
			facing=yaw
		if local.lost if mine else data.get("lost",false):
			if not birds.has(id):
				birds[id]=LetterGull.new()
				pieces.add_child(birds[id])
				birds[id].build(mat)
			var bird=birds[id]
			bird.visible=mine or pos.distance_squared_to(ref_pos)<2500.
			if bird.visible:
				bird.fly(dt,pos,facing,age,id)
				if ridge.roof(pos)<bird.position.y+0.3 or ridge.height_at(bird.position.x,bird.position.z)>bird.position.y-0.15: bird.visible=false
			a.position=pos
			a.visible=false
			shadows[id].visible=false
			if mine: visual=pos
			continue
		if birds.has(id):
			birds[id].queue_free()
			birds.erase(id)
		if st=="climb" and not aboard:
			var n=ridge.footing(pos)
			if mine and local.tor_grip>=0:n=-local.slope_dir
			elif not mine and ridge.tors!=null and n.y>.73:n=Vector3(sin(facing),0.,cos(facing))
			var side=Vector3(n.x,0,n.z)
			pos+=side*0.22
		var vel=local.v if mine else data.v
		var ride=local.carried_by if mine else sim.rides.find_key(id)
		if ride and avatars.has(ride):
			pos=avatars[ride].position+Vector3(0,0.5,0.54).rotated(Vector3.UP,avatars[ride].rotation.y)
			st="sit"
		var snap=reset or a.position.distance_to(pos)>4.5 or sim.cables.busy(id)
		a.position=pos if snap else a.position.lerp(pos,1.0-exp(-(35.0 if mine else 15.5)*dt))
		a.rotation.y=facing if snap else lerp_angle(a.rotation.y,facing,1.0-exp(-20*dt))
		if st=="climb" and not aboard:
			a.set_climb_surface(ridge,local.p if mine else data.p,local.tor_grip if mine else -2,local.grip_points if mine else null)
			if mine:
				a.wall_pose.toe_level=local.toe_level
				var weight=absf(local.brace.axis.dot(a.wall_pose.axes.x)) if local.brace.carrying else 0.
				a.wall_pose.knee_width=move_toward(a.wall_pose.knee_width,weight,dt*6.6)
		elif mine and st=="rope" and local.rope>=0:
			a.set_rope_line(local.line)
		if mine: a.look_up=clampf((target_pos().y-pos.y)/6,0,1) if not aboard else 0.0
		if sim.laughs.has(id) and not (aboard and sim.photo_left>0.0):a.animate(dt,"laugh",0.,0.,sim.laughs[id])
		elif not (aboard and sim.photo_left>0.0): a.animate(dt,st,Vector2(vel.x,vel.z).length(),vel.y,age+0.072*id)
		a.visible=not (mine and book.prefs.fp and not watcher) and (mine or pos.distance_squared_to(ref_pos)<37000)
		shadow_position(id,pos)
		if mine:
			visual=a.position
			if treads!=null:treads.tick(sim,world,a)
			if not book.prefs.fp or watcher:
				var coat=local.hand_chalk()
				for arm in a.arms:arm.set_instance_shader_parameter("palm_dust",coat)
			var loop=local.sling
			if loop.active and st=="climb":
				sling_art.update(pieces,loop.anchor,loop.normal,a.world_foot_points[loop.index],loop.progress,loop.loaded,loop.index,a.world_foot_normals[loop.index],ridge)
			else:sling_art.clear()
	if local.balloon>0 and not local.lost:
		if not is_instance_valid(balloon_model):
			balloon_model=Parcel.new()
			pieces.add_child(balloon_model)
			balloon_model.build(16)
			balloon_model.scale=Vector3.ONE*2.7
		balloon_model.ride(local.kite>0.)
		balloon_model.position=visual+Vector3.UP*2.35
		balloon_model.visible=true
	elif is_instance_valid(balloon_model): balloon_model.visible=false
	for k in drops:
		var node=drops[k]
		node.visible=not sim.fallen.has(k) and node.position.distance_squared_to(ref_pos)<(1250 if book.prefs.low else 4350)
	for i in mini(sim.express.size(),postboxes.size()):
		var box=postboxes[i]
		box.position=sim.express[i].p
		box.signal_state(sim.express[i].state,age,yaw,ref_pos)
	for i in threats.size():
		var h=ridge.hazards[i]
		var d=sim.hazard_data[i]
		var hazard=threats[i][0]
		var ring=threats[i][1]
		var t=ridge.tiles[h.id]
		var near_player=t.p.distance_squared_to(ref_pos)<2150 and not sim.fallen.has(h.id)
		hazard.visible=near_player and (h.kind!=2 or d.live)
		ring.visible=near_player and d.warning
		if near_player:
			hazard.position=d.pos
			if h.kind==1: hazard.rotation.z=sin(d.u*TAU)*-4
			elif h.kind==4: hazard.rotation.z=sin(d.u*TAU)*0.32
			else: hazard.rotation.y=age*1.3
			var y=d.surface
			ring.position=Vector3(d.pos.x,y+0.11,d.pos.z)
			var normal=ridge.normal_at(d.pos.x,d.pos.z)
			ring.quaternion=Quaternion(Vector3.UP,normal)*Quaternion(Vector3.UP,age*0.71)
			ring.scale=Vector3.ONE*(d.radius*(0.94+0.06*sin(18*age)))
	if sim.laughs.has(sim.id) and sim.photo_left<=0. and not watcher:
		_laugh_frame(avatars[sim.id],sim.laughs[sim.id])
		if effects:effects.tick(visual,book.prefs.low,cam.global_position)
		if is_instance_valid(tide_art):tide_art.lower_hand()
		return
	laugh_shot=false
	if aboard and sim.get("photo_left")!=null and sim.photo_left>0.0:
		if is_instance_valid(tide_art):tide_art.lower_hand()
		group_frame(dt)
		return
	if group_pose: reset_group()
	if showcase and aboard:
		if is_instance_valid(tide_art):tide_art.lower_hand()
		try_outfit(dt)
		return
	if is_instance_valid(preview_hero):
		preview_hero.visible=false
		preview_hero=null
		reset=true
	update_camera(dt)
	if landfall>0 and is_instance_valid(wreck): shore_cutscene()
	if effects:effects.tick(ref_pos if watcher else visual,book.prefs.low,cam.global_position)
	if is_instance_valid(tide_art):tide_art.tick(self)
	if is_instance_valid(post_art):post_art.tick(sim,cam,dt,book.prefs.fp and not watcher and landfall<=0.)
	if is_instance_valid(wildling_art):wildling_art.tick(sim,cam,dt)
	if is_instance_valid(reply_art):reply_art.tick(sim,cam.global_position,book.prefs.low)
	if is_instance_valid(relay_art):relay_art.tick(sim,self,dt)
	if is_instance_valid(senses_art):senses_art.tick(self,dt)
	if book.prefs.fp and not watcher and landfall<=0 and not local.lost and local.down<=0 and not local.did_finish and not local.carried_by:
		if not is_instance_valid(forearms):
			forearms=ViewArms.new()
			cam.add_child(forearms)
		forearms.tick(self,dt)

# Two short shots. The gameplay camera keeps updating behind them, so
# look, movement, a resume or a skip can return to control without a blend lag.
func shore_cutscene():
	var t=LANDFALL_SECONDS-landfall
	var hero=avatars[sim.id]
	hero.visible=true
	if t<1.73:
		var f=t/1.73
		cam.position=Vector3(-38.0+f*7.0,3.4+f*4.0,63.0-f*2.0)
		cam.fov=61.0
		cam.look_at(wreck.position+Vector3(5.0+3.5*f,10.0,0))
		cam.rotate_object_local(Vector3.BACK,0.025*cos(f*PI))
	else:
		var f=smoothstep(0.0,1.72,landfall)
		var q=cam.global_transform
		var lens=cam.fov
		cam.position=visual+Vector3(2.7,6.25,15.3)
		cam.look_at(visual+Vector3(0,4.0,-9.5))
		cam.global_transform=q.interpolate_with(cam.global_transform,f)
		cam.fov=lerpf(lens,52.0,f)
		hero.visible=not book.prefs.fp or cam.position.distance_to(visual+Vector3.UP)>1.44
	_actor_lod()

func shadow_position(id,pos):
	var sh=shadows[id]
	var y=ridge.floor_at(pos) if aboard else ridge.height_at(pos.x,pos.z)
	var normal=ridge.normal_at(pos.x,pos.z)
	if aboard:
		if ridge.on_stairs(pos): normal=Vector3(0,1.0,0.469).normalized()
		elif ridge.in_museum(pos): normal=Vector3.UP
	if not aboard:
		var platform=maxf(ridge.bridge_y(pos,ridge.row_of(pos.z)),ridge.upper_floor(pos))
		if platform>y:
			y=platform
			normal=ridge.footing(pos) if ridge.upper_floor(pos)>=platform else Vector3.UP
	sh.visible=y>-500 and pos.y-y<6.5 and pos.y-y> -0.23 and normal.y>0.42
	sh.position=Vector3(pos.x,y+0.039,pos.z)
	if sh.visible:
		sh.quaternion=Quaternion(Vector3.UP,normal)
		sh.scale=Vector3.ONE*clampf(1-(pos.y-y)*0.073,0.55,1.0)

func look(delta:Vector2):
	yaw-=delta.x*0.0044*book.prefs.sensitivity
	pitch=clampf(pitch-delta.y*0.0041*book.prefs.sensitivity,-1.40 if book.prefs.get("fp",false) else -1.20,1.44 if book.prefs.get("fp",false) else 1.31)
	auto_time=0
	guided=false
	change_of_course=false

func next_tile():
	var row=ridge.row_of(sim.me.p.z)
	if aboard: return ridge.main[mini(row+1,ridge.end)]
	return ridge.main[mini(row+1,ridge.end)]

func next_camp():
	if aboard: return ridge.main[0]
	return ridge.main[mini(sim.me.cp+ridge.length,ridge.end)]

func target_pos():
	if aboard:
		var pos=sim.me.p
		if ridge.in_museum(pos) and not ridge.on_stairs(pos):
			if pos.z<15.53 and absf(pos.x)>2.47:
				return Vector3(signf(pos.x)*4.31,ridge.GALLERY_Y,16.62)
			if pos.z<5.25: return Vector3(4.85,ridge.GALLERY_Y,6.62)
			if absf(pos.x)>1.73: return Vector3(0,ridge.GALLERY_Y,16.76)
			return Vector3(0,ridge.GALLERY_Y+0.96,12.69)
		if ship_marker==4:
			if ridge.on_stairs(pos) or (absf(pos.x)<2.3 and pos.z>-2.3 and pos.z<5.6):
				return Vector3(0,-4.55,16.3)
			return Vector3(0,0,3.63)
		return ridge.spots[ship_marker].p
	return sim.me.p+Vector3.FORWARD if sim.me.did_finish else next_camp().p

func center():
	if menu or not sim.running: return
	# In the field, leveling the camera must preserve the bearing the player chose.
	if not aboard:
		if reset:yaw=0.
		yaw_goal=yaw
		change_of_course=false
		pitch=.23 if reset and ridge.rugged and sim.me.cp/ridge.length==ridge.citadel else 0.
		auto_time=0
		guided=false
		return
	var vec=Vector3.FORWARD if reset else target_pos()-sim.me.p
	yaw_goal=atan2(-vec.x,-vec.z) if vec.length()>0.2 else 0.0
	if reset: yaw=yaw_goal
	else: change_of_course=true
	pitch=0.
	auto_time=0
	guided=false

func _blocked(probe):
	return ridge.camera_blocked(probe,visual) if aboard else ridge.camera_blocked(probe)

# The shoulder offset on a mantle can put the eye on the far side of
# a trunk even when neither end lies inside it. Keep it on the side the
# player is standing on, using the same trunk radii as foot collision.
func _wood_eye(nearby:Vector3,foot:Vector3)->Vector3:
	if ridge.forest.is_empty():return nearby
	var a=Vector2i(floori(foot.x/4.),floori(foot.z/4.))
	var b=Vector2i(floori(nearby.x/4.),floori(nearby.z/4.))
	for z in range(mini(a.y,b.y),maxi(a.y,b.y)+1):
		for x in range(mini(a.x,b.x),maxi(a.x,b.x)+1):
			var key=Vector2i(x,z)
			if not ridge.forest.has(key):continue
			for trunk in ridge.forest[key]:
				if nearby.y<trunk.p.y or nearby.y>trunk.p.y+4.5:continue
				var away=(foot-trunk.p)*Vector3(1.,0.,1.)
				var length=away.length()
				if length<.001:continue
				away/=length
				# Pull in the lean before the near plane encounters the bark.
				var gap=length-trunk.radius-.24
				if gap>=1.15:continue
				var rest=Vector3(foot.x,nearby.y,foot.z)
				var candidate=rest.lerp(nearby,smoothstep(.03,.65,gap))
				candidate+=away*maxf(0.,trunk.radius+.267-away.dot(candidate-trunk.p))
				if not _blocked(candidate):nearby=candidate
	return nearby

# An overhang or a trunk can block every point on the straight line to
# the new view. First try to slide around it within the normal eye speed
# budget. Rotation is always the player's, even if the camera has to wait.
func _slide_eye(anchor:Vector3,foot:Vector3,goal:Vector3,limit:float)->Vector3:
	var answer=Vector3.INF
	var best=INF
	var around=Vector3.RIGHT
	for z in [0.,.5,-.5]:
		var ring=around*sqrt(1.-z*z)+Vector3.UP*z
		for step in 12:
			var point=anchor+ring.rotated(Vector3.UP,step*(TAU/12.))*limit
			if point.y<foot.y+.97 or point.y>foot.y+2.02:continue
			if Vector2(point.x-foot.x,point.z-foot.z).length_squared()>.95:continue
			var score=goal.distance_squared_to(point)
			if score>=best or _blocked(point) or _blocked(last_eye.lerp(point,.5)):continue
			best=score
			answer=point
	return answer

# A planted climber can scan horizontally without dragging the eye
# around the shoulders. Let the last reach settle before locking, and
# release immediately for a pitch change, a real stride or a camera cut.
var _still_on_wall=0.
var _still_pitch=INF

# Keep the viewpoint in the same pocket of clear air while the shoulders
# swap faces. A single fallback to knee level must not pitch the player
# through the floor and back. Rotation is never damped here.
func _follow_eye(nearby:Vector3,foot:Vector3,dt:float)->Vector3:
	if not reset and dt>0. and dt<.18 and last_eye.is_finite() and foot.distance_squared_to(last_foot)<.00000001 and sim!=null and sim.me!=null and sim.me.wall>=0 and absf(pitch-_still_pitch)<.0001 and not _blocked(last_eye):
		_still_on_wall=minf(.16,_still_on_wall+dt)
		if _still_on_wall>=.15:return last_eye
	else:
		_still_on_wall=0.
		_still_pitch=pitch
	# Visual shoulders can still be on the underside of a ledge after the
	# collision body rounds it. A clear point underneath is a different
	# pocket of air. Keep every interpolation target at head height.
	if nearby.y<foot.y+1.02 or nearby.y>foot.y+1.95:
		nearby.y=clampf(nearby.y,foot.y+1.02,foot.y+1.95)
		if _blocked(nearby):
			for h in [1.32,1.19,1.04]:
				var inner=foot+Vector3.UP*h
				if not _blocked(inner):
					nearby=inner
					break
	nearby=_wood_eye(nearby,foot)
	var result=nearby
	if not reset and last_eye.is_finite() and dt>0. and dt<.18 and foot.distance_squared_to(last_foot)<2.25:
		var delta=foot-last_foot
		var anchor=last_eye+delta
		var extra=nearby-anchor
		var limit=3.1*dt
		if extra.length_squared()>limit*limit or _blocked(nearby):
			var soft=anchor+extra.limit_length(limit)
			# Try small variations in the player's movement before switching
			# height. Remain within reach of the real head under an overhang.
			var found=false
			for point in [soft,anchor,Vector3(soft.x,anchor.y,soft.z),anchor+Vector3.UP*limit,anchor-Vector3.UP*limit]:
				if point.y<foot.y+.97 or point.y>foot.y+2.02 or Vector2(point.x-foot.x,point.z-foot.z).length_squared()>.95:continue
				if _blocked(point):continue
				result=point
				found=true
				break
			if not found:
				var skim=_slide_eye(anchor,foot,nearby,minf(limit*1.65,.22))
				if skim.is_finite():
					result=skim
					found=true
			if not found:
				for k in [.15,.30,.45,.65,.83,1.]:
					var sample=soft.lerp(nearby,k)
					if sample.y>=foot.y+.97 and not _blocked(sample):
						result=sample
						break
	# The filtered avatar can lag a mantle at very low frame rates. The
	# feet of the actual capsule give a second, independent safe column.
	if _blocked(result):
		for h in [1.37,1.15,.94,.78]:
			var fallback=foot+Vector3.UP*h
			if not _blocked(fallback):
				result=fallback
				break
	if _blocked(result):
		# A trunk can touch the capsule exactly at the float tolerance.
		# Test a ring at eye height before lowering the chin any farther.
		var brow=foot+Vector3.UP*clampf(result.y-foot.y,.87,1.52)
		for dist in [.051,.14,.26]:
			for side in 8:
				var alternative=brow+Vector3.RIGHT.rotated(Vector3.UP,side*PI/4.)*dist
				if _blocked(alternative) or _blocked(alternative.lerp(brow,.34)):continue
				result=alternative
				break
			if not _blocked(result):break
	result=_lens_room(result)
	last_foot=foot
	last_eye=result
	return result

# Even a six-millimetre near plane has a wider diagonal. Keep that tiny
# circle clear independently of yaw so panning in a crack cannot pump the
# head backwards and forwards. Ignore rocks above or below this eye.
func _lens_room(eye:Vector3)->Vector3:
	if ridge.tors==null or not ridge.has_meta("rock_fell"):return eye
	var radius=.0068*sqrt(1.+.611*(1.+view_width*view_width))
	var start=eye
	for pass_ in 3:
		var moved=false
		for rock in ridge.tors.nearby(eye):
			var q=Vector2(eye.x,eye.z)-rock._origin
			if q.length_squared()>(rock.bound+radius)**2:continue
			var face=-1
			var room=0.
			for i in rock._plane.size():
				var axis:Vector2=rock._plane[i]
				var gap=q.dot(axis)-1.
				if gap<=0.:continue
				if gap*gap>=radius*radius*axis.length_squared():
					face=-1
					break
				var distance=gap/axis.length()
				if distance>room:
					room=distance
					face=i
			if face<0:continue
			var s=rock.edge[face]
			var t=rock.edge[(face+1)%rock.edge.size()]
			if eye.y>maxf(rock.top[s].y,rock.top[t].y)+radius:continue
			if eye.y<minf(rock.bottom[s].y,rock.bottom[t].y)-radius:continue
			var n:Vector2=rock._plane[face].normalized()
			var safe=eye+Vector3(n.x,0.,n.y)*(radius-room+.0001)
			if start.distance_squared_to(safe)>.045*.045 or _blocked(safe):continue
			eye=safe
			moved=true
		if not moved:break
	return eye

# The eye can be clear while a corner of the near rectangle cuts the
# side of a rock in a cleft. Keep the view pose and field of view fixed.
# Only shorten the near depth when the nearest supporting planes require it.
func _incline_near(depth:float,dy:float,n:Vector3,x:float,y:float)->float:
	var frame=cam.global_basis
	var rate=x*absf(n.dot(frame.x))+y*absf(n.dot(frame.y))+n.dot(frame.z)
	if rate<=0.:return depth
	return clampf(absf(dy*n.y)*.92/rate,.006,depth)

func _rock_near(eye:Vector3)->float:
	var depth=.044
	if aboard or ridge.tors==null or not ridge.has_meta("rock_fell"):return depth
	var basis_=cam.global_basis
	var y=tan(deg_to_rad(cam.fov*.5))
	var x=y*view_width
	var radius=depth*sqrt(1.+x*x+y*y)
	# Vertical clearance alone overestimates space on a very steep bank.
	var floor_gap=eye.y-ridge.height_at(eye.x,eye.z)
	if floor_gap<1.5:
		depth=_incline_near(depth,floor_gap,ridge.normal_at(eye.x,eye.z),x,y)
	for rock in ridge.tors.nearby(eye):
		var q=Vector2(eye.x,eye.z)-rock._origin
		if q.length_squared()>(rock.bound+radius)**2:continue
		var safe=-1.
		var face=-1
		for i in rock._plane.size():
			var plane:Vector2=rock._plane[i]
			var gap=q.dot(plane)-1.000012 # include span() tolerance and float rounding
			if gap<=0.:continue
			var n=Vector3(plane.x,0.,plane.y)
			# Largest inward projection of the four corners per metre.
			var rate=x*absf(n.dot(basis_.x))+y*absf(n.dot(basis_.y))+n.dot(basis_.z)
			if rate<=0. or gap>=depth*rate:
				face=-1
				break
			if gap>safe*rate:
				safe=gap/rate
				face=i
		if face<0:
			# Above a cap or beneath a sloping roof, the eye may already
			# project inside the footprint and have no outside side plane.
			var slab=rock.span(eye)
			if slab.y> -9000.:
				if eye.y>=slab.y:depth=_incline_near(depth,eye.y-slab.y,rock.normal,x,y)
				elif eye.y<=slab.x:depth=_incline_near(depth,slab.x-eye.y,rock.low_normal,x,y)
			continue
		var a=rock.edge[face]
		var b=rock.edge[(face+1)%rock.edge.size()]
		if eye.y>maxf(rock.top[a].y,rock.top[b].y)+radius:continue
		if eye.y<minf(rock.bottom[a].y,rock.bottom[b].y)-radius:continue
		depth=clampf(safe*.93,.006,depth)
	return depth

func update_camera(dt):
	var me=sim.me
	var wall=me.wall>=0
	var fp=book.prefs.fp and not watcher
	if watcher:
		visual=sim.players[watcher].p
		wall=sim.players[watcher].s=="climb"
	if change_of_course:
		yaw=lerp_angle(yaw,yaw_goal,1.0-exp(-10.5*dt))
		if absf(angle_difference(yaw,yaw_goal))<0.008: change_of_course=false
	var slope=-0.155
	if aboard:
		slope=-0.195
		if ridge.on_stairs(visual):
			slope=0.035 if cos(yaw)>0 else -0.326
		elif ridge.in_museum(visual): slope=-0.12
	elif wall: slope=0.033
	elif me.state=="glide" or me.v.y < -4.0: slope=-0.425
	elif visual.z> -28: slope=lerpf(-0.04,-0.155,smoothstep(6.0,27.0,-visual.z))
	else:
		var front=visual+Vector3.FORWARD.rotated(Vector3.UP,yaw)*5.5
		var ahead=ridge.height_at(front.x,front.z)-visual.y
		if ahead>2.4: slope=-0.07
		elif ahead< -4.0: slope=-0.29
	if fp:
		# Eye height stays independent of the squash and footfall animation.
		slope=-.087
		# No automatic tilt when passing an item or releasing a grip.
		# The thumb controls the horizon during the entire climb.
	# Ease the third-person view over a stationary courier's shoulder when the
	# two lids would be obscured. Keep manual yaw, pitch and collision checks.
	var inspect_case=false
	if not aboard and not fp and not wall and not watcher and not sight_pad and me.ground>=0 and me.v.length_squared()<.25 and not me.did_finish:
		var id=sim.cargo.nearby(sim)
		if id>=0:
			var dir=ridge.tiles[id].p-visual
			dir.y=0.
			inspect_case=dir.normalized().dot(Vector3.FORWARD.rotated(Vector3.UP,yaw))>.72
		if inspect_case:near_case_time=.84
		elif near_case_time>0. and dt>0.:near_case_time=maxf(0.,near_case_time-dt)
		if near_case_time>0.:slope=minf(slope,-.88)
	else:near_case_time=0.
	if sight_pad and not wall and not aboard:slope=-.40 if fp else -.76
	pitch_follow=slope if reset else lerpf(pitch_follow,slope,1-exp(-5.3*dt))
	var theta=clampf(pitch+pitch_follow,-1.45 if fp else -1.29,1.41 if fp else 1.32)
	if sight_pad and not fp and not aboard:theta=clampf(theta,-1.15,-.67)
	var forward=Vector3.FORWARD.rotated(Vector3.RIGHT,theta).rotated(Vector3.UP,yaw)
	var focus=visual+Vector3.UP*(ViewArms.EYES if fp else (1.65 if wall else 1.32))
	# Follow the climbing shoulders over a lip, without rolling the horizon
	# or letting a waving hand or the head's idle bob steer the lens.
	if fp:
		var offset=Vector3.ZERO
		var hero=avatars[sim.id]
		if wall and me.state=="climb" and hero.wall_pose.active:
			var shoulders=(hero.arms[0].global_position+hero.arms[1].global_position)*.5
			offset=(shoulders+Vector3.UP*.235-hero.chest.global_basis.z*.023-focus).limit_length(1.13)
			# Lean just clear of the belly when looking for a foothold.
			offset+=(Vector3.UP*.218-hero.chest.global_basis.z*.273)*smoothstep(.24,1.38,-theta)
		elif me.state=="glide":
			# The glide pose pitches the chest far beyond the hips. Look out
			# over the actual shoulders instead of through the breastbone.
			# The camera remains upright, with the same clearance checks.
			var shoulders=(hero.arms[0].global_position+hero.arms[1].global_position)*.5
			var forward_lean=-hero.global_basis.z*(.184+.22*smoothstep(.25,1.27,-theta))
			offset=(shoulders+Vector3.UP*.396+forward_lean-focus).limit_length(.67)
		elif not wall and me.state!="rope":
			offset=-hero.global_basis.z*.408*smoothstep(.52,1.36,-theta)
		var weight=1.-exp(-15.*dt)
		climb_eye=offset if reset else climb_eye.move_toward(climb_eye.lerp(offset,weight),dt*4.1)
		if climb_eye.length_squared()>.00001:
			for portion in [1.,.66,.33]:
				var eye=focus+climb_eye*portion
				if not _blocked(eye):
					focus=eye
					break
	else:climb_eye=Vector3.ZERO
	if not aboard:
		var roof=ridge.roof(visual)
		if fp and roof<me.p.y+1.42 and me.down<=0 and not me.lost:
			# Never lower the camera to the underside of a boulder the
			# physics body is already standing on or climbing past.
			roof=ridge.roof(me.p)
			focus=me.p+Vector3.UP*1.34
			if wall:
				# In a chimney tuck the chin, using only the clearance the
				# body really has. Keep the palms on their solved contacts.
				focus.y-=.263
				for dist in [.058,.108,.161,.221,.29]:
					var head=me.p+Vector3.UP*1.077-me.slope_dir*dist
					if _blocked(head) or _blocked(head+Vector3.UP*.05):break
					focus=head
		focus.y=minf(focus.y,roof-0.22)
	if fp:
		# On a mantle the interpolated origin sometimes trails the actual feet
		# into a ledge. Prefer the current safe side before lowering the eye.
		if _blocked(focus):
			for base_point in [visual,me.p]:
				for height in [1.32,1.13,.94,.76]:
					var test=base_point+Vector3.UP*height
					if not _blocked(test):
						focus=test
						break
				if not _blocked(focus):break
		# Against a vertical face the body can be only a few centimetres
		# outside the rock, especially just before a catch. Make room for
		# the near plane, never spring the camera past an obstruction.
		var retreat=Vector3.ZERO
		if not aboard and not _blocked(focus):
			for d in [.12,.24,.36]:
				if not _blocked(focus+forward*d):continue
				retreat=-forward*(.41-d)
				break
		brow_room=retreat if reset else brow_room.move_toward(retreat,dt*(2.4 if not retreat.is_zero_approx() else 1.62))
		if not brow_room.is_zero_approx():
			var room=focus
			for fraction in [.33,.67,1.]:
				var sample=focus+brow_room*fraction
				if _blocked(sample):break
				room=sample
			focus=room
	elif _blocked(focus):focus.y=visual.y+1.26
	if fp and not aboard and landfall<=0 and me.down<=0 and not me.lost:
		focus=_follow_eye(focus,me.p,dt)
	else:last_eye=Vector3.INF
	var desired=(4.74 if aboard else 4.36)*book.prefs.zoom
	if not fp:
		var step_size=desired/24.0
		for i in range(1,25):
			var u=i*step_size
			var test=focus-forward*u
			if _blocked(test):
				desired=maxf(0.045,u-step_size-0.08)
				break
		camera_arm=desired if reset or desired<camera_arm else lerpf(camera_arm,desired,1.0-exp(-7.8*dt))
	cam.fov=76.0 if fp else (66.0 if aboard else 70.0)
	var shift=0.0 if fp else camera_arm
	hidden_self=shift<(1.84 if hidden_self else 1.64)
	if hidden_self:
		avatars[watcher if watcher else sim.id].visible=false
	cam.position=focus-forward*shift
	cam.rotation=Vector3(theta,yaw,0)
	cam.near=_rock_near(focus) if fp else .065
	_clear_view(shift)
	_actor_lod()
	reset=false

# People on a narrow shelf can pass through the line from the lens to the
# followed courier. Keep their direction labels, shadow and interactions alive.
func _clear_view(shift:float):
	if sim.players.size()<2: return
	var follow=watcher if watcher else sim.id
	var focus=avatars[follow].position+Vector3.UP*0.94
	var eye=cam.position
	var axis=focus-eye
	var axis2=axis.length_squared()
	for id in sim.players:
		if id==follow or not avatars.has(id) or sim.players[id].get("lost",false):
			masking.erase(id)
			continue
		if sim.rides.get(id)==follow or sim.rides.get(follow)==id:
			masking.erase(id)
			continue
		var a=avatars[id]
		var ht=a.position+Vector3.UP*0.93
		var to=ht-eye
		var margin=0.13 if masking.get(id,false) else 0.0
		var blocked=to.length_squared()<pow(0.97+margin,2.0)
		if shift>0.1 and axis2>0.05 and to.length_squared()<(shift+1.75)*(shift+1.75):
			var projection=to.dot(axis)/axis2
			if projection>=-0.04 and projection<=1.0+(0.30+margin)/sqrt(axis2):
				var uv=cam.basis.inverse()*(to-axis*projection)
				var width=(0.637+margin)
				var height=(1.23+margin)
				blocked=blocked or (uv.x*uv.x/(width*width)+uv.y*uv.y/(height*height)<1.0)
		if blocked:
			a.visible=false
			masking[id]=true
		else: masking.erase(id)

func _actor_lod():
	for a in avatars.values():
		if a.visible and a.has_method("camera_detail"): a.camera_detail(cam,book.prefs.low)

# A clean, steady reverse angle for the requested performance. Test the path
# from the chest, so a wall just in front of the courier cannot hide their face.
var laugh_shot=false
var laugh_offset=Vector3.ZERO
func _laugh_frame(a,time:float):
	if not laugh_shot:
		laugh_shot=true
		var best=-1.
		for yaw_delta in [.48,-.48,0.,.89,-.89,1.38,-1.38,PI]:
			for rise in [.47,1.5,2.32]:
				var target=Vector3(0.,rise,-2.78).rotated(Vector3.UP,a.rotation.y+yaw_delta)
				var clear=0
				for step in range(1,13):
					if _blocked(visual+Vector3.UP*.82+target*(step/12.)):break
					clear=step
				var score=clear-.27*absf(yaw_delta)-rise*.25
				if score>best:
					best=score
					laugh_offset=target*maxf(.55,clear/12.)
				if clear==12:break
			if best>11.5:break
	a.visible=true
	hidden_self=false
	var tumble=Joy.window(time,12.84,13.75,17.49,18.41)
	var focus=visual+Vector3.UP*(.80-.38*tumble)
	cam.position=visual+Vector3.UP*.82+laugh_offset
	cam.near=.052
	cam.fov=clampf(rad_to_deg(2.*atan(1.045/maxf(1.,laugh_offset.length()))),39.,84.)
	cam.look_at(focus,Vector3.UP)
	_clear_view(laugh_offset.length())
	_actor_lod()
	reset=true

func try_outfit(dt):
	var a=avatar(-1,book.prefs.style,book.prefs.hat,book.prefs.gear)
	a.dye(preview_dye if preview_dye>=-1 else book.prefs.get("pigment",-1))
	preview_hero=a
	a.visible=true
	a.position=Vector3(0,2.24,-37.0)
	a.rotation.y=PI+wardrobe_angle
	a.animate(dt,"idle",0,0,age)
	shadows[-1].position=a.position+Vector3.UP*0.022
	cam.fov=48
	var offset=Vector3(view_width*0.435,0,0)
	cam.position=a.position+Vector3(0,1.05,2.64)-offset
	cam.look_at(a.position+Vector3(0,0.83,0)-offset)
	for i in sim.players:
		avatars[i].visible=false
		shadows[i].visible=false
	_actor_lod()

func group_frame(dt):
	var players=sim.players.keys()
	players.sort()
	group_pose=true
	var n=players.size()
	for i in n:
		var key=players[i]
		var a=avatars[key]
		a.position=Vector3((i-0.5*(n-1))*(1.38 if n==4 else 1.47),2.24,-36.53)
		a.visible=true
		a.rotation.y=PI+(i-0.5*(n-1))*0.07
		a.animate(dt,"wave" if i%2==0 else "cheer",0,0,age+i)
		shadows[key].visible=true
		shadows[key].position=a.position+Vector3.UP*0.026
	cam.fov=51
	cam.position=Vector3(0,3.42,-32.64)
	cam.look_at(Vector3(0,3.25,-36.48))
	_actor_lod()
func reset_group():
	group_pose=false
	reset=true
