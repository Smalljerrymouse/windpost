extends RefCounted
## One expedition kit follows the party. Its holder, meal and deployed pad
## are committed in the host snapshot; the cook's ingredient uses a normal
## inventory receipt, including for a phone that disconnects while cooking.
const R=preload("res://ridge.gd")
const Meal=preload("res://tide_recipe.gd")
const Shell=preload("res://tide_soundings.gd")
const Foot=preload("res://tide_foot.gd")
const GEAR=["gull","shell","float","meal"]
const NAMES=["阿沫","听潮螺","浮锚","饭盒"]
const KG=[1,0,2,1]
const TRAY=Vector3(2.71,0.,-.51)
const TABLE=Vector3(0.,0.,-7.9)
const MUTE=["chirp","call","answer"]
const RANGE=5.5
const FOOT_TIME=30.
const FOOT_REST=45.
var live=false
var carrier=0
var slots=[]
var serial=0
var filling=0
var heat=0
var sent=false
var delivered=false
var until_pad=0.
var reload_at=0.
var anchor=Vector3.INF
var echo=0.
var flap=0.
var offer_to=0
var offer_end=0.
var signals=Shell.new()
var pad_warning=false
var on_pad=false
var _foot_owner=0
# Network peer numbers change when a phone reconnects. Only the host saves
# the thrower's private seat. The returning phone receives its own boolean.
var cast_ticket=""
var _cast_serial=0
var _mine=false
var _walked=false
var _guest_sec=0.

static func weight(kit:Array)->int:
	var load_total=0
	for k in kit:
		var i=GEAR.find(k)
		if i>=0:load_total+=KG[i]
	return load_total

static func usable_pack(kit:Variant)->bool:
	if not kit is Array or kit.size()>3 or kit.is_empty():return false
	var seen=[]
	for k in kit:
		if not k is String or k not in GEAR or k in seen:return false
		seen.append(k)
	return true

static func valid(data:Variant)->bool:
	if not data is Dictionary or not usable_pack(data.get("slots")):return false
	for name in ["serial","carrier","filling","heat"]:
		if not data.get(name) is int or data[name]<0 or data[name]>2147483647:return false
	if not data.get("sent") is bool or data.sent and "gull" not in data.slots:return false
	if not data.get("delivered",false) is bool or data.get("delivered",false) and not data.sent:return false
	if data.filling!=0 and (data.filling not in Meal.MENU or "meal" not in data.slots):return false
	if data.heat>3 or (data.filling==0)!=(data.heat==0):return false
	for key in ["until","again"]:
		var n=data.get(key,0.)
		if not (n is float or n is int) or not is_finite(n) or n<0:return false
	if data.has("anchor"):
		var a=data.anchor
		if "float" not in data.slots or not a is Vector3 or not a.is_finite() or a.length_squared()>3240000:return false
		if not data.get("who") is int or data.who<0 or data.get("until",0.)<=0:return false
	return true

func snapshot(next_leg:bool=false)->Dictionary:
	if not live:return {}
	var state={"serial":serial,"carrier":carrier,"slots":slots.duplicate(),"filling":filling,"heat":heat,"sent":sent and (not next_leg or delivered),"delivered":delivered and not next_leg}
	if not next_leg:
		state["again"]=reload_at
		if anchor.is_finite():
			state["anchor"]=anchor
			state["who"]=_foot_owner
			state["cast"]=_cast_serial
			state["until"]=until_pad
	return state

func _adopt(j,d:Dictionary):
	live=true
	serial=d.serial
	slots=d.slots.duplicate()
	carrier=d.carrier
	filling=d.filling
	heat=d.heat
	sent=d.sent
	delivered=d.get("delivered",false)
	reload_at=clampf(d.get("again",0.),0.,j.clock+FOOT_TIME+FOOT_REST+2.)
	var prev=until_pad
	var cast=d.get("cast",0)
	if cast is int and cast!=_cast_serial:
		_cast_serial=cast
		_mine=d.get("personal",d.get("who",0)==j.id)==true
	until_pad=clampf(d.get("until",0.),0.,j.clock+FOOT_TIME+2.)
	if until_pad!=prev:
		pad_warning=false
		_walked=false
	anchor=d.get("anchor",Vector3.INF) if until_pad>j.clock else Vector3.INF
	_foot_owner=d.get("who",0)
	j.r.aid_pad=anchor
	j.me.kit_weight=weight(slots) if carrier==j.id else 0
	j.me.stam=minf(j.me.max_stam(),j.me.stam)

func start(j,value:Variant,private_cast:Variant=""):
	if j.id==1 and private_cast is String:cast_ticket=private_cast
	if j.aboard or not valid(value):return
	var data=value.duplicate(true)
	if j.id==1 and data.carrier!=1 and data.carrier not in j.lan.peers():data.carrier=0
	_adopt(j,data)
	checkpoint(j)

func owner(_j)->int:return carrier
func at_table(p:Vector3)->bool:
	return p.distance_squared_to(TABLE)<4.55*4.55 and p.y>-.5

func can_take(j)->bool:
	return not j.aboard and carrier==0 and j.is_camp() and not j.me.did_finish and j.me.down<=0 and not j.me.carried_by

func nearby(j,who:int)->bool:
	if not live or not carrier:return false
	if who==carrier:return true
	var a=j.players.get(who)
	var b=j.players.get(carrier)
	if who==j.id:a=j.my_data()
	if carrier==j.id:b=j.my_data()
	if a==null or b==null or a.get("lost",false) or b.get("lost",false) or b.done:return false
	return j._within_reach(a.p,b.p)

func recipients(j)->Array:
	var peers=[]
	if j.id!=carrier:return peers
	for peer in j.players:
		if peer==j.id:continue
		var a=j.players[peer]
		if a.down or a.done or a.get("lost",false) or j._occupied(peer) or not nearby(j,peer):continue
		peers.append(peer)
	# Stable button order while the party mills around the stove.
	peers.sort()
	return peers

func recipient(j)->int:
	var targets=recipients(j)
	targets.sort_custom(func(a,b):return j.me.p.distance_squared_to(j.players[a].p)<j.me.p.distance_squared_to(j.players[b].p))
	return targets[0] if not targets.is_empty() else 0

func at_supper(j,who:int)->Array:
	var seats=[]
	var origin=j.my_data() if who==j.id else j.players.get(who)
	if origin==null:return seats
	for other in j.players:
		var guest=j.my_data() if other==j.id else j.players[other]
		if guest.down or guest.done or guest.get("lost",false):continue
		if other==who or j._within_reach(origin.p,guest.p):seats.append(other)
	seats.sort()
	return seats

func wants(j)->bool:
	return offer_to==j.id and j.clock<offer_end and nearby(j,j.id)

func send(j,cmd:String,data:Dictionary={})->bool:
	if not j.running or j.me.down>0 or j.me.did_finish or j.me.lost or j.me.carried_by or j.cables.riding:
		j.notice.emit("请先站稳再用漂邮袋")
		return false
	var d=data.duplicate(true)
	d["verb"]=cmd
	d["seq"]=serial
	return j.command("pouch",d)

func _reject(j,who:int,d:Dictionary,line:String)->bool:
	return j._reject(who,d,line)

func _camp(j,a:Dictionary)->bool:
	if j.aboard or a.g<0 or a.g>=j.r.tiles.size():return false
	var t=j.r.tiles[a.g]
	return t.kind=="camp" and t.p.distance_to(a.p)<=5.6 and j._stable(a)

func _alive(j,who:int)->bool:
	var a=j.players.get(who)
	return a!=null and not a.down and not a.done and not a.get("lost",false) and not j.rides.values().has(who)

func _publish(j,who:int,cmd:String,d:Dictionary={},effects:Dictionary={}):
	var packet=d.duplicate()
	packet["verb"]=cmd
	if cmd not in MUTE and cmd!="pass":
		serial+=1
		packet["state"]=snapshot()
	j._broadcast(who,"pouch",packet,effects)
	return true

func leave(j,who:int):
	if who==offer_to or who==carrier:
		offer_to=0
		offer_end=0.
	if who==signals.caller:signals.caller=0
	if who!=carrier or j.id!=1 or j.aboard or not live:return
	carrier=0
	_publish(j,who,"return")

func allow(j,who:int,d:Dictionary)->bool:
	var cmd=d.get("verb")
	if not cmd is String or not _alive(j,who):return _reject(j,who,d,"请先站稳再使用")
	var a=j.players[who]
	if j.aboard:
		if cmd not in MUTE or (cmd!="answer" and not at_table(a.p)):return _reject(j,who,d,"到航海桌旁试一试")
		if j._photo_active:return _reject(j,who,d,"合影后再玩吧")
	if cmd=="answer":
		if not signals.offer(j,who):return _reject(j,who,d,"这声回音已经散了")
		return _publish(j,who,cmd,signals.reply_data(j,who,a.p))
	if cmd not in MUTE and d.get("seq")!=serial:return _reject(j,who,d,"漂邮袋刚刚变了，再看一眼")
	var camp=_camp(j,a)
	if cmd=="rig" or cmd=="take":
		if j.aboard or not camp or j._occupied(who):return _reject(j,who,d,"回营地站稳再背")
		if carrier!=0 and carrier!=who:return _reject(j,who,d,"已经有队友背着了")
		if cmd=="rig":
			var choice=d.get("kit")
			if not usable_pack(choice):return _reject(j,who,d,"选一至三件带走")
			if filling and "meal" not in choice:return _reject(j,who,d,"饭盒里还有东西，先分给大家")
			if j.clock<until_pad and "float" not in choice:return _reject(j,who,d,"浮锚还在使用中")
			if sent and "gull" not in choice and d.get("unpin")!=true:return _reject(j,who,d,"放下阿沫会中断这趟陪伴")
			slots=choice.duplicate()
			if "gull" not in slots:
				sent=false
				delivered=false
			elif j.r.stage%R.leg_count(j.r.code)==0 and a.cp==0:sent=true
		elif not live or carrier!=0:return _reject(j,who,d,"漂邮袋不在营地")
		live=true
		carrier=who
		return _publish(j,who,cmd)
	if not j.aboard and not nearby(j,who):return _reject(j,who,d,"走到背袋的队友身边再试")
	if cmd=="pass":
		var to=d.get("target")
		if who!=carrier or not to is int or to==who or not _alive(j,to) or not nearby(j,to) or j._occupied(to) or j._occupied(who) or not j._stable(a):
			return _reject(j,who,d,"站稳后靠近接袋的队友")
		return _publish(j,who,cmd,{"target":to,"until":j.clock+10.})
	if cmd=="accept":
		var aid=j.players.get(carrier,{})
		var help=aid.get("down",false)
		if who==carrier or (not wants_id(j,who) and not help) or j._occupied(who) or not j._stable(a):
			return _reject(j,who,d,"靠近队友，站稳后再接袋")
		var previous=carrier
		carrier=who
		return _publish(j,who,cmd,{"before":previous})
	if cmd=="chirp":
		if not j.aboard and "gull" not in slots:return _reject(j,who,d,"这趟没带阿沫")
		if j.clock<signals.pet_after:return _reject(j,who,d,"让它喘口气吧")
		return _publish(j,who,cmd,{"hint":signals.hint(j,a),"t":j.clock})
	if cmd=="call":
		if not j.aboard and "shell" not in slots:return _reject(j,who,d,"漂邮袋里没有听潮螺")
		if j.clock<signals.ringing:return _reject(j,who,d,"等回音散去再吹")
		var tone=d.get("tone")
		if not tone is int or tone<0 or tone>1:return _reject(j,who,d,"选个声调再吹")
		return _publish(j,who,cmd,signals.call_data(j,who,a.p,tone))
	if not j._stable(a):return _reject(j,who,d,"先站稳，或让脚边的队友来开袋")
	if cmd=="float":
		if "float" not in slots or j._occupied(who) or a.get("bridge",false):return _reject(j,who,d,"带上浮锚，在岩边站稳")
		if j.clock<reload_at:return _reject(j,who,d,"浮锚还在收绳")
		var heading=d.get("heading",a.f)
		if not j._number(heading):return _reject(j,who,d,"请重新选择方向")
		var dest=Foot.aim(j.r,a.p,heading)
		if not dest.is_finite():return _reject(j,who,d,"朝浅水、断崖或斜坡再试")
		anchor=dest
		_foot_owner=who
		cast_ticket=j.ledger.tickets.get(who,"")
		_cast_serial=serial+1
		_mine=who==j.id
		until_pad=j.clock+FOOT_TIME
		reload_at=until_pad+FOOT_REST
		_walked=false
		pad_warning=false
		return _publish(j,who,cmd)
	if "meal" not in slots:return _reject(j,who,d,"先在营地挂好饭盒")
	if cmd=="cook":
		var item=d.get("item")
		if not camp:return _reject(j,who,d,"到营火边再装盒")
		if filling or not item is int or item not in Meal.MENU or j._qty(who,item)<1:
			return _reject(j,who,d,"看看随身食材和饭盒")
		filling=item
		heat=1
		return _publish(j,who,cmd,{"req":d.get("req",0)},{who:j._op(item,-1,"cook")})
	if cmd=="stew":
		if not camp or not filling or heat>=Meal.LIMIT:return _reject(j,who,d,"现在不能再煮了")
		if heat==2 and (who!=carrier or d.get("char")!=true):return _reject(j,who,d,"只有背袋人能把这餐焙成炭")
		heat+=1
		return _publish(j,who,cmd)
	if cmd=="open":
		if not filling:return _reject(j,who,d,"饭盒已经空了")
		var guests=at_supper(j,who)
		var serve={"dish":filling,"fire":heat,"guests":guests}
		filling=0
		heat=0
		return _publish(j,who,cmd,serve)
	return _reject(j,who,d,"这个动作暂不可用")

func wants_id(j,who:int)->bool:
	return who==offer_to and j.clock<offer_end and _alive(j,carrier)

func apply_event(j,d:Dictionary)->bool:
	var cmd=d.get("verb")
	if not cmd is String:return false
	if cmd in MUTE:
		if cmd=="chirp":signals.speak(j,d)
		else:signals.receive(j,d,cmd=="answer")
		return true
	if j.aboard:return false
	if cmd=="pass":
		if not d.get("target") is int or not j._number(d.get("until")) or carrier!=d.actor:return false
		offer_to=d.target
		offer_end=d.until
		if offer_to==j.id:j.notice.emit(j.player_name(d.actor)+" 想把漂邮袋交给你")
		elif d.actor==j.id:j.notice.emit("等 "+j.player_name(offer_to)+" 接袋")
		return true
	if cmd not in ["rig","take","return","accept","float","cook","stew","open","landed"] or not valid(d.get("state")):return false
	if j.id!=1 and d.state.serial<=serial:return false
	if cmd=="open" and (not d.get("guests") is Array or d.guests.size()>4 or not d.get("dish") is int or d.dish not in Meal.MENU or d.get("fire") not in [1,2,3]):return false
	_adopt(j,d.state)
	var name=j.player_name(d.actor)
	if cmd in ["rig","take","return","accept"]:offer_to=0
	match cmd:
		"rig","take","accept":
			j.detail.emit(name+" 背上了漂邮袋  ·  %d / 3"%slots.size())
			j.sound.emit("pickup")
			if cmd=="accept" and j.id in [d.actor,d.get("before",0)]:j.book.best("tide_pass",1)
		"landed":
			checkpoint(j)
		"return":
			if sent and not delivered:j.notice.emit("阿沫还在营地")
			else:j.notice.emit("漂邮袋已送回营地，物品都在")
		"float":
			j.detail.emit(name+" 抛下了浮锚  ·  30 秒")
			j.sound.emit("rope")
		"cook","stew":
			j.detail.emit(name+" 做好了"+Meal.title(filling,heat))
			j.sound.emit("camp")
		"open":
			if j.id in d.guests:
				Meal.serve(j.me,d.dish,d.fire)
				if d.fire<3:j.book.mark("eat")
				if d.fire<3 and d.guests.size()>=2:j.book.best("tide_dinner",1)
				if d.fire==3:j.book.best("tide_ember",1)
				j.sound.emit("item")
			j.detail.emit(name+" 分了"+Meal.title(d.dish,d.fire)+"  ·  %d 人"%d.guests.size())
	# Ingredient receipts are committed below _apply, after the inventory debit.
	if not d.has("effects"):j.persist()
	j.refresh.emit()
	return true

# The host sees a real arrival before it returns an early finisher's bag
# to camp. If nobody carries it across this leg, the chain ends on handoff.
func landed(j,who:int):
	if j.id!=1 or j.aboard or who!=carrier or not who or not sent or delivered:return
	delivered=true
	_publish(j,who,"landed")

# Run after all solo shelves have been rebuilt. A legacy float may
# no longer fit. Retract it without changing its kit, cooldown or owner.
func recheck_pad(j):
	if not anchor.is_finite():return
	if Foot.fits(j.r,anchor) and Foot.mooring(j.r,anchor).is_finite():return
	until_pad=0.
	_retract(j)

func _retract(j):
	anchor=Vector3.INF
	j.r.aid_pad=Vector3.INF
	on_pad=false

func checkpoint(j):
	if not j.me.did_finish or j.book.replaying or not delivered or not sent or not live or "gull" not in slots:return
	j.book.best("tide_leg",1)
	if j.r.biome==5:j.book.best("tide_light",1)

func tick(j,dt:float):
	flap=maxf(0.,flap-dt)
	echo=maxf(0.,echo-dt)
	if signals.caller and j.clock>=signals.expires:signals.caller=0
	if j.aboard or not live:return
	if offer_to and j.clock>=offer_end:offer_to=0
	if j.id==1 and carrier:
		var person=j.players.get(carrier)
		if person!=null and person.done:landed(j,carrier)
		if person!=null and (person.get("lost",false) or person.done and not j.all_done()):
			leave(j,carrier)
		elif carrier!=1 and person==null:
			_guest_sec+=dt
			if _guest_sec>9.0:leave(j,carrier)
		else:_guest_sec=0.
	if anchor.is_finite():
		if until_pad<=j.clock:
			_retract(j)
			return
		on_pad=Foot.on_pad(j.r,j.me.p) and j.me.ground>=0
		if on_pad and not _walked and not j.me.down>0 and not j.me.carried_by:
			_walked=true
			j.book.best("tide_step",1)
			if not _mine:j.book.best("tide_ferry",1)
			j.persist()
		if not pad_warning and j.clock>=until_pad-5. and j.me.p.distance_squared_to(anchor)<49.:
			pad_warning=true
			j.sound.emit("ping")
			j.notice.emit("浮锚要收绳了")
