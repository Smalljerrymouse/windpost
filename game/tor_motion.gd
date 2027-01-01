extends RefCounted
## Gripping is against a real polygon edge. The top and belly meet it at
## different heights, both varying along the edge. Never pull through a lip.
const OUT=.048
const Holds=preload("res://climb_holds.gd")
# A final reach is manual. The body hasn't collided. Check the actual
# handhold, approach direction, clear body corridor and cost before latching.
static func reach(a,r,dt:float,cost:float,approach_y:float)->bool:
	if a.grace>0. or a.exhausted or approach_y> -1.3 or approach_y< -16. or a.balloon>0 or a.rope>=0 or a.sling.active:return false
	var bill=(1.35+.056*approach_y*approach_y)*(1.+minf(.55,.032*a.load_cost()))*cost
	if a.stam<=.28 or (a.boost<=0. and a.stam<=.3+bill*(.66 if a.mode==0 else 1.)*(1.24 if a.passenger else 1.)):return false
	var yaw:float=a.reach_yaw if is_finite(a.reach_yaw) else a.face
	var view=Vector3(-sin(yaw),0.,-cos(yaw))
	var chosen=null
	var contact=Vector3.ZERO
	var best=.30*.30
	var flat=Vector3(1.,0.,1.)
	for stone in r.tors.nearby(a.p+view*.18):
		if ((a.p-stone.center)*flat).length_squared()>(stone.bound+.31)**2:continue
		# rim() is radial. On a long tilted facet that can turn a real
		# 20 cm gap into a 37 cm miss. Project to each finite segment.
		var count=stone.edge.size()
		for i in count:
			var left:Vector3=stone.top[stone.edge[i]]
			var right:Vector3=stone.top[stone.edge[(i+1)%count]]
			var line=(right-left)*flat
			if line.length_squared()<.000001:continue
			var t=clampf((a.p-left).dot(line)/line.length_squared(),.001,.999)
			var edge=left.lerp(right,t)
			var delta=(a.p-edge)*flat
			var d=delta.length_squared()
			if d>=best or delta.dot(view)>=-.01:continue
			var out=Vector3(-line.z,0.,line.x).normalized()
			var rise=edge.y-a.p.y
			if rise>1.34 or rise<maxf(.56,.87+a.v.y*dt) or view.dot(-out)<.53 or delta.dot(out)<.018:continue
			var seat=edge+out*OUT-Vector3.UP*rise
			if not clear(r,a.p.lerp(seat,.5),true) or not clear(r,seat,true):continue
			chosen=stone
			contact=edge
			best=d
	if chosen==null or not latch(a,r,chosen,contact,view,true):return false
	a.spend(bill)
	a.pull_speed=0.
	return true

static func latch(a,r,stone,q:Vector3,input:Vector3,grab:bool)->bool:
	if a.balloon>0 or a.grace>0 or a.exhausted or a.stam<=.25 or a.v.y< -18:return false
	if not grab and (not a.auto_grab or input.length_squared()<.009):return false
	var edge:Vector3=stone.rim(q)
	var outward:Vector3=stone.outward
	var s=stone.sill
	if input.dot(-outward)<.075 and not grab:return false
	var from=Vector2(a.p.x-edge.x,a.p.z-edge.z)
	# A foot inside the projection can only meet the underside from below.
	if from.length_squared()>.66 or a.p.y+1.48<s or a.p.y>=edge.y-.32:return false
	var hold=Vector3(edge.x,a.p.y,edge.z)+outward*OUT
	hold.y=maxf(hold.y,s-1.42)
	if not clear(r,hold,a.solo_footwork) or not Holds.edge(a,r,stone,hold):return false
	if a.wall<0:a.action.emit("grip",r.row_of(a.p.z))
	a.p=hold
	a.v=Vector3.ZERO
	a.state="climb"
	a.wall=r.get_tile(hold)
	a.coy=0.
	a.ground=-1
	a.edge_pause=0.
	a.seam_pressure=0.
	a.tor_grip=stone.idx
	a.slope_dir=-outward
	a.climbing_skin=outward*.17
	a.fall_from=a.p.y
	a.kite=0.
	a.deployed=0.
	a.on_bridge=false
	a.face=atan2(outward.x,outward.z)
	return true

static func clear(r,pos:Vector3,check_trunks:bool=false)->bool:
	# Toes may overlap a slope by a few centimetres while hanging. On
	# release the body stands on the higher floor and still needs headroom.
	# Snapping a toe onto a rim after pushing the stick can undo
	# push_trees(). A gap narrower than the character is not a grip.
	if check_trunks and not r.forest.is_empty() and r.push_trees(pos).distance_squared_to(pos)>.000004:return false
	var base=r.height_at(pos.x,pos.z)
	if base>pos.y+.084:return false
	var cap=r.upper_floor(pos)
	return cap<=pos.y+.012 and r.roof(pos)>=maxf(pos.y,maxf(base,cap))+1.56

static func release(a):
	a._release_grip()

# Walk the true edge plus the arc swept by the feet at a convex vertex.
# The arc consumes part of this stride, even at 120 Hz. On a change of
# direction the normal itself records how far around the corner we are.
static func _corner(stone,edge:Vector3,out:Vector3,sway:Vector3)->Array:
	var step=sway.length()
	var tangent=sway/step
	var turn=1 if tangent.dot(Vector3.UP.cross(out))>0. else -1
	var count=stone.edge.size()
	for i in count:
		var pivot:Vector3=stone.top[stone.edge[i]]
		var line=pivot-edge
		var run=line.dot(tangent)
		if run<-.00016 or run>step+.00016 or absf(line.dot(out))>.00016:continue
		var end:Vector3=stone.top[stone.edge[(i+turn)%count]]
		var path=(end-pivot)*Vector3(1.,0.,1.)
		var length=path.length()
		if length<.0001:continue
		var after=path.cross(Vector3.UP)*(turn/length)
		var angle=out.signed_angle_to(after,Vector3.UP)*turn
		if angle<=.0001:continue
		var left=maxf(0.,step-maxf(run,0.))
		if left<angle*OUT:
			return [pivot,out.rotated(Vector3.UP,turn*left/OUT)]
		# A kick can use up a very short facet. Leave the next turn for
		# the next simulation step instead of cutting through a second lip.
		return [pivot.lerp(end,minf(1.,(left-angle*OUT)/length)),after]
	return [edge,out]

# At a seam a held lateral push can deliberately set a foot on the slope
# touching this wall or shift both palms onto the adjoining vertical face.
# Never search ahead for a route or transfer to the far side of a gap.
static func _seam(a,r,other:Vector3,move:Vector3,dt:float,cost:float)->bool:
	var step=other-a.p
	var where:Vector3=a.p
	var next_id=-1
	var rise=Vector3.ZERO
	var block=r.tors.wall_at(other)
	if block!=null:
		if block.idx==a.tor_grip:return false
		var lip:Vector3=block.rim(where)
		rise=-block.outward
		if move.dot(rise)<.56 or rise.dot(a.slope_dir)<-.23:return false
		if lip.y<where.y+.32 or block.sill>where.y+1.42:return false
		where=Vector3(lip.x,where.y,lip.z)-rise*OUT
		if where.distance_squared_to(a.p)>.06*.06:return false
		if not clear(r,where,true) or not clear(r,where.lerp(a.p,.5),true):return false
		if not Holds.edge(a,r,block,where):return false
		next_id=block.idx
	else:
		# Only a surface at the feet, not an overhead slab or a tree.
		if step_height(r,other,null)<other.y:return false
		var ground=step_height(r,where,null)
		if ground<where.y:
			var lo=0.
			var hi=1.
			for i in 6:
				var t=(lo+hi)*.5
				var point=a.p+step*t
				if step_height(r,point,null)<point.y:lo=t
				else:hi=t
			where+=step*hi
			ground=step_height(r,where,null)
		if absf(ground-a.p.y)>.084:return false
		where.y=ground
		if not clear(r,where,true) or not clear(r,where.lerp(a.p,.5),true):return false
		var n=r.footing(where)
		if n.y>.724:
			a.p=where
			a.v=Vector3.ZERO
			a._set_ground(r,where.y,false)
			return true
		rise=Vector3(-n.x,0.,-n.z).normalized()
		if move.dot(rise)<.38 or rise.dot(a.slope_dir)<-.23:return false
		var cap=null
		if r.upper_floor(where)>r.height_at(where.x,where.z):
			cap=r.tors.underfoot(where)
			if cap==null or absf(cap.span(where).y-ground)>.01:return false
		if not Holds.slope(a,r,where,cap):return false
	a.tor_grip=next_id
	a.wall=r.get_tile(where)
	a.p=where
	a.v=Vector3.ZERO
	a.pull_speed=0.
	a.slope_dir=rise
	a.climbing_skin=-rise*(.17 if next_id>=0 else .20)
	a.face=lerp_angle(a.face,atan2(-rise.x,-rise.z),1.-exp(-23.*dt))
	a.fall_from=where.y
	a._grip_effort(dt,cost,.27)
	return true

static func tick(a,r,dt:float,move:Vector3,tap:bool,grab:bool,cost:float):
	var stone=r.tors.list[a.tor_grip]
	var active=move.length_squared()>.009
	var into=move.dot(a.slope_dir)
	if not grab and (not a.auto_grab or (active and into<-.53)) or a.stam<=.25 or not Holds.edge(a,r,stone,a.p):
		release(a)
		return
	var pressure:float=a.seam_pressure
	a.seam_pressure=0.
	move=a._kick(move,tap)
	if move.length_squared()<=.009:
		a.v=Vector3.ZERO
		a.pull_speed=0.
		if a.solo_footwork and preload("res://wind_seam.gd").settle(a,r,dt):return
		a._grip_effort(dt,cost,0.)
		return
	var edge:Vector3=stone.rim(a.p+a.slope_dir*OUT)
	var out:Vector3=-a.slope_dir
	var speed=a._pull_speed(dt,move.length())
	move=move.normalized()
	# Interpret both axes on the starting face. Turning the corner must
	# not convert a sideways thumb movement into a downward pull.
	var pull=clampf(-move.dot(out),-.64,1.)
	if grab and pull<.0:pull*=.58
	var sway=move.slide(out)*dt*speed
	if sway.length_squared()>.000001:
		var side:Vector3=stone.rim(edge+sway)
		var normal:Vector3=stone.outward
		if normal.distance_squared_to(out)>.0000001:
			var pivot=_corner(stone,edge,out,sway)
			side=pivot[0]
			normal=pivot[1]
			stone.rim(side)
		var other=Vector3(side.x,a.p.y,side.z)+normal*OUT
		if stone.sill<a.p.y+1.48 and clear(r,other,a.solo_footwork):
			edge=side
			out=normal
		elif a.solo_footwork and grab and a.skill_dash<=0. and speed>.46 and absf(move.dot(out))<.33:
			a.seam_pressure=pressure+dt
			if a.seam_pressure>=.10:
				a.seam_pressure=0.
				if _seam(a,r,other,move,dt,cost):return
				Holds.edge(a,r,stone,a.p)
	var next=Vector3(edge.x,a.p.y+pull*dt*speed,edge.z)+out*OUT
	stone.rim(edge)
	if next.y<stone.sill-1.48:
		release(a)
		return
	if next.y>=edge.y-.054:
		# Move only a few centimetres inside, then the real cap controls
		# further ascent. A low obstruction above the edge stops the vault.
		var landing=Vector3(edge.x,edge.y,edge.z)-out*.055
		var band=stone.span(landing)
		if band.y> -9000. and absf(band.y-next.y)<.82:
			landing.y=band.y
			if clear(r,landing,a.solo_footwork):
				# Five centimetres onto a sharply tilted cap can be a full
				# body step higher. Keep the original clearance gate but
				# hand over close to the lip and climb the remaining slope.
				var height=absf(landing.y-edge.y)
				if height>.069:
					for allowance in [.060,.024]:
						var tip=edge-out*(.055*allowance/height)
						var surface=stone.span(tip)
						if surface.y< -9000. or absf(surface.y-edge.y)>.09:continue
						tip.y=surface.y
						if clear(r,tip,a.solo_footwork):
							landing=tip
							break
				a.p=landing
				a.v=-out*1.86
				a._set_ground(r,a.p.y,false)
				return
		next.y=minf(next.y,edge.y-.06)
		# Sidling along a blocked, downward sloping lip must not force
		# the body down faster than its full climbing speed.
		if next.y<a.p.y and next.distance_squared_to(a.p)>dt*dt*speed*speed:
			next=a.p+(next-a.p).limit_length(dt*speed)
	var old=a.p
	if clear(r,next,a.solo_footwork) and Holds.edge(a,r,stone,next):
		a.v=(next-a.p)/dt
		a.p=next
		a.slope_dir=-out
		a.climbing_skin=out*.17
	else:
		if not Holds.edge(a,r,stone,a.p):
			release(a)
			return
		a.v=Vector3.ZERO
	# On a convex corner the local tangent can rotate by nearly 90 degrees.
	# If retreat is blocked, a sustained outward input still lets go. A
	# deliberate grip, a stationary player and actual traverses are untouched.
	if not grab and active and into<-.22 and old.distance_squared_to(a.p)<dt*dt*.032:
		a.edge_pause+=dt
		if a.edge_pause>=.18:
			release(a)
			return
	else:a.edge_pause=0.
	a.face=lerp_angle(a.face,atan2(-a.slope_dir.x,-a.slope_dir.z),1.-exp(-23.*dt))
	a.fall_from=a.p.y
	a.state="climb"
	a._grip_effort(dt,cost,maxf(.12,a.v.length()/a._pull_limit()))

# Continuous surface queries on the sloping cap are anchored to the
# previous frame. Only this same cap can rise above the ordinary step limit.
static func step_height(r,pos:Vector3,anchor)->float:
	var base=maxf(r.height_at(pos.x,pos.z),r.upper_floor(pos))
	return maxf(base,anchor.span(pos).y) if anchor!=null else base
