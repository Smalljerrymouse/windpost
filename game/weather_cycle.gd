extends RefCounted
# The voyage clock is replicated. Every player can derive the same forecast,
# shelter sites and timed hazards without an extra per-frame network message.
const SEQUENCES=[
	[0,1,2,0,4], [0,1,6,1,0], [2,3,0,2,1], [5,3,5,1,0],
	[1,3,0,9,1], [3,1,5,0,1], [1,2,3,0,1], [6,1,6,0,6],
	[7,2,0,7,3], [8,3,8,0,6], [9,1,3,9,0]]
const SHELTERS=[0,0,1,2,4,4,0,0,1,3,4]
const BURSTS=[3, -1, 2,-1,2,2,3,-1,1,0,2]

static func lay(r):
	var seed_num=r.terrain_seed*397+117+r.zone*11531
	var rng=RandomNumberGenerator.new()
	rng.seed=seed_num
	var cycle=SEQUENCES[r.zone].duplicate()
	var first=cycle.find(r.base_weather)
	if first<0:
		cycle[0]=r.base_weather
		first=0
	var start=0.0
	var way=1 if rng.randi()%2==0 else -1
	for i in cycle.size():
		var next=cycle[posmod(first+way*i,cycle.size())]
		var span=rng.randi_range(31,57) if i>0 else rng.randi_range(42,58)
		if r.zone==7 and next==6: span+=8
		r.fronts.append({"kind":next,"begin":start,"end":start+span})
		start+=span
	r.front_length=start
	var kind=SHELTERS[r.zone]
	var threat=BURSTS[r.zone]
	for region in range(4):
		var route=[]
		for p in r.safe_line:
			if -p.z>r.segment_z[region]+7.0 and -p.z<r.segment_z[region+1]-7.0 and (r.biome!=0 or p.y>0.15): route.append(p)
		if route.is_empty(): continue
		# Two resting places per stretch. Prefer a flat opening with actual
		# room for three couriers. A sentry is never built in the tunnel roof.
		for a in [0.24,0.77]:
			var idx=roundi((route.size()-1)*(a+rng.randf_range(-0.06,0.06)))
			var spot=_space(r,route,idx,true)
			if spot.y< -100: continue
			var radius=3.8 if kind!=4 else 3.5
			r.refuges.append({"p":spot,"radius":radius,"kind":kind,"part":region})
		if threat<0: continue
		var dangers=3 if r.zone in [6,8,9,10] else 1
		for slot in dangers:
			var idx=roundi((route.size()-1)*([0.48,0.12,0.89][slot]+rng.randf_range(-0.055,0.055)))
			var spot=_space(r,route,idx,false)
			if spot.y< -100: continue
			# Keep an open shoulder. All bursts are avoidable and the cycle
			# leaves a long safe interval, even on the steepest ridges.
			var radius=[2.3,2.6,2.1,2.2][threat]
			var turn=rng.randi_range(0,999)
			r.squalls.append({"kind":threat,"p":spot,"radius":radius,"phase":turn*0.001,"part":region})

static func _space(r,route:Array,idx:int,rest:bool)->Vector3:
	var result=Vector3(0,-200,0)
	var peak=-INF
	for spread in [0,-1,1,2,-2,3,-3,4,-4,5,-5,6,-6]:
		var row=idx+spread
		if row<0 or row>=route.size(): continue
		var v=route[row]
		if r.roof(v)<9999 or r.passage_at(v)!=null or r.bridge_y(v,r.row_of(v.z))>v.y-1.2: continue
		if r.biome==0 and v.y<0.4: continue
		var clear=true
		for a in r.refuges:
			if v.distance_squared_to(a.p)<(138.0 if rest else 49.0):
				clear=false
				break
		if not clear: continue
		for a in r.squalls:
			if v.distance_squared_to(a.p)<52.0:
				clear=false
				break
		if not clear: continue
		for c in r.camps:
			if v.distance_squared_to(c.p)<91.0: clear=false
		if not clear: continue
		var slope=r.footing(v).y
		if slope<(0.70 if rest else 0.51): continue
		var score=slope*7.6-absf(spread)*0.51
		if rest:
			var relief=0.0
			for delta in [Vector3(1.7,0,0),Vector3(-1.7,0,0),Vector3(0,0,1.7),Vector3(0,0,-1.7)]:
				var pos=v+delta
				var h=r.height_at(pos.x,pos.z)
				if r.tors!=null:h=maxf(h,r.tors.highest(pos.x,pos.z))
				relief=maxf(relief,absf(h-v.y))
			score-=minf(relief,6)*1.25
			if relief>3.8: continue
		if score>peak:
			peak=score
			result=v
		if peak>7.35: break
	return result

static func tick(r,t:float):
	r.live_time=t
	if r.fronts.is_empty():return
	var local=fposmod(t,r.front_length)
	for i in r.fronts.size():
		var segment=r.fronts[i]
		if local<segment.end:
			r.weather=segment.kind
			r.change_in=segment.end-local
			# Consecutive samples may extend the same weather across midnight
			# in the cycle. Report only the first genuine change.
			for k in range(1,r.fronts.size()+1):
				var next=r.fronts[(i+k)%r.fronts.size()]
				r.forecast=next.kind
				if r.forecast!=r.weather: break
				r.change_in+=next.end-next.begin
			break

static func cover_at(r,p:Vector3)->int:
	# -1 open, 0...4 built shelter, 5 tunnel, 6 camp, 7 terrain shade.
	for c in r.camps:
		if p.distance_squared_to(c.p)<30.0:return 6
	for a in r.refuges:
		if absf(p.z-a.p.z)>a.radius or absf(p.y-a.p.y)>3.6:continue
		if Vector2(p.x-a.p.x,p.z-a.p.z).length_squared()<=a.radius*a.radius:return a.kind
	if r.roof(p)<9999:return 5
	if r.weather==6:
		# A rock face between the courier and the sun provides real shade.
		for n in [2.0,4.0,7.0,11.0,17.0]:
			if r.height_at(p.x+n*0.64,p.z-n*0.77)>p.y+1.2+n*0.93: return 7
	return -1
