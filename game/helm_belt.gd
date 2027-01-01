extends RefCounted
## Desktop-only, local selection. The pack, pinned snack, save and network
## packet still belong to their original owners. No item moves on key-down.
const Bag=preload("res://inventory.gd")
const R=preload("res://ridge.gd")
const FADE=.38
const TAP=.16
const FULL=.82
const VISIBLE=2.35
const STEP=82.
const PAPER=Color("fff1cc")
const BRASS=Color("f1c26d")
const INK=Color("081922")
const SEA=Color("102c38")

var _actor=0
var _pinned=-1
var _order=[]
var _index=0
var _holding=null
var _ticket=-1
var _held_item=0
var _start=0
var _duration=0.
var _left=0.
var _note=""
var _note_left=0.

func active()->bool:return _holding!=null

func _field(u)->bool:
	if u.page!="play" or u.sim==null:return false
	var j=u.sim
	if not j.running or j.aboard or j.waiting_start or j.me==null or j.dispatch==null:return false
	var p=j.me
	return p.solo_footwork and not p.lost and not p.did_finish and p.down<=0. and not p.carried_by and not j.cables.riding

func _free(u)->bool:
	return _field(u) and not u.post_ui.busy() and not u.tide_ui.aiming

# Keep the same item selected across pickups, recipes, transfers and catches.
# Sorting again on every frame would shuffle the 1-4 keys while a player aims.
func _sync(u):
	var p=u.sim.me
	var pin=Bag._pin(u)
	if _actor!=p.get_instance_id():
		cancel(u)
		_actor=p.get_instance_id()
		_order.clear()
		_index=0
		_pinned=-1
		_left=0.
		_note_left=0.
	var prior=_order[_index] if _index<_order.size() else 0
	var dirty=false
	for i in range(_order.size()-1,-1,-1):
		if p.count(_order[i])<=0:
			_order.remove_at(i)
			dirty=true
	var additions=[]
	for k in p.pack:
		if k is int and k>0 and k<R.ITEMS.size() and k!=4 and p.count(k)>0 and not _order.has(k):additions.append(k)
	if not additions.is_empty():
		additions.sort()
		_order.append_array(additions)
		dirty=true
	if _pinned!=pin:
		if _order.has(pin):
			_order.erase(pin)
			_order.push_front(pin)
			prior=pin
		if _pinned!=-1:_show()
		_pinned=pin
		dirty=true
	if dirty:
		var keep=_order.find(prior)
		_index=keep if keep>=0 else clampi(_index,0,maxi(0,_order.size()-1))

func current(u)->int:
	if not _field(u):return 0
	_sync(u)
	return _order[_index] if not _order.is_empty() else 0

func _show():
	_left=VISIBLE
	_note_left=0.

func _hint(u,zh:String,en:String):
	_show()
	_note=en if u.lexicon.english else zh
	_note_left=1.12

func pick(u,n:int)->bool:
	if n<1 or n>4:return false
	if active():cancel(u)
	if not _free(u):return false
	_sync(u)
	_show()
	var next=_index-_index%4+n-1
	if next<_order.size():_index=next
	return true

func wheel(u,direction:int)->bool:
	if direction==0:return false
	if active():cancel(u)
	if not _free(u):return false
	_sync(u)
	_show()
	if not _order.is_empty():_index=posmod(_index+signi(direction),_order.size())
	return true

func use(u)->bool:
	if active():return cancel(u)
	if not _free(u):return false
	var item=current(u)
	_show()
	if item>0:
		Bag._use(u,item)
		if _field(u):_sync(u)
	return true

func press(u)->bool:
	if active():return true
	if not _free(u):return false
	var item=current(u)
	_show()
	if item==0:return true
	var b=u.sim.dispatch.bait
	if not b.throwable(item):
		_hint(u,"不能投掷","Can't throw this")
		return true
	if not b.room():
		_hint(u,"地面已满","Pick up a loose item first")
		return true
	if not b.ready(u.sim,item):
		_hint(u,"暂时无法投掷","Can't throw right now")
		return true
	u.post_ui.food(u,item)
	if not b.aiming or not u.post_ui.aiming():return true
	_holding=b
	_held_item=item
	_ticket=b.serial()
	_start=Time.get_ticks_usec()
	_duration=0.
	b.set_strength(0.)
	return true

func _owned(u)->bool:
	return active() and u.post_ui._aim==_holding and _holding.item==_held_item and u.post_ui._sequence==_ticket

func _valid(u)->bool:
	if not _field(u) or not _owned(u) or u.tide_ui.aiming or _actor!=u.sim.me.get_instance_id():return false
	var j=u.sim
	return j.dispatch.bait==_holding and _holding.aiming and _holding.serial()==_ticket and _holding.can_send(j,j.dispatch)

func cancel(u)->bool:
	if not active():return false
	_holding.set_strength(1.)
	if _owned(u):u.post_ui.reset()
	_holding=null
	_ticket=-1
	_held_item=0
	_duration=0.
	return true

func _charge()->float:
	var held=maxf(_duration,float(Time.get_ticks_usec()-_start)*.000001)
	return smoothstep(TAP,FULL,held)

func release(u)->bool:
	if not active():return false
	if not _valid(u) or not is_instance_valid(u.view.cam):return cancel(u)
	var b=_holding
	b.set_strength(_charge())
	# send() owns collision, quota, pin tether, save and rollback. Do not
	# consume a second copy locally or turn a rejected throw into a discard.
	var sent=b.send(u.sim,u.sim.dispatch,-u.view.cam.global_basis.z)
	cancel(u)
	_show()
	if sent:
		u.sim.send_pose(true)
		if _field(u):_sync(u)
	else:_hint(u,"未抛出","Throw cancelled")
	return true

func tick(u,dt:float):
	_left=maxf(0.,_left-dt)
	_note_left=maxf(0.,_note_left-dt)
	if not active():return
	if not _valid(u):
		cancel(u)
		return
	_duration+=clampf(dt,0.,.12)
	_holding.set_strength(_charge())
	_left=VISIBLE

func _key(u,id:String)->String:
	return u.helm.keys.key(id,u.lexicon.english)

func _text(u,x,y,text:String,n:int,width:float,ink:Color):
	while n>11 and u.text_width(text,n)>width:n-=1
	var s=text
	if u.text_width(s,n)>width:
		while not s.is_empty() and u.text_width(s+"…",n)>width:s=s.left(-1)
		s+="…"
	u.ct(x,y,s,n,ink)

func draw(u):
	if (_left<=0. and not active()) or not _field(u):return
	var item=current(u)
	if _left<=0. and not active():return
	var alpha=smoothstep(0.,FADE,_left)
	var start=_index-_index%4
	var edge=u.right-13.
	var top=u.bottom-83.+(1.-alpha)*7.
	var left=edge-STEP*4
	var gold=Color(BRASS,alpha)
	var paper=Color(PAPER,alpha)
	# Rounded backgrounds use Ink's style cache. Bound it to 13 alpha steps.
	var a=roundf(alpha*12.)/12.
	var focus=active()
	var caption=_note if _note_left>0. else (R.ITEMS[item] if item else ("Empty" if u.lexicon.english else "空"))
	var key=_key(u,"throw" if focus else "use")
	var pages=ceili(_order.size()/4.)
	var page="  %d/%d"%[int(start/4)+1,pages] if pages>1 else ""
	var header=key+"   ·   "+u.local_text(caption)+page
	u.rect(left+2,top-32,STEP*4-4,27,Color(INK,.84*a),8)
	_text(u,left+STEP*2,top-19,header,17,STEP*4-20,gold if focus else paper)
	if focus:
		var amount=_charge()
		u.sl(left+6,top-4,edge-6,top-4,Color(INK,.7*alpha),4.)
		if amount>.001:u.sl(left+6,top-4,left+6+(STEP*4-12)*amount,top-4,paper if amount>=.999 else gold,3.)
	for k in 4:
		var i=start+k
		var x=left+k*STEP+2.
		var selected=i==_index and item>0
		var w=STEP-4.
		u.rect(x,top,w,70,Color(SEA,(.93 if selected else .72)*a),10,2 if selected else 1,Color(BRASS if selected else PAPER,(1. if selected else .32)*a))
		if i<_order.size():
			var id=_order[i]
			var src=Rect2(((id-1)%4)*128,int((id-1)/4)*128,128,128)
			if u.loot!=null:u.draw_texture_rect_region(u.loot,Rect2(x+18,top+14,48,48),src,Color(Color.WHITE,alpha))
			var count=u.sim.me.count(id)
			u.rt(x+w-5,top+58,str(count),16,paper,3,Color(INK,alpha))
		var label=_key(u,"slot"+str(k+1))
		var kw=clampf(u.text_width(label,14)+10.,20.,w-6.)
		u.rect(x+3,top+3,kw,18,Color(INK,.88*a),6)
		_text(u,x+3+kw*.5,top+12,label,14,kw-4,gold if selected else paper)
