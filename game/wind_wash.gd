extends RefCounted
## Deep, dry side gullies collect sand and sometimes a few prickly pears.
## Low, irregular banks give a climber room to reset their footing. Work
## entirely from this hillside and preserve occupied/bridged samples.
const Hands=preload("res://lan_paths.gd")
const U=Vector3.UP
const H=Vector3(1,0,1)
var candidates=[]
var chosen=[]
var deposits=[]

func _find(r,c):
	var stride=c.stride
	var v=c.heights
	var left=ceili((-83.-c.x0)/c.cell)
	var right=floori((83.-c.x0)/c.cell)
	var edge=[-stride,1-stride,-1,1,stride-1,stride]
	for k in 4:
		if r.walls[k].has("basin_kind") or r.shore():continue
		var front=ceili((r.segment_z[k]+c.z0+4.)/c.cell)
		var end=floori((r.segment_z[k+1]+c.z0-8.)/c.cell)
		var level=r.camps[k].p.y
		var min_depth=10.4 if r.zone==7 else 17.7
		for z in range(front,end):
			for x in range(left,right+1):
				var i=z*stride+x
				var y=v[i]
				if level-y<min_depth or level-y>38.:continue
				# A local drainage point, not an arbitrary patch on the slope.
				if y>=v[i-1] or y>v[i+1] or y>=v[i-stride] or y>v[i+stride]:continue
				if y>v[i-stride+1] or y>v[i+stride-1]:continue
				var p=c._world(x,z)
				if r.roof(p)<y+1.58 or r.upper_floor(p)>y+.11:continue
				var ribs=0
				var lower=0
				for off in edge:
					var h=v[i+off*3]
					if h>y+5.4:ribs+=1
					if h<y-1.7:lower+=1
				if ribs<2 or lower>1:continue
				var shade=1.3 if r.roof(p)<p.y+25. else 0.
				var rank=clampf(level-y,10.,24.)*.26+ribs*.69+shade-absf(p.x)*.039
				# Steep-sided shade merits water, while several entrances to
				# the same wash share a single stand of fruit.
				rank+=minf(1.35,(-p.z-r.segment_z[k])*.023)
				rank-=2.1*smoothstep(24.,33.,level-y)
				candidates.append({"x":x,"z":z,"i":i,"p":p,"part":k,"level":level,"rank":rank})

func _drift(r,c,d):
	# Where an ordinary storm would start at ankle height, collect
	# wind-blown sand in a sloped fan. Avoid the roots of arches.
	if d.level-d.p.y<18.:return
	var tone=sin(d.x*37.133+d.z*3.71+r.terrain_seed%31)
	var raised=d.level-16.26+tone*.67
	var fan=[]
	for z in range(-10,11):
		for x in range(-10,11):
			if d.z+z<1 or d.z+z>=c.last_row-1:continue
			var i=(z+d.z)*c.stride+x+d.x
			if c.fixed[i]:continue
			var base=c.heights[i]
			if base>raised+.84:continue
			var origin=c._world(x+d.x,z+d.z)
			if r._area(-origin.z)!=d.part:continue
			var delta=Vector2(x,z).rotated(tone)
			var distance=Vector2(delta.x*.95,delta.y*1.04).length()
			if distance>10.:continue
			var shift=sin(origin.x*.51+origin.z*.23)*.43+cos(origin.z*.82)*.23
			var cap=raised+shift+.077*(base-raised)
			var h=lerpf(base,cap,1.-smoothstep(6.31,10.,distance))
			if h<base+.1:continue
			var room=true
			# Test shared triangles, including the diagonal. Never close a
			# route beneath a cap even if the altered vertex itself is clear.
			for n in [0,-c.stride,1-c.stride,-1,1,c.stride-1,c.stride]:
				var v=c._world((i+n)%c.stride,(i+n)/c.stride)
				for u in [.0,.42,.8]:
					var q=origin.lerp(v,u)
					if r.roof(q)<q.y+(h-base)+2.8:
						room=false
						break
				if not room:break
			if not room:continue
			fan.append([i,h])
	if fan.is_empty():return
	# Do not dam a gully downstream of a protected or covered bottom.
	var include=false
	for row in fan:
		if row[0]==d.i:include=true
	if not include:return
	for row in fan:c._set_height(row[0],row[1])
	deposits.append({"p":d.p,"height":c.heights[d.i],"cells":fan.size()})

func settle(r,c):
	_find(r,c)
	candidates.sort_custom(func(a,b):return a.rank>b.rank)
	var counts=[0,0,0,0]
	for d in candidates:
		if counts[d.part]>=(11 if r.zone==7 else 5):continue
		var ok=true
		for other in chosen:
			if ((other.p-d.p)*H).length_squared()<15.7**2:
				ok=false
				break
		if not ok:continue
		chosen.append(d)
		counts[d.part]+=1
		if c.heights[d.i]<d.level-18.:_drift(r,c,d)

func _perch(r,p):
	if r.footing(p).y<.765 or r.roof(p)<p.y+2. or r.upper_floor(p)>p.y+.02:return false
	# Ice still drifts with the wind after stopping. Leave boot room
	# in both directions of the gust, even at a grid diagonal.
	if r.zone!=3:return true
	var extent=.73
	for offset in [-extent,extent]:
		var v=r.point(p.x+offset,p.z)
		if absf(v.y-p.y)>.54 or r.footing(v).y<.737 or r.upper_floor(v)>v.y+.02 or r.roof(v)<v.y+1.79:return false
	return true

func _plant(r,c,d):
	var foot=r.point(d.p.x,d.p.z)
	if not _perch(r,foot):
		# Sampling exactly at a corner can pick a steep face. Move both
		# the planting site and the approach to the neighbouring flat facet.
		var calm=Vector3.INF
		for radius in [.43,.78,1.17]:
			for j in 12:
				var x=foot+Vector3.RIGHT.rotated(U,TAU*j/12.+.071)*radius
				var v=r.point(x.x,x.z)
				if absf(v.y-foot.y)>.57 or not _perch(r,v) or not Hands.hands(r,foot,v):continue
				calm=v
				break
			if calm.is_finite():break
		if not calm.is_finite():return false
		foot=calm
	var next=Vector3.INF
	var merit=-INF
	# Choose a hand-accessible spot near the trough, never on the other
	# side of a thin partition. The plant itself must have stable roots.
	for dist in [.42,.73,1.02,1.29,1.47]:
		if r.zone==3 and dist>1.05:continue
		for k in 12:
			var x=foot+Vector3.RIGHT.rotated(U,k*TAU/12.)*dist
			var p=r.point(x.x,x.z)
			var delta=p.y-foot.y
			if delta<-.08 or delta>.99 or r.roof(p)<p.y+1.96 or r.upper_floor(p)>p.y+.03:continue
			var n=r.footing(p)
			if n.y<.737 or not Hands.hands(r,foot,p):continue
			var value=n.y-absf(delta-.34)*1.03+dist*.23
			if value>merit:
				next=p
				merit=value
	if not next.is_finite():return false
	for t in r.tiles:
		if t.item and t.p.distance_squared_to(next)<13.**2:return false
	var item=36 if r.zone==7 else 3
	var id=c._add(r,next,item,d.part,5719+d.i)
	r.tiles[id]["wash"]=true
	c.sheltered.append([id,foot])
	return true

func scatter(r,c):
	var counts=[0,0,0,0]
	var open=chosen.duplicate()
	var orchards=[]
	while not open.is_empty():
		var index=-1
		var best=-INF
		for k in open.size():
			var site=open[k]
			if counts[site.part]>=(4 if r.zone==7 else 1):continue
			var distance=50.
			for other in orchards:
				if other.part!=site.part:continue
				distance=minf(distance,((site.p-other.p)*H).length())
			var value=site.rank+.152*distance
			if value>best:
				best=value
				index=k
		if index<0:break
		var selected=open.pop_at(index)
		if _plant(r,c,selected):
			orchards.append(selected)
			counts[selected.part]+=1
	if not chosen.is_empty():
		r.set_meta("wind_wash",{"deposits":deposits,"sites":chosen,"count":counts})
