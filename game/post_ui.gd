extends RefCounted
## In the field, touch the objects on the counter or the single parcel
## already in hand. No ticket page, input lock, timer pause or item hints.
const HOLD=.52
const TINT=[Color.WHITE,Color("8cd7ff"),Color("ff9863"),Color("ffe497"),Color("f7d1a0")]
const TOKENS=preload("res://swift_tokens.png")
const PRESS="post|hand"
var _aim=null
var _ticket=null
var _sequence=-1
var _finger=-1
var _seconds=0.
var _start=Vector2.ZERO
var _away=false
var _start_ms=0

func reset():
	if _aim!=null:_aim.aiming=false
	_aim=null
	_ticket=null
	_sequence=-1
	_finger=-1
	_seconds=0.

func _available(u)->bool:
	var j=u.sim
	if u.page!="play" or not j or not j.running or j.aboard or j.dispatch==null:return false
	var p=j.me
	return p!=null and p.solo_footwork and not u.tide_ui.aiming \
		and not p.lost and not p.did_finish and not p.carried_by and p.down<=0 and not j.cables.riding

func aiming()->bool:return _aim!=null
func busy()->bool:return _aim!=null or _finger>=0
func tracking(index:int)->bool:return index>=0 and _finger==index

func food(u,item:int):
	if not _available(u) or busy():return
	var b=u.sim.dispatch.bait
	if not b.ready(u.sim,item):return
	_ticket=u.sim.dispatch
	_sequence=b.serial()
	b.item=item
	_aim=b
	b.aiming=true

func sync(u):
	if not busy():return
	if not _available(u) or _ticket!=u.sim.dispatch or (not _ticket.active_kind() and _aim!=_ticket.bait):
		reset()
		return
	var c=_aim if _aim!=null else _ticket.cast
	if _aim!=null:
		if not c.aiming or c.serial()!=_sequence or not c.can_send(u.sim,_ticket):reset()
	elif c.state==c.RETURNING or c.away()!=_away:
		reset()
	elif c.serial()!=_sequence:
		# It is the same mail if it landed while the caller was holding.
		if _away and c.state==c.LANDED and c.serial()==_sequence+1:_sequence=c.serial()
		else:reset()

func begin(u,index:int,pos:Vector2):
	if busy() or not _available(u):return
	var d=u.sim.dispatch
	if not d.active_kind() or d.cast.state==d.cast.RETURNING:return
	_finger=index
	_start=pos
	_seconds=0.
	_start_ms=Time.get_ticks_msec()
	_ticket=d
	_sequence=d.cast.serial()
	_away=d.cast.away()

func move(index:int,pos:Vector2):
	if tracking(index) and _start.distance_squared_to(pos)>32.*32.:reset()

func _hold(u):
	var d=_ticket
	var call=_away
	reset()
	if call:d.cast.recall(u.sim,d)
	elif d.station(u.sim)!=d.origin and d.can_brace(u.sim):d.brace(u.sim)
	u.hits.clear()

func tick(u,dt:float):
	sync(u)
	if _finger<0:return
	_seconds+=minf(.08,dt)
	if _seconds>=HOLD:_hold(u)

func finish(u,index:int,pos:Vector2):
	move(index,pos)
	sync(u)
	if not tracking(index):return
	if u.find_hit(pos)!=PRESS:
		reset()
		return
	if _seconds>=HOLD or Time.get_ticks_msec()-_start_ms>=HOLD*1000.:
		_hold(u)
		return
	var lift=not _away
	reset()
	if lift:action(u,"post|aim")

func basket(u):
	if busy() or not _available(u):return
	var d=u.sim.dispatch
	var at=d.station(u.sim)
	if at>=0 and at==d.nest.part and not d.active_kind():
		action(u,"post|take|%d|%d"%[at,d.NEST])

static func token(u,x:float,y:float,w:float,tile:int):
	u.draw_texture_rect_region(TOKENS,Rect2(x-w*.5,y-w*.5,w,w),Rect2(tile*128.,0.,128.,128.))

func key(u,shift:bool):
	if not _available(u) or _finger>=0:return
	var d=u.sim.dispatch
	var at=d.station(u.sim)
	if aiming():
		action(u,"post|close" if shift else "post|send")
	elif not d.active_kind():
		if at>=0 and not d.finished(at):action(u,"post|take|%d|%d"%[at,d.offers(at)[int(shift)]])
	elif d.cast.away():
		if shift:d.cast.recall(u.sim,d)
	elif not shift:action(u,"post|aim")
	elif at==d.origin:action(u,"post|return|%d|%d"%[at,d.active_kind()])
	elif d.can_brace(u.sim):d.brace(u.sim)

func action(u,k:String):
	if k=="post|close" or not _available(u):
		reset()
		return
	if _finger>=0:return
	var j=u.sim
	var d=j.dispatch
	if aiming():
		sync(u)
		if aiming() and k=="post|send" and is_instance_valid(u.view.cam):
			_aim.send(j,d,-u.view.cam.global_basis.z)
		reset()
		return
	if k=="post|aim":
		if d.cast.can_send(j,d):
			_ticket=d
			_sequence=d.cast.serial()
			_aim=d.cast
			_aim.aiming=true
		return
	var at=d.station(j)
	if at<0 or d.finished(at) or d.cast.away():return
	var held=d.active_kind()
	if held:
		if k=="post|return|%d|%d"%[at,held] and d.cancel(j):j.sound.emit("post_drop")
	else:
		for kind in d.offers(at):
			if k=="post|take|%d|%d"%[at,kind]:
				d.accept(j,kind)
				return

func _risk(u,kind:int,x:float,y:float):
	var ink=TINT[kind]
	if kind==4:
		u.glyph("guard",x,y,11,ink)
	elif kind==3 and u.has_method("jewel"):
		u.jewel("bell",x,y,27.,Color("ffe5b8"))
	elif kind==3:
		# Cracked bell, with a separate clapper to read even at phone size.
		u.poly([x-12,y+7,x-8,y,x-7,y-7,x-3,y-11,x+3,y-11,x+7,y-7,x+8,y,x+12,y+7],ink)
		u.sl(x+2,y-10,x-2,y-2,u.INK,2)
		u.sl(x-2,y-2,x+2,y-2,u.INK,2)
		u.sl(x+2,y-2,x-1,y+5,u.INK,2)
		u.circle(x,y+11,2.5,ink)
	else:
		u.glyph("drop" if kind==1 else "flame",x,y,14,ink)

func _parcel(u,x:float,y:float):
	if u.has_method("jewel"):
		u.jewel("parcel",x,y,37.)
		return
	u.rect(x-14,y-10,28,23,u.GOLD,4)
	u.rect(x-15,y-12,30,8,u.SUN,3)
	u.sl(x-14,y-4,x+14,y-4,u.NAVY,2)
	u.rect(x-3,y-12,6,25,u.PAPER,1)
	u.circle(x,y-3,5,u.RED)

func _bird(u,x:float,y:float,span:float,tint):
	if u.has_method("jewel"):
		u.jewel("bird",x,y,span*2.17,Color("77ffee") if tint==u.AQUA else Color("ffe4af"))
		return
	var top=y-span*.4
	u.poly([x-span,y-span*.19,x-span*.55,top,x,y-span*.08,
		x+span*.55,top,x+span,y-span*.19,x+span*.57,y-span*.16,
		x+span*.16,y+span*.19,x,y+span*.41,x-span*.16,y+span*.19,
		x-span*.57,y-span*.16],tint)
	u.circle(x,y,span*.2,tint)

# A thread on the condition ring marks the intact delivery threshold.
# Tint only the portion at stake. The cost is quoted by the action itself,
# never paid here. Idle parcels remain quiet unless recall is a real risk.
static func forecast(j,d,pressing:bool)->float:
	var c=d.cast
	if not c.away() or c.state==c.RETURNING or j.me.rope==0 or d.integrity<=0.:return 0.
	if not pressing and d.active_kind()==d.NEST and c.state==c.LANDED and d.nest.strap.visible_line(d) and j.available_rope()==0:
		return d.nest.strap.COST
	var charge=c.price(j)
	if d.integrity>=70. and d.integrity-charge<70.:return charge
	return float(charge) if pressing else 0.

func _stitch(u,x:float,y:float,d,health:float,pressing:bool):
	var fee=forecast(u.sim,d,pressing)
	if fee>0.:
		var rest=maxf(0.,health-fee*.01)
		var from=-PI*.5+TAU*rest
		var end=-PI*.5+TAU*health
		var crossing=d.integrity>=70. and d.integrity-fee<70.
		u.draw_arc(Vector2(x,y),26.,from,end,14,u.RED if crossing else u.GOLD,4.8,true)
		if crossing:
			for f in [.22,.51,.8]:
				var a=lerpf(from,end,f)
				u.draw_arc(Vector2(x,y),26.,a-.028,a+.028,4,u.LIGHT,4.,true)
	var s=Vector2.from_angle(-PI*.5+TAU*.7)
	var b=Vector2(x,y)
	u.draw_line(b+s*21.,b+s*31.,u.INK,5.,true)
	u.draw_line(b+s*22.,b+s*30.,u.LIGHT,2.6,true)

func _button(u,x:float,y:float,d,kind:int):
	var c=d.cast
	var returning=c.state==c.RETURNING
	var pressing=_finger>=0 and (c.away() or (d.station(u.sim)!=d.origin and d.can_brace(u.sim)))
	u.circle(x,y,27,u.TEAL if pressing else u.GLASS)
	if pressing and _seconds>.12:
		if c.away():_bird(u,x,y,18.,u.SUN)
		else:u.glyph("guard",x,y,15,u.SUN)
	elif kind==d.NEST:
		var n=d.nest
		var y0=y-2.*n.echo*absf(sin(n.echo*PI*2.))
		token(u,x,y0,42.,3 if n.hungry else n.phase())
		if n.warming and not n.live() and d.integrity>0.:
			var angle=sin(u.sim.clock*5.)*.15
			u.draw_arc(Vector2(x,y),20.5,3.54+angle,4.28+angle,12,u.SUN,2.,true)
			u.draw_arc(Vector2(x,y),20.5,5.14-angle,5.89-angle,12,u.SUN,2.,true)
	else:_parcel(u,x,y)
	u.rim(x,y,26,u.INK,4)
	var health=clampf(d.integrity*.01,0.,1.)
	if health>0.:
		u.draw_arc(Vector2(x,y),26,-PI*.5,-PI*.5+TAU*health,48,u.AQUA if d.integrity>=70. else u.RED,4.,true)
		_stitch(u,x,y,d,health,pressing)
	else:
		u.sl(x-11,y+13,x+11,y-13,u.RED,4)
	if pressing:
		u.draw_arc(Vector2(x,y),32,-PI*.5,-PI*.5+TAU*minf(1.,_seconds/HOLD),44,u.SUN,4.,true)
	elif c.away():
		u.circle(x+19,y+17,12,u.NAVY)
		_bird(u,x+19,y+17,10.,u.AQUA if returning else u.SUN)
	elif health>0. and (d.wrap>0. or d.ready):
		u.circle(x+19,y+17,11,u.NAVY)
		u.glyph("guard",x+19,y+17,10,u.AQUA if d.wrap>0. else u.SUN)
	if health>0. and d.wrap<=0. and d.strain>0.:
		u.circle(x-21,y-18,16,u.NAVY)
		_risk(u,kind,x-21,y-18)
	u.hit(PRESS,x-38,y-38,76,76)

func _throw_buttons(u,x:float,y:float,flip:bool):
	# A thumb can look freely. Only the parcel itself commits the throw.
	var side=1. if flip else -1.
	var frame=u._touch_begin("close",x+side*93,y) if u.has_method("_touch_begin") else []
	u.round_button("post|close",x+side*93,y,27,"close")
	if not frame.is_empty():u._touch_end(frame)
	frame=u._touch_begin("post",x,y) if u.has_method("_touch_begin") else []
	if _aim==_ticket.bait:
		if u.has_method("_watch"):u._watch(u.RUBY,x,y,36.,u.active("post|send"),1.)
		else:u.circle(x,y,35,u.GOLD)
		u.atlas(u.loot,_aim.item-1,x,y,52)
	elif u.has_method("dispatch_face"):
		u.dispatch_face(x,y,u.active("post|send"))
	else:
		var col=u.SUN if u.active("post|send") else u.GOLD
		u.circle(x,y,35,col)
		u.rim(x,y,35,u.LINE,2)
		u.sl(x-15,y+2,x+1,y-15,u.INK,4)
		u.sl(x+1,y-15,x+15,y+2,u.INK,4)
		_parcel(u,x,y+7)
	u.hit("post|send",x-41,y-41,82,82)
	if not frame.is_empty():u._touch_end(frame)

func draw(u):
	if not _available(u):
		reset()
		return
	sync(u)
	var d=u.sim.dispatch
	var k=d.active_kind()
	if not k and not aiming():return
	var flip=u.book.prefs.left
	var thumb=u.left+67. if flip else u.right-67.
	var height=u.bottom-350.
	if aiming():_throw_buttons(u,thumb,height,flip)
	else:
		var frame=u._touch_begin("post",thumb,height) if u.has_method("_touch_begin") else []
		_button(u,thumb,height,d,k)
		if not frame.is_empty():u._touch_end(frame)
