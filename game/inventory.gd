extends RefCounted
const R=preload("res://ridge.gd")
const Store=preload("res://inventory_store.gd")
const Routes=preload("res://item_routes.gd")
const RECIPES=["家常","海陆","工坊","果园","暖锅","同行","工具","巧配"]
const SAFE_SNACKS=[1,40,17,33,46,35,6,7,37,43,44,21,14]

static func _state(u):
	if not u.has_meta("bag_ui"):
		u.set_meta("bag_ui",{"panel":"","sub":"","offset":0,"ready":0,"tab":0,"ask":0,"until":0})
	return u.get_meta("bag_ui")

static func _pin(u)->int:
	var value=u.book.prefs.get("quick",1)
	return value if value is int and value>0 and value<R.ITEMS.size() and value!=4 else 1

static func _quick(u)->int:
	var p=u.sim.me
	var preferred=_pin(u)
	if p.count(preferred)>0: return preferred
	for item in SAFE_SNACKS:
		if p.count(item)>0: return item
	return 0

static func quick_button(u,x,y):
	var item=_quick(u)
	if item==0:return
	u.round_button("snack",x,y,37,"")
	u.atlas(u.loot,item-1,x,y,48)
	u.ct(x+21,y+21,str(u.sim.me.count(item)),17,u.LIGHT,3,u.INK)

static func _crew(u,allow_far=false)->Array:
	var people=[]
	for other in u.sim.players:
		var mate=u.sim.players[other]
		if u.sim.id==other or mate.get("lost",false): continue
		if allow_far or u.sim.me.p.distance_to(mate.p)<=5.: people.append(other)
	people.sort()
	return people

static func _usable(u,item:int)->String:
	var p=u.sim.me
	if item<=0 or item>=R.ITEMS.size() or item==4 or not p.count(item): return "背包里没有这件物品"
	if not u.sim.running or u.sim.aboard or p.down>0 or p.lost or p.carried_by or p.did_finish: return "现在不能使用物品"
	if u.sim.pending_gift==item or (item==2 and u.sim.pending_piton): return "请等房主确认"
	if item in Routes.FLIGHT:
		if p.passenger: return "先放下背上的队友"
		if p.assist_time>0. or p.balloon>0. or p.kite>0.: return "当前动作结束后再使用"
		if u.sim.r.roof(p.p)<p.p.y+2.62: return "头顶空间太小，到开阔处再试"
	if item==61 and p.wall<0: return "贴墙攀爬时才能用绞盘钩"
	if item==2 and p.ground<0 and (not p.sling.can_set(p)):return "这里无法固定绳钉"
	if (item==8 or item==39) and p.spring: return "已经准备好弹跳了"
	if item==9 and p.shield: return "护身铃正在生效"
	if item==11 and p.goggles: return "已经戴上雪镜了"
	return ""

static func _use(u,item:int):
	var why=_usable(u,item)
	if why!="": u.say(why)
	elif u.sim.use_item(item):
		if u.page=="bag": u.change("play")
	else: u.say("现在无法使用"+R.ITEMS[item])

static func _store(u,key:String,item:int):
	var j=u.sim
	var p=j.me
	if not j.running or not j.is_camp() or j.aboard or p.down>0 or p.lost or p.carried_by or p.did_finish:
		u.say("回到营地后才能存取")
		return
	if j.pending_gift or j.pending_piton:
		u.say("正在同步背包，请稍等")
		return
	if key=="lightpack":
		var moved=Store.light_pack(p,_pin(u))
		if moved<1:
			u.say("背包已经很轻了")
			return
		u.say("已寄存 %d 件，随身负重 %d"%[moved,p.base_mass+p.kit_weight])
	else:
		var n=1
		if key=="storeall": n=p.count(item)
		if key=="retrieve": n=-1
		if key=="takeall": n=-mini(99-p.count(item),p.locker.get(item,0))
		if not Store.transfer(p,item,n):
			u.say("取不下更多了" if p.count(item)>=99 else "先选一件可存取的物品")
			return
	j.persist()
	j.send_pose(true)

static func _reset(u,panel:String=""):
	var st=_state(u)
	st.panel=panel
	st.offset=0
	st.tab=0
	st.sub=""
	st.ask=0
	u.item_page=0

static func _bag(u):
	_reset(u)
	var p=u.sim.me
	if not p.count(u.focus_item):
		u.focus_item=_quick(u)
		if u.focus_item==0: u.focus_item=p.pack.keys().front() if p.pack.size() else 1
	var keys=_list(u)
	_state(u).offset=maxi(0,keys.find(u.focus_item))/8
	u.change("bag")

static func action(u,key:String,idx:int):
	if u.sim.aboard or u.sim.me==null or not u.sim.running: return
	var what=key.get_slice("|",0)
	var st=_state(u)
	var p=u.sim.me
	var item=u.focus_item
	if what!="discard": st.ask=0
	match what:
		"bag": _bag(u)
		"turnbag":
			st.sub=""
			st.offset=0
			if st.panel=="box": st.tab=clampi(idx,0,2)
			else:
				u.item_page=clampi(idx,0,4)
				st.panel=""
			var ids=_list(u)
			if not ids.has(item) and ids.size(): u.focus_item=ids.front()
			if ids.has(item): st.offset=ids.find(item)/8
		"box":
			_reset(u,"box")
			if u.page!="bag": u.change("bag")
			if p.count(item)==0 and p.locker.get(item,0)>0: st.tab=1
			var ids=_list(u)
			if ids.size() and not ids.has(item): u.focus_item=ids.front()
			if ids.has(item): st.offset=ids.find(item)/8
		"bpage":
			st.offset=clampi(idx,0,7)
			var ids=_list(u)
			if ids.size()>st.offset*8: u.focus_item=ids[st.offset*8]
			st.sub=""
		"item":
			if idx>0 and idx<R.ITEMS.size():
				u.focus_item=idx
				st.sub=""
		"equipment": st.sub="" if st.sub=="gear" else "gear"
		"fast":
			if item<=0 or item>=R.ITEMS.size() or item==4: return
			if not u.save_preference("quick",1 if _pin(u)==item else item):return
			u.say("快捷使用  ·  "+R.ITEMS[_pin(u)])
		"snack":
			var food=_quick(u)
			if food>0: _use(u,food)
			else: _bag(u)
		"use": _use(u,item)
		"castfood":
			if u.page=="bag" and u.sim.dispatch!=null and u.sim.dispatch.bait.ready(u.sim,item):
				u.change("play")
				u.post_ui.food(u,item)
		"give":
			if p.count(item)==0 or item==4: return
			if _crew(u,true).is_empty(): u.say("与队友登山时可以赠送物品")
			else: st.sub="" if st.sub=="send" else "send"
		"senditem":
			if u.sim.pending_gift or u.sim.pending_piton: u.say("请等房主确认")
			elif not _crew(u).has(idx): u.say("走到队友 5 米以内再递给他")
			elif p.count(item)>0 and item!=4 and u.sim.command("gift",{"item":item,"target":idx}):
				st.sub=""
				u.change("play")
		"discard":
			if st.ask==item and st.until>Time.get_ticks_msec():
				st.ask=0
				u.sim.discard(item)
			else:
				st.ask=item
				st.until=Time.get_ticks_msec()+3200
		"store","retrieve","storeall","takeall","lightpack":
			if u.page=="bag" and st.panel=="box": _store(u,what,item)
		"pot":
			if key.contains("|"):
				u.pot_page=clampi(idx,0,7)
			else: u.pot_page=8 if not _ready_list(p).is_empty() else 0
			st.ready=0
			u.change("cook")
		"turnpot":
			u.pot_page=clampi(idx,0,8)
			st.ready=0
		"readyturn": st.ready=clampi(idx,0,7)
		"recipe","cook0","cook1","cook2","cook3":
			if not u.sim.is_camp(): u.say("到营地才能开锅")
			elif u.sim.pending_gift or u.sim.pending_piton: u.say("请等房主确认")
			else: u.sim.cook(idx)

static func _list(u)->Array:
	var st=_state(u)
	var p=u.sim.me
	if st.panel=="box" and st.tab==1:
		var stored=p.locker.keys()
		stored.sort()
		return stored
	if st.panel=="box" and st.tab==2:
		var all=p.pack.keys()
		for id in p.locker:
			if not all.has(id): all.append(id)
		all.sort()
		return all
	var ids=p.pack.keys()
	if u.sim.stamps>0 and st.panel!="box":ids.append(4)
	ids.sort()
	return ids

static func _ready_list(p)->Array:
	var ready=[]
	for id in R.RECIPES.size():
		var spec=R.RECIPES[id]
		var enough=p.count(spec.item)<99
		for k in spec.cost:
			if Store.count(p,k)<spec.cost[k]: enough=false
		if enough: ready.append(id)
	return ready

static func draw_bag(u):
	var p=u.sim.me
	var st=_state(u)
	var box=st.panel=="box"
	var camp=u.sim.is_camp()
	var o=u.shelf(960,303,"营地寄存" if box else "背包")
	var x=o.x
	var y=o.y
	var weight=p.base_mass+p.kit_weight
	u.txt(x+146,y+33,"负重 %d / 16"%weight,18,u.SUN if weight>16 else u.LIGHT)
	if box:
		u.action_chip("bag",x+414,y+8,135,"随身",false,48)
		u.action_chip("lightpack" if camp and weight>16 else "",x+563,y+8,132,"一键轻装",false,48)
	else:
		u.action_chip("equipment",x+414,y+8,135,"随身" if st.sub=="gear" else "装备",false,48)
		u.action_chip("box",x+563,y+8,132,"寄存",false,48)
	u.action_chip("pot",x+707,y+8,127,"小锅" if camp else "配方",false,48)
	if not box and st.sub=="gear":
		if p.perks.is_empty():u.ct(u.X,y+171,"还没有装备",22,u.LIGHT)
		for i in mini(p.perks.size(),15):
			var k=p.perks[i]
			if k<0 or k>=R.PERKS.size():continue
			var pos=x+48+(i%5)*182
			var row=y+109+(i/5)*69
			u.glyph("star",pos,row,13,u.GOLD)
			u.txt(pos+28,row,R.PERKS[k][0],18,u.LIGHT)
		return
	var ids=_list(u)
	if box:
		for i in 3:
			u.action_chip("turnbag|"+str(i),x+22+i*123,y+72,113,["随身","寄存","全部"][i],st.tab==i,46)
	else:
		u.txt(x+26,y+100,"体力 %d / %d"%[ceili(p.stam),ceili(p.max_stam())],18,u.LIGHT)
		u.reserve_strip(p,x+168,y+90,264.,18.)
	var pages=maxi(1,(ids.size()+7)/8)
	st.offset=clampi(st.offset,0,pages-1)
	if ids.is_empty():
		u.ct(u.X,y+200,"空",23,u.LIGHT)
		return
	if not ids.has(u.focus_item):
		u.focus_item=ids[0]
		st.offset=0
		st.sub=""
	var id=u.focus_item
	var n=u.sim.stamps if id==4 else p.count(id)
	var qty=int(p.locker.get(id,0))
	var title=R.ITEMS[id]+" ×"+str(n)
	if box:title+="   ·   寄存 "+str(qty)
	if id!=4:title+="   ·   每件 "+str(R.MASS[id])
	u.rt(x+932,y+100,title,19,u.SUN)
	var shown=ids.slice(st.offset*8,st.offset*8+8)
	for i in shown.size():
		var key=shown[i]
		var a=u.X+(i-(shown.size()-1)*.5)*96
		var b=y+169
		var count=u.sim.stamps if key==4 else p.count(key)
		if box and st.tab==1:count=p.locker.get(key,0)
		if box and st.tab==2:count=Store.count(p,key)
		if key==id:u.rim(a,b,43,u.GOLD,3.)
		u.atlas(u.loot,key-1,a,b-2,72)
		u.ct(a+26,b+25,"×%d"%count,17,u.LIGHT,3,u.INK)
		if key==_pin(u) and not box:u.glyph("star",a-27,b-27,11,u.GOLD)
		u.hit("item|"+str(key),a-45,b-45,90,90)
	if pages>1:
		u.action_chip("bpage|"+str(posmod(st.offset-1,pages)),x+10,y+143,78,"上一页")
		u.action_chip("bpage|"+str(posmod(st.offset+1,pages)),x+872,y+143,78,"下一页")
	var row=y+227
	if box:
		if not camp:
			u.ct(u.X,row+28,"营地才能存取",19,u.LIGHT)
			return
		for i in 4:
			var ok=n>0 if i<2 else qty>0 and n<99
			u.action_chip(["store","storeall","retrieve","takeall"][i] if ok else "",x+47+i*219,row,207,["存 1 件","全存","取 1 件","尽量取"][i])
	elif st.sub=="send":
		u.action_chip("give",x+23,row,155,"取消")
		var people=_crew(u,true)
		for i in people.size():
			var peer=people[i]
			var near=peer in _crew(u)
			u.action_chip("senditem|"+str(peer),x+194+i*248,row,233,u.sim.player_name(peer)+("" if near else "   ·   远"))
	elif id==4:u.ct(u.X,row+28,"全队收藏",20,u.LIGHT)
	else:
		var confirm=st.ask==id and st.until>Time.get_ticks_msec()
		u.action_chip("fast",x+48,row,202,"已设快捷" if _pin(u)==id else "设为快捷")
		if u.sim.dispatch!=null and u.sim.dispatch.bait.throwable(id):
			u.action_chip("castfood" if u.sim.dispatch.bait.ready(u.sim,id) else "",x+268,row,202,"抛出 1 份")
		else:u.action_chip("give" if _crew(u,true).size() else "",x+268,row,202,"递给队友")
		u.action_chip("discard",x+488,row,202,"确认丢弃" if confirm else "丢 1 件")
		u.action_chip("use",x+708,row,202,"使用",true)

static func draw_camp(u):
	var p=u.sim.me
	var ready=_ready_list(p)
	var camp=u.sim.is_camp()
	var st=_state(u)
	var o=u.shelf(1016,322,"小锅" if camp else "配方")
	var x=o.x
	var y=o.y
	u.txt(x+153,y+33,"负重 %d / 16"%(p.base_mass+p.kit_weight),18,u.LIGHT)
	var pages=maxi(1,(ready.size()+3)/4)
	st.ready=clampi(st.ready,0,pages-1)
	if u.pot_page==8 and pages>1:
		u.action_chip("readyturn|"+str(posmod(st.ready-1,pages)),x+522,y+9,117,"上一页",false,46)
		u.ct(x+696,y+32,"%d / %d"%[st.ready+1,pages],18,u.LIGHT)
		u.action_chip("readyturn|"+str(posmod(st.ready+1,pages)),x+753,y+9,117,"下一页",false,46)
	for i in 9:
		u.action_chip("turnpot|"+str(i),x+17+i*109,y+76,104,RECIPES[i] if i<8 else "可做 "+str(ready.size()),i==u.pot_page,48)
	var shown=ready.slice(st.ready*4,st.ready*4+4) if u.pot_page==8 else range(u.pot_page*4,mini(R.RECIPES.size(),u.pot_page*4+4))
	if shown.is_empty():u.ct(u.X,y+217,"还没有凑齐材料",21,u.LIGHT)
	for i in shown.size():
		var index=shown[i]
		var spec=R.RECIPES[index]
		var need=[]
		var stored=false
		for id in spec.cost:
			var cost=spec.cost[id]
			if p.count(id)<cost:stored=true
			need.append(R.ITEMS[id]+" %d/%d"%[Store.count(p,id),cost])
		var mid=x+139+i*246
		if i:u.sl(mid-123,y+150,mid-123,y+300,u.LINE,1.)
		u.atlas(u.loot,spec.item-1,mid-70,y+168,67)
		u.copy_line(mid-26,y+168,R.ITEMS[spec.item],19,u.LIGHT,137.)
		var cost_line="  ".join(need)
		# Long ingredient names and a full camp stash must stay inside one card.
		if need.size()==2 and u.text_width(cost_line,15)>228.:
			for row in 2:
				u.copy_line(mid,y+212+row*19,need[row],16,u.LIGHT,228.,1)
		else:
			u.ct(mid,y+221,cost_line,clampi(floori(17.*228/maxf(1,u.text_width(cost_line,17))),12,17),u.LIGHT)
		var can=camp and index in ready
		var label=("取料制作" if stored else "做 1 件") if can else ("营地制作" if not camp else ("已满" if p.count(spec.item)>=99 else "缺材料"))
		u.action_chip("recipe|"+str(index) if can else "",mid-107,y+251,214,label,can)
