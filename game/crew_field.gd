extends RefCounted
## Per expedition. A sender owns its pack, contract and kinetic bodies.
## The host owns the colony, harvest ledger and hazard clock.
const U=Vector3.UP
const Toss=preload("res://trail_toss.gd")
const Paths=preload("res://lan_paths.gd")
const Intent=["rest","flee","watch","seek","track","stamp","eat","seal","offer","approach","return","pluck","weave","cover","roam","fetch","carry","lead","dig"]
var pan=preload("res://relay_pan.gd").new()
var hands=preload("res://relay_hands.gd").new()
var others={}
var _seq={}
var _waiting={}
var _busy={}
var _token=0
var _pulse=0.
var _last_animals={}
var _time=0.

class Sample:
	var kind=0
	var cast={}
	var integrity=0.
	var wrap=0.
	func active_kind():return kind

func leave(peer):
	hands.leave(peer)
	others.erase(peer)
	_seq.erase(peer)
	for k in _waiting.keys():
		if _waiting[k].owner==peer:_free_bite(k)

func _emit(j,to,tag,fields,reliable=false):
	var packet=j._packet()
	packet.merge(fields)
	j.lan.send_to(to,tag,packet,reliable)

func _picture(j):
	var d=j.dispatch
	var c=d.cast
	var items=[]
	for x in d.bait.slots:
		var b=x.body
		if not b.lost and b.point.is_finite():
			items.append([x.id,b.item,b.point,b.velocity,d.bait._scent(x),x.held,x.pan>=0,free_body(d.bait,x),b.spin])
	var mode=c.state if not c.aiming else 4
	return [d.active_kind(),mode,c.point if c.away() else Vector3.ZERO,d.integrity,d.wrap,items,j.wildlings._friendly(j),c.spin,d.nest.phase() if d.active_kind()==4 else 0]

func _good(j,q):
	if not q is Array or q.size()!=9 or not q[0] is int or q[0]<0 or q[0]>4 or not q[1] is int or q[1]<0 or q[1]>4:return false
	if not j._vec(q[2]) or not j._number(q[3]) or not j._number(q[4]) or not q[5] is Array or q[5].size()>4 or not q[6] is bool or not j._number(q[7]) or not q[8] is int or q[8] not in [0,1,2,3]:return false
	for b in q[5]:
		if not b is Array or b.size()!=9 or not b[0] is int or b[0]<1 or b[0]>100000000 or not b[1] is int:return false
		if b[1]!=0 and not Toss.throwable(b[1]):return false
		if not j._vec(b[2]) or not j._vec(b[3]) or not b[4] is bool or not j._number(b[5]) or not b[6] is bool or not b[7] is bool or not j._number(b[8]):return false
	return true

const VIEW_LIFE=1.6

func fresh(entry)->bool:
	# Never let a fading afterimage act as a portable kitchen.
	return entry.until-_time>=VIEW_LIFE-.25

func _save_picture(j,who,q):
	if who==j.id or not _good(j,q):return
	others[who]={"view":q,"until":_time+VIEW_LIFE}

func receive(j,who,tag,d)->bool:
	if tag=="snatch" and j.id==1:
		hands.accept(j,who,d)
		return true
	if tag=="brush_pack" and j.id==1:
		hands.report_bump(j,who,d)
		return true
	if tag=="brush_echo" and j.id!=1:
		hands.echo(j,d)
		return true
	if tag=="splash" and j.id==1:
		_publish(j,who,d)
		return true
	if tag=="patch" and j.id!=1:
		_touch(j,d)
		return true
	if tag=="lip" and j.id==1:
		_fall(j,who,d)
		return true
	if tag=="chips" and j.id!=1:
		_warn(j,d)
		return true
	if tag=="off_pan" and j.id!=1:
		pan.bounce(j,d)
		return true
	if tag=="reserve" and j.id!=1:
		_reserve(j,d)
		return true
	if tag=="reserved" and j.id==1:
		_commit(j,who,d)
		return true
	if tag=="refund" and j.id!=1:
		_debit(j,d.get("token"),true)
		return true
	if tag=="trail":
		if not d.get("tick") is int:return true
		# A reliable contact can arrive after a newer pose on the other
		# channel. Resolve its claim once without rewinding that pose.
		if j.id==1 and d.has("brush") and _good(j,d.get("view")):
			j.dispatch.bait.front.confirm(j,who,d.view,d.brush)
		if d.tick<=_seq.get(who,-1):return true
		_seq[who]=d.tick
		if j.id==1:_save_picture(j,who,d.get("view"))
		elif d.get("views") is Dictionary and d.views.size()<=4:
			for actor in d.views:
				if actor is int and (actor==1 or actor in j.lan.peers()):_save_picture(j,actor,d.views[actor])
		return true
	if tag=="colony" and j.id!=1:
		if d.get("tick") is int and d.get("rows") is Array and d.rows.size()<=6:
			for a in d.rows:_animate(j,d.tick,a)
		return true
	if tag=="sniff" and j.id!=1:
		_confirm(j,d)
		return true
	if tag=="fed" and j.id==1:
		_confirmed(j,who,d)
		return true
	return false

func tick(j,dt):
	_time+=dt
	_sales_tick(j)
	for peer in others.keys():
		if others[peer].until<_time:others.erase(peer)
	if j.id==1:
		_think(j,dt)
	else:
		for s in j.wildlings.sites:
			s.response=maxf(0.,s.response-dt)
			s.gather=maxf(0.,s.gather-dt)
			if s.animal:s.bond=j.wildlings.available(s,true) and j.wildlings._scent(j,s)
	_pulse-=dt
	if j.id==1:pan.step(j)
	if _pulse>0.:return
	_pulse=.10
	if j.lan.peers().is_empty():return
	if j.id!=1:
		_emit(j,1,"trail",{"view":_picture(j)})
		return
	var views={1:_picture(j)}
	for actor in others:views[actor]=others[actor].view
	# Split full packs instead of fragmenting movement or growth snapshots.
	for actor in views:_emit(j,0,"trail",{"views":{actor:views[actor]}})
	var rows=[]
	for s in j.wildlings.sites:
		if not s.animal:continue
		var m=s.mind
		var den=m.den
		var nums=PackedFloat32Array([m.motion,m.dipping,m.lift,m.walk.stride,s.calm,s.response,s.get("fed_until",0.),s.get("feast_until",0.),den.tuck,den.flight,m.alarm])
		rows.append([s.slot,s.at,s.pet_hit,s.tilt,m.face,nums,den.snap(),Intent.find(m.intent),den.branch if den.branch.is_finite() else Vector3.ZERO])
		if rows.size()==4:
			_emit(j,0,"colony",{"rows":rows})
			rows=[]
	if not rows.is_empty():_emit(j,0,"colony",{"rows":rows})

func _animate(j,t,a):
	if not a is Array or a.size()!=9 or not a[0] is int or t<=_last_animals.get(a[0],-1):return
	var s=j.wildlings._by_slot.get(a[0])
	if s==null or not s.animal or not a[5] is PackedFloat32Array or a[5].size()!=11:return
	for i in [1,2,3,4,8]:
		if not j._vec(a[i]):return
	for n in a[5]:
		if not is_finite(n):return
	if not a[6] is int or not a[7] is int:return
	_last_animals[a[0]]=t
	s.at=a[1]
	s.pet_hit=a[2]
	s.tilt=a[3]
	var m=s.mind
	m.face=a[4]
	var f=a[5]
	m.motion=f[0]
	m.dipping=f[1]
	m.lift=f[2]
	m.walk.stride=f[3]
	s.calm=f[4]
	s.response=f[5]
	s.fed_until=f[6]
	s.feast_until=f[7]
	m.den.restore(a[6])
	m.den.tuck=f[8]
	m.den.flight=f[9]
	m.alarm=f[10]
	var next=Intent[a[7]] if a[7]>=0 and a[7]<Intent.size() else "rest"
	if next=="lead" and m.intent not in ["lead","dig"]:
		j.dispatch.bait.cue(j,"sniff",s.pet_hit,"paw")
	m.intent=next
	m.den.branch=a[8] if a[8]!=Vector3.ZERO else Vector3.INF

func _think(j,dt):
	var w=j.wildlings
	var offers=j.dispatch.bait.foraging(j)
	for token in _waiting.keys():
		if _waiting[token].until<_time:_free_bite(token)
	for peer in others:
		for b in others[peer].view[5]:
			var uid=(peer<<32)|b[0]
			if not b[4] or _busy.has(uid):continue
			offers.append({"id":uid,"owner":peer,"key":b[0],"item":b[1],"p":b[2],"v":b[3],"age":b[5],"cooked":b[1] in Toss.Cooked})
	for s in w.sites:
		s.gather=maxf(0.,s.gather-dt)
		s.response=maxf(0.,s.response-dt)
		if not s.animal or _busy.has(-1-s.slot):continue
		var best=INF
		var mail=INF
		w.focus=null
		w.nearby_mail=null
		var still=false
		for peer in j.players:
			var body=j.players[peer]
			var q=others.get(peer,{}).get("view")
			if not body.down and not body.done and not body.lost:
				var gap=s.at.distance_squared_to(body.p)
				if gap<best:
					best=gap
					w.focus=null if peer==1 else {"p":body.p,"v":body.v,"friendly":q!=null and q[6]}
					still=body.g>=0 and body.v.length_squared()<.48*.48
			if peer==1:
				var c=j.dispatch.cast
				if c.state==c.LANDED and c.point.distance_squared_to(s.at)<mail:
					mail=c.point.distance_squared_to(s.at)
					w.nearby_mail=null
			elif q!=null and q[0]>0 and q[1]==2 and q[2].distance_squared_to(s.at)<mail:
				mail=q[2].distance_squared_to(s.at)
				var sample=Sample.new()
				sample.kind=q[0]
				sample.cast={"state":2,"point":q[2]}
				sample.integrity=q[3]
				sample.wrap=q[4]
				w.nearby_mail=sample
		if best>289. and mail>9. and not offers.any(func(a):return a.p.distance_squared_to(s.at)<89.):
			s.calm=0.
			s.bond=false
			continue
		s.mind.tick(j,w,s,offers,still,dt)
	w.focus=null
	w.nearby_mail=null

# Freeze the nose during a remote bite. Only the body owner can actually
# consume the object, after rechecking identity, cooking and reach.
func bite(j,s,a):
	if _busy.has(a.id) or _busy.has(-1-s.slot):return
	_token+=1
	_busy[a.id]=true
	_busy[-1-s.slot]=true
	_waiting[_token]={"slot":s.slot,"food":a,"owner":a.owner,"until":_time+2.5}
	_emit(j,a.owner,"sniff",{"token":_token,"slot":s.slot,"at":s.at,"key":a.key,"item":a.item},true)

func _free_bite(token):
	var entry=_waiting[token]
	_busy.erase(entry.food.id)
	_busy.erase(-1-entry.slot)
	_waiting.erase(token)

func _confirm(j,d):
	if not d.get("token") is int or not d.get("slot") is int or not d.get("key") is int or not j._vec(d.get("at")):return
	var s=j.wildlings._by_slot.get(d.slot)
	var b=j.dispatch.bait
	var x=b.by_id(d.key)
	var ok=false
	if s!=null and s.animal and x!=null and x.body.item==d.get("item"):
		s.at=d.at
		ok=b.claim(j,d.key,d.slot)
		if ok:j.persist()
	_emit(j,1,"fed",{"token":d.token,"ok":ok},true)

func _confirmed(j,peer,d):
	var entry=_waiting.get(d.get("token"))
	if entry==null or entry.owner!=peer:return
	_free_bite(d.token)
	if d.get("ok")!=true:return
	if others.has(peer):
		for b in others[peer].view[5]:
			if b[0]==entry.food.key:b[4]=false
	var s=j.wildlings._by_slot.get(entry.slot)
	if s!=null and s.animal:s.mind.feast(j,s,entry.food)

func impact(j,who,d)->bool:
	var key=d.get("trap")
	if not key is int or key<0 or key>=j.wild.hazards.size() or not j._vec(d.get("point")):return false
	var h=j.wild.hazards[key]
	if h.solved or h.phase==3 or h.serial!=d.get("serial") or not j.wild._near(j.r,h,d.point,.09):return false
	if not d.get("item") is int or not Toss.throwable(d.item):return false
	var quiet=Toss.settles(d.item,h.kind)
	if not quiet and h.phase!=0:return false
	var start=j.clock-(j.wild.DELAY[h.kind]+j.wild.ACTIVE[h.kind]+.02 if quiet else 0.)
	j._broadcast(who,"wild_begin",{"trap":key,"serial":h.serial+1,"start":start,"lure":false})
	return true

func harvest(j,who,d)->bool:
	var w=j.wildlings
	var raw=d.get("key")
	if raw is int and raw>=48 and raw<60:return w.traces.authorize(j,w,who,d)
	if not raw is int or raw<0 or raw>=48:return false
	var k=raw%24
	var s=w._by_slot.get(int(k/2))
	var pet=bool(k%2)
	var seal=raw>=24
	var actor=d.get("body",j.players[who])
	if actor.down or actor.done or actor.lost or j.rides.has(who) or s==null or not w.available(s,pet) or _busy.has(-1-s.slot):return false
	var hand=actor.p+U*1.07
	var pos=s.pet_hit if pet else s.root_hit
	if hand.distance_squared_to(pos)>2.38*2.38 or not w.clear_path(j.r,hand,pos) or not Paths.line(j.r,hand,pos):return false
	var kind=d.get("kind")
	if not kind is int or kind<0 or kind>4 or not j._vec(d.get("point")):return false
	var item=w.GIFT[w.zone] if pet else w.CROP[w.zone]
	var wrap=0.
	if seal:
		if not pet or not kind or s.at.distance_to(d.point)>2.17:return false
		if not w.clear_path(j.r,pos,d.point+U*.14) or not Paths.line(j.r,pos,d.point+U*.14):return false
		wrap=29. if kind==w.FAVOUR[w.zone] else 17.
		item=0
	elif j._qty(who,item)>=99:return false
	elif pet and s.calm>=.92 and s.get("feast_until",0.)>j.clock and kind:wrap=21.
	var op=j._op(item,0 if seal else 1,"gather")
	op.merge({"wrap":wrap,"kind":kind,"stage":j.r.stage,"pet":pet,"startle":pet and not seal and s.calm<.92})
	j._broadcast(who,"gather",{"key":k,"seal":seal,"point":d.point,"startle":op.startle},{who:op})
	return true

static func valid(op):
	return op.get("kind") is int and op.get("stage") is int and op.get("wrap") in [0.,17.,21.,29.] and op.get("startle") is bool and op.get("pet") is bool and ((op.item==0 and op.delta==0 and op.wrap>0.) or (op.item>0 and op.item<preload("res://ridge.gd").ITEMS.size() and op.delta==1))

func picked(j,d)->bool:
	var w=j.wildlings
	var k=d.get("key")
	if k is int and k>=48 and k<60:return w.traces.picked(j,k-48)
	if not k is int or k<0 or k>=24:return false
	var s=w._by_slot.get(int(k/2))
	if s==null:return false
	w.mask|=1<<k
	if k%2:
		s.response=.77
		s.startle=d.startle
		s.seal=d.point if d.seal else Vector3.INF
		s.bond=false
	elif not d.has("effects") and d.get("point") is Vector3:
		j.dispatch.bait.front.shed(j,j.dispatch.bait,s,d.get("startle")==true)
	else:s.gather=.49
	return true

func grant(j,op):
	var d=j.dispatch
	if op.wrap and op.kind==d.active_kind() and d.integrity>0.:d.wrap=maxf(d.wrap,op.wrap)
	if op.pet and op.item:
		if op.startle:j.wildlings._startle(j)
		else:j.wildlings._benefit(j.me)
	j.sound.emit("stamp" if not op.item else ("crack" if op.startle else "pickup"))
	j.refresh.emit()

# An item in transit is absent from physics, but remains in the owner's
# checkpoint until the host's matching receipt deletes that exact body.
var _sales={}
var _escrow_age={}

static func free_body(b,x):
	var body=x.body
	return body.item>0 and not body.lost and not body.submerged and not body.lava and (body.grounded or body.floating or x.pan>=0) and (b.line==null or x.id not in [b.line.hook,b.line.anchor])

static func reaches(j,p,q):
	var hand=p+U*1.07
	return hand.distance_to(q)<=2.42 and Toss.unobstructed(j.r,hand,q+U*.052)

func request(j,who,d):
	var owner=d.get("owner")
	var key=d.get("key")
	var receiver=j.players[who]
	if not owner is int or not key is int or who==owner or not j.players.has(owner) or receiver.down or receiver.done or j.rides.has(who):return false
	if key<1 or key>100000000:return false
	var uid=(owner<<32)|key
	if _busy.has(uid):return false
	var view=_picture(j) if owner==1 else others.get(owner,{}).get("view")
	if view==null:return false
	for row in view[5]:
		if row[0]!=key or not row[7] or not reaches(j,receiver.p,row[2]) or j._qty(who,row[1])>=99:continue
		_token+=1
		_busy[uid]=true
		var sale={"token":_token,"owner":owner,"target":who,"item":row[1],"key":key,"at":receiver.p,"uid":uid,"until":_time+5.}
		_sales[_token]=sale
		if owner==1:_reserve(j,sale)
		else:_emit(j,owner,"reserve",sale,true)
		return true
	return false

func _reserve(j,d):
	if not d.get("key") is int or not d.get("token") is int or not j._vec(d.get("at")):return
	var b=j.dispatch.bait
	var x=b.by_id(d.key)
	var ok=x!=null and free_body(b,x) and x.body.item==d.get("item") and reaches(j,d.at,x.body.point)
	if d.has("pan"):ok=ok and x.pan>=0 and x.pan==d.pan and x.held<=58. and x.body.point.distance_to(b.kitchen.fires[x.pan]+U*1.247)<.12
	# The plate must already be in this owner's recoverable save before
	# a peer can turn it into a meal. A delayed physics save is too late.
	var serve=0
	if ok and d.has("pan"):
		if d.get("serve",false):serve=b._uid()
		ok=j.persist()
	if ok:
		b.slots.erase(x)
		b.reserved[d.token]=x
		_escrow_age[d.token]=_time
	var answer={"token":d.token,"ok":ok,"serve":serve}
	if j.id==1:_commit(j,1,answer)
	else:_emit(j,1,"reserved",answer,true)

func _debit(j,token,rollback):
	var b=j.dispatch.bait
	if not b.reserved.has(token):return
	if rollback:b.slots.append(b.reserved[token])
	b.reserved.erase(token)
	_escrow_age.erase(token)

func _commit(j,owner,d):
	if pan.rounds.has(d.get("token")):
		pan.reply(j,owner,d)
		return
	var a=_sales.get(d.get("token"))
	if a==null or a.owner!=owner:return
	_sales.erase(a.token)
	_busy.erase(a.uid)
	if d.get("ok")!=true or not j.players.has(a.target) or not j.players.has(owner) or j._qty(a.target,a.item)>=99 or j.players[a.target].down or j.players[a.target].lost or j.players[a.target].done:
		if owner==1:_debit(j,a.token,true)
		elif j.players.has(owner):_emit(j,owner,"refund",{"token":a.token},true)
		return
	var remove=j._op(0,0,"ground")
	remove.merge({"key":a.key,"stage":j.r.stage,"token":a.token})
	j._broadcast(owner,"handover",{"target":a.target,"key":a.key},{owner:remove,a.target:j._op(a.item,1,"receive")})

func _sales_tick(j):
	for k in _sales.keys():
		var a=_sales[k]
		if _time>a.until or not j.players.has(a.owner) or not j.players.has(a.target):_commit(j,a.owner,{"token":k,"ok":false})
	for token in _escrow_age:
		if _time-_escrow_age[token]>18. and j.id!=1:
			j.lan.abort_client("交接确认超时，重新加入可核对地面物品")
			return

static func replay(personal,op):
	var loose=personal.get("dispatch",{}).get("loose",{})
	var rows=loose.get("items",[])
	for i in range(rows.size()-1,-1,-1):
		if rows[i].id==op.key:
			if op.has("plate"):preload("res://relay_pan.gd").replay(rows,i,op)
			else:rows.remove_at(i)

func unlock(j,who,d):
	var part=d.get("part")
	if not part is int or part<1 or part>4:return false
	var body=d.get("body",j.players[who])
	if body.cp!=part*j.r.length or body.p.distance_to(j.r.main[body.cp].p)>5.6:return false
	for i in j.cables.list.size():
		var h=j.cables.list[i]
		if h.part==part and not h.open and not h.rider:
			j._broadcast(who,"contract_line",{"line":i,"serial":h.serial+1})
			return true
	return false

# Local contacts may originate on any machine. Sequence the field effects
# once on channel zero and include the surviving patches in late join data.
const Contact=preload("res://drift_contact.gd")
func paint(j,kind,q,n):
	var data={"type":kind,"p":q,"n":n}
	if j.id==1:_publish(j,1,data)
	else:_emit(j,1,"splash",data,true)

func _publish(j,who,d):
	if who not in j.players or not Contact.LIFE.has(d.get("type")) or not j._vec(d.get("p")) or not j._vec(d.get("n")):return
	if absf(d.n.length_squared()-1.)>.04:return
	var data={"type":d.type,"p":d.p,"n":d.n}
	_touch(j,data)
	_emit(j,0,"patch",data,true)

func _touch(j,d):
	var b=j.dispatch.bait
	b.fieldwork._paint(j,b,d.type,d.p,d.n)
	if d.type=="wind":b.fieldwork.gust(j,b,d.p,d.n)
	b._dirty=true

func restore(j,shared):
	var b=j.dispatch.bait
	b.colour_zones.clear()
	var patches=shared.get("patches",[])
	if patches is Array and patches.size()<=4:
		for a in patches:
			if a is Dictionary and Contact.LIFE.has(a.get("type")) and j._vec(a.get("p")) and j._vec(a.get("n")) and j._number(a.get("left")) and a.left>0. and a.left<=22.:
				b.colour_zones.append(a.duplicate())
	b.scree.setup(j,shared.get("rubble"))

func rocks(j,w,plans):
	var d={"key":w.key,"p":w.p,"q":w.q,"span":w.span,"plans":plans}
	if j.id==1:_fall(j,1,d)
	else:_emit(j,1,"lip",d,true)

func _fall(j,who,d):
	var sc=j.dispatch.bait.scree
	if not sc._enabled or who not in j.players or not d.get("key") is int or sc._spent.has(d.key) or not sc.warnings.is_empty() or not sc.stones.is_empty():return
	if not j._vec(d.get("p")) or not j._vec(d.get("q")) or not j._number(d.get("span")) or d.span<1.5 or d.span>2.:return
	if not d.get("plans") is Array or d.plans.size()<1 or d.plans.size()>3 or j.players[who].p.distance_to(d.p)>23.:return
	for a in d.plans:
		if not a is Dictionary or not j._vec(a.get("start")) or not j._vec(a.get("v")) or a.v.length()>32.:return
	var data={"key":d.key,"p":d.p,"q":d.q,"span":d.span,"plans":d.plans,"when":j.clock+d.span}
	_warn(j,data)
	_emit(j,0,"chips",data,true)

func _warn(j,d):
	var b=j.dispatch.bait
	var sc=b.scree
	sc._plans=d.plans
	sc.warnings=[{"key":d.key,"p":d.p,"q":d.q,"ice":j.r.zone==3,"left":clampf(d.when-j.clock,.7,d.span),"span":d.span}]
	b.cue(j,"crumble",d.q,"nf_fissure")
