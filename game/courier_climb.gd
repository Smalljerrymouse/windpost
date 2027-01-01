extends RefCounted
## The actor origin tracks the pilot's feet plus the camera clearance.
## Solve in terrain coordinates and transform back only after posing the chest.
const Form=preload("res://courier_skin.gd")
const DEPTH=.038
var clearance=preload("res://courier_wall.gd").new()
var terrain
var stone
# Animation needs a complete contact surface, including sides and lips.
# A natural bridge can be concave in plan, so nearest-edge projection
# uses its actual outline rather than a ray from the centre of a tor.
class ArchSurface:
	var arch
	var idx=-1
	var top:PackedVector3Array
	var bottom:PackedVector3Array
	var tri:PackedInt32Array
	var edge:PackedInt32Array
	var sill=0.
	var outward=Vector3.ZERO
	var normal:Vector3:
		get:return arch.normal

	func bind(value):
		if arch==value:return
		arch=value
		top=arch.top
		bottom=arch.bottom
		# Tor and bridge caps use opposite winding. Keep the courier's
		# triangle normals directed away from the solid.
		tri=arch.tri.duplicate()
		tri.reverse()
		edge=arch.edge.duplicate()
		edge.reverse()

	func span(q:Vector3)->Vector2:
		return arch.span(q.x,q.z)

	func rim(q:Vector3)->Vector3:
		var target=Vector2(q.x,q.z)
		var best=INF
		var point=Vector3.ZERO
		for k in edge.size():
			var a=edge[k-1]
			var b=edge[k]
			var p=top[a]
			var v=top[b]-p
			var start=Vector2(p.x,p.z)
			var d=Vector2(v.x,v.z)
			var t=clampf((target-start).dot(d)/maxf(.000001,d.length_squared()),0.,1.)
			var distance=target.distance_squared_to(start+t*d)
			if distance>=best:continue
			best=distance
			point=p+t*v
			outward=Vector3(-d.y,0.,d.x).normalized()
			sill=lerpf(bottom[a].y,bottom[b].y,t)
		return point
var arch_surface=ArchSurface.new()
var side_wall=false
var crest=false
var axes=Basis.IDENTITY
var foot=Vector3.ZERO
var contact_normal=Vector3.UP
var planted=[Vector3.INF,Vector3.INF]
var footholds=[Vector3.INF,Vector3.INF]
var pending=false
var active=false
var toe_level=INF
var knee_width=0.
var support=-1
var support_point=Vector3.INF

func _rock_for_peer(at:Vector3):
	# Other phones send the same foot position, but not the local tor index.
	# A hanging foot is .048 m beyond a real polygon edge (tor_motion.gd).
	var result=null
	var error=.045
	for block in terrain.tors.nearby(at):
		if at.distance_squared_to(Vector3(block.center.x,at.y,block.center.z))>pow(block.bound+.12,2.):continue
		var lip:Vector3=block.rim(at)
		if at.y>lip.y or at.y+1.50<block.sill:continue
		var delta=at-Vector3(lip.x,at.y,lip.z)
		var d=absf(delta.dot(block.outward)-.048)
		if d<error and delta.length_squared()<.024:
			error=d
			result=block
	return result

# Legs lead a turn at the rim, shoulders begin to turn one palm earlier.
# Blend only the torso frame. Palm and toe targets still land on the real
# facets. Using the local edge works for peers without sending extra state.
func _corner_frame(lip:Vector3,normal:Vector3)->Vector3:
	var count=stone.edge.size()
	var best=.31*.31
	var corner=-1
	for i in count:
		var offset:Vector3=stone.top[stone.edge[i]]-lip
		var d=offset.x*offset.x+offset.z*offset.z
		if d<best:
			best=d
			corner=i
	if corner<0:return normal
	var at:Vector3=stone.top[stone.edge[corner]]
	var left:Vector3=at-stone.top[stone.edge[corner-1]]
	var right:Vector3=stone.top[stone.edge[(corner+1)%count]]-at
	var meet=left.cross(Vector3.UP).normalized()+right.cross(Vector3.UP).normalized()
	if meet.length_squared()<.01:return normal
	return meet.normalized().slerp(normal,smoothstep(.0,.31,sqrt(best)))

func prepare(actor,r,at:Vector3,block_id:int,contacts=null):
	if terrain!=r:
		last_side=null
		old_face=null
		previous_pivot=Vector3.INF
	support=-1
	toe_level=INF
	support_point=Vector3.INF
	if contacts!=null and contacts[0].is_finite()!=contacts[1].is_finite():
		support=0 if contacts[0].is_finite() else 1
		support_point=contacts[support]
	terrain=r
	foot=at
	stone=null
	if r.tors!=null:
		if block_id>=0:stone=r.tors.list[block_id]
		elif block_id==-2:stone=_rock_for_peer(at)
	side_wall=stone!=null
	crest=false
	var normal:Vector3=r.footing(at)
	if side_wall:
		var lip:Vector3=stone.rim(at)
		normal=_corner_frame(lip,stone.outward)
		foot=Vector3(lip.x,at.y,lip.z)
		var remaining=lip.y-at.y
		if remaining<1.18:
			# Mantle around the lip. During the change from hanging to
			# standing the point of support moves from the hands to the hips.
			crest=true
			var phase=smoothstep(.0,1.,(1.18-remaining)/1.14)
			# The cap can rise steeply for another metre past its rim.
			# Finish on that chord instead of rolling flat into the rock.
			var chord=_over_block(lip,-normal)
			var extent=atan2(maxf(.03,chord.dot(-normal)),maxf(0.,chord.y))
			var angle=extent*phase
			var right=Vector3.UP.cross(normal)
			var along=Vector3.UP*cos(angle)-normal*sin(angle)
			axes=Basis(right,along,right.cross(along))
			foot=lip-along*lerpf(remaining,1.048,sin(PI*phase)*(extent/(.5*PI)))
			# Pull the hips towards the edge as the elbows pass over it.
			# Otherwise both legs run out of reach halfway through a mantle.
			foot-=normal*.159*smoothstep(.27,.79,angle)*(1.-smoothstep(1.03,1.36,angle))*(1.-smoothstep(.88,1.,phase))
			# A valley behind a sharp lip is not a place to plant a
			# shoulder. Stay over the rim if either side drops away.
			if angle>.6:
				var bank=lip-normal*.62
				var support_y=minf(stone.span(bank+right*.27).y,stone.span(bank-right*.27).y)
				var hollow=smoothstep(.2,.75,lip.y-support_y)
				foot-=along*(.58*hollow*smoothstep(.6,1.40,angle))
			pending=true
			return
		axes=Basis(Vector3.UP.cross(normal),Vector3.UP,normal)
		pending=true
		return
	elif r.has_meta("drift") and not r.vaults.is_empty():
		var upper=r.upper_floor(at)
		if upper>r.height_at(at.x,at.z):
			if r.tors!=null and r.tors.upper(at)>=upper:
				stone=r.tors.underfoot(at)
			else:
				var passage=r.passage_at(at)
				if passage!=null and r.vaults.has(passage.area):
					arch_surface.bind(r.vaults[passage.area])
					stone=arch_surface
	elif r.tors!=null and r.tors.upper(at)>r.height_at(at.x,at.z):
		stone=r.tors.underfoot(at)
	var across=Vector3.UP.cross(normal).normalized()
	if not side_wall and normal.y>.724:
		# A pilot can spend one last climbing frame on the far side of a
		# crest. A downhill triangle must not spin them through 180 degrees.
		across=actor.basis.x
		normal=actor.basis.z
	axes=Basis(across,normal.cross(across),normal)
	# Foot and shoulder may be on different triangles. Follow their chord
	# rather than extending the first face through the next ridge.
	var chest_point=_surface(foot+axes.y*1.18)
	var tangent=chest_point-foot
	if stone!=null and not side_wall:
		var forward=Vector3.UP.cross(across)
		tangent=_over_block(foot,forward)
		if tangent.length_squared()<.96 or tangent.y<-.015:
			# Running out of cap. Fold over its highest lip locally,
			# never the bare ground under the freestanding boulder.
			var ridge=foot
			for d in [.075,.16,.28,.41,.55,.71,.88]:
				var q=foot+forward*d
				q.y=stone.span(q).y
				if q.y<ridge.y-.016 or q.y>foot.y+.97:break
				ridge=q
			tangent=(forward*.82+Vector3.UP*.57).normalized()
			foot=ridge-tangent*.925
		contact_normal=across.cross(tangent).normalized()
	elif stone==null and (tangent.length_squared()<1.10 or tangent.dot(axes.y)<.66):
		# At a convex lip, orthogonal projection may land right back at the
		# toe. Find the uphill point on the shoulder's reach sphere instead.
		var forward=Vector3.UP.cross(across)
		var lo=0.
		var hi=1.15
		for i in 7:
			var t=(lo+hi)*.5
			var xz=foot+forward*t
			var hit:Vector3=terrain.point(xz.x,xz.z)
			if hit.distance_squared_to(foot)>1.15*1.15:hi=t
			else:
				lo=t
				chest_point=hit
		contact_normal=terrain.normal_at(chest_point.x,chest_point.z)
		tangent=chest_point-foot
		# Crest the ridge from below. Following the descending face would
		# turn both feet through the lip and leave the courier nose-down.
		var over=1.-smoothstep(.045,.58,tangent.normalized().y)
		if over>0.:
			var rim=_lip(forward)
			var brace=(forward*.82+Vector3.UP*.57).normalized()
			tangent=tangent.normalized().lerp(brace,over).normalized()
			foot=foot.lerp(rim-brace*1.055,over)
			contact_normal=terrain.normal_at(rim.x,rim.z)
	if tangent.length_squared()>.32 and (tangent.dot(axes.y)>.25 or tangent.dot(Vector3.UP.cross(across))>.15):
		var upper_across=tangent.cross(contact_normal).normalized()
		if upper_across.dot(across)>.35:across=upper_across
		else:tangent=tangent.slide(across)
		axes=Basis(across,tangent.normalized(),across.cross(tangent).normalized())
	pending=true

func _over_block(origin:Vector3,forward:Vector3)->Vector3:
	var v=Vector3.ZERO
	var lo=0.
	var hi=1.15
	for i in 8:
		var d=(lo+hi)*.5
		var q=origin+forward*d
		q.y=stone.span(q).y
		if q.distance_squared_to(origin)>1.15*1.15:hi=d
		else:
			v=q-origin
			lo=d
	return v

# A horizontal sample beyond the skyline can land metres down the back
# of the hill. Use the highest continuous part of the lip on our side.
func _lip(forward:Vector3)->Vector3:
	var rim=foot
	for d in [.045,.11,.20,.28,.35]:
		var sample=foot+forward*d
		sample=terrain.point(sample.x,sample.z)
		if sample.y<rim.y-.014 or sample.y>foot.y+.92:break
		rim=sample
	return rim

func _surface(p:Vector3)->Vector3:
	if stone!=null:
		if not side_wall or crest:
			var span:Vector2=stone.span(p)
			if span.y> -9000.:
				contact_normal=stone.normal
				return Vector3(p.x,span.y,p.z)
		var edge:Vector3=stone.rim(p)
		if crest and p.y>edge.y-.018:
			var anchor:Vector3=edge-stone.outward*.055
			var cap:Vector2=stone.span(anchor)
			if cap.y> -9000.:
				contact_normal=stone.normal
				return Vector3(anchor.x,cap.y,anchor.z)
		contact_normal=stone.outward
		return Vector3(edge.x,clampf(p.y,stone.sill,maxf(stone.sill,edge.y-.106)),edge.z)
	# height_at and normal_at use the very same diagonal as the rendered
	# triangles. Recheck the selected face if projection crosses an edge.
	for i in 4:
		contact_normal=terrain.normal_at(p.x,p.z)
		var distance=(p.y-terrain.height_at(p.x,p.z))*contact_normal.y
		if absf(distance)<.0001:return p
		p-=contact_normal*distance
	# At a valley, alternating projections can bounce between two faces.
	contact_normal=terrain.normal_at(p.x,p.z)
	p.y=terrain.height_at(p.x,p.z)
	return p

# On a narrow crown one shoulder can be over the far side while the
# other is still on the lip. Keep the body's weight over a reachable
# hold instead of extending an arm beyond its bones.
func _balance(frame:Transform3D,actor)->Vector3:
	var shift=Vector3.ZERO
	for i in 2:
		if support>=0 and support!=i:continue
		var shoulder:Vector3=frame*actor.chest.transform*actor.arms[i].position+shift
		var hit=_surface(shoulder-axes.z*.365)
		if shoulder.distance_squared_to(hit+contact_normal*DEPTH)<.526*.526:continue
		clearance.nearest_cap(stone,shoulder)
		var delta:Vector3=clearance.hit+clearance.normal*DEPTH-shoulder
		if delta.length_squared()<.526*.526:continue
		shift+=delta-delta.limit_length(.516)
	return shift.limit_length(.30)

var last_side
var previous_frame=Transform3D.IDENTITY
var previous_pivot=Vector3.INF
var old_frame=Transform3D.IDENTITY
var old_face
var blend_time=0.
const SHIFT=.195
var hinge=Vector3.INF
var lean_shift=Vector3.ZERO

# A real support can be narrow enough to put the other shoulder inside
# the face just left. Lean along the new bank while those faces overlap.
func _other_shoulder(frame:Transform3D,actor)->Vector3:
	var shift=Vector3.ZERO
	for i in 2:
		var q:Vector3=frame*actor.chest.transform*actor.arms[i].position+shift
		var test=Vector2(q.x,q.z)-old_face._origin
		var d=-INF
		var n=Vector2.ZERO
		for axis in old_face._plane:
			var gap=(test.dot(axis)-1.)/axis.length()
			if gap<=d:continue
			n=axis.normalized()
			d=gap
			if d>=.074:break
		if d>=.074:continue
		var extent=old_face.span(q-Vector3(n.x,0.,n.y)*maxf(0.,d+.008))
		if q.y<extent.x or q.y>extent.y:continue
		var normal=Vector3(n.x,0.,n.y)
		var tangent=frame.basis.x
		if tangent.dot(normal)<0.:tangent=-tangent
		var push=normal.lerp(tangent,smoothstep(.25,.86,tangent.dot(normal)))
		shift+=push*((.074-d)/maxf(.35,push.dot(normal)))
	return shift.limit_length(.48)

# Hold the courier within arm's reach of either bank through a transfer.
# The nearest support can be a side face, so use the actual triangles
# rather than blending two targets across empty air.
func _brace_swap(frame:Transform3D,actor)->Vector3:
	var shift=Vector3.ZERO
	for i in 2:
		if support>=0 and support!=i:continue
		var shoulder:Vector3=frame*actor.chest.transform*actor.arms[i].position+shift
		var hit=_surface(shoulder-axes.z*.365)
		if shoulder.distance_squared_to(hit+contact_normal*DEPTH)<.526*.526:continue
		if stone==null:clearance.nearest(terrain,shoulder)
		else:clearance.nearest_cap(stone,shoulder)
		var delta:Vector3=clearance.hit+clearance.normal*DEPTH-shoulder
		if delta.length_squared()<.526*.526:continue
		clearance.nearest_cap(old_face,shoulder)
		var previous:Vector3=clearance.hit+clearance.normal*DEPTH-shoulder
		if previous.length_squared()<delta.length_squared():delta=previous
		shift+=delta-delta.limit_length(.505)
	return shift.limit_length(.20)

func place(actor,height:float,dt:float=0.):
	var frame=Transform3D(axes,foot+axes.y*height+axes.z*.338)
	if stone==null:frame.origin+=clearance.settle(terrain,frame,actor)
	elif not side_wall:frame.origin+=clearance.settle_cap(stone,frame,actor)
	elif crest:frame.origin+=_balance(frame,actor)
	# The feet transfer at once, but the shoulders should not
	# snap one metre when both hands move from rock to a sloping bank.
	if last_side!=null and last_side!=stone and previous_pivot.distance_squared_to(actor.position)<.16:
		old_face=last_side
		hinge=actor.position
		lean_shift=Vector3.ZERO
		old_frame=previous_frame
		blend_time=0.
	if old_face!=null:
		blend_time+=dt
		if dt<=0. or previous_pivot.distance_squared_to(actor.position)>.25 or hinge.distance_squared_to(actor.position)>2.25:
			old_face=null
		else:
			if blend_time<SHIFT:
				frame=old_frame.interpolate_with(frame,smoothstep(0.,SHIFT,blend_time))
				axes=frame.basis.orthonormalized()
			lean_shift=lean_shift.move_toward(_other_shoulder(frame,actor),dt*4.6)
			frame.origin+=lean_shift
			if blend_time<SHIFT or not lean_shift.is_zero_approx():frame.origin+=_brace_swap(frame,actor)
	last_side=stone if side_wall else null
	previous_frame=frame
	previous_pivot=actor.position
	actor.rig.transform=actor.transform.affine_inverse()*frame

# The animation fans the palms wider than the physical hand probes.
# In a cleft the neighbouring rock may occupy that extra shoulder room.
func _pinched(point:Vector3,side:int)->bool:
	var palm=point+contact_normal*DEPTH
	var outer=palm+axes.x*(side*.065)
	for block in terrain.tors.nearby(palm):
		if block==stone:continue
		var span:Vector2=block.span(palm)
		if span.x<palm.y+.115 and span.y>palm.y-.048:return true
		span=block.span(outer)
		if span.x<outer.y+.116 and span.y>outer.y-.048:return true
	return false

# Keep the grip on its own face. Shorten only the sideways reach and
# reject any new wrist target that the arm cannot actually reach.
func _narrow(point:Vector3,side:int,shoulder:Vector3,limit:float)->Vector3:
	var normal=contact_normal
	var space=maxf(.0,(point-foot).dot(axes.x)*side)
	var onward=axes.y if crest else Vector3.UP
	for move in [Vector2(.38,0.),Vector2(.63,0.),Vector2(.84,.01),Vector2(1.,.02),
		Vector2(.45,.19),Vector2(.75,.22),Vector2(1.,.24),Vector2(1.14,.0),Vector2(1.27,.32)]:
		var next=_surface(point-axes.x*(minf(space+.072,space*move.x)*side)-onward*move.y)
		var wrist=next+contact_normal*DEPTH
		if shoulder.distance_squared_to(wrist)>limit*limit or _pinched(next,side):continue
		return next
	contact_normal=normal
	return point

func arm(actor,j:int,step:float):
	var side=j*2-1
	var chest:Transform3D=actor.transform*actor.rig.transform*actor.chest.transform
	var shoulder:Vector3=chest*actor.arms[j].position
	var upper=Form.to_scene(Form.elbow(side)-Form.shoulder(side))
	var lower=Form.to_scene(Form.palm(side)-Form.elbow(side))
	# With only one reachable hold, tuck the unused hand in. Rendering a
	# second planted palm would hide the reason for the slower pull.
	if support>=0 and j!=support:
		planted[j]=Vector3.INF
		actor.world_hand_points[j]=Vector3.INF
		actor.world_hand_normals[j]=Vector3.ZERO
		var reach=Vector3(side*.093,-.245,-.112)
		var relaxed=actor._arm_target(upper,lower,reach,side)
		var forearm=Basis(relaxed[0]*relaxed[1])
		var rest=Basis.from_euler(Vector3(.25,side*.78,side*.23))
		var skin=actor.arms[j].material_override
		skin.set_shader_parameter("wave_hand",true)
		skin.set_shader_parameter("greeting",.36)
		skin.set_shader_parameter("ankle",forearm.inverse()*rest)
		var turn:Quaternion=relaxed[1]
		if turn.w<0.:turn=-turn
		skin.set_shader_parameter("elbow_turn",Vector4(turn.x,turn.y,turn.z,turn.w))
		return relaxed
	var limit=upper.length()+lower.length()-.006
	var search=shoulder+axes.x*(side*.084)+axes.y*(.118+step*.177)-axes.z*.385
	var anchor:Vector3=planted[j]
	var hold=side*cos(actor.phase)<0.
	if hold and anchor.is_finite() and anchor.distance_squared_to(search)<.085:
		search=anchor
	if j==support:search=support_point
	var point=_surface(search)
	var hand=point+contact_normal*DEPTH
	if hand.distance_to(shoulder)>limit:
		# Shorten the stride when going around a convex corner. The arm
		# bones keep their rest lengths; don't stretch them to a distant hold.
		point=_surface(shoulder-axes.z*.365)
		hand=point+contact_normal*DEPTH
	if stone!=null and crest and contact_normal.y>.01 and stone.span(hand).y< -9000.:
		# A grip exactly on the edge rolls the palm over the void. Curl
		# a little farther onto the cap while the wrist can still reach.
		var inside=point-stone.outward*.049
		inside.y=stone.span(inside).y
		if inside.y> -9000. and (inside+stone.normal*DEPTH).distance_squared_to(shoulder)<limit*limit:
			point=inside
			contact_normal=stone.normal
			hand=point+contact_normal*DEPTH
	if hand.distance_squared_to(shoulder)>limit*limit:
		if stone==null:clearance.nearest(terrain,shoulder)
		else:clearance.nearest_cap(stone,shoulder)
		point=clearance.hit
		contact_normal=clearance.normal
		hand=point+contact_normal*DEPTH
	if side_wall and _pinched(point,side):
		point=_narrow(point,side,shoulder,limit)
		hand=point+contact_normal*DEPTH
	if old_face!=null and hand.distance_squared_to(shoulder)>limit*limit:
		clearance.nearest_cap(old_face,shoulder)
		var other=clearance.hit+clearance.normal*DEPTH
		if other.distance_squared_to(shoulder)<hand.distance_squared_to(shoulder):
			hand=other
			point=clearance.hit
			contact_normal=clearance.normal
	if old_face!=null and hand.distance_squared_to(shoulder)<.132*.132:
		# The shortest possible reach also has a lower bound. Reach
		# along the seam rather than folding the wrist into the elbow.
		var normal=contact_normal
		for delta in [axes.y*.21,-axes.y*.21,axes.x*(.19*side)]:
			var contact=_surface(point+delta)
			var wrist=contact+contact_normal*DEPTH
			var gap=shoulder.distance_squared_to(wrist)
			if gap<.135*.135 or gap>limit*limit:
				clearance.nearest_cap(old_face,point+delta)
				contact=clearance.hit
				contact_normal=clearance.normal
				wrist=contact+contact_normal*DEPTH
				gap=shoulder.distance_squared_to(wrist)
			if gap>.135*.135 and gap<limit*limit:
				point=contact
				hand=wrist
				normal=contact_normal
				break
		contact_normal=normal
	planted[j]=point if hold or support==j else Vector3.INF
	var q=actor._arm_target(upper,lower,chest.basis.inverse()*(hand-shoulder),side)
	actor.world_hand_points[j]=shoulder+chest.basis*(q[0]*(upper+q[1]*lower))
	actor.world_hand_normals[j]=contact_normal
	var up=axes.y.slide(contact_normal).normalized()
	if up.is_zero_approx():up=axes.x.cross(contact_normal).normalized()
	# Mirror both open hands so the thumbs point in towards each other.
	var out=contact_normal*side
	var palm=Basis(out,-up,out.cross(-up))
	var local=Basis(q[0]*q[1]).inverse()*chest.basis.inverse()*palm
	var mat=actor.arms[j].material_override
	mat.set_shader_parameter("wave_hand",true)
	mat.set_shader_parameter("greeting",1.)
	mat.set_shader_parameter("ankle",local)
	var bend:Quaternion=q[1]
	if bend.w<0.:bend=-bend
	mat.set_shader_parameter("elbow_turn",Vector4(bend.x,bend.y,bend.z,bend.w))
	return q

# Row 559 on the inner web extends furthest towards the wall. The sole
# shape is asymmetric and already turned outwards in the neutral mesh.
static func toe(side:int)->Vector3:
	return Vector3(side*30.76,-31.,-61.15)*Form.S

func leg(actor,j:int,step:float):
	var side=j*2-1
	var frame:Transform3D=actor.transform*actor.rig.transform
	var hip:Vector3=frame*actor.legs[j].position
	var upper=Form.to_scene(Form.knee(side)-Form.hip(side))
	var lower=Form.to_scene(Form.ankle(side)-Form.knee(side))
	var maximum=upper.length()+lower.length()-.001
	var tip=toe(side)
	var anchor:Vector3=footholds[j]
	var planted_side=side*cos(actor.phase)>0. and knee_width<.2
	# If the feet can press opposing faces, shift the boot targets a
	# little outward before projecting back to the actual contact plane.
	var spread=.044+(.073*knee_width if stone==null else 0.)
	var ankle=hip+axes.x*(side*spread)-axes.y*(.219+.083*step)-axes.z*.136
	var aim=ankle+axes*tip
	if planted_side and anchor.is_finite() and anchor.distance_squared_to(aim)<.0144:
		aim=anchor
	var toe_point=_surface(aim)
	if side_wall and not crest and is_finite(toe_level):
		toe_point.y=toe_level+.012
		toe_point+=contact_normal*.068
	elif not side_wall and stone==null and is_finite(toe_level):
		# Project along the planting face back to the actual hard layer.
		var out=(contact_normal*Vector3(1,0,1)).normalized()
		var pin=toe_point
		for k in 3:
			var n=terrain.normal_at(pin.x,pin.z)
			if n.dot(out)<.44:break
			pin+=out*clampf((terrain.height_at(pin.x,pin.z)-toe_level)*n.y/n.dot(out),-.118,.118)
		pin.y=terrain.height_at(pin.x,pin.z)
		if absf(pin.y-toe_level)<.058 and pin.distance_to(toe_point)<.43:
			toe_point=pin+Vector3.UP*.012+out*.063
			contact_normal=terrain.normal_at(pin.x,pin.z)
	var shoe=axes
	# A joint between slopes may lie halfway down the shin. Shorten the
	# step and try again closer to the hip before asking for full extension.
	for attempt in 3:
		var up=axes.y.slide(contact_normal)
		if up.length_squared()>.06 and contact_normal.dot(axes.z)>.32:
			up=up.normalized()
			shoe=Basis(up.cross(contact_normal),up,contact_normal)
		else:shoe=axes
		ankle=toe_point-shoe*tip+contact_normal*.001
		if attempt==2 or ankle.distance_squared_to(hip)<maximum*maximum:break
		if attempt==0:toe_point=_surface(hip-axes.y*.124-axes.z*.12+axes*tip)
		elif stone==null:
			clearance.nearest(terrain,hip-axes.y*.112+axes*tip)
			toe_point=clearance.hit
			contact_normal=clearance.normal
		else:break
	var goal=frame.basis.inverse()*(ankle-hip)
	var dir=goal.normalized() if not goal.is_zero_approx() else Vector3.DOWN
	var reach=clampf(goal.length(),.12,maximum)
	var u=(upper.length_squared()-lower.length_squared()+reach*reach)/(2.*reach)
	var h=sqrt(maxf(0.,upper.length_squared()-u*u))
	var knee=dir*u+Vector3(side*.96,.14,-.64).slide(dir).normalized()*h
	var qa=Quaternion(upper.normalized(),knee.normalized())
	var qb=Quaternion(lower.normalized(),qa.inverse()*(dir*reach-knee).normalized())
	var qc=(qa*qb).inverse()*(frame.basis.inverse()*shoe).get_rotation_quaternion()
	footholds[j]=toe_point if planted_side else Vector3.INF
	actor.world_foot_points[j]=hip+frame.basis*(qa*(upper+qb*(lower+qc*tip)))
	actor.world_foot_normals[j]=contact_normal
	return [qa,qb,qc]

func release(actor):
	last_side=null
	old_face=null
	previous_pivot=Vector3.INF
	knee_width=0.
	for i in 2:
		var mat=actor.arms[i].material_override
		mat.set_shader_parameter("wave_hand",i==1)
		mat.set_shader_parameter("greeting",0.)
		mat.set_shader_parameter("ankle",Basis.IDENTITY)
		planted[i]=Vector3.INF
		footholds[i]=Vector3.INF
		actor.world_foot_points[i]=Vector3.INF
		actor.world_foot_normals[i]=Vector3.ZERO
		actor.world_hand_points[i]=Vector3.INF
		actor.world_hand_normals[i]=Vector3.ZERO
	support=-1
	support_point=Vector3.INF
	terrain=null
	stone=null
	active=false
