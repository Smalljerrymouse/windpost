extends RefCounted
## Optional finds. A windward cap can carry a fruit or resin and a dry
## mouth can collect lost equipment. Inspect the finished solids, never
## insert rock to support an item or add a hint to the route.
const H=Vector3(1.,0.,1.)
const Paths=preload("res://lan_paths.gd")
const OPEN=[[17,33],[21,37],[21,26],[42,38],[29,41],[47,46],[33,34],[36,37],[39,41],[38,46],[48,47]]
const LEE=[[2,20],[20,2],[20,25],[27,20],[2,3],[3,2],[20,2],[17,34],[25,3],[17,42],[3,2]]
const FOOT=[Vector3(.33,0,0),Vector3(-.33,0,0),Vector3(0,0,.33),Vector3(0,0,-.33)]
static func _shelf(r,p:Vector3,inside:bool)->bool:
	if r.footing(p).y<.8 or not Paths.footing(r,p):return false
	if r.shore() and p.y<=r.sea_level(0.)+.9:return false
	var gap=r.roof(p)-p.y
	if inside:
		if gap<2.04 or gap>8.5:return false
	elif gap<9000.:return false
	var roofs=0
	for v in FOOT:
		var q=p+v
		var y=maxf(r.height_at(q.x,q.z),r.upper_floor(q))
		if absf(p.y-y)>.34:return false
		q.y=y
		var ceiling=r.roof(q)-y
		if ceiling<1.78 or r.footing(q).y<.68:return false
		if ceiling<10.5:roofs+=1
	if inside and roofs<3:return false
	for c in r.camps:
		if p.distance_squared_to(c.p)<15.*15.:return false
	for t in r.tiles:
		if t.item and p.distance_squared_to(t.p)<9.5*9.5:return false
	for a in r.get_meta("risk_sites",[]):
		if a.p.distance_squared_to(p)<4.*4.:return false
	return Paths.pickup(r,p,p)

static func place(r):
	if not r.has_meta("drift") or r.has_meta("drift_finds"):return
	var data=r.get_meta("drift")
	var ids=[]
	var count=data.recipe.size()
	var random=RandomNumberGenerator.new()
	random.seed=r.terrain_seed*183091+1743
	var visited={}
	var options=(range(count))
	# Shuffle the candidates with a dedicated stream. Taking a pickup or
	# rerolling a crate cannot move the next rock or change the geometry.
	for i in range(count-1,0,-1):
		var k=random.randi_range(0,i)
		var tmp=options[i]
		options[i]=options[k]
		options[k]=tmp
	for inside in [true,false]:
		for index in options:
			var t=r.tors.list[data.first+index]
			var part=data.recipe[index][7]
			if visited.has(part) or t.bound<2.34 or absf(t.center.x-r.camps[part].p.x)>39.:continue
			var pos=t.top[0]
			if inside:
				# Under an outer edge at standing height, in sight of open air.
				var i=random.randi_range(0,t.edge.size()-1)
				var lip=t.bottom[t.edge[i]].lerp(t.bottom[t.edge[i-1]],.51)
				var dir=((lip-t.center)*H).normalized()
				var foot=lip-dir*.54
				pos=r.point(foot.x,foot.z)
				if lip.y-pos.y<1.84 or lip.y-pos.y>9.:continue
				var outside=lip+dir*1.02
				outside.y=pos.y+1.31
				if r.roof(outside)<9000. or not Paths.line(r,outside,pos+Vector3.UP*.58):continue
			elif pos.y-r.height_at(pos.x,pos.z)<2.6 or r.tors.underfoot(pos)!=t:continue
			if not _shelf(r,pos,inside):continue
			var id=r.tiles.size()
			var bag=(LEE if inside else OPEN)[r.zone]
			var item=bag[random.randi_range(0,bag.size()-1)]
			r.tiles.append({"id":id,"p":pos,"rx":1.18,"rz":1.18,"row":r.row_of(pos.z),
				"lane":3,"kind":"shelf","item":item,"phase":0.,"seed":r.terrain_seed+9131+index,
				"sign":false,"bridge":false,"in_lee":inside})
			ids.append(id)
			visited[part]=true
			break
	r.set_meta("drift_finds",ids)
	if not ids.is_empty():r._rebuild_cache()
