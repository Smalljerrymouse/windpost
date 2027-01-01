extends RefCounted
## Search on actual triangulated rock for stretches that cost more grip
## than a loaded traveller can save. Only adjust the immediate foothold;
## never stack a shelf across the entire wall. The bake still tests real
## movement and rejects seeds that have no reliable line.
var placed=[]
var samples=[]
var rng=RandomNumberGenerator.new()
var last=Vector3.ZERO
func fit(r):
	rng.seed=r.terrain_seed*571+148031
	last=r.point(r._bend[0],0.0)
	samples.append(last)
	for w in r.walls:
		for v in w.course:_sample(r,v)
		_sample(r,Vector2(r._bend[w.k+1],-r.segment_z[w.k+1]))
	for pass_idx in 2:
		_refine(r,pass_idx)
		for i in samples.size():
			var v=samples[i]
			samples[i]=r.point(v.x,v.z)
func _sample(r,b:Vector2):
	var a=Vector2(last.x,last.z)
	var n=ceili(a.distance_to(b)/.39)
	for i in range(1,n+1):
		var q=a.lerp(b,float(i)/n)
		last=r.point(q.x,q.y)
		samples.append(last)

func _refine(r,pass_idx):
	var max_grip=7.6 if r.biome in [2,3] else 8.5
	var effort=0.
	var level=4.5
	var start=0
	var sum_y=0.0
	for i in range(1,samples.size()):
		var v=samples[i]
		var u=samples[i-1]
		var rise=v.y-u.y
		var slope=r.normal_at(v.x,v.z).y
		var travel=v.distance_to(u)
		var steep=rise>travel*.655 or slope<.728
		if steep:
			if effort==0.0:start=i-1
			effort+=travel*clampf(0.82+rise/maxf(.01,travel)*.35,.05,1.)
			level=0.
			sum_y+=rise
		else:level+=travel
		if level>=1.3 or i==samples.size()-1:
			if effort>max_grip and sum_y>4.:
				var finish=i
				while finish>start+1 and r.normal_at(samples[finish].x,samples[finish].z).y>.735:finish-=1
				if finish>start+1:
					_dents(r,start,finish,effort,pass_idx,max_grip)
			effort=0.
			sum_y=0.

func _dents(r,start:int,finish:int,effort:float,pass_idx:int,limit:float):
	var extent=0.
	for n in range(start,finish):extent+=samples[n].distance_to(samples[n+1])
	var dents=clampi(ceili(effort/limit)-1,1,3)
	var next=0.
	var current=start
	for j in dents:
		var seek=extent*(j+1.+rng.randf_range(-.095,.095))/(dents+1.)
		while current<finish-1 and next<seek:
			next+=samples[current].distance_to(samples[current+1])
			current+=1
		var v=samples[current]
		if absf(v.z)<7.6 or r.roof(v)<9000.:continue
		var available=true
		for spot in placed:
			if Vector2(v.x,v.z).distance_squared_to(Vector2(spot.x,spot.z))<17.0:available=false
		if not available:continue
		var to=samples[finish]-samples[start]
		var side=Vector2(to.z,-to.x).normalized()
		if side==Vector2.ZERO:continue
		placed.append(v)
		var centre=Vector2(v.x,v.z)+side*rng.randf_range(-.41,.41)
		var radius=rng.randf_range(2.07,2.76)
		var yaw=rng.randf_range(-.21,.21)
		var along=rng.randf_range(.0,.20)
		var axis=Vector2(-side.y,side.x)
		var xi=roundi((centre.x-r.X0)/r.CELL)
		var zi=roundi((r.Z0-centre.y)/r.CELL)
		for z in range(maxi(0,zi-4),mini(r.NZ+1,zi+5)):
			for x in range(maxi(0,xi-4),mini(r.NX+1,xi+5)):
				var vec=Vector2(x*r.CELL+r.X0,r.Z0-z*r.CELL)-centre
				var local_x=vec.dot(side)
				var local_y=vec.dot(axis)
				var d=Vector2(local_x*.89,local_y).length()
				if d>radius+1.9:continue
				var idx=z*r.STRIDE+x
				var h=r.values[idx]
				var floor_=v.y+local_x*yaw+local_y*along
				var shade=1.-smoothstep(radius-.15,radius+1.75,d)
				h=lerpf(h,floor_,shade)
				r.values[idx]=roundf(h*64.)/64.
