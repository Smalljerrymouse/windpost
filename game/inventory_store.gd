extends RefCounted
# A private mailbox follows its owner between camps on this voyage. The
# network only transfers items in the backpack, never its stored inventory.
const R=preload("res://ridge.gd")

static func clean(value:Variant)->Dictionary:
	var result={}
	if value is Dictionary:
		for key in value:
			if not str(key).is_valid_int() or not (value[key] is int or value[key] is float): continue
			var id=int(key)
			if id>0 and id<R.ITEMS.size() and id!=4 and value[key]>0:
				result[id]=clampi(int(value[key]),1,999999)
	return result

static func overflow(mem:Dictionary):
	var box=clean(mem.get("locker",{}))
	for key in mem.pack:
		var id=int(key)
		var extra=mini(int(mem.pack[key])-4,999999-int(box.get(id,0)))
		if extra>0:
			box[id]=int(box.get(id,0))+extra
			# Keep any excess that could not fit in the locker.
			mem.pack[key]=int(mem.pack[key])-extra
	mem.locker=box

static func count(p,id:int)->int:
	return p.count(id)+int(p.locker.get(id,0))

# Always spend carried supplies first to keep the pack light. Journey.cook
# validates every ingredient and the output slot before committing the batch.
static func consume(p,cost:Dictionary):
	var box=p.locker.duplicate()
	for id in cost:
		var held=mini(p.count(id),cost[id])
		var rest=int(cost[id])-held
		if held>0: p.add(id,-held)
		if rest>0:
			box[id]-=rest
			if box[id]==0: box.erase(id)
	p.locker=box

static func transfer(p,id:int,amount:int)->bool:
	# Positive deposits, negative retrieves. Reject stale taps and never clamp
	# the outgoing stack independently from the incoming one.
	if id<=0 or id>=R.ITEMS.size() or id==4 or amount==0: return false
	var next=p.count(id)-amount
	var stored=int(p.locker.get(id,0))+amount
	if next<0 or next>99 or stored<0 or stored>999999: return false
	var box=p.locker.duplicate()
	if stored==0: box.erase(id)
	else: box[id]=stored
	p.add(id,-amount)
	p.locker=box
	return true

# A voluntary sweep keeps quick use, two pitons, two berries, first aid,
# then a variety of safety equipment. Never automatically refills from storage.
static func light_pack(p,quick:int)->int:
	if p.base_mass+p.kit_weight<=16: return 0
	var room=16-p.kit_weight
	var keep={}
	var priority=[quick,1,2,1,2,15,3,quick,60,9,12,63,23,7,10,8,61,11,14,57,22,25]
	for id in p.pack:
		if not priority.has(id): priority.append(id)
	for id in priority:
		if p.count(id)>int(keep.get(id,0)) and room>=R.MASS[id]:
			keep[id]=int(keep.get(id,0))+1
			room-=R.MASS[id]
	var moved=0
	for id in p.pack.keys():
		var amount=p.count(id)-int(keep.get(id,0))
		if amount>0 and transfer(p,id,amount): moved+=amount
	return moved
