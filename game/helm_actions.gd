extends RefCounted
# Resolve existing, validated game actions. Never grant an item from the HUD.
const AID=["revive","drop","accept"]
var point_key=""
var pointed=Vector2.ZERO
var started=0

func reset():
	point_key=""

func begin(u,pos:Vector2):
	point_key=u._world_action(pos)
	pointed=pos
	started=Time.get_ticks_msec()

func release(u,pos:Vector2):
	var k=point_key
	reset()
	if k=="" or pos.distance_to(pointed)>16. or k!=u._world_action(pos):return
	if k=="pact|low" and Time.get_ticks_msec()-started>=400:k="pact|high"
	u.activate(k)

func nearby(u)->String:
	var j=u.sim
	var ctx=u.context_key()
	var k="" if ctx.is_empty() else ctx[0]
	if k in AID:return k
	if not j.aboard and j.pouch.wants(j):return "pact|accept"
	if j.pouch.signals.offer(j,j.id):return "pact|answer"
	if j.aboard:
		if k!="":return k
		var r=j.r
		if r.in_museum(j.me.p) or r.on_stairs(j.me.p):return ""
		var hot=r.near_spot(j.me.p,3.25)
		return u.DECK_KEYS[hot] if hot>=0 else ""
	return k

func interact(u):
	var j=u.sim
	if j.me.down>0 or j.cables.riding:return
	if u.post_ui.aiming():u.activate("post|send");return
	if u.tide_ui.aiming:u.activate("pact|float");return
	var k=nearby(u)
	if k in AID or k in ["pact|answer","pact|accept"]:u.activate(k);return
	var pos=Vector2(u.X,u.Y)
	begin(u,pos)
	if point_key!="":return
	if k.begins_with("crate|"):open_seal(u,0)
	elif k!="":u.activate(k)

func open_seal(u,side:int):
	var j=u.sim
	var tile=j.cargo.nearby(j)
	if tile<0:return
	u.cargo_ui.focus(j,tile)
	u.activate(u.cargo_ui.key(tile,side))

func rope(u):
	var j=u.sim
	var p=j.me
	if p.sling.active:return
	var id=j.available_rope()
	if id==0 and j.dispatch!=null:
		u.activate("ribbon|%d"%j.dispatch.cast.serial())
	elif id<0 and p.wall>=0:
		if p.sling.can_set(p):u.activate("sling")
	elif id>=0 or (p.count(2)>0 and p.can_grip_rope()):
		u.activate("rope")

func perform(u,a:String):
	var j=u.sim
	var me=j.me
	if a=="clean":
		u.helm.clean=not u.helm.clean
		u.hits.clear()
		return
	if a=="camera":u.activate("pref|fp|"+str(int(not u.book.prefs.fp)));return
	if a=="center":u.activate("center");return
	if me.did_finish:
		if a in ["ready","act"]:u.activate("summary")
		elif a=="cycle":u.activate("cycle_watch")
		return
	if me.lost:
		if a=="cycle":u.activate("next_gull")
		elif a in ["act","help"]:u.activate("send_wind")
		return
	if me.down>0:return # Early respawn needs a deliberate Pause > Retry.
	if a=="team":u.activate("showteam");return
	if a=="signal":u.activate("call");return
	if j.cables.riding:return
	if a=="help":
		var target=u.context_key()
		if not target.is_empty() and target[0] in AID:u.activate(target[0])
		elif u.lan.online():u.activate("reach")
		return
	if me.carried_by:
		if a=="act":u.activate("drop")
		return
	if a=="act":interact(u);return
	if a=="jump":u.tap=true;return
	if a=="laugh":u.activate("laugh");return
	if a=="passport":u.activate("passport");return
	if j.aboard:
		match a:
			"ready":u.activate("bell" if j.id==1 else "toggle_ready")
			"route":u.activate("setup" if j.id==1 else "locked")
			"museum":u.activate("upstairs" if j.r.in_museum(me.p) else "museum")
			"pouch","other","meal":
				if j.pouch.at_table(me.p):u.activate({"pouch":"pact|chirp","other":"pact|high","meal":"pact|low"}[a])
				else:u.optional_note("离航海桌太远")
		return
	var b=u.helm.belt
	match a:
		"bag":u.activate("bag")
		"rope":rope(u)
		"throw":b.press(u)
		"use":
			if b.active():b.cancel(u)
			elif u.post_ui.aiming():u.activate("post|send")
			elif u.tide_ui.aiming:u.activate("pact|float")
			else:b.use(u)
		"slot1","slot2","slot3","slot4":b.pick(u,int(a.right(1)))
		"next","prev":b.wheel(u,1 if a=="next" else -1)
		"mail","protect","nest":
			if u._solo_field() and j.dispatch!=null:
				if a=="nest":u.post_ui.basket(u)
				else:u.post_ui.key(u,a=="protect")
		"other":open_seal(u,1)
		"recipient":
			var tile=j.cargo.nearby(j)
			if tile>=0:u.activate("recipient|%d"%tile)
		"pouch":
			if j.pouch.live and j.pouch.can_take(j):u.activate("pact|take")
			elif j.pouch.live or j.is_camp():u.activate("kit")
			else:u.optional_note("回到营地领取漂邮袋")
		"meal":
			if j.is_camp() and j.pouch.live and j.pouch.nearby(j,j.id) and "meal" in j.pouch.slots and not j.pouch.filling:u.activate("kit|galley")
