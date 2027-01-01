extends RefCounted
var visible_for=0.
var opacity=0.
var prompt=""
var probe_in=0.
var warned=false

func tick(u,dt):
	var j=u.sim
	var me=j.me
	if me==null or j.aboard:
		opacity=0.
		visible_for=1.
		return
	var c=j.r.voyage_live and not j.wild.warning.is_empty()
	warned=c or me.field_warning!="" or (me.ground>=0 and j.cracked.has(me.ground))
	if warned or me.wall>=0 or me.stam+.65<me.base_stamina() or me.boost>0 or me.shield or me.spring:
		visible_for=1.7
	else:visible_for=maxf(0.,visible_for-dt)
	opacity=move_toward(opacity,1. if visible_for>0 else 0.,dt*(10. if visible_for>0 else 2.6))
	probe_in-=dt

func vitals(u,me):
	if opacity<=0.:return
	var x=u.left+9.
	var y=u.bottom-41.
	var length=298.
	var scale=length/me.base_stamina()
	var edge=x+length
	var line=u.RED if warned or me.stam<18. else u.LIGHT
	u.draw_rect(Rect2(x-3,y-3,length+6,20),Color(u.INK,.84*opacity))
	u.draw_rect(Rect2(x-4,y-4,length+8,22),Color(line,.86*opacity),false,1.4)
	for i in u.Reserve.COUNT:
		var start=maxf(x,edge-me.blocked_by(i)*scale)
		var w=edge-start
		if w>=.5:
			var c=u.INKS[i]
			u.draw_rect(Rect2(start,y,w,14),Color(c,.48*opacity))
			for d in range(0,int(w)-5,8):u.sl(start+d,y+14,start+d+5,y,Color(c,opacity),1.9)
			if w>16.:u.glyph(u.MARKS[i],start+w*.5,y-15,8.,Color(c,opacity))
		edge=start
		if edge<=x:break
	var fill=clampf(me.stam*scale,0.,edge-x)
	var tint=u.SUN if me.boost>0 else (u.AQUA if me.stam>=18. else Color("ff8667"))
	if fill>0:
		u.draw_rect(Rect2(x,y,fill,14),Color(tint,opacity))
		u.sl(x,y+1,x+fill,y+1,Color(u.LIGHT,.56*opacity),1.4)
		if fill>2.:u.sl(x+fill-1,y,x+fill-1,y+14,Color(u.LIGHT,opacity),2.)
	var n=0
	for v in [[me.boost>0,"bolt"],[me.shield,"guard"],[me.spring,"jump"]]:
		if v[0]:
			u.glyph(v[1],x+12+n*27,y-34,10.,u.SUN)
			n+=1

func _line(u,text,y,tint=null):
	u.ct(u.X,y,text,18,u.LIGHT if tint==null else tint,4,u.INK)

func _parcels(u):
	var j=u.sim
	var d=j.dispatch
	if d==null or not d.active_kind():return
	var x=u.right-155.
	var y=u.bottom-142.
	if d.active_kind()==d.NEST:
		u.post_ui.token(u,x-23,y,32.,3 if d.nest.hungry else d.nest.phase())
	else:u.glyph("mail",x-21,y,11,u.LIGHT)
	var health=clampf(d.integrity*.01,0.,1.)
	u.draw_rect(Rect2(x-2,y-5,147,10),u.GLASS)
	u.draw_rect(Rect2(x,y-3,143*health,6),u.AQUA if health>=.7 else u.RED)
	u.sl(x+100,y-6,x+100,y+6,u.LIGHT,2)
	if d.cast.away():u.post_ui._bird(u,x-50,y,16,u.SUN)
	elif d.wrap>0. or d.ready:u.glyph("guard",x-50,y,11,u.AQUA if d.wrap>0. else u.SUN)
	elif d.strain>0.:u.post_ui._risk(u,d.active_kind(),x-50,y)

func _case(u,tile):
	var j=u.sim
	u.cargo_ui.focus(j,tile)
	var who=u.cargo_ui.to
	var en=u.lexicon.english
	var y=u.bottom-102
	var key=u.helm.keys
	var valid=who in u.cargo_ui._recipients(j)
	if u.lan.online():
		var name="自己" if who==j.id else j.player_name(who) if valid else "收件人走远了"
		_line(u,key.key("recipient",en)+"   "+u.local_text(name),y-43,u.LIGHT if valid else u.RED)
	for i in 2:
		var xx=u.X+(-58 if not i else 58)
		var known=i==0 or j.cargo.insight>j.clock
		if known:u.atlas(u.loot,(j.r.tiles[tile].item if i==0 else j.cargo.crates[tile])-1,xx,y,38.)
		else:
			u.ct(xx,y,"?",27,u.AQUA,4,u.INK)
			if "gull" in j.pouch.slots and j.pouch.nearby(j,j.id):_line(u,j.cargo.clue(j,tile),y+64)
		u.ct(xx,y+32,key.key("act" if i==0 else "other",en),16,u.SUN,3,u.INK)

func draw(u):
	var j=u.sim
	var p=j.me
	var en=u.lexicon.english
	var k=u.helm.keys
	var pointer=u.helm.held.has("cursor")
	var hints=pointer or u.book.prefs.assist
	if u.deck_clock()>0:u.photo_frame();return
	if u.helm.clean and not u.helm.recapture:return
	if u.helm.recapture:
		_line(u,"Click to resume" if en else "点击继续",u.Y)
		return
	if not j.aboard:
		if p.lost:
			u.teammate_labels()
			var waiting=j.gull_target
			var follow=j.player_name(waiting) if j.players.has(waiting) else u.local_text("等队友到达")
			_line(u,follow+"    %ds"%ceili(p.lost_left),u.top+38)
			_line(u,k.key("act",en)+"  "+u.local_text("送顺风")+"    "+k.key("cycle",en)+"  "+u.local_text("切换跟随"),u.bottom-46)
			return
		u.world_labels()
		if p.did_finish:
			_line(u,k.key("ready",en)+"  "+u.local_text("回到结算")+"    "+k.key("cycle",en)+"  "+u.local_text("切换队友"),u.bottom-50)
			return
		if p.hurt>0 and p.down<=0:
			for i in 6:u.draw_rect(Rect2(5*i,5*i,u.W-10*i,u.H-10*i),Color(u.RED,p.hurt*(.58-.084*i)),false,6)
		vitals(u,p)
		if p.down>0:
			var rescue=p.rescue_window>0. and not p.rescue_solo
			_line(u,u.local_text("等待救援" if rescue else "返营")+"   %ds"%ceili(p.down),u.Y-39,u.SUN)
			return
		if j.r.mode>0:
			var danger=p.p.y-j.fog
			if danger<12. and (j.r.voyage_live or j.r.mode==2):_line(u,"云潮  %dm"%maxi(0,ceili(danger)),u.top+34,u.SUN if danger>=5. else u.RED)
		if j.cables.riding:
			u.bar(u.X-102,u.bottom-49,204,8,j.cables.progress,u.GOLD)
			return
		if p.breath>0:u.bar(u.X-75,u.Y+72,150,8,clampf(1.-p.breath/2.65,0.,1.),u.RED)
		elif warned and hints:
			var notice=j.wild.warning if j.r.voyage_live and j.wild.warning!="" else "岩面碎裂" if p.ground>=0 and j.cracked.has(p.ground) else p.field_warning
			_line(u,notice,u.Y-84,u.SUN)
		if p.sling.active:u.bar(u.X-44,u.Y+43,88,6,p.sling.progress,u.AQUA)
		_parcels(u)
		if not p.carried_by:u.helm.belt.draw(u)
		if u.tide_ui.aiming:u.tide_ui._aim(u)
		var tile=j.cargo.nearby(j)
		if tile!=u.cargo_ui.selected:u.cargo_ui.reset()
		if tile>=0 and not u.post_ui.busy() and not u.tide_ui.aiming and not p.carried_by:_case(u,tile)
	else:
		u.teammate_labels()
		if j.id!=1 and j.is_ready(j.id):u.rt(u.right-5,u.top+22,u.local_text("已准备"),18,u.AQUA,2,u.INK)
		if hints:
			var label="敲钟" if j.id==1 else "取消准备" if j.is_ready(j.id) else "准备"
			_line(u,k.key("route",en)+"  "+u.local_text("航线")+"     "+k.key("ready",en)+"  "+u.local_text(label)+"     "+k.key("passport",en)+"  "+u.local_text("护照"),u.bottom-35)
	if probe_in<=0.:
		probe_in=.09
		prompt=u.helm.actions.nearby(u)
		if not pointer and prompt not in ["revive","drop","accept","pact|answer","pact|accept"]:
			var aimed=u._world_action(Vector2(u.X,u.Y))
			if aimed!="":prompt=aimed
	if pointer:return
	var aiming=u.post_ui.aiming() or u.tide_ui.aiming
	var bright=aiming or prompt!=""
	u.draw_circle(Vector2(u.X,u.Y),3.8,Color(u.INK,.64),true,-1,true)
	u.draw_circle(Vector2(u.X,u.Y),2.5 if bright else 2.,u.SUN if bright else Color(u.LIGHT,.89),true,-1,true)
	if aiming:u.rim(u.X,u.Y,8.,Color(u.LIGHT,.7),1.4)
	elif hints and prompt!="":
		var act=u.context_key()
		var title=u.local_text(act[1]) if not act.is_empty() and act[0]==prompt else u.local_text("互动" if not en else "Interact")
		if j.aboard and prompt in u.DECK_KEYS:title=u.local_text(u.DECK_TITLES[u.DECK_KEYS.find(prompt)])
		_line(u,k.key("act",en)+"    "+title,u.Y+39)

func manual(u,pages:Array)->Array:
	var en=u.lexicon.english
	var keys=u.helm.keys
	var b={}
	for a in keys.bindings:b[a]=keys.key(a,en)
	for section in pages:
		match section[0]:
			"移动与攀爬":
				section[1][1]=("%s  Jump. Hold in the air to glide." if en else "%s  跳跃，在空中按住可滑翔。")%b.jump
				section[2][1]=("%s  Hold to grip. Jump to kick off a wall." if en else "按住 %s 抓墙，攀爬时跳跃蹬起。")%b.grip
				section[3][1]=("%s %s %s %s  Move. Hold %s to run." if en else "%s %s %s %s  移动，按住 %s 奔跑。")%[b.forward,b.left,b.backward,b.right,b.sprint]
				section[4][1]=("Mouse to look. %s to recenter. %s to change view." if en else "移动鼠标转身，%s 回正镜头，%s 切换视角。")%[b.center,b.camera]
			"登船与出航":
				section[1][1]=("%s  The host picks the route and difficulty." if en else "%s  房主选择航程、难度和航线。")%b.route
				section[3][1]=("%s  Ready up as crew or open the bell as host." if en else "%s  船员准备，房主打开敲钟合影。")%b.ready
				section[4][1]=("%s  Open the passport. Dress and change colors on board." if en else "%s  打开护照，登船后可换装和调色。")%b.passport
			"随行物品":
				section[1][1]=("%s  Pick up. %s  Backpack. %s  Use selected item." if en else "%s  互动拾取，%s  背包，%s  使用手中物品。")%[b.act,b.bag,b.use]
				section[2][1]=("%s  Open the shared pouch or take it at camp." if en else "%s  打开漂邮袋，或在营地接过邮袋。")%b.pouch
				section[3][1]=("%s  Use a rope or pin. Jump to release." if en else "%s  使用绳索或绳钉，跳跃松开。")%b.rope
				section[4][1]=("%s  Help or rescue a teammate. %s  View the crew." if en else "%s  拉手或救援，%s  查看队伍、背负队友。")%[b.help,b.team]
			"联机与续玩":
				section[1][1]="Use the same Wi-Fi. Choose Play on LAN to host or join." if en else "连同一网络，在「局域网结伴」建房或加入。"
			"投递  ·  从邮桌拿一件":
				section[1][1]=("%s  Take a parcel. Hold %s to point and click." if en else "%s  接件，也可按住 %s 移动鼠标点击实物。")%[b.act,b.cursor]
				section[3][1]=("%s  Aim a parcel. Press again to throw. Esc cancels." if en else "%s  瞄准包裹，再按一次抛出。Esc 收手。")%b.mail
			"投递  ·  护件与找回":
				section[2][1]=("%s  Return a parcel at the desk or protect it on the trail." if en else "%s  在原邮桌退件，离营后护件。")%b.protect
				section[3][1]=("%s  Call the gull to retrieve a thrown parcel." if en else "抛出后按 %s 叫海鸥找回。")%b.protect
			"投递  ·  顺风捎信":
				section[1][1]=("%s  Take an old letter from a wooden clip." if en else "%s  从木夹上捎一封旧信去下个营地。")%b.act
			"投递  ·  抛物与钩线":
				section[1][1]=("%s  Tap to drop or hold to throw. Hold %s to catch." if en else "%s  轻按放下，长按蓄力。面向队友按住 %s 接物。")%[b.throw,b.grip]
	var extra=["Keyboard & mouse" if en else "键盘和鼠标",
		["bag",("%s / %s  Browse items. %s to %s select slots." if en else "%s / %s  切换物品，%s 至 %s 选择当前四格。")%[b.prev,b.next,b.slot1,b.slot4]],
		["mail",("%s  Other seal. %s  Change recipient." if en else "%s  开另一封，%s  切换收件人。")%[b.other,b.recipient]],
		["jump",("%s  Tap to drop or hold to throw. %s  Catch." if en else "%s  轻按放下或长按蓄力投掷。按住 %s 接物。")%[b.throw,b.grip]],
		["view",("%s  Hide HUD. %s  Fullscreen. Rebind in Settings." if en else "%s  隐藏界面，%s  全屏。可在设置中改键。")%[b.clean,b.fullscreen]]]
	pages.insert(1,extra)
	return pages
