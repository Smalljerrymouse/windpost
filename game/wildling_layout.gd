extends RefCounted
## A habitat is a group of living objects on an existing surface. No tile,
## path, physics body, navigation hint or global RNG changes on placement.
const Path=preload("res://lan_paths.gd")
const Ground=preload("res://island_ground.gd")
const EYES=preload("res://courier_view.gd").EYES
const U=Vector3.UP
const X=Vector3.RIGHT
const Z=Vector3.BACK
const OFFSHORE=[0,6]

# A single clear landing on a stable island is worth more than many
# decorative fruits on the bottom of a basin.
static func _point(r,k:int,p:Vector3,islet:bool)->Vector3:
	if islet:return Ground.point(r,k,p.x,p.z)
	return r.point(p.x,p.z)

static func tree_clear(r,p:Vector3)->bool:
	if r.forest.is_empty():return true
	var key=Vector2i(floori(p.x/4),floori(p.z/4))
	for x in range(key.x-1,key.x+2):
		for z in range(key.y-1,key.y+2):
			var cell=Vector2i(x,z)
			if not r.forest.has(cell):continue
			for trunk in r.forest[cell]:
				var delta=p-trunk.p
				if delta.y< -1.92 or delta.y>4.5:continue
				if delta.x*delta.x+delta.z*delta.z<pow(trunk.radius+.78,2):return false
	return true

static func _open(r,k:int,q:Vector3,islet:bool,slope:float,h:float)->bool:
	if not q.is_finite() or absf(q.x)>112. or q.y<r.camps[k].p.y-11.:return false
	if not tree_clear(r,q) or (r.zone in OFFSHORE and q.y<-.16):return false
	if islet:
		if not Ground.usable(r,k,q) or not Ground.clear_of_station(r,k,q,.6):return false
	elif Ground.basin(r,k) and -q.z>r.segment_z[k]+10.5 and -q.z<r.segment_z[k+1]-10.5:return false
	if r.footing(q).y<slope or r.bridge_here(q,r.row_of(q.z))!=null:return false
	if r.roof(q)<q.y+h or r.upper_floor(q)>q.y+.04:return false
	if r.camera_blocked(q+U*.37) or r.camera_blocked(q+U*1.1):return false
	return true

static func _free(j,p:Vector3,found:Array)->bool:
	var r=j.r
	for c in r.camps:
		if p.distance_squared_to(c.p)<40.96:return false
	for a in found:
		if p.distance_squared_to(a.root)<11.*11.:return false
	for a in j.wild.hazards:
		if p.distance_squared_to(a.p)<pow(4.1+a.radius,2) or p.distance_squared_to(a.root)<10.:return false
	for a in r.get_meta("risk_sites",[]):
		if p.distance_squared_to(a.p)<16.:return false
	for t in r.get_meta("wind_cut",{}).get("steps",[]):
		if p.distance_squared_to(t.p)<5.76:return false
	for t in r.get_meta("rising_air",[]):
		if p.distance_squared_to(t.p)<9. or p.distance_squared_to(t.land)<9.:return false
	for f in r.refuges+r.squalls:
		if p.distance_squared_to(f.p)<pow(f.radius+1.54,2):return false
	for t in j.express:
		if p.distance_squared_to(t.p)<12.25:return false
	for t in r.tiles:
		if (t.item or t.get("sign",false) or t.kind in ["spring","hazard","crack"]) and p.distance_squared_to(t.p)<7.29:return false
	return true

static func _clear_aim(j,stand:Vector3,target:Vector3)->bool:
	var hand=stand+U*1.07
	# A low lip may clear the hand and still cut across the first-person
	# sight line. Use the same rock/trunk test as the actual touch ray.
	if hand.distance_squared_to(target)>2.38*2.38:return false
	return j.wildlings.clear_path(j.r,stand+U*EYES,target) and j.wildlings.clear_path(j.r,hand,target) and Path.line(j.r,hand,target)

static func _late_clear(r,p:Vector3,radius:float,marks:Array)->bool:
	for m in marks:
		if p.distance_squared_to(m[0])<pow(radius+m[1],2):return false
	if r.zone in [4,5,8] and r.living!=null:
		for a in r.living.sites:
			if a.peer<0:continue
			var b=r.living.sites[a.peer]
			var near=Geometry3D.get_closest_point_to_segment(p,a.p,b.p)
			if p.distance_squared_to(near)<pow(radius+.45,2):return false
	return true

static func _candidate(j,k:int,q:Vector3,islet:bool,yaw:float,found:Array,animal:bool,marks:Array)->Dictionary:
	var r=j.r
	var root=_point(r,k,q,islet)
	if not _open(r,k,root,islet,.83,1.89) or not _free(j,root,found):return {}
	for rot in [0.,.8,-.8,PI]:
		var basis=Basis(U,yaw+rot)
		var front=basis*Z
		var side=basis*X
		var pet=_point(r,k,root+side*1.17+front*.23,islet)
		var stand=_point(r,k,root+side*(.76 if animal else .1)+front*1.76,islet)
		if absf(stand.y-root.y)>.55 or not _open(r,k,stand,islet,.75,1.8):continue
		if not Path.line(r,stand+U*1.12,root+U*.82):continue
		var fruit=root+basis*j.wildlings.FOOD[r.zone]
		var offer=pet+U*j.wildlings.HEIGHT[r.zone]
		if not _clear_aim(j,stand,fruit) or (animal and not _clear_aim(j,stand,offer)):
			# Keep the established root when a small step clears a low lip.
			var origin=stand
			stand=Vector3.INF
			for shift in [side*.23,-side*.23,-front*.23,front*.18]:
				var step=_point(r,k,origin+shift,islet)
				if absf(step.y-root.y)>.55 or not _open(r,k,step,islet,.75,1.8):continue
				if _clear_aim(j,step,fruit) and (not animal or _clear_aim(j,step,offer)):
					stand=step
					break
			if not stand.is_finite():continue
		if not marks.is_empty():
			if not _late_clear(r,root,.88,marks) or not _late_clear(r,stand,.65,marks):continue
			if animal and not _late_clear(r,pet,1.03,marks):continue
		var stable=true
		for delta in [side*.32,-side*.32,front*.37,-front*.37]:
			var foot=_point(r,k,stand+delta,islet)
			if absf(foot.y-stand.y)>.29 or r.footing(foot).y<.66 or r.camera_blocked(foot+U*.42) or r.camera_blocked(foot+U*1.38):
				stable=false
				break
		if not stable:continue
		if animal:
			if absf(pet.y-root.y)>.44 or not _open(r,k,pet,islet,.919,1.7):continue
			# Real support under the paws, including the outside of a turn.
			var fit=true
			var n=r.footing(pet)
			for delta in [side*.47,-side*.47,front*.38,-front*.38]:
				var b=_point(r,k,pet+delta,islet)
				if absf(n.dot(b-pet))>.082 or r.camera_blocked(b+U*.28):
					fit=false
					break
			if not fit:continue
		return {"root":root,"pet":pet,"stand":stand,"yaw":yaw+rot,"animal":animal,"normal":r.footing(pet) if animal else U}
	return {}

static func find_patch(j,slot:int,animal:bool,found:Array,marks:Array=[])->Dictionary:
	var r=j.r
	var rng=RandomNumberGenerator.new()
	# Each niche has its own stream. A missed candidate on one ledge
	# cannot move the next valley's crops or any route, climate or crate.
	rng.seed=int(r.terrain_seed)*138881+r.zone*43777+slot*12143+1983
	var k=int(slot/3)
	var row=slot%3
	var phase=rng.randf()*TAU
	var local=1 if rng.randi()&1 else -1
	var islands=[]
	if Ground.basin(r,k):
		for a in r.walls[k].islands:
			if a.role<2:islands.append(a)
	for trial in 42:
		var q=Vector3.ZERO
		var angle=rng.randf_range(-.69,.69)
		var islet=false
		if (slot==0 and trial<17) or (trial>=33 and row==0):
			# Introduce the first colony in view, beyond the sorting desk and
			# outside the actual camp. Further colonies can occur on either bank.
			q=r.camps[k].p+Vector3(local*rng.randf_range(1.3,4.7),0.,-rng.randf_range(6.7,9.62))
			angle=-local*.29+rng.randf_range(-.26,.26)
		elif not islands.is_empty():
			var a=islands[rng.randi_range(0,islands.size()-1)]
			q=a.p+X*rng.randf_range(-a.rx*.64,a.rx*.64)+Z*rng.randf_range(-a.rz*.61,a.rz*.61)
			islet=true
		else:
			var t=rng.randf_range(.09,.48) if row==0 else (rng.randf_range(.54,.92) if row==1 else rng.randf_range(.14,.89))
			var z=-r.segment_z[k]-r.dry_span(k)*t
			var dx=rng.randf_range(2.15,9.) if row==0 else rng.randf_range(4.,19. if row==1 else 29.)
			q=r.place(r.trail_x(z)+local*dx,z,2.3)
		var s=_candidate(j,k,q,islet,angle,found,animal,marks)
		if not s.is_empty():
			s.slot=slot
			s.phase=phase
			s.islet=islet
			return s
		local=-local
	return {}

static func scatter(j,variant:int)->Array:
	var result=[]
	for row in 3:
		for k in 4:
			# Four companion plants, four solitary crops. Lush valleys add
			# patches. Breeding season increases the number of companions.
			if row==2 and (variant!=1 or k%2!=posmod(j.r.terrain_seed,2)):continue
			var companion=row==0 or (row==1 and variant==2 and k%2==0)
			var s=find_patch(j,k*3+row,companion,result)
			if not s.is_empty():result.append(s)
	return result

# A carefully aimed throw may land directly in the nest. Pick a short,
# supported sidestep with the strongest separation in the courier's view.
# Never move the parcel or add a platform below the creature.
static func yield_space(j,s,mail:Vector3)->Vector3:
	var k=int(s.slot/3)
	var r=j.r
	# A legitimate long throw may land before the courier arrives. Use the
	# site's surveyed rest as the approach when their real hand is far away.
	var approach=s.stand if j.me.p.distance_squared_to(s.pet)>2.26*2.26 else j.me.p
	var offset=(approach-s.pet)*Vector3(1,0,1)
	var across=U.cross(offset.normalized()) if offset.length_squared()>.01 else X
	var best=s.pet
	var score=-INF
	var reachable=false
	for i in 30:
		if i%10==0 and reachable:break
		var angle=TAU*i/10.+.23*int(i/10)
		var raw=s.pet+across.rotated(U,angle)*[.749,1.058,.68][int(i/10)]
		var q=_point(r,k,raw,s.islet)
		if absf(q.y-s.pet.y)>.27 or not _open(r,k,q,s.islet,.88,1.67):continue
		var gap=((q-mail)*Vector3(1,0,1)).length()
		if gap<.663 or q.distance_squared_to(s.root)<.833*.833:continue
		var hand=approach+U*1.07
		if q.distance_squared_to(j.me.p)<.81*.81 or not Path.line(r,s.pet+U*.51,q+U*.51):continue
		var near=hand.distance_squared_to(q+U*.34)<=2.35*2.35 and Path.line(r,hand,q+U*.37)
		if reachable and not near:continue
		var normal=r.footing(q)
		var ok=true
		for delta in [X*.31,-X*.31,Z*.31,-Z*.31]:
			var foot=_point(r,k,q+delta,s.islet)
			if absf(normal.dot(foot-q))>.094 or r.camera_blocked(foot+U*.36):
				ok=false
				break
		if not ok:continue
		var value=absf(across.dot(q-mail))*1.44+normal.y-.42*absf(q.y-s.pet.y)+minf(.89,gap)
		if value>score or (near and not reachable):
			reachable=near
			best=q
			score=value
	return best
