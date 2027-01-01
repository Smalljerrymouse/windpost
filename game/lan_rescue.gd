extends RefCounted
## Rescue is local for movement and timers, host-decided for every benefit,
## charge or relocation. Each decision advances one incident revision. A
## delayed pose, an extra tap or a replay cannot apply the same cost twice.
const R=preload("res://ridge.gd")
const FLIGHT=45.0
const WIND_COOLDOWN=15.0
const WIPE_DELAY=2.5
const ORDERS=["lift","gull","rally","return","wipe"]

var enabled=false
var phase=0
var following=0
var guide_cd=0.0
var dirty=false
var busy=false
var _issued={}
var _wind_until={}
var _empty_time=0.0
var _retry_delay=0.0
var _wind_pending=0.0
var _marker=Vector3.ZERO

func setup(j,mem:Dictionary,remapped:bool):
	var me=j.me
	enabled=not j.aboard and R.is_extended(j.r.code) and j.r.mode!=0
	following=0
	guide_cd=0.0
	phase=0
	dirty=false
	busy=false
	_issued.clear()
	_wind_until.clear()
	_empty_time=0.0
	_retry_delay=0.0
	_wind_pending=0.0
	_marker=me.p
	if not enabled: return
	me.rescue_window=(15.0 if j.r.mode==2 else 22.0)-(4.0 if R.rank_of(j.r.code)>=5 else 0.0)
	me.rescue_solo=j.lan.peers().is_empty()
	var saved=mem.get("rescue")
	if not saved is Dictionary or me.did_finish: return
	if saved.get("phase") is int: phase=clampi(saved.phase,0,1000000000)
	if j._number(saved.get("wind")): guide_cd=clampf(saved.wind,0,WIND_COOLDOWN)
	if not j._number(saved.get("left")) or saved.left<=0: return
	if saved.get("state")=="lost":
		me.become_gull(clampf(saved.left,0.001,FLIGHT))
	elif saved.get("state")=="down":
		# Reconnect to the real ledge, never a nearby collectible marker.
		# A changed map or a party that moved on uses the shared camp.
		if not remapped and saved.get("cp")==me.cp and j._vec(saved.get("p")):
			var p=saved.p
			var floor_y=maxf(j.r.height_at(p.x,p.z),j.r.upper_floor(p))
			if absf(floor_y-p.y)<0.5 and j.r.roof(p)>=p.y+1.4:
				me.spawn({"p":p,"id":j.r.get_tile(p)})
		me.down=clampf(saved.left,0.001,me.rescue_window)
		me.state="down"
		j._need_help=true

func finish_restore(j,prior:Variant):
	if not enabled or not prior is Dictionary: return
	var previous=prior.get("cp")
	if not previous is int or previous<0 or previous%j.r.length!=0 or previous>=j.me.cp: return
	if not j.me.lost and j.me.down<=0: return
	# The party may have reached the next camp while this phone was away.
	# Resolve any queued lift or wipe first, then finish the old separation
	# against the host's camp rather than asking for another 45-second flight.
	decide(j,{"level":j.r.stage,"phase":phase,"kind":"rally","row":j.me.cp,"soak":0},true)

func memory(j) -> Dictionary:
	if not enabled: return {}
	var me=j.me
	var state="lost" if me.lost else ("down" if me.down>0 else "active")
	return {"phase":phase,"state":state,"cp":me.cp,"p":_marker if me.lost else me.p,
		"left":me.lost_left if me.lost else me.down,"wind":guide_cd}

func down(j):
	if not enabled: return
	phase+=1
	dirty=true
	j.offers.erase(j.id)
	j.detail.emit("摔伤了 · 可直接带伤返营" if j.me.rescue_solo else "摔伤了 · 靠近的队友可伸手救起")

func forget(who:int):
	_issued.erase(who)
	_wind_until.erase(who)
	if following==who: following=0

func awaiting(who:int) -> bool:
	return _issued.has(who)

func accept(who:int,actor:Dictionary) -> bool:
	if not enabled or not _issued.has(who): return true
	if actor.get("phase",0)<=_issued[who]: return false
	_issued.erase(who)
	return true

func watchable(j) -> Array:
	var result=[]
	var resting=[]
	for who in j.players:
		var actor=j.players[who]
		if who==j.id or actor.get("lost",false): continue
		if actor.down or actor.done: resting.append(who)
		else: result.append(who)
	if result.is_empty(): result=resting
	result.sort()
	return result

func follow(j,who:int=0):
	if not enabled or not j.me.lost: return
	var available=watchable(j)
	if who in available: following=who
	if following not in available: following=available.front() if not available.is_empty() else 0
	if following>0:
		var actor=j.players[following]
		j.me.p=actor.p+Vector3(0.58,1.80,0.35).rotated(Vector3.UP,actor.f)
		j.me.face=actor.f
	else:
		j.me.p=_marker+Vector3.UP*1.8

func retry(j) -> bool:
	if not j.running or j.me.did_finish: return false
	if j.me.carried_by or j.me.passenger: return j.command("drop",{})
	if j.aboard:
		j.me.spawn(j.r.main[0])
		j._line_up(j.players)
		return true
	if not enabled:
		j.me.recover(j.r,false)
		return true
	if j.me.lost:
		j.detail.emit("跟随邮差送顺风，队伍抵达下一营地时归队")
		return false
	if _retry_delay>0: return false
	_retry_delay=0.85
	return j.command("retreat",{"phase":phase})

func guide(j,who:int=0) -> bool:
	if not j.running or not enabled or not j.me.lost or guide_cd>0 or _wind_pending>0: return false
	follow(j,who)
	if who==0: who=following
	var target=j.players.get(who,{})
	if target.is_empty() or target.down or target.done or target.get("lost",false):
		j.notice.emit("先选一位仍在攀登的队友")
		return false
	_wind_pending=1.0
	return j.command("guide",{"target":who})

func host_guide(j,who:int,other:int) -> bool:
	if not enabled or not j.players[who].get("lost",false): return false
	if j.clock<_wind_until.get(who,0) or who==other: return false
	var target=j.players.get(other,{})
	if target.is_empty() or target.down or target.done or target.get("lost",false) or awaiting(other): return false
	_wind_until[who]=j.clock+WIND_COOLDOWN
	var route=j.r.main[mini(j.r.end,target.cp+j.r.length)]
	j._broadcast(who,"guide",{"target":other,"p":route.p})
	return true

func apply_guide(j,d:Dictionary):
	if not enabled or not j._vec(d.get("p")) or not d.get("target") is int: return
	if d.actor==j.id:
		guide_cd=WIND_COOLDOWN
		_wind_pending=0.0
		j.book.mark("guide")
		j.persist()
	if d.target==j.id and not j.me.lost and not j.me.did_finish and j.me.down<=0:
		j.me.stam=minf(j.me.max_stam(),j.me.stam+12.0)
		if j.me.stam>18: j.me.exhausted=false
		j.detail.emit("信鸥送来顺风 · 体力 +12")
		j.sound.emit("ping")
	j.calls[d.actor]={"text":"信鸥 · 前方营地","p":d.p,"end":j.clock+9.0,"flare":false}

func _active(j) -> Dictionary:
	# A finished teammate can still receive a stranded climber at the pass.
	var result={"mobile":0,"finished":0,"furthest":0,"people":0}
	for who in j.players:
		var a=j.players[who]
		result.people+=1
		if a.down or a.get("lost",false): continue
		if a.done: result.finished+=1
		else: result.mobile+=1
		result.furthest=maxi(result.furthest,a.cp)
	return result

func _issue(j,who:int,kind:String,camp:int,helper:int=1) -> bool:
	if not enabled or j.id!=1 or not j.players.has(who) or awaiting(who): return false
	var a=j.players[who]
	var decision={"level":j.r.stage,"phase":a.get("phase",0),"kind":kind,"row":camp,"target":who,
		"actor":helper,"soak":0}
	if kind=="wipe" and R.rank_of(j.r.code)>=7:
		if j._qty(who,1)>1: decision.soak|=1
		if j._qty(who,2)>1: decision.soak|=2
	if who!=1:
		_issued[who]=decision.phase
		j.ledger.keep_rescue(who,decision)
		j.persist()
	j._broadcast(helper,"rescue",decision)
	return true

func lift(j,helper:int,who:int) -> bool:
	if awaiting(who): return false
	return _issue(j,who,"lift",j.players[who].cp,helper)

func _rally_row(j,a:Dictionary,group:Dictionary) -> int:
	return mini(j.r.end,mini(a.cp+j.r.length,group.furthest))

func retreat(j,who:int,requested_phase:int) -> bool:
	if not enabled or awaiting(who): return false
	var a=j.players[who]
	if a.get("lost",false) or a.done or a.get("phase",0)!=requested_phase: return false
	var group=_active(j)
	if not a.down or group.people<2: return _issue(j,who,"return",a.cp)
	if group.mobile==0 and group.finished==0: return false
	var row=_rally_row(j,a,group)
	if row>a.cp: return _issue(j,who,"rally",row)
	return _issue(j,who,"gull",a.cp)

func _host_tick(j,dt:float):
	if not _issued.is_empty(): return
	var group=_active(j)
	var none_left=group.mobile==0 and group.finished==0
	_empty_time=_empty_time+dt if none_left else 0.0
	if none_left and group.people>1:
		if _empty_time<WIPE_DELAY: return
		_empty_time=0.0
		for who in j.players.keys():
			_issue(j,who,"wipe",j.players[who].cp)
		return
	for who in j.players.keys():
		var a=j.players[who]
		var gull=a.get("lost",false)
		if not a.down and not gull: continue
		var expired=a.get("left",0.0)<=0.0011
		if group.people==1:
			if gull or expired or _empty_time>=4.0: _issue(j,who,"return",a.cp)
			continue
		var row=_rally_row(j,a,group)
		if row>a.cp and (gull or expired or (group.mobile==0 and group.finished>0)):
			_issue(j,who,"rally",row)
		elif expired:
			_issue(j,who,"return" if gull else "gull",a.cp)

func step(j,dt:float):
	if not enabled: return
	guide_cd=maxf(0.0,guide_cd-dt)
	_retry_delay=maxf(0.0,_retry_delay-dt)
	_wind_pending=maxf(0.0,_wind_pending-dt)
	var me=j.me
	if me.lost: follow(j)
	if dirty:
		dirty=false
		j.persist()
		j.send_pose(true)
	if j.id==1:
		j.players[1]=j.my_data()
		_host_tick(j,dt)

func decide(j,d:Dictionary,replay:bool=false):
	if not enabled or d.get("level")!=j.r.stage or not d.get("kind") in ORDERS: return
	if not d.get("phase") is int or not d.get("row") is int or not d.get("soak",0) is int: return
	var kind=d.kind
	var mine=replay or d.get("target")==j.id
	if not replay and kind=="lift" and d.get("actor")==j.id:
		j.me.reach_time=2.2
		j.book.mark("revive")
		j.detail.emit("接住了 "+j.player_name(d.target))
	if not mine or phase!=d.phase or busy: return
	var me=j.me
	if kind=="lift" and me.down<=0: return
	if kind=="gull" and (me.lost or me.down<=0): return
	if kind=="rally" and (d.row<0 or d.row>j.r.end or d.row%j.r.length!=0): return
	busy=true
	phase+=1
	dirty=false
	j.offers.erase(j.id)
	j._need_help=false
	var was_lost=me.lost
	var wound=me.down>0
	if kind=="lift":
		me.recover(j.r,true)
		if me.p.y<=j.fog+2.0: j._update_cloud(0.0,true,true)
	else:
		if not was_lost:
			me.rescue_cost(26.0 if j.r.mode==2 else 18.0)
			if not wound: j.local_falls+=1
			j.book.mark("stranded" if wound else "retreat")
		if kind=="wipe":
			me.rescue_cost(8.0)
			for item in [1,2]:
				if d.get("soak",0)&item and me.count(item)>1: me.add(item,-1)
			j.book.mark("wipe")
		if kind=="gull":
			_marker=me.p
			me.become_gull(FLIGHT)
			follow(j)
			j.detail.emit("化身信鸥 · 帮队友指路，抵达下一营地就能汇合")
		else:
			following=0
			var row=maxi(me.cp,d.row) if kind=="rally" else me.cp
			me.rally_at(j.r,row)
			if row==j.r.end: j.pending_finish=true
			if kind=="wipe":
				j.detail.emit("全队返营 · 补给浸水，树莓和绳钉各留最后一份" if d.get("soak",0)>0 else "全队返营 · 额外消耗 8 饱腹")
			elif kind=="rally":
				j.detail.emit("队友在山口接到你了" if row==j.r.end else "在下一营地与队友汇合了")
			elif not was_lost:
				j.detail.emit("带伤返营 · 饱腹 −26" if j.r.mode==2 else "带伤返营 · 饱腹 −18")
	j.players[j.id]=j.my_data()
	busy=false
	if replay: return
	j.persist()
	j.send_pose(true)
