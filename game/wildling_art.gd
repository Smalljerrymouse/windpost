extends Node3D
## Grounded, touchable wildlife. No HUD nodes or pollers. Parts share
## their species' meshes and animate only inside the near field.
const Garden=preload("res://wildling_garden.gd")
const Species=preload("res://wildling_species.gd")
const Quality=preload("res://field_quality.gd")
const U=Vector3.UP
const X=Vector3.RIGHT
const Z=Vector3.BACK
const O=Vector3.ZERO
var patches=[]
var relics=preload("res://post_relics.gd").new()
var _nook=preload("res://roost_view.gd").new()
var _meshes={}
var _zone=0
var _clock=0.
var _quality=2
var _shell:StandardMaterial3D
var _fronds:ShaderMaterial
var _pieces=[]

func _part(parent:Node3D,label:String,kind:int,pos:Vector3)->MeshInstance3D:
	var n=MeshInstance3D.new()
	n.name=label
	_bind(n,kind)
	if kind!=99:_pieces.append([n,kind])
	parent.add_child(n)
	n.position=pos
	return n

func _bind(n:MeshInstance3D,kind:int):
	if not _meshes.has(kind):
		var fine=_quality>=2
		if kind<0:_meshes[kind]=Garden.new().draw(_zone,kind==-1,fine)
		else:_meshes[kind]=Species.new().draw(_zone,kind,fine)
	n.mesh=_meshes[kind]
	var casts=kind in [Species.BODY,Species.HEAD,-2] and _quality>=2
	n.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_ON if casts else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if kind==-2 and _zone==0:
		if not _fronds:
			_fronds=ShaderMaterial.new()
			_fronds.shader=preload("res://frond_bend.gdshader")
		n.material_override=_fronds
	elif _quality>=2 and (kind==Species.EYES or (kind in [Species.BODY,Species.ARM_L,Species.ARM_R] and _zone in [0,2,6,7,9])):
		if not _shell:
			_shell=n.mesh.surface_get_material(0).duplicate()
			_shell.specular_mode=BaseMaterial3D.SPECULAR_SCHLICK_GGX
			_shell.roughness=.59
			_shell.metallic_specular=.29
		n.material_override=_shell
	else:n.material_override=null

func _retune(q:int):
	var rebuild=(_quality>=2)!=(q>=2)
	_quality=q
	if not rebuild:return
	# Mesh swaps do not recreate site state or relocate a creature while a
	# gesture is in progress. Shadow disks keep their shared material.
	var shadow=_meshes.get(99)
	_meshes.clear()
	if shadow:_meshes[99]=shadow
	for entry in _pieces:_bind(entry[0],entry[1])

func _node(parent:Node3D,label:String,pos:Vector3)->Node3D:
	var n=Node3D.new()
	n.name=label
	parent.add_child(n)
	n.position=pos
	return n

func _shadow(parent:Node3D,pos:Vector3):
	const M=preload("res://alpine_mesh.gd")
	if not _meshes.has(99):
		var paint=StandardMaterial3D.new()
		paint.vertex_color_use_as_albedo=true
		paint.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
		paint.cull_mode=BaseMaterial3D.CULL_DISABLED
		paint.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
		var m=M.new()
		for i in 4:
			m.disk(U*.001*i,.395-i*.069,.337-i*.059,Color(.066,.115,.156,.084+.018*i),12)
		var mesh=m.emit(parent,paint,"Shade")
		mesh.position=pos
		_meshes[99]=mesh.mesh
		return mesh
	return _part(parent,"Shade",99,pos)

func setup(j):
	var field=j.wildlings
	field.settle_trees(j)
	_zone=field.zone
	_tracks.setup(_zone)
	_quality=Quality.level(j.book)
	_clock=j.clock
	for s in field.sites:
		var grove=_node(self,"Garden"+str(s.slot),s.root)
		var stem=_part(grove,"Stem",-2,O)
		stem.rotation.y=s.yaw
		var crop=_part(stem,"Crop",-1,field.FOOD[_zone])
		crop.visible=field.available(s,false)
		_shadow(grove,U*.022).quaternion=Quaternion(U,j.r.footing(s.root))
		var a={"site":s,"grove":grove,"stem":stem,"crop":crop}
		if s.animal:
			var plane=_node(grove,"Bank",s.at-s.root)
			plane.quaternion=Quaternion(U,s.normal)
			a.bank=plane
			a.shade=_shadow(plane,U*.018)
			a.turn=_node(plane,"Turn",O)
			a.turn.rotation.y=s.yaw
			a.back=_part(a.turn,"Body",Species.BODY,O)
			a.head=_part(a.back,"Head",Species.HEAD,Species.NECK[_zone])
			a.eyes=_part(a.head,"Eyes",Species.EYES,Species.PUPIL[_zone]*Vector3(0,1,1))
			a.left=_part(a.back,"Left",Species.ARM_L,Species.ARM[_zone]*Vector3(-1,1,1))
			a.right=_part(a.back,"Right",Species.ARM_R,Species.ARM[_zone])
			a.gift=_part(a.back,"Gift",Species.OFFER,Species.HAND[_zone])
			a.gift.visible=field.available(s,true)
			a.fx=_part(grove,"Motes",Species.MOTES,s.pet_hit-s.root)
			a.fx.visible=false
		patches.append(a)

func _fly_to(mesh:MeshInstance3D,origin:Vector3,target:Vector3,progress:float):
	if progress>=.94:
		mesh.hide()
		return
	var f=smoothstep(.07,1.,progress)
	mesh.global_position=origin.lerp(target,f)+U*sin(PI*f)*.31
	mesh.scale=Vector3.ONE*maxf(.02,1.-f*f)
	mesh.rotation.y=3.4*f

func _pose(j,a,t:float,c:float,flinch:float):
	var breathe=sin(3.27*t)
	var bounce=sin(2.12*t)
	var step=sin(5.54*t)
	var blink=fposmod(t,4.86+sin(a.site.phase)*.83)
	var lid=minf(1.,absf(blink-.11)*10.)
	if a.site.slot%2==0:lid=minf(lid,absf(blink-.39)*11.)
	a.eyes.scale.y=clampf(lid-flinch*.59,.088,1.)
	a.gift.position=Species.HAND[_zone]
	var wind=clampf(preload("res://lee_air.gd").flow(j.r,a.site.at+Vector3.UP*.46,j.r.wind(j.clock))*.56,-1.,1.)
	match _zone:
		1:
			# Hover in the lee of a gust. The two pairs of wings fold in
			# opposite directions, with slower strokes while offering honey.
			var beat=sin(36.*t)
			a.back.position=Vector3(.13*wind+.092*bounce*(1.-c),.091*breathe+.09*c+.151*flinch,.1*c)
			a.back.rotation=Vector3(.07*step-.17*c,.18*bounce,-.11*wind)
			a.head.rotation=Vector3(-.159*c+.052*bounce,.12*breathe,.12*step)
			a.left.rotation.z=-.37-.66*beat
			a.right.rotation.z=.37+.66*beat
			a.shade.scale=Vector3.ONE*(.74-.09*breathe)
		2:
			# A rain frog swallows and bobs at the first change in pressure.
			var rain=j.r.weather==2 or (j.r.forecast==2 and j.r.change_in<14.)
			var pulse=pow(.5+.5*sin(t*(6.8 if rain else 3.23)),3.)
			var crouch=1.-c
			a.back.scale=Vector3(1.+.053*crouch,1.-.16*crouch+.041*breathe,1.)
			a.back.position.y=.15*flinch
			a.head.scale.y=1.+pulse*(.191 if rain else .074)
			a.head.rotation=Vector3(-.271*c-.104*pulse,.157*breathe,.069*bounce)
			a.left.rotation=Vector3(.313-.57*c,.115*step,0.)
			a.right.rotation=Vector3(.313-.57*c,-.115*step,0.)
			a.gift.position+=U*(.084*c-.025)+Z*.01
		3:
			var tucked=(1.-c)*(.92 if j.r.weather==5 else .55)
			a.back.scale.y=1.-.13*tucked+.021*bounce
			a.back.position=U*(.08*flinch)
			a.head.position=Species.NECK[_zone]+Vector3(-.066*tucked,-.056*tucked,.042*c)
			a.head.rotation=Vector3(.19*tucked-.231*c,.15*bounce-.2*tucked,.105*breathe+.21*tucked)
			for limb in [a.left,a.right]:limb.rotation.x=.103-.56*c
			a.gift.position+=Vector3(0,.038*c,.015*c)
		4:
			var lit=j.me.lamp>0.
			var flap=sin((8.14 if lit else 12.47)*t)
			a.back.rotation=Vector3(-.115*c,.091*bounce,-.135*step)
			a.back.position=Vector3(.092*breathe,.137*bounce+.119*c,.09*c)
			a.head.rotation=Vector3(-.16*c,.133*step,.177*breathe)
			a.left.rotation.y=-.079+flap*.781
			a.right.rotation.y=.079-flap*.781
			a.shade.scale=Vector3.ONE*(.58-.087*bounce)
		5:
			# The martin leans into the actual crosswind and keeps a peach
			# tucked under its beak even when its head turns.
			var wing=.19+absf(wind)*.67+flinch
			var flap=(.26+.52*sin(t*13.))*wing
			a.head.rotation=Vector3(.06-.304*c+.065*breathe,.274*bounce-.226*wind,.156*step)
			a.back.rotation.z=.115*wind
			a.back.position=U*(.026*flinch)+X*.022*wind
			a.gift.position=a.head.position+a.head.basis*(Species.HAND[_zone]-a.head.position)
			a.left.rotation.z=-flap
			a.right.rotation.z=flap
		6:
			# Tide and siphon share a breath. Curled arms tip up as the sea
			# starts to recede, without changing the real liquid surface.
			var high=clampf(.5+j.r.sea_level(j.clock)*.23,0.,1.)
			var swell=1.+.048*breathe+.095*high
			a.head.scale=Vector3(swell,2.-swell,swell)
			a.head.rotation=Vector3(-.231*c,.11*step,.068*bounce)
			a.back.position=U*(.089*flinch+.018*high)
			a.left.rotation.x=-.37-.353*sin(t*4.15)
			a.right.rotation.x=-.111-.322*c+.11*step
			a.gift.position=a.right.position+a.right.basis*(Species.HAND[_zone]-a.right.position)
		7:
			var warm=smoothstep(0.,24.,j.me.heat)
			a.back.scale.y=.911+.05*breathe+.079*c
			a.head.rotation=Vector3(-.217*c+.11*bounce,.189*bounce-.166*flinch,.069*step)
			a.head.scale.x=1.+.052*warm
			a.left.rotation.x=-.195-.33*c+.094*bounce
			a.right.rotation.x=-.06-.076*step
			a.gift.position=a.left.position+a.left.basis*(Species.HAND[_zone]-a.left.position)
		8:
			var wave=fposmod(t,2.82)
			var hop=sin(PI*clampf((wave-.28)/.535,0.,1.))*(1.-a.site.mind.motion)*(1.-a.site.mind.dipping)
			var dip=sin(PI*clampf(wave/.313,0.,1.))
			if j.me.spring:hop*=1.42
			a.back.scale.y=1.-dip*.128+.044*hop
			a.back.position=U*(.248*hop+.149*flinch)
			a.head.rotation=Vector3(-.219*c+.109*hop,.188*breathe,.056*step)
			a.left.rotation.x=-.52*c-.18*hop
			a.right.rotation.x=-.52*c-.18*hop
			a.shade.scale=Vector3.ONE*(1.-.265*hop)
			a.gift.position+=U*(.052*c)
		9:
			# The plated coat closes on a fright or over rising magma.
			var spark=0.
			if a.site.islet:
				var w=j.r.walls[int(a.site.slot/3)]
				spark=smoothstep(.2,1.9,preload("res://basin.gd").surge(w,j.clock))
			var curl=(1.-c)*(.446+.323*spark)+.48*flinch
			a.head.position=Species.NECK[_zone]-Z*.102*curl-U*.057*curl
			a.head.rotation=Vector3(-.16*c+.54*curl,.151*bounce,.061*breathe)
			a.back.rotation.x=.067*curl-.015*breathe
			a.left.rotation.x=.19*curl-.678*c
			a.right.rotation.x=.19*curl-.678*c
			a.gift.position=a.right.position+a.right.basis*(Species.HAND[_zone]-a.right.position)
		10:
			var flow=absf(wind)
			a.back.rotation.z=.097*wind
			a.back.position.x=.025*wind
			a.head.rotation=Vector3(-.177*c,-.119*bounce-.119*wind,.11*breathe)
			var flick=sin(17.*t)*.056*flow+step*.064
			a.left.rotation.z=.34-.61*flow+.116*wind+flick
			a.right.rotation.z=-.34+.61*flow+.116*wind-flick
		_:
			# The shell tips forward to hide the eyes. A gentle approach
			# reveals both stalks. The right pincer presents the salt.
			var shy=1.-c
			a.back.position=Vector3(.056*bounce*shy,.006+.008*breathe,0.)
			a.back.rotation=Vector3(.066*shy,.018*step,-.037*step)
			a.head.position=Species.NECK[_zone]+Vector3(.005*bounce,-.061*shy-.042*flinch,.035*c-.064*shy-.051*flinch)
			a.head.rotation=Vector3(-.237*c+.203*shy,-.139*bounce,.071*breathe)
			a.left.rotation=Vector3(.19-.52*c,0.,-.073*bounce-.23*c+.21*flinch)
			a.right.rotation=Vector3(-.089+.127*breathe,.128*step,.09+.256*sin(t*4.91)+.14*c)
			a.gift.position=a.left.position+a.left.basis*(Species.HAND[_zone]-a.left.position)

# Keep the same articulated meshes. Strides are distance based, so turns,
# pauses and steep banks cannot leave a pair of wings or feet marching.
func _stride(a,m,t:float):
	var wave=sin(m.walk.stride)
	var roll=cos(m.walk.stride)
	var move=m.motion
	var inspect=m.dipping
	var scare=smoothstep(.0,.34,m.alarm)
	a.turn.position=U*m.lift
	a.turn.rotation.x=.074*inspect+.032*move+.026*scare
	a.turn.rotation.z=.049*move*wave
	a.head.position+=Vector3(0,-m.DIP[_zone],.049)*inspect
	a.head.rotation.x+=.53*inspect-.21*scare
	# Keep the bite outboard of a present when bowing to weave.
	if _zone in [2,3,8,10] and (m.den.loaded or m.intent=="pluck"):
		var bite=smoothstep(.0,.27,m.den.tuck) if not m.den.loaded else 1.
		var ease_off=1.-smoothstep(.24,.67,m.den.tuck) if m.intent=="weave" else 1.
		a.head.rotation.y-=(.58*inspect+.29*bite)*ease_off
	if m.intent=="watch":a.head.rotation.z+=.19*sin(2.51*t)
	if m.intent=="offer":a.gift.position+=U*(.036+.018*sin(t*5.27))
	match _zone:
		0:
			a.left.rotation.x+=.38*wave*move
			a.right.rotation.x-=.38*wave*move
			a.turn.rotation.z+=.055*move*wave
		1,4:
			a.back.position.y*=1.-.83*inspect
			a.turn.rotation.z+=.151*move*wave
			a.turn.rotation.x+=.17*move+.13*inspect
			a.head.rotation.x+=.11*inspect
			if _zone==4:
				a.left.rotation.z-=.61*inspect
				a.right.rotation.z+=.61*inspect
		2,8:
			var fold=(-.23+.19*roll)*move
			a.left.rotation.x+=fold
			a.right.rotation.x+=fold
			a.turn.rotation.x+=.071*roll*move
			a.shade.scale=Vector3.ONE*(1.-.89*maxf(0.,m.lift))
		5,10:
			var flap=(.49+.46*wave)*move+.23*scare
			a.left.rotation.z-=flap
			a.right.rotation.z+=flap
			a.shade.scale=Vector3.ONE*(1.-.7*maxf(0.,m.lift))
		_:
			a.left.rotation.x+=.32*move*wave
			a.right.rotation.x-=.32*move*wave
			a.turn.rotation.z+=.081*move*roll
	# When a paw or beak moves, keep the offered object attached to it.
	var joint=null
	if _zone in [0,7]:joint=a.left
	elif _zone in [6,9]:joint=a.right
	elif _zone==5:joint=a.head
	if joint!=null:
		var base=Species.NECK[_zone] if joint==a.head else joint.position
		# The peach hangs by the tip of the stalk and stays upright in a turn.
		if joint==a.head:
			var tip=Vector3(0,.183,-.071)
			a.gift.position=joint.position+joint.basis*(Species.HAND[_zone]-base+tip)-Basis(U,.26*sin(t*2.))*tip
		else:a.gift.position=joint.position+joint.basis*(Species.HAND[_zone]-base)
	a.gift.position.y=maxf(a.gift.position.y,.169)

func tick(j,cam,dt:float):
	_clock+=dt
	var field=j.wildlings
	if field==null:return
	_letters(j,cam)
	var eye=cam.global_position
	if _fronds:_fronds.set_shader_parameter("eye",eye)
	var hand=eye-cam.global_basis.z*.46+cam.global_basis.x*.156-U*.23
	var q=Quality.level(j.book)
	if _quality!=q:_retune(q)
	_tracks.tick(self,j,cam,dt,q<2)
	# Letter racks are placed after the scene-built signal, before play.
	if not relics.surveyed:relics.setup(self,j)
	relics.tick(eye,q)
	var range_sq=[28.*28.,35.*35.,45.*45.,55.*55.][q]
	for a in patches:
		var s=a.site
		var dist=s.root.distance_squared_to(eye)
		if s.animal:dist=minf(dist,s.at.distance_squared_to(eye))
		if dist>range_sq:
			if a.grove.visible:a.grove.hide()
			continue
		if not a.grove.visible:a.grove.show()
		var close=dist<[8.*8.,12.*12.,15.*15.,19.*19.][q]
		var t=_clock+s.phase
		var ring=s.gather/.49
		if close:
			var bend=.021*sin(t*1.69)+.12*ring*sin(ring*7.6)
			var gust=j.dispatch.bait.front
			if gust.shaken==s.slot:
				bend+=.112*sin(t*19.)*smoothstep(.0,.61,1.46-gust.delay)
			elif s.has("detached_at"):
				var age=j.clock-s.detached_at
				if age>=0. and age<.62:bend+=.148*sin(age*17.)*(1.-age/.62)
			a.stem.rotation.z=bend
		if not field.available(s,false) and a.crop.visible:
			if s.gather<=0.:a.crop.hide()
			else:_fly_to(a.crop,s.root_hit,hand,1.-ring)
		if not s.animal:continue
		var m=s.mind
		a.bank.position=s.at-s.root
		a.bank.quaternion=Quaternion(U,s.tilt.normalized())
		var face=m.face
		var goal=atan2(face.x,face.z) if face.length_squared()>.04 else s.yaw
		if _zone==0:goal+=1.44*m.motion
		a.turn.rotation.y=lerp_angle(a.turn.rotation.y,goal,1.-exp(-(7.+m.motion*5.)*dt))
		# The low tier still draws the sprig at 12 m. Keep the head in
		# sync while a stationary animal lifts it or leans into the nest.
		relics.den(j.r,a,eye,q)
		if q==0 and (m.motion>.02 or m.dipping>.01) and s.at.distance_squared_to(eye)<144.:close=true
		if not close:
			_nook.show_patch(a,_zone,eye,t,q)
			a.turn.position=U*m.lift
			a.gift.visible=field.available(s,true)
			a.fx.hide()
			continue
		var ease=smoothstep(.05,1.,s.calm)
		var flinch=sin(PI*clampf(s.response/.77,0.,1.)) if s.startle else 0.
		a.left.rotation=O
		a.right.rotation=O
		a.head.position=Species.NECK[_zone]
		_pose(j,a,t,ease,flinch)
		_stride(a,m,t)
		_nook.show_patch(a,_zone,eye,t,q)
		if field.available(s,true):
			if s.bond and j.dispatch.cast.state==j.dispatch.cast.LANDED and j.dispatch.cast.point.is_finite():
				var seed=a.gift.global_position
				var shift=(j.dispatch.cast.point+U*.18-seed)*(.27+.13*sin(6.*t))
				# Leave one visible gesture toward a valid seal even while the
				# resident is holding a fallen letter or weaving beside the basket.
				a.gift.global_position=seed+shift.limit_length(.255 if m.intent=="seal" else .103)
			a.gift.rotation.y=.26*sin(t*2.)
		elif a.gift.visible:
			var source=a.back.to_global(Species.HAND[_zone])
			_fly_to(a.gift,source,s.seal+U*.146 if s.seal.is_finite() else hand,1.-s.response/.77)
		# One short drift of coloured grains follows a reachable gift to
		# the parcel it would seal. Reuse the animal's existing flecks.
		if s.response<=.083 and s.bond and a.gift.visible and j.dispatch.cast.state==j.dispatch.cast.LANDED and field.reachable(j,s,true):
			var phase=fposmod(t,1.32)/.86
			a.fx.visible=phase<1.
			if a.fx.visible:
				var target=j.dispatch.cast.point+U*.18
				a.fx.global_position=a.gift.global_position.lerp(target,phase)+U*(.115*sin(PI*phase))
				a.fx.scale=Vector3.ONE*maxf(.008,.265*sin(PI*phase))
				a.fx.rotation.y=phase*3.4
			continue
		a.fx.visible=s.response>.083
		if a.fx.visible:
			var f=1.-s.response/.77
			a.fx.position=s.pet_hit-s.root+U*(.145-.61*f*f)
			a.fx.scale=Vector3.ONE*(.17+(.99 if s.startle else .55)*sin(PI*f))
			a.fx.rotation.y=f*4.1

func pick(j,cam,pos:Vector2)->String:
	var field=j.wildlings
	if field==null or not visible or not cam.is_inside_tree():return ""
	var eye=cam.project_ray_origin(pos)
	var dir=cam.project_ray_normal(pos)
	var best=1.
	var action=""
	var minimum=maxf(26.,cam.get_viewport().get_visible_rect().size.y*.045)
	for a in patches:
		var s=a.site
		if not a.grove.is_visible_in_tree():continue
		if j.me.p.distance_squared_to(s.root)>4.4*4.4 and (not s.animal or j.me.p.distance_squared_to(s.at)>3.4*3.4):continue
		for pet in ([false,true] if s.animal else [false]):
			if not field.reachable(j,s,pet):continue
			var target=s.pet_hit if pet else a.crop.global_position
			var radius=.394 if pet else .291
			var points=[target,a.gift.global_position] if pet else [target]
			for q in points:
				if cam.is_position_behind(q) or not field.clear_path(j.r,eye,q):continue
				var off=q-eye
				var delta=(off-dir*off.dot(dir)).length()
				var metric=minf(delta/radius,cam.unproject_position(q).distance_to(pos)/minimum)
				if metric<best:
					best=metric
					action="gather|"+str(field.token(j,s,pet))
				radius=.19
	var traces=field.traces
	for slot in traces.open:
		if not traces.reaches(j,field,slot,j.me.p):continue
		var q=traces.target(slot)
		if cam.is_position_behind(q) or not traces.clear(j,field,eye,q):continue
		var d=cam.unproject_position(q).distance_to(pos)
		var span=maxf(minimum,distance_on_screen(cam,q))
		if d/span<best:
			best=d/span
			action="gather|"+str(48+slot)
	return action

static func distance_on_screen(cam,q):
	return cam.unproject_position(q).distance_to(cam.unproject_position(q+cam.global_basis.x*.25))

var _tracks=preload("res://relay_tracks.gd").new()
var _mail={}
var _paper
func _letters(j,cam):
	var marks=j.wildlings.traces.open
	if marks.is_empty() and _mail.is_empty():return
	for slot in _mail.keys():
		if not marks.has(slot):
			_mail[slot].queue_free()
			_mail.erase(slot)
	for slot in marks:
		if not j.wildlings._by_slot.has(slot):continue
		var pos=marks[slot][0]
		var close=cam.global_position.distance_squared_to(pos)<(25.*25. if _quality==0 else 39.*39.)
		if _mail.has(slot):
			_mail[slot].visible=close
			continue
		if not close:continue
		if _paper==null:_paper=preload("res://windletter_art.gd").new()
		var mesh=MeshInstance3D.new()
		mesh.mesh=_paper.packet(j.r.zone,2)
		mesh.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mesh)
		var facing=(j.wildlings._by_slot[slot].pet-pos)*Vector3(1,0,1)
		var tilt=Basis(Quaternion(U,j.r.footing(pos).normalized()))
		var turn=Basis(U,atan2(facing.x,facing.z))
		# The animal leaves it on the ground. A slight tilt and a contact
		# shadow keep the lower fold in the dirt even on a sloping islet.
		mesh.transform=Transform3D((tilt*turn*Basis(Vector3.RIGHT,-1.29)).scaled(Vector3.ONE*1.24),pos+tilt.y*.092)
		var patch=_shadow(mesh,O)
		patch.transform=mesh.transform.affine_inverse()*Transform3D((tilt*turn).scaled_local(Vector3(.78,1.,.65)),pos+tilt.y*.017)
		_mail[slot]=mesh
