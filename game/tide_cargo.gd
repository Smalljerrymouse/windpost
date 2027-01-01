extends RefCounted
## Promote a real, optional supply on two stretches with no express letter.
## The contents of both sides are fixed by the sailing, even across a restore.
## This leaves supply counts, the collision map and stamp IDs unchanged.
const R=preload("res://ridge.gd")
const Items=preload("res://item_routes.gd")
const Paths=preload("res://lan_paths.gd")
const RANGE=2.65
const KNOWN_TIME=22.
const REGION=[
	[17,18,20,33,34,57,23,3], [36,37,38,49,20,21,61,17],
	[34,25,26,41,53,59,3,15], [27,43,44,54,58,20,11,6],
	[29,24,46,47,62,10,22,14], [30,32,47,48,56,63,60,16],
	[17,33,35,50,57,64,23,12], [36,37,38,49,52,60,17,21],
	[39,40,41,25,53,59,26,8], [45,46,49,60,64,28,32,47],
	[47,48,56,60,62,63,22,10]]
var crates={}
var opened={}
var returned={}
var insight=-1.

static func _cargo(r,t)->int:
	var z=clampi(r.zone,0,10)
	var n=posmod(r.terrain_seed*17411+t.id*93971+r.code*139+r.stage*1823,1073741823)
	var bin=REGION[z] if n%10<7 else (Items.KITCHEN[z] if n%10<9 else Items.SPECIAL[z])
	var idx=(n/11)%bin.size()
	for i in bin.size():
		var choice=bin[(idx+i)%bin.size()]
		if choice!=t.item:return choice
	return 1 if t.item!=1 else 17

static func select(r)->Dictionary:
	if r.stage<0 or not r.voyage_live:return {}
	var picked={}
	var scores=[-INF,-INF,-INF,-INF]
	var best=[-1,-1,-1,-1]
	for t in r.tiles:
		if t.item<=0 or t.item==4 or t.kind in ["camp","spring","hazard","crack","ledge"] or t.get("sign",false):continue
		var cp=r.row_of(t.p.z)
		var leg=cp/r.length
		if leg!=0 and leg!=3 or cp%r.length<1 or cp%r.length>r.length-2:continue
		if leg==0 and r.biome==0 and (t.p.z> -18. or t.p.y<0.0):continue
		var distance=r.main[leg*r.length].p.distance_to(t.p)
		if distance<10. or r.main[(leg+1)*r.length].p.distance_to(t.p)<9.:continue
		if r.bridge_here(t.p,cp)!=null or not Paths.footing(r,t.p) or r.footing(t.p).y<.752:continue
		var busy=false
		for h in r.hazards:
			if r.tiles[h.id].p.distance_squared_to(t.p)<19.:
				busy=true
				break
		if busy:continue
		# Use quantised scoring so the same precomputed chart wins on phones.
		var offset=roundi(absf(t.p.x-r.trail_x(t.p.z)))
		var score=70-absi(offset-9)*2-absi(roundi(distance)-(39 if leg==0 else 76))
		if t.lane==0:score-=29
		if t.kind=="cache":score+=12
		if score>scores[leg]:
			best[leg]=t.id
			scores[leg]=score
	for index in best:
		if index>=0:picked[index]=_cargo(r,r.tiles[index])
	return picked

func setup(j,save:Variant):
	crates=select(j.r)
	if save is Dictionary and save.size()<=2 and save.size()>0:
		var copy={}
		for t in save:
			if not t is int or t<0 or t>=j.r.tiles.size() or not save[t] is int or save[t]<=0 or save[t]>=R.ITEMS.size() or save[t]==4:continue
			if j.r.tiles[t].item>0 and j.r.tiles[t].item!=4:copy[t]=save[t]
		if copy.size()==save.size():crates=copy
	if not j.aboard:j.r.sealed_pickups=crates

func nearby(j)->int:
	if j.aboard or not j.running or j.me.carried_by or j.me.down>0 or j.me.lost or j.me.did_finish:return -1
	for tile in crates:
		if j.taken.has(tile):continue
		var t=j.r.tiles[tile]
		if t.p.distance_squared_to(j.me.p)>RANGE*RANGE:continue
		if Paths.hands(j.r,j.me.p,t.p):return tile
	return -1

func can_send(j,who:int,other:int)->bool:
	if not j.players.has(who) or not j.players.has(other):return false
	var recipient=j.players[other]
	if recipient.down or recipient.done or recipient.get("lost",false):return false
	if who==other:return true
	var p=j.me.p if who==j.id else j.players[who].p
	var q=j.me.p if other==j.id else recipient.p
	return j._within_reach(p,q) and not j.cables.busy(other) and not j.rescue.awaiting(other)

func unpack(j,who:int,d:Dictionary)->bool:
	var tile=d.get("tile",-1)
	var other=d.get("target",who)
	if not tile is int or not crates.has(tile) or j.taken.has(tile):return j._reject(who,d,"这只箱子已经拆过了")
	var a=j.players[who]
	var t=j.r.tiles[tile]
	if a.done or a.down or j.rides.values().has(who) or a.p.distance_to(t.p)>RANGE or not Paths.hands(j.r,a.p,t.p):return j._reject(who,d,"走到双封箱旁边再拆封")
	if not other is int or not can_send(j,who,other):return j._reject(who,d,"收件人走远了，再选一次")
	if not d.get("hidden") is bool:return j._reject(who,d,"选一边打开")
	var item=crates[tile] if d.hidden else t.item
	if j._qty(other,item) not in range(0,99):return j._reject(who,d,"无法装入，换位收件人再试")
	var packet={"tile":tile,"target":other,"hidden":d.hidden}
	j._broadcast(who,"unseal",packet,{other:j._op(item,1)})
	return true

func receive(j,d:Dictionary)->bool:
	if not d.get("tile") is int or not crates.has(d.tile) or j.taken.has(d.tile):return false
	if not d.get("target") is int or not d.get("hidden") is bool:return false
	var item=crates[d.tile] if d.hidden else j.r.tiles[d.tile].item
	var op=d.get("effects",{}).get(j.id)
	if d.target==j.id and (not op is Dictionary or op.item!=item or op.delta!=1):return false
	j.taken[d.tile]=d.target
	opened[d.tile]=d.hidden
	returned[d.tile]=item
	var name="你" if d.target==j.id else j.player_name(d.target)
	j.detail.emit(name+"收到了"+R.ITEMS[item])
	j.sound.emit("parcel")
	j.refresh.emit()
	return true

func clue(j,tile:int)->String:
	if not crates.has(tile):return ""
	var item=crates[tile]
	if insight>j.clock:return R.ITEMS[item]
	if "gull" not in j.pouch.slots or not j.pouch.nearby(j,j.id):return "封蜡完好"
	if item in Items.GROUP:return "里面有一大包"
	if Items.is_healing(item):return "有药草气味"
	if Items.is_food(item):return "闻着能吃"
	if item in Items.FLIGHT:return "有风的声音"
	return "硬物在晃动"