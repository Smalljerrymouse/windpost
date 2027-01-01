extends RefCounted
## Extended voyages only. Keep inventory, locker and reward IDs compatible with
## existing saves. The host and each returning peer pack their own provisions.
const R=preload("res://ridge.gd")
const Store=preload("res://inventory_store.gd")
const LIGHT=16
const REPACK=24
const LOCKER_LIMIT=999999

# A local answer to each landscape, then alternatives for a different forecast.
const LOCAL=[
	[17,20,34,8], [20,21,38,8], [25,20,41,3], [43,6,20,27],
	[29,24,22,21], [46,21,24,43], [20,17,8,34], [34,17,38,28],
	[41,25,20,8], [49,8,17,20], [48,22,29,21]]
const WEATHER={
	1:[22,21,8], 2:[20,21,8], 3:[29,24,21], 5:[43,6,27],
	6:[34,17,28], 7:[41,25,3], 8:[49,22,17], 9:[48,22,21]}

static func at_camp(p,loose:Dictionary={}):
	# Count deposited spares too. A climber can leave their rope in the locker
	# deliberately, or bring it back at any camp, without creating extra stock.
	var smith=3 in p.perks
	var missing=(3 if smith else 2)-Store.count(p,2)-loose.get(2,0)
	if missing>0: p.add(2,mini(missing,2 if smith else 1))
	if p.elevation_rank<6 and Store.count(p,1)+loose.get(1,0)<2: p.add(1)

static func prepare(mem:Dictionary,p,quick:int,mode:int,kit_weight:int=0):
	# Use a detached pilot. A cancelled host save must leave the live bag intact.
	p.kit_weight=clampi(kit_weight,0,4)
	p.locker=mem.get("locker",{})
	for key in mem.pack:
		var item=int(key)
		if item>0 and item<R.ITEMS.size() and item!=4:
			p.pack[item]=clampi(int(mem.pack[key]),0,99)
	p._mass()
	var moved=0
	for item in p.pack.keys():
		var extra=mini(p.count(item)-4,LOCKER_LIMIT-int(p.locker.get(item,0)))
		if extra>0 and Store.transfer(p,item,extra): moved+=extra
	# Two staples remain guaranteed on leaving for a new region. Withdraw
	# existing stock before filling the shortfall, even after a guest reconnect.
	for item in [1,2]:
		var shortfall=2-p.count(item)
		if shortfall<=0: continue
		var withdraw=mini(shortfall,int(p.locker.get(item,0)))
		if withdraw>0: Store.transfer(p,item,-withdraw)
		if p.count(item)<2: p.add(item,2-p.count(item))
	if mode!=0 and p.base_mass+p.kit_weight>REPACK:
		if quick<=0 or quick>=R.ITEMS.size() or quick==4: quick=1
		moved+=Store.light_pack(p,quick)
	mem.pack=p.pack
	mem.locker=p.locker
	# Only for reporting the committed handoff. Not in Pilot.SAVE_FIELDS.
	if moved>0: mem.leg_stored=moved
	else: mem.erase("leg_stored")

static func notify_transfer(j,personal:Dictionary):
	var moved=personal.get("pilot",{}).get("leg_stored",0)
	if moved>0: j.notice.emit("换段已寄存 %d 件，可在营地取回"%moved)

static func _least(p,candidates:Array,offers:Array)->int:
	var best=0
	var minimum=LOCKER_LIMIT+100
	for item in candidates:
		if offers.has(-item): continue
		var n=Store.count(p,item)
		if n<minimum:
			minimum=n
			best=item
	return best

static func fill(j,options:Array,row:int):
	var r=j.r
	var p=j.me
	var weather=r.forecast if row>r.length else r.weather
	var local=WEATHER.get(weather,[]) + LOCAL[r.zone]
	var team=false
	var hurt=false
	for other in j.players:
		if other==j.id: continue
		team=true
		if j.players[other].get("hp",0)>0: hurt=true
	var support=[37,35,21,7]
	if team:
		support=[59,57,58] if hurt else ([58,57,59] if weather==5 or r.zone==3 else [57,59,58])
	elif p.hp>0 or p.poison>0. or p.bloom>30.:
		support=[3,26,36,14]
	elif p.base_mass+p.kit_weight>LIGHT and p.mode!=0:
		support=[19,38,35,7]
	# The last card is recovery gear. Prefer what is missing, and avoid handing
	# out the same item twice in the same offer or a redundant active shield.
	var rescue=[16,9] if p.shield or row>r.length else [9,16]
	for pool in [local,support,rescue]:
		if options.size()>=3: break
		options.append(-_least(p,pool,options))

static func quantity(code:int,options:Array)->int:
	# The old filler always began with -15, including mixed perk/item cards.
	# Honor pending two-piece rewards from old saves. New pools exclude 15.
	return 2 if not R.is_extended(code) or options.has(-15) else 1

static func goes_to_locker(p,item:int,amount:int)->bool:
	var full=p.count(item)+amount>99
	if full: return true
	return amount==1 and p.mode!=0 and p.base_mass+p.kit_weight+R.MASS[item]>LIGHT and int(p.locker.get(item,0))<LOCKER_LIMIT

static func deliver(j,item:int)->bool:
	var n=quantity(j.r.code,j.reward)
	var p=j.me
	if goes_to_locker(p,item,n):
		var box=p.locker.duplicate()
		var qty=int(box.get(item,0))+n
		if qty>LOCKER_LIMIT:
			j.notice.emit("这种补给已满，换一件吧")
			return false
		box[item]=qty
		p.locker=box
		j.notice.emit("已寄存 "+R.ITEMS[item]+" × "+str(n)+"，可在营地取回")
	else:
		p.add(item,n)
		j.detail.emit("获得 "+R.ITEMS[item]+" × "+str(n))
	return true
