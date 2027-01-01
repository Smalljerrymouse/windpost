extends RefCounted
## One host clock controls each encounter. The only reliable messages are a
## start, a first contact per entrant, or one manual solution. Time advances
## locally on every phone, including the warning and the safe interval.
const R=preload("res://ridge.gd")
const Layout=preload("res://hazard_layout.gd")
const Ground=preload("res://island_ground.gd")
const VERSION=2
const TITLES=["夹脚贝群","灼热岩缝","瘴囊","吊冰锥","引光飞蛾","横风隘","回涌潮沟","流沙","钩丝藤","热气孔","导电杆"]
const ACTIONS=["敲闭贝壳","拨石引水","扎紧囊口","卸下冰锥","点亮引灯","转动风舵","开闸退潮","铺开砂板","解开根结","调低火力","接通地线"]
const TIPS=[
	"看到贝壳晃动就跳开。闭合后踩着跳，可以借力跃高。",
	"跳过发亮的岩缝，或从绳上过。拨石引水后踏上凉石可降温。",
	"瘴囊会在靠近时鼓起。引爆后跑开，等毒雾散去，或吃解毒药再过。",
	"快跑或跳跃会震落冰锥。轻推摇杆慢走，岩棚下也能避开。",
	"飞蛾会消耗口粮。持灯靠近能为全队引开它们，也可点亮引灯。",
	"横风会把人吹偏。按住抓握稳住，转动风舵后在风口滑翔能升高。",
	"潮沟亮起后会把人推回海边。跳过浪头或从侧面开闸。",
	"停步会下陷。一直移动或跳出去，队友可在旁边铺开砂板。",
	"藤丝缠身会减速耗体。跳开、借绳脱身，或让队友解开外侧根结。",
	"热气孔能送你向上，也会积热。调阀后在孔上跳起，安全借力。",
	"靠近导电杆会引雷。跑出范围再等放电，分开站可避免连电。"]
const WARN=["贝壳将合","岩缝发烫","瘴囊鼓起","冰锥松动","飞蛾聚集","横风将至","潮水回涌","沙面下陷","藤丝收紧","热气将喷","导电杆蓄电"]
const LIVE=["贝壳夹脚","岩缝灼热","毒雾弥漫","冰锥坠落","飞蛾偷食","横风","浪头回卷","下陷","钩丝缠身","热气喷发","落雷"]
const DELAY=[.80,1.,1.35,1.4,1.,1.2,1.1,1.25,.50,.95,1.8]
const ACTIVE=[.85,4.6,2.4,.68,5.4,3.6,2.2,4.8,4.4,1.35,.82]
const REST=[13.,17.,32.,36.,21.,16.,19.,12.,16.,10.,25.]
const PAD=[.85,1.25,.75,1.5,1.25,1.25,1.,.16,.90,1.05,1.1]
const H=[.68,.75,2.15,4.2,3.1,5.8,.98,.52,1.05,.85,4.8]
var hazards:Array=[]
var prompt=""
var warning=""
var warning_time=0.
var _owner:WeakRef
var _poll=0.
var _next_action=-1.
var _grip=false
var _before=100.
var _was_ground=false
var _snared=-1
var _depth=0.
var _lift=-1.
var _arm_sound=-1.
var _notice_until=-1.

static func title(zone:int)->String:
	return TITLES[zone] if zone>=0 and zone<TITLES.size() else ""

static func tip(zone:int)->String:
	return TIPS[zone] if zone>=0 and zone<TIPS.size() else ""

func setup(j,old:Variant):
	_owner=weakref(j)
	hazards=[]
	_poll=0.
	_snared=-1
	_depth=0.
	_next_action=-1.
	_lift=-1.
	_arm_sound=-1.
	_notice_until=-1.
	prompt=""
	warning=""
	warning_time=0.
	if j.aboard or not R.is_extended(j.r.code):return
	if old is Array and _restore(j,old):return
	hazards=Layout.plan(j.r,j.express)

func snapshot()->Array:
	var result=[]
	for h in hazards:
		result.append([h.part,h.lane,h.p,h.a,h.b,h.root,h.serial,h.start,h.solved])
	return result

func _restore(j,rows:Array)->bool:
	if rows.size()<6 or rows.size()>12:return false
	var r=j.r
	var restored=[]
	for row in rows:
		if not row is Array or row.size()!=9:return false
		if not row[0] is int or row[0]<0 or row[0]>3 or row[1] not in [0,1]:return false
		if not row[6] is int or row[6]<0 or row[6]>1000000000 or not j._number(row[7]) or not row[8] is bool:return false
		if row[7]>j.clock+2. or row[7]< -100.:return false
		for i in range(2,6):
			var v=row[i]
			if not j._vec(v) or absf(Ground.height(r,row[0],v.x,v.z)-v.y)>.12:return false
			if not Layout._open(r,v,row[0],.74 if i==5 else .26):return false
		if not Layout._avoid(r,j.express,restored,row[2],Layout.RADII[r.zone]):return false
		if row[2].distance_squared_to(row[5])>12.*12.:return false
		var expected=2.*Layout.HALVES[r.zone]
		var line=row[4]-row[3]
		if absf(Vector2(line.x,line.z).length()-expected)>.06:return false
		if Layout.d2(row[2],row[3],row[4])>.01:return false
		if Layout.d2(row[5],row[3],row[4])<pow(Layout.RADII[r.zone]+.3,2):return false
		if Ground.basin(r,row[0]) and not Layout._fits_surface(r,row[2],row[3],row[4],Layout.RADII[r.zone]):return false
		var h=Layout.shape(r,restored.size(),row[0],row[1],row[2],row[3],row[4],row[5])
		h.serial=row[6]
		h.start=row[7]
		h.solved=row[8]
		_phase(j.clock,h)
		restored.append(h)
	hazards=restored
	return true

func _phase(now:float,h:Dictionary):
	if h.solved:
		h.phase=3
		h.left=0.
		h.span=0.
		return
	if h.serial==0:return
	var z=h.kind
	var age=maxf(0.,now-h.start)
	var from=h.phase
	if age<DELAY[z]:
		h.phase=1
		h.span=DELAY[z]
		h.left=h.span-age
	elif age<DELAY[z]+ACTIVE[z]:
		h.phase=2
		h.span=ACTIVE[z]
		h.left=DELAY[z]+h.span-age
		if from!=2:h.hit_time=now
	elif age<DELAY[z]+ACTIVE[z]+REST[z]:
		h.phase=3
		h.span=REST[z]
		h.left=DELAY[z]+ACTIVE[z]+h.span-age
	else:
		h.phase=0
		h.left=0.
		h.span=0.

static func _free(body:Dictionary)->bool:
	return not body.is_empty() and not body.down and not body.done and not body.get("lost",false) and not body.get("bridge",false) and body.s not in ["sit","rope","pulled"]

static func _near(r,h:Dictionary,point:Vector3,pad:float=0.)->bool:
	if absf(point.z-h.p.z)>9.+pad or absf(point.x-h.p.x)>9.+pad:return false
	if Layout.d2(point,h.a,h.b)>pow(h.radius+pad,2):return false
	var y=Ground.height(r,h.part,point.x,point.z)
	if absf(point.y-y)>H[h.kind]+minf(pad,.9) or absf(h.p.y-y)>(6.2 if h.kind in [1,8] else 4.4):return false
	if r.roof(point)<9999. or r.upper_floor(point)>y+.12:return false
	return true

static func _triggers(r,h:Dictionary,body:Dictionary)->bool:
	var z=h.kind
	if not _near(r,h,body.p,PAD[z]):return false
	var speed=body.v.x*body.v.x+body.v.z*body.v.z
	match z:
		0,9:return body.g>=0
		3:return speed>3.08*3.08 or body.s in ["jump","fall"] or absf(body.v.y)>3.6
		7:return body.g>=0 and speed<.85*.85
	return true

static func _can_clear(j,h:Dictionary,body:Dictionary)->bool:
	if h.solved or not _free(body) or body.p.distance_squared_to(h.root)>Layout.ROOT_RANGE*Layout.ROOT_RANGE:return false
	if not j._stable(body):return false
	if j.r.has_meta("drift"):
		if not preload("res://lan_paths.gd").hands(j.r,body.p,h.root):return false
	elif j.r.roof(body.p)<9999.:return false
	var between=h.root.lerp(body.p,.5)
	return absf(Ground.height(j.r,h.part,between.x,between.z)-between.y)<1.1

func nearby()->int:
	if hazards.is_empty() or _owner==null:return -1
	var j=_owner.get_ref()
	if j==null or not j.running or j.aboard or j.me.carried_by or j.me.assist_time>0. or j.clock<_next_action:return -1
	for h in hazards:
		if h.solved or j.me.p.distance_squared_to(h.root)>Layout.ROOT_RANGE*Layout.ROOT_RANGE:continue
		if _can_clear(j,h,j.my_data()):return h.id
	return -1

func interact(id:int=-1)->bool:
	var slot=nearby()
	if slot<0 or (id>=0 and id!=slot):return false
	var j=_owner.get_ref()
	_next_action=j.clock+.66
	return j.command("secure",{"trap":slot})

func allow(j,who:int,d:Dictionary)->bool:
	var slot=d.get("trap")
	if not slot is int or slot<0 or slot>=hazards.size():return false
	var h=hazards[slot]
	var actor=j.players.get(who,{})
	if not _free(actor) or j.rides.values().has(who) or not _can_clear(j,h,d.get("body",actor)):
		return j._reject(who,d,"请在机关旁的排险点站稳")
	var op={"item":0,"delta":0,"credit":"wild","zone":h.kind,"team":j.players.size()>1}
	j._broadcast(who,"wild_clear",{"trap":slot,"serial":h.serial+1,"start":j.clock},{who:op})
	return true

static func valid_credit(op:Dictionary)->bool:
	return op.item==0 and op.delta==0 and op.get("zone") is int and op.zone>=0 and op.zone<TITLES.size() and op.get("team") is bool

static func credit(book,op:Dictionary):
	book.mark("wild_clear")
	book.mark("wild_zone"+str(op.zone))
	if op.team:book.mark("wild_team")

func _host(j,h:Dictionary):
	if h.solved or h.phase not in [0,2]:return
	var source=0
	var lure=false
	var touched=[]
	for who in j.players:
		var body=j.players[who]
		if absf(body.p.z-h.p.z)>10. or not _free(body) or j.rescue.awaiting(who) or j.rides.values().has(who):continue
		if h.kind==4 and body.get("lamp",false) and _near(j.r,h,body.p,1.55):
			lure=true
			source=who
			break
		if h.phase==0:
			if _triggers(j.r,h,body):
				source=who
				if h.kind!=4:break
		elif not h.victims.has(who) and _near(j.r,h,body.p):
			if h.kind in [0,7,9] and body.g<0:continue
			if h.kind==7 and Vector2(body.v.x,body.v.z).length()>.85:continue
			touched.append(who)
	if source!=0:
		var start=j.clock
		if lure:start-=DELAY[4]+ACTIVE[4]+.05
		j._broadcast(source,"wild_begin",{"trap":h.id,"serial":h.serial+1,"start":start,"lure":lure})
	elif not touched.is_empty():
		j._broadcast(1,"wild_touch",{"trap":h.id,"serial":h.serial,"caught":touched})

func apply(j,d:Dictionary)->bool:
	var index=d.get("trap")
	if not index is int or index<0 or index>=hazards.size():return false
	var h=hazards[index]
	if h.solved or not d.get("serial") is int or d.serial<=0 or d.serial>1000000000:return false
	if d.event=="wild_touch":
		if d.serial!=h.serial or not d.get("caught") is Array or d.caught.size()>4:return false
		var affected=false
		for who in d.caught:
			if not who is int or h.victims.has(who):continue
			h.victims[who]=true
			if who==j.id:affected=true
		if affected and _exposed(j.me) and _near(j.r,h,j.me.p,.55):
			h.hit_time=j.clock
			_impact(j,h,d.caught.size())
		return true
	if d.serial<=h.serial or not j._number(d.get("start")):return false
	h.serial=d.serial
	h.start=d.start
	h.victims.clear()
	h.solved=d.event=="wild_clear"
	_phase(j.clock,h)
	if "senses" in j:
		if h.solved:j.senses.mark(j,"settle",h.kind,h.root+Vector3.UP*.54)
		elif h.phase==1 and not d.get("lure",false):
			var height=[.17,.17,.41,clampf(h.get("ceiling",5.6),2.2,16.)-1.4,.47,.54,.24,.12,.46,.23,.73][h.kind]
			j.senses.mark(j,"warn",h.kind,h.p+Vector3.UP*height)
	if h.solved:
		if _snared==h.id:_snared=-1
		if d.actor==j.id or j.me.p.distance_squared_to(h.p)<34.*34.:
			j.detail.emit(j.player_name(d.actor)+" · 已排除"+title(h.kind))
			if not "senses" in j:j.sound.emit("pickup")
		j.refresh.emit()
	elif d.get("lure")==true:
		if j.me.p.distance_squared_to(h.p)<20.*20.:
			j.detail.emit("灯光引开了飞蛾")
			j.sound.emit("item")
	elif _exposed(j.me) and _near(j.r,h,j.me.p,4.):
		if not "senses" in j and j.clock>=_arm_sound:
			j.sound.emit("click")
			_arm_sound=j.clock+1.5
	return true

static func _exposed(p)->bool:
	return p.state!="sit" and not p.lost and not p.did_finish and not p.carried_by and not p.on_bridge and p.down<=0. and p.rope<0 and p.assist_time<=0.

static func _covered(p,z:int)->bool:
	if p.invul>0.:return true
	if p.climate_guard>0. and z in [1,2,3,6,10]:return true
	if p.antidote>0. and z==2:return true
	return false

func _impact(j,h:Dictionary,number:int):
	var p=j.me
	var z=h.kind
	if _covered(p,z) and z!=9:return
	var scale=.5 if p.mode==0 else 1.
	var line=LIVE[z]
	match z:
		0:
			p.spend(9.)
		1:
			p.heat=minf(100.,p.heat+9.*scale)
		2:
			p.bloom=minf(100.,p.bloom+27.*scale)
			if p.mode!=0:p.poison=maxf(8.,p.poison)
			line="吸入瘴气"
		3:
			if p.warm<=0:p.chill=minf(100.,p.chill+20.*scale)
			if p.wall<0:p.injury("被冰锥擦伤")
			else:p.spend(7.)
			return
		4:
			if p.lamp>0.:return
			p.food=maxf(0.,p.food-4.*scale)
		5:
			if _grip or p.powder>0. or p.wall>=0:return
		6:
			if p.warm<=0:p.chill=minf(100.,p.chill+10.*scale)
			p.spend(6.)
		7:
			if p.ground<0:return
			_depth=.48
		8:
			if p.state=="jump":return
			_snared=h.id
		9:
			if p.ground<0 or p.wall>=0 or j.r.roof(p.p)<p.p.y+5.2:return
			p.ground=-1
			p.coy=0.
			p.grace=.16
			p.buffered=0.
			p.jumped=true
			p.fall_from=p.p.y
			p.v.y=12.6
			p.state="jump"
			if p.climate_guard<=0.:p.heat=minf(100.,p.heat+16.*scale)
			_lift=j.clock+1.15
			j.sound.emit("spring")
			line="借热气腾空"
		10:
			p.spend(34. if number>1 else 21.)
			if number>1:line="连电  ·  体力 -34"
			if p.lamp>0.:p.lamp=maxf(0.,p.lamp-8.)
	if j.clock>=_notice_until:
		j.detail.emit(line)
		_notice_until=j.clock+1.7

# The movement controller still performs all collision, jumping and
# recovery. Even a fully caught player retains directional input and can
# use a rope or accept a teammate's pull.
func control(j,move:Vector3,grab:bool)->Vector3:
	var p=j.me
	_before=p.stam
	_was_ground=p.ground>=0
	_grip=grab
	if not _exposed(p) or p.invul>0.:return move
	for h in hazards:
		if h.phase!=2 or not h.victims.has(j.id) or _covered(p,h.kind):continue
		if h.kind==8 and _snared==h.id:
			if _near(j.r,h,p.p,2.4):return move*.63
			continue
		if not _near(j.r,h,p.p):continue
		match h.kind:
			0:
				if p.ground>=0:return move*.45
			5:
				if not grab and p.powder<=0. and p.wall<0:
					var direction=h.b-h.a
					direction.y=0.
					var force=.31 if p.mode==0 or 7 in p.perks else .54
					return (move+direction.normalized()*force).limit_length(1.)
			6:
				if p.ground>=0 and p.climate_guard<=0.:
					return (move*.68+Vector3.BACK*(.42 if p.mode==0 else .71)).limit_length(1.)
			7:
				if p.ground>=0 and _depth>0.:return move*(1.-.34*_depth)
	return move

func _drain(p,rate:float,dt:float):
	# A trap can drain a resting courier without paying twice for climbing.
	if p.boost<=0.:
		p.stam=minf(_before,p.stam)
		p.spend(rate*dt)

func _benefit(j,h:Dictionary,dt:float):
	var p=j.me
	if h.kind not in [0,1,5,9] or not _near(j.r,h,p.p,.18):return
	if h.kind==0 or h.kind==9 and h.solved:
		if _was_ground and p.state=="jump" and p.v.y>4.5 and p.v.y<10. and j.clock>=_lift and j.r.roof(p.p)>p.p.y+5.2:
			p.v.y=10.75 if h.kind==0 else 12.6
			_lift=j.clock+1.15
			j.sound.emit("spring")
	elif h.solved and h.kind==1 and p.ground>=0:
		p.heat=maxf(0.,p.heat-12.*dt)
	elif h.solved and h.kind==5 and p.state=="glide":
		p.glide_air=maxf(p.glide_air,.64)

func _personal(j,dt:float):
	var p=j.me
	warning=""
	warning_time=0.
	prompt=""
	if not _exposed(p):
		_snared=-1
		_depth=0.
		return
	if p.state=="jump" or p.wall>=0 and p.skill_dash>0.:_snared=-1
	var slowed=false
	var sand=false
	for h in hazards:
		if h.phase==0:continue
		if h.phase==3:
			_benefit(j,h,dt)
			continue
		var z=h.kind
		if not _near(j.r,h,p.p,3.35):continue
		if not _covered(p,z) and (warning.is_empty() or h.left<warning_time):
			warning=WARN[z] if h.phase==1 else LIVE[z]
			warning_time=h.left
		if h.phase!=2 or not h.victims.has(j.id) or _covered(p,z):continue
		if z==8 and _snared==h.id and _near(j.r,h,p.p,2.4):
			slowed=true
			_drain(p,10. if p.wall<0 else 3.5,dt)
			continue
		if not _near(j.r,h,p.p):continue
		var scale=.5 if p.mode==0 else 1.
		match z:
			1:
				p.heat=minf(100.,p.heat+12.*dt*scale)
				_drain(p,8.,dt)
			4:
				if p.lamp<=0.:p.food=maxf(0.,p.food-2.8*dt*scale)
			7:
				if p.ground>=0 and Vector2(p.v.x,p.v.z).length()<.85:
					_depth=minf(1.,_depth+dt*.75)
					sand=true
					_drain(p,15.*_depth,dt)
	if not sand:_depth=maxf(0.,_depth-2.2*dt)
	if not slowed:_snared=-1
	var root=nearby()
	if root>=0:prompt=ACTIONS[hazards[root].kind]

func step(j,dt:float):
	if hazards.is_empty():return
	_poll-=dt
	var host=j.id==1 and _poll<=0.
	if host:
		_poll=.05
		j.players[1]=j.my_data()
	for h in hazards:
		if h.serial>0 and not h.solved:_phase(j.clock,h)
		if host:_host(j,h)
	_personal(j,dt)
