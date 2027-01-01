extends RefCounted
## Solo contracts follow camp indices, never procedural tile IDs. They share
## neither the express marker ledger nor multiplayer inventory.
const R=preload("res://ridge.gd")
const Nest=preload("res://nest_mail.gd")
const Kit=preload("res://post_kit.gd")
const Store=preload("res://inventory_store.gd")
const Supply=preload("res://leg_supply.gd")
const Sites=preload("res://risk_site.gd")
const Arrival=preload("res://tide_arrival.gd")
enum { EMPTY, PLAN, ICE, CHIME, NEST }
const TITLES=["","蓝晒图纸","雪窖冰芯","玻璃风铃","云燕邮篮"]
const LOAD=[0,4,6,5,6]
# A reply comes from the last recipient who could use the contents.
# It occupies the existing end-of-leg sign-off, never a modal on the wall.
const REPLIES=[
	["修船匠","照着你送来的图，我把小船的肋骨弯好了。","冰芯垫在鱼篓底下，小鱼能活着回海里了。","风铃挂在船坞口。听见响，我就知道潮回来了。"],
	["采蜜人","图上画的蜂箱有扇小窗。我能看见蜂王了！","蜂蜡凉下来，今晚能给每座帐篷分一根蜡烛。","风铃一响，蜜蜂都跟着哼。你听过合唱吗？"],
	["守雨人","接雨槽搭好了。今晚的雨，一滴也不想漏。","雨样冻住了，等天晴我就带它下山。","屋檐有了两种声音。下雨一种，等雨一种。"],
	["观鲸员","望远镜的支架装好了，刚看见第一头小鲸。","我把冰芯放回雪窖。里面藏着去年的冬天。","风铃挂在门外，雪再大也能听到家的方向。"],
	["掌灯人","新灯罩刚折好，影子像只飞起来的鸟。","灯房的药箱又凉了，谢你一路护着它。","我把铃挂在灯下。现在闭着眼也找得到灯。"],
	["山顶邮局","新邮筒按你的图做好了。第一封寄给你。","冰芯留住了山顶的雪。我捏了一只小奶蛙。","最后一班风到了，它替你把铃摇得好响。"],
	["守塔人","图纸上的透镜装好了，光能照到湾外了。","冰芯在值班室里。今天终于有冰镇椰青了！","灯塔起雾时，船上的人也能听见我们了。"],
	["打井人","照图修好的井架，第一桶水就甜得很。","冰芯放进陶罐，井水凉得叫人舍不得喝完。","风把铃吹响了。驼队正顺着铃声往井边走。"],
	["育菇人","育苗棚搭好了，小伞们再也不怕暴雨了。","菌种还凉着。等它长大，请你来喝汤。","一响就抖落一圈孢子，像下了一场金色的雪。"],
	["窑工","通风口照图挪了半尺，炉火稳多了。","送来的冰芯还没化，大家排着队来摸。","风铃一响，我就知道谷里的风要换向了。"],
	["听风员","我按图装好风向标，它正指着你来的山口。","云里的水留住了，等孩子们来看一朵冻住的云。","雷声停了两秒。我听清了你送来的铃。"]]
# First and second commissions alternate on the way up. Offers have their
# own seed so opening the mailbag cannot reroll the surrounding world.
const RISK=[PLAN,CHIME,PLAN,CHIME,CHIME,ICE,PLAN,ICE,PLAN,ICE,CHIME]
const THANKS=[
	[20,8,10],[38,21,8],[20,25,8],[11,43,27],[29,8,22],
	[10,21,8],[8,10,22],[34,49,38],[25,41,8],[8,49,10],[8,22,10]]
var positions=[]
var origin=-1
var integrity=100.
var bait=preload("res://trail_toss.gd").new()
var wrap=0.
var cooldown=0.
var ready=false
var strain=0.
var receipts={}
var _orders=[]
var _zone=0
var _active=EMPTY
var _kit=0
var _returned={}
var _last_fold=Vector3.INF
var _rest=0.
var _impact=0.
var nest=Nest.new()
var cast=preload("res://post_cast.gd").new()

func title(kind:int)->String:
	return TITLES[kind] if kind>=PLAN and kind<=NEST else ""

func mass(kind:int)->int:
	if kind==NEST and nest.live():return Kit.mass(_kit,2)
	return Kit.mass(_kit,LOAD[kind]) if kind>=PLAN and kind<=NEST else 0

func prize(kind:int)->int:
	if kind==NEST:return 22 if nest.live() else 10
	return THANKS[_zone][kind-1] if kind>=PLAN and kind<=CHIME else 0

func active_kind()->int:
	return _active

func offers(index:int)->Array:
	return _orders[index].duplicate() if index>=0 and index<_orders.size() else []

func finished(index:int)->bool:
	return receipts.has(index)

func latest_reply()->int:
	for i in range(3,-1,-1):
		if finished(i) and receipts[i][1]>0:return i
	return -1

func reply_at(i:int)->String:
	if i<0 or i>=4 or not finished(i) or receipts[i][1]<=0:return ""
	var note=REPLIES[_zone]
	if receipts[i][1]<70:return note[0]+"「外包装磕坏了。东西还能用，给你捎了些食材。」"
	if receipts[i][0]==NEST:return note[0]+"「"+nest.LETTERS[_zone][int(nest.live())]+"」"
	return note[0]+"「"+note[receipts[i][0]]+"」"

func reply()->String:
	return reply_at(latest_reply())

func condition(kind:int)->float:
	return integrity if kind==_active else _returned.get(kind,100.)

static func _bounded(x,limit:float,fallback:float=0.)->float:
	return clampf(x,0.,limit) if (x is int or x is float) and is_finite(float(x)) else fallback

# Deterministic station offers also validate old receipts when a guest
# missed the host's handoff. No scene, physics or loot RNG is involved.
static func order_sheet(code:int,stage:int,zone:int)->Array:
	var rng=RandomNumberGenerator.new()
	rng.seed=code*9319+stage*4457+29
	var primary=RISK[zone]
	var other=[PLAN,ICE,CHIME]
	other.erase(primary)
	if rng.randi()&1:other.reverse()
	var basket=Nest.desk(code,stage,zone)
	var orders=[]
	for i in 4:
		var pair=[primary,other[i%2]] if i!=2 else other.duplicate()
		if rng.randi()&1:pair.reverse()
		if i==basket:pair.append(NEST)
		orders.append(pair)
	return orders

static func signed_rows(saved,here:int,orders:Array)->Dictionary:
	var rows={}
	if not saved is Dictionary or not saved.get("camp") is int or saved.camp<1 or saved.camp>here:return rows
	var history=saved.get("receipts")
	if not history is Dictionary:return rows
	for i in mini(saved.camp,orders.size()):
		var row=history.get(i)
		if not row is Array or row.size()!=2 or not row[0] is int or row[0] not in orders[i]:continue
		if row[0]==NEST and not Nest.valid_at(saved.get("nest"),i):continue
		if row[1] is int and row[1]>=0 and row[1]<=100:rows[i]=row.duplicate()
	return rows

func setup(j,saved):
	var r=j.r
	_zone=r.zone
	nest.setup(r)
	nest.cast=cast
	_orders=order_sheet(r.code,r.stage,_zone)
	for i in 5:
		var t=r.main[i*r.length]
		var coast=i==0 and r.shore()
		var q=t.p+(Vector3(-1.82,0,-1.85) if coast else Basis(Vector3.UP,Arrival.station_yaw(r,t))*Vector3(2.23,0,1.72))
		q.y=r.height_at(q.x,q.z)
		positions.append(q)
	var here=int(j.me.cp/r.length)
	# A party can advance the fog checkpoint while this phone is away.
	# Signed mail follows its owner. Outgoing mail stays at its own desk.
	receipts=signed_rows(saved,here,_orders)
	if saved is Dictionary and saved.get("camp") is int and saved.camp==here:
		var has_basket=nest.valid(saved.get("nest"))
		for kind in offers(here):
			if kind==NEST and not has_basket:continue
			if saved.get("returned") is Dictionary and saved.returned.has(kind):
				_returned[kind]=_bounded(saved.returned[kind],100.,100.)
		var k=saved.get("kind")
		if k is int and k in offers(here) and (k!=NEST or has_basket) and not finished(here):
			origin=here
			_active=k
			integrity=_bounded(saved.get("integrity"),100.,100.)
			# Resume at the shelter. Settle an outstanding parcel once.
			var debt=saved.get("outgoing",0)
			if debt is int and debt in [4,12]:integrity=maxf(0.,integrity-debt)
			if integrity<1.:integrity=0.
			wrap=_bounded(saved.get("wrap"),45.)
			cooldown=_bounded(saved.get("cooldown"),25.)
			ready=saved.get("ready")==true
			if saved.get("fold") is Vector3 and saved.fold.is_finite():_last_fold=saved.fold
	if (here==nest.part and (_active==NEST or _returned.has(NEST))) or (finished(nest.part) and receipts[nest.part][0]==NEST):
		nest.restore(saved.get("nest"))
	bait.setup(j,saved.get("loose") if saved is Dictionary and saved.get("camp")==here else null)
	bait.scree.setup(j,saved.get("scree") if saved is Dictionary and saved.get("camp")==here else null)
	bait.front.restore(saved.get("shed") if saved is Dictionary and saved.get("camp")==here else null)
	bait.letter.restore(j,bait,saved.get("wind") if saved is Dictionary and saved.get("camp")==here else null)
	refresh(j)

func snapshot(j)->Dictionary:
	var state={"camp":int(j.me.cp/j.r.length),"loose":bait.snapshot(),"scree":bait.scree.snapshot(j),"wind":bait.letter.snapshot(),"shed":bait.front.snapshot(),"receipts":receipts.duplicate(true),"returned":_returned.duplicate(),"kind":_active,
		"integrity":integrity,"wrap":wrap,"cooldown":cooldown,"ready":ready}
	if _active==NEST or _returned.has(NEST) or (finished(nest.part) and receipts[nest.part][0]==NEST):state.nest=nest.snapshot()
	if _last_fold.is_finite():state.fold=_last_fold
	var fee=cast.pending(j)
	if fee:state.outgoing=fee
	return state

func refresh(j):
	_kit=Kit.id(j)
	var p=j.me
	p.nest_wind=nest if _active==NEST and integrity>0. and nest.live() else null
	if p.nest_wind==null:nest.end_flight()
	if _active!=NEST or nest.live() or integrity<=0. or not cast.away():nest.strap.clear()
	p.post_kit=_kit if _active and not cast.away() else 0
	p.parcel_weight=(0 if cast.away() else mass(_active))+bait.letter.mass()
	p.stam=minf(p.stam,p.max_stam())

func station(j)->int:
	if not j.running or j.aboard or j.cables.riding or not j.is_camp():return -1
	var p=j.me
	if p.did_finish or p.down>0 or p.carried_by or p.wall>=0 or p.cp>=j.r.end:return -1
	if p.ground!=j.r.main[p.cp].id:return -1
	return int(p.cp/j.r.length)

func accept(j,kind:int)->bool:
	var at=station(j)
	if _active or at<0 or finished(at) or kind not in offers(at):return false
	# Do not allow a new contract to drop an injured player at the counter.
	if j.me.max_stam()<=mass(kind):return false
	integrity=condition(kind)
	_active=kind
	origin=at
	refresh(j)
	j.sound.emit("stamp")
	j.persist()
	return true

func _empty(j):
	cast.clear()
	origin=-1
	_active=EMPTY
	integrity=100.
	wrap=0.
	cooldown=0.
	ready=false
	strain=0.
	_rest=0.
	_last_fold=Vector3.INF
	_impact=0.
	refresh(j)

func cancel(j)->bool:
	if not _active or cast.away() or origin!=station(j):return false
	_returned[_active]=integrity
	_empty(j)
	j.persist()
	return true

func price(j)->int:
	if ready or j.me.boost>0.:return 0
	return 8 if j.me.mode==0 else 12

func can_brace(j)->bool:
	if cast.away():return false
	if not _active or not j.running or j.aboard or j.cables.riding:return false
	var p=j.me
	if integrity<=0. or wrap>0. or cooldown>0. or p.down>0. or p.lost or p.did_finish or p.carried_by:return false
	var cost=price(j)
	return cost==0 or p.stam>cost

func brace(j)->bool:
	if not can_brace(j):return false
	if ready and j.me.boost<=0.:ready=false
	else:j.me.stam-=price(j)
	wrap=10.
	cooldown=25.
	j.sound.emit("rope")
	j.persist()
	return true

func on_item(j,item:int):
	if item==27 and bait.letter.mode==bait.letter.HELD and bait.letter.damp>0.:
		bait.letter.damp=0.
		refresh(j)
		bait.cue(j,"steam",j.me.p+Vector3.UP*.81,"ember")
	if cast.away() or not _active or integrity<=0.:return
	var t=0.
	match _active:
		PLAN:
			if item==20:t=32.
			elif item==11:t=18.
		ICE:
			if item in [42,49]:t=40.
			elif item in [17,28,33,34]:t=20.
		NEST:nest.on_item(j,self,item)
		CHIME:
			if item in [9,27,55]:t=25.
	if item in [48,63]:t=10. if item==48 else 35.
	if t>wrap:
		wrap=t
		j.sound.emit("stamp")

func _wear(j,amount:float):
	if amount<=0. or integrity<=0.:return
	if "senses" in j:j.senses.mail(j,self,wrap>0.,amount>=1.)
	if wrap>0.:return
	_damage(j,Kit.wear(_kit,amount)*(.68 if j.me.mode==0 else 1.))

func _damage(j,amount:float):
	if amount<=0. or integrity<=0.:return
	var old=integrity
	strain=.85
	integrity=maxf(0.,integrity-amount)
	if integrity<1.:integrity=0.
	if integrity<=0. and _active==NEST:refresh(j)
	if integrity<=0. or old>=70. and integrity<70.:
		j.sound.emit("crack")

func impact(j,event:String,value):
	if cast.away():return
	if not _active or _impact>0.:return
	var fragile=_active==CHIME
	var damage=0.
	if event=="fall" and value!=true:
		damage=36. if fragile else 19.
	elif event=="land" and fragile and value>4.5:
		damage=clampf((value-4.5)*4.6,3.,31.)
		if 5 in j.me.perks:damage*=.55
	if damage>0.:
		if wrap>0.:
			if "senses" in j:j.senses.mail(j,self,true,true)
			return
		_impact=.42
		_wear(j,damage)

func tick(j,dt:float):
	# A hook checks the line at 120 Hz. On long steps, move the mail
	# between pairs of those checks instead of aiming at a stale point.
	var steps=1
	if dt>1./120.+1.e-7 and _active and cast.state in [cast.LANDED,cast.FLYING]:
		if bait.line!=null:steps=clampi(ceili(dt*60.-1.e-6),1,15)
		# Interleave only a nearby moving striker. Otherwise the parcel
		# would get a full render frame of free flight on the first hit.
		for s in bait.slots:
			if s.pan<0 and not s.body.resting and s.body.item in [8,17,38,44] and s.body.point.distance_squared_to(cast.point)<6.25:
				steps=clampi(ceili(dt*120.-1.e-6),1,30)
				break
	var h=dt/steps
	for _step in steps:
		bait.tick(j,h)
		if not _active:return
		if cast.away() or cast.release_left>0. or cast.catch_left>0.:cast.tick(j,self,h)
	if integrity<=0.:return
	var p=j.me
	strain=maxf(0.,strain-dt)
	if not cast.away() and _active==CHIME and p.state=="fall" and p.v.y< -8. and wrap<=0.:
		strain=maxf(strain,.20)
	_impact=maxf(0.,_impact-dt)
	cooldown=maxf(0.,cooldown-dt)
	wrap=maxf(0.,wrap-dt)
	if _active==NEST:nest.tick(j,self,dt)
	if cast.away() or p.down>0. or p.lost or p.did_finish or j.cables.riding or j.is_camp():
		_rest=0.
		return
	var cover=p.under_ledge or p.climate_cover>=0 and p.climate_cover!=7
	var dry=p.water<=.02 and p.basin_time<=0.
	# Spray is priced by the spring. It interrupts folding, without
	# charging the additional rate for actual immersion a second time.
	var sheltered=dry and cover and (j.r.living==null or not j.r.living.springs.wet)
	if not ready and sheltered and p.climate_cover!=6 and p.quiet_stance>.55 and p.ground>=0 and p.wall<0 and (not _last_fold.is_finite() or p.p.distance_squared_to(_last_fold)>36.):
		_rest+=dt
		if _rest>=2.45:
			ready=true
			_last_fold=p.p
			j.sound.emit("stamp")
	else:_rest=0.
	if wrap>0. or p.climate_guard>0.:
		if "senses" in j and (_active==PLAN and (not dry or not cover and j.r.weather in [2,9]) or _active==ICE and not cover and j.r.weather!=5 and not (j.r.weather==6 and p.climate_cover==7)):
			j.senses.mail(j,self,true)
		return
	var weather=j.r.weather
	if _active==PLAN:
		var wet=15. if not dry else 0.
		if not cover and weather in [2,9]:wet+=.77
		if p.powder>0.:wet*=.22
		elif p.goggles:wet*=.62
		# A single sheet around a blueprint soaks through first. After
		# saturation a direct crossing costs the ordinary amount again.
		var sheet=bait.letter
		if sheet.mode==sheet.HELD and sheet.damp<1.:
			wet*=lerpf(.19,1.,smoothstep(.44,.99,sheet.damp))
		_wear(j,wet*dt)
	elif _active==ICE:
		var shaded=cover or (weather==6 and p.climate_cover==7)
		var melt=0. if shaded or weather==5 else (.88 if weather in [6,8] else .15)
		if _zone==9 and j.r.crossings!=null:
			var basin=j.r.crossings.spot(j.r,p.p)
			if basin!=null:
				var gap=p.p.y-j.r.crossings.water_level(basin,j.clock)
				if gap<2.55:melt+=maxf(0.,2.55-gap)*1.9
				elif gap>4.5:melt*=.28
		if Sites.contact(p,j.r)==Sites.HEAT:melt+=2.8
		_wear(j,melt*dt)

# Find the missing half of a recipe using ingredients actually owned. The
# stove can use the private locker even when a heavy pack has no free space.
func ingredient(j)->int:
	var p=j.me
	var missing=0
	var weight=-1
	for idx in range(4,R.RECIPES.size()):
		var recipe=R.RECIPES[idx]
		if p.count(recipe.item)>=99:continue
		var absent=0
		var need=0
		for item in recipe.cost:
			var deficit=maxi(0,recipe.cost[item]-Store.count(p,item))
			if deficit:
				absent+=deficit
				need=item
		if absent!=1:continue
		var score=(3 if idx>=12 else 1)+(2 if recipe.item in THANKS[_zone] else 0)
		if score>weight:
			weight=score
			missing=need
	return missing if missing>0 else 1

# Only substitute an unpromised thank-you when both stacks are at the hard
# limit. Try a matching use in this port's own pool, then its other wares.
func _return_gift(p,kind:int)->String:
	var item=prize(kind)
	var name=_give(p,item)
	if not name.is_empty():return name
	var local=THANKS[_zone]
	for family in [[8,10,22],[21,38],[27,43],[25,41],[34,49],local]:
		if not item in family:continue
		for alt in local:
			if alt==item or not alt in family:continue
			name=_give(p,alt)
			if not name.is_empty():return name
	return ""

func _give(p,item:int)->String:
	if Supply.goes_to_locker(p,item,1):
		if p.locker.get(item,0)>=Supply.LOCKER_LIMIT:return ""
		p.locker[item]=p.locker.get(item,0)+1
		return "寄存"+R.ITEMS[item]
	p.add(item)
	return R.ITEMS[item]

func _unlock(j,part:int)->bool:
	for h in j.cables.list:
		if h.part!=part or h.open or h.rider:continue
		if j.get("crew")!=null:return j.command("contract_line",{"part":part})
		h.open=true
		h.side=0
		h.from=0.
		h.serial+=1
		return true
	return false

func arrived(j,row:int)->String:
	var part=int(row/j.r.length)-1
	bait.letter.arrive(j,bait,row)
	_returned.clear()
	if not _active:return ""
	if origin!=part or finished(part):
		_empty(j)
		return ""
	var k=_active
	cast.settle_account(j,self)
	var quality=floori(integrity)
	var good=integrity>=70.
	receipts[part]=[k,quality]
	_empty(j)
	var note=title(k)
	if quality>0:
		j.book.mark("post_delivered")
		var gift=_return_gift(j.me,k) if good else _give(j.me,ingredient(j))
		note+=" · "+(gift if not gift.is_empty() else "已签收")
		if good:
			j.book.mark("post_intact")
			if k==NEST:j.book.mark("swift_joined" if nest.live() else "swift_watched")
			if _unlock(j,part+1):note+=" · 已通邮索"
			elif part==1:
				var material=ingredient(j)
				if material!=1:
					var extra=_give(j.me,material)
					if not extra.is_empty():note+=" + "+extra
		j.sound.emit("stamp")
	else:note+=" · 已破损"
	j.me.stam=j.me.max_stam()
	return note
