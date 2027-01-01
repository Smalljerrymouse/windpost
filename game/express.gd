extends RefCounted
## One optional shared envelope in each of the two middle climbs. The host
## picks a flat patch near existing supplies. No collision shape, pickup or
## random draw is added to the route itself.
const R=preload("res://ridge.gd")
const Ground=preload("res://island_ground.gd")
const RANGE=2.3
const READY=0
const HELD=1
const DELIVERED=2
const PASSED=3
const PRIZES=["guard","meal"]

static func _eligible(r) -> bool:
	return r.stage>=0 and R.is_extended(r.code)

static func _within_area(r,p:Vector3,cp:int) -> bool:
	var row=r.row_of(p.z)
	if row<=cp+1 or row>=cp+r.length-1: return false
	if p.x<r.X0+10. or p.x>r.X0+r.NX*r.CELL-10. or p.y<r.main[cp].p.y-14.0:return false
	if p.distance_to(r.main[cp].p)<10.0 or p.distance_to(r.main[cp+r.length].p)<10.0: return false
	var part=cp/r.length
	if not Ground.usable(r,part,p) or not Ground.clear_of_station(r,part,p,1.):return false
	if r.roof(p)<p.y+2.4 or Ground.normal(r,part,p).y<0.8: return false
	if r.bridge_here(p,row)!=null: return false
	if r.biome==0 and p.y<0.25: return false
	return true

static func _spot(r,t:Dictionary,p:Vector3,cp:int,strict:bool) -> bool:
	var offset=absf(p.x-r.trail_x(p.z))
	if offset<(3.5 if strict else 2.8) or offset>(17.5 if strict else 29.0): return false
	if absf(t.p.y-p.y)>(1.8 if strict else 2.9): return false
	if not _within_area(r,p,cp): return false
	for h in r.hazards:
		if r.tiles[h.id].p.distance_squared_to(p)<42.25:return false
	for axis in [Vector3.FORWARD,Vector3.RIGHT,Vector3.BACK,Vector3.LEFT]:
		var q=p+axis*0.48
		if absf(Ground.height(r,cp/r.length,q.x,q.z)-p.y)>0.43:return false
	# The pickup stays visible and remains independent of the envelope.
	for q in r.tiles:
		if (q.item>0 or q.get("sign",false) or q.kind=="spring") and p.distance_squared_to(q.p)<3.24: return false
	return true

static func _bay(r,cp:int)->Dictionary:
	var part=cp/r.length
	var w=r.walls[part]
	var candidates=[]
	for rock in w.islands:
		if rock.role>1 or rock.get("hot",false) or minf(rock.rx,rock.rz)<3.65:continue
		if not Ground.usable(r,part,rock.p) or not Ground.clear_of_station(r,part,rock.p,1.):continue
		var best=INF
		var tile=-1
		for t in r.tiles:
			if t.item<=0 or t.row<=cp or t.row>=cp+r.length:continue
			var d=rock.p.distance_to(t.p)-(2. if t.item==4 else 0.)
			if d<best:
				best=d
				tile=t.id
		if tile<0:tile=r.get_tile(rock.p)
		var priority=14. if rock.role==1 else 0.
		priority+=minf(rock.rx,rock.rz)-minf(6.,best)*1.5
		priority-=absf(r.row_of(rock.p.z)-cp-r.length*.5)*.41
		candidates.append([priority,rock,tile])
	candidates.sort_custom(func(a,b):return a[0]>b[0] if a[0]!=b[0] else a[1].id<b[1].id)
	for entry in candidates:
		var rock=entry[1]
		for radius in [2.57,2.04,3.55]:
			for i in 12:
				var a=(i+posmod(rock.id+r.terrain_seed,12))*PI/6.
				var p=Ground.point(r,part,rock.p.x+cos(a)*radius,rock.p.z+sin(a)*radius)
				if not _within_area(r,p,cp) or not Ground.fits(r,part,p,.83):continue
				if Ground.island(r,part,p)!=rock.tor:continue
				var clear=true
				for q in r.tiles:
					if (q.item>0 or q.get("sign",false) or q.kind=="spring") and p.distance_squared_to(q.p)<3.24:
						clear=false
						break
				if clear:return {"p":p,"tile":entry[2]}
	return {}

static func _locate(r,cp:int) -> Dictionary:
	if Ground.basin(r,cp/r.length):return _bay(r,cp)
	var candidates=[]
	var middle=cp+r.length/2
	for t in r.tiles:
		if t.row<cp+2 or t.row>cp+r.length-2 or t.item<=0 or t.kind in ["hazard","camp","crack"]: continue
		var offset=absf(t.p.x-r.trail_x(t.p.z))
		if offset>36.0: continue
		var score=absf(offset-9.0)+1.25*absi(t.row-middle)-(8.0 if t.item==4 else 0.0)
		candidates.append([score,t.id])
	candidates.sort_custom(func(a,b): return a[0]<b[0] if a[0]!=b[0] else a[1]<b[1])
	for strict in [true,false]:
		for entry in candidates:
			var t=r.tiles[entry[1]]
			for radius in [4.0,2.7,5.4]:
				for i in 12:
					var angle=(i+posmod(t.id+r.terrain_seed,12))*PI/6.0
					var p=r.point(t.p.x+cos(angle)*radius,t.p.z+sin(angle)*radius)
					if _spot(r,t,p,cp,strict): return {"p":p,"tile":t.id}
	# Very steep custom seeds can have their visible supplies far off-route.
	# Try the shoulders of the trail while keeping the nearest supply ID.
	for delta in [0,-1,1,-2,2,-3,3,-4,4,-5,5,-6,6]:
		var marker=r.main[middle+delta]
		for side in [-1,1]:
			for width in range(4,17,2):
				var p=r.point(r.trail_x(marker.p.z)+side*width,marker.p.z)
				if not _spot(r,{"p":p},p,cp,false): continue
				var tile=marker.id
				var distance=INF
				for candidate in candidates:
					var t=r.tiles[candidate[1]]
					if p.distance_to(t.p)<distance:
						distance=p.distance_to(t.p)
						tile=t.id
				return {"p":p,"tile":tile}
	return {}

static func _valid_location(r,source:Dictionary,cp:int) -> bool:
	var p=source.get("p")
	var tile=source.get("tile")
	if not p is Vector3 or not p.is_finite() or p.length_squared()>1000000: return false
	if not tile is int or tile<0 or tile>=r.tiles.size(): return false
	if absf(Ground.height(r,cp/r.length,p.x,p.z)-p.y)>0.03: return false
	return _within_area(r,p,cp)

static func _state_int(value:Variant,maximum:int=2147483647) -> int:
	return value if value is int and value>=0 and value<=maximum else 0

static func routes(r,saved:Variant,remap:bool=false) -> Array:
	var result=[]
	if not _eligible(r): return result
	for i in 2:
		var cp=r.length*(i+1)
		var end=cp+r.length
		var old={}
		if saved is Array and saved.size()>i and saved[i] is Dictionary and saved[i].get("id")==i:
			old=saved[i]
		var point=old if not remap and _valid_location(r,old,cp) else _locate(r,cp)
		if point.is_empty(): return []
		var prize=PRIZES[posmod(R.visible_code(r.code)+r.stage+i,2)]
		result.append({"id":i,"cp":cp,"to":end,"p":point.p,"tile":point.tile,
			"target":r.main[end].p,"reward":prize,"state":_state_int(old.get("state"),PASSED),
			"picker":_state_int(old.get("picker")),"courier":_state_int(old.get("courier"))})
	return result

static func _walking(j,who:int,actor:Dictionary) -> bool:
	if actor.is_empty() or actor.down or actor.done or actor.get("lost",false): return false
	return actor.g>=0 and actor.s not in ["sit","pulled","rope","jump","glide","fall","slide","climb"] and not j.rides.values().has(who) and not j.rescue.awaiting(who)

static func _can_take(j,letter:Dictionary,who:int,actor:Dictionary) -> bool:
	return letter.state==READY and actor.cp==letter.cp and actor.p.distance_squared_to(letter.p)<=RANGE*RANGE and _walking(j,who,actor) and j._stable(actor)

static func nearby(j) -> int:
	if not j.running or j.express.is_empty() or j.me.lost or j.me.down>0:return -1
	var person=j.my_data()
	for letter in j.express:
		if _can_take(j,letter,j.id,person):return letter.id
	return -1

static func take(j,who:int,d:Dictionary) -> bool:
	var index=d.get("box")
	if not index is int or index<0 or index>=j.express.size():return false
	var current=j.players[who]
	var submitted=d.get("body",current)
	if not _walking(j,who,current) or not _can_take(j,j.express[index],who,submitted):
		return j._reject(who,d,"请在黄色邮筒旁站稳，或查看队伍的递送进度")
	j._broadcast(who,"express",{"box":index,"state":HELD})
	return true

static func _deliver(j,letter:Dictionary,who:int):
	var effects={}
	# Include admitted players even if their first movement update has not
	# arrived. Later joiners see the completed box without receiving a second
	# payout. The normal private receipt queue covers interrupted clients.
	for seat in [1]+j.ledger.tickets.keys():
		effects[seat]={"item":0,"delta":0,"credit":"express","zone":j.r.zone,
			"level":j.r.stage,"box":letter.id,"reward":letter.reward}
	j._broadcast(who,"express",{"box":letter.id,"state":DELIVERED},effects)

static func check_arrivals(j):
	if j.id!=1 or j.express.is_empty():return
	for letter in j.express:
		if letter.state>=DELIVERED:continue
		var through=j.players.size()==1+j.lan.peers().size()
		for who in j.players:
			var person=j.players[who]
			if person.cp<letter.to or (person.cp==letter.to and letter.state==HELD):through=false
			if letter.state!=HELD or person.cp!=letter.to or person.g!=j.r.main[letter.to].id:continue
			if not _walking(j,who,person) or not j._stable(person):continue
			if person.p.distance_squared_to(letter.target)>5.6*5.6:continue
			_deliver(j,letter,who)
			through=false
			break
		if through:j._broadcast(1,"express",{"box":letter.id,"state":PASSED})

static func apply_event(j,d:Dictionary) -> bool:
	var index=d.get("box")
	var next=d.get("state")
	if not index is int or index<0 or index>=j.express.size() or next not in [HELD,DELIVERED,PASSED]: return false
	var letter=j.express[index]
	if letter.state>=next:return false
	if next==DELIVERED and letter.state!=HELD:return false
	letter.state=next
	if next==HELD:
		letter.picker=d.actor
		j.detail.emit(j.player_name(d.actor)+" 取到急件 · 下一营地交件")
		j.sound.emit("pickup")
	elif next==DELIVERED:
		letter.courier=d.actor
		j.detail.emit("急件送达 · "+("气候防护 45 秒" if letter.reward=="guard" else "全队饱腹 +25"))
		j.sound.emit("stamp")
	if next!=DELIVERED and j.id==1:j.persist()
	j.refresh.emit()
	return true

static func valid_credit(op:Dictionary) -> bool:
	return op.item==0 and op.delta==0 and op.get("reward") in PRIZES and op.get("box") in [0,1] and op.get("zone") is int and op.zone>=0 and op.zone<R.ZONES.size() and op.get("level") is int and op.level>=0

static func credit(book,op:Dictionary,subject,level:int):
	book.mark("express")
	book.mark("express"+str(op.zone))
	if op.level!=level: return
	if op.reward=="guard":
		var previous=subject.get("climate_guard",0.0) if subject is Dictionary else subject.climate_guard
		subject.climate_guard=previous+45.0
	else:
		var before=subject.get("food",100.0) if subject is Dictionary else subject.food
		subject.food=minf(100.0,before+25.0)
