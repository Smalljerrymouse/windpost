extends RefCounted
## The bottom of a crossing basin is real geometry, but never a place to
## put an objective. Only surfaces reachable by the two charted paths count.
static func basin(r,part:int)->bool:
	return part>=0 and part<r.walls.size() and r.walls[part].has("basin_kind")

static func height(r,part:int,x:float,z:float)->float:
	if not basin(r,part):return r.height_at(x,z)
	if r.tors==null:return -10000.
	var y=r.tors.highest(x,z)
	if y< -9000. or y<r.height_at(x,z)-.01:return -10000.
	return y

static func point(r,part:int,x:float,z:float)->Vector3:
	return Vector3(x,height(r,part,x,z),z)

static func normal(r,part:int,p:Vector3)->Vector3:
	return r.footing(p) if basin(r,part) else r.normal_at(p.x,p.z)

static func clear_of_station(r,part:int,p:Vector3,pad:float)->bool:
	if not basin(r,part):return true
	var cable=r.walls[part].get("mail_cable",{})
	if cable.is_empty():return true
	var d=pow(3.6+pad,2)
	return p.distance_squared_to(cable.a)>d and p.distance_squared_to(cable.b)>d

static func island(r,part:int,p:Vector3)->int:
	if not basin(r,part) or r.tors==null or p.y< -9000.:return -1
	var under=r.tors.underfoot(p)
	if under==null:return -1
	var idx=under.idx
	var w=r.walls[part]
	if r.crossings!=null:
		var key=r.crossings.by_index.get(idx,[])
		if not key.is_empty() and key[0]==part:
			return idx if w.islands[key[1]].role<2 else -1
	else:
		for rock in w.islands:
			if rock.role<2 and rock.get("tor",-1)==idx:return idx
	return -1

static func usable(r,part:int,p:Vector3)->bool:
	if not basin(r,part):return true
	if island(r,part,p)<0:return false
	if r.crossings!=null and not r.crossings.stable(r,p):return false
	return absf(height(r,part,p.x,p.z)-p.y)<.04

static func fits(r,part:int,p:Vector3,rad:float,n:int=12)->bool:
	var id=island(r,part,p)
	if id<0:return false
	for i in n:
		var angle=TAU*i/n
		var q=point(r,part,p.x+rad*cos(angle),p.z+rad*sin(angle))
		if absf(q.y-p.y)>.47 or island(r,part,q)!=id or r.footing(q).y<.72:return false
	return true
