extends Node3D
## Camera-local arms share the courier's continuous forearm and four-digit mesh.
## A mirrored parent keeps both palms symmetric. The two bones are solved at
## real scale, then rendered at a short depth to stay in front of close rock.
const Form=preload("res://courier_skin.gd")
const EYES=(565.-Form.EYE.y)*Form.S
const START=Vector3(.236,-.316,.064)
const DEPTH=.47
var arms=[]
var planted_arms:Array[MeshInstance3D]=[]
var lower_limbs:Array[MeshInstance3D]=[]
var lap:MeshInstance3D
var rest_upper=Form.to_scene(Form.elbow(1)-Form.shoulder(1))
var rest_lower=Form.to_scene(Form.palm(1)-Form.elbow(1))
var positions=[Vector3.ZERO,Vector3.ZERO]
var directions=[Vector3.FORWARD,Vector3.FORWARD]
var ready_pose=false
var coating=-1.
var _dye:int=-2
var _catch_prop
var _catch_id=0
var _catch_size=.0
var _catch_offset=Vector3.ZERO

# Draw only a receipt-confirmed item. This is a visual continuation of
# the throw; inventory and pick targets never live under the camera.
func _catch_in_hands(hands):
	if hands==null or hands.squeeze<=0. or hands.caught_item<=0:
		if _catch_prop!=null:_catch_prop.visible=false
		return
	if _catch_prop==null:
		_catch_prop=preload("res://parcels.gd").new()
		_catch_prop.name="CaughtSupply"
		add_child(_catch_prop)
	if _catch_id!=hands.caught_item:
		_catch_id=hands.caught_item
		_catch_prop.build(_catch_id)
		if _catch_prop.distant:_catch_prop.distant.hide()
		_catch_prop.model.visibility_range_end=0.
		var box=_catch_prop.model.mesh.get_aabb()
		_catch_offset=_catch_prop.model.basis*box.get_center()
		_catch_size=.164/maxf(.01,box.size[box.size.max_axis_index()])
	var f=clampf(1.-hands.squeeze/.32,0.,1.)
	var stop=smoothstep(0.,.43,f)
	var down=smoothstep(.53,1.,f)
	var grip=Vector3(.014*(1.-stop),-.068-.039*stop-.29*down,-.59+.211*stop+.05*down)
	var spin=Basis(Vector3.RIGHT,-.24+.38*stop-.22*down)*Basis(Vector3.UP,.49-.35*stop)
	var basis_=spin.scaled(Vector3.ONE*_catch_size*DEPTH)
	_catch_prop.transform=Transform3D(basis_,grip*DEPTH-basis_*_catch_offset)
	_catch_prop.visible=true

func _ready():
	for s in [-1,1]:
		var joint=Node3D.new()
		add_child(joint)
		joint.scale=Vector3(s*DEPTH,DEPTH,DEPTH)
		var arm=Form.new().create("arm",1,rest_upper)
		arm.mesh=Form.new().geometry("arm",1,1)
		arm.position=START
		joint.add_child(arm)
		arms.append(arm)
		planted_arms.append(_limb())
		lower_limbs.append(_limb())
	lap=_limb()
	lap.mesh=Form.new().geometry("lap",0,1)

func _limb()->MeshInstance3D:
	var result=MeshInstance3D.new()
	result.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	result.extra_cull_margin=.65
	result.visible=false
	add_child(result)
	return result

# Copy the final transforms, including the same GPU joint rotations. An
# animated leg must remain still on its foothold even if the camera turns.
func _sync(copy:MeshInstance3D,source:MeshInstance3D):
	if copy.mesh!=source.mesh:copy.mesh=source.mesh
	if copy.material_override!=source.material_override:copy.material_override=source.material_override
	copy.global_transform=source.global_transform

# While ducking below a ceiling we can be looking up from behind our
# own upper arm. Draw the shoulder lower and wider, tapering to zero at
# the wrist. No effect on regular third-person or hand contact transforms.
func _tuck(arm:MeshInstance3D,side:int):
	var at=to_local(arm.global_position)
	var crowd=1.-smoothstep(.16,.39,Vector2(at.x,at.y).length())
	var tuck=Vector3.ZERO
	if crowd>0.:
		var shift=Vector3(side*clampf(.29-side*at.x,0.,.21),0.,clampf(.106-at.z,0.,.31))
		tuck=arm.global_basis.inverse()*(global_basis*shift)*crowd
	arm.set_instance_shader_parameter(&"tucked_shoulder",tuck)

func _palm(axis:Vector3,outer:Vector3)->Basis:
	var y=-axis.normalized()
	var z=(outer-y*y.dot(outer)).normalized()
	return Basis(y.cross(z),y,z)

func _place(index:int,point:Vector3,axis:Vector3,spread:float):
	var upper=rest_upper.length()
	var lower=rest_lower.length()
	var along=point-START
	var d=clampf(along.length(),.10,upper+lower-.003)
	var f=along.normalized()
	var x=(d*d+upper*upper-lower*lower)/maxf(.0001,2.*d)
	var pole=Vector3(.56,-1.,.12)
	var elbow=f*x+(pole-f*f.dot(pole)).normalized()*sqrt(maxf(0.,upper*upper-x*x))
	var arm=arms[index]
	var shoulder=Basis(Quaternion(rest_upper.normalized(),elbow.normalized()))
	var forearm=_palm(f*d-elbow,Vector3.RIGHT)*_palm(rest_lower,Vector3.BACK).transposed()
	var local=shoulder.transposed()*forearm
	var q=local.get_rotation_quaternion().normalized()
	if q.w<0.:q=-q
	arm.basis=shoulder
	var m=arm.material_override
	m.set_shader_parameter("joint",local)
	m.set_shader_parameter("elbow_turn",Vector4(q.x,q.y,q.z,q.w))
	m.set_shader_parameter("ankle",forearm.transposed()*_palm(axis,Vector3.RIGHT))
	m.set_shader_parameter("greeting",spread)

func tick(v,dt:float):
	var j=v.sim
	var a=v.avatars[j.id]
	var me=j.me
	if _dye!=a.pigment:
		_dye=a.pigment
		var colour=Form.dye_vector(_dye)
		for i in 2:
			arms[i].material_override.set_shader_parameter("pigment",colour)
			shoe_sources[i]=null
	var dust=me.hand_chalk()
	if dust!=coating:
		coating=dust
		for i in 2:
			arms[i].set_instance_shader_parameter("palm_dust",dust)
			planted_arms[i].set_instance_shader_parameter("palm_dust",dust)
	var phase=a.phase
	var blend=1. if not ready_pose else 1.-exp(-19.*dt)
	var speed=clampf(Vector2(me.v.x,me.v.z).length()/4.65,0.,1.)
	var holding=is_instance_valid(v.tide_art) and v.tide_art.hand_visible()
	visible=true
	var pitch=v.cam.rotation.x
	var aligned=(-v.cam.global_basis.z*Vector3(1,0,1)).normalized().dot(-a.global_basis.z)
	var attached=me.state in ["climb","rope"]
	var airborne=a.air_pose.active or me.state in ["fall","jump","glide","pulled","slide"]
	# Only display the waist seam when actually looking at our feet. The
	# pose may face the opposite bank while the player scouts sideways.
	# Do not expose the hips as two detached meshes when glancing down
	# sideways. Wait for a steady, downward look to show the whole waist.
	var catch_ok=not airborne and not attached and not holding and j.dispatch!=null and j.crew!=null and not j.dispatch.bait.aiming and not j.dispatch.cast.aiming
	_catch_in_hands(j.crew.hands if catch_ok else null)
	var full_limbs=not airborne and aligned>.34 and pitch<(-.86 if attached else -.96)
	lap.visible=full_limbs
	if full_limbs:
		lap.global_transform=a.body.global_transform
		lap.material_override=a.body.material_override
	for i in 2:
		lower_limbs[i].visible=full_limbs
		if full_limbs:_sync(lower_limbs[i],a.legs[i])
		var s=i*2-1
		var pump=sin(phase)*s
		var pos=Vector3(.282,-.406+.004*sin(v.age*2.1+s*.32),-.294)
		var dir=Vector3(-.19,.16,-1.)
		var spread=.53
		arms[i].visible=not holding or s!=( -1 if v.book.prefs.left else 1 )
		# A climbing palm belongs to the wall. Use the same solved limb and
		# shader as the network avatar, independent of where the player looks.
		var planted=attached and (a.wall_pose.active or a.world_hand_points[i].is_finite())
		var copy=planted_arms[i]
		copy.visible=planted and arms[i].visible
		if planted:
			arms[i].visible=false
			_sync(copy,a.arms[i])
			_tuck(copy,s)
			continue
		match me.state:
			"run","carry":
				pos+=Vector3(-.032,.038+.050*pump,-.041-.046*pump)*speed
				dir.y=.27+.10*pump
			"climb","pulled":
				pos=Vector3(.214+.025*cos(phase)*s,-.083+.092*pump,-.315+.03*s*cos(phase))
				dir=Vector3(-.14,.94,-.47+.22*pump)
				spread=.97
			"glide":
				var flutter=sin(v.age*4.5+s*.67)
				pos=Vector3(.39,-.262+.014*flutter,-.382)
				dir=Vector3(.36,-.12+.12*flutter,-1.)
				spread=.98
			"jump","fall","slide":
				var reach=smoothstep(2.0,13.,-me.v.y)
				pos=Vector3(.32+.04*reach,-.294+.058*reach+.021*s*sin(v.age*5.3),-.366)
				dir=Vector3(.07,.31+.17*reach,-1.)
				spread=.9
			"reach":
				pos=Vector3(.14,-.119,-.384)
				dir=Vector3(-.12,.26,-1.)
				spread=1.
		if i==1 and a.raise_arm>0.:
			var wave=cos((a.wave_clock-.608)*TAU*24./14.)
			var t=smoothstep(.03,.98,a.raise_arm)
			pos=pos.lerp(Vector3(.208+.026*wave,-.082,-.329),t)
			dir=dir.lerp(Vector3(.32*wave,1.,-.28),t)
			spread=lerpf(spread,1.,t)
		if pitch<-.62 and not airborne and not attached and a.raise_arm<=0.:
			pos+=Vector3(.101,-.045,.014)*smoothstep(.62,1.24,-pitch)
		if j.dispatch!=null and not airborne and not attached and not holding:
			var c=j.dispatch.cast
			var b=j.dispatch.bait
			if b.line!=null and s==(-1 if v.book.prefs.left else 1):
				var reel=b.line.reel
				var stroke=sin(b.line.drag*14.) if reel else 0.
				pos=Vector3(.268,-.25+.012*stroke,-.474+.027*stroke)
				dir=Vector3(-.57,.36,-.71)
				spread=.06 if reel else .29
			elif b.aiming or b.follow_through>0.:
				var amt=1. if b.aiming else smoothstep(0.,.23,b.follow_through)
				var push=sin(PI*clampf((.38-b.follow_through)*3.64,0.,1.)) if b.follow_through>0. else 0.
				pos=pos.lerp(Vector3(.095+.056*push,-.256+.142*push,-.401-.14*push),amt)
				dir=dir.lerp(Vector3(-.47+.39*push,.36-.33*push,-.77),amt)
				spread=lerpf(spread,.33+.62*push,amt)
			elif j.crew!=null and (j.crew.hands.ready or j.crew.hands.squeeze>0.):
				var f=1.-j.crew.hands.squeeze/.32
				var t=smoothstep(0.,.37,f)*(1.-smoothstep(.78,1.,f))
				var tuck=smoothstep(.53,1.,f)*t
				pos=Vector3(.202-.079*t,-.192+.006*t-.125*tuck,-.439+.103*t)
				dir=Vector3(-.51-.13*t,.65,-.67)
				spread=.97-.74*t
			elif c.aiming or c.release_left>0. or c.catch_left>0.:
				var amount=1. if c.aiming else smoothstep(0.,.22,maxf(c.release_left,c.catch_left))
				var push=sin(PI*clampf((.43-c.release_left)*3.6,0.,1.)) if c.release_left>0. else 0.
				var width=.185 if j.dispatch.active_kind()==1 else .136
				pos=pos.lerp(Vector3(width+.039*push,-.25+.004*sin(v.age*2.1)+.11*push,-.39-.154*push),amount)
				dir=dir.lerp(Vector3(-.45+.32*push,.47-.19*push,-.82),amount)
				spread=lerpf(spread,.66+.34*push,amount)
		positions[i]=positions[i].lerp(pos,blend)
		directions[i]=directions[i].lerp(dir,blend)
		_place(i,positions[i],directions[i],spread)
	if full_limbs and not v.aboard and me.state in ["idle","run","carry"] and me.ground>=0:
		_brace(j,a,dt)
	else:
		step_pose=0.
		step_tick=-1.
		step_origin=Vector3.INF
	ready_pose=true

# The actor keeps its ordinary stance and collision at all times. Only the
# first-person copy can turn its hips in a cleft or brace on a tilted cap.
var shoe_material=[null,null]
var shoe_sources=[null,null]
var step_pose=0.
var step_tick=-1.
var step_speed=0.
var stopping=false
var step_origin=Vector3.INF
var step_source=0
var step_face=Vector3.ZERO
var step_hold=[]
var step_applied=false
const FLAT=Vector3(1,0,1)

# Find the side limits for a web along the forward direction. Intersect
# horizontal planes at the heel and toes rather than assuming a flat wall.
func _limits(field,rock,point:Vector3,axes:Basis)->Vector2:
	var lo=-.32
	var hi=.32
	for t in field.nearby(point):
		if t==rock:continue
		for offset in [-.082,.093]:
			var at=point-axes.z*offset
			var q=Vector2(at.x,at.z)-t._origin
			if q.length_squared()>(t.bound+.4)**2:continue
			var best=-INF
			var axis=0.
			var face=-1
			for i in t._plane.size():
				var p:Vector2=t._plane[i]
				var g=q.dot(p)-1.
				var len=p.length()
				if g>len*.4:
					face=-1
					break
				if g>best*len:
					best=g/len
					axis=p.dot(Vector2(axes.x.x,axes.x.z))/len
					face=i
			if face<0 or absf(axis)<.53:continue
			var a=t.edge[face]
			var b=t.edge[(face+1)%t.edge.size()]
			if at.y>maxf(t.top[a].y,t.top[b].y)-.05:continue
			if at.y<minf(t.bottom[a].y,t.bottom[b].y)-.13:continue
			if axis>0.:lo=maxf(lo,(.073-best)/axis)
			else:hi=minf(hi,(.073-best)/axis)
	return Vector2(lo,hi)

func _stance(j,a):
	step_applied=false
	var m=j.me
	var field=j.r.tors
	if field==null or not j.r.has_meta("rock_fell"):return
	var p:Vector3=m.p
	var rock=field.underfoot(p)
	if rock==null or rock.idx<j.r.get_meta("rock_fell").first or absf(field.upper(p)-p.y)>.045:return
	var axes:Basis=a.global_basis.orthonormalized()
	var limits=_limits(field,rock,p,axes)
	var folded=limits.x>-.253 or limits.y<.253
	if not folded and field.normal(p).y>.991:return
	var rear=-1 if limits.x> -limits.y else 1
	var swivel=Basis(Vector3.UP,-rear*.81 if folded else 0.)
	var stance=Transform3D(swivel,p-swivel*p)
	var shoes=[]
	var ankles=[]
	for i in 2:
		var s=2*i-1
		var q=p
		if folded:
			q-=axes.z*(-.137 if s==rear else .162)
			var lr=_limits(field,rock,q,axes)
			var x=clampf(s*.138,lr.x,lr.y) if lr.x<=lr.y else (lr.x+lr.y)*.5
			q+=axes.x*clampf(x,-.235,.235)
		else:q+=axes.x*(s*.148)-axes.z*.055
		var band=rock.span(q)
		if not folded and (absf(band.y-p.y)>.13 or rock.normal.y<.76):
			# A shelf can turn into a sheer edge under a wide idle stance.
			q=p+axes.x*(s*.091)+axes.z*.038
			band=rock.span(q)
		if absf(band.y-p.y)>.181 or rock.normal.y<.76:return
		q.y=band.y
		var n:Vector3=rock.normal
		var flat=Basis(Quaternion(Vector3.UP,n))*axes
		var sole=flat*Basis(Vector3.UP,0. if folded else -.24*s)
		shoes.append(sole*Basis(Vector3.UP,s*.695))
		ankles.append(q+sole.z*.078+n*.122)
	var gather=(((ankles[0]+ankles[1])*.5-p)*FLAT).limit_length(.16)
	var drop=0.
	for i in 2:
		var delta:Vector3=stance*a.legs[i].global_position+gather-ankles[i]
		drop=maxf(drop,delta.y-sqrt(maxf(.021,.383**2-(delta*FLAT).length_squared())))
	stance.origin+=gather-Vector3.UP*minf(.135,drop)
	var local=a.global_transform.affine_inverse()
	step_hold=[local*stance*a.global_transform]
	for i in 2:
		var leg=lower_limbs[i]
		var copy=stance*leg.global_transform
		var inv=copy.basis.inverse()
		var s=i*2-1
		var upper=Form.to_scene(Form.knee(s)-Form.hip(s))
		var lower=Form.to_scene(Form.ankle(s)-Form.knee(s))
		var goal:Vector3=inv*(ankles[i]-copy.origin)
		var reach=clampf(goal.length(),.12,upper.length()+lower.length()-.0005)
		var dir=goal.normalized()
		var u=(upper.length_squared()-lower.length_squared()+reach*reach)/(2.*reach)
		var h=sqrt(maxf(0.,upper.length_squared()-u*u))
		var knee=dir*u+(inv*axes*Vector3(.35*s,0.,-1.)).slide(dir).normalized()*h
		var qa=Quaternion(upper.normalized(),knee.normalized())
		var qb=Quaternion(lower.normalized(),qa.inverse()*(dir*reach-knee).normalized())
		var qc=(qa*qb).inverse()*(inv*shoes[i]).get_rotation_quaternion()
		copy.basis=copy.basis*Basis(qa)
		step_hold.append([local*copy,qb,qc])
	step_applied=true

# Refit only on settling or turning, then blend back into a walk when
# leaving. A new grip or jump always uses the ordinary pose immediately.
func _brace(j,a,dt:float):
	var m=j.me
	var id=j.r.get_instance_id()
	if step_source!=id:
		step_pose=0.
		step_tick=-1.
		step_source=id
		step_origin=Vector3.INF
	# Start settling over the last 150 ms of a braking step.
	# Use the simulation clock so a second draw cannot cancel the brake.
	var speed=m.v.length()
	if j.clock!=step_tick:
		var elapsed=j.clock-step_tick
		stopping=step_tick>=0. and elapsed>0. and speed*elapsed<(step_speed-speed)*.15
		step_tick=j.clock
		step_speed=speed
	var steady=(stopping or (m.state=="idle" and speed<.05)) and m.ground>=0 and a.global_position.distance_squared_to(m.p)<(.01 if stopping else .0036)
	if steady:
		if step_origin.distance_squared_to(m.p)>.000025 or step_face.dot(a.global_basis.z)<.9995:
			step_origin=m.p
			step_face=a.global_basis.z
			_stance(j,a)
	else:step_origin=Vector3.INF
	step_pose=move_toward(step_pose,1. if steady and step_applied else 0.,dt*8.)
	if step_pose<=0.:return
	var mix_=smoothstep(0.,1.,step_pose)
	var stance=a.global_transform*step_hold[0]*a.global_transform.affine_inverse()
	lap.global_transform=lap.global_transform.interpolate_with(stance*lap.global_transform,mix_)
	for i in 2:
		var leg=lower_limbs[i]
		if shoe_sources[i]!=leg.material_override:
			shoe_sources[i]=leg.material_override
			shoe_material[i]=leg.material_override.duplicate()
		var pose=step_hold[i+1]
		leg.global_transform=leg.global_transform.interpolate_with(a.global_transform*pose[0],mix_)
		leg.material_override=shoe_material[i]
		leg.material_override.set_shader_parameter("joint",Basis(a.calves[i].slerp(pose[1],mix_).normalized()))
		leg.material_override.set_shader_parameter("ankle",Basis(a.ankles[i].slerp(pose[2],mix_).normalized()))
