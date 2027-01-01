extends RefCounted
## Carry only proof of completed legs into the next handoff. A current leg
## is always reconstructed from the signed receipts, never from this list.
const Post=preload("res://post_route.gd")
const R=preload("res://ridge.gd")

# Pre-basket ledgers only had bits 0..2. Do not interpret a damaged
# legacy value as a delivery of a new kind of mail.
const VERSION=2

static func restore(j,data:Variant,version:Variant=null)->Dictionary:
	return _history(j.r.code,j.r.stage,data,version)

static func _history(code:int,stage:int,data:Variant,version:Variant)->Dictionary:
	var mask_limit=15 if version is int and version==VERSION else 7
	var prior={}
	var first=stage-stage%R.leg_count(code)
	if not data is Dictionary:return prior
	for i in range(first,stage):
		var region=R.zone_at(code,i)
		var mask=data.get(region,0)
		if mask is int and mask>0 and mask<=mask_limit:prior[region]=mask
	return prior

# Use the guest's own checkpoint, even when the host has crossed several
# legs. Reconstruct proof only. Never deliver items or mark a badge here.
static func missed_handoff(code:int,stage:int,personal:Dictionary,length:int)->Dictionary:
	var prior=_history(code,stage,personal.get("lineage"),personal.get("lineage_version"))
	var zone=R.zone_at(code,stage)
	var orders=Post.order_sheet(code,stage,zone)
	var camp=clampi(int(personal.pilot.get("cp",0))/length,0,4)
	var rows=Post.signed_rows(personal.get("dispatch"),camp,orders)
	return _include(prior,zone,rows,orders,camp)

static func advance(j)->Dictionary:
	var orders=[]
	for part in 4:orders.append(j.dispatch.offers(part))
	return _include(j.lineage.duplicate(),j.r.zone,j.dispatch.receipts,orders,int(j.me.cp/j.r.length))

static func _include(proof:Dictionary,zone:int,rows:Dictionary,orders:Array,camp:int)->Dictionary:
	var mask=0
	for part in mini(4,camp):
		var row=rows.get(part)
		if not row is Array or row.size()!=2 or not row[0] is int or not row[1] is int:continue
		if row[1]>=70 and row[1]<=100 and orders[part].has(row[0]):
			mask|=1<<(row[0]-1)
	if mask:proof[zone]=mask
	return proof
