extends "res://ship_ui.gd"
var cargo_ui=preload("res://tide_case_ui.gd").new()

func landfall_shot():
	var t=view.LANDFALL_SECONDS-view.landfall
	var matte=59.0*smoothstep(0.0,0.46,view.landfall)
	draw_rect(Rect2(0,0,W,matte),INK)
	draw_rect(Rect2(0,H-matte,W,matte),INK)
	var sky=1.0-smoothstep(0.0,0.45,t)
	var glint=1.0-smoothstep(0.0,0.15,absf(t-1.73))
	draw_rect(Rect2(0,0,W,H),Color(PAPER,maxf(glint,sky)))
	if view.landfall>.39:
		glyph("go",right-28,top+10,12,Color(LIGHT,.72))
		sl(right-18,top+2,right-18,top+18,Color(LIGHT,.72),2)


func gull_flight():
	var follow=sim.gull_target
	var crew=sim.watchable()
	var ready=follow!=0 and sim.players.has(follow) and not sim.players[follow].down and not sim.players[follow].done
	var name_=sim.player_name(follow) if sim.players.has(follow) else "等队友到达"
	txt(left+8,top+25,name_+"   ·   "+str(ceili(sim.me.lost_left))+"s",20,LIGHT,0,4,INK)
	_touch_key("pause",right-31,top+32,30,"pause")
	if follow and sim.players.has(follow):
		bar(left+8,top+47,178,10,sim.players[follow].st/100.,AQUA)
	teammate_labels()
	var label="送顺风" if ready else "等待队友"
	if sim.guide_cd>0: label="顺风  %ds"%ceili(sim.guide_cd)
	if crew.size()>1: button("next_gull",left+8,bottom-94,214,60,"切换跟随",LIGHT,INK,20,"team")
	button("send_wind" if sim.guide_cd<=0 and ready else "",right-293,bottom-95,286,60,label,GOLD if sim.guide_cd<=0 and ready else LOCK,INK,21)

const Reserve=preload("res://pilot.gd").Cost
const INKS=[Color("ff7466"),Color("ffc361"),Color("cb91f6"),Color("ff9946"),Color("88ceff"),Color("d8ed84"),Color("afafc9")]
const MARKS=["cross","fruit","drop","flame","snow","spores","weight"]

# Meter widths consume the same budget as the physics. Ordinary effort
# leaves the dark part empty. Hatched sections need a change of condition.
func reserve_strip(me,x:float,y:float,w:float,h:float):
	var scale_=w/me.base_stamina()
	var edge=x+w
	var center=y+h*.5
	var outline=Color(LIGHT,.94)
	if me.solo_footwork and not book.prefs.assist:
		if not me.field_warning.is_empty():
			outline=SUN.lerp(RED,clampf(1.-me.field_time/3.,0.,1.))
		if sim.r.voyage_live and not sim.wild.warning.is_empty():
			outline=SUN.lerp(RED,clampf(1.-sim.wild.warning_time/1.6,0.,1.))
		if me.ground>=0 and sim.cracked.has(me.ground):outline=RED
	rect(x-3,y-3,w+6,h+6,Color(INK,.91),h*.36,1.5,outline)
	for i in Reserve.COUNT:
		var a=maxf(x,edge-me.blocked_by(i)*scale_)
		if edge-a>=.65:
			var tint=INKS[i]
			rect(a,y,edge-a,h,INK.lerp(tint,.57),2.)
			var dash=a+2.
			while dash<edge-4.:
				var dx=minf(h*.42,edge-2.-dash)
				sl(dash,y+h-2.,dash+dx,y+h-2.-dx/.42,tint,2.6)
				dash+=9.
			if edge-a>=18.:
				var mid=(a+edge)*.5
				circle(mid,center,h*.48,Color(INK,.90))
				glyph(MARKS[i],mid,center,h*.41,tint)
			sl(a,y,a,y+h,INK,1.7)
		edge=a
		if edge<=x:break
	var fill=maxf(0.,minf(me.stam*scale_,edge-x))
	var ink=SUN if me.boost>0 else AQUA
	if me.stam<18. and me.boost<=0:ink=Color("ff9872")
	if fill>.01:
		rect(x,y,fill,h,ink,minf(3.,fill*.5))
		if fill>6.:sl(x+2,y+2,x+fill-2,y+2,Color(LIGHT,.41),1.7)
	if me.stam<20. and me.wall>=0:
		rect(x-5,y-5,w+10,h+10,CLEAR,10,3,Color(RED,.65+.28*sin(9.*age)))

func _vitals(me):
	var x=left+6
	var y=top+11
	reserve_strip(me,x,y,296.,21.)
	var j=0
	for pair in [[me.boost>0.,"bolt",SUN],[me.shield,"guard",AQUA],[me.spring,"jump",LIGHT]]:
		if pair[0]:
			circle(x+9+j*26,y+40,11,GLASS)
			glyph(pair[1],x+9+j*26,y+40,9,pair[2])
			j+=1
	loot_position=y+79

var post_ui=preload("res://post_ui.gd").new()

func play():
	_touch_start()
	if sim.aboard:
		on_board()
		return
	var me=sim.me
	var r=sim.r
	if me.lost:
		gull_flight()
		return
	if me.hurt>0 and me.down<=0:
		for i in 7:
			draw_rect(Rect2(5*i,5*i,W-10*i,H-10*i),Color(RED,me.hurt*(0.6-0.075*i)),false,6)
	var y=top
	_vitals(me)
	if not me.did_finish and r.mode>0:
		var danger=me.p.y-sim.fog
		if danger<12 and (r.voyage_live or r.mode==2):
			ct(X,y+31,"云潮  %dm"%maxi(0,ceili(danger)),19,SUN if danger>=5 else RED,4,INK)
	_touch_key("pause",right-31,y+32,30,"pause")
	_touch_key("center",right-105,y+32,30,"view")
	var team_slot=_touch_begin("team",right-179,y+32)
	round_button("showteam",right-179,y+32,30,"team")
	if lan.online():
		circle(right-157,y+50,12,TEAL)
		ct(right-157,y+50,sim.players.size(),15,LIGHT)
	_touch_end(team_slot)
	world_labels()
	if me.did_finish:
		if view.watcher and sim.players.has(view.watcher):
			tag(X,top+105,"正在跟随  ·  "+sim.player_name(view.watcher),TEAL,LIGHT,19)
			if sim.players.size()>2: button("cycle_watch",right-239,bottom-95,232,61,"切换队友",PAPER,INK,20,"team")
		button("summary",X-154,bottom-98,308,64,"回到结算",GOLD,INK,22)
		return
	if me.down>0:
		var team=me.rescue_window>0.0 and not me.rescue_solo
		ct(X,Y-49,("等待救援   " if team else "返营   ")+str(ceili(me.down))+"s",23,SUN,4,INK)
		button("retry",X-108,Y,216,60,"放弃救援" if team else "立即回营地",GOLD,INK,22)
		return
	if sim.cables.riding:
		bar(X-116,bottom-83,232,13,sim.cables.progress,GOLD)
		if lan.online():_touch_key("call",left+71,bottom-98,35,"ping",GLASS,LIGHT)
		return
	if me.carried_by:
		button("drop",X-134,bottom-104,268,63,"下来走路",GOLD,INK,22)
		return
	var flip=book.prefs.left
	var a=right if flip else left
	var b=left if flip else right
	var sign=1 if flip else -1
	_touch_pad(a,sign)
	_touch_key("jump",b+sign*99,bottom-109,64,"glide" if me.state=="glide" else "jump",GOLD,INK)
	_touch_key("grip",b+sign*233,bottom-75,47,"grip",TEAL)
	if post_ui.aiming() and me.breath<=0.:
		post_ui.draw(self)
		return
	var bag_slot=_touch_begin("bag",b+sign*67,bottom-251)
	round_button("bag",b+sign*67,bottom-251,42,"bag")
	if sim.dispatch!=null:
		var note=sim.dispatch.bait.letter
		if note.mode==note.HELD:
			var nx=b+sign*96
			circle(nx,bottom-279,19,PAPER)
			Windbook.ribbon(self,sim.r.zone,1+int(note.stamp)*2+int(note.damp>=.52)*4,nx,bottom-279,34.)
	_touch_end(bag_slot)
	var rope_slot=_touch_begin("rope",b+sign*197,bottom-208)
	var rope_id=sim.available_rope()
	var loop=me.sling
	if loop.active:
		var center=Vector2(b+sign*197,bottom-208)
		round_button("sling_busy",center.x,center.y,43,"rope",TEAL if loop.loaded else GOLD,INK)
		draw_arc(center,47,-PI*.5,-PI*.5+TAU*loop.progress,44,LIGHT,4.,true)
	elif rope_id<0 and me.wall>=0:
		if loop.can_set(me):
			round_button("sling",b+sign*197,bottom-208,43,"rope",GOLD,INK)
			ct(b+sign*197+23,bottom-188,str(me.count(2)),17,LIGHT,3,INK)
	elif rope_id>=0 or (me.count(2)>0 and me.can_grip_rope()):
		# A ribbon can vanish between touch down and touch up. Keep its
		# gesture distinct from spending a real climbing pin.
		round_button("ribbon|%d"%sim.dispatch.cast.serial() if rope_id==0 else "rope",b+sign*197,bottom-208,43,"rope",GOLD if rope_id>=0 else GLASS,INK if rope_id>=0 else LIGHT)
		if rope_id<0:ct(b+sign*197+23,bottom-188,str(me.count(2)),17,LIGHT,3,INK)
	_touch_end(rope_slot)
	var snack_slot=_touch_begin("snack",b+sign*319,bottom-164)
	preload("res://inventory.gd").quick_button(self,b+sign*319,bottom-164)
	_touch_end(snack_slot)
	if lan.online():
		_touch_key("call",a-sign*67,bottom-285,35,"ping",GLASS,LIGHT)
		if not me.passenger and not sim.offers.has(sim.id) and sim.nearest(5.5) and not sim.nearest(4.85,true):_touch_key("reach",b+sign*303,bottom-268,42,"reach",TEAL)
	var kit_slot=_touch_begin("kit",a-sign*(181. if lan.online() else 119.),bottom-285.)
	tide_ui.button_row(self,a,sign)
	_touch_end(kit_slot)
	var context=context_key()
	if cargo_ui.selected>=0 and sim.cargo.nearby(sim)!=cargo_ui.selected:cargo_ui.reset()
	if not (sim.dispatch!=null and sim.dispatch.cast.release_left>0.):
		tide_ui.camp_or_context(self,context)
	# Only show a threat while it is actually affecting this player.
	var warning=""
	if me.breath>0:
		bar(X-77,Y+78,154,11,clampf(1.-me.breath/2.65,0.,1.),RED)
	elif r.voyage_live and not sim.wild.warning.is_empty():
		warning=sim.wild.warning
	elif me.ground>=0 and sim.cracked.has(me.ground):
		warning="岩面碎裂"
	elif me.field_warning!="":warning=me.field_warning
	# Storm teeth, cracks and steam still move on the gameplay clock.
	if warning!="" and (not me.solo_footwork or book.prefs.assist):ct(X,Y-100,warning,19,SUN,4,INK)
	post_ui.draw(self)

func context_key():
	if sim.me.carried_by:return ["drop","下来走路"]
	if sim.me.passenger: return ["drop","放下队友"]
	if sim.offers.has(sim.id): return ["accept","接受背负" if sim.offers[sim.id].ride else "抓住队友"]
	if sim.nearest(4.85,true): return ["revive","救起队友"]
	if sim.aboard:
		var case_id=sim.r.near_cabinet(sim.me.p)
		if case_id>=0: return ["cabinet|"+str(case_id),"查看  ·  "+book.BADGE_GROUPS[case_id]]
		var cabinet=near_exhibit()
		if cabinet>=0: return ["exhibit|"+str(cabinet),"展品  ·  "+EXHIBIT_LIST[cabinet][0]]
		return []
	if sim.r.voyage_live and not sim.cables.list.is_empty():
		var line=sim.cables.nearby()
		if line>=0:return ["cable|"+str(line),sim.cables.prompt]
	if sim.r.voyage_live and sim.wild.prompt!="":
		var idx=sim.wild.nearby()
		if idx>=0:return ["secure|"+str(idx),sim.wild.prompt if book.prefs.assist else "触碰"]
	if not sim.express.is_empty() and sim.near_express()>=0: return ["collect_post","取山间急件"]
	var loot=sim.reachable_loot
	if loot>=0 and not sim.taken.has(loot):return ["pick|"+str(loot),R.ITEMS[sim.r.tiles[loot].item]]
	var mail=sim.cargo.nearby(sim)
	if mail>=0:return ["crate|"+str(mail),"查看双封箱"]
	if not sim.reward.is_empty(): return ["perks","挑选装备"]
	if sim.is_camp(): return ["cook","营地烹饪"]
	return []

func _place_tag(anchor:Vector2,half:float,forced:bool=true):
	var x=clampf(anchor.x,left+half+4,right-half-4)
	var y=clampf(anchor.y,top+177,bottom-248)
	var opts=[0,-43,43,-86,86,-129,129,-172,172,-215,215,-258,258]
	var step=half*2+11
	var columns=[x,x+step,x-step,X+110+half,X-110-half,x+2*step,x-2*step,left+half+9,right-half-9]
	var best=Rect2()
	var price=INF
	for k in range(columns.size() if forced else 1):
		var mid=clampf(columns[k],left+half+4,right-half-4)
		var dx=mid-x
		if dx*dx>=price: continue
		for j in (opts.size() if forced else 3):
			var score=dx*dx+opts[j]*opts[j]
			if score>=price: break
			var test=Rect2(mid-half,y+opts[j]-20,half*2,40)
			if test.position.y<top+153 or test.end.y>bottom-213: continue
			var free=true
			for b in label_boxes:
				if test.intersects(b):
					free=false
					break
			if free:
				best=test
				price=score
				break
	if not best.has_area(): return Vector2.INF
	label_boxes.append(best)
	return best.get_center()

func teammate_labels():
	# Keep the centre of the screen open for the courier's hands and feet.
	label_boxes.append(Rect2(X-103,Y-82,206,238))
	if sim.players.size()<2: return
	var cam=view.cam
	var keys=sim.players.keys()
	keys.sort()
	for key in keys:
		if key==sim.id or key==view.watcher: continue
		var d=sim.players[key]
		if d.get("lost",false):continue
		var v=d.p+Vector3.UP*2.03
		var distance=(sim.players[view.watcher].p if view.watcher and sim.players.has(view.watcher) else sim.me.p).distance_to(d.p)
		var label=sim.player_name(key)+"  "+str(roundi(distance))+"m"
		var below=sim.aboard and sim.r.in_museum(d.p)
		var other_floor=sim.aboard and below!=sim.r.in_museum(sim.me.p)
		var call=sim.calls.get(key,{})
		if call.is_empty() and not d.down and not book.prefs.assist:continue
		if not call.is_empty(): label=call.text+"  ·  "+sim.player_name(key)
		if d.down: label="救援 "+str(ceili(d.get("left",0.0)))+"s  "+label
		elif d.done: label="已到达  "+label
		if other_floor: label=("楼下  " if below else "甲板  ")+label
		var delta=cam.to_local(v)
		var behind=delta.z> -0.10
		var pos=cam.unproject_position(v) if not behind else Vector2(X,Y)
		var at_edge=behind or pos.x<left+18 or pos.x>right-18
		if at_edge or other_floor:
			pos.x=left if delta.x<0 else right
			pos.y=Y-84
			if not other_floor:
				if behind: label="身后  "+label
				if delta.x<0: label="← "+label
				else: label+=" →"
		if view.masking.get(key,false) and not at_edge and not other_floor:
			pos.x=X+(-1 if delta.x<0 else 1)*(129+text_width(label,17)*0.5)
			pos.y=Y-46
		# Close first-person greetings should leave the other courier's face clear.
		if not at_edge and not other_floor and not view.masking.get(key,false) and book.prefs.get("fp",false) and distance<4.2 and not d.down:
			if call.is_empty() and not d.done:continue
			var eye=cam.unproject_position(d.p+Vector3.UP*1.44)
			if eye.y<top+250:
				var gap=clampf(224./maxf(distance,.65),74.,250.)+text_width(label,17)*.5
				pos.x=eye.x+(gap if eye.x<=X else -gap)
		var pt=_place_tag(pos,17+text_width(label,17)*0.5)
		if not pt.is_finite(): continue
		var c=RED if d.down else (GOLD if call.get("flare",false) else (GLASS if at_edge or other_floor else TEAL))
		tag(pt.x,pt.y,label,c,INK if c==GOLD else LIGHT,17)
func _clear_label(a:Vector3,b:Vector3)->bool:
	var n=ceili(a.distance_to(b)/.83)
	for i in range(1,n):
		var pt=a.lerp(b,float(i)/n)
		if sim.r.camera_blocked(pt):return false
	return true

func world_labels():
	teammate_labels()
	var cam=view.cam
	if sim.me.did_finish: return
	var me=sim.me
	tide_ui.mark_world(self)
	var label=not me.solo_footwork or book.prefs.assist
	var sounds=sim.pouch.signals
	if not label and sounds.mark_until<=sim.clock:return
	if label and me.lamp>0 and sim.r.voyage_live and sim.wild.prompt.is_empty():
		var cap=26.
		for trap in sim.wild.hazards:
			if trap.solved or me.p.distance_squared_to(trap.root)>cap*cap:continue
			var pos=trap.root+Vector3.UP*1.15
			if cam.is_position_behind(pos) or not _clear_label(cam.position,pos):continue
			var mark=cam.unproject_position(pos)
			if mark.x<left+96 or mark.x>right-96 or mark.y<top+152 or mark.y>bottom-201:continue
			var at=_place_tag(mark,73.,false)
			if at.is_finite():
				tag(at.x,at.y,sim.wild.title(trap.kind),GLASS,SUN,16)
				break
	if label and me.lamp>0:
		for d in sim.hazard_data:
			if not d.warning or d.pos.distance_to(me.p)>33 or cam.is_position_behind(d.pos): continue
			var pt=cam.unproject_position(d.pos+Vector3.UP*1.5)
			if pt.y>top+124 and pt.y<bottom-145: tag(pt.x,pt.y,"危险",RED,LIGHT,15)
	if tide_ui.aiming:return
	for k in view.drops:
		var t=sim.r.tiles[k]
		var dist=me.p.distance_to(t.p)
		# The shell labels distant finds itself. Keep a close echo until it expires.
		var echo=sounds.mark_until>sim.clock and k in sounds.marks
		if (not label and not echo) or (dist>=5.2 and echo):continue
		var sealed=sim.cargo.crates.has(k)
		if not echo and me.scope<=0 and (me.lamp<=0 or t.item!=4):continue
		if dist>(54 if t.item==4 else 26):continue
		var pos=t.p+Vector3.UP*1.55
		if cam.is_position_behind(pos) or sim.fallen.has(k): continue
		var screen=cam.unproject_position(pos)
		if screen.y<top+122 or screen.y>bottom-111 or screen.x<left+33 or screen.x>right-33: continue
		if screen.y>bottom-234 and (screen.x<left+322 or screen.x>right-322): continue
		if absf(screen.x-X)<108 and absf(screen.y-Y)<140: screen.y=minf(screen.y,Y-107)
		var point_label=_place_tag(screen,46,t.item==4)
		if not point_label.is_finite(): continue
		if sealed:tag(point_label.x,point_label.y,"双封箱",TEAL,LIGHT,16)
		elif t.item==4: tag(point_label.x,point_label.y,"邮票",GOLD,INK,16)
		else: ct(point_label.x,point_label.y,R.ITEMS[t.item],17,LIGHT,4,INK)

func pack_page():
	preload("res://inventory.gd").draw_bag(self)

func camp_page():
	preload("res://inventory.gd").draw_camp(self)

func perks_page():
	var supply=preload("res://leg_supply.gd")
	var n=supply.quantity(sim.r.code,sim.reward)
	var items=false
	for choice in sim.reward:
		if choice<0: items=true
	var org=shelf(810,208,"营地补给   ·   三选一" if items else "营地赠礼   ·   三选一")
	for i in sim.reward.size():
		var k=sim.reward[i]
		var x=org.x+145+i*260
		var y=org.y+108
		var key="perk|"+str(k)
		if i:sl(x-130,y-23,x-130,y+69,LINE,1.)
		if sim.dispatch!=null and preload("res://post_kit.gd").draw(self,i,x,y):continue
		var label=R.PERKS[k][0] if k>=0 else R.ITEMS[-k]+" × "+str(n)
		if k>=0:glyph(["grip","jump","heart","rope","bag","mount","star","view","go","stamp"][k],x,y,25,GOLD)
		else:atlas(loot,-k-1,x,y,73)
		if k<0 and supply.goes_to_locker(sim.me,-k,n):label+="  ·  寄存"
		copy_line(x,y+58,label,20,SUN if active(key) else LIGHT,244.,1)
		hit(key,x-118,y-38,236,122)

func team_page():
	modal(896,586,"邮差小队    /    "+str(sim.players.size())+" 人")
	var x=X-405
	var y=Y-184
	var j=0
	for i in sim.players:
		var d=sim.players[i]
		var b=y+j*77
		rect(x,b,810,68,Color("e3ead9"),14)
		crew_portrait(j,book.prefs if i==sim.id else d,x+38,b+34,59)
		copy_line(x+85,b+32,sim.player_name(i)+("  ·  我" if i==sim.id else ""),22,NAVY,173.)
		var here=("展厅" if sim.r.in_museum(d.p) else "甲板") if sim.aboard else "营地 %d    体力 %d"%[d.cp/sim.r.length,d.st]
		if sim.aboard and sim.is_ready(i): here+="   ·   已准备"
		if d.get("lost",false): here="信鸥   ·   %d 秒"%ceili(d.get("left",0.0))
		elif d.down: here="救援   ·   %d 秒"%ceili(d.get("left",0.0))
		copy_line(x+270,b+32,here,18,MID,206.)
		if i==sim.id and not d.down and not d.get("lost",false):button("laugh",x+638,b+8,147,50,"大笑",AQUA,INK,20)
		if i!=sim.id and not d.get("lost",false):
			if d.p.distance_to(sim.me.p)>5.25: rt(x+780,b+32,"相距 %d 米"%d.p.distance_to(sim.me.p),19,TEAL)
			elif d.down: button("save|"+str(i),x+630,b+8,157,48,"救起",GOLD)
			else:
				button("pull|"+str(i),x+485,b+8,140,48,"伸手",GOLD,INK,19)
				button("carry|"+str(i),x+640,b+8,145,48,"背你",AQUA,INK,19)
		j+=1
	if j<2:
		ct(X,y+145,"同一 Wi-Fi 下，朋友可在「局域网结伴」中加入",21,TEAL)
		ct(X,y+201,"房主 IP    "+"  ".join(address.slice(0,3)) if lan.online() else "存档退出后，在「局域网结伴」里查看可续玩的营地。",20,MID)
	button("call",x,y+330,380,62,"发送标记",GOLD,INK,22,"ping")
	button("back",x+425,y+330,380,62,"回到船上" if sim.aboard else "返回山间",LIGHT)
func signals_page():
	modal(700,450,"甲板呼喊" if sim.aboard else "山间呼喊")
	button("laugh",X+94,Y-201,143,46,"大笑",AQUA,INK,20)
	for i in 6:
		button("ping"+str(i),X-303+i%2*312,Y-114+i/2*91,292,72,J.CALLS[i],GOLD if i==1 else LIGHT,INK,23,"ping")
