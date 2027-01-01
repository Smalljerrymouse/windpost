extends RefCounted
const Bag=preload("res://tide_pouch.gd")
const Dish=preload("res://tide_recipe.gd")
const Icon=preload("res://tide_icons.gd")
const R=preload("res://ridge.gd")
const PINS=[
	["tide_leg","捎你一程","带阿沫从海岸走完一段","gull"],
	["tide_reply","山谷回信","上岸后，给螺声一个回应","shell"],
	["tide_step","水上歇脚","落在浮锚上","float"],
	["tide_ember","余火不熄","把饭焙成炭，拿来取暖","meal"],
	["tide_pass","接好这袋信","与队友完成一次交接","pouch"],
	["tide_dinner","一起开饭","和身边的队友分一餐","meal"],
	["tide_ferry","你先过去","踩上队友放的浮锚","float"],
	["tide_light","海鸥的灯塔","阿沫从海岸陪到最后","gull"]]
var selected=[]
var unpin=false
var char_ask=false
var page=0
var ingredient=0
var aiming=false
var _target=Vector3.INF
var _next=0
var _return="play"
var _serial=-1
var _message=""
var _expires=0.

func refresh(u):
	aiming=false
	unpin=false
	char_ask=false
	_message=""
	page=0
	_serial=u.sim.pouch.serial
	var p=u.sim.pouch
	selected=p.slots.duplicate() if p.live else ["gull","shell"]

func modal(u,sub:String):
	refresh(u)
	u.timer=0.
	var j=u.sim
	if sub=="auto":
		if j.aboard:return
		sub="rig" if not j.pouch.live else "pouch"
	if sub=="tides":
		_return=u.page if u.page in ["passport","pouch","rig","galley"] else "play"
	elif sub=="galley":
		var available=Dish.options(j.me.pack)
		ingredient=available.front() if not available.is_empty() else 0
	u.change(sub)

func _msg(u,text:String):
	_message=text
	_expires=u.age+2.8

func _send(u,verb:String,data:Dictionary={},close:bool=true):
	var j=u.sim
	if not j.running or j.me==null:return
	var ok=j.pouch.send(j,verb,data)
	if close and ok:u.change("play")
	elif not ok and u.timer>0:_msg(u,u.line)

func action(u,k:String):
	var j=u.sim
	var p=j.pouch
	var key=k.get_slice("|",0)
	var text=k.get_slice("|",1) if "|" in k else ""
	var idx=int(text) if text.is_valid_int() else -1
	match key:
		"kit":modal(u,text if not text.is_empty() else "auto")
		"tideback":
			if u.page=="tides":
				if _return=="passport":u.change("passport")
				elif _return=="play":u.change("play")
				else:modal(u,_return)
			elif u.page in ["galley","rig"] and p.live:modal(u,"pouch")
			else:u.change("play")
		"packit":
			if text not in Bag.GEAR:return
			if p.filling and text=="meal":_msg(u,"饭盒里还有东西，分完再换下来");return
			if text=="float" and p.until_pad>j.clock:_msg(u,"等浮锚收回来再换");return
			unpin=false
			if selected.has(text):selected.erase(text)
			elif selected.size()<3:selected.append(text)
			else:_msg(u,"三个挂位都满了")
		"equip":
			if _serial!=p.serial:modal(u,"auto");_msg(u,"队友先整理好了，看看现在的邮袋");return
			if selected.is_empty():_msg(u,"先挑一件想带走的东西");return
			if not unpin and p.sent and "gull" not in selected:
				unpin=true
				_msg(u,"阿沫会留在营地，这一趟的灯塔邮戳也会中断")
				return
			_send(u,"rig",{"kit":selected,"unpin":unpin})
		"pact":
			if text=="pass":
				var peer=int(k.get_slice("|",2)) if k.count("|")==2 else p.recipient(j)
				if peer in p.recipients(j):_send(u,"pass",{"target":peer})
				else:_msg(u,"站稳，等队友走到身边")
			elif text=="aim":
				u.change("play")
				aiming=true
				_next=0
				_target=Vector3.INF
				u.timer=0.
			elif text=="cancel":aiming=false
			elif text=="float":
				if not aiming:return
				var dest=Bag.Foot.aim(j.r,j.me.p,u.view.yaw)
				if not dest.is_finite():u.say("转动镜头，找一个绳子能系住的落点");return
				if j.pouch.send(j,"float",{"heading":u.view.yaw}):aiming=false
			elif text=="low" or text=="high":_send(u,"call",{"tone":int(text=="high")})
			elif text in ["chirp","answer","open","accept","take"]:_send(u,text)
			elif text=="cook":
				if ingredient:_send(u,"cook",{"item":ingredient})
			elif text=="stew":
				if _serial!=p.serial:modal(u,"galley");_msg(u,"饭盒刚更新，再确认一次火候");return
				if p.heat==2 and not char_ask:char_ask=true;return
				_send(u,"stew",{"char":char_ask})
		"ppick":
			if idx>=1 and idx in Dish.MENU:ingredient=idx
		"pshift":
			if idx>=0:page=idx

static func _head(u,title:String,sub:String,button:bool=true):
	u.modal(1080,614,title,"tideback")
	var x=u.X-504
	var y=u.Y-307
	var note=u.timer>0 and u.line!=""
	var line=u.line if note else sub
	u.txt(x,y+117,line,clampi(floori(20.*786./maxf(1.,u.text_width(line,20))),16,20),u.RED if note else u.TEAL)
	if button:u.chip("kit|tides",x+767,y+27,170,45,"漂邮纪念戳")
	return Vector2(x,y)

func _feedback(u,y):
	if _message!="" and _expires>u.age:u.tag(u.X,y-36,_message,u.SHADE,u.SUN,19)
	elif u.timer>0 and u.line!="":u.tag(u.X,y-36,u.line,u.SHADE,u.LIGHT,19)

func _rig(u):
	var j=u.sim
	var p=j.pouch
	var load_total=Bag.weight(selected)+j.me.base_mass
	var o=u.shelf(792,243,"漂邮袋   %d / 3"%selected.size(),"tideback")
	var x=o.x
	var y=o.y
	_feedback(u,y)
	u.txt(x+240,y+33,"负重 %d / 16"%load_total,19,u.SUN if j.r.mode and load_total>16 else u.LIGHT)
	for i in 4:
		var mid=x+105+i*194
		var key=Bag.GEAR[i]
		var on=key in selected
		if on:u.rim(mid,y+111,39,u.GOLD,3)
		Icon.icon(u,key,mid,y+111,.78)
		u.ct(mid+47,y+137,"+%d"%Bag.KG[i],17,u.SUN if on else u.LIGHT)
		u.hit("packit|"+key,mid-89,y+68,178,96)
	var valid=p.can_take(j) or p.carrier==j.id and j.is_camp()
	var text="确认放下阿沫" if unpin else ("挂好" if p.carrier==j.id else "背上")
	if not valid:text="查看邮袋"
	u.action_chip("equip" if valid else "kit|pouch",x+563,y+173,207,text,true)
	if p.sent and "gull" not in selected:u.txt(x+26,y+201,"放下阿沫会中断这趟陪伴",18,u.SUN)
	elif not valid:u.txt(x+26,y+201,"队友已经背上了" if p.carrier else "营地才能整理",18,u.LIGHT)

func _bag(u):
	var j=u.sim
	var p=j.pouch
	if not p.live:
		_rig(u)
		return
	var mine=p.carrier==j.id
	var near=p.nearby(j,j.id)
	var parked=p.carrier==0
	var owner="" if mine else "  ·  "+("营地" if parked else j.player_name(p.carrier))
	var o=u.shelf(820,273,"漂邮袋"+owner,"tideback")
	var x=o.x
	var y=o.y
	_feedback(u,y)
	u.action_chip("kit|tides",x+566,y+8,131,"纪念戳",false,48)
	if not near:u.txt(x+325,y+33,"已送回营地" if parked else "距离太远",17,u.SUN)
	elif p.filling:u.txt(x+321,y+33,"开饭   %d / %d"%( [p.at_supper(j,j.id).size(),j.players.size()] ),18,u.AQUA)
	var width=780./maxi(1,p.slots.size())
	for i in p.slots.size():
		var key=p.slots[i]
		var mid=x+20+(i+.5)*width
		if key=="meal" and p.filling:
			if p.heat==3:Icon.icon(u,key,mid-33,y+101,.66)
			else:u.atlas(u.loot,p.filling-1,mid-33,y+101,62)
			u.ct(mid+29,y+101,Dish.HEAT[p.heat],18,u.SUN)
		else:Icon.icon(u,key,mid,y+101,.70)
		if not near:continue
		var row=y+139
		var verb=""
		var title=""
		match key:
			"gull":
				if p.signals.offer(j,j.id):
					verb="pact|answer"
					title="回应螺声"
				elif j.clock>=p.signals.pet_after:
					verb="pact|chirp"
					title="捏捏"
				else:title="休息 %d 秒"%ceili(p.signals.pet_after-j.clock)
			"shell":
				if p.signals.ringing>j.clock:title="回声 %d 秒"%ceili(p.signals.ringing-j.clock)
				else:
					u.action_chip("pact|low",mid-118,row,113,"低声")
					u.action_chip("pact|high",mid+5,row,113,"高声")
					continue
			"float":
				if p.until_pad>j.clock:title="停留 %d 秒"%ceili(p.until_pad-j.clock)
				elif p.reload_at>j.clock:title="收绳 %d 秒"%ceili(p.reload_at-j.clock)
				else:
					verb="pact|aim"
					title="抛锚"
			"meal":
				if p.filling:
					title="取暖" if p.heat==3 else "开饭"
					verb="pact|open"
					if j.is_camp() and p.heat<3:
						u.action_chip("kit|galley",mid-118,row,113,"再煮")
						u.action_chip(verb,mid+5,row,113,title,true)
						continue
				else:
					title="装饭盒" if j.is_camp() else "空饭盒"
					if j.is_camp():verb="kit|galley"
		if verb=="":u.ct(mid,row+27,title,18,u.LIGHT)
		else:u.action_chip(verb,mid-118,row,236,title,verb=="pact|open")
	if mine:
		if j.is_camp():u.action_chip("kit|rig",x+22,y+204,180,"换挂件")
		var peers=p.recipients(j)
		for i in peers.size():
			var id=peers[i]
			u.action_chip("pact|pass|"+str(id),x+802-(peers.size()-i)*195,y+204,186,"交给 "+j.player_name(id))
	elif parked and p.can_take(j):u.action_chip("pact|take",x+272,y+204,276,"背上",true)
	elif near and (p.wants(j) or j.players.get(p.carrier,{}).get("down",false)):
		u.action_chip("pact|accept",x+272,y+204,276,"替他背袋",true)

func _galley(u):
	var j=u.sim
	var p=j.pouch
	var tray=Dish.options(j.me.pack)
	var locked=p.filling>0
	var item=p.filling if locked else ingredient
	if not locked and item not in tray:
		item=tray.front() if not tray.is_empty() else 0
		ingredient=item
	var o=u.shelf(792,243,"营火饭盒","tideback")
	var x=o.x
	var y=o.y
	_feedback(u,y)
	if locked:
		u.atlas(u.loot,item-1,x+95,y+120,84)
		u.txt(x+161,y+118,Dish.title(item,p.heat),24,u.LIGHT)
	elif tray.is_empty():u.ct(u.X,y+115,"没有合适的食材",20,u.LIGHT)
	else:
		page=clampi(page,0,(tray.size()-1)/6)
		var visible=mini(6,tray.size()-page*6)
		for i in visible:
			var id=tray[i+page*6]
			var a=u.X+100*(i-(visible-1)*.5)
			if id==item:u.rim(a,y+116,42,u.GOLD,3.)
			u.atlas(u.loot,id-1,a,y+114,71)
			if j.me.count(id)>1:u.ct(a+26,y+139,"×%d"%j.me.count(id),17,u.LIGHT,3,u.INK)
			u.hit("ppick|"+str(id),a-46,y+70,92,92)
		if page>0:u.action_chip("pshift|"+str(page-1),x+12,y+85,75,"上一页")
		if tray.size()>(page+1)*6:u.action_chip("pshift|"+str(page+1),x+705,y+85,75,"下一页")
	var usable=j.is_camp() and "meal" in p.slots and p.nearby(j,j.id)
	# Keep the selected ingredient visible when browsing another page.
	var note=R.ITEMS[item] if not locked and item and tray.find(item)/6!=page else ""
	if char_ask:note="确认后会失去这一餐"
	if not usable:note="不在营地或离邮袋太远"
	elif locked and p.heat==2 and j.id!=p.carrier:note="只有背袋人能焙成炭"
	if note!="":u.txt(x+30,y+199,note,19,u.SUN if char_ask else u.LIGHT)
	var key=""
	if usable and item>0 and p.heat<3 and (p.heat<2 or p.carrier==j.id):key="pact|stew" if locked else "pact|cook"
	var label=["装盒","收汁","确认焙成炭" if char_ask else "焙成炭","不能再煮"][p.heat]
	u.action_chip(key,x+563,y+173,207,label,true)

func earned(book)->int:
	var total=0
	for item in PINS:
		if book.stats.get(item[0],0)>0:total+=1
	return total

func _stamps(u):
	var org=_head(u,"漂邮纪念戳   /   %d 枚"%earned(u.book),"信已经寄出。一起找过路、分过饭的日子，也值得盖个戳。",false)
	var x=org.x
	var y=org.y
	for i in PINS.size():
		var pin=PINS[i]
		var on=u.book.stats.get(pin[0],0)>0
		var a=x+(i%2)*510
		var b=y+145+(i/2)*107
		var c=u.TEAL if on else u.MID
		u.rect(a,b,494,97,u.LIGHT if on else Color("eae4ce"),14,1,c)
		if on:Icon.seal(u,pin[3],a+55,b+49,39,u.TEAL)
		else:
			u.rim(a+55,b+49,32,Color("bbbcaa"),2)
			u.ct(a+55,b+49,"%02d"%(i+1),22,u.MID)
		u.txt(a+110,b+29,pin[1],22,c)
		u.txt(a+110,b+66,pin[2],18,u.INK)
		if on:u.rt(a+466,b+29,"已盖",17,c)

func draw(u):
	match u.page:
		"rig":_rig(u)
		"pouch":_bag(u)
		"galley":_galley(u)
		"tides":_stamps(u)

func button_row(u,a,sign):
	var j=u.sim
	var p=j.pouch
	if not p.live:return
	var xx=a-sign*(181. if u.lan.online() else 119.)
	var yy=u.bottom-285.
	if p.carrier==0 and not j.is_camp():return
	var can=p.nearby(j,j.id)
	u.circle(xx,yy,31,u.TEAL if u.active("kit") else u.GLASS)
	Icon.icon(u,"pouch",xx,yy,.63)
	if p.carrier!=j.id:
		u.ct(xx,yy+41,j.player_name(p.carrier) if p.carrier else "营地",16,u.LIGHT if can else u.LINE,3,u.INK)
	u.hit("kit",xx-44,yy-37,88,74)

func _camp_icon(u,key:String,kind:String,x:float,y:float):
	u.circle(x,y,32,u.TEAL if u.active(key) else u.GLASS)
	if kind=="pot" and u.has_method("jewel"):
		u.jewel("pot",x,y,46.)
	elif kind=="pot":
		u.rect(x-24,y-2,48,5,u.GOLD,2)
		u.rect(x-17,y-4,34,22,u.GOLD,8,2,u.INK)
		u.rect(x-20,y-6,40,5,u.LIGHT,2)
		for i in [-1,0,1]:
			var a=x+i*9
			u.sl(a-1,y-10,a+2,y-15,u.LIGHT,2)
			u.sl(a+2,y-15,a,y-20,u.LIGHT,2)
	else:Icon.icon(u,kind,x,y,.65)
	u.hit(key,x-52,y-38,104,76)

func camp_or_context(u,context:Array):
	var j=u.sim
	var p=j.pouch
	if aiming and ("float" not in p.slots or not p.nearby(j,j.id) or j.clock<p.reload_at):aiming=false
	if not context.is_empty() and context[0] in ["revive","drop","accept"]:aiming=false
	if aiming:
		_aim(u)
		return
	var frame=u._touch_begin("action",u.X,u.bottom-80.) if u.has_method("_touch_begin") else []
	_camp_actions(u,context,j,p)
	if not frame.is_empty():u._touch_end(frame)

func _camp_actions(u,context:Array,j,p):
	if context.is_empty() or context[0] not in ["revive","drop","accept"]:
		if p.wants(j):
			u.button("pact|accept",u.X-125,u.bottom-106,250,56,"接过漂邮袋",u.GOLD,u.INK,21)
			return
		if p.signals.offer(j,j.id):
			u.button("pact|answer",u.X-137,u.bottom-106,274,56,("阿沫回声" if j.id==p.signals.caller else "回应螺声")+"  %d 秒"%ceili(p.signals.expires-j.clock),u.GOLD,u.INK,21)
			return
	if context.is_empty():return
	var k=context[0]
	var y=u.bottom-106
	if k.begins_with("crate|"):
		u.cargo_ui.draw(u,int(k.get_slice("|",1)))
	elif k.begins_with("pick|"):
		var id=j.r.tiles[int(k.get_slice("|",1))].item
		u.circle(u.X,y+33,32,u.TEAL if u.active(k) else u.GLASS)
		u.atlas(u.loot,id-1,u.X,y+33,60)
		u.hit(k,u.X-52,y-5,104,76)
	elif k.begins_with("secure|") and j.dispatch!=null and not u.book.prefs.assist:
		u.round_button(k,u.X,y+33,36,"reach")
	elif k=="cook" and p.can_take(j):
		_camp_icon(u,"cook","pot",u.X-105,y+27)
		_camp_icon(u,"pact|take" if p.live else "kit","pouch",u.X+99,y+27)
	elif k=="cook" and p.live and p.nearby(j,j.id) and "meal" in p.slots and not p.filling:
		_camp_icon(u,"cook","pot",u.X-99,y+27)
		_camp_icon(u,"kit|galley","meal",u.X+96,y+27)
	elif k=="cook":_camp_icon(u,"cook","pot",u.X,y+27)
	else:u.action_chip(k,u.X-102,y,204,context[1],k in ["accept","revive"])

func deck(u,hot:int)->bool:
	var j=u.sim
	if j.me.carried_by or j.me.p.y<-.5:return false
	var p=j.pouch
	var y=u.bottom-(157 if u.book.prefs.assist else 89)
	if p.signals.offer(j,j.id):
		u.action_chip("pact|answer",u.X-126,y,252,("阿沫回声" if j.id==p.signals.caller else "回应螺声")+"  %d 秒"%ceili(p.signals.expires-j.clock),true)
		return true
	if not p.at_table(j.me.p) or hot not in [-1,2]:return false
	# The tabletop itself accepts taps. Match the two shell notes with a
	# rising number of sound waves, leaving a thumb-size fallback below it.
	if not u.book.prefs.assist:
		var at=u.bottom-66
		var sounds=p.signals.ringing>j.clock
		for i in 3:
			var k=["pact|chirp","pact|low","pact|high"][i]
			if sounds and i>0:continue
			var xx=u.X-194+i*98
			u.circle(xx,at,32,u.TEAL if u.active(k) else u.GLASS)
			Icon.icon(u,"shell" if i else "gull",xx-(5 if i else 0),at,.63)
			for n in i:
				u.draw_arc(Vector2(xx+9,at-3),11+n*6,-.85,.85,10,u.SUN,2.5,true)
			u.hit(k,xx-43,at-36,86,72)
		u.action_chip("setup",u.X+78,at-28,134,"选航线",false,56)
		return true
	var x=u.X-193.
	u.rect(x,y,386,59,u.SLATE,24,1,u.LINE)
	Icon.icon(u,"gull",x+34,y+29,.43)
	u.txt(x+68,y+29,"阿沫",19,u.LIGHT)
	u.hit("pact|chirp",x,y,129,59)
	u.sl(x+130,y+10,x+130,y+49,u.LINE,1.)
	Icon.icon(u,"shell",x+166,y+29,.43)
	if p.signals.ringing>j.clock:
		u.ct(x+280,y+29,"回声  %d 秒"%ceili(p.signals.ringing-j.clock),18,u.AQUA)
	else:
		u.ct(x+235,y+29,"低声",19,u.LIGHT)
		u.ct(x+334,y+29,"高声",19,u.LIGHT)
		u.sl(x+285,y+12,x+285,y+47,u.LINE,1.)
		u.hit("pact|low",x+131,y,154,59)
		u.hit("pact|high",x+286,y,100,59)
	return true

func _mark(u,loc:Vector3,s:String,key:String="",gilt:bool=false):
	var cam=u.view.cam
	var behind=cam.is_position_behind(loc)
	var raw=cam.unproject_position(loc) if not behind else Vector2(-10 if cam.to_local(loc).x<0 else u.W+10,u.Y-41)
	var full=u.text_width(s,18)+32.
	var off=behind or raw.x<u.left+full*.5 or raw.x>u.right-full*.5
	if off and key!="":return
	var middle=u._place_tag(raw,full*.5+3)
	if not middle.is_finite():return
	var fill=u.GOLD if gilt else u.TEAL
	if not off and (middle-raw).length()<153.:
		u.sl(middle.x,middle.y,raw.x,raw.y+13,fill,2.5)
		u.circle(raw.x,raw.y+13,4.5,fill)
	elif off:
		var dir=-1 if raw.x<u.X else 1
		var x=middle.x+dir*full*.5
		u.poly([x,middle.y-9,x,middle.y+9,x+dir*10,middle.y],fill)
	u.tag(middle.x,middle.y,s,fill,u.INK if gilt else u.LIGHT,18)
	if key!="":u.hit(key,middle.x-full*.5,middle.y-24,full,48)

func mark_world(u):
	var j=u.sim
	var p=j.pouch
	if aiming or j.me.down>0 or j.me.did_finish:return
	if u.book.prefs.assist and p.carrier==0 and j.r.biome==0 and j.me.cp==0 and j.me.p.distance_squared_to(Bag.TRAY)<56. and j.is_camp():
		_mark(u,Bag.TRAY+Vector3.UP*2.16,"红旗  ·  漂邮袋","kit",true)
	if p.until_pad>j.clock and p.anchor.is_finite() and j.me.p.distance_squared_to(p.anchor)<961.:
		var seconds=ceili(p.until_pad-j.clock)
		if u.book.prefs.assist:
			_mark(u,p.anchor+Vector3.UP*1.46,"浮锚  %d 秒"%seconds,"",seconds<=6)
		elif seconds<=6 and not u.view.cam.is_position_behind(p.anchor):
			var pos=u.view.cam.unproject_position(p.anchor+Vector3.UP*.75)
			u.draw_arc(pos,14,-PI*.5,-PI*.5+TAU*(p.until_pad-j.clock)/6.,26,u.SUN,4.,true)
	if p.signals.mark_until<=j.clock:return
	for idx in p.signals.marks:
		if j.taken.has(idx) or idx<0 or idx>=j.r.tiles.size():continue
		var t=j.r.tiles[idx]
		var dist=t.p.distance_to(j.me.p)
		if dist<5.2:continue
		var item_label="双封箱 · "+R.ITEMS[t.item] if j.cargo.crates.has(idx) else R.ITEMS[t.item]
		var words="螺声  ·  "+item_label+"  %d 米"%roundi(dist)
		_mark(u,t.p+Vector3.UP*1.46,words)

func _aim(u):
	var j=u.sim
	if Time.get_ticks_msec()>=_next:
		_next=Time.get_ticks_msec()+70
		_target=Bag.Foot.aim(j.r,j.me.p,u.view.yaw) if j._stable(j.my_data()) and not j.me.on_bridge else Vector3.INF
	var valid=_target.is_finite()
	var y=u.bottom-106
	var cam=u.view.cam
	if valid:
		var prev=Vector2.INF
		for i in 25:
			var a=i*TAU/24.
			var v=_target+Vector3(cos(a)*1.08,.12,sin(a)*1.08)
			if cam.is_position_behind(v):
				prev=Vector2.INF
				continue
			var pt=cam.unproject_position(v)
			if prev.is_finite():
				u.draw_line(prev,pt,u.INK,7.,true)
				u.draw_line(prev,pt,u.SUN,3.,true)
			prev=pt
		if not cam.is_position_behind(_target):
			var dest=cam.unproject_position(_target)
			u.circle(dest.x,dest.y,7,u.SUN)
	if "helm" in u and u.helm!=null and u.helm.desktop:return
	var frame=u._touch_begin("action",u.X,u.bottom-80.) if u.has_method("_touch_begin") else []
	u.button("pact|cancel",u.X-177,y,141,55,"取消",u.PAPER,u.INK,20)
	u.button("pact|float" if valid else "",u.X-19,y,199,55,"抛出浮锚" if valid else "这里系不住",u.GOLD if valid else u.LOCK,u.INK,20)
	if not frame.is_empty():u._touch_end(frame)
