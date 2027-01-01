extends RefCounted
## Private host receipts. Client IDs change on reconnect. A randomly assigned
## voyage ticket allows an interrupted delivery to finish exactly once on that
## voyage, without using a nickname, the permanent player ID or device data.
var serial: int = 0
var tickets: Dictionary = {}
var bags: Dictionary = {}
var pending: Dictionary = {}
var settled: Dictionary = {}
# Keep a bounded tail of acknowledged handovers. A guest may recover the
# previous disk generation after a phone crash or a damaged newest copy.
const RECENT_SEATS=16
const RECENT_PER_SEAT=12
var recent: Dictionary = {}
# A short private tail per voyage seat covers the interval between a host
# decision and the affected phone persisting its new state. Only the owner
# of that seat receives its tail after reconnecting.
var rescues: Dictionary = {}

func reset(saved: Dictionary = {}) -> void:
	serial = maxi(0, int(saved.get("serial",0)))
	tickets.clear()
	bags.clear()
	settled.clear()
	pending = saved.get("pending",{}).duplicate(true)
	recent = saved.get("recent",{}).duplicate(true)
	rescues.clear()
	if saved.get("rescues") is Dictionary:
		for key in saved.rescues:
			if key is String and key.length()==32 and saved.rescues[key] is Array:
				rescues[key]=saved.rescues[key].slice(-4).duplicate(true)
			if rescues.size()>=RECENT_SEATS: break

func save() -> Dictionary:
	return {"serial":serial,"pending":pending.duplicate(true),"recent":recent.duplicate(true),"rescues":rescues.duplicate(true)}

func keep_rescue(id:int,order:Dictionary) -> void:
	if not tickets.has(id): return
	var key=tickets[id]
	var tail=rescues.get(key,[])
	tail.append(order.duplicate())
	while tail.size()>4: tail.pop_front()
	rescues.erase(key)
	rescues[key]=tail
	if rescues.size()>RECENT_SEATS: rescues.erase(rescues.keys().front())

func rescue_inbox(id:int,level:int) -> Array:
	var result=[]
	for entry in rescues.get(tickets.get(id,""),[]):
		if entry is Dictionary and entry.get("level")==level: result.append(entry)
	return result

func bind(id: int, ticket: String) -> String:
	if tickets.has(id): return tickets[id]
	if ticket.length()!=32 or not ticket.is_valid_hex_number(false) or tickets.values().has(ticket):
		ticket = Crypto.new().generate_random_bytes(16).hex_encode()
	tickets[id] = ticket
	return ticket

func unbind(id: int) -> void:
	tickets.erase(id)
	bags.erase(id)
	settled.erase(id)

func inbox(id: int) -> Array:
	return pending.get(tickets.get(id,""),[])

func replay(id: int, after: int) -> Array:
	var out=[]
	var key=tickets.get(id,"")
	for op in recent.get(key,[]):
		if op.n>after: out.append(op)
	for op in inbox(id):
		if op.n>after: out.append(op)
	return out

func _remember(key: String, op: Dictionary) -> void:
	var tail=recent.get(key,[])
	if tail.is_empty() or tail.back().n<op.n: tail.append(op)
	while tail.size()>RECENT_PER_SEAT: tail.pop_front()
	recent.erase(key)
	recent[key]=tail
	if recent.size()>RECENT_SEATS: recent.erase(recent.keys().front())

static func pack(contents: Dictionary, size: int) -> PackedByteArray:
	var bag = PackedByteArray()
	bag.resize(size)
	for item in contents:
		if item is int and item>0 and item<size:
			bag[item] = clampi(int(contents[item]),0,99)
	return bag

func observe(id: int, bag: Variant, ack: Variant, count: int) -> void:
	if not tickets.has(id) or not bag is PackedByteArray or bag.size()!=count: return
	if not ack is int or ack<settled.get(id,0) or ack>serial: return
	var key = tickets[id]
	var queue = pending.get(key,[])
	while not queue.is_empty() and queue.front().n<=ack:
		_remember(key,queue.pop_front())
	if queue.is_empty(): pending.erase(key)
	settled[id]=ack
	# An old movement snapshot must not reset inventory already reserved by
	# a newer reliable action, e.g. two simultaneous gifts to one player.
	if queue.is_empty():
		bags[id] = bag

func qty(id: int, item: int) -> int:
	if not bags.has(id) or item<0 or item>=bags[id].size(): return -1
	return bags[id][item]

func record(effects: Dictionary) -> void:
	if effects.is_empty(): return
	serial+=1
	for id in effects:
		var op=effects[id]
		op["n"]=serial
		if id==1 or not tickets.has(id): continue
		var key=tickets[id]
		if not pending.has(key): pending[key]=[]
		pending[key].append(op.duplicate())
		if op.item>0 and bags.has(id):
			bags[id][op.item]=clampi(bags[id][op.item]+op.delta,0,99)
