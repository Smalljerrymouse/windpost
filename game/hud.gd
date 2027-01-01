extends "res://ink.gd"

func bar(x,y,w,h,n,c):
	rect(x,y,w,h,Color("0b202e"),h/2)
	if n>0:
		rect(x+2,y+2,(w-4)*clampf(n,0,1),h-4,c,(h-4)/2)

# The leaf controls script overwrites these hooks.
func teammate_labels(): pass
func context_key(): return []

func home():
	var deep=Color(0.02,0.116,0.186,0.88)
	var see=Color(0.02,0.116,0.186,0)
	draw_polygon(PackedVector2Array([Vector2.ZERO,Vector2(W*0.62,0),Vector2(W*0.62,H),Vector2(0,H)]),PackedColorArray([deep,see,see,deep]))
	var x=left+66
	var y=Y-245
	var w=378.0
	var resume=not book.slot.is_empty()
	var shift=-14 if resume else 0
	var color=Color("113448")
	draw_set_transform(Vector2(x-10,y+12+shift),-0.052)
	var title="云脊邮差"
	txt(0,51,title,83,INK,0,11,INK)
	txt(0,45,title,83,LIGHT,0,9,INK)
	rect(9,102,330,36,RED,6,2,INK)
	ct(177,120,"W I N D P O S T    /    奶 蛙",18,LIGHT)
	for i in 3:
		sl(360+i*6,36+i*12,389+i*6,36+i*12,LIGHT,4)
	draw_set_transform(Vector2.ZERO)
	glyph("mail",x+395,y+43+shift,26,GOLD)
	var b=y+183+shift
	if resume:
		button("resume",x,b,w,64,"单人续玩    /    第 %d 站"%(book.run_for(false).stage+1) if book.has_run(false) else "从组队营地单人续玩",GOLD,INK,25,"go")
		b+=80
	button("solo",x,b,w,66,"独自登船",GOLD if not resume else PAPER,INK,26,"mount")
	button("lan",x,b+82,w,66,"局域网结伴",AQUA,INK,26,"team")
	button("passport",x,b+166,w*0.49,56,"航海护照",PAPER,INK,21,"stamp")
	button("help",x+w*0.51,b+166,w*0.49,56,"玩法",PAPER,INK,21,"book")
	round_button("settings",right-31,top+34,29,"settings",NAVY)
	rt(right,bottom-8,"WINDPOST   1.2.1",15,LIGHT,3,NAVY)

func trip_label(n:int):
	var level=R.rank_of(n)
	return R.TRIPS[R.kind_of(n)]+("  ·  "+str(level)+" 阶" if level else "")

func journey_setup():
	var editing=sim.id==1
	var m=mode if editing else sim.r.mode
	var number=code if editing else sim.r.code
	var s=seed_mode if editing else (1 if sim.daily else (0 if R.is_official(number) or R.is_relay(number) else 2))
	var trip=R.kind_of(number)
	var level=R.rank_of(number)
	modal(956,558,"晴海号    /    航海桌" if editing else "本次航线    /    由房主选择")
	var x=X-435
	var y=Y-164
	txt(x,y+28,"航程",21,MID)
	for i in 3:
		var slot=[1,2,0][i]
		chip("trip|"+str(slot) if editing else "locked",x+97+i*260,y,248,56,R.TRIPS[slot],trip==slot)
	txt(x,y+108,"难度",21,MID)
	for i in 3:
		chip("mode"+str(i) if editing else "locked",x+97+i*260,y+80,248,56,R.MODENAMES[i],m==i)
	txt(x,y+188,"航线",21,MID)
	for i in 3:
		chip("seed"+str(i) if editing else "locked",x+97+i*260,y+160,248,56,["随机航线","今日航线","指定编号"][i],s==i)
	sl(x,y+241,x+866,y+241,Color("d7d9c9"),1.5)
	txt(x,y+284,"编号",21,MID)
	txt(x+98,y+284,str(R.visible_code(number)),28,TEAL)
	if editing and s!=1:
		button("reroll" if s==0 else "code",x+617,y+257,248,54,"换一条" if s==0 else "修改编号",LIGHT,INK,20)
	if trip==1:
		button("ranks",x,y+336,319,61,"进阶挑战   /   "+(str(level)+" 阶 "+R.RANK_TITLES[level] if level else "关闭"),AQUA,INK,21)
	else:
		button("play",x,y+336,319,61,"回甲板",LIGHT,INK,21)
	button("apply" if editing else "bell",x+341,y+336,525,61,"确认航线" if editing else "前往集合",GOLD,INK,23,"go")

func rank_page():
	var editing=sim.id==1
	var n=code if editing else sim.r.code
	var best=book.stats.get("rank",0)
	var level=R.rank_of(n)
	modal(934,646,"穿越十段    /    进阶挑战")
	var x=X-424
	var y=Y-193
	txt(x,y,"任选一阶，自动开启追云并叠加此前各阶的规则。",20,TEAL)
	rt(x+846,y,"最高登顶  "+(str(best)+" 阶" if best else "暂无"),19,MID)
	for i in 8:
		var h=y+35+i*53
		var key="rank|"+str(i) if editing else "locked"
		rect(x,h,845,47,GOLD if i==level else (SUN if active(key) else Color("e4e9d9")),11)
		circle(x+33,h+23,15,NAVY if i>best else TEAL)
		ct(x+33,h+23,str(i),18,LIGHT)
		txt(x+68,h+23,R.RANK_TITLES[i] if i else "关闭挑战",21,INK)
		txt(x+212,h+23,R.RANK_RULES[i],19,INK)
		rt(x+816,h+23,"当前" if level==i else ("已越过" if i<=best and i else ("选择" if editing else "")),17,TEAL)
		hit(key,x,h,845,47)

func lan_page():
	modal(840,596,"局域网结伴")
	var x=X-377
	var y=Y-185
	button("host",x,y-5,360,67,"建房登船",GOLD,INK,23,"team")
	button("ip",x+391,y-5,360,67,"输入房主地址",AQUA,INK,23,"go")
	txt(x,y+112,"附近的队伍",24,INK)
	rt(x+749,y+112,"正在搜索"+".".repeat(int(age*2)%4),19,TEAL)
	var n=0
	for ip in lan.rooms:
		var room=lan.rooms[ip]
		var top_y=y+146+n*71
		rect(x,top_y,750,63,Color("e5eadb"),13)
		copy_line(x+17,top_y+30,room.title.left(14),21,INK,302.)
		if room.get("routes",[]).size()>1:
			button("via|"+ip,x+309,top_y+6,224,49,ip+"  切换",LIGHT,INK,17)
		else:txt(x+328,top_y+30,ip,19,MID)
		rt(x+597,top_y+30,str(room.count)+" / 4",19,TEAL)
		button("room|"+ip,x+622,top_y+4,119,50,"加入",GOLD,INK,20)
		n+=1
		if n==3: break
	if n==0:
		rect(x,y+146,750,195,Color("e6ebdf"),16)
		ct(X,y+214,"等待房主登船",25,TEAL)
		ct(X,y+269,"搜不到时，点右上方「输入房主地址」直接加入",20,MID)
	txt(x,y+390,"同一 Wi-Fi 或手机热点，关闭访客隔离。房主可在暂停页查看 IP。",19,MID)
	if book.slot.is_empty():
		txt(x,y+426,"房主退出会结束房间。用相同版本重开上次邮路即可重连。",19,MID)
	else:
		button("roomresume",x,y+417,752,48,("继续上次建房" if book.has_run(true) else "从单人营地建房")+"    ·    "+str(R.visible_code(book.run_for(true).code)),GOLD,INK,20)

func address_label(value:String,n:int,width:float)->String:
	if text_width(value,n)<=width:return value
	var short=value.right(40)
	while not short.is_empty() and text_width("..."+short,n)>width:short=short.substr(1)
	return "..."+short

func numbers():
	modal(630,620,"房主 IP 或域名:端口" if new_ip else "输入邮路编号")
	var x=X-259
	var y=Y-207
	rect(x,y,518,64,Color("dae8dd"),13,2,TEAL)
	var size_=22 if new_ip and text_width(numeric,31)>478.0 else 31
	ct(X,y+31,address_label(numeric,size_,478.0)+("|" if fposmod(age,1.0)<0.55 else ""),size_,INK)
	for i in 12:
		var s=str(i+1) if i<9 else ["." if new_ip else "清空","0","退格"][i-9]
		button("num|"+s,x+(i%3)*176,y+83+79*(i/3),166,65,s,LIGHT,INK,26)
	if new_ip:
		button("erase",x,y+417,103,59,"清空",LIGHT,INK,21)
		button("num|:",x+111,y+417,57,59,":",LIGHT,INK,28)
		button("paste",x+178,y+417,113,59,"粘贴",LIGHT,INK,21)
		button("oknum",x+302,y+417,215,59,"连接",GOLD,INK,24)
	else:
		button("erase",x,y+417,164,59,"清空",LIGHT,INK,22)
		button("oknum",x+178,y+417,339,59,"确定",GOLD,INK,24)
# Stored as one 24-bit RGB sample. Previewing a colour never writes
# to the passport or broadcasts a half-finished drag to the boat.
const TINT_TRAY=[0xffb035,0xfc837e,0x99dc8b,0x35cdb4,0x57bdff,0x9994ff,0xea9edc,0xfff2d4]
var _hue=.13
var _chroma=.78
var _light=1.
var _dye_finger=-1
var _dye_hue=false
var _chart=Rect2()
var _rainbow=Rect2()

func can_dress()->bool:
	return sim!=null and sim.running and sim.aboard and not sim.waiting_start and sim.photo_left<=0.

func _select_dye():
	var packed=book.prefs.get("pigment",-1)
	var col=Color.hex(((packed if packed>=0 else 0xffd038)<<8)+255)
	_hue=col.h
	_chroma=col.s
	_light=col.v
	_dye_bounds()

func _dye_bounds():
	_chart=Rect2(left+55,Y-70,370,182)
	_rainbow=Rect2(left+55,Y+136,370,30)

func _colour_strip(box:Rect2,upper:Color,last:Color):
	draw_polygon(PackedVector2Array([box.position,Vector2(box.end.x,box.position.y),box.end,Vector2(box.position.x,box.end.y)]),PackedColorArray([upper,last,last,upper]))

func _paint_palette(x,y):
	_dye_bounds()
	var border=Color("274e59")
	var ivory=Color("fff3d2")
	for box in [_chart,_rainbow]:
		draw_rect(box.grow(4),border)
		draw_rect(box.grow(2),Color("daa651"))
	_colour_strip(_chart,Color.WHITE,Color.from_hsv(_hue,1.,1.))
	draw_polygon(PackedVector2Array([_chart.position,Vector2(_chart.end.x,_chart.position.y),_chart.end,Vector2(_chart.position.x,_chart.end.y)]),PackedColorArray([Color(0,0,0,0),Color(0,0,0,0),Color.BLACK,Color.BLACK]))
	for i in 6:
		var step_=_rainbow.size.x/6.
		var strip=Rect2(_rainbow.position+Vector2(i*step_,0),Vector2(step_+.35,_rainbow.size.y))
		_colour_strip(strip,Color.from_hsv(i/6.,1.,1.),Color.from_hsv((i+1)/6.,1.,1.))
	var dot=_chart.position+_chart.size*Vector2(_chroma,1.-_light)
	draw_circle(dot,12,border,false,3,true)
	draw_circle(dot,9,ivory,false,3,true)
	var pos=_rainbow.position+_rainbow.size*Vector2(_hue,.5)
	draw_circle(pos,19,border,true,-1,true)
	draw_circle(pos,17,ivory,true,-1,true)
	draw_circle(pos,14,Color.from_hsv(_hue,1.,1.),true,-1,true)
	hit("dye_field",_chart.position.x-8,_chart.position.y-8,_chart.size.x+16,_chart.size.y+16)
	hit("dye_hue",_rainbow.position.x-8,_rainbow.position.y-12,_rainbow.size.x+16,_rainbow.size.y+24)
	var current=view.preview_dye if view.preview_dye>=-1 else book.prefs.get("pigment",-1)
	for i in TINT_TRAY.size():
		var at=Vector2(x+440+(i%2)*59,y+211+int(i/2)*60)
		var swatch=Color.hex((TINT_TRAY[i]<<8)+255)
		draw_circle(at,25,border,true,-1,true)
		draw_circle(at,23,Color("d6a251") if current==TINT_TRAY[i] else ivory,true,-1,true)
		draw_circle(at,19,swatch,true,-1,true)
		if current==TINT_TRAY[i]:
			sl(at.x-9,at.y,at.x-2,at.y+6,border,3)
			sl(at.x-2,at.y+6,at.x+9,at.y-6,border,3)
		hit("pigment|"+str(i),at.x-27,at.y-27,54,54)
	button("original",x+11,y+461,162,54,"恢复原色",LIGHT,INK,19)
	var sample=Color.hex(((current if current>=0 else 0xffd038)<<8)+255)
	draw_circle(Vector2(x+211,y+488),17,border,true,-1,true)
	draw_circle(Vector2(x+211,y+488),15,sample,true,-1,true)
	ct(x+269,y+488,"原色" if current<0 else "自选",17,TEAL)

func _tone_drag(pos):
	if _dye_hue:
		_hue=clampf((pos.x-_rainbow.position.x)/_rainbow.size.x,0.,1.)
	else:
		_chroma=clampf((pos.x-_chart.position.x)/_chart.size.x,0.,1.)
		_light=1.-clampf((pos.y-_chart.position.y)/_chart.size.y,0.,1.)
	var shade=Color.from_hsv(_hue,_chroma,_light)
	view.preview_dye=(shade.r8<<16)|(shade.g8<<8)|shade.b8
	queue_redraw()

func _tone_touch(idx:int,pos:Vector2,k:String):
	if _dye_finger>=0 or not can_dress() or page!="wardrobe" or dress_tab!=3:return
	_dye_finger=idx
	_dye_hue=k=="dye_hue"
	_tone_drag(pos)


var inspect_accessory=-1
var _wardrobe_icons=null

func _accessory_icon(kind:String,idx:int,px,py,size_):
	if idx==0:
		glyph("close",px,py,size_*.29,TEAL)
		return
	if _wardrobe_icons==null and ResourceLoader.exists("res://wardrobe_icons.png"):
		_wardrobe_icons=load("res://wardrobe_icons.png")
	if _wardrobe_icons!=null:
		var slot=idx-1+(11 if kind=="gear" else 0)
		var tile=Rect2((slot%6)*128,(slot/6)*128,128,128)
		draw_texture_rect_region(_wardrobe_icons,Rect2(px-size_*.5+1,py-size_*.5+2,size_,size_),tile,Color(.10,.15,.21,.22))
		draw_texture_rect_region(_wardrobe_icons,Rect2(px-size_*.5,py-size_*.5,size_,size_),tile)
	else:glyph("star",px,py,size_*.27,GOLD)

func _accessory_summary(x,y):
	if dress_tab==0:
		glyph("stamp",x+35,y+489,18,GOLD)
		txt(x+61,y+489,"邮票   "+str(book.stats.get("stamps",0)),21,NAVY)
		return
	var kind="hat" if dress_tab==1 else "gear"
	var idx=inspect_accessory if inspect_accessory>=0 else int(book.prefs[kind])
	var b=book.accessory_badge(kind,idx)
	if b.is_empty():
		glyph("star",x+35,y+489,18,GOLD)
		var amount=book.earned.size()
		var line_="徽章   "+str(amount)
		if idx>=0 and idx<R.ACC_UNLOCK.size() and amount<R.ACC_UNLOCK[idx]:
			line_+=" / "+str(R.ACC_UNLOCK[idx])
		txt(x+61,y+489,line_,21,NAVY)
		return
	medal(book.badges.find(b),x+34,y+489,48.0,book.earned.has(b[0]))
	txt(x+64,y+476,b[1],18,NAVY)
	rt(x+293,y+476,"已解锁" if book.earned.has(b[0]) else "%d / %d"%[mini(b[4],book.stats.get(b[3],0)),b[4]],16,TEAL)
	var fs=clampi(int(16*231/maxf(text_width(b[2],16),1)),13,16)
	txt(x+64,y+501,b[2],fs,MID)

func costume():
	var x=left+36
	var y=Y-266
	rect(x-15,y-16,578,562,PAPER,23,3,INK)
	txt(x+14,y+27,"晴海号   /   更衣室",27,NAVY)
	round_button("back",x+510,y+27,23,"close",NAVY)
	txt(x+17,y+87,"我的呼号",21,TEAL)
	button("nickback",x+179,y+62,67,47,"<",LIGHT)
	ct(x+325,y+86,J.TAGS[book.prefs.nickname],24,NAVY)
	button("nicknext",x+407,y+62,67,47,">",LIGHT)
	for i in 4: chip("dresstab|"+str(i),x+11+i*132,y+128,122,45,["外观","帽子","配饰","肤色"][i],dress_tab==i)
	if dress_tab==0:
		for i in 8:
			var a=x+11+(i%4)*132
			var b=y+186+(i/4)*129
			var unlocked=book.stats.get("stamps",0)>=R.UNLOCK[i]
			rect(a,b,122,120,GOLD if book.prefs.style==i else Color("e6e6d3"),16,2,INK if book.prefs.style==i else Color("d9d6be"))
			atlas(heads,i,a+61,b+43,85)
			copy_line(a+61,b+98,R.STYLES[i] if unlocked else str(R.UNLOCK[i])+" 枚邮票",19,INK if unlocked else MID,111.,1)
			hit("coat"+str(i),a,b,122,122)
	elif dress_tab==3:
		_paint_palette(x,y)
	else:
		var series=R.HATS if dress_tab==1 else R.GEARS
		var chosen=book.prefs.hat if dress_tab==1 else book.prefs.gear
		var kind="hat" if dress_tab==1 else "gear"
		for i in series.size():
			var a=x+11+(i%4)*132
			var b=y+186+(i/4)*88
			var unlocked=book.accessory_open(kind,i)
			var badge_=book.accessory_badge(kind,i)
			rect(a,b,122,80,GOLD if chosen==i else Color("e6e6d3"),14,2,INK if chosen==i else Color("d9d6be"))
			_accessory_icon(kind,i,a+29,b+29,42)
			copy_line(a+80,b+29,series[i],18,INK,61.,1)
			var text_="已穿戴" if chosen==i else "试穿"
			if not unlocked:
				text_=badge_[1] if not badge_.is_empty() else str(R.ACC_UNLOCK[i])+" 枚徽章"
			copy_line(a+61,b+58,text_,15,TEAL if unlocked else MID,111.,1)
			if inspect_accessory==i and not unlocked:sl(a+30,b+71,a+92,b+71,TEAL,2)
			hit("acc|"+str(i),a,b,122,80)
	if dress_tab!=3:_accessory_summary(x,y)
	button("back",x+313,y+461,214,54,"穿好啦",AQUA,INK,22)
	tag(W*0.7,bottom-56,"左右滑动，看看背面",GLASS,LIGHT,19)

func journal():
	modal(970,634,"集邮册    /    %d 枚邮票    ·    %d / 64 徽章" % [book.stats.get("stamps",0),book.earned.size()])
	var x=X-444
	var y=Y-209
	for i in 8:
		var b=book.badges[award_page*8+i]
		var a=x+(i%2)*451
		var top_y=y+(i/2)*101
		var earned=book.earned.has(b[0])
		rect(a,top_y,435,91,Color("fce3a6") if earned else Color("eae8d7"),12)
		medal(award_page*8+i,a+46,top_y+45,70.0,earned)
		txt(a+88,top_y+26,b[1],22,INK)
		var reward=book.accessory_reward(b[0])
		if not reward.is_empty():
			copy_line(a+314,top_y+27,reward,17,TEAL if earned else MID,54.,2)
			var h=R.HATS.find(reward)
			_accessory_icon("hat" if h>=0 else "gear",h if h>=0 else R.GEARS.find(reward),a+243,top_y+26,29)
		var desc_n=fit_copy(b[2],332.,18) if lexicon.english else mini(18,int(333.0/maxi(1,b[2].length())))
		txt(a+88,top_y+62,b[2],desc_n,MID)
		rt(a+418,top_y+27,"%d / %d" % [mini(b[4],book.stats.get(b[3],0)),b[4]],17,TEAL)
	button("awardprev",x,y+423,129,53,"上一页",LIGHT,INK,20)
	button("awardnext",x+760,y+423,129,53,"下一页",LIGHT,INK,20)
	ct(X,y+450,book.BADGE_GROUPS[award_page]+"    %d / 8"%(award_page+1),23,INK)
const MANUAL=[
	["移动与攀爬",
		["jump","点箭头跳跃，在空中按住可滑翔。"],
		["grip","长按手掌抓墙，攀爬时点箭头蹬起。"],
		["view","拖动摇杆移动，滑动空白处转身。攀登时点准星放平视角。"],
		["settings","设置里可切换惯用手、自动抓墙和第一人称。"]],
	["登船与出航",
		["mount","在航海桌选航程、难度和航线。"],
		["stamp","同一航程输入相同编号，就能再走一次。"],
		["team","联机时船员点准备，房主敲钟。"],
		["book","登船后可在护照里换装和调色。"]],
	["随行物品",
		["bag","靠近物品点按拾取，打开背包使用或转交。"],
		["mail","漂邮袋由全队共用，可以交给身旁的队友。"],
		["rope","攀爬途中可以用绳索，点跳跃松开。"],
		["team","在队伍页可以背起同伴或救起身边的队友。"]],
	["联机与续玩",
		["team","手机连同一 Wi-Fi，选「局域网结伴」建房或加入。"],
		["pause","房主点暂停可查看 IP。联机时其他人仍可行动。"],
		["mount","组队续玩时，由原房主选「继续上次建房」。"],
		["book","确认新出航会替换营地存档，护照记录保留。"]]
]
const DECK_MAIL=[
	["投递  ·  从邮桌拿一件",
		["mail","点桌上的实物接件。想换一件，先点空位放回。"],
		["bag","邮件占用体力上限。下个营地收回礼，过关点邮戳读回信。"],
		["jump","站稳后轻点包裹，抬头瞄准，再点抛出。点叉收手。"],
		["grip","人可以空手爬。靠近包裹站稳，就会捡回来。"]],
	["投递  ·  护件与找回",
		["drop","图纸怕雨，冰芯怕热，风铃怕摔。白线标着回礼门槛。"],
		["guard","离营后按住包裹护件。檐下歇脚蓄力，能省下这次体力。"],
		["glide","抛出后按住图标叫海鸥，离得太远它也会来。"],
		["mail","叼回扣 12 点，带阿沫扣 4 点。红白纹表示会跌破白线。"]],
	["投递  ·  云燕邮篮",
		["nest0","蛋篮抛到岩沿，绑带垂下来时，按绳索键能借力爬上去。"],
		["nest1","炉火和暖茶能孵蛋。想晚些出壳，就避开热地、喝点凉的。"],
		["nest2","幼鸟出壳后，把篮子抛到对面。朝它跳，按住跳跃借风。"],
		["nest3","小家伙饿了？你吃果子时会分它一口，也能直接抛进篮里。"]],
	["投递  ·  顺风捎信",
		["mail","木夹上的旧信，点一下就能捎到下个营地。空手也能送。"],
		["glide","信飞了，看看谁在追。它衔着枝条回来时，留意它把窝安在哪儿。"],
		["drop","纸湿了会变重。炉边能烤干，有些字却要遇水才看得见。"],
		["stamp","过关时点信封翻面。回船后，在山海邮册里翻看旧信。"]],
	["投递  ·  抛物与钩线",
		["bag","背包里点「抛出 1 份」，瞄准再点。接的人站稳，面向队友按住手掌。"],
		["rope","绳钉能钩回落地的包裹和道具。别让岩角卡住线。"],
		["fruit","熟食可以留给动物。把两种食材抛上锅盖，也许有惊喜。"],
		["jump","雪面有碎屑滚下时，先看看头顶。"]]
]
func manual_pages()->Array:
	return DECK_MAIL+MANUAL if sim!=null and sim.aboard else MANUAL

func guide():
	modal(862,530,"邮差手册")
	var x=X-393
	var y=Y-144
	var pages=manual_pages()
	help_page=clampi(help_page,0,pages.size()-1)
	var list=pages[help_page]
	txt(x,y,list[0],26,TEAL)
	for i in range(1,list.size()):
		var ty=y+i*59
		circle(x+22,ty,21,NAVY)
		if list[i][0].begins_with("nest"):preload("res://post_ui.gd").token(self,x+22,ty,34.,int(list[i][0].right(1)))
		else:glyph(list[i][0],x+22,ty,14,LIGHT)
		var hint=local_text(list[i][1])
		if lexicon.english and text_width(hint,20)>718:
			var cut=hint.rfind(" ",int(hint.length()*.56))
			if cut>0:
				copy_line(x+65,ty-11,hint.left(cut),19,INK,718.)
				copy_line(x+65,ty+11,hint.substr(cut+1),19,INK,718.)
				continue
		copy_line(x+65,ty,hint,21,INK,718.)
	button("prev",x,y+303,151,57,"上一页",LIGHT)
	ct(X,y+333,"%d  /  %d"%[help_page+1,pages.size()],23,MID)
	button("more",x+635,y+303,151,57,"收起" if help_page==pages.size()-1 else "下一页",GOLD)

const FieldQuality=preload("res://field_quality.gd")

func _graphics_value(key:String,n:int)->String:
	if key=="scene_scale":return str(n)+"%"
	if key=="samples":return "关闭" if n==1 else str(n)+"×"
	return str(n)

func graphics_page(x,y):
	var q=FieldQuality.level(book)
	txt(x,y+94,"画质",22,INK)
	rt(x+691,y+94,["优先省电","兼顾省电与清晰度","优先呈现场景细节","呈现更多细节，耗电较高"][q],19,NAVY)
	for i in FieldQuality.TITLES.size():
		chip("graphics|quality|"+str(i),x+i*176,y+122,164,62,FieldQuality.TITLES[i],q==i)
	var follows=[FieldQuality.SCALES[q],FieldQuality.LIMITS[q],FieldQuality.SAMPLES[q]]
	var titles=["场景分辨率","帧率上限","抗锯齿"]
	var keys=["scene_scale","frame_cap","samples"]
	var custom=false
	for i in keys.size():
		var key=keys[i]
		var options=FieldQuality.CHOICES[key]
		var chosen=book.prefs.get(key,0)
		if chosen!=0:custom=true
		var cy=y+239+74*i
		txt(x,cy,titles[i],22,INK)
		var step=400./(options.size()-1)
		for j in options.size():
			var value=options[j]
			var cx=x+144 if j==0 else x+304+(j-1)*step
			var caption="预设 "+_graphics_value(key,follows[i]) if j==0 else _graphics_value(key,value)
			chip("graphics|"+key+"|"+str(value),cx,cy-28,148 if j==0 else step-12,56,caption,chosen==value)
	if book.last_error!=OK:
		ct(X,y+460,"设置未能保存，请检查存储空间或关闭另一窗口。",19,Color("90333d"))
	elif custom:
		txt(x,y+459,"切换画质时会保留手动设置。",19,INK)
		button("graphics|follow|0",x+508,y+432,184,52,"恢复三项预设",NAVY,LIGHT,21)
	else:
		ct(X,y+458,"三项预设随画质切换，也可单独调整。",19,INK)

func prefs():
	modal(786,634,"偏好设置")
	chip("language|zh",X-164,Y-289,106,45,"中文",not lexicon.english)
	chip("language|en",X-48,Y-289,134,45,"English",lexicon.english)
	button("about",X+106,Y-289,178,45,"关于与许可",NAVY,LIGHT,19)
	var x=X-347
	var y=Y-211
	for i in 3:
		chip("cfg|"+str(i),x+235*i,y,222,54,["操作与镜头","声音与反馈","画面"][i],settings_page==i)
	if settings_page==2:
		graphics_page(x,y)
		return
	var keys=["grab","left","fp","sensitivity","zoom"] if settings_page==0 else ["assist","sound","voice","music","vibe"]
	var titles=["自动抓墙","左手动作键","第一人称","镜头灵敏度","第三人称距离"] if settings_page==0 else ["交互提示","音效与环境声","奶蛙语音","甲板配乐","受击与收集振动"]
	for i in keys.size():
		var key=keys[i]
		var ty=y+105+i*68
		if key=="left" and helm.desktop:
			txt(x,ty,"Keyboard & mouse" if lexicon.english else "键盘和鼠标",22,INK)
			button("bindings",x+342,ty-24,347,48,"Key bindings" if lexicon.english else "自定义键位",TEAL,LIGHT,21)
			continue
		txt(x,ty,titles[i],22,INK)
		if key in ["sensitivity","zoom"]:
			var header="sens" if key=="sensitivity" else "zoom"
			button(header+"min",x+342,ty-24,82,48,"-",LIGHT)
			ct(x+514,ty,"%d %%"%roundi(book.prefs[key]*100),22,NAVY)
			button(header+"add",x+602,ty-24,88,48,"+",LIGHT)
		else:
			for n in 2: chip("pref|"+key+"|"+str(n),x+342+177*n,ty-24,170,48,"开启" if n else "关闭",book.prefs[key]==bool(n))
	if settings_page==0:
		if helm.desktop:
			var grip_key=helm.keys.key("grip",lexicon.english)
			ct(X,y+457,("Hold %s to grip. Esc always goes back." if lexicon.english else "按住 %s 抓墙，Esc 始终可返回。")%grip_key,18,MID)
		else:
			button("customize",x+80,y+425,530,58,"Move & resize controls" if lexicon.english else "调整按钮位置与大小",TEAL,LIGHT,21)
	else:
		sl(x,y+416,x+691,y+416,Color("d8d1bc"))
		ct(X,y+439,"交互提示会显示甲板地标、队友标记和更多操作反馈。",17,MID)
		ct(X,y+469,"关闭音效也会静音奶蛙。",17,MID)

func pause_page():
	var ship=sim.aboard
	modal(850,606,("晴海号   /   甲板休息" if ship else "驿站歇脚") if not lan.online() else "队伍信息    /    联机世界仍在运行")
	var x=X-385
	var y=Y-190
	var r=sim.r
	var region=("下层展厅" if r.in_museum(sim.me.p) else "上层甲板") if ship else "第 %d 段  ·  %s"%[r.stage%R.leg_count(r.code)+1,r.title]
	copy_line(x,y+15,region+"    /    "+trip_label(r.code)+"    /    "+R.MODENAMES[r.mode]+"    /    "+str(R.visible_code(r.code)),20,INK,764.)
	if lan.online():
		txt(x,y+67,"房主 IP    "+("   ".join(address.slice(0,3)) if sim.id==1 else lan.recent_ip),20,TEAL)
		txt(x,y+105,"同一网络的朋友可加入    ·    %d / 4 人"%sim.players.size(),19,MID)
	elif ship:
		txt(x,y+105,"登船时会保留之前的营地存档，确认新出航时才会替换。",19,MID)
	else:
		txt(x,y+67,"本次累计上升 %d 米    ·    共拾得 %d 枚邮票" % [roundi(sim.altitude+sim.me.p.y),sim.run_stamps],21,TEAL)
		txt(x,y+105,"存档会保留物资和收集，续玩从已抵达的营地出发。",19,MID)
	button("back",x,y+154,370,65,"继续逛船" if ship else "继续攀登",GOLD,INK,24,"go")
	button("retry",x+393,y+154,370,65,"回到登船处" if ship else "回到营地",LIGHT,INK,23,"mount")
	button("help",x,y+244,370,65,"邮差手册",LIGHT,INK,23,"book")
	button("settings",x+393,y+244,370,65,"偏好设置",LIGHT,INK,23,"settings")
	button("photo",x,y+334,370,65,"隐藏界面",AQUA,INK,23,"view")
	button("leave",x+393,y+334,370,65,"返回首页" if ship else "存档并退出",LIGHT,INK,23,"back")

const Windbook=preload("res://windletter_album.gd")
var _reading=-1
var _windnote=false
var _windbook=false

func selected_reply()->int:
	var d=sim.dispatch
	if d==null:return -1
	if _reading>=0 and not d.reply_at(_reading).is_empty():return _reading
	return d.latest_reply()

func _seal_face(x,y,ink,selected,down):
	circle(x,y,22,Color(LIGHT,.93))
	rim(x,y,22,ink,3 if selected else 1.5)

func summary():
	var r=sim.r
	var legs=R.leg_count(r.code)
	var current=r.stage%legs
	var last=current==legs-1
	var together=sim.all_done()
	modal(942,638,("登顶    /    给同行者的最后一封信" if last else "抵达山口    /    "+r.title),"")
	if last:button("laugh",X+240,Y-288,169,48,"再笑一次",AQUA,INK,20)
	var x=X-426
	var y=Y-208
	var letter=R.EXTRA_LETTERS[r.zone-6] if r.zone>=6 else R.LETTERS[r.biome]
	rect(x,y,851,166,Color("e9edd8"),14)
	var windflags=Windbook.result(sim.dispatch.bait.letter.receipts) if sim.dispatch!=null else 0
	if windflags:
		if _windnote:
			var data=Windbook.LETTERS[r.zone]
			letter=[data[0],data[1]+"\n"+data[2]]
		circle(x+65,y+68,47,PAPER)
		Windbook.ribbon(self,r.zone,windflags,x+65,y+68,79.)
		ct(x+65,y+134,"翻回" if _windnote else "读旧信",17,TEAL)
		hit("windnote",x+9,y+10,110,141)
	else:glyph("mail",x+65,y+79,39,RED)
	txt(x+130,y+35,letter[0],25,TEAL)
	var body=letter[1].split("\n")
	for i in body.size(): txt(x+130,y+82+i*37,body[i],20,INK)
	if sim.dispatch!=null and not sim.dispatch.receipts.is_empty():
		for i in 4:
			if sim.dispatch.finished(i):
				var receipt=sim.dispatch.receipts[i]
				var ink=TEAL if receipt[1]>=70 else (MID if receipt[1]>0 else RED)
				var cx=x+587+i*73
				var key="letter|%d"%i
				var selected=i==selected_reply()
				_seal_face(cx,y+35,ink,selected,active(key))
				if selected:
					sl(cx-11,y+65,cx+11,y+65,TEAL,3.)
				if receipt[1]>0:hit(key,cx-35,y+1,70,68)
				if receipt[0]==sim.dispatch.NEST and receipt[1]>0:
					preload("res://post_ui.gd").token(self,cx,y+35,35.,2 if sim.dispatch.nest.live() else 0)
				else:glyph(["","drop","snow","bell"][receipt[0]] if receipt[1]>0 else "close",cx,y+35,15,ink)
	var stride=846.0/legs
	for i in legs:
		var a=x+(i+0.5)*stride
		var past=i<=current
		if i>0: sl(a-stride,y+211,a,y+211,TEAL if past else LOCK,3)
		circle(a,y+211,15,TEAL if past else LOCK)
		if i==current: rim(a,y+211,20,RED,2)
		glyph("star" if past else "mail",a,y+211,8,GOLD if past else LIGHT)
		if past:
			var zone_name=local_text(R.ZONES[R.zone_at(r.code,r.stage-current+i)])
			if lexicon.english and text_width(zone_name,17)>stride-6.:
				var words=zone_name.split(" ",false,1)
				for j in words.size():copy_line(a,y+241+j*18,words[j],16,TEAL,stride-6.,1)
			else:ct(a,y+251,zone_name,17 if legs==10 else 19,TEAL)
	var best=book.records.get(sim.record_key(),sim.personal_time)
	var whole=sim.total+sim.personal_time-sim._round_start
	var height=roundi(sim.altitude+r.peak)
	var vals=[clock_text(whole if last else sim.personal_time),clock_text(best),"%d / %d"%[sim.run_stamps-sim._round_stamps if last else sim.stamps,legs*4 if last else r.stamps],"%d 米"%height]
	rect(x,y+282,852,94,Color("f3e5c5"),13)
	for i in 4:
		var xx=x+104+i*214
		ct(xx,y+308,["本轮用时" if last else "本段用时","本段最佳","本轮邮票" if last else "本段邮票","累计海拔"][i],17,MID)
		ct(xx,y+347,vals[i],24,INK)
	var text="山口已开，装备和补给随你翻过下一座山。" if not last else "你走完了全部 %d 段山路。"%legs
	if sim.dispatch!=null:
		var reply=sim.dispatch.reply_at(selected_reply())
		if not reply.is_empty():text=reply
	if windflags and _windnote:
		var note=Windbook.LETTERS[r.zone]
		text=note[4] if windflags&4 else (note[3] if windflags&2 else "信已收进晴海号的山海邮册。")
	if not together:
		var arrived=0
		for key in sim.players:
			if sim.players[key].done: arrived+=1
		text="等待伙伴抵达   ·   %d / %d 人已到山口"%[arrived,sim.players.size()]
	elif sim.id!=1: text="队友已经到齐，等待房主继续。"
	copy_line(X,y+404,text,19,TEAL,830.,1)
	button("leave",x,y+439,318,59,"回到首页" if last else "存档并退出",LIGHT,INK,21)
	if together and sim.id==1:
		button("next",x+339,y+439,513,59,"再走一轮" if last else "翻过山口",GOLD,INK,22,"go")
	else: button("watch",x+339,y+439,513,59,"看看队友",AQUA,INK,22,"team")

const NOTICE_ROWS=12
var info_tab=0
var notice_lines=[]
var first_line=0
var notice_finger=-1
var drag_line=0.0
func license_section(section):
	info_tab=section
	first_line=0
	notice_lines.clear()
	if section==0: return
	var data=FileAccess.get_file_as_string("res://ThirdParty.txt")
	var i=data.find("\nRidgeSans\n")
	var j=data.find("Godot Engine – third-party components")
	match section:
		1: data=Engine.get_license_text()
		2: data=data.substr(i,j-i) if i>0 and j>i else FileAccess.get_file_as_string("res://OFL.txt")
		3: data=data.substr(j) if j>=0 else data
	for wording in data.strip_edges().split("\n"):
		var t=wording.replace("\t","    ").strip_edges()
		while t.length()>91:
			var end=t.rfind(" ",90)
			if end<42: end=90
			notice_lines.append(t.substr(0,end))
			t=t.substr(end).strip_edges()
		notice_lines.append(t)
func shift_notice(count):
	if info_tab>0: first_line=clampi(first_line+count,0,maxi(0,notice_lines.size()-NOTICE_ROWS))
func about_page():
	var nameplate="WINDPOST" if lexicon.english else "云脊邮差   /   WINDPOST"
	modal(1002,632,nameplate+"   "+RELEASE_NAME+" · "+str(RELEASE_BUILD))
	var x=X-458
	var y=Y-215
	for i in 4: chip("legal|"+str(i),x+231*i,y,223,49,["这趟邮路","Godot 引擎","字体与许可","第三方组件"][i],i==info_tab)
	if info_tab==0:
		rect(x,y+74,916,122,Color("194157"),17)
		atlas(heads,0,x+65,y+135,116)
		txt(x+138,y+112,"晴海号   ·   六封信，一座山",26,PAPER)
		txt(x+138,y+159,"和朋友一起，尝试一条没有走过的路。",21,SUN)
		var lines=[
			"奶蛙依照提供的角色三视图建模。山地、游轮与徽章由程序绘制。",
			"甲板配乐与部分音效由 Sound 生成，攀爬和脚步等音效由游戏合成。",
			"奶蛙语音选自提供的「奶音盒」片段，原声归原权利人，仅供私人体验。",
			"护照、进度和最近一张合影保存在本机。联机时向队友同步游戏状态。",
			"局域网联机使用 UDP 32471，房间搜索使用 UDP 32472。"
		]
		for i in lines.size(): copy_line(x+4,y+239+50*i,lines[i],20,INK,904.)
		return
	rect(x,y+64,916,352,Color("f8f3e5"),10,2,Color("dfd5bd"))
	for i in NOTICE_ROWS:
		if i+first_line>=notice_lines.size(): break
		var row=notice_lines[i+first_line]
		var n=17
		while n>11 and text_width(row,n)>869: n-=1
		txt(x+19,y+87+i*27.7,row,n,INK)
	var max_line=maxi(1,notice_lines.size()-NOTICE_ROWS)
	rect(x+901,y+73,6,334,Color("e6ddca"),3)
	rect(x+901,y+73+304.0*first_line/max_line,6,30,TEAL,3)
	button("legal_prev",x,y+431,191,55,"上一页",LIGHT,INK,20)
	ct(X,y+459,"上下滑动    ·    %d / %d"%[mini(first_line+NOTICE_ROWS,notice_lines.size()),notice_lines.size()],18,MID)
	button("legal_next",x+727,y+431,189,55,"下一页",GOLD,INK,20)
