extends "res://hud.gd"
const DECK_KEYS=["passport","wardrobe","setup","bell","museum"]
const DECK_TITLES=["护照","换装","航线","敲钟","展厅"]
const DECK_ICONS=["book","star","mount","team","stamp"]
var gallery=null
var gallery_path=""
var capture_wait=false
var dressing_finger=-1
var book_from="home"
var was_in_port=false
var album_flash=0.0
var new_card=false
var decline_time=0.0
var launch_counter=0
var item_page=0
var pot_page=0
var first_visit=true
var first_look=0.0
var confirmed=false
var last_game_page="play"
var homing=0.0
func deck_clock():
	if sim.aboard and sim.photo_left>0 and (page!="pause" or lan.online()):
		return sim.photo_left
	return 0.0

func pause_page():
	if not sim.aboard or sim.photo_left<=0. or lan.online():
		super.pause_page()
		return
	# The old camp is still valid. Only resuming this countdown can replace it.
	modal(680,306,"晴海号   /   合影暂停","")
	ct(X,Y-16,"%d 秒后出发"%ceili(sim.photo_left),23,INK)
	button("leave",X-292,Y+34,280,64,"返回首页",LIGHT,INK,22,"back")
	button("back",X+12,Y+34,280,64,"继续合影",GOLD,INK,22,"view")

func notice_stamp(x,y,r,star_text,dark=false):
	var c=TEAL if dark else RED
	rim(x,y,r,c,3)
	rim(x,y,r-6,c,1.6)
	for i in 12:
		var v=Vector2(0,1).rotated(TAU/12*i)
		draw_line(Vector2(x,y)+v*(r-12),Vector2(x,y)+v*(r-9),c,1.7,true)
	glyph("mount",x,y-6,r*0.34,c)
	ct(x,y+16,star_text,15,c)

# Transform each compound control as a unit. Keeping this here also
# covers the deck and museum without moving their world-space fixtures.
var _touch_in_play=false
func _touch_start():
	_touch_in_play="helm" in self and helm!=null and not helm.desktop and (
		sim.aboard or not (sim.me.lost or sim.me.did_finish or sim.me.down>0 or sim.me.carried_by))
	if _touch_in_play:helm.layout.start(self)

func _touch_begin(id:String,x:float,y:float)->Array:
	if not _touch_in_play:return []
	return helm.layout.begin_group(self,id,x,y)

func _touch_end(frame:Array):
	if not frame.is_empty():helm.layout.end_group(self,frame)

func _touch_key(key:String,x:float,y:float,r:float,icon:String,bg=GLASS,fg=LIGHT):
	var slot="team" if key=="showteam" else key
	var frame=_touch_begin(slot,x,y)
	round_button(key,x,y,r,icon,bg,fg)
	_touch_end(frame)

func _touch_pad(a,sign):
	if not _touch_in_play or (joy>=0 and not helm.layout.fixed_stick(self)):
		draw_pad(a,sign)
		return
	var hub=origin if joy>=0 else Vector2(a-sign*124,bottom-132)
	var frame=_touch_begin("stick",hub.x,hub.y)
	draw_pad(a,sign)
	_touch_end(frame)

func _touch_blocked(rect_:Rect2)->bool:
	if not _touch_in_play or not helm.layout.active():return false
	for box in label_boxes:
		if rect_.intersects(box):return true
	return false

func on_board():
	if deck_clock()>0:
		photo_frame()
		return
	var x=left
	var y=top
	var flip=book.prefs.left
	var a=right if flip else left
	var sign=1.0 if flip else -1.0
	var b=left if flip else right
	var me=sim.me
	var r=sim.r
	var below=r.in_museum(me.p)
	var stairs=r.on_stairs(me.p)
	var hot=-1 if below else r.near_spot(me.p,3.25)
	var lower=below and not stairs
	if lower:
		rect(x,y,116,44,GLASS,22)
		glyph("star",x+23,y+22,14,GOLD)
		ct(x+72,y+22,"%d/64"%book.earned.size(),19,LIGHT)
	_touch_key("pause",right-32,y+33,30,"pause")
	_touch_key("center",right-106,y+33,30,"view")
	_touch_key("showteam",right-180,y+33,30,"team")
	if lan.online():
		var ready=sim.is_ready(sim.id)
		button("bell" if sim.id==1 else "toggle_ready",right-224,y+83,222,55,ready_label() if sim.id==1 else ("取消准备" if ready else "准备"),GOLD if not ready or sim.id==1 else AQUA,INK,20)
	else:
		button("bell",right-186,y+83,146,55,"出发",GOLD,INK,21,"go")
	if not below and not stairs and book.prefs.assist:
		action_chip("museum",X-82,y+4,164,"成就展厅")
	if homing>0:
		var to=view.target_pos()
		if not view.cam.is_position_behind(to):
			var goal=view.cam.unproject_position(to+Vector3.UP*1.2)
			goal.x=clampf(goal.x,left+285,right-285)
			goal.y=clampf(goal.y,top+139,bottom-217)
			label_boxes.append(Rect2(goal.x-61,goal.y-20,122,41))
			tag(goal.x,goal.y,"楼梯口" if below and view.ship_marker!=4 else "展厅入口",GOLD,INK,18)
	for i in (0 if below or not book.prefs.assist else 5):
		var spot=sim.r.spots[i]
		var target=spot.p+Vector3.UP*[2.72,3.15,2.23,4.22,2.68][i]
		if view.cam.is_position_behind(target): continue
		var pos=view.cam.unproject_position(target)
		if pos.x<left+67 or pos.x>right-67 or pos.y<top+42 or pos.y>bottom-211: continue
		var d=spot.p.distance_to(sim.me.p)
		if (d>20.0 and i!=3) or (i==3 and d>23): continue
		if pos.x>right-272 and pos.y<y+166: continue
		if absf(pos.x-X)<191 and pos.y<y+90 or i==4 and homing>0: continue
		if _touch_blocked(Rect2(pos.x-59,pos.y-25,118,50)):continue
		var active_=i==hot
		label_boxes.append(Rect2(pos.x-59,pos.y-20,118,48))
		tag(pos.x,pos.y,spot.name,GOLD if active_ else GLASS,NAVY if active_ else LIGHT,18)
		hit(DECK_KEYS[i],pos.x-59,pos.y-25,118,50)
		var hue=GOLD if active_ else LIGHT
		poly([pos.x-7,pos.y+19,pos.x+7,pos.y+19,pos.x,pos.y+27],hue)
	teammate_labels()
	_touch_pad(a,sign)
	if not sim.me.carried_by:
		_touch_key("jump",b+sign*99,bottom-109,64,"jump",GOLD,INK)
		_touch_key("grip",b+sign*233,bottom-75,47,"grip",TEAL,LIGHT)
	if lan.online():
		_touch_key("call",a-sign*70,bottom-288,34,"ping",GLASS,LIGHT)
		if not sim.me.carried_by and not sim.me.passenger and not sim.offers.has(sim.id) and sim.nearest(5.5):_touch_key("reach",b+sign*118,bottom-249,45,"reach",TEAL)
	var key=context_key()
	if not key.is_empty():
		if key[0].begins_with("cabinet|") or key[0].begins_with("exhibit|"):
			round_button(key[0],X,bottom-137,34,"stamp" if key[0].begins_with("cabinet|") else "view",GOLD,INK)
		else:
			action_chip(key[0],X-72,bottom-164,144,key[1],true,58)
	elif not lower and not stairs and tide_ui.deck(self,hot):pass
	elif hot>=0 and not stairs and not book.prefs.assist:
		action_chip(DECK_KEYS[hot],X-51,bottom-88,102,DECK_TITLES[hot])
	if lower:
		action_chip("upstairs",X-99,bottom-76,108,"回甲板")
		round_button("passport",X+58,bottom-49,31,"book")
		return
	if not book.prefs.assist:
		return
	var width=clampf((right-left-604)*0.25,110.0,145.0)
	for i in 4:
		var bx=X+(i-2)*width+3
		var by=bottom-76
		var fg=NAVY if hot==i else LIGHT
		rect(bx,by,width-6,59,GOLD if hot==i else GLASS,15,1,Color(LIGHT,0.39))
		glyph(DECK_ICONS[i],bx+23,by+29,13,fg)
		copy_line(bx+(width-6)*0.5+(17 if lexicon.english else 14),by+29,DECK_TITLES[i],19,fg,width-50.,1)
		hit(DECK_KEYS[i],bx,by,width-6,59)

func ready_label():
	var ready=0
	for i in sim.players:
		if sim.is_ready(i): ready+=1
	return "敲钟   %d/%d"%[ready,sim.players.size()]

func draw_pad(a,sign):
	var hub=origin if joy>=0 else Vector2(a-sign*124,bottom-132)
	if joy<0 and stick.length_squared()<.01:
		circle(hub.x,hub.y,63,Color(INK,.13))
		rim(hub.x,hub.y,63,Color(LIGHT,.48),2)
		circle(hub.x,hub.y,24,Color(LIGHT,.52))
		return
	circle(hub.x,hub.y,83,Color(INK,0.33))
	rim(hub.x,hub.y,82,Color(LIGHT,0.64),3)
	for i in 4:
		var d=Vector2.UP.rotated(i*PI/2)
		draw_line(hub+d*68,hub+d*75,Color(LIGHT,0.9),4,true)
	var knob=hub+stick*48
	circle(knob.x,knob.y+3,34,Color(INK,0.43))
	circle(knob.x,knob.y,32,Color(LIGHT,0.83))
	rim(knob.x,knob.y,30,LIGHT,2)

func bell_page():
	modal(842,590,"船头集合   /   出航照")
	var x=X-375
	var y=Y-176
	txt(x,y,trip_label(sim.r.code)+"    "+R.MODENAMES[sim.r.mode]+"   ·   "+("今日航线 " if sim.daily else "航线 ")+str(R.visible_code(sim.r.code)),24,TEAL)
	var j=0
	var ids=sim.players.keys()
	ids.sort()
	for i in ids:
		var d=sim.players[i]
		var by=y+32+j*65
		rect(x,by,750,57,Color("e7ebd9") if not sim.is_ready(i) else Color("d9ecd6"),12)
		crew_portrait(j,book.prefs if i==sim.id else d,x+34,by+29,48)
		txt(x+79,by+28,sim.player_name(i)+("   ·   我" if i==sim.id else ""),22,INK)
		ct(X,by+28,"房主" if i==1 else "同行者",19,MID)
		rt(x+722,by+28,"已准备" if sim.is_ready(i) else "等待准备",21,TEAL if sim.is_ready(i) else MID)
		j+=1
	if j==1:
		ct(X,y+172,"船头钟响，留下一张出发照。",24,TEAL)
		ct(X,y+214,"同一网络的队友可以现在加入。" if lan.online() else "独自出航也能送完所有信件。",19,MID)
	var warn=sim.id==1 and book.has_run(lan.online())
	ct(X,y+320,("出航会替换上次建房的营地，单人进度保留。" if lan.online() else "出航会替换单人营地，组队进度保留。") if warn else "合影会保存在这台设备的航海护照里。",20,RED if warn else MID)
	button("setup",x,y+355,300,63,"航线设置",LIGHT,INK,22,"mount")
	if sim.id==1:
		button("start",x+320,y+355,430,63,"敲钟出航" if sim.all_ready() else "等待队友准备",GOLD if sim.all_ready() else LOCK,INK,24,"go")
	else:
		button("toggle_ready",x+320,y+355,430,63,"取消准备" if sim.is_ready(sim.id) else "准备好了",AQUA if sim.is_ready(sim.id) else GOLD,INK,24)

func photo_frame():
	var seconds=deck_clock()
	if seconds>1.27:
		tag(X,top+39,"晴海号   ·   出航照    "+str(clampi(ceili(seconds-1.27),1,3)),GLASS,LIGHT,22)
	elif seconds>0.59:
		if seconds>0.83:
			for corner in [Vector2(left,top),Vector2(right,top),Vector2(left,bottom),Vector2(right,bottom)]:
				var sign_x=1 if corner.x<X else -1
				var sign_y=1 if corner.y<Y else -1
				draw_line(corner,corner+Vector2(45*sign_x,0),LIGHT,4)
				draw_line(corner,corner+Vector2(0,45*sign_y),LIGHT,4)
			ct(X,bottom-56,"晴海号    /    第 "+str(R.visible_code(sim.r.code))+" 次航行    /    "+Time.get_date_string_from_system(),22,LIGHT,4,INK)
	else:
		draw_rect(Rect2(0,0,W,H),Color(0.02,0.15,0.23,clampf(1.18-seconds*2.0,0,1)))
		if seconds<0.32: ct(X,Y,"风暴来得比预报更早。",26,LIGHT,3,INK)
	if album_flash>0: draw_rect(Rect2(0,0,W,H),Color(LIGHT,album_flash*3.25))

func passport_page():
	modal(970,632,"航海护照   /   WINDPOST")
	chip("kit|tides",X+124,Y-289,266,46,"漂邮纪念戳  %d / 8"%tide_ui.earned(book),true)
	var x=X-442
	var y=Y-203
	rect(x,y,356,416,Color("18475a"),18)
	stripes(x+19,y+14,323)
	glyph("mail",x+43,y+61,20,GOLD)
	txt(x+77,y+61,"晴海号   ·   登船签",23,LIGHT)
	circle(x+178,y+159,66,Color("ffe6a7"))
	crew_portrait(0,book.prefs,x+178,y+158,138)
	ct(x+178,y+255,J.TAGS[book.prefs.nickname],30,LIGHT)
	copy_line(x+178,y+294,R.STYLES[book.prefs.style]+"   /   "+R.HATS[book.prefs.hat]+"   /   "+R.GEARS[book.prefs.gear],18,SUN,330.,1)
	if can_dress():
		button("wardrobe",x+30,y+334,296,57,"去更衣室",GOLD,INK,21)
	else:
		stripes(x+19,y+379,323)
	var xx=x+394
	txt(xx,y+24,"我的登山记录",25,NAVY)
	var list=[["山顶送达",str(book.stats.get("clear",0))+" 次"],["最高海拔",str(book.stats.get("altitude",0))+" 米"],["邮票",str(book.stats.get("stamps",0))+" 枚"],["救助队友",str(book.stats.get("revive",0))+" 次"],["徽章","%d / 64"%book.earned.size()]]
	for i in list.size():
		var by=y+80+i*45
		txt(xx,by,list[i][0],20,MID)
		rt(xx+329,by,list[i][1],22,INK)
		sl(xx,by+21,xx+338,by+21,Color("d7d9c9"),1)
	notice_stamp(x+824,y+119,56,"海关",true)
	if book.stats.get("clear",0)>0: notice_stamp(x+824,y+247,56,"登顶")
	button("journal",xx,y+308,232,55,"徽章册",AQUA,INK,20,"stamp")
	button("history",xx+246,y+308,238,55,"航程记录",LIGHT,INK,20)
	button("album",xx,y+378,232,58,"出航照" if gallery!=null else "还没有出航照",LIGHT if gallery!=null else LOCK,INK,20,"view")
	button("ecology",xx+246,y+378,238,58,"山海邮册",GOLD,INK,20,"mail")

var zone_focus=0
func ecology_page():
	modal(1020,640,"山海邮册   /   风里的旧信" if _windbook else "山海邮册   /   晴海号")
	var x=X-466
	var y=Y-207
	var total=0
	var rescued=0
	var marks=0
	var tides=0
	for i in R.ZONES.size():
		var flags=Windbook.read_flags(book,i)
		if flags:rescued+=1
		if flags&2:marks+=1
		if flags&4:tides+=1
		var visits=book.stats.get("zone"+str(i),0)
		var express=book.stats.get("express"+str(i),0)
		var xx=x+i%3*152
		var yy=y+(i/3)*103
		if visits: total+=1
		var key="wild|"+str(i)
		rect(xx,yy,142,93,GOLD if i==zone_focus or active(key) else (Color("d7e6d9") if visits else Color("e9e4d1")),11,1,TEAL if visits else Color("d2cab7"))
		if _windbook and flags:
			Windbook.ribbon(self,i,flags,xx+71,yy+34,53.)
			copy_line(xx+71,yy+74,R.ZONES[i],17,INK,131.,1)
		elif visits and not _windbook:
			copy_line(xx+71,yy+29,R.ZONES[i],20,INK,125.,1)
			glyph("stamp",xx+20,yy+65,11,TEAL)
			ct(xx+84,yy+65,"到达 %d 次"%visits,16,TEAL)
			if express: glyph("mail",xx+131,yy+6,11,RED)
		else:
			glyph("mail",xx+71,yy+31,16,MID)
			ct(xx+71,yy+65,"第 %02d 封"%(i+1),16,MID)
		hit(key,xx,yy,142,93)
	if rescued:
		button("windbook",x+304,y+309,142,93,"回信" if _windbook else "旧信 %d"%rescued,AQUA,INK,20,"mail")
	var u=x+478
	rect(u,y,451,402,Color("e5ebd8"),14)
	var seen=book.stats.get("zone"+str(zone_focus),0)>0
	if _windbook:Windbook.card(self,u,y,zone_focus,Windbook.read_flags(book,zone_focus))
	elif seen:
		var letter=R.LETTERS[zone_focus] if zone_focus<6 else R.EXTRA_LETTERS[zone_focus-6]
		var delivered=book.stats.get("express"+str(zone_focus),0)
		var resolved=book.stats.get("wild_zone"+str(zone_focus),0)
		var line_stats="急件 %d 封   ·   排险 %d 次"%[delivered,resolved]
		if lexicon.english:
			copy_line(u+24,y+29,R.ZONES[zone_focus],26,NAVY,401.)
			copy_line(u+24,y+61,line_stats,17,TEAL,401.)
		else:
			txt(u+24,y+43,R.ZONES[zone_focus],28,NAVY)
			rt(u+425,y+43,line_stats,17,TEAL)
		sl(u+22,y+84,u+428,y+84,Color("b9caae"),2)
		glyph("mail",u+43,y+139,17,TEAL)
		txt(u+75,y+139,letter[0],22,TEAL)
		var h=y+205
		for row in letter[1].split("\n"):
			txt(u+24,h,row,fit_copy(row,397.,19) if lexicon.english else mini(19,int(397/maxi(1,row.length()))),INK)
			h+=43
		rt(u+422,y+352,"邮差  ·  "+J.TAGS[book.prefs.nickname],17,MID)
	else:
		circle(u+225,y+154,64,PAPER)
		glyph("mail",u+225,y+154,38,TEAL)
		ct(u+225,y+256,"第 %02d 封   ·   等待回信"%(zone_focus+1),22,MID)
	var line_="山野 %d / 11    ·    穿越十段 %d 次    ·    最高 %d 阶    ·    信鸥送风 %d 次"%[total,book.stats.get("long_run",0),book.stats.get("rank",0),book.stats.get("guide",0)]
	if _windbook:line_="旧信 %d / 11    ·    山野留印 %d / 11    ·    盐墨显字 %d / 11"%[rescued,marks,tides]
	copy_line(x+1,y+459,line_,19,TEAL,682.)
	button("back",x+702,y+431,221,55,"回到护照",GOLD,INK,21)

func history_page():
	modal(944,622,"登顶航程    /    最近八次")
	var x=X-433
	var y=Y-199
	for i in 5: txt(x+[0,206,379,495,672][i],y,["航线","难度","同行","用时","邮票"][i],18,MID)
	if book.voyages.is_empty():
		glyph("mount",X,Y-23,54,TEAL)
		ct(X,Y+77,"登顶后，这里会记下你的航程。",22,MID)
	for i in book.voyages.size():
		var b=book.voyages[i]
		var by=y+26+54*i
		rect(x-6,by,871,48,Color("e6ecda"),9)
		var fields=[str(R.visible_code(b.code))+" · "+["经典","十段","轻装"][R.kind_of(b.code)],R.MODENAMES[b.mode]+(" "+str(R.rank_of(b.code))+"阶" if R.rank_of(b.code) else ""),str(b.party)+" 人",clock_text(b.seconds),str(b.stamps)+" 枚"]
		for j in 5: copy_line(x+[5,206,379,495,672][j],by+24,fields[j],20,INK,[194,165,109,165,84][j])
		if sim.aboard and sim.id==1: button("historycode|"+str(i),x+765,by+2,91,40,"重走",GOLD,INK,18)
func album_page():
	draw_rect(Rect2(0,0,W,H),Color("0c263bfa"))
	if gallery!=null:
		var scale_factor=minf((W-108)/gallery.get_width(),(H-128)/gallery.get_height())
		var dims=gallery.get_size()*scale_factor
		var corner=Vector2(X-dims.x/2,Y-dims.y/2)
		rect(corner.x-11,corner.y-11,dims.x+22,dims.y+22,PAPER,5)
		draw_texture_rect(gallery,Rect2(corner,dims),false)
	ct(X,bottom-10,"最近一次出航照    /    仅保存在本机",18,LIGHT)
	round_button("back",right-25,top+32,26,"close",TEAL)

const EXHIBIT_LIST=[
	["雪山沙盘","mount","从海风吹起的第一面红旗，到云上最后一座灯塔。","这里记着你走过的每一段山。",["最高海拔","altitude","米"],["最远航段","stage","段"],["到访营地","camps","次"],["攀附岩壁","grip","次"]],
	["登顶纪念","star","每次登顶，杯沿就多一道刻痕。","再回到山口，试一次不坠落的投递。",["登顶","clear","次"],["无坠落山段","flawless","段"],["追云全程","chase_round","次"],["特快投递","swift","段"]],
	["救援绳结","rope","打一个结，就能让后来的人借一把力。","这根绳上也记着那些把你拉上去的手。",["拉起与救援","revive","次"],["被救起","rescued","次"],["背起同伴","carry","次"],["借绳上山","rope","次"]],
	["山巅邮戳","stamp","这枚邮戳的边缘还沾着一点泥。","同行者拾到的邮票，也会盖进你的护照。",["收藏邮票","stamps","枚"],["集齐四枚","full","段"],["点亮徽章","badges","枚"],["旅途新装","styles","套"]],
	["晴海号","team","这艘船总在晨光里等最后一位旅客。","船上还有一封没人认领的信。",["结伴送达","team","段"],["独自送达","solo","段"],["今日航线","daily","段"],["泳池寻信","pool","次"]],
	["口袋风筝","jump","风把小小的邮包托上了天。","从云里往下看，晴海号只有指甲盖那么大。",["滑翔时长","glide","秒"],["使用风筝","item10","次"],["乘坐气球","balloon","次"],["起跳","jump","次"]]
]
var show_item=0
func near_exhibit():
	if not sim.aboard or not sim.r.in_museum(sim.me.p) or sim.r.on_stairs(sim.me.p): return -1
	var idx=-1
	var best=1.97
	for i in sim.r.exhibits.size():
		var obj=sim.r.exhibits[i]
		var d=sim.me.p.distance_to(obj.p)-obj.r
		if d<best:
			best=d
			idx=i
	return idx

func exhibit_panel():
	var d=EXHIBIT_LIST[show_item]
	modal(866,568,"晴海号展品    /    "+d[0])
	var x=X-387
	var y=Y-174
	circle(x+62,y+49,50,TEAL)
	rim(x+62,y+49,44,SUN,2)
	glyph(d[1],x+62,y+49,23,SUN)
	txt(x+140,y+25,d[2],20,NAVY)
	txt(x+140,y+72,d[3],20,TEAL)
	for i in 4:
		var field=d[i+4]
		var amount=book.stats.get(field[1],0)
		if field[1]=="badges": amount=book.earned.size()
		if field[1]=="styles":
			amount=0
			for n in R.UNLOCK:
				if book.stats.get("stamps",0)>=n: amount+=1
		var xx=x+i%2*391
		var yy=y+132+i/2*93
		rect(xx,yy,378,80,Color("e4ead6"),15)
		txt(xx+22,yy+39,field[0],20,TEAL)
		rt(xx+355,yy+39,str(amount)+" "+field[2],24,NAVY)
	ct(x+112,y+377,"%02d   /   06"%(show_item+1),19,MID)
	button("ex_journal",x+212,y+345,275,59,"相关徽章",AQUA,INK,20,"star")
	button("back",x+499,y+345,270,59,"继续参观",GOLD,INK,21)
