extends RefCounted
## Two real pan occupants, two different owners, one meal. Each cook
## holds their original slot in escrow until the same reliable decision.
const Kitchen=preload("res://drift_kitchen.gd")
const U=Vector3.UP
var rounds={}
var _timers={}
var _locks={}

func step(j):
	var c=j.crew
	for token in rounds.keys():
		var job=rounds[token]
		if c._time>=job.until or not j.players.has(job.a.owner) or not j.players.has(job.b.owner):_cancel(j,job)
	if j.lan.peers().is_empty() or c._pulse>0.:return
	var stove=j.dispatch.bait.kitchen
	var plates={}
	for who in j.players:
		var view=c._picture(j) if who==1 else c.others.get(who,{}).get("view")
		if view==null:continue
		for row in view[5]:
			if not row[6] or not row[7] or row[5]<.08 or row[5]>57.:continue
			var pan=stove.hearth(row[2],.12)
			if pan<0 or _locks.has(pan) or _timers.get(pan,0.)>c._time:continue
			var uid=(who<<32)|row[0]
			if c._busy.has(uid):continue
			var entry={"key":row[0],"owner":who,"item":row[1],"uid":uid,"age":row[5],"pan":pan,"at":stove.fires[pan]}
			if not plates.has(pan):plates[pan]=[]
			plates[pan].append(entry)
	for pan in plates:
		var rows=plates[pan]
		if rows.size()<2:continue
		rows.sort_custom(func(x,y):return x.age>y.age if x.age!=y.age else x.owner<y.owner)
		# Prefer a compatible pair on simultaneous arrivals.
		var a=rows[0]
		var found=false
		for i in range(1,rows.size()):
			var b=rows[i]
			if a.owner==b.owner:continue
			var dish=Kitchen.mix(a.item,b.item,"ember")
			if dish==0:continue
			_start(j,a,b,dish)
			found=true
			break
		if not found:
			var last=rows.back()
			if last.owner==a.owner:continue
			_timers[pan]=c._time+.39
			if last.owner==1:bounce(j,last)
			else:c._emit(j,last.owner,"off_pan",last,true)

func bounce(j,d):
	var b=j.dispatch.bait
	var s=b.by_id(d.get("key",-1))
	if s==null or s.pan<0 or s.pan!=d.get("pan") or s.body.item!=d.get("item"):return
	s.woken=true
	s.pan=-1
	s.body.kick(Vector3(.85,1.9,1.87))
	b._dirty=true
	b.cue(j,"bump",s.body.point,"lid_tap",7)

func _start(j,a,b,dish):
	var c=j.crew
	c._token+=1
	var t=c._token
	var job={"id":t,"a":a,"b":b,"dish":dish,"pending":[a.owner,b.owner],"until":c._time+4.5}
	rounds[t]=job
	_locks[a.pan]=t
	a.serve=true
	for x in [a,b]:
		c._busy[x.uid]=true
		x.token=t
	for x in [a,b]:
		if not rounds.has(t):break
		if x.owner==1:c._reserve(j,x)
		else:c._emit(j,x.owner,"reserve",x,true)

func _release(c,job):
	for x in [job.a,job.b]:c._busy.erase(x.uid)
	rounds.erase(job.id)
	_locks.erase(job.a.pan)
	_timers[job.a.pan]=c._time+.33

func _cancel(j,job):
	var c=j.crew
	_release(c,job)
	for x in [job.a,job.b]:
		if x.owner==1:c._debit(j,job.id,true)
		elif j.players.has(x.owner):c._emit(j,x.owner,"refund",{"token":job.id},true)

func reply(j,who,d):
	var job=rounds[d.token]
	if who not in job.pending:return
	if d.get("ok")!=true or not j.players.has(job.a.owner) or not j.players.has(job.b.owner):
		_cancel(j,job)
		return
	if who==job.a.owner:
		# Give the result its own ID. A stale touch aimed at the raw
		# ingredient must never collect a new dish after the swap.
		if not d.get("serve") is int or d.serve<=0 or d.serve>100000000 or d.serve==job.a.key:
			_cancel(j,job)
			return
		job.serve=d.serve
	job.pending.erase(who)
	if not job.pending.is_empty():return
	var effects={}
	for part in [job.a,job.b]:
		var op=j._op(0,0,"ground")
		op.merge({"key":part.key,"stage":j.r.stage,"token":job.id,"plate":job.dish if part.owner==job.a.owner else 0,"pan":part.pan,"serve":job.serve if part.owner==job.a.owner else 0})
		effects[part.owner]=op
	_release(j.crew,job)
	j._broadcast(job.a.owner,"potluck",{"target":job.b.owner,"pan":job.a.pan},effects)

static func valid(op):
	return op.get("plate") is int and (op.plate==0 or op.plate in Kitchen.HOT) and op.get("pan") is int and op.pan>=0 and op.pan<5 and op.get("serve") is int and ((op.plate==0 and op.serve==0) or (op.plate>0 and op.serve>0 and op.serve<=100000000 and op.serve!=op.get("key")))

static func finish(j,op):
	var b=j.dispatch.bait
	var s=b.reserved.get(op.token)
	if s!=null and s.id==op.key and s.pan==op.pan and op.plate>0:
		s.id=op.serve
		s.body._profile(op.plate)
		s.bruised=true
		s.held=0.
		b.slots.append(s)
	j.crew._debit(j,op.token,false)
	j.book.mark("cook")

static func replay(rows,index,op):
	if op.plate==0:
		rows.remove_at(index)
		return
	var s=rows[index]
	if s.get("body") is Dictionary and s.get("pan")==op.pan:
		s.id=op.serve
		s.body.item=op.plate
		s.held=0.
		s.bruised=true
